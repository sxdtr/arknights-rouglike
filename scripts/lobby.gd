extends "res://scripts/view.gd"

const SKY = preload("res://art/menu/horizon.png")
const CABIN = preload("res://art/menu/cabin.png")
const MENU = ["title","settings","select","profile","deck"]
const TITLE_ACTIONS = ["开始游戏","继续游戏","设置","退出游戏"]
const SETTINGS = ["音乐音量","音效音量","全屏显示","镜头动效"]
const PREFS = "user://interface.cfg"
const CROSS = Rect2(30,28,52,52)
const PREV = Rect2(414,329,48,64)
const NEXT = Rect2(809,329,48,64)
const ACCEPT = Rect2(892,583,350,76)
const CONFIG_BACK = Rect2(429,522,422,58)
const CYAN = Color("77e9ff")
const PAPER = Color("f6f7ee")
const BLACK = Color("09101b")
const ORANGE = Color("ffc156")
const HOME = Vector2(640,360)
const INFO = [
	"普攻造成法术伤害，奇美拉无视防御。",
	"普攻可清除前方敌弹，鞘击可远距眩晕。",
	"Mon3tr 继承攻击，50 生命，双指令叠加。"
]
const ART = {
	"amiya": Rect2(300,0,520,1024),
	"chen": Rect2(146,0,570,1024),
	"kaltsit": Rect2(700,48,674,1900)
}

var menu_item=0
var option=0
var hover=-1
var focus=0.0
var camera_pos=HOME
var camera_from=HOME
var camera_to=HOME
var camera_start=0.0
var camera_goal=0.0
var camera_t=1.0
var deck_pos=Vector2.ZERO
var deck_facing=1
var opening=0.0
var dragging=-1
var replace_prompt=false
var pref_enabled=false

func _ready():
	super()
	pref_enabled=DisplayServer.get_name()!="headless" and OS.get_environment("SHOTS").is_empty() and not OS.get_cmdline_args().has("--quit-after")
	if pref_enabled:
		if not OS.get_cmdline_args().has("--script"):checkpoint.open("user://floor.save")
		if not checkpoint.data.is_empty():menu_item=1
		var cfg=ConfigFile.new()
		if cfg.load(PREFS)==OK:
			music_level=clampi(cfg.get_value("volume","music",8),0,10)
			effects_level=clampi(cfg.get_value("volume","effects",8),0,10)
			smooth_camera=cfg.get_value("display","motion",true)
			if cfg.get_value("display","fullscreen",false):
				get_window().mode=Window.MODE_FULLSCREEN
	apply_music()
	sync_music()

func fullscreen():
	return get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func apply_music():
	music.set_level(music_level)

func store_preferences():
	if not pref_enabled:return
	var cfg=ConfigFile.new()
	cfg.set_value("volume","music",music_level)
	cfg.set_value("volume","effects",effects_level)
	cfg.set_value("display","motion",smooth_camera)
	cfg.set_value("display","fullscreen",fullscreen())
	cfg.save(PREFS)

func adjust(i,step=1,absolute=-1):
	match i:
		0:
			music_level=clampi(music_level+step if absolute<0 else absolute,0,10)
			apply_music()
		1: effects_level=clampi(effects_level+step if absolute<0 else absolute,0,10)
		2: get_window().mode=Window.MODE_WINDOWED if fullscreen() else Window.MODE_FULLSCREEN
		3: smooth_camera=not smooth_camera
	if dragging<0:
		sound("step")
		store_preferences()

func finish_drag():
	if dragging>=0:
		dragging=-1
		sound("step")
		store_preferences()

func transition(mode):
	finish_drag()
	hover=-1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	state=mode
	if mode in MENU:sync_music()

func move_camera(dest,amount):
	camera_from=camera_pos
	camera_to=dest
	camera_start=focus
	camera_goal=amount
	camera_t=0.0
	tick_camera(0.0)

func tick_camera(dt):
	camera_t=minf(1.0,camera_t+dt/0.52) if smooth_camera else 1.0
	var eased=smoothstep(0.0,1.0,camera_t)
	focus=lerpf(camera_start,camera_goal,eased)
	camera_pos=camera_from.lerp(camera_to,eased)

func browse():
	transition("select")
	motion.reset()
	move_camera(HOME,0.0)

func profile(index):
	transition("profile")
	selected=posmod(index,3)
	sound("step")
	move_camera(SPOTS[selected]-Vector2(0,55),1.0)

func deploy():
	transition("deck")
	deck_pos=SPOTS[selected]
	deck_facing=-1 if selected==2 else 1
	motion.reset()
	move_camera(HOME,0.0)
	sound("coin")

func title_action(index):
	menu_item=index
	sound("step")
	match index:
		0:
			browse()
			opening=0.32 if smooth_camera else 0.0
		1:
			if checkpoint.data.is_empty():return
			transition("play")
			continue_run()
		2:
			option=0
			transition("settings")
		3: get_tree().quit()

func back():
	sound("step")
	match state:
		"profile","deck":browse()
		"select","settings":
			transition("title")
			menu_item=0
			opening=0

func title_button(i):
	return Rect2(868,231+94*i,338,78)

func setting_row(i):
	return Rect2(430,212+i*72,420,60)

func hit(p):
	match state:
		"title":
			for i in 4:
				if i==1 and checkpoint.data.is_empty():continue
				if title_button(i).has_point(p):return i
		"settings":
			if CONFIG_BACK.has_point(p):return 4
			for i in 4:
				if setting_row(i).has_point(p) and (i>=2 or p.x>=576):return i
		"select":
			if CROSS.has_point(p):return 3
			for i in 3:
				var a=world(SPOTS[i])
				if Rect2(a+Vector2(-62,-139),Vector2(124,150)).has_point(p):return i
		"profile":
			if CROSS.has_point(p):return 3
			if focus<0.99:return -1
			if PREV.has_point(p):return 1
			if NEXT.has_point(p):return 2
			if ACCEPT.has_point(p):return 0
		"deck":
			if CROSS.has_point(p):return 3
	return -1

func mouse_over(p):
	hover=hit(p)
	if state=="title" and hover>=0:menu_item=hover
	if state=="settings" and hover>=0:option=hover
	if state=="select" and hover in [0,1,2]:selected=hover
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover>=0 else Input.CURSOR_ARROW)

func click(p):
	mouse_over(p)
	var item=hover
	if item<0:return
	match state:
		"title":title_action(item)
		"settings":
			if item==4:back()
			elif item<2:
				dragging=item
				adjust(item,0,roundi((p.x-588)/19.0))
			else:adjust(item)
		"select":
			if item==3:back()
			else:profile(item)
		"profile":
			match item:
				0:deploy()
				1:profile(selected-1)
				2:profile(selected+1)
				3:back()
		"deck":back()

func _input(event):
	if replace_prompt:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_ESCAPE:replace_prompt=false
			elif event.keycode==KEY_ENTER:
				replace_prompt=false
				transition("play")
				start_run(selected)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F11,KEY_M]:
			super(event)
			if event.keycode==KEY_F11:store_preferences()
			return
	if state not in MENU:
		super(event)
		if state=="select":browse()
		elif state=="title":
			transition("title")
			menu_item=1
		return
	if event is InputEventMouseMotion:
		if dragging>=0:
			adjust(dragging,0,roundi((event.position.x-588)/19.0))
		else:
			mouse_over(event.position)
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:click(event.position)
			else:finish_drag()
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			back()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):return
	var key=event.keycode
	hover=-1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if key==KEY_ESCAPE:
		back()
		return
	var step=int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W])
	var side=int(key in [KEY_RIGHT,KEY_D])-int(key in [KEY_LEFT,KEY_A])
	var confirm=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_J,KEY_E]
	match state:
		"title":
			if step:
				menu_item=posmod(menu_item+step,4)
				if menu_item==1 and checkpoint.data.is_empty():menu_item+=step
			if confirm:title_action(menu_item)
		"settings":
			if step:option=posmod(option+step,5)
			if option<4 and side:adjust(option,side)
			if confirm:
				if option==4:back()
				elif option>=2:adjust(option)
		"select","profile":
			if key in [KEY_1,KEY_2,KEY_3]:profile(key-KEY_1)
			elif side or step:
				var index=posmod(selected+(side if side else step),3)
				if state=="profile":profile(index)
				else:
					selected=index
					sound("step")
			elif confirm:
				if state=="select":profile(selected)
				else:deploy()
		"deck":
			if key==KEY_E and near_door():
				if not checkpoint.data.is_empty():
					replace_prompt=true
					return
				transition("play")
				start_run(selected)

func _process(dt):
	position=Vector2.ZERO
	if state=="play" and smooth_camera and wall_shake>0:
		position=(Vector2(sin(clock*113),cos(clock*131))*wall_shake*28).round()
	if state in MENU:
		tick_camera(dt)
		opening=maxf(0,opening-dt)
	super(dt)

func _draw():
	if state not in MENU:
		super()
		return
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if state in ["profile","title","settings"] else CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if state in ["title","settings"]:
		title_view()
		if state=="settings":settings_view()
	else:
		cabin_view()
		if replace_prompt:
			draw_rect(SCREEN,Color(BLACK,0.88))
			mid("开始新行动将覆盖第 %02d 层存档"%checkpoint.data.depth,640,341,32,PAPER,true)
			mid("ENTER   开始新行动          ESC   取消",640,410,20,ORANGE,true)
		if opening>0:draw_rect(SCREEN,Color(BLACK,opening/0.32))

func plate(box:Rect2,c:Color,cut=12.0):
	var a=box.position
	var b=box.end
	draw_colored_polygon(PackedVector2Array([
		a,Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b,
		Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut)
	]),c)

func arrow(p,sign_x,col,scale_px=10.0):
	var tip=Vector2(sign_x*scale_px*0.57,0)
	draw_polyline(PackedVector2Array([p-tip+Vector2.UP*scale_px,p+tip,p-tip+Vector2.DOWN*scale_px]),col,3,true)

func menu_icon(i,p,c):
	draw_set_transform(p,0)
	match i:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(-10,-14),Vector2(14,0),Vector2(-10,14)]),c)
		1:
			draw_arc(Vector2.ZERO,14,-2.65,2.36,32,c,3,true)
			draw_polyline(PackedVector2Array([Vector2(-13,-15),Vector2(-13,-5),Vector2(-4,-5)]),c,3,true)
			draw_line(Vector2(0,-8),Vector2.ZERO,c,2.5,true)
			draw_line(Vector2.ZERO,Vector2(6,4),c,2.5,true)
		2:
			for j in 3:
				var y=(j-1)*10
				draw_line(Vector2(-14,y),Vector2(14,y),c,2.5,true)
				draw_circle(Vector2([5,-5,2][j],y),4,c)
		3:
			draw_arc(Vector2.ZERO,13,-1.03,PI+1.03,40,c,3,true)
			draw_line(Vector2(0,-16),Vector2(0,0),c,3,true)
	draw_set_transform(Vector2.ZERO)

func title_view():
	draw_texture_rect(SKY,SCREEN,false)
	draw_texture_rect(shade,Rect2(0,520,1280,200),false,Color(1,1,1,0.66))
	if smooth_camera:
		for i in 67:
			var p=Vector2(fposmod(i*277-clock*(6+i%17),1280),652-fposmod(i*59+clock*(9+i%15),240))
			var size=1+i%3
			rect(p.x,p.y,size,size,Color(ORANGE,0.36+sin(i+clock*2)*0.31))
	# Offset title, with a second cut under the large lettering.
	draw_set_transform(Vector2(105,195),-0.15)
	rect(8,-37,6,42,ORANGE)
	label("明日方舟",30,1,42,PAPER,true)
	label("A R K N I G H T S",223,-5,16,ORANGE,true)
	for i in 3:
		label("陷阵协议",i*2,133+i*2,118,Color("10263b"),true)
	for i in 3:
		label("陷阵协议",i,127,118,PAPER,true)
	rect(4,150,147,5,ORANGE)
	rect(161,150,293,1,Color(PAPER,0.68))
	for j in 3:
		draw_line(Vector2(460+j*9,155),Vector2(466+j*9,145),ORANGE,4,true)
	draw_set_transform(Vector2.ZERO)
	for i in 4:
		var r=title_button(i)
		var active=menu_item==i
		var disabled=i==1 and checkpoint.data.is_empty()
		var fg=GRAY if disabled else (BLACK if active else PAPER)
		var y=r.position.y
		plate(Rect2(r.position+Vector2(0,5),r.size),Color(BLACK,0.48))
		plate(r,ORANGE if active else Color(BLACK,0.92))
		rect(868,y,5,56,PAPER if active else Color(ORANGE,0.7))
		menu_icon(i,Vector2(914,y+39),fg)
		rect(953,y+22,1,34,Color(fg,0.35))
		label(TITLE_ACTIONS[i],981,y+(37 if i==1 else 50),28,fg,true)
		if i==1:
			var detail="存档无法读取" if checkpoint.failed else "暂无存档"
			if not disabled:
				var floor_no=checkpoint.data.depth
				detail="第 %02d 层 · %s"%[floor_no,D.THEMES[D.theme_index(floor_no)][0]]
			label(detail,981,y+61,14,fg)
		if active:arrow(Vector2(1170+3*sin(clock*4),y+39),1,fg)
	label("V %s    /    同人作品"%ProjectSettings.get_setting("application/config/version"),45,682,15,Color(PAPER,0.85),true)
	label("↑ ↓   选择      ENTER   确认",984,682,16,PAPER,true)

func settings_view():
	draw_rect(SCREEN,Color(BLACK,0.8))
	plate(Rect2(378,100,524,529),Color("101c2a"),24)
	rect(378,100,482,3,ORANGE)
	label("设置",431,171,33,PAPER,true)
	label("S E T T I N G S",542,169,15,ORANGE,true)
	if muted:label("M  解除静音",728,169,16,ORANGE)
	for i in 4:
		var row=setting_row(i)
		var p=row.position
		var c=ORANGE if option==i else PAPER
		draw_rect(row,Color(c,0.065))
		if option==i:rect(p.x,p.y,4,60,ORANGE)
		label(SETTINGS[i],p.x+17,p.y+38,20,c,true)
		if i<2:
			var level=music_level if i==0 else effects_level
			for n in 10:
				rect(588+19*n,p.y+22,16,16,ORANGE if n<level else Color("445464"))
			label("%d%%"%(level*10),788,p.y+37,16,PAPER,true)
		else:
			var on=fullscreen() if i==2 else smooth_camera
			var x=762
			rect(x,p.y+15,68,30,CYAN if on else GRAY)
			rect(x+(40 if on else 3),p.y+18,25,24,BLACK)
			label("开启" if on else "关闭",699,p.y+37,17,c,true)
	plate(CONFIG_BACK,ORANGE if option==4 else Color("324352"))
	mid("返回主菜单",640,558,21,BLACK if option==4 else WHITE,true)
	mid("← → 调整     ·     自动保存     ·     ESC 返回",640,610,15,GRAY)

# All deck positions are measured at the character's feet in the unzoomed cabin.
const SPOTS=[Vector2(287,365),Vector2(580,541),Vector2(974,376)]
const DOOR=Vector2(640,218)

func world(p):
	return HOME+(p-camera_pos)*(1.0+1.75*focus)

func near_door():
	return absf(deck_pos.x-DOOR.x)<118 and deck_pos.y<=311

func _physics_process(dt):
	if state!="deck":
		super(dt)
		return
	if replace_prompt:return
	var walk=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	walk+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	step_deck(walk,dt)

func step_deck(direction,dt):
	if direction.is_zero_approx():
		motion.travel(0)
		return
	if direction.x!=0:deck_facing=1 if direction.x>0 else -1
	var pos=deck_pos+direction.limit_length()*302.0*dt

	# Cabinets flank the central deck. The threshold is recessed into the back wall.
	pos=pos.clamp(Vector2(165,247),Vector2(1115,652))
	if absf(pos.x-DOOR.x)>85:pos.y=maxf(pos.y,270)
	motion.travel(deck_pos.distance_to(pos))
	deck_pos=pos

func marker(p,col):
	var pulse=sin(clock*4)*3 if smooth_camera else 0.0
	var point=p+Vector2(0,pulse)
	draw_colored_polygon(PackedVector2Array([point+Vector2(-11,-12),point+Vector2(11,-12),point]),col)
	draw_line(point+Vector2(-11,-17),point+Vector2(11,-17),col,2)

func deck_actor(i,z):
	var h=D.HEROES[i]
	var color=Color(h[5])
	var controlling=state=="deck" and i==selected
	var foot=actor_foot(i)
	var pos=world(foot)
	var dir=deck_facing if controlling else (-1 if i==2 else 1)
	var active=i==selected
	var idle=sin(clock*2.8+i)*1.6 if smooth_camera else 0.0
	var bob=0.0 if controlling and motion.moving else idle
	var sz=131 if active and state=="select" else 123
	var center=pos-Vector2(0,(sz*0.48+bob)*z)
	var lit=active or state=="select"
	shadow(pos,39*z)
	if lit:
		glow(center,88*z,color,0.27 if active else 0.1)
		draw_set_transform(pos,0,Vector2(z,z*0.31))
		draw_circle(Vector2.ZERO,49,Color(color,0.14 if active else 0.06))
		draw_arc(Vector2.ZERO,49,0,TAU,60,Color(color,0.95 if active else 0.45),3.0,true)
		if active:
			for a in [0.0,PI]:
				var phase=clock*0.8 if smooth_camera else 0.0
				draw_arc(Vector2.ZERO,56,a+phase,a+phase+1.6,24,color,4,true)
		draw_set_transform(Vector2.ZERO)
	if controlling:
		draw_operator(i,pos,sz*z*0.91,dir,Color.WHITE,bob*z)
	else:
		icon(h[4],center,sz*z/24.0,dir,Color.WHITE if lit else Color(0.78,0.83,0.92))
	Equipment.in_cabin(self,i,pos,dir,z,bob)
	if state=="select" and focus<0.05 and active:
		marker(pos-Vector2(0,140),color)
	if controlling and focus<0.05 and not near_door():
		marker(pos-Vector2(0,128),color)

func actor_foot(i):
	return deck_pos if state=="deck" and i==selected else SPOTS[i]

func cross_view():
	var selected_x=hover==3
	plate(CROSS,ORANGE if selected_x else Color(BLACK,0.92),8)
	var p=CROSS.get_center()
	for i in [1,-1]:
		var v=Vector2(10,10*i)
		draw_line(p-v,p+v,BLACK if selected_x else WHITE,3,true)

func cabin_view():
	var z=1.0+focus*1.75
	draw_rect(SCREEN,BLACK)
	draw_texture_rect(CABIN,Rect2(world(Vector2.ZERO),SCREEN.size*z),false)
	var pulse=sin(clock*3) if smooth_camera else 0.0
	for light in [Vector2(470,135),Vector2(810,135),Vector2(640,30)]:
		glow(world(light),z*64,ORANGE,0.22+0.07*pulse)
	glow(world(Vector2(1127,226)),z*51,MINT,0.18+0.05*pulse)
	if focus>0:
		draw_rect(SCREEN,Color(BLACK,0.48*focus))
	var order=[0,1,2]
	order.sort_custom(func(a,b):return actor_foot(a).y<actor_foot(b).y)
	for i in order:
		if (focus>0.4 and i!=selected):continue
		deck_actor(i,z)
	if state=="profile":
		if focus>0.6:details()
	elif focus<0.08:
		if state=="deck":
			door_prompt()
		else:
			plate(Rect2(423,23,434,58),Color(BLACK,0.91))
			mid("选择出战干员",640,62,27,PAPER,true)
			footer("点击干员查看详情      /      A  D  切换      ENTER  查看      ESC  返回")
	cross_view()

func footer(s):
	plate(Rect2(329,658,622,44),Color(BLACK,0.90),8)
	mid(s,640,687,16,PAPER,true)

func door_prompt():
	var ready=near_door()
	var col=CYAN if ready else ORANGE
	plate(Rect2(496,39,288,52),Color(BLACK,0.95))
	mid("E   进入第一层" if ready else "出击舱门",640,74,23,col,true)
	glow(Vector2(640,144),89,col,0.16)
	if ready:
		footer("按 E 进入第一层      /      ESC 重新选人")
		return
	for j in 2:
		var tip=DOOR+Vector2(0,-75+j*16-(sin(clock*4)*4 if smooth_camera else 0.0))
		draw_polyline(PackedVector2Array([tip+Vector2(-14,10),tip,tip+Vector2(14,10)]),col,4,true)
	footer("WASD  移动      /      走到上方舱门按 E 出击      /      ESC  重新选人")

func details():
	var h=D.HEROES[selected]
	var c=Color(h[5])
	var slide=1.0-smoothstep(0.60,1.0,focus)
	var x=30-roundi(430*slide)
	var right=892+roundi(430*slide)
	plate(Rect2(x,96,360,588),Color(BLACK,0.91),25)
	rect(x,96,310,3,c)
	glow(Vector2(x+180,370),220,c,0.24)
	for i in 13:
		rect(x+16,132+i*40,12 if i%3==0 else 5,2,Color(c,0.62))
	var src=ART[h[4]]
	var w=568.0*src.size.x/src.size.y
	draw_texture_rect_region(portraits[h[4]],Rect2(x+180-w*0.5,105,w,568),src)
	plate(Rect2(437,49,406,113),Color(BLACK,0.9))
	rect(437,49,370,3,c)
	mid(h[0],640,109,43,WHITE,true)
	mid(h[1]+"     /     "+h[2]+"     /     "+h[3],640,142,19,c,true)
	for j in 2:
		var box=[PREV,NEXT][j]
		plate(box,c if hover==j+1 else Color(BLACK,0.84),7)
		arrow(box.get_center(),-1 if j==0 else 1,BLACK if hover==j+1 else WHITE,13)
	plate(Rect2(444,582,392,77),Color(BLACK,0.92))
	for j in 4:
		var tx=493+98*j
		mid(["生命","护甲","攻击","攻击间隔"][j],tx,609,15,GRAY)
		mid([str(h[6]),str(D.ARMOR[selected]),str(h[7]),str(h[8])+" 秒"][j],tx,643,20,PAPER,true)
		if j<3:rect(tx+49,600,1,42,Color(WHITE,0.29))
	plate(Rect2(right,82,350,480),Color(BLACK,0.95),20)
	rect(right,82,310,3,c)
	label("技能介绍",right+22,124,25,WHITE,true)
	label(INFO[selected],right+19,156,15,Color("d0dbe4"))
	for j in 3:
		var skill=h[9][j]
		var y=175+j*127
		var accent=ORANGE if j==2 else c
		rect(right+18,y,313,1,Color(WHITE,0.17))
		plate(Rect2(right+19,y+15,35,35),accent,5)
		mid("UIO"[j],right+36,y+40,20,BLACK,true)
		label(skill[0],right+66,y+40,19,PAPER,true)
		if j==2:label("终结技",right+185,y+39,14,ORANGE,true)
		var cd="命中充能" if skill[1]==0 else str(skill[1]).trim_suffix(".0")+" 秒"
		label(cd,right+241,y+38,15,accent,true,88,HORIZONTAL_ALIGNMENT_RIGHT)
		var lines=skill[2].split("\n")
		for line in lines.size():
			label(lines[line],right+19,y+78+line*24,16,Color("d7e2ec"))
	var btn=Rect2(right,ACCEPT.position.y,350,76)
	plate(btn,PAPER if hover==0 else c,15)
	label("确定选择",right+32,632,28,BLACK,true)
	label("ENTER",right+224,628,16,BLACK,true)
	arrow(Vector2(right+316,621),1,BLACK)
