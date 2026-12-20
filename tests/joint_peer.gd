extends SceneTree
## Run from tests/joint_processes.py. All traffic is restricted to loopback.
var g
var u
var role
var transport
var room_file
var started
var stage=0
var first_frame=0
var position
var counter=0.0
var sent=false
var wrote=false
var began=0.0
var moved=false
var shot=false
var seen_result=false
var seat_id=0
var battle=false
var ended=false
var initial_count=0
var total=0
var pausing=-1
var vote=-1
var paused_at=-1.0
var frozen_step=-1
var running_at=-1.0
var party=[0,4,9,10]
var iberia=false
var kazimierz=false
var buff_seen=false
var tested_cast=false

func _initialize():call_deferred("setup")

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g._input(e)

func click(p):
	for pressed in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=p
		e.pressed=pressed
		g._input(e)

func setup():
	var args=OS.get_cmdline_user_args()
	role=args[0]
	transport=args[1]
	room_file=args[2]
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.muted=true
	g.smooth_camera=false
	started=Time.get_ticks_msec()
	iberia=args.has("--iberia")
	if iberia:party=[g.D.LODESTAR,g.D.IRENE,g.D.LUMEN,g.D.THORNS]
	kazimierz=args.has("--kazimierz")
	if kazimierz:
		party=[g.D.MLYNAR,g.D.NEARL,g.D.BLEMISHINE,g.D.FLAMETAIL]
		if transport!="lan":party[3 if transport=="direct" else 0]=g.D.FARTOOTH
	u=g.joint
	u.net.bind_ip="127.0.0.1"
	g.difficulty.highest=7 if role=="host" else 0
	g.difficulty.choice=0
	g.terminal.open(g)
	key(KEY_D)
	key(KEY_D)
	key(KEY_ENTER)
	click(u.PLAY.get_center())
	click(u.RADAR_BUTTONS[(0 if role=="host" else 1)+(0 if transport=="lan" else 2)].get_center())
	if transport=="direct":click(u.METHOD[1].get_center())
	if role=="host":
		if transport!="lan":
			u.addr.text="127.0.0.1"
			click(u.NET_SUBMIT.get_center())
		if u.page!="wheel":return fail("not on wheel")
		u.set_level(8)
		click(u.CREATE.get_center())
		if u.locked_level!=-1 or u.page!="wheel":return fail("locked preview became room")
		u.set_level(7)
		click(u.CREATE.get_center())
		u.set_level(0)
		if u.locked_level!=7:return fail("difficulty lock")
	else:
		if u.page!="address":return fail("no join form")

func fail(reason):
	if ended:return
	ended=true
	printerr("FAIL ",role," ",transport," ",reason," ",u.page," ",u.notice)
	quit(1)

func success():
	if ended:return
	ended=true
	print("PASS ",role," ",transport," P",seat_id," frames=",total," pause_turn=",u.pause_turn)
	g.free()
	quit()

func _process(delta):
	if u==null or ended:return false
	var elapsed=(Time.get_ticks_msec()-started)*0.001
	if elapsed>28:
		fail("timeout stage=%d"%stage)
		return false
	if u.page=="radar" and not seen_result:
		fail("disconnected")
		return false
	if u.page=="address" and transport!="lan" and not sent and FileAccess.file_exists(room_file):
		var name=FileAccess.get_file_as_string(room_file).strip_edges()
		if name.length()==6:
			u.addr.text="127.0.0.1"
			u.key_box.text=name
			click(u.NET_SUBMIT.get_center())
			sent=true
	if u.page=="address" and transport=="lan" and not sent and not u.net.rooms.is_empty():
		click(u.room_row(0).get_center())
		sent=true
	if u.page=="room":
		if iberia or kazimierz:
			u.scroll_goal=u.limit()
			u.grid_scroll=u.scroll_goal
		seat_id=u.net.seat
		if u.locked_level!=7:return fail("level sync")
		if not wrote and role=="host":
			click(u.op_box(party[0]).get_center())
			print("publishing code file ",room_file," at ",elapsed)
			var f=FileAccess.open(room_file,FileAccess.WRITE)
			if f==null:return fail(str(FileAccess.get_open_error()))
			f.store_string(u.net.code)
			f.close()
			wrote=true
			print("published ",FileAccess.file_exists(room_file))
		if role!="host" and stage==0:
			print("joined ",seat_id)
			# Submit the same operator even though the UI prevents this.
			u.net.send_json(1,{"op":"pick","id":party[0]})
			stage=1
		if role!="host" and stage==1 and u.notice.contains("选中"):
			if u.picked[seat_id-1]!=-1:return fail("duplicate accepted")
			click(u.op_box(party[seat_id-1]).get_center())
			stage=2
		if stage==2 and u.picked[seat_id-1]>=0:
			click(u.ROOM_ACTION.get_center())
			stage=3
		if role=="host" and u.players()==4 and u.can_start():
			if u.picked!=party:return fail("unexpected roster")
			click(u.ROOM_ACTION.get_center())
			for f in u.world.members.values():
				f.hurt_time=45.0
			for e in u.world.members[1].enemies:
				e.hp=1000000
				e.max=e.hp
			stage=4
	elif u.page=="fight" and not u.field.frame.is_empty():
		if not battle:
			began=elapsed
			battle=true
			position=u.field.player
			initial_count=u.field.enemies.size()
			if u.field.frame.team.size()!=4 or u.field.difficulty.level!=7:return fail("roster or level mismatch")
		total+=1
		var t=elapsed-began
		if u.paused:
			if u.field.state!="pause" or u.pause_seats!=4:return fail("wrong pause screen")
			if paused_at<0:
				paused_at=elapsed
				frozen_step=u.field.frame.tick
				key(KEY_D)
				if not u.field.pause_skills:return fail("skills page")
			if u.field.frame.tick!=frozen_step:return fail("simulation advanced while paused")
			if vote!=u.pause_turn and elapsed-paused_at>0.35+seat_id*0.14:
				vote=u.pause_turn
				key(KEY_ENTER)
			return false
		if paused_at>=0:
			if vote!=u.pause_turn-1:return fail("resumed before consent")
			paused_at=-1.0
			running_at=elapsed
		if running_at<0:running_at=elapsed
		if u.pause_turn<8 and (u.pause_turn>>1)+1==seat_id and pausing!=u.pause_turn and elapsed-running_at>0.45:
			pausing=u.pause_turn
			key(KEY_TAB if seat_id%2 else KEY_ESCAPE)
			return false
		if kazimierz and u.field.buffs[2]>0:buff_seen=true
		if (iberia or kazimierz) and shot and not tested_cast:
			tested_cast=true
			key(KEY_O)
		if t<0.25:Input.action_press("ui_right")
		else:Input.action_release("ui_right")
		if u.field.player.distance_to(position)>4:moved=true
		if u.field.attack_time>0:shot=true
		counter-=delta
		if counter<=0:
			counter=0.06
			u.command({"op":"input","view":"play","epoch":u.field.frame.epoch,"x":-1.0 if t>1 else 1.0,"y":0,"fire":true,"action":"attack","n":0})
			if stage!=5:
				if not kazimierz:key(KEY_U)
				stage=5
		if role=="host" and u.pause_turn==8 and elapsed-running_at>0.6:
			for f in u.world.members.values():f.hp=0
			stage=6
	elif u.page=="result":
		if kazimierz and not buff_seen:return fail("no ultimate in seat projection")
		if iberia and not tested_cast:return fail("Iberian skill input not exercised")
		if not moved or not shot or not battle:return fail("move=%s attack=%s"%[moved,shot])
		if u.pause_turn!=8:return fail("missing pause rounds")
		if u.report.rows.size()!=4 or u.report.win:return fail("bad result")
		seen_result=true
		counter+=delta
		if role!="host" or counter>0.8:success()
	return false
