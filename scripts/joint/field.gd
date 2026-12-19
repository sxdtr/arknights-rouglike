extends "res://scripts/view.gd"
## Read-only battle projection for both the host and guests. Input calls are
## translated into seat commands. Only the host's World advances game rules.
const Codec=preload("res://scripts/joint/codec.gd")
const World=preload("res://scripts/joint/world.gd")
const COLORS=[Color("3bf5c5"),Color("ffb04d"),Color("75c6ff"),Color("ff8dbe")]
const AID=Rect2(548,523,184,59)
const LEAVE=Rect2(376,463,248,62)
const STAY=Rect2(654,463,248,62)
var session
var frame={}
var codec=Codec.new()
var hall_slide=0.0
var dragging=-1
var replace_prompt=false
var results={"visible":false}
var shots={}
var previous={}
var tween_time=1.0
var local_id=0
var map_open=false
var local_tip=""
var tip_left=0.0
var aid_pointer=-99
var map_pointer=-99
var map_origin=Vector2.ZERO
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
	if frame.is_empty() or frame.epoch!=data.epoch or state!=me.state:
		local_selection=0
		choice=0
		touch.reset()
	frame=data
	Codec.assign_values(self,Codec.COMMON,frame.data)
	shots.clear()
	for id in frame.team:shots[id]=[]
	for b in frame.shots:
		var id=b.get("owner",0)
		if shots.has(id):shots[id].append(b)
		elif id==0:shots[local_id].append(b)
	project(local_id)
	state=me.state
	queue_redraw()

func project(id,visual=false):
	codec.project(self,frame.team[id])
	bullets=shots[id]
	if visual and tween_time<1 and previous.has(id) and previous[id].distance_to(player)<100:
		player=previous[id].lerp(player,tween_time)

func _draw():
	if frame.is_empty():return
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
	for id in order:
		project(id,true)
		if id!=local_id:flash=0
		draw_popups()
		nameplate(id)
	project(local_id)
	draw_foe_status()
	if state=="play" and room.kind=="shop":Shop.draw_hint(self)
	hud()
	var map_text="战术地图" if touch.enabled else "TAB  战术地图"
	rect(885,33,159,30,INK)
	label(map_text,894,54,15,GRAY)
	if room.exit and room.cleared and local_id!=1:
		rect(542,443,196,36,INK)
		mid("由 P1 带队前进",640,468,17,MINT,true)
	team_bar()
	if state!="play":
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
	if map_open:draw_map()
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

func tactical_map():
	var lo=Vector2i.ZERO
	var hi=Vector2i.ZERO
	for tile in plan:
		lo=lo.min(tile)
		hi=hi.max(tile)
	var center=(Vector2(hi)+Vector2(lo))/2
	var step=Vector2(82,minf(48,203.0/(hi.y-lo.y+1)))
	var anchor=Vector2(640,338)
	for tile in plan:
		var p=anchor+(Vector2(tile)-center)*step
		for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
			if plan.has(tile+dir):
				draw_line(p,p+Vector2(dir)*step,Color("505e6b"),5)
	for tile in plan:
		var p=anchor+(Vector2(tile)-center)*step
		var size=Vector2(66,step.y-7)
		var box=Rect2(p-size*0.5,size)
		var data=plan[tile]
		var col=MINT if data.exit and data.cleared else room_color(data.kind)
		draw_rect(box,INK if data.seen else Color("222b37"))
		draw_rect(box,GOLD if tile==cell else Color(col,0.62),false,2.5 if tile==cell else 1)
		mid(D.ROOMS[data.kind],p.x,p.y+5,15,col,true)
		if tile==cell:diamond(Vector2(box.position.x,p.y),5,GOLD,true)

func draw_map():
	draw_rect(Rect2(-touch.margin,SCREEN.size+touch.margin*2),Color(BLACK_INK,0.78))
	rect(299,128,682,444,INK)
	outline(299,128,682,444,Color(MINT,0.7),1.5)
	mid("联合行动  /  战术地图",640,184,29,WHITE,true)
	mid("联机战斗仍在继续    ·    P1 带队切换房间",640,222,17,GOLD,true)
	tactical_map()
	TouchHUD.button(self,LEAVE,"解散房间" if local_id==1 else "退出房间",RED)
	TouchHUD.button(self,STAY,"返回战斗",MINT)
	mid("Q   退出                ESC   继续" if not touch.enabled else "点击返回战斗继续操作",640,551,15,GRAY)
const BLACK_INK=Color("020509")

func toast(info):
	local_tip=info
	tip_left=1.6

func sound(key:String,gain=-10.0):
	if session!=null:session.local_sound(key,gain)

func send_command(action="",index=0):
	if frame.is_empty() or session==null:return
	var move=Vector2.ZERO if map_open or state!="play" else movement_input()
	var fire=not map_open and state=="play" and (Input.is_key_pressed(KEY_J) or touch.pressed(0))
	session.command({"op":"input","view":state,"epoch":frame.epoch,"x":move.x,"y":move.y,"fire":fire,"action":action,"n":index})

func interact():
	send_command("use")

func cross_door(index:int):
	send_command("door",index)

func toggle_map():
	map_open=not map_open
	touch.reset()
	map_pointer=-99
	send_command()

func route_action(key):
	if key==KEY_TAB or (key==KEY_ESCAPE and (map_open or state!="event")):
		toggle_map()
	elif map_open:
		if key==KEY_Q:session.ask_exit()
		elif key==KEY_ENTER:toggle_map()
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
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		var pointer=event.index if event is InputEventScreenTouch else -2
		var p=event.position
		if map_open:
			if event.pressed:
				map_origin=p
				map_pointer=pointer
			elif map_pointer==pointer:
				map_pointer=-99
				if event.canceled:return
				if LEAVE.has_point(map_origin) and LEAVE.has_point(p):session.ask_exit()
				elif STAY.has_point(map_origin) and STAY.has_point(p):toggle_map()
			return
		if event.pressed and state=="play" and aid_target()>0 and AID.has_point(p):
			aid_pointer=pointer
			return
		if not event.pressed and pointer==aid_pointer:
			aid_pointer=-99
			if not event.canceled and AID.has_point(p):interact()
			return
		if event is InputEventMouseButton and not touch.enabled:
			if event.pressed and Touch.MAP.has_point(p):
				toggle_map()
				return
			if state in ["reward","event"] and event.pressed:
				for i in 3:
					if Touch.card(i).has_point(p):
						local_selection=i
						send_command("confirm",i)
				return
	if map_open:return
	choice=local_selection
	touch.handle(self,event)
	local_selection=choice
