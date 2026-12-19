extends "res://scripts/joint/party.gd"
const Art=preload("res://scripts/joint/art.gd")
const Screen=preload("res://scripts/joint/screen.gd")
const BACK=Rect2(28,20,96,49)
const HOME=Rect2(125,20,137,49)
const STATS=Rect2(41,110,212,62)
const PLAY=Rect2(965,600,268,82)
const RADAR_BUTTONS=[Rect2(747,124,236,212),Rect2(1000,124,236,212),Rect2(747,392,236,212),Rect2(1000,392,236,212)]
const WHEEL=Rect2(813,80,467,492)
const CREATE=Rect2(962,610,284,78)
const TRACK=Rect2(1226,148,9,436)
const GRID=Rect2(495,140,717,448)
const ROOM_ACTION=Rect2(962,613,274,72)
const DIRECT_ENDPOINT=Rect2(45,654,385,34)
const ADDRESS=Rect2(41,114,388,61)
const METHOD=[Rect2(743,163,238,58),Rect2(993,163,237,58)]
const EDIT_ADDR=Rect2(748,280,475,57)
const EDIT_CODE=Rect2(748,390,475,57)
const LAN_ADDR=Rect2(748,479,475,53)
const NET_SUBMIT=Rect2(742,564,490,72)
const HELP=Rect2(1174,646,62,49)
const EXIT_YES=Rect2(391,401,236,62)
const EXIT_NO=Rect2(653,401,236,62)
const CLOSE=Rect2(916,138,58,58)
const NONE=-99
var art=Art.new()
var hover=""
var focus_index=0
var source_page=""
var host_form=false
var addr:LineEdit
var key_box:LineEdit
var focus_level=0.0
var focus_op=0
var grid_scroll=0.0
var scroll_goal=0.0
var pointer_id=NONE
var down_point=Vector2.ZERO
var pressed=""
var dragged=false
var start_value=0.0
var drag_bar=false
var exit_home=false
var click_addr=""

func attach(g):
	init(g)
	addr=editor(false)
	key_box=editor(true)

func editor(digits):
	var edit=LineEdit.new()
	edit.hide()
	game.add_child(edit)
	edit.add_theme_font_override("font",game.bold)
	edit.add_theme_font_size_override("font_size",24 if digits else 19)
	edit.add_theme_color_override("font_color",Color("eff8f4"))
	edit.add_theme_color_override("font_placeholder_color",Color("8a9f9d"))
	edit.add_theme_color_override("caret_color",Art.TEAL)
	edit.add_theme_color_override("selection_color",Color("236f66"))
	edit.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	edit.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	edit.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER if digits else LineEdit.KEYBOARD_TYPE_DEFAULT
	edit.max_length=6 if digits else 200
	edit.context_menu_enabled=true
	edit.placeholder_text="六位数字" if digits else "IP 或服务地址"
	edit.text_submitted.connect(func(_value):
		if not digits and key_box.visible:key_box.grab_focus()
		else:
			edit.release_focus()
			submit()
	)
	if digits:
		edit.text_changed.connect(func(value):
			var clean=""
			for c in value:
				if c in "0123456789":clean+=c
			if clean!=value:
				key_box.text=clean
				key_box.caret_column=clean.length()
		)
	return edit

func place_editor(edit,box):
	edit.position=box.position+Vector2(15,4)
	edit.size=box.size-Vector2(29,8)
	edit.show()

func edit_fields():
	addr.hide()
	key_box.hide()
	if page!="address" or pending or dialog!="":return
	var lan=mode=="lan"
	if not (mode=="direct" and host_form):
		addr.placeholder_text="例  192.168.1.8" if lan else ("例  ws://192.168.1.8:27873" if mode=="relay" else "房主 IP 或域名，默认端口 27871")
		place_editor(addr,LAN_ADDR if lan else EDIT_ADDR)
	if not host_form and not lan:place_editor(key_box,EDIT_CODE)

func is_typing():
	return addr.has_focus() or key_box.has_focus()

func enter(stats_only=false):
	game.transition("joint")
	game.touch.reset()
	if art.topography==null:art.prepare()
	go("cover")
	if stats_only:
		source_page="terminal"
		dialog="stats"

func go(name):
	super(name)
	reset_pointer()
	game.touch.reset()
	focus_index=0
	if name=="room":
		focus_op=0
		grid_scroll=0.0
		scroll_goal=0.0
	if name=="address":
		if mode=="lan":net.start_scan()
		addr.text=service_address if mode=="relay" else (direct_address if mode=="direct" else "")
		key_box.text=""
	if name=="wheel":
		difficulty=clampi(game.difficulty.choice,0,game.difficulty.highest)
		focus_level=float(difficulty)
	edit_fields()

func reset_pointer():
	pointer_id=NONE
	pressed=""
	hover=""
	drag_bar=false
	dragged=false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func exit_menu(home=false):
	shutdown()
	reset_pointer()
	dialog=""
	page=""
	edit_fields()
	game.terminal.show_page(game,"title" if home else "terminal")

func ask_exit(home=false):
	exit_home=home
	dialog="exit"
	reset_pointer()
	game.touch.reset()
	if field!=null:
		if not paused:request_pause()
		field.queue_redraw()
	edit_fields()

func popup(name):
	dialog=name
	reset_pointer()
	edit_fields()

func cancel_popup():
	dialog=""
	if field!=null:field.queue_redraw()
	reset_pointer()
	edit_fields()
	if source_page=="terminal":
		source_page=""
		exit_menu()

func back():
	game.sound("step")
	if dialog!="":cancel_popup()
	elif pending:
		net.close()
		pending=false
		locked_level=-1
		if mode=="lan":net.start_scan()
		edit_fields()
	elif is_typing():
		addr.release_focus()
		key_box.release_focus()
	else:
		match page:
			"cover":exit_menu()
			"radar":go("cover")
			"address":
				net.close()
				go("radar")
			"wheel":go("radar" if mode=="lan" else "address")
			"room":ask_exit()
			"fight":field.route_action(KEY_ESCAPE)
			"result":leave()

func connection_error(reason):
	if not pending:
		leave(reason)
		return
	# Preserve the address, selected difficulty and typed code on a failed attempt.
	pending=false
	locked_level=-1
	net.close()
	if mode=="lan":net.start_scan()
	edit_fields()
	note(reason)

func join_room(address,key=""):
	click_addr=address
	super(address,key)

func submit():
	if pending or page!="address":return
	var value=addr.text.strip_edges()
	if mode=="relay":
		if Link.endpoint(value,Link.RELAY)=="":
			note("请填写双方都能访问的同盟服务地址")
			return
		service_address=value
		store_prefs()
	elif mode=="direct" and not host_form:
		direct_address=value
		store_prefs()
	if host_form:go("wheel")
	else:
		join_room(value,key_box.text)
		edit_fields()

func radar_action(index):
	host_form=index%2==0
	mode="lan" if index<2 else "relay"
	if mode=="lan" and host_form:
		if OS.has_feature("web"):
			note("网页端可通过同盟服务建房，局域网建房请使用客户端")
			return
		go("wheel")
	else:go("address")

func set_level(value):
	if pending or locked_level>=0 or page!="wheel":return
	var dest=clampi(value,0,18)
	if difficulty!=dest:
		local_sound("step",-18)
		difficulty=dest

func tick(dt):
	time+=dt
	age+=dt
	notice_time-=dt
	if page in ["address","room","fight","result"] or pending:service(dt)
	var mix=1.0-exp(-dt*18.0) if game.smooth_camera else 1.0
	focus_level=lerpf(focus_level,float(difficulty),mix)
	if absf(focus_level-difficulty)<0.002:focus_level=difficulty
	grid_scroll=lerpf(grid_scroll,scroll_goal,mix)
	if absf(grid_scroll-scroll_goal)<0.1:grid_scroll=scroll_goal
	if page=="room" and net.seat<1:leave("与房间的连接已断开")

func limit():
	return maxi(0,ceili(D.HEROES.size()/6.0)*114-6-int(GRID.size.y))

func op_box(index):
	return Rect2(GRID.position+Vector2((index%6)*120,floori(index/6.0)*114-grid_scroll),Vector2(108,108))

func row_box(index):
	return Rect2(809+minf(47,absf(focus_level-index)*17),279+(focus_level-index)*104,471,100)

func room_row(i):
	return Rect2(745,155+i*68,485,60)

func thumb():
	var height=TRACK.size.y*GRID.size.y/(limit()+GRID.size.y)
	return Rect2(TRACK.position+Vector2.DOWN*grid_scroll*(TRACK.size.y-height)/maxi(1,limit()),Vector2(TRACK.size.x,height))

func hit(p):
	if dialog=="exit":
		if EXIT_YES.has_point(p):return "yes"
		if EXIT_NO.has_point(p):return "no"
		return ""
	if dialog!="":return "no" if CLOSE.grow(6).has_point(p) or BACK.has_point(p) else ""
	if BACK.has_point(p):return "back"
	if HOME.has_point(p):return "home"
	if pending:return ""
	match page:
		"cover":
			if STATS.has_point(p):return "stats"
			if PLAY.has_point(p):return "play"
		"radar":
			if HELP.has_point(p):return "help"
			for i in 4:
				if RADAR_BUTTONS[i].has_point(p):return "radar"+str(i)
		"address":
			if NET_SUBMIT.has_point(p):return "submit"
			if mode=="lan":
				for i in mini(net.rooms.size(),4):
					if room_row(i).has_point(p):return "ip"+net.rooms.keys()[i]
			else:
				for i in 2:
					if METHOD[i].has_point(p):return "type"+str(i)
		"wheel":
			if CREATE.has_point(p):return "create"
			if WHEEL.has_point(p):
				for i in 19:
					if row_box(i).has_point(p):return "level"+str(i)
		"room":
			if ROOM_ACTION.has_point(p):return "action"
			if ADDRESS.has_point(p):return "address"
			if mode=="direct" and net.seat==1 and DIRECT_ENDPOINT.has_point(p):return "endpoint"
			if TRACK.grow(14).has_point(p):return "thumb"
			if GRID.has_point(p):
				for i in D.HEROES.size():
					if op_box(i).has_point(p):return "op"+str(i)
		"result":
			if ROOM_ACTION.has_point(p):return "finish"
	return ""

func activate(id):
	if id.is_empty():return
	local_sound("step",-16)
	if id=="back":back()
	elif id=="home":
		if page=="room":ask_exit(true)
		else:exit_menu(true)
	elif id=="yes":
		if exit_home:exit_menu(true)
		else:leave()
	elif id=="no":cancel_popup()
	elif id=="help":popup("help")
	elif id=="stats":popup("stats")
	elif id=="play":go("radar")
	elif id.begins_with("radar"):radar_action(id.right(1).to_int())
	elif id.begins_with("type"):
		var kind="relay" if id=="type0" else "direct"
		if mode!=kind:
			mode=kind
			go("address")
	elif id=="submit":submit()
	elif id.begins_with("ip"):
		join_room(id.substr(2))
		edit_fields()
	elif id.begins_with("level"):set_level(id.substr(5).to_int())
	elif id=="create":create_room(service_address)
	elif id.begins_with("op"):
		focus_op=id.substr(2).to_int()
		pick(focus_op)
	elif id=="action":confirm_room()
	elif id in ["address","endpoint"]:
		var value=local_endpoint() if id=="endpoint" else display_address()
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
			DisplayServer.clipboard_set(value)
			note("已复制  "+value)
		else:note(value)
		if net.seat==1 and (mode=="lan" or id=="endpoint") and address_choices.size()>1:
			address_index=(address_index+1)%address_choices.size()
	elif id=="finish":leave()

func local_endpoint():
	if address_choices.is_empty():return ""
	return address_choices[address_index]+":"+str(net.host_port)

func display_address():
	if mode=="relay" or mode=="direct":return net.code
	if mode=="lan" and net.seat>1:return click_addr
	if net.seat==1:return local_endpoint()
	return "P%d"%net.seat

func step_scroll(dy):
	if page=="room":scroll_goal=clampf(scroll_goal+dy*114,0,limit())
	elif page=="wheel":set_level(difficulty-dy)

func keyboard(key):
	var dx=int(key in [KEY_RIGHT,KEY_D])-int(key in [KEY_LEFT,KEY_A])
	var dy=int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W])
	var confirm=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_J,KEY_E]
	if key==KEY_ESCAPE:
		back()
		return
	if dialog!="":
		if confirm:activate("yes" if dialog=="exit" else "no")
		return
	if pending:return
	if key==KEY_HOME:
		activate("home")
		return
	match page:
		"cover":
			if key==KEY_TAB or dy or dx:focus_index=1-focus_index
			if confirm:activate("play" if focus_index==0 else "stats")
		"radar":
			if key==KEY_F1:activate("help")
			if dx or dy:focus_index=posmod(focus_index+dx+dy*2,4)
			if confirm:radar_action(focus_index)
		"address":
			if mode!="lan" and dx:activate("type1" if mode=="relay" else "type0")
			if mode=="lan" and dy:focus_index=posmod(focus_index+dy,mini(4,net.rooms.size())+1)
			if confirm:
				if mode=="lan" and focus_index>0 and focus_index<=net.rooms.size():activate("ip"+net.rooms.keys()[focus_index-1])
				else:submit()
			elif key==KEY_TAB:
				if addr.visible:addr.grab_focus()
				elif key_box.visible:key_box.grab_focus()
		"wheel":
			if dx or dy:set_level(difficulty+dx-dy)
			if confirm:activate("create")
		"room":
			if dx or dy:
				focus_op=clampi(focus_op+dx+dy*6,0,D.HEROES.size()-1)
				var y=floori(focus_op/6.0)*114
				scroll_goal=clampf(scroll_goal,y+108-GRID.size.y,y)
				scroll_goal=clampf(scroll_goal,0,limit())
			if key==KEY_R or (confirm and picked[net.seat-1]==focus_op):confirm_room()
			elif confirm:pick(focus_op)
			if key==KEY_C:activate("address")
		"result":
			if confirm:leave()

func press(p,id):
	if pointer_id!=NONE:return
	if page=="address" and dialog=="" and not pending:
		for edit in [addr,key_box]:
			if not edit.visible:continue
			if edit.get_rect().grow(9).has_point(p):
				if id>=0:
					edit.grab_focus()
					edit.edit()
					edit.caret_column=edit.text.length()
				return
			edit.release_focus()
	pointer_id=id
	down_point=p
	pressed=hit(p)
	dragged=false
	start_value=difficulty if page=="wheel" else grid_scroll
	drag_bar=pressed=="thumb"
	if drag_bar and not thumb().grow(12).has_point(p):
		start_value=clampf((p.y-TRACK.position.y-thumb().size.y/2)*limit()/(TRACK.size.y-thumb().size.y),0,limit())
		scroll_goal=start_value
		grid_scroll=scroll_goal

func motion(p,id):
	var item=hit(p)
	hover=item
	if id==-1:Input.set_default_cursor_shape(Input.CURSOR_ARROW if hover.is_empty() else Input.CURSOR_POINTING_HAND)
	if pointer_id!=id or pending or dialog!="":return
	if down_point.distance_to(p)>10:dragged=true
	if not dragged:return
	var dy=p.y-down_point.y
	if page=="wheel" and WHEEL.has_point(down_point):
		set_level(roundi(start_value+dy/92.0))
	if page=="room" and (GRID.has_point(down_point) or drag_bar):
		if drag_bar:dy*=-limit()/(TRACK.size.y-thumb().size.y)
		scroll_goal=clampf(start_value-dy,0,limit())
		grid_scroll=scroll_goal

func release(p,id,canceled):
	if pointer_id!=id:return
	pointer_id=NONE
	if not canceled and not dragged and down_point.distance_to(p)<15 and pressed==hit(p):activate(pressed)
	pressed=""
	drag_bar=false

func handle(event):
	if page=="fight" and dialog=="":
		field.handle(event)
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if is_typing() and event.keycode!=KEY_ESCAPE:return
			keyboard(event.keycode)
			game.get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:press(event.position,event.index)
		else:release(event.position,event.index,event.canceled)
	elif event is InputEventScreenDrag:motion(event.position,event.index)
	elif event is InputEventMouse and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:motion(event.position,-1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:press(event.position,-1)
			else:release(event.position,-1,event.canceled)
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and not is_typing():back()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and dialog=="":
			step_scroll(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)

func draw_exit(canvas):
	Screen.confirm_exit(canvas,self)

func draw():
	Screen.draw(game,self)
