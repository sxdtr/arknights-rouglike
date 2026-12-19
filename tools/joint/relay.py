"""Self-hosted room directory and in-memory WebSocket relay for Joint Operation.

Python 3.11+, websockets 17.4. Only the creator simulates the dungeon.
The relay assigns seats. No incoming frame may choose its sender or execute code.
"""
import argparse
import asyncio
import json
import secrets
import ssl
import time
from collections import defaultdict
from dataclasses import dataclass, field

from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed

VERSION = 110
MAX_ROOM = 4
MAX_FRAME = 196608
rooms = {}
attempts = defaultdict(list)
connections = set()


def control(op, **fields):
    return json.dumps(dict(op=op, v=VERSION, **fields), separators=(",", ":"))


@dataclass
class Room:
    code: str
    peers: dict = field(default_factory=dict)
    locked: bool = False
    since: float = field(default_factory=time.monotonic)


def allocate():
    for _ in range(128):
        code = f"{secrets.randbelow(1000000):06}"
        if code not in rooms:
            return Room(code)


def allowed(address):
    now = time.monotonic()
    if len(attempts) > 2048:
        for addr, entries in list(attempts.items()):
            if not entries or entries[-1] < now - 60:
                del attempts[addr]
    if address not in attempts and len(attempts) > 4096:
        return False
    history = [t for t in attempts[address] if t > now - 60]
    if len(history) >= 40:
        return False
    attempts[address] = history + [now]
    return True


async def reject(ws, why):
    await ws.send(control("error", reason=why))
    await ws.close(1008, why)


async def send(ws, msg):
    # Never let one slow phone stall the entire room.
    if ws is None:
        return
    if ws.transport.get_write_buffer_size() > 512 * 1024:
        if isinstance(msg, bytes) and msg[1:2] == b"S":
            return
    try:
        await asyncio.wait_for(ws.send(msg), timeout=3)
    except (TimeoutError, ConnectionClosed):
        await ws.close()


async def handle(ws, limit):
    room, seat = None, 0
    try:
        if len(connections) >= 5 * limit + 16:
            return await reject(ws, "busy")
        connections.add(ws)
        if not allowed(ws.remote_address[0]):
            return await reject(ws, "limit")
        raw = await asyncio.wait_for(ws.recv(), timeout=6)
        if not isinstance(raw, str) or len(raw) > 256:
            return await reject(ws, "bad")
        hello = json.loads(raw)
        if not isinstance(hello, dict) or hello.get("v") != VERSION:
            return await reject(ws, "version")
        if hello.get("op") == "host":
            if len(rooms) >= limit:
                return await reject(ws, "busy")
            room = allocate()
            if not room:
                return await reject(ws, "busy")
            seat = 1
            rooms[room.code] = room
        elif hello.get("op") == "join":
            code = hello.get("code")
            if not isinstance(code, str) or len(code) != 6 or not code.isascii() or not code.isdecimal():
                return await reject(ws, "code")
            room = rooms.get(code)
            if not room:
                return await reject(ws, "missing")
            if room.locked:
                return await reject(ws, "playing")
            seat = next((i for i in range(2, MAX_ROOM + 1) if i not in room.peers), 0)
            if not seat:
                return await reject(ws, "full")
        else:
            return await reject(ws, "bad")

        room.peers[seat] = ws
        await ws.send(control("welcome", seat=seat, code=room.code))
        if seat != 1:
            await send(room.peers.get(1), control("enter", seat=seat))
        start, count, amount = time.monotonic(), 0, 0
        async for packet in ws:
            if room.peers.get(seat) is not ws or rooms.get(room.code) is not room:
                return
            now = time.monotonic()
            if now - start >= 1:
                start, count, amount = now, 0, 0
            count += 1
            amount += len(packet)
            if count > 180 or amount > (3200000 if seat == 1 else 64000):
                return await reject(ws, "limit")
            if isinstance(packet, str):
                if len(packet) > 128 or seat != 1:
                    return await reject(ws, "bad")
                msg = json.loads(packet)
                if type(msg) is not dict:
                    return await reject(ws, "bad")
                if msg.get("op") == "lock":
                    room.locked = True
                elif msg.get("op") == "deny" and type(msg.get("seat")) is int and msg["seat"] in (2, 3, 4):
                    target = room.peers.get(msg["seat"])
                    if target:
                        await reject(target, "playing")
                else:
                    return await reject(ws, "bad")
                continue
            if len(packet) < 3 or len(packet) > MAX_FRAME or (seat != 1 and len(packet) > 1024):
                return await reject(ws, "bad")
            dest = packet[0]
            if seat != 1 and (dest != 1 or packet[1:2] != b"J"):
                return await reject(ws, "bad")
            if seat == 1 and (dest not in (0, 2, 3, 4) or packet[1:2] not in (b"J", b"S")):
                return await reject(ws, "bad")
            stamped = bytes([seat]) + packet[1:]
            if dest:
                await send(room.peers.get(dest), stamped)
            else:
                for sid, client in tuple(room.peers.items()):
                    if sid > 1:
                        await send(client, stamped)
    except (ConnectionClosed, TimeoutError, ValueError, RecursionError):
        pass
    finally:
        connections.discard(ws)
        if room and seat and room.peers.get(seat) is ws:
            del room.peers[seat]
            if seat == 1:
                rooms.pop(room.code, None)
                peers = list(room.peers.values())
                room.peers.clear()
                await asyncio.gather(*(p.close(1001, "host left") for p in peers), return_exceptions=True)
            elif 1 in room.peers:
                await send(room.peers[1], control("left", seat=seat))


async def run(args):
    tls = None
    if args.cert:
        tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        tls.load_cert_chain(args.cert, args.key)
    async with serve(lambda ws: handle(ws, args.rooms), args.bind, args.port,
                     ssl=tls, max_size=MAX_FRAME, max_queue=16, compression=None,
                     open_timeout=7, close_timeout=2, ping_interval=10,
                     ping_timeout=20, server_header=None) as server:
        protocol = "wss" if tls else "ws"
        print(f"Joint Operation v1.0.10 | {protocol}://{args.bind}:{server.sockets[0].getsockname()[1]} | max {args.rooms} rooms", flush=True)
        print("Use this computer's reachable IP or domain in both clients. Ctrl+C stops the relay.", flush=True)
        await server.serve_forever()


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--bind", default="0.0.0.0")
    cli.add_argument("--port", type=int, default=27873)
    cli.add_argument("--rooms", type=int, default=32)
    cli.add_argument("--cert", help="PEM certificate chain for WSS")
    cli.add_argument("--key", help="PEM private key for WSS")
    params = cli.parse_args()
    if bool(params.cert) != bool(params.key) or not 1 <= params.rooms <= 512 or not 0 <= params.port <= 65535:
        cli.error("provide cert and key together, valid port and 1..512 rooms")
    try:
        asyncio.run(run(params))
    except KeyboardInterrupt:
        print("Stopped.")
