extends SceneTree
const Link = preload("res://scripts/joint/link.gd")
var host = Link.new()
var client = Link.new()
var transport = "lan"
var stage=0
var address="127.0.0.1"
var start=0

func _initialize():
	if not OS.get_cmdline_user_args().is_empty():
		transport=OS.get_cmdline_user_args()[0]
	host.bind_ip = "127.0.0.1"
	client.bind_ip = "127.0.0.1"
	start=Time.get_ticks_msec()
	var err = host.connect_room("relay",address,"",true) if transport=="relay" else host.listen(transport,8)
	if err:
		print(err)
		quit(1)
	elif transport=="lan":
		client.start_scan()

func _process(_delta):
	host.poll()
	client.poll()
	if stage==0 and host.seat==1 and (transport!="lan" or client.rooms.size()):
		if transport=="lan":
			address=client.rooms.keys()[0]
			assert(client.rooms[address].level==8)
		assert(Link.valid_code(host.code))
		print("Host ready ",transport)
		var err = client.connect_room(transport,address,host.code)
		if err: print(err)
		stage=1
	for event in host.events:
		if event.op=="enter":
			assert(event.seat==2)
			host.send_json(0,{"op":"room","level":8})
		if event.op=="message":
			assert(event.from==2 and event.data.op=="ready")
			host.lock_room()
			host.transmit(2,83,PackedByteArray([1,2,3]))
		if event.op=="left" and stage==2:
			print("PASS ",transport)
			host.close()
			quit()
		if event.op=="closed":print(event)
	host.events.clear()
	for event in client.events:
		if event.op=="message":
			assert(event.data.level==8 and client.seat==2)
			client.send_json(1,{"op":"ready"})
		if event.op=="snapshot":
			assert(event.data==PackedByteArray([1,2,3]))
			client.close()
			stage=2
		if event.op=="closed":print(event)
	client.events.clear()
	if Time.get_ticks_msec()>10000+start:
		print("TIMEOUT ",stage," ",client.seat)
		quit(1)
	return false
