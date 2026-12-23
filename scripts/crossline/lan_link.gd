extends RefCounted
## One private table on a trusted LAN. Independent of Joint Action's wire format.
const PORT=27881
const DISCOVERY=27882
const QUERY="CROSSLINE/117?"
const PROTOCOL=117
const MAX_STATE=1048576
var server:TCPServer
var peer:WebSocketPeer
var udp:PacketPeerUDP
var hosting=false
var connected=false
var addresses=[]
var rooms={}
var alive=0
var ping_at=0
var scan_at=0
var error=""
var bind_ip="0.0.0.0"
var port=PORT
var discovery_port=DISCOVERY

func stop():
	if peer and peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
		peer.close(1000)
		peer.poll()
	if server:server.stop()
	if udp:udp.close()
	peer=null
	udp=null
	server=null
	rooms.clear()
	connected=false
	hosting=false
	error=""

func host():
	stop()
	if OS.has_feature("web"):
		error="浏览器无法建房，请用 Windows 或安卓创建房间"
		return
	server=TCPServer.new()
	if server.listen(port,bind_ip)!=OK:
		error="建房失败，端口 %d 正在使用"%port
		return
	hosting=true
	addresses=preload("res://scripts/joint/link.gd").addresses()
	udp=PacketPeerUDP.new()
	if udp.bind(discovery_port,bind_ip)!=OK:udp=null

func search():
	stop()
	if OS.has_feature("web"):return
	udp=PacketPeerUDP.new()
	if udp.bind(0,bind_ip)!=OK:
		udp=null
		return
	udp.set_broadcast_enabled(true)
	scan_at=0

func discover(now):
	if not udp:return
	if not hosting and now>=scan_at:
		scan_at=now+1100
		var targets=["127.0.0.1"]
		if bind_ip=="0.0.0.0":targets.append("255.255.255.255")
		for ip in targets:
			if udp.set_dest_address(ip,discovery_port)==OK:udp.put_packet(QUERY.to_ascii_buffer())
		for ip in rooms.keys():
			if now-rooms[ip]>4000:rooms.erase(ip)
	for i in mini(16,udp.get_available_packet_count()):
		var bytes=udp.get_packet()
		if bytes.size()>40:continue
		var msg=bytes.get_string_from_ascii()
		var ip=udp.get_packet_ip()
		if hosting:
			if msg==QUERY and not peer and udp.set_dest_address(ip,udp.get_packet_port())==OK:
				udp.put_packet((QUERY+str(port)).to_ascii_buffer())
		elif msg==QUERY+str(port) and udp.get_packet_port()==discovery_port and (ip in rooms or rooms.size()<16):
			rooms[ip]=now

func socket():
	var ws=WebSocketPeer.new()
	ws.inbound_buffer_size=16384 if hosting else MAX_STATE
	ws.outbound_buffer_size=MAX_STATE
	ws.max_queued_packets=32
	alive=Time.get_ticks_msec()
	ping_at=alive+3000
	return ws

func join_room(ip):
	if not ip.is_valid_ip_address() or ":" in ip or ip=="0.0.0.0" or ip=="255.255.255.255":
		error="请输入房主的 IPv4 地址"
		return
	stop()
	peer=socket()
	if peer.connect_to_url("ws://%s:%d"%[ip,port])!=OK:
		error="连接失败，请检查地址和网络"

func send(data):
	if not peer or not connected:return false
	data.v=PROTOCOL
	var msg=JSON.stringify(data,"",false)
	if msg.to_utf8_buffer().size()>=MAX_STATE or peer.send_text(msg)!=OK:
		error="发送失败，请重新连接"
		return false
	peer.poll()
	return true

func poll():
	var now=Time.get_ticks_msec()
	discover(now)
	if server and server.is_connection_available():
		var socket_stream=server.take_connection()
		if peer:socket_stream.disconnect_from_host()
		else:
			peer=socket()
			if peer.accept_stream(socket_stream)!=OK:peer=null
	var packets=[]
	if not peer:return packets
	peer.poll()
	if peer.get_ready_state()==WebSocketPeer.STATE_CLOSED or now-alive>(20000 if connected else 8000):
		error="对方已离开或连接中断" if connected else "连接失败，请核对房主地址与防火墙"
	elif peer.get_ready_state()==WebSocketPeer.STATE_OPEN:
		if not connected:
			connected=true
			alive=now
		if now>=ping_at:
			send({"op":"ping"})
			ping_at=now+3000
		for i in mini(8,peer.get_available_packet_count()):
			var frame=peer.get_packet()
			if not peer.was_string_packet() or frame.size()>(16384 if hosting else MAX_STATE):
				error="无效的对弈报文"
				break
			var msg=JSON.parse_string(frame.get_string_from_utf8())
			if not msg is Dictionary or msg.get("v")!=PROTOCOL or not msg.get("op") is String:
				error="对弈版本不一致，请双方使用 v1.1.7"
				break
			alive=now
			if msg.op!="ping":packets.append(msg)
	return packets
