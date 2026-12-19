extends "res://scripts/view.gd"
## Read-only battle projection for both the host and guests. Input calls are
## translated into seat commands. Only the host's World advances game rules.
const Codec=preload("res://scripts/joint/codec.gd")
const World=preload("res://scripts/joint/world.gd")
const COLORS=[Color("3bf5c5"),Color("ffb04d"),Color("75c6ff"),Color("ff8dbe")]
const AID=Rect2(548,523,184,59)
var session
var frame={}
var codec=Codec.new()
var hall_slide=0.0
var dragging=-1
var replace_prompt=false
var results={"visible":false}
var shots={}
var barrage=preload("res://scripts/joint/barrage.gd").new()
var previous={}
var tween_time=1.0
var local_id=0
var local_tip=""
var tip_left=0.0
var aid_pointer=-99
var local_selection=0

func plate(box:Rect2,c:Color,cut=12.0):
	draw_colored_polygon(session.game.plate_points(box,cut),c)

func setup(controller,controls,id,level):
	session=controller
	touch=controls
	touch.reset()
	local_id=id
	difficulty.highest=level
	difficulty.choice=level
	difficulty.begin(false)
	muted=true
	set_process_input(false)
	set_physics_process(false)

func _ready():
	super()
	set_process_input(false)
	set_physics_process(false)

func _physics_process(_dt):
	pass

func _input(_event):
	pass

func _process(dt):
	if session==null or not visible:return
	if session.paused:
		muted=session.game.muted
		smooth_camera=session.game.smooth_camera
		if smooth_camera:pause_time+=dt
		queue_redraw()
		return
	tip_left-=dt
	if tween_time<1.0:tween_time=minf(1.0,tween_time+dt*22.0)
	queue_redraw()

func accept(data:Dictionary):
	var me=data.team[local_id]
	if not frame.is_empty() and frame.epoch==data.epoch and local_id!=1:
		previous.clear()
		for id in frame.team:
			previous[id]=frame.team[id].data[0]
		tween_time=0.0
	else:
		tween_time=1.0
	if frame.is_empty() or frame.data[3]!=data.data[3] or frame.data[1]!=data.data[1] or frame.team[local_id].state!=me.state:
		local_selection=0
		choice=0
		touch.reset()
	frame=data
	Codec.assign_values(self,Codec.COMMON,frame.data)
	shots.clear()
	for id in frame.team:shots[id]=[]
	barrage.split(frame.shots,shots,local_id)
	project(local_id)
	state="pause" if session.paused else me.state
	queue_redraw()

func project(id,visual=false):
	codec.project(self,frame.team[id])
	bullets=shots[id]
	if visual and tween_time<1 and previous.has(id) and previous[id].distance_to(player)<100:
		player=previous[id].lerp(player,tween_time)

func _draw():
	if frame.is_empty() or session==null:return
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	Codec.assign_values(self,Codec.COMMON,frame.data)
	project(local_id)
	arena()
	var order=frame.team.keys()
	order.sort_custom(func(a,b):return frame.team[a].data[0].y<frame.team[b].data[0].y)
	for id in order:
		project(id,true)
		draw_ground_effects()
	project(local_id)
	draw_danger()
	for id in order:
		project(id,true)
		if hp>0:
			draw_fighter()
		else:
			shadow(player+Vector2.DOWN*15,28)
			draw_operator(selected,player+Vector2.DOWN*14,68,facing,Color(0.6,0.65,0.73,0.63),0)
			draw_arc(player,World.AID_RADIUS,0,TAU,72,Color(RED,0.58),1.5,true)
	barrage.draw(self)
	for id in order:
		project(id,true)
		if id!=local_id:flash=0
		draw_popups()
		nameplate(id)
	project(local_id)
	draw_foe_status()
	if state=="play" and room.kind=="shop":Shop.draw_hint(self)
	hud()
	var map_text="地图 / 暂停" if touch.enabled else "TAB / ESC  暂停"
	rect(885,33,159,30,INK)
	label(map_text,894,54,15,GRAY)
	if room.exit and room.cleared and local_id!=1:
		rect(542,443,196,36,INK)
		mid("由 P1 带队前进",640,468,17,MINT,true)
	team_bar()
	if state!="play":
		muted=session.game.muted
		choice=local_selection
		overlay()
	elif hp<=0:
		tip("等待肃清后归队" if frame.team[local_id].revived else "等待队友靠近救援    /    肃清后自动归队",RED)
	elif tip_left>0:tip(local_tip,GOLD)
	elif message_time>0:tip(message,GOLD)
	if state=="play" and aid_target()>0:
		var working=frame.team[local_id].helping>0
		draw_rect(AID,Color(INK,0.93))
		draw_rect(AID,MINT,false,2)
		var caption="中断救援" if working else "救援  P%d"%aid_target()
		mid(("" if touch.enabled else "E    ")+caption,640,AID.get_center().y+7,20,MINT,true)
	if session!=null and session.dialog=="exit":session.draw_exit(self)

func tip(s,col):
	var w=clampf(s.length()*18+55,250,690)
	rect(640-w/2,141,w,33,Color(INK,0.91))
	mid(s,640,165,17,col,true)

func team_bar():
	var n=0
	for id in frame.team:
		var a=frame.team[id]
		var x=10+n*112
		var col=COLORS[id-1] if a.data[3]>0 else RED
		var y=74
		rect(x,y,107,29,Color(INK,0.88))
		rect(x,y,3,29,col)
		label("P%d"%id,x+8,y+21,16,col,true)
		if a.data[3]>0:
			rect(x+38,y+10,61,8,Color(WHITE,0.18))
			rect(x+38,y+10,61.0*a.data[3]/a.data[4],8,col)
		else:label("倒地",x+49,y+21,15,RED,true)
		n+=1
	var text="P1 带队" if local_id!=1 else "你是领队"
	var level="普通" if difficulty.level==0 else "难度 %d"%difficulty.level
	rect(1034,74,236,29,Color(INK,0.9))
	mid("%s   ·   %s   /   P%d"%[text,level,local_id],1152,95,15,COLORS[local_id-1],true)

func nameplate(id):
	var skill_text=fx.any(func(effect):return effect.kind=="skill")
	var p=Vector2(clampf(player.x,52,1228),player.y-93)
	if player.y<210 or skill_text:
		p.y=player.y+43 if player.y<580 else player.y-153
	var actor=frame.team[id]
	var col=COLORS[id-1] if hp>0 else RED
	var w=54 if id==local_id else 44
	rect(p.x-w/2,p.y-14,w,24,Color(INK,0.92))
	rect(p.x-w/2,p.y+9,w*float(hp)/max_hp,3,col)
	mid(("› " if id==local_id else "")+"P%d"%id,p.x,p.y+5,16,col,true)
	if hp>0:return
	var active=null
	for other in frame.team.values():
		if other.helping==id:active=other
	if active!=null:
		var ratio=clampf(active.aid/World.AID_SECONDS,0,1)
		draw_arc(player,37,-PI/2,-PI/2+ratio*TAU,54,MINT,4,true)
		var countdown=ceilf(maxf(0,World.AID_SECONDS-active.aid)*10.0)/10.0
		var box=Vector2(clampf(player.x,71,1209),maxf(120,player.y-56))
		rect(box.x-65,box.y-14,130,28,Color(INK,0.94))
		mid("救援中  %.1f s"%countdown,box.x,box.y+6,15,MINT,true)
	elif not actor.revived:
		rect(player.x-3,player.y-14,6,27,RED)
		rect(player.x-13,player.y-4,26,6,RED)

func aid_target():
	if hp<=0 or frame.is_empty():return 0
	var own=frame.team[local_id]
	if own.helping:return own.helping
	for id in frame.team:
		var a=frame.team[id]
		if a.data[3]<=0 and not a.revived and player.distance_to(a.data[0])<=World.AID_RADIUS:
			if frame.team.values().all(func(ally):return ally.helping!=id):return id
	return 0

# The solo overlay reads this field's projection, so each player sees their
# own skills and inventory while the shared simulation stays frozen.
func draw_pause_controls():
	PauseView.draw(self)
	var ids=PackedStringArray()
	for seat_id in session.waiting:ids.append("P%d"%seat_id)
	var total=session.pause_seats
	var count=total-ids.size()
	var voted=local_id not in session.waiting
	var status="已确认继续   %d / %d     ·     等待 %s     ·     全员确认后继续"%[count,total,"、".join(ids)]
	mid(status,640,615,17,GOLD,true)
	var resume_text="取消确认" if voted else "继续行动"
	var leave_text="解散房间" if local_id==1 else "退出房间"
	if touch.enabled:
		TouchHUD.button(self,Touch.PAUSE_OPTIONS[0],"返回标题",TouchHUD.EDGE)
		TouchHUD.button(self,Touch.PAUSE_OPTIONS[1],"开启声音" if muted else "静音",TouchHUD.EDGE,false,silent_web)
		TouchHUD.button(self,Touch.PAUSE_OPTIONS[2],leave_text,RED)
		TouchHUD.button(self,Touch.PAUSE_OPTIONS[3],resume_text,MINT if voted else TouchHUD.BLUE,true)
	else:
		var keys="TAB / ESC    %s        Q    返回标题        M    声音%s        F11    全屏        R    %s"%[resume_text,"关" if muted else "开",leave_text]
		label(keys,60,663,18,GRAY,false,1160,HORIZONTAL_ALIGNMENT_CENTER)

func clear_controls():
	touch.reset()
	aid_pointer=-99
	tween_time=1.0

func sync_pause():
	clear_controls()
	if session.paused:
		state="pause"
		pause_skills=false
		pause_time=0.0
		pause_scroll=0
	elif not frame.is_empty():
		state=frame.team[local_id].state
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	queue_redraw()

func open_settings():
	# Entering settings must never leave an already submitted consent behind.
	if local_id not in session.waiting:session.vote_continue()
	session.game.open_settings()

func pause_action(key):
	match key:
		KEY_TAB,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER:session.vote_continue()
		KEY_P:open_settings()
		KEY_Q:session.ask_exit(true)
		KEY_R:session.ask_exit()
		KEY_M:session.game.route_action(KEY_M)
		_:game_key(key)
	queue_redraw()

func pause_input(event):
	if event is InputEventMouseMotion and not touch.enabled:
		pause_hover=Touch.PAUSE_PAGE.has_point(event.position)
		var hot=pause_hover or Touch.PAUSE_SETTINGS.has_point(event.position)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hot else Input.CURSOR_ARROW)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:pause_action(KEY_UP)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:pause_action(KEY_DOWN)
		elif event.button_index==MOUSE_BUTTON_LEFT and not touch.enabled:
			if Touch.PAUSE_PAGE.has_point(event.position):flip_pause_page()
			elif Touch.PAUSE_SETTINGS.has_point(event.position):open_settings()
			return
	touch.handle(self,event)
	queue_redraw()

func toast(info):
	local_tip=info
	tip_left=1.6

func sound(key:String,gain=-10.0):
	if session!=null:session.local_sound(key,gain)

func send_command(action="",index=0):
	if frame.is_empty() or session==null or session.paused:return
	var move=Vector2.ZERO if state!="play" else movement_input()
	var fire=state=="play" and (Input.is_key_pressed(KEY_J) or touch.pressed(0))
	session.command({"op":"input","view":state,"epoch":frame.epoch,"x":move.x,"y":move.y,"fire":fire,"action":action,"n":index})

func interact():
	send_command("use")

func cross_door(index:int):
	send_command("door",index)

func route_action(key):
	if session.paused:
		pause_action(key)
	elif key==KEY_TAB or (key==KEY_ESCAPE and state!="event"):
		session.request_pause()
	elif state=="play":
		match key:
			KEY_J:send_command("attack")
			KEY_E:interact()
			KEY_SHIFT:send_command("dash")
			KEY_U,KEY_I,KEY_O:send_command("skill",[KEY_U,KEY_I,KEY_O].find(key))
	elif state in ["reward","event"]:
		if key in [KEY_A,KEY_D,KEY_RIGHT,KEY_LEFT]:
			local_selection=posmod(local_selection+(1 if key in [KEY_D,KEY_RIGHT] else -1),3)
			sound("step")
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_J,KEY_SPACE]:send_command("confirm",local_selection)
		elif key==KEY_ESCAPE:send_command("cancel")

func handle(event):
	if event is InputEventKey:
		if event.pressed and not event.echo:route_action(event.keycode)
		return
	if frame.is_empty():return
	if session.paused:
		pause_input(event)
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		var pointer=event.index if event is InputEventScreenTouch else -2
		var p=event.position
		if event.pressed and state=="play" and (Touch.PAUSE.has_point(p) or Touch.MAP.has_point(p)):
			session.request_pause()
			return
		if event.pressed and state=="play" and aid_target()>0 and AID.has_point(p):
			aid_pointer=pointer
			return
		if not event.pressed and pointer==aid_pointer:
			aid_pointer=-99
			if not event.canceled and AID.has_point(p):interact()
			return
		if event is InputEventMouseButton and not touch.enabled:
			if state in ["reward","event"] and event.pressed:
				for i in 3:
					if Touch.card(i).has_point(p):
						local_selection=i
						send_command("confirm",i)
				return
	choice=local_selection
	touch.handle(self,event)
	local_selection=choice
