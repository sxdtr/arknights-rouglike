extends "res://scripts/view.gd"

const SKY = preload("res://art/menu/horizon.png")
const Halls = preload("res://scripts/halls.gd")
const HIT_BACK = -2
const HIT_LEFT = -3
const HIT_RIGHT = -4
const HIT_RESELECT = -5
const MENU = ["title","settings","layout","select","profile","deck","help","terminal","cc_theme","cc_tree","cc_result","joint","crossline"]
var joint=preload("res://scripts/joint/session.gd").new()
var terminal=preload("res://scripts/cc_terminal.gd").new()
const TITLE_ACTIONS = ["开始游戏","继续游戏","设置","退出游戏"]
const Settings=preload("res://scripts/settings_view.gd")
const LayoutEditor=preload("res://scripts/layout_editor.gd")
const PREFS = "user://interface.cfg"
const CROSS = Rect2(30,28,52,52)
const RESELECT = Rect2(100,28,148,52)
const PREV = Rect2(414,329,48,64)
const NEXT = Rect2(809,329,48,64)
const ACCEPT = Rect2(892,583,350,76)
const CONFIG_BACK = Settings.BACK_BOX
const CYAN = Color("77e9ff")
const PAPER = Color("f6f7ee")
const BLACK = Color("09101b")
const ORANGE = Color("ffc156")
const HOME = Vector2(640,360)
const ART = {
	"amiya": Rect2(300,0,520,1024),
	"chen": Rect2(146,0,570,1024),
	"kaltsit": Rect2(700,48,674,1900),
	"texas": Rect2(330,0,1536,2020),
	"exusiai": Rect2(309,0,515,1024),
	"hoshiguma": Rect2(266,72,918,1348),
	"swire": Rect2(198,26,1696,2008),
	"lin": Rect2(370,36,1578,1992),
	"nian": Rect2(64,197,1950,1772),
	"dusk": Rect2(63,97,1937,1792),
	"ling": Rect2(94,184,1880,1810),
	"chongyue": Rect2(381,2,1220,2032),
	"shu": Rect2(155,14,1170,1446),
	"yu": Rect2(133,0,1092,1352),
	"wang": Rect2(185,0,1155,1472),
	"lappland": Rect2(0,124,1672,1460),
	"vulpisfoglia": Rect2(326,0,812,1348),
	"penance": Rect2(390,51,1287,1985),
	"vigil": Rect2(259,26,1491,2017),
	"bellone": Rect2(351,4,897,1592),
	"suzuran": Rect2(96,88,803,896),
	"angelina": Rect2(182,4,629,1020),
	"saga": Rect2(82,184,1840,1590),
	"haruka": Rect2(237,0,935,1352),
	"mizuki": Rect2(612,178,892,1806),
	"talulah": Rect2(0,0,1408,1408),
	"toska": Rect2(14,0,1504,1532),
	"hellagur": Rect2(329,0,888,1504),
	"dominion": Rect2(189,0,948,1328),
	"viy": Rect2(319,0,1062,1700),
	"zima": Rect2(95,0,1270,1370),
	"rosa": Rect2(405,236,1392,1756),
	"lodestar": Rect2(241,0,826,1308),
	"irene": Rect2(480,190,1130,1810),
	"lumen": Rect2(414,19,1116,1960),
	"thorns": Rect2(410,36,1344,1964),
	"mlynar": Rect2(565,0,853,2048),
	"nearl": Rect2(0,100,2026,1916),
	"blemishine": Rect2(0,126,1375,1240),
	"flametail": Rect2(160,12,647,960),
	"fartooth": Rect2(421,339,1084,1612)
}

var results=preload("res://scripts/results.gd").new()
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
var hall=Halls.HOME
# The visiting halls are loaded as needed. Keep both sides of a slide alive.
var visitor_art={}
var hall_choices={}
var previous_hall=Halls.HOME
var previous_foot=Vector2.ZERO
var hall_slide=0.0
var slide_direction=0
var pending_pointer=Vector2(-1,-1)
var deck_pos=Vector2.ZERO
var deck_facing=1
var opening=0.0
var dragging=-1
var replace_prompt=false
var pref_enabled=false
var prefs_path=PREFS
var pref_error=false
var settings_return="title"
var settings_note=""
var editor=LayoutEditor.new()
var closing=false

func _ready():
	super()
	touch.enabled=touch.enabled or (OS.has_feature("web") and DisplayServer.is_touchscreen_available())
	touch.set_targets(DOORS+[CENTER,Shop.COUNTER,Shop.ACTION.get_center()]+Shop.SLOTS)
	add_child(results)
	terminal.attach(self)
	state_changed.connect(terminal.changed.bind(self))
	if touch.enabled:setup_touch()
	pref_enabled=DisplayServer.get_name()!="headless" and OS.get_environment("SHOTS").is_empty() and not OS.get_cmdline_args().has("--quit-after")
	if pref_enabled:
		if not OS.get_cmdline_args().has("--script"):checkpoint.open("user://floor.save")
		if not OS.get_cmdline_args().has("--script"):cc.read("user://contracts.cfg")
		if not OS.get_cmdline_args().has("--script"):difficulty.read("user://difficulty.cfg")
		if not checkpoint.data.is_empty():menu_item=1
		load_preferences()
	joint.attach(self)
	apply_music()
	if get_tree().current_scene==self and not OS.has_feature("web"):
		get_tree().auto_accept_quit=false
	sync_music()

func setup_touch():
	touch.enabled=true
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(layout_touch)
	layout_touch()

func layout_touch():
	touch.reset()
	terminal.reset_pointer()
	finish_drag()
	if results.visible:results.cancel_pointer()
	var size=get_viewport_rect().size
	touch.layout(size)
	if state=="layout":editor.resize(size)
	position=touch.margin
	if size.y>size.x and state=="play":state="pause"
	queue_redraw()

func fullscreen():
	return get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func apply_music():
	music.set_level(music_level)

func sync_music():
	match state:
		"crossline":music.switch_to("crossline_battle" if terminal.crossline.page=="duel" else "crossline")
		"joint":joint.sync_music()
		_:super()

func saved_volume(cfg:ConfigFile,key:String,fallback:float) -> float:
	var value=cfg.get_value("volume",key,fallback)
	if not (value is int or value is float) or not is_finite(value):return fallback
	return clampf(value,0,10)

func load_preferences():
	var cfg=ConfigFile.new()
	if cfg.load(prefs_path)!=OK:return
	master_level=saved_volume(cfg,"master",10)
	music_level=saved_volume(cfg,"music",8)
	effects_level=saved_volume(cfg,"effects",8)
	if not silent_web:muted=cfg.get_value("volume","muted",false)==true
	smooth_camera=cfg.get_value("display","motion",true)!=false
	if not touch.enabled and cfg.get_value("display","fullscreen",false)==true:
		get_window().mode=Window.MODE_FULLSCREEN
	touch.restore(cfg.get_value("touch","layout",{}))
	apply_output()
	apply_effects()
	apply_music()

func store_preferences():
	if not pref_enabled:return
	var cfg=ConfigFile.new()
	cfg.set_value("volume","master",master_level)
	cfg.set_value("volume","music",music_level)
	cfg.set_value("volume","effects",effects_level)
	cfg.set_value("volume","muted",muted and not silent_web)
	cfg.set_value("display","motion",smooth_camera)
	cfg.set_value("display","fullscreen",fullscreen())
	cfg.set_value("touch","layout",touch.snapshot())
	pref_error=cfg.save(prefs_path)!=OK

func volume(i:int) -> float:
	return [music_level,effects_level,master_level][i]

func slide_volume(x:float):
	if dragging in Settings.VOLUMES:adjust(dragging,0,Settings.volume_at(x))

func adjust(i,step=1,absolute=-1):
	settings_note=""
	var level=0.0
	if i in Settings.VOLUMES:
		level=clampf(volume(i)+step if absolute<0 else absolute,0,10)
	match i:
		Settings.MASTER:
			master_level=level
			apply_output()
		Settings.MUSIC:
			music_level=level
			apply_music()
		Settings.EFFECTS:
			effects_level=level
			apply_effects()
		Settings.FULL:
			if not OS.has_feature("mobile") or OS.has_feature("web"):
				get_window().mode=Window.MODE_WINDOWED if fullscreen() else Window.MODE_FULLSCREEN
		Settings.MOTION:smooth_camera=not smooth_camera
		Settings.MUTE:game_key(KEY_M)
	if dragging<0:
		sound("step")
		store_preferences()

func finish_drag():
	if dragging>=0:
		dragging=-1
		sound("step")
		store_preferences()

func open_settings():
	if state=="joint" and joint.field!=null:
		settings_return="joint"
		joint.field.hide()
	else:settings_return="pause" if state=="pause" else "title"
	option=Settings.MASTER
	settings_note=""
	transition("settings")

func setting_action(item:int):
	match item:
		Settings.BACK:back()
		Settings.EDIT:
			editor.begin(touch)
			transition("layout")
		_:adjust(item)

func close_editor(save:bool):
	editor.cancel_drag()
	if save:
		touch.restore(editor.draft.snapshot())
		store_preferences()
		settings_note="已保存触控布局"
	else:settings_note="未更改触控布局"
	transition("settings")
	option=Settings.EDIT
	sound("step")

func transition(mode):
	finish_drag()
	terminal.reset_pointer()
	hover=-1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	state=mode
	if mode=="joint" and joint.field!=null:
		joint.field.show()
		joint.field.queue_redraw()
	elif mode in MENU:sync_music()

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

func roster():
	return Halls.ROOMS[hall].operators

func hall_selection():
	var residents=roster()
	if residents.is_empty():return -1
	var saved=hall_choices.get(hall,-1)
	return saved if residents.has(saved) else residents.keys()[0]

func guides_visible():
	return state in ["select","deck"] and focus<0.08 and not replace_prompt and hall_slide<=0.0

func near_passage():
	if state!="deck" or not guides_visible():return 0
	if absf(deck_pos.x-HOME.x)<388:return 0
	var side=signi(int(deck_pos.x-HOME.x))
	# The physical passage remains accessible when its label is higher up.
	if absf(deck_pos.y-Halls.GUIDE_Y)>110 and not passage_sign(side).has_point(deck_pos):return 0
	return side if Halls.ROOMS[hall].links.has(side) else 0

func passage_sign(side:int) -> Rect2:
	return Halls.guide_rect(side,hall)

func hall_texture(id:String) -> Texture2D:
	var room=Halls.ROOMS[id]
	if room.has("art"):return room.art
	if not visitor_art.has(id):
		var texture=load(room.path)
		if texture==null:return null
		for old in visitor_art.keys():
			if old!=hall:visitor_art.erase(old)
		visitor_art[id]=texture
	return visitor_art[id]

func switch_hall(side):
	if not guides_visible():return
	var destination=Halls.ROOMS[hall].links.get(side)
	if destination==null:return
	var next=Halls.ROOMS[destination]
	if hall_texture(destination)==null:
		toast(next.title+"区域筹备中")
		sound("step")
		return
	if state=="select" and roster().has(selected):
		hall_choices[hall]=selected
	touch.reset()
	previous_hall=hall
	previous_foot=deck_pos
	hall=destination
	slide_direction=side
	hall_slide=Halls.SLIDE_TIME if smooth_camera else 0.0
	pending_pointer=Vector2(-1,-1)
	message_time=0.0
	hover=-1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	move_camera(HOME,0.0)
	tick_camera(1.0)
	if state=="deck":
		# Enter just inside the opposite passage without covering its sign.
		deck_pos=Vector2(HOME.x-side*287,next.get("entry_y",Halls.GUIDE_Y+42))
		deck_facing=side
		motion.reset()
	else:
		selected=hall_selection()
	sound("gate",-15.0)

func browse(keep_operator=false):
	if state!="profile":
		hall=Halls.residence(selected) if keep_operator or state in ["deck","win","lost"] else Halls.HOME
	if not roster().has(selected):selected=hall_selection()
	hall_slide=0.0
	message_time=0.0
	transition("select")
	motion.reset()
	move_camera(HOME,0.0)

func cycle_operator(step):
	var ids=roster().keys()
	if ids.size()<2:return
	var index=ids[posmod(ids.find(selected)+step,ids.size())]
	if state=="profile":
		profile(index)
	else:
		selected=index
		sound("step")

func profile(index):
	if not roster().has(index):return
	transition("profile")
	selected=index
	sound("step")
	move_camera(roster()[selected]-Vector2(0,55),1.0)

func deploy():
	if not roster().has(selected):return
	transition("deck")
	deck_pos=roster()[selected]
	deck_facing=-1 if deck_pos.x>HOME.x else 1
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
		2:open_settings()
		3:
			if touch.enabled:transition("help")
			else:quit_game()

func close_to_title():
	touch.reset()
	motion.reset()
	hall_slide=0.0
	pending_pointer=Vector2(-1,-1)
	transition("title")
	menu_item=0
	opening=0
	move_camera(HOME,0.0)
	tick_camera(1.0)

func back(close_deck=false):
	if state=="joint":
		joint.back()
		return
	if terminal.handles(state):
		terminal.back(self)
		return
	sound("step")
	match state:
		"profile":browse()
		"deck":
			if close_deck:close_to_title()
			else:browse()
		"layout":close_editor(false)
		"settings":
			transition(settings_return)
			if state=="title":menu_item=2
		"select","help":close_to_title()

func title_button(i):
	return Rect2(868,231+94*i,338,78)

func setting_row(i):
	return Settings.row(i)

func profile_arrow(index):
	var box=PREV if index==0 else NEXT
	# The students carry their equipment across their waists. The upper
	# empty area keeps the weapon silhouette and both hit targets clear.
	if Sui.STUDENTS.has(selected) or Sui.IBERIA.has(selected) or Sui.KAZIMIERZ.has(selected):box.position.y=216
	return box

func hit(p):
	if replace_prompt:return -1
	if hall_slide>0 and state!="select":return -1
	if state in ["help","select","deck"] and CROSS.grow(10 if touch.enabled else 0).has_point(p):return HIT_BACK
	if hall_slide>0:return -1
	if state in ["profile","deck"] and RESELECT.has_point(p):return HIT_RESELECT
	if guides_visible():
		for side in Halls.ROOMS[hall].links:
			if passage_sign(side).has_point(p):
				return HIT_LEFT if side<0 else HIT_RIGHT
	match state:
		"help":
			if TouchHUD.HELP_BACK.has_point(p):return HIT_BACK
		"title":
			for i in TITLE_ACTIONS.size():
				if i==1 and checkpoint.data.is_empty():continue
				if title_button(i).has_point(p):return i
		"settings":return Settings.hit(p)
		"deck":
			if near_door() and Touch.DECK_DOOR.has_point(p):return 0
		"select":
			for i in roster():
				var a=world(roster()[i])
				if Rect2(a+Vector2(-62,-139),Vector2(124,150)).has_point(p):return i
		"profile":
			if focus<0.99:return -1
			if roster().size()>1:
				if profile_arrow(0).grow(10 if touch.enabled else 0).has_point(p):return 1
				if profile_arrow(1).grow(10 if touch.enabled else 0).has_point(p):return 2
			if ACCEPT.has_point(p):return 0
	return -1

func mouse_over(p):
	hover=hit(p)
	if state=="title" and hover>=0:menu_item=hover
	if state=="settings" and hover>=0:option=hover
	if state=="select" and hover>=0:selected=hover
	update_cursor()

func update_cursor():
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover!=-1 or near_passage()!=0 else Input.CURSOR_ARROW)

func click(p):
	mouse_over(p)
	var item=hover
	if item==HIT_BACK:back(state=="deck")
	elif item==HIT_RESELECT:back()
	elif item in [HIT_LEFT,HIT_RIGHT]:switch_hall(-1 if item==HIT_LEFT else 1)
	if item<0:return
	match state:
		"title":title_action(item)
		"settings":
			if item in Settings.VOLUMES:
				dragging=item
				slide_volume(p.x)
			else:setting_action(item)
		"select":profile(item)
		"deck":open_modes()
		"profile":
			match item:
				0:deploy()
				1:cycle_operator(-1)
				2:cycle_operator(1)

func open_modes():
	if state!="deck" or hall_slide>0 or not near_door():return
	touch.reset()
	motion.reset()
	sound("step")
	terminal.open(self)

func begin_deployment():
	replace_prompt=false
	transition("play")
	start_run(selected)

func request_deployment():
	if not checkpoint.data.is_empty():
		touch.reset()
		replace_prompt=true
		update_cursor()
	else:begin_deployment()

func result_action(event):
	if results.handle_input(event):
		browse()
		opening=0.0
		tick_camera(1.0)
		sound("step")
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R:
		start_run(selected)

func route_action(key):
	var exiting_training=training.active and state=="pause" and key==KEY_R
	if state=="pause" and key==KEY_P:
		open_settings()
		return
	game_key(key)
	if key==KEY_M:store_preferences()
	if state=="select":browse(exiting_training)
	elif state=="cc_tree":terminal.show_page(self,"cc_tree")
	elif state=="title":
		transition("title")
		menu_item=0 if checkpoint.data.is_empty() else 1

func quit_game():
	if closing:return
	closing=true
	set_process_input(false)
	set_process(false)
	set_physics_process(false)
	music.stop()
	for child in get_children():
		if child is AudioStreamPlayer:child.stop()
	# Let the mixer consume stop commands before tearing down its playback objects.
	if music.playback_enabled:
		await get_tree().create_timer(.12,true,false,true).timeout
	get_tree().quit()

func _exit_tree():
	music.stop()
	if joint.game!=null:joint.shutdown()

func _notification(what):
	if not is_node_ready():return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
		return
	if state=="crossline" and what in [NOTIFICATION_WM_MOUSE_EXIT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		terminal.hover=terminal.NONE
		terminal.crossline.keyboard_focus=false
		terminal.crossline.battle.hover=terminal.crossline.battle.NONE
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		touch.reset()
		terminal.reset_pointer()
		finish_drag()
		if state=="joint":
			joint.reset_pointer()
			if joint.field!=null:
				if touch.enabled or what==NOTIFICATION_APPLICATION_PAUSED:joint.request_pause()
				else:joint.field.clear_controls()
		if state=="layout":editor.cancel_drag()
		if touch.enabled and state=="play":state="pause"
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		touch.reset()
		if replace_prompt:replace_prompt=false
		elif state=="title" and OS.has_feature("android"):quit_game()
		elif results.visible:browse()
		elif state in MENU:back()
		else:route_action(KEY_ESCAPE)

func _input(event):
	if touch.margin!=Vector2.ZERO and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		event=event.xformed_by(Transform2D(0,-touch.margin))
	if not touch.enabled and event is InputEventScreenTouch:setup_touch()
	if state=="joint":
		if event is InputEventKey and event.keycode in [KEY_F11,KEY_M] and not joint.is_typing():
			if event.pressed and not event.echo:
				super(event)
				store_preferences()
		else:joint.handle(event)
		return
	if terminal.handles(state):
		if event is InputEventKey and event.keycode in [KEY_F11,KEY_M] and not terminal.crossline.library().typing():
			if event.pressed and not event.echo:
				super(event)
				store_preferences()
		else:terminal.handle(self,event)
		return
	if state=="layout":
		editor.handle(self,event)
		return
	if touch.handle(self,event):return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F11,KEY_M]:
			super(event)
			store_preferences()
			return
	if hall_slide>0:
		# hit() keeps only the stationary close button active during a pan.
		if event is InputEventMouseMotion:pending_pointer=event.position
		if state!="select":return
		if not (event is InputEventMouse or (event is InputEventKey and event.keycode==KEY_ESCAPE)):return
	if results.visible:
		result_action(event)
		return
	if state not in MENU:
		if training.active and state=="play" and event is InputEventMouseMotion:
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if training.RESET.has_point(event.position) else Input.CURSOR_ARROW)
			return
		if training.active and state=="play" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and training.RESET.has_point(event.position):
			route_action(KEY_E)
			return
		if state=="pause" and event is InputEventMouseMotion:
			pause_hover=Touch.PAUSE_PAGE.has_point(event.position)
			var hot=pause_hover or Touch.PAUSE_SETTINGS.has_point(event.position)
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hot else Input.CURSOR_ARROW)
			return
		if state=="pause" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if Touch.PAUSE_PAGE.has_point(event.position):flip_pause_page()
			elif Touch.PAUSE_SETTINGS.has_point(event.position):open_settings()
			return
		if event is InputEventKey and event.pressed and not event.echo:route_action(event.keycode)
		return
	if event is InputEventMouseMotion:
		if dragging>=0:
			slide_volume(event.position.x)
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
	update_cursor()
	if key==KEY_ESCAPE:
		back()
		return
	var step=int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W])
	var side=int(key in [KEY_RIGHT,KEY_D])-int(key in [KEY_LEFT,KEY_A])
	var confirm=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_J,KEY_E]
	match state:
		"title":
			if step:
				menu_item=posmod(menu_item+step,TITLE_ACTIONS.size())
				if menu_item==1 and checkpoint.data.is_empty():menu_item+=step
			elif confirm:title_action(menu_item)
		"settings":
			if step:option=Settings.ORDER[posmod(Settings.ORDER.find(option)+step,Settings.ORDER.size())]
			if option in Settings.VOLUMES and side:adjust(option,side*0.5)
			elif side and option in [Settings.FULL,Settings.MOTION,Settings.MUTE]:adjust(option)
			if confirm and option not in Settings.VOLUMES:setting_action(option)
		"select","profile":
			# Navigation stays available even in a hall without residents.
			if state=="select" and key in [KEY_A,KEY_D]:
				switch_hall(side)
				return
			var ids=roster().keys()
			if ids.is_empty():return
			if key>=KEY_1 and key<=KEY_9:
				if key-KEY_1<ids.size():profile(ids[key-KEY_1])
			elif side or step:
				cycle_operator(side if side else step)
			elif confirm:
				if state=="select":profile(selected)
				else:deploy()
		"deck":
			if key==KEY_E and near_passage():
				switch_hall(near_passage())
			elif key==KEY_E:open_modes()
		"help":
			if confirm:back()

func _process(dt):
	position=touch.margin
	# The normal settings / touch editor can also be opened during a team pause.
	if state=="joint" or joint.field!=null:joint.tick(dt)
	if terminal.handles(state):terminal.tick(self,dt)
	if state=="play" and smooth_camera and wall_shake>0 and not touch.enabled:
		position=(Vector2(sin(clock*113),cos(clock*131))*wall_shake*28).round()
	if state in MENU:
		tick_camera(dt)
		opening=maxf(0,opening-dt)
		if hall_slide>0:
			hall_slide=maxf(0.0,hall_slide-dt)
			if state=="deck":motion.travel(302.0*dt if hall_slide>0 else 0.0)
			if hall_slide<=0 and pending_pointer.x>=0:mouse_over(pending_pointer)
	super(dt)

func _draw():
	if touch.enabled:TouchHUD.margins(self)
	if state=="joint":
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		joint.draw()
		return
	if terminal.handles(state):
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		terminal.draw(self)
		if replace_prompt:
			draw_rect(SCREEN,Color(BLACK,0.88))
			mid("开始新行动将覆盖第 %02d 层存档"%checkpoint.data.depth,640,341,32,PAPER,true)
			TouchHUD.confirmation(self,"开始新行动")
			if not touch.enabled:mid("ENTER   开始新行动          ESC   取消",640,551,18,ORANGE,true)
		return
	if results.visible:
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		results.draw_shell()
		return
	if state not in MENU:
		super()
		return
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if state in ["profile","title","settings","layout"] else CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if state=="layout":editor.draw(self)
	elif state=="help":
		TouchHUD.help(self)
		cross_view()
	elif state=="settings":Settings.draw(self)
	elif state=="title":title_view()
	else:
		cabin_view()
		if opening>0:draw_rect(SCREEN,Color(BLACK,opening/0.32))

func plate_points(box:Rect2,cut=12.0) -> PackedVector2Array:
	var a=box.position
	var b=box.end
	return PackedVector2Array([
		a,Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b,
		Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut)
	])

func plate(box:Rect2,c:Color,cut=12.0):
	draw_colored_polygon(plate_points(box,cut),c)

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
		3 when touch.enabled:
			draw_circle(Vector2.ZERO,15,c,false,2.5,true)
			draw_circle(Vector2(0,-7),2.3,c)
			draw_line(Vector2(0,-2),Vector2(0,9),c,3,true)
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
	for i in TITLE_ACTIONS.size():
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
		label("操作说明" if touch.enabled and i==3 else TITLE_ACTIONS[i],981,y+(37 if i==1 else 50),28,fg,true)
		if i==1:
			var detail="存档无法读取" if checkpoint.failed else "暂无存档"
			if not disabled:
				var floor_no=checkpoint.data.depth
				detail="第 %02d 层 · %s"%[floor_no,D.THEMES[D.theme_index(floor_no)][0]]
			label(detail,981,y+61,14,fg)
		if active:arrow(Vector2(1170+3*sin(clock*4),y+39),1,fg)
	label("v%s    /    同人作品"%ProjectSettings.get_setting("application/config/version"),45,682,15,Color(PAPER,0.85),true)
	label("Bilibili：浊酒十千",225,682,15,Color(PAPER,0.85),true)
	if not touch.enabled:label("↑ ↓   选择      ENTER   确认",984,682,16,PAPER,true)

# All deck positions are measured at the character's feet in the unzoomed cabin.
const SPOTS=Halls.RESIDENT_HALLS[Halls.HOME].operators
const DOOR=Vector2(640,218)

func world(p):
	return HOME+(p-camera_pos)*(1.0+1.75*focus)

func near_door():
	return absf(deck_pos.x-DOOR.x)<118 and deck_pos.y<=311

func _physics_process(dt):
	if state=="joint":
		joint.physics(dt)
		return
	if state!="deck":
		super(dt)
		return
	if replace_prompt or hall_slide>0:return
	step_deck(movement_input(),dt)

func step_deck(direction,dt):
	if direction.is_zero_approx():
		motion.travel(0)
		return
	if direction.x!=0:deck_facing=1 if direction.x>0 else -1
	var pos=deck_pos+direction.limit_length()*302.0*dt

	# Cabinets flank the central deck. The threshold is recessed into the back wall.
	pos=pos.clamp(Vector2(165,247),Vector2(1115,652))
	if absf(pos.x-DOOR.x)>85:pos.y=maxf(pos.y,270)
	var old_passage=near_passage()
	motion.travel(deck_pos.distance_to(pos))
	deck_pos=pos
	if near_passage()!=old_passage:update_cursor()

func marker(p,col):
	var pulse=sin(clock*4)*3 if smooth_camera else 0.0
	var point=p+Vector2(0,pulse)
	draw_colored_polygon(PackedVector2Array([point+Vector2(-11,-12),point+Vector2(11,-12),point]),col)
	draw_line(point+Vector2(-11,-17),point+Vector2(11,-17),col,2)

func deck_actor(i,z,pos,active):
	var h=D.HEROES[i]
	var color=Color(h[5])
	var controlling=state=="deck" and i==selected
	var dir=deck_facing if controlling else (-1 if Halls.ROOMS[Halls.residence(i)].operators[i].x>HOME.x else 1)
	if not controlling and i in [D.BLEMISHINE,D.FLAMETAIL]:dir=1 if i==D.BLEMISHINE else -1
	# Keep both ends of Wang's silhouette between the profile controls.
	if i==D.WANG and focus>0:
		var fit=smoothstep(0.6,1.0,focus)
		z*=1.0-0.10*fit
		pos+=Vector2(dir*20,-9)*fit
	if Sui.URSUS.has(i) and focus>0:
		var fit=smoothstep(0.6,1.0,focus)
		pos.x-=dir*[44,11,15,0,17][i-D.TALULAH]*fit
	if Sui.STUDENTS.has(i) and focus>0:
		var fit=smoothstep(0.6,1.0,focus)
		pos.x-=dir*(62 if i==D.ZIMA else 78)*fit
		z*=1.0-0.095*fit
	if Sui.IBERIA.has(i) and focus>0:
		var fit=smoothstep(0.6,1.0,focus)
		pos.x-=dir*[0,56,0,59][i-D.LODESTAR]*fit
		z*=1.0-0.08*fit
	if Sui.KAZIMIERZ.has(i) and focus>0:
		var fit=smoothstep(0.6,1.0,focus)
		pos.x-=dir*[37,63,-2,44,30][i-D.MLYNAR]*fit
		z*=1.0-0.09*fit
		if i==D.BLEMISHINE:pos.y-=9*fit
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
	if Sui.KAZIMIERZ.has(i):
		var frame=motion.frame() if controlling else motion.IDLE
		Equipment.KazimierzGear.held(self,i,pos-Vector2(0,bob*z),frame,dir,sz*z*(0.91 if controlling else 1.0),false,true)
	if i==D.LODESTAR:
		var frame=motion.frame() if controlling else motion.IDLE
		Equipment.IberiaGear.held(self,i,pos-Vector2(0,bob*z),frame,dir,sz*z*(0.91 if controlling else 1.0),false,true)
	if Sui.URSUS.has(i):
		var frame=motion.frame() if controlling else motion.IDLE
		Equipment.UrsusGear.held(self,i,pos-Vector2(0,bob*z),frame,dir,sz*z*(0.91 if controlling else 1.0),false,true)
	if controlling:
		draw_operator(i,pos,sz*z*0.91,dir,Color.WHITE,bob*z)
	else:
		if i==D.NIAN:Equipment.SuiGear.NianFX.behind(self,pos+Vector2.UP*bob*z,dir,sz*z,false)
		icon(h[4],center,sz*z/24.0,dir,Color.WHITE if lit else Color(0.78,0.83,0.92))
	Equipment.in_cabin(self,i,pos,dir,z,bob)
	if state=="select" and focus<0.05 and active:
		marker(pos-Vector2(0,140),color)
	if controlling and focus<0.05 and not near_door():
		marker(pos-Vector2(0,128),color)

func cross_view():
	if state in ["profile","deck"]:
		var hot=hover==HIT_RESELECT
		plate(RESELECT,ORANGE if hot else Color(BLACK,0.92),8)
		arrow(RESELECT.get_center()-Vector2(51,0),-1,BLACK if hot else WHITE,8)
		mid("返回选人",185,61,20,BLACK if hot else WHITE,true)
		if state=="profile":return
	var selected_x=hover==HIT_BACK
	plate(CROSS,ORANGE if selected_x else Color(BLACK,0.92),8)
	var p=CROSS.get_center()
	for i in [1,-1]:
		var v=Vector2(10,10*i)
		draw_line(p-v,p+v,BLACK if selected_x else WHITE,3,true)

func draw_hall(id,offset):
	var room_data=Halls.ROOMS[id]
	var z=1.0+focus*1.75
	draw_texture_rect(hall_texture(id),Rect2(world(Vector2.ZERO)+offset,SCREEN.size*z),false)
	Halls.light_room(self,id,offset,z)
	if focus>0:
		draw_rect(SCREEN,Color(BLACK,0.48*focus))
	# The passage stays on the floor while operators walk across it.
	if guides_visible():
		var close=near_passage()
		for side in room_data.links:
			var hot=close==side or hover==(HIT_LEFT if side<0 else HIT_RIGHT)
			Halls.draw_guide(self,side,hot)
	# A visiting operator walks independently of this room's resident roster.
	var feet=room_data.operators.duplicate()
	if state=="deck":
		if hall_slide>0:feet.erase(selected)
		else:feet[selected]=deck_pos
	# Keep the outgoing hall's own highlight until it leaves the screen.
	var active_id=hall_choices.get(id,-1) if state=="select" and id!=hall else selected
	var order=feet.keys()
	order.sort_custom(func(a,b):return feet[a].y<feet[b].y)
	for i in order:
		if focus>0.4 and i!=selected:continue
		deck_actor(i,z,world(feet[i])+offset,i==active_id)

func selection_hint():
	if roster().is_empty():
		var action="轻触两侧箭头切换大厅" if touch.enabled else "A / D  切换大厅"
		return "%02d / %02d     ·     开放参观     ·     %s"%[Halls.ROOMS[hall].number,Halls.ROOMS.size(),action]
	if touch.enabled:return "轻触干员查看详情     ·     轻触两侧箭头切换大厅"
	return "A / D  切换大厅     ·     W / S  选择干员     ·     点击或按 ENTER 查看详情"

func cabin_view():
	draw_rect(SCREEN,BLACK)
	if hall_slide>0:
		var progress=smoothstep(0.0,1.0,1.0-hall_slide/Halls.SLIDE_TIME)
		var distance=Vector2.RIGHT*SCREEN.size.x*slide_direction
		var offset=-(progress*distance).round()
		draw_hall(previous_hall,offset)
		draw_hall(hall,offset+distance)
		draw_rect(SCREEN,Color(BLACK,0.2*sin(PI*progress)))
		# During the pan the controlled operator crosses the join exactly once.
		if state=="deck":deck_actor(selected,1.0,previous_foot.lerp(deck_pos,progress),true)
		elif state=="select":cross_view()
		return
	draw_hall(hall,Vector2.ZERO)
	if state=="profile":
		if focus>0.6:details()
	elif focus<0.08:
		if state=="deck":
			door_prompt()
			if touch.enabled and not replace_prompt:TouchHUD.stick(self)
		else:
			plate(Rect2(459,23,362,58),Color(BLACK,0.92))
			mid(Halls.ROOMS[hall].title,640,62,27,PAPER,true)
			footer(selection_hint())
		if message_time>0 and not replace_prompt:
			plate(Rect2(476,595,328,45),Color(BLACK,0.95),8)
			mid(message,640,624,19,PAPER,true)
	cross_view()

func footer(s):
	plate(Rect2(329,658,622,44),Color(BLACK,0.90),8)
	mid(s,640,687,16,PAPER,true)

func door_prompt():
	var ready=near_door()
	var col=CYAN if ready else ORANGE
	plate(Rect2(496,39,288,52),Color(BLACK,0.95))
	var prompt="轻触选择模式" if touch.enabled else "E   选择模式"
	mid(prompt if ready else "选择模式",640,74,23,col,true)
	glow(Vector2(640,144),89,col,0.16)
	if ready:
		footer("轻触上方舱门选择模式" if touch.enabled else "按 E 或点击舱门选择模式      /      ESC 重新选人")
		return
	for j in 2:
		var tip=DOOR+Vector2(0,-75+j*16-(sin(clock*4)*4 if smooth_camera else 0.0))
		draw_polyline(PackedVector2Array([tip+Vector2(-14,10),tip,tip+Vector2(14,10)]),col,4,true)
	var side=near_passage()
	if touch.enabled:
		footer("拖动摇杆移动     ·     靠近后轻触舱门选择模式     ·     轻触箭头切换大厅")
	elif side:
		footer("E   "+Halls.passage_label(hall,side)+"      /      WASD  移动      /      ESC  重新选人")
	else:
		footer("WASD  移动    /    舱门按 E 选择模式    /    侧边按 E 切换大厅    /    ESC  选人")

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
	var size=src.size*minf(568.0/src.size.y,350.0/src.size.x)
	draw_texture_rect_region(portraits[h[4]],Rect2(Vector2(x+180,389)-size/2,size),src)
	plate(Rect2(437,49,406,113),Color(BLACK,0.9))
	rect(437,49,370,3,c)
	mid(h[0],640,109,43,WHITE,true)
	var sep="  /  " if selected in [D.ZIMA,D.LODESTAR,D.NEARL] else "     /     "
	fit_mid(h[1]+sep+h[2]+sep+h[3],640,142,16 if selected in [D.ZIMA,D.LODESTAR,D.NEARL] else 19,13,378,c,true)
	for j in (2 if roster().size()>1 else 0):
		var box=profile_arrow(j)
		plate(box,c if hover==j+1 else Color(BLACK,0.84),7)
		arrow(box.get_center(),-1 if j==0 else 1,BLACK if hover==j+1 else WHITE,13)
	plate(Rect2(426,582,428,77),Color(BLACK,0.92))
	var values=[str(h[6]),str(D.ARMOR[selected]),str(h[7]),"%.2f 秒"%h[8],"%.2f 秒"%D.HIT_GRACE[selected]]
	var edges=[426,500,574,648,751,854]
	for j in values.size():
		var tx=(edges[j]+edges[j+1])*0.5
		mid(["生命","护甲","攻击","攻击间隔","受击保护"][j],tx,609,15,GRAY)
		mid(values[j],tx,643,20,PAPER,true)
		if j>0:rect(edges[j],600,1,42,Color(WHITE,0.29))
	plate(Rect2(right,82,350,480),Color(BLACK,0.95),20)
	rect(right,82,310,3,c)
	label("技能介绍",right+22,124,25,WHITE,true)
	label(INFO[selected],right+19,156,14 if selected>=D.LAPPLAND else 15,Color("d0dbe4"))
	for j in 3:
		var skill=h[9][j]
		var y=175+j*127
		var accent=ORANGE if j==2 else c
		rect(right+18,y,313,1,Color(WHITE,0.17))
		var badge_width=64 if touch.enabled else 35
		var badge=TouchHUD.ACTION_LABELS[j+1] if touch.enabled else "UIO"[j]
		plate(Rect2(right+19,y+15,badge_width,35),accent,5)
		mid(badge,right+19+badge_width/2,y+40,17 if touch.enabled else 20,BLACK,true)
		label(skill[0],right+31+badge_width,y+40,19,PAPER,true)
		if j==2 and not touch.enabled and skill[0].length()<=6:label("终结技",right+(196 if skill[0].length()==6 else 185),y+39,14,ORANGE,true)
		var cd=str(skill[1]).trim_suffix(".0")+" 秒"
		if selected==D.NEARL and j==0:cd="本层常驻"
		label(cd,right+241,y+38,15,accent,true,88,HORIZONTAL_ALIGNMENT_RIGHT)
		var lines=skill[2].split("\n")
		for line in lines.size():
			var baseline=65+line*23 if lines.size()>2 else 78+line*24
			label(lines[line],right+19,y+baseline,15 if selected>=D.LAPPLAND else 16,Color("d7e2ec"))
	var btn=Rect2(right,ACCEPT.position.y,350,76)
	plate(btn,PAPER if hover==0 else c,15)
	label("确定选择",right+32,632,28,BLACK,true)
	if not touch.enabled:label("ENTER",right+224,628,16,BLACK,true)
	arrow(Vector2(right+316,621),1,BLACK)
