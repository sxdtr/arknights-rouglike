extends SceneTree
## Keyboard, touch, modal routing, and the host-only roster lock.
var g
var u
var errors=0
var count=0
func _initialize():call_deferred("run")

func check(value,info):
	count+=1
	if not value:
		errors+=1
		printerr("FAIL ",info," at ",g.state," ",u.page,"/",u.dialog," ",u.notice)

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func finger(p,pressed,idx=1,cancel=false):
	var e=InputEventScreenTouch.new()
	e.position=p+g.touch.margin
	e.index=idx
	e.pressed=pressed
	e.canceled=cancel
	g._input(e)

func tap(box):
	finger(box.get_center(),true)
	finger(box.get_center(),false)

func slide(a,b):
	finger(a,true)
	var e=InputEventScreenDrag.new()
	e.index=1
	e.position=b+g.touch.margin
	g._input(e)
	finger(b,false)

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.smooth_camera=false
	g.pref_enabled=false
	u=g.joint
	u.net.bind_ip="127.0.0.1"
	u.net.host_port=29871
	var t=g.terminal
	t.open(g)
	key(KEY_D)
	check(t.mode==1,"crisis")
	key(KEY_D)
	check(t.mode==2 and t.MODES==[t.NORMAL,t.CONTRACT,t.JOINT,t.CROSSLINE,t.PRACTICE],"join tab")
	key(KEY_D)
	check(t.mode==3,"crossline")
	key(KEY_D)
	check(t.mode==4,"training")
	tap(t.JOINT_TAB)
	tap(t.TROPHY_BOX)
	check(g.touch.enabled and u.dialog=="stats","touch stats")
	key(KEY_ESCAPE)
	check(g.state=="terminal" and t.mode==2,"stats back")
	tap(t.MAIN)
	check(u.page=="cover","cover")
	tap(u.STATS)
	tap(u.CLOSE)
	check(u.page=="cover" and u.dialog=="","close stats")
	key(KEY_ENTER)
	check(u.page=="radar","keyboard to radar")
	tap(u.HELP)
	key(KEY_ESCAPE)
	check(u.page=="radar" and not u.dialog,"back from help")
	tap(u.RADAR_BUTTONS[1])
	check(u.mode=="lan" and u.addr.visible and u.net.scan!=null and not u.key_box.visible,"LAN join")
	tap(u.LAN_ADDR)
	check(u.is_typing(),"focus LAN address")
	key(KEY_ESCAPE)
	check(not u.is_typing() and u.page=="address","back dismisses keyboard")
	tap(u.BACK)
	check(u.net.scan==null and u.page=="radar" and not u.addr.visible,"stop scan")
	tap(u.RADAR_BUTTONS[3])
	check(u.mode=="relay" and u.addr.visible and u.key_box.visible,"alliance code entry")
	check(u.addr.text==u.Link.DEFAULT_RELAY,"default cloud relay prefilled")
	tap(u.EDIT_CODE)
	check(u.key_box.has_focus(),"tap key")
	u.key_box.text="12"
	u.addr.text="127.0.0.1"
	tap(u.NET_SUBMIT)
	check(not u.pending and u.notice_time>0,"bad key refused")
	tap(u.METHOD[1])
	check(u.mode=="direct" and not u.host_form,"direct join")
	tap(u.BACK)
	tap(u.RADAR_BUTTONS[2])
	u.addr.text=""
	tap(u.NET_SUBMIT)
	check(u.page=="address" and u.notice_time>0,"no paid or implicit relay")
	tap(u.METHOD[1])
	check(not u.addr.visible and not u.key_box.visible and u.host_form,"direct host")
	g.difficulty.highest=4
	g.difficulty.choice=1
	tap(u.NET_SUBMIT)
	check(u.page=="wheel" and u.difficulty==1,"initial level")
	slide(Vector2(1030,212),Vector2(1030,493))
	u.tick(0.16)
	check(u.difficulty==4,"drag wheel")
	key(KEY_UP)
	key(KEY_ENTER)
	check(u.difficulty==5 and u.locked_level==-1 and u.net.seat==0,"locked level not playable")
	for i in 24:key(KEY_UP)
	check(u.difficulty==18,"18 cap")
	for i in 24:key(KEY_DOWN)
	check(u.difficulty==0,"normal")
	for i in 4:key(KEY_UP)
	tap(u.CREATE)
	check(u.page=="room" and u.locked_level==4 and u.net.seat==1,"create direct")
	u.set_level(1)
	u.create_room()
	check(u.locked_level==4 and u.difficulty==4,"no changing after creating")
	tap(u.op_box(0))
	check(u.picked[0]==0 and not u.can_start(),"one person")
	var old=u.picked.duplicate()
	finger(u.op_box(1).get_center(),true)
	finger(u.op_box(1).get_center(),false,1,true)
	check(u.picked==old,"cancel touch")
	slide(Vector2(720,536),Vector2(720,192))
	check(u.grid_scroll==u.limit() and u.picked==old,"scroll only")
	var last=g.D.HEROES.size()-1
	for op in g.Sui.KAZIMIERZ:
		tap(u.op_box(op))
		check(u.picked[0]==op,"Kazimierz portrait "+str(op))
	check(u.picked[0]==last,"last avatar")
	u.picked[2]=u.PICKING
	u.authority(3,{"op":"pick","id":last})
	check(u.picked[2]==u.PICKING,"duplicate refused")
	u.authority(3,{"op":"pick","id":2})
	u.authority(3,{"op":"ready","value":true})
	u.authority(3,{"op":"pick","id":16})
	check(u.can_start() and u.picked[2]==2,"ready locks choice")
	key(KEY_ESCAPE)
	check(u.dialog=="exit","ask before leaving")
	tap(u.EXIT_NO)
	check(u.page=="room" and u.locked_level==4,"stay")
	tap(u.ROOM_ACTION)
	check(u.page=="fight" and u.world!=null and u.field.local_id==1,"launch")
	var a=u.world.members[1]
	var b=u.world.members[3]
	b.hp=0
	b.player=a.player
	for e in a.enemies:e.stun=50
	u.physics(1.0/60)
	check(u.field.aid_target()==3,"expose aid")
	tap(u.field.AID)
	check(a.helping==3,"tap aid")
	u.physics(1.0/60)
	tap(u.field.AID)
	check(not a.helping and a.aid_time==0,"cancel aid")
	key(KEY_E)
	check(a.helping==3,"keyboard aid")
	for i in 120:u.physics(1.0/60)
	key(KEY_TAB)
	check(u.paused and u.field.state=="pause" and u.waiting==[1,3],"solo overlay on team pause")
	var paused_at=u.world.steps
	var saved_time=u.world.elapsed
	var cooldown=a.skill_cd.duplicate()
	var recovery=a.aid_time
	var pos=a.player
	var epoch=u.world.epoch
	for i in 540:
		u.world.input(1,{"action":"dash","epoch":epoch,"x":1})
		u.physics(1.0/60)
		u.world.tick(1.0/60)
	check(u.world.steps==paused_at and u.world.elapsed==saved_time and a.player==pos and a.skill_cd==cooldown,"host freezes simulation and rejects input")
	check(a.aid_time==recovery and b.hp==0,"7-second rescue frozen")
	tap(g.Touch.PAUSE_PAGE)
	check(u.field.pause_skills,"touch skills")
	key(KEY_A)
	check(not u.field.pause_skills,"keyboard inventory")
	tap(g.Touch.PAUSE_SETTINGS)
	check(g.state=="settings" and not u.field.visible and u.paused,"settings preserve network")
	key(KEY_ESCAPE)
	check(g.state=="joint" and u.field.visible and u.paused,"back from settings")
	tap(g.Touch.PAUSE_OPTIONS[3])
	check(u.waiting==[3] and u.world.paused,"downed seat must confirm")
	key(KEY_ESCAPE)
	check(u.waiting==[1,3],"withdraw own consent")
	u.authority(3,{"op":"continue","turn":u.pause_turn,"ready":true,"seat":1})
	check(u.waiting==[1],"cannot vote for P1")
	u.authority(3,{"op":"continue","turn":u.pause_turn,"ready":true})
	check(u.waiting==[1],"idempotent confirmation")
	key(KEY_ENTER)
	check(not u.paused and not u.world.paused and u.field.state=="play","last vote resumes")
	u.world.input(1,{"action":"dash","epoch":epoch,"x":1})
	check(a.dash_time==0 and not a.firing and a.axis==Vector2.ZERO,"late action ignored")
	for i in 299:u.physics(1.0/60)
	check(b.hp==0 and a.helping==3,"no rescue during pause")
	u.physics(1.0/60)
	check(b.hp>0 and a.rescues==1,"rescue after seven seconds of play")
	u.authority(3,{"op":"pause","turn":u.pause_turn})
	check(u.paused and u.world.paused,"guest pause")
	u.authority(3,{"op":"continue","turn":1,"ready":true})
	check(u.waiting==[1,3],"reject stale vote")
	key(KEY_ENTER)
	u.net.events.append({"op":"left","seat":3})
	u.tick(0.02)
	check(not u.paused and not u.world.paused and u.world.members.size()==1,"departed guest stops blocking")
	tap(g.Touch.PAUSE)
	check(u.paused and u.waiting==[1],"touch pause")
	key(KEY_ENTER)
	tap(g.Touch.MAP)
	check(u.paused,"touch map pauses")
	key(KEY_Q)
	check(u.dialog=="exit","exit fight")
	key(KEY_ESCAPE)
	check(u.paused and u.field.state=="pause" and u.dialog=="","continue map")
	tap(g.Touch.PAUSE_OPTIONS[2])
	tap(u.EXIT_YES)
	check(u.world==null and u.field==null and u.locked_level==-1 and u.net.seat==0,"free room")
	tap(u.RADAR_BUTTONS[0])
	check(u.page=="wheel" and u.mode=="lan","reopen")
	key(KEY_ESCAPE)
	tap(u.HOME)
	check(g.state=="title" and not u.addr.visible,"home")
	g.free()
	await process_frame
	print("Co-op UI | ",count," checks, ",errors," failures")
	quit(int(errors>0))
