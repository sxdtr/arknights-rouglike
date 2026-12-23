extends RefCounted
## Lobby, authoritative roster and match lifecycle shared by all transports.
const Link=preload("res://scripts/joint/link.gd")
const World=preload("res://scripts/joint/world.gd")
const Codec=preload("res://scripts/joint/codec.gd")
const Field=preload("res://scripts/joint/field.gd")
const D=preload("res://scripts/data.gd")
const STORE="user://joint.cfg"
const VACANT=-2
const PICKING=-1
const STAT_KEYS=["started","cleared","wins","highest","deepest","rescues","full_party"]
var game
var net=Link.new()
var codec=Codec.new()
var world
var field
var locked_level=-1
var picked=[-2,-2,-2,-2]
var ready=[false,false,false,false]
var page=""
var dialog=""
var report={}
var stats={}
var service_address=Link.DEFAULT_RELAY
var direct_address=""
var notice=""
var notice_time=0.0
var pending=false
var pending_age=0.0
var heartbeat=0.0
var idle=0.0
var wait_delta=0.0
var update_delta=0.0
var frame_rate=20.0
var time=0.0
var age=0.0
var last_epoch=-1
var current_track=""
var round_trip=-1
var difficulty=0
var mode=""
var address_choices=[]
var address_index=0

# A pause is a barrier for all connected seats, including incapacitated ones.
# "turn" changes at both edges, so delayed votes cannot affect another pause.
var pause_turn=0
var waiting=[]
var pause_seats=0
var paused:bool:
	get:return not waiting.is_empty()

func reset_pause():
	waiting=[]
	pause_turn=0
	pause_seats=0

func request_pause():
	if page=="fight" and not paused:
		command({"op":"pause","turn":pause_turn})

func vote_continue():
	if page=="fight" and paused:
		command({"op":"continue","turn":pause_turn,"ready":net.seat in waiting})

func pause_info():
	return {"op":"paused","turn":pause_turn,"waiting":waiting,"seats":pause_seats}

func pause_command(id:int,m:Dictionary):
	if world==null or not world.members.has(id) or m.get("turn")!=pause_turn:return
	if m.op=="pause":
		if paused:return
		waiting=world.members.keys()
	elif m.op=="continue" and paused and m.get("ready") is bool:
		if m.ready:waiting.erase(id)
		elif id not in waiting:
			waiting.append(id)
			waiting.sort()
		else:return
	else:return
	share_pause()

func share_pause():
	pause_seats=world.members.size()
	var changed=paused!=world.paused
	if changed:
		pause_turn+=1
		world.set_paused(paused)
		# Send the final simulation frame before stopping periodic snapshots.
		if paused:publish(true)
		field.sync_pause()
		wait_delta=0
	net.send_json(0,pause_info())
	if changed and not paused:publish(true)
	field.queue_redraw()

func receive_pause(m):
	if page!="fight" or field==null or not World.number(m.get("turn"),pause_turn,1e9):return
	if not m.get("waiting") is Array or not World.number(m.get("seats"),1,4):return
	if m.waiting.size()>m.seats or int(m.turn)!=m.turn or int(m.seats)!=m.seats:return
	var seats=[]
	for id in m.waiting:
		if not World.number(id,1,4) or int(id)!=id or int(id) in seats:return
		seats.append(int(id))
	if (int(m.turn)%2==1)!= (not seats.is_empty()):return
	var changed=paused!= (not seats.is_empty())
	waiting=seats
	pause_seats=int(m.seats)
	pause_turn=int(m.turn)
	if changed:
		field.sync_pause()
		wait_delta=0
	field.queue_redraw()

func init(g):
	game=g
	var cfg=ConfigFile.new()
	if game.pref_enabled and FileAccess.file_exists(STORE):cfg.load(STORE)
	for key in STAT_KEYS:
		var value=cfg.get_value("stats",key,0)
		stats[key]=maxi(0,value) if value is int else 0
	service_address=str(cfg.get_value("net","relay",Link.DEFAULT_RELAY)).strip_edges().left(200)
	if service_address.is_empty():service_address=Link.DEFAULT_RELAY
	direct_address=str(cfg.get_value("net","direct","")).left(200)

func store_prefs():
	if not game.pref_enabled:return
	var cfg=ConfigFile.new()
	cfg.set_value("net","relay",service_address)
	cfg.set_value("net","direct",direct_address)
	for key in STAT_KEYS:cfg.set_value("stats",key,stats[key])
	if cfg.save(STORE+".tmp")!=OK or DirAccess.rename_absolute(STORE+".tmp",STORE)!=OK:
		note("本机联机记录写入失败")

func local_sound(key,gain=-10.0):
	if game.sounds.has(key):game.sound(key,gain)

func note(s):
	notice=s
	notice_time=3.6

func go(name):
	page=name
	age=0
	dialog=""
	notice_time=0

func ask_exit():
	dialog="exit"

func sync_music():
	game.music.switch_to(current_track if field!=null and current_track!="" else "joint_lobby")

func shutdown():
	reset_pause()
	if field!=null:
		field.session=null
		field.hide()
		field.queue_free()
		field=null
	if world!=null:
		world.close()
		world=null
	net.close()
	locked_level=-1
	pending=false
	pending_age=0.0
	idle=0.0
	heartbeat=0.0
	last_epoch=-1
	current_track=""
	round_trip=-1
	picked.fill(VACANT)
	ready.fill(false)
	game.touch.reset()

func leave(reason=""):
	if game.state in ["settings","layout"]:
		game.editor.cancel_drag()
		game.transition("joint")
	shutdown()
	go("radar")
	sync_music()
	if not reason.is_empty():note(reason)

func connection_error(reason):
	leave(reason)

func create_room(address=""):
	if locked_level>=0 or pending or page!="wheel":return
	if difficulty<0 or difficulty>game.difficulty.highest or difficulty>18:
		note("该难度尚未解锁，请先完成上一档陷阵协议")
		return
	var err=""
	if mode=="relay":
		err=net.connect_room(mode,address,"",true)
	else:
		err=net.listen(mode,difficulty)
	if not err.is_empty():
		note(err)
		return
	locked_level=difficulty
	if mode=="relay":
		pending=true
		pending_age=0
	else:
		host_ready()

func host_ready():
	address_choices=Link.addresses()
	address_index=0
	picked[0]=PICKING
	ready.fill(false)
	pending=false
	go("room")
	local_sound("gate")
	if not net.warning.is_empty():note(net.warning)

func join_room(address,key=""):
	if pending or locked_level>=0:return
	var err=net.connect_room(mode,address,key)
	if not err.is_empty():
		note(err)
		if mode=="lan":net.start_scan()
		return
	pending=true
	pending_age=0

func players():
	return 4-picked.count(VACANT)

func can_start():
	if page!="room" or players()<2 or picked[0]<0:return false
	for i in range(1,4):
		if picked[i]!=VACANT and (picked[i]<0 or not ready[i]):return false
	return true

func sync_roster():
	net.send_json(0,{"op":"roster","pick":picked,"ready":ready,"level":locked_level})

func pick(operator:int):
	if page!="room" or net.seat<1:return
	if ready[net.seat-1]:
		note("请先取消准备")
		return
	if picked.has(operator) and picked[net.seat-1]!=operator:
		note("该干员已由 P%d 选择"%(picked.find(operator)+1))
		return
	command({"op":"pick","id":operator})
	local_sound("step")

func confirm_room():
	if page!="room" or net.seat<1:return
	if picked[net.seat-1]<0:
		note("请先在右侧选择一名干员")
	elif net.seat==1:
		if can_start():launch()
		else:note("需要至少 2 人，且所有队友均已准备")
	else:
		command({"op":"ready","value":not ready[net.seat-1]})

func command(m):
	if net.seat==1:authority(1,m)
	elif net.seat>1:net.send_json(1,m)

func authority(id,m):
	if id<1 or id>4 or picked[id-1]==VACANT:return
	if m.op=="ping" and World.number(m.get("t"),0,1.0e16):
		net.send_json(id,{"op":"pong","t":m.t})
		if page=="fight" and m.get("turn")!=pause_turn:net.send_json(id,pause_info())
		return
	if page=="fight" and m.op in ["pause","continue"]:
		pause_command(id,m)
		return
	if page=="fight" and m.op=="input":
		if not paused:world.input(id,m)
		return
	if page!="room":return
	var index=id-1
	match m.op:
		"pick":
			if ready[index] or not World.number(m.get("id"),0,D.HEROES.size()-1) or int(m.id)!=m.id:return
			var op=int(m.id)
			if picked.has(op) and picked[index]!=op:
				if id>1:net.send_json(id,{"op":"taken"})
				return
			picked[index]=op
			ready[index]=false
		"ready":
			if id==1 or picked[index]<0 or not m.get("value") is bool:return
			ready[index]=m.value
		_:return
	sync_roster()

func apply_roster(m):
	if page=="fight" or page=="result":return
	if not Codec.slots(m.get("pick"),4) or not Codec.slots(m.get("ready"),4) or not World.number(m.get("level"),0,18):return
	if locked_level>=0 and locked_level!=m.level:return
	var roster=[]
	for i in 4:
		var value=m.pick[i]
		if not World.number(value,VACANT,D.HEROES.size()-1) or not m.ready[i] is bool or int(value)!=value:return
		if value>=0 and int(value) in roster:return
		roster.append(int(value))
	if roster[net.seat-1]==VACANT or roster[0]==VACANT:return
	picked=roster
	ready=m.ready
	if pending:
		pending=false
		locked_level=int(m.level)
		go("room")
		local_sound("gate")

func launch():
	if net.seat!=1 or locked_level<0 or not can_start():return
	net.lock_room()
	world=World.new()
	world.begin(picked,locked_level,game.tier_pools)
	sync_roster()
	net.send_json(0,{"op":"start"})
	open_field()
	publish(true)

func open_field():
	if page!="room" or not can_start():return
	reset_pause()
	go("fight")
	round_trip=0 if net.seat==1 else -1
	field=Field.new()
	field.setup(self,game.touch,net.seat,locked_level)
	game.add_child(field)
	stats.started+=1
	if players()==4:stats.full_party+=1
	store_prefs()
	last_epoch=-1
	wait_delta=0
	update_delta=0

func show_frame(data):
	if field==null:return
	if not field.frame.is_empty() and data.tick<=field.frame.tick:return
	field.accept(data)
	for key in data.sounds:
		if World.number(data.sounds[key],-72,0):local_sound(key,data.sounds[key])
	var boss=field.room.kind=="boss" and not field.room.cleared
	var track="theme_%d_%s"%[field.zone+1,"boss" if boss else "field"]
	if current_track!=track:
		current_track=track
		sync_music()
	last_epoch=data.epoch

func publish(force=false):
	var data=codec.capture(world)
	if force or update_delta+0.000001>=1.0/frame_rate:
		update_delta=maxf(0.0,update_delta-1.0/frame_rate) if not force else 0.0
		var packed=Codec.encode(data)
		if packed.size()<=Link.MAX_FRAME-2 and not packed.is_empty():
			net.transmit(0,Link.STATE_PACKET,packed)
		world.sounds.clear()
	else:
		data.sounds={}
	show_frame(data)

func finish(summary):
	if page!="fight":return
	report=summary
	stats.cleared+=int(report.cleared)
	stats.deepest=maxi(stats.deepest,int(report.depth))
	if report.win:
		stats.wins+=1
		stats.highest=maxi(stats.highest,locked_level)
	for row in report.rows:
		if int(row[0])==net.seat:stats.rescues+=int(row[3])
	store_prefs()
	if field!=null:
		field.hide()
		field.session=null
		field.queue_free()
		field=null
	if world!=null:
		world.close()
		world=null
	game.touch.reset()
	current_track=""
	sync_music()
	go("result")
	local_sound("clear" if summary.win else "over")

func guest_message(m):
	idle=0.0
	match m.op:
		"roster":apply_roster(m)
		"taken":note("该干员刚被队友选中，请重新选择")
		"start":open_field()
		"paused":receive_pause(m)
		"pong":
			if World.number(m.get("t"),0,Time.get_ticks_msec()):
				round_trip=clampi(Time.get_ticks_msec()-int(m.t),0,9999)
		"result":
			if not m.get("win") is bool or not World.number(m.get("depth"),1,D.total_floors()) or not World.number(m.get("seconds"),0,1e8) or not World.number(m.get("cleared"),0,9999):return
			if not m.get("rows") is Array or m.rows.size()>4:return
			for row in m.rows:
				if not Codec.slots(row,5):return
				for val in row:
					if not World.number(val,0,1e8):return
				if row[1]>=D.HEROES.size() or row[0]<1 or row[0]>4:return
			finish(m)

func service(dt):
	if page=="result":
		net.poll()
		net.events.clear()
		return
	net.poll()
	var batch=net.events
	net.events=[]
	for i in batch.size():
		var e=batch[i]
		# A stalled render frame can queue several full, independent snapshots.
		# Only the last one in a run can be displayed. Never drop control events.
		if e.op=="snapshot" and i+1<batch.size() and batch[i+1].op=="snapshot":continue
		match e.op:
			"closed":
				connection_error(e.reason)
				return
			"welcome":
				if net.seat==1:host_ready()
			"enter":
				if page!="room":
					net.deny(e.seat)
					continue
				picked[e.seat-1]=PICKING
				ready[e.seat-1]=false
				sync_roster()
				local_sound("step")
			"left":
				if picked[e.seat-1]==VACANT:continue
				picked[e.seat-1]=VACANT
				ready[e.seat-1]=false
				if world!=null:
					world.depart(e.seat)
					if paused:
						waiting.erase(e.seat)
						share_pause()
				elif page=="room":sync_roster()
				note("P%d 已离开房间"%e.seat)
			"message":
				if net.seat==1:authority(e.from,e.data)
				else:guest_message(e.data)
			"snapshot":
				if page=="fight":
					var data=Codec.decode(e.data)
					if codec.valid(data,picked,net.seat):
						idle=0
						show_frame(data)
	if net.seat>1:
		idle+=dt
		heartbeat-=dt
		if heartbeat<=0.0:
			net.send_json(1,{"op":"ping","t":Time.get_ticks_msec(),"turn":pause_turn})
			heartbeat=2.0
		if idle>14:leave("房主长时间没有响应，已断开连接")
	if pending:
		pending_age+=dt
		if pending_age>11:connection_error("等待房主响应超时，请确认地址和游戏版本")

func physics(dt):
	if page!="fight" or field==null or paused:return
	wait_delta-=dt
	if wait_delta<=0.0:
		field.send_command()
		wait_delta=0 if world!=null else 1.0/30.0
	if world==null:return
	world.tick(dt)
	if world.result!="":
		var summary=world.report()
		net.send_json(0,summary)
		finish(summary)
		return
	update_delta+=dt
	publish(world.epoch!=last_epoch)
