extends RefCounted
## Small client/server transport. Seat numbers are assigned by a socket owner,
## never read from gameplay commands. LAN discovery is separate from gameplay.
const VERSION = 110
const PORT = 27871
const DISCOVERY = 27872
const RELAY = 27873
const DEFAULT_RELAY = "wss://afterlight-joint-relay.184259010.workers.dev"
const QUERY = "XZXY/110?"
const JSON_PACKET = 74
const STATE_PACKET = 83
const MAX_FRAME = 196608
const WHY = {
	"missing":"找不到该房间，请核对同盟密钥与服务地址",
	"code":"同盟密钥有误，请向房主确认六位数字",
	"playing":"该房间已开始行动", "full":"该房间四个席位均已占用",
	"limit":"请求过于频繁，请稍后再试", "busy":"服务繁忙，请稍后再试",
	"version":"游戏与房间版本不一致", "bad":"联机数据格式不兼容"
}
var mode = ""
var seat = 0
var code = ""
var locked = false
var level = 0
var events = []
var rooms = {}
var server:TCPServer
var discovery:PacketPeerUDP
var scan:PacketPeerUDP
var peer:WebSocketPeer
var incoming = []
var dialing = false
var sent_hello = false
var deadline = 0
var next_ping = 0
var bind_ip = "0.0.0.0"
var host_port = PORT
var attempts = {}
var room_tag = ""
var warning = ""

static func endpoint(value:String,default_port:int) -> String:
	var url = value.strip_edges()
	if url.is_empty() or url.length() > 220 or " " in url or "@" in url or "#" in url or "?" in url or "\\" in url:
		return ""
	if not "://" in url:
		url = "ws://" + url
	if not (url.begins_with("ws://") or url.begins_with("wss://")):
		return ""
	var prefix = url.split("://",true,1)[0] + "://"
	var rest = url.substr(prefix.length())
	var domain = rest.get_slice("/",0)
	var path = rest.substr(domain.length())
	var host = domain
	var port = 443 if prefix == "wss://" else default_port
	if domain.begins_with("["):
		var end = domain.find("]")
		if end < 2 or not domain.substr(1,end-1).is_valid_ip_address():
			return ""
		host = domain.left(end+1)
		if domain != host:
			if not domain.substr(end+1).begins_with(":"):
				return ""
			if not domain.substr(end+2).is_valid_int():
				return ""
			port = domain.substr(end+2).to_int()
	else:
		host = domain.get_slice(":",0)
		if domain.contains(":"):
			var val = domain.get_slice(":",1)
			if not val.is_valid_int() or domain.count(":") != 1:
				return ""
			port = val.to_int()
		for ch in host:
			if not ch.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789.-_":
				return ""
	if host.is_empty() or port < 1 or port > 65535:
		return ""
	return "%s%s:%d%s" % [prefix,host,port,path]

static func valid_code(s:String) -> bool:
	return s.length() == 6 and s.is_valid_int() and s == "%06d" % s.to_int() and not s.begins_with("-")

static func addresses() -> Array:
	var result = []
	if not OS.has_feature("web"):
		for ip in IP.get_local_addresses():
			if ":" in ip or ip.begins_with("127.") or ip.begins_with("169.254."):
				continue
			if ip.begins_with("192.168."):
				result.push_front(ip)
			else:
				result.append(ip)
	if result.is_empty():
		result.append("127.0.0.1")
	return result

func socket(is_server=false) -> WebSocketPeer:
	var ws = WebSocketPeer.new()
	if not OS.has_feature("web"):
		ws.heartbeat_interval = 5.0
	ws.inbound_buffer_size = 16384 if is_server else 1048576
	ws.outbound_buffer_size = 1048576
	ws.max_queued_packets = 96
	return ws

func listen(kind:String,difficulty:int) -> String:
	close()
	if OS.has_feature("web"):
		return "网页版请使用同盟服务创建，或用客户端开设直连房间"
	server = TCPServer.new()
	if server.listen(host_port,bind_ip) != OK:
		return "端口 %d 正在使用，请关闭其他房间后重试" % host_port
	mode = kind
	level = difficulty
	seat = 1
	code = "%06d" % (Crypto.new().generate_random_bytes(4).decode_u32(0) % 1000000)
	if mode == "lan":
		room_tag = Crypto.new().generate_random_bytes(6).hex_encode()
		discovery = PacketPeerUDP.new()
		if discovery.bind(DISCOVERY,bind_ip) != OK:
			discovery = null
			warning = "无法广播房间，请让队友使用地址加入"
	return ""

func connect_room(kind:String,address:String,key:String,creating=false) -> String:
	close()
	var url = endpoint(address,RELAY if kind == "relay" else PORT)
	if url == "":
		return "请填写有效的 IP 或 ws / wss 地址"
	if kind != "lan" and not creating and not valid_code(key):
		return "请输入房主提供的六位数字密钥"
	mode = kind
	code = key
	dialing = creating
	peer = socket()
	if peer.connect_to_url(url) != OK:
		close()
		return "无法连接该地址，请检查网络与端口"
	deadline = Time.get_ticks_msec() + 9000
	return ""

func start_scan():
	close()
	if OS.has_feature("web"):
		warning = "浏览器无法广播搜索，请输入房主地址"
		return
	scan = PacketPeerUDP.new()
	if scan.bind(0,bind_ip) != OK:
		warning = "搜索端口不可用，请输入房主地址"
		scan = null
		return
	scan.set_broadcast_enabled(true)
	next_ping = 0

func udp_tick(now:int):
	if discovery and not locked:
		for i in mini(discovery.get_available_packet_count(),16):
			var data = discovery.get_packet()
			if data != QUERY.to_ascii_buffer():
				continue
			var address = discovery.get_packet_ip()
			var port = discovery.get_packet_port()
			if discovery.set_dest_address(address,port) == OK:
				var count = 1
				for c in incoming:
					if c.seat > 1:
						count += 1
				discovery.put_packet(("%s|%d|%d|%d|%s" % [QUERY,host_port,level,count,room_tag]).to_ascii_buffer())
	if not scan:
		return
	if now >= next_ping:
		next_ping = now + 1200
		var targets = ["127.0.0.1"]
		if bind_ip == "0.0.0.0":
			targets.append("255.255.255.255")
		for ip in targets:
			if scan.set_dest_address(ip,DISCOVERY) == OK:
				scan.put_packet(QUERY.to_ascii_buffer())
	for i in mini(scan.get_available_packet_count(),32):
		var data = scan.get_packet()
		if data.size() > 64 or scan.get_packet_port() != DISCOVERY:
			continue
		var fields = data.get_string_from_ascii().split("|")
		if fields.size() != 5 or fields[0] != QUERY or not fields[1].is_valid_int():
			continue
		var address = scan.get_packet_ip() + ":" + fields[1]
		var duplicate = false
		for entry in rooms.keys():
			if entry != address and rooms[entry].tag == fields[4]:
				if entry.begins_with("127."):rooms.erase(entry)
				else:duplicate = true
		if not duplicate and (rooms.size() < 32 or rooms.has(address)):
			rooms[address] = {"tag":fields[4],"level":clampi(fields[2].to_int(),0,18),"count":clampi(fields[3].to_int(),1,4),"last":now}
	for address in rooms.keys():
		if now - rooms[address].last > 3900:
			rooms.erase(address)

func lock_room():
	locked = true
	if discovery:
		discovery.close()
		discovery = null
	if peer:
		peer.send_text('{"op":"lock"}')

func deny(id:int):
	if peer:
		peer.send_text(JSON.stringify({"op":"deny","seat":id}))
	else:
		for client in incoming:
			if client.seat == id:
				refuse(client,"playing")

func close():
	if server and server.is_listening():
		server.stop()
	server = null
	for item in incoming:
		item.ws.close(1000)
	incoming.clear()
	if peer:
		peer.close(1000)
		peer = null
	for udp in [discovery,scan]:
		if udp:
			udp.close()
	scan = null
	discovery = null
	rooms.clear()
	events.clear()
	sent_hello = false
	locked = false
	deadline = 0
	warning = ""
	seat = 0
	code = ""
	mode = ""
	attempts.clear()

func fail(reason:String):
	close()
	events.append({"op":"closed","reason":reason})

func send_json(target:int,msg:Dictionary):
	transmit(target,JSON_PACKET,JSON.stringify(msg).to_utf8_buffer())

func transmit(target:int,kind:int,data:PackedByteArray):
	if data.size()+2 > MAX_FRAME or seat == 0:
		return
	var frame = PackedByteArray([target,kind])
	frame.append_array(data)
	if peer:
		write_frame(peer,frame,kind)
	else:
		frame[0] = 1
		for c in incoming:
			if c.seat > 1 and (target == 0 or target == c.seat):
				write_frame(c.ws,frame,kind)

func write_frame(ws:WebSocketPeer,frame:PackedByteArray,kind:int):
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if kind == STATE_PACKET and ws.get_current_outbound_buffered_amount() > 180000:
		return
	ws.put_packet(frame)

func receive(frame:PackedByteArray,source:int):
	if frame.size() < 3 or frame.size() > MAX_FRAME:
		return
	if source > 1 and (frame.size() > 1024 or frame[1] != JSON_PACKET):
		return
	if frame[1] == STATE_PACKET and source == 1:
		events.append({"op":"snapshot","data":frame.slice(2)})
	elif frame[1] == JSON_PACKET and frame.size() < 8192:
		var msg = JSON.parse_string(frame.slice(2).get_string_from_utf8())
		if msg is Dictionary and msg.get("op") is String:
			events.append({"op":"message","from":source,"data":msg})

func poll():
	var now = Time.get_ticks_msec()
	if discovery or scan:
		udp_tick(now)
	if server and server.is_listening():
		poll_server(now)
	if peer:
		poll_client(now)

func poll_client(now:int):
	peer.poll()
	if peer.get_ready_state() == WebSocketPeer.STATE_OPEN and not sent_hello:
		sent_hello = true
		if not OS.has_feature("web"):peer.set_no_delay(true)
		peer.send_text(JSON.stringify({"op":"host" if dialing else "join","code":code,"v":VERSION}))
	for i in mini(peer.get_available_packet_count(),96):
		var packet = peer.get_packet()
		if peer.was_string_packet():
			if packet.size() > 512:
				fail(WHY.bad)
				return
			var m = JSON.parse_string(packet.get_string_from_utf8())
			if not m is Dictionary or m.get("v") != VERSION:
				fail(WHY.version)
				return
			var op = m.get("op","")
			if op == "error":
				fail(WHY.get(m.get("reason",""),WHY.bad))
				return
			if not ((m.get("seat") is float or m.get("seat") is int) and m.seat >= 1 and m.seat <= 4 and int(m.seat) == m.seat):
				fail(WHY.bad)
				return
			var id = int(m.seat)
			if op == "welcome" and seat == 0 and (id == 1) == dialing:
				seat = id
				code = str(m.get("code",""))
				deadline = 0
				events.append({"op":"welcome"})
			elif op in ["enter","left"] and seat == 1 and id >= 2:
				events.append({"op":op,"seat":id})
		elif seat > 0 and packet.size() >= 3:
			if (seat > 1 and packet[0] == 1) or (seat == 1 and packet[0] in [2,3,4]):
				receive(packet,packet[0])
	if peer.get_ready_state() == WebSocketPeer.STATE_CLOSED or (deadline > 0 and now > deadline):
		# Let the application consume an already delivered result before disconnect.
		if not events.is_empty() and seat > 0:return
		var why = peer.get_close_reason() if peer.get_ready_state()==WebSocketPeer.STATE_CLOSED else ""
		fail(WHY.get(why,"房间已关闭或网络连接中断" if seat > 0 else "无法连接，请检查地址、端口和服务是否启动"))

func refuse(c:Dictionary,reason:String):
	c.ws.send_text(JSON.stringify({"v":VERSION,"op":"error","reason":reason}))
	c.ws.close(1008,reason)
	c.refused = true

func accept_hello(c:Dictionary,packet:PackedByteArray):
	if not c.ws.was_string_packet() or packet.size() > 256:
		refuse(c,"bad")
		return
	var m = JSON.parse_string(packet.get_string_from_utf8())
	if not m is Dictionary or m.get("op") != "join" or m.get("v") != VERSION:
		refuse(c,"version")
		return
	if locked:
		refuse(c,"playing")
		return
	if mode == "direct" and m.get("code") != code:
		refuse(c,"code")
		return
	var free = [2,3,4]
	for other in incoming:
		free.erase(other.seat)
	if free.is_empty():
		refuse(c,"full")
		return
	c.ws.set_no_delay(true)
	c.seat = free[0]
	c.ws.send_text(JSON.stringify({"op":"welcome","v":VERSION,"seat":c.seat,"code":code}))
	events.append({"op":"enter","seat":c.seat})

func poll_server(now:int):
	for key in attempts.keys():
		if now - attempts[key].since > 60000:
			attempts.erase(key)
	for i in 8:
		if not server.is_connection_available():
			break
		var stream = server.take_connection()
		var ip = stream.get_connected_host()
		if incoming.size() > 12 or (not attempts.has(ip) and attempts.size() >= 128):
			stream.disconnect_from_host()
			continue
		if not attempts.has(ip):
			attempts[ip] = {"since":now,"count":0}
		attempts[ip].count += 1
		if attempts[ip].count > 40:
			stream.disconnect_from_host()
			continue
		var ws = socket(true)
		if ws.accept_stream(stream) == OK:
			incoming.append({"ws":ws,"seat":0,"since":now,"count":0,"time":now,"refused":false})
	for c in incoming.duplicate():
		var ws = c.ws
		ws.poll()
		if now-c.time >= 1000:
			c.time = now
			c.count = 0
		for i in mini(ws.get_available_packet_count(),64):
			var packet = ws.get_packet()
			if c.refused:
				break
			c.count += 1
			if c.count > 150:
				refuse(c,"limit")
				break
			if c.seat == 0:
				accept_hello(c,packet)
			elif not ws.was_string_packet() and packet.size() >= 3 and packet[0] == 1:
				receive(packet,c.seat)
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED or ((c.seat == 0 or c.refused) and now-c.since > 6000):
			if c.seat:
				events.append({"op":"left","seat":c.seat})
			incoming.erase(c)
