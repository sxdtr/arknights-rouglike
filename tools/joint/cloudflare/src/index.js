/**
 * Cloudflare Workers + SQLite Durable Object WebSocket relay for
 * Arknights: Afterlight Protocol (Joint Operation v1.0.10, protocol 110).
 *
 * Wire-compatible with tools/joint/relay.py and scripts/joint/link.gd.
 * Uses WebSocket Hibernation + warm in-memory caches so idle connections sleep
 * and active 20 Hz gameplay frames avoid per-packet SQLite/socket scans.
 */
import { DurableObject } from "cloudflare:workers";

export const VERSION = 110;
const MAX_ROOM = 4;
const MAX_FRAME = 196608;
const CODE_RE = /^[0-9]{6}$/;
const JSON_TAG = 74;  // 'J'
const STATE_TAG = 83; // 'S'
const ROOM_OBJECT_NAME = "global-v110";

function control(op, fields = {}) {
  return JSON.stringify({ op, v: VERSION, ...fields });
}

function parseMaxRooms(env) {
  const n = Number.parseInt(String(env?.MAX_ROOMS ?? "32"), 10);
  if (!Number.isFinite(n) || n < 1) return 32;
  return Math.min(512, n);
}

function randomRoomCode() {
  const buf = new Uint32Array(1);
  const limit = Math.floor(0x100000000 / 1000000) * 1000000;
  let value = limit;
  while (value >= limit) {
    crypto.getRandomValues(buf);
    value = buf[0];
  }
  return String(value % 1000000).padStart(6, "0");
}

function isPlainObject(v) {
  return v !== null && typeof v === "object" && !Array.isArray(v);
}

export class JointRelay extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.attempts = new Map();
    this.rates = new WeakMap();
    this.metaCache = new WeakMap();
    this.cleaned = new WeakSet();
    this.roomsCache = new Map();   // code -> { locked: boolean }
    this.membersCache = new Map(); // code -> Map<seat, WebSocket>
    this.liveCount = 0;

    this.ctx.blockConcurrencyWhile(async () => {
      this.ctx.storage.sql.exec(`
        CREATE TABLE IF NOT EXISTS rooms (
          code TEXT PRIMARY KEY,
          locked INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL
        )
      `);
      this.hydrate();
    });
  }

  // Rebuild warm caches once on startup / hibernation wake-up and drop stale rooms.
  hydrate() {
    this.roomsCache.clear();
    this.membersCache.clear();
    const liveSockets = this.ctx.getWebSockets();
    this.liveCount = liveSockets.length;

    const dbRows = [...this.ctx.storage.sql.exec("SELECT code, locked FROM rooms")];
    const dbMap = new Map();
    for (const row of dbRows) {
      dbMap.set(row.code, { locked: Boolean(row.locked) });
    }

    for (const ws of liveSockets) {
      const meta = ws.deserializeAttachment();
      if (!meta) continue;
      this.metaCache.set(ws, meta);
      if (meta.seat >= 1 && meta.seat <= MAX_ROOM && meta.code && dbMap.has(meta.code)) {
        let peers = this.membersCache.get(meta.code);
        if (!peers) {
          peers = new Map();
          this.membersCache.set(meta.code, peers);
        }
        peers.set(meta.seat, ws);
      }
    }

    for (const [code, info] of dbMap) {
      const peers = this.membersCache.get(code);
      if (peers && peers.has(1)) {
        this.roomsCache.set(code, info);
      } else {
        this.membersCache.delete(code);
        this.ctx.storage.sql.exec("DELETE FROM rooms WHERE code = ?", code);
      }
    }
  }

  getMeta(ws) {
    let meta = this.metaCache.get(ws);
    if (!meta) {
      meta = ws.deserializeAttachment();
      if (meta) this.metaCache.set(ws, meta);
    }
    return meta;
  }

  setMeta(ws, meta) {
    this.metaCache.set(ws, meta);
    ws.serializeAttachment(meta);
  }

  allocateRoom() {
    const now = Date.now();
    for (let i = 0; i < 128; i++) {
      const code = randomRoomCode();
      if (!this.roomsCache.has(code)) {
        this.ctx.storage.sql.exec(
          "INSERT INTO rooms (code, locked, created_at) VALUES (?, 0, ?)",
          code,
          now
        );
        this.roomsCache.set(code, { locked: false });
        this.membersCache.set(code, new Map());
        return code;
      }
    }
    return null;
  }

  allowed(addr) {
    const now = Date.now();
    if (this.attempts.size > 2048) {
      for (const [k, list] of this.attempts) {
        if (!list.length || list[list.length - 1] < now - 60000) {
          this.attempts.delete(k);
        }
      }
    }
    if (!this.attempts.has(addr) && this.attempts.size > 4096) return false;
    const history = (this.attempts.get(addr) || []).filter((t) => t > now - 60000);
    if (history.length >= 40) return false;
    history.push(now);
    this.attempts.set(addr, history);
    return true;
  }

  checkRate(ws, seat, byteLength) {
    const now = Date.now();
    let entry = this.rates.get(ws);
    if (!entry || now - entry.start >= 1000) {
      entry = { start: now, count: 0, amount: 0 };
      this.rates.set(ws, entry);
    }
    entry.count += 1;
    entry.amount += byteLength;
    const limitBytes = seat === 1 ? 3200000 : 64000;
    return entry.count <= 180 && entry.amount <= limitBytes;
  }

  safeSend(ws, payload) {
    if (!ws) return;
    try {
      ws.send(payload);
    } catch {
      try { ws.close(1011, "send failed"); } catch {}
    }
  }

  reject(ws, reason) {
    try {
      ws.send(control("error", { reason }));
    } catch {}
    try {
      ws.close(1008, reason);
    } catch {}
  }

  async fetch(request) {
    const upgrade = request.headers.get("Upgrade");
    if (!upgrade || upgrade.toLowerCase() !== "websocket") {
      if (request.method === "GET") {
        return Response.json(
          {
            service: "afterlight-joint-relay",
            version: VERSION,
            rooms: this.roomsCache.size,
            maxRooms: parseMaxRooms(this.env),
            colo: request.cf?.colo || "unknown",
          },
          { headers: { "Cache-Control": "no-store" } }
        );
      }
      return new Response("Expected Upgrade: websocket", { status: 426 });
    }

    const limit = parseMaxRooms(this.env);
    const pair = new WebSocketPair();
    const [client, server] = [pair[0], pair[1]];
    this.ctx.acceptWebSocket(server);
    this.liveCount += 1;

    const addr = request.headers.get("CF-Connecting-IP") || "unknown";
    if (this.liveCount > 5 * limit + 16) {
      this.liveCount = this.ctx.getWebSockets().length;
    }
    if (this.liveCount > 5 * limit + 16) {
      this.reject(server, "busy");
    } else if (!this.allowed(addr)) {
      this.reject(server, "limit");
    } else {
      this.setMeta(server, {
        seat: 0,
        code: "",
        addr,
        connectedAt: Date.now(),
      });
    }

    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, message) {
    const meta = this.getMeta(ws);
    if (!meta) {
      this.reject(ws, "bad");
      return;
    }

    // First frame: JSON hello ("host" or "join").
    if (!meta.seat) {
      if (Date.now() - meta.connectedAt > 9000) {
        this.reject(ws, "bad");
        return;
      }
      if (typeof message !== "string" || message.length > 256) {
        this.reject(ws, "bad");
        return;
      }
      let hello;
      try {
        hello = JSON.parse(message);
      } catch {
        this.reject(ws, "bad");
        return;
      }
      if (!isPlainObject(hello) || hello.v !== VERSION) {
        this.reject(ws, "version");
        return;
      }

      const limit = parseMaxRooms(this.env);
      let code = "";
      let seat = 0;

      if (hello.op === "host") {
        if (this.roomsCache.size >= limit) {
          this.hydrate();
          if (this.roomsCache.size >= limit) {
            this.reject(ws, "busy");
            return;
          }
        }
        code = this.allocateRoom();
        if (!code) {
          this.reject(ws, "busy");
          return;
        }
        seat = 1;
      } else if (hello.op === "join") {
        code = hello.code;
        if (typeof code !== "string" || !CODE_RE.test(code)) {
          this.reject(ws, "code");
          return;
        }
        const room = this.roomsCache.get(code);
        if (!room) {
          this.reject(ws, "missing");
          return;
        }
        if (room.locked) {
          this.reject(ws, "playing");
          return;
        }
        const peers = this.membersCache.get(code);
        if (!peers || !peers.has(1)) {
          this.roomsCache.delete(code);
          this.membersCache.delete(code);
          this.ctx.storage.sql.exec("DELETE FROM rooms WHERE code = ?", code);
          this.reject(ws, "missing");
          return;
        }
        for (let i = 2; i <= MAX_ROOM; i++) {
          if (!peers.has(i)) {
            seat = i;
            break;
          }
        }
        if (!seat) {
          this.reject(ws, "full");
          return;
        }
      } else {
        this.reject(ws, "bad");
        return;
      }

      const updated = { seat, code, addr: meta.addr, connectedAt: meta.connectedAt };
      this.setMeta(ws, updated);
      let peers = this.membersCache.get(code);
      if (!peers) {
        peers = new Map();
        this.membersCache.set(code, peers);
      }
      peers.set(seat, ws);
      this.safeSend(ws, control("welcome", { seat, code }));
      if (seat !== 1) {
        this.safeSend(peers.get(1), control("enter", { seat }));
      }
      return;
    }

    // Active room member hot path: zero SQLite queries, zero getWebSockets() scans.
    const room = this.roomsCache.get(meta.code);
    const peers = this.membersCache.get(meta.code);
    if (!room || !peers || peers.get(meta.seat) !== ws) {
      try { ws.close(1001, "host left"); } catch {}
      return;
    }

    const isText = typeof message === "string";
    const size = isText ? message.length : message.byteLength;
    if (!this.checkRate(ws, meta.seat, size)) {
      this.reject(ws, "limit");
      return;
    }

    if (isText) {
      if (message.length > 128 || meta.seat !== 1) {
        this.reject(ws, "bad");
        return;
      }
      let msg;
      try {
        msg = JSON.parse(message);
      } catch {
        this.reject(ws, "bad");
        return;
      }
      if (!isPlainObject(msg)) {
        this.reject(ws, "bad");
        return;
      }
      if (msg.op === "lock") {
        if (!room.locked) {
          room.locked = true;
          this.ctx.storage.sql.exec("UPDATE rooms SET locked = 1 WHERE code = ?", meta.code);
        }
      } else if (msg.op === "deny" && Number.isInteger(msg.seat) && msg.seat >= 2 && msg.seat <= MAX_ROOM) {
        const target = peers.get(msg.seat);
        if (target) {
          this.reject(target, "playing");
        }
      } else {
        this.reject(ws, "bad");
      }
      return;
    }

    if (!(message instanceof ArrayBuffer)) {
      this.reject(ws, "bad");
      return;
    }
    const stamped = new Uint8Array(message);
    if (stamped.byteLength < 3 || stamped.byteLength > MAX_FRAME || (meta.seat !== 1 && stamped.byteLength > 1024)) {
      this.reject(ws, "bad");
      return;
    }
    const dest = stamped[0];
    const kind = stamped[1];
    if (meta.seat !== 1 && (dest !== 1 || kind !== JSON_TAG)) {
      this.reject(ws, "bad");
      return;
    }
    if (meta.seat === 1 && (dest < 0 || dest > MAX_ROOM || (kind !== JSON_TAG && kind !== STATE_TAG))) {
      this.reject(ws, "bad");
      return;
    }

    stamped[0] = meta.seat;
    if (dest) {
      this.safeSend(peers.get(dest), stamped);
    } else {
      for (const [sid, peer] of peers) {
        if (sid > 1) this.safeSend(peer, stamped);
      }
    }
  }

  cleanup(ws) {
    if (this.cleaned.has(ws)) return;
    this.cleaned.add(ws);
    if (this.liveCount > 0) this.liveCount -= 1;
    const meta = this.getMeta(ws);
    if (!meta || !meta.seat || !meta.code) return;
    this.setMeta(ws, { seat: 0, code: "", addr: meta.addr, connectedAt: meta.connectedAt });

    const peers = this.membersCache.get(meta.code);
    if (!peers || peers.get(meta.seat) !== ws) return;
    peers.delete(meta.seat);

    if (meta.seat === 1) {
      this.roomsCache.delete(meta.code);
      this.membersCache.delete(meta.code);
      this.ctx.storage.sql.exec("DELETE FROM rooms WHERE code = ?", meta.code);
      for (const [sid, peer] of peers) {
        if (sid > 1 && peer !== ws) {
          try {
            this.setMeta(peer, { seat: 0, code: "", addr: "", connectedAt: 0 });
            peer.close(1001, "host left");
          } catch {}
        }
      }
    } else {
      const hostWs = peers.get(1);
      if (hostWs && hostWs !== ws) {
        this.safeSend(hostWs, control("left", { seat: meta.seat }));
      }
    }
  }

  async webSocketClose(ws, code, reason, _wasClean) {
    this.cleanup(ws);
    const closeCode = code === 1005 || code === 1006 || code === 1015 ? 1000 : code;
    try {
      ws.close(closeCode, reason || "");
    } catch {}
  }

  async webSocketError(ws, _error) {
    this.cleanup(ws);
  }
}

export default {
  async fetch(request, env) {
    const id = env.RELAY.idFromName(ROOM_OBJECT_NAME);
    const stub = env.RELAY.get(id);
    return stub.fetch(request);
  },
};
