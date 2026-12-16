extends SceneTree

const UI=preload("res://scripts/settings_view.gd")
const Layout=preload("res://scripts/touch_layout.gd")
const Editor=preload("res://scripts/layout_editor.gd")
const T=preload("res://scripts/touch_controls.gd")
var g
var failures=0
var checks=0
var path="user://test_controls_%d_%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]

func _initialize():
	call_deferred("run")

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		if failures<=24:printerr("FAIL ",note)

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	root.push_input(e,true)

func mouse(p,down):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=p+g.touch.margin
	e.pressed=down
	root.push_input(e,true)

func click(p):
	mouse(p,true)
	mouse(p,false)

func finger(p,down=true,id=0,cancel=false):
	var e=InputEventScreenTouch.new()
	e.pressed=down
	e.index=id
	e.position=p+g.touch.margin
	e.canceled=cancel
	root.push_input(e,true)

func tap(p,id=0):
	finger(p,true,id)
	finger(p,false,id)

func move(p,id=0):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p+g.touch.margin
	root.push_input(e,true)

func drag(p,q):
	finger(p)
	move(q)
	finger(q,false)

func tool(i,id=0):
	tap(Editor.BUTTONS[i].get_center(),id)

func track(i,value):
	return Vector2(UI.TRACK_LEFT+value*UI.TRACK_WIDTH,UI.row(i).get_center().y)

func load_game():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.pref_enabled=true
	g.prefs_path=path
	g.checkpoint.open("user://settings_floor_%d.save"%OS.get_process_id())
	g.rng.seed=812

func check_audio():
	var legacy=ConfigFile.new()
	legacy.set_value("volume","music",6)
	legacy.set_value("volume","effects",4)
	legacy.set_value("display","motion",false)
	check(legacy.save(path)==OK,"write isolated old settings")
	g.load_preferences()
	check(g.music_level==6 and g.music.level==6 and g.effects_level==4 and g.master_level==10,"old volume settings")
	check(not g.muted and not g.smooth_camera,"old motion and no mute")
	check(g.touch.base()==T.STICK and g.touch.anchors.is_empty(),"old layout fallback")
	click(g.title_button(2).get_center())
	check(g.state=="settings" and g.option==UI.MASTER,"settings from main")
	click(track(UI.MASTER,0.63))
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)),0.63),"master gain applied")
	check(g.music_level==6 and g.effects_level==4,"independent gains")
	key(KEY_LEFT)
	check(is_equal_approx(g.master_level,5.8),"keyboard precision")
	click(track(UI.MASTER,0))
	check(AudioServer.is_bus_mute(0) and not g.muted,"zero fully silent")
	click(track(UI.MASTER,0.75))
	check(not AudioServer.is_bus_mute(0),"raising volume after zero")
	key(KEY_M)
	check(g.muted and AudioServer.is_bus_mute(0),"keyboard mute")
	click(UI.MUTE_BOX.get_center())
	check(not g.muted and not AudioServer.is_bus_mute(0) and g.master_level==7.5,"button restores mix")
	click(UI.EDIT_BOX.get_center())
	check(g.state=="layout" and not g.touch.enabled,"mouse editor preview")
	click(Editor.BUTTONS[Editor.PLUS].get_center())
	check(g.editor.draft.sizes[0]==105 and g.touch.sizes[0]==100,"mouse editor independent draft")
	key(KEY_ESCAPE)
	check(g.state=="settings" and g.touch.sizes[0]==100,"escape discards")
	tap(track(UI.MUSIC,0.38))
	check(is_equal_approx(g.music_level,3.8) and is_equal_approx(g.music.level,3.8),"music precision")
	g.sound("gate",-10.0)
	var sound=g.get_child(-1)
	finger(track(UI.EFFECTS,0.5))
	move(track(UI.EFFECTS,0.2))
	check(sound is AudioStreamPlayer and is_equal_approx(sound.volume_linear,db_to_linear(-10.0)*0.25),"live effects gain")
	move(track(UI.EFFECTS,0.0))
	check(sound.volume_linear<0.00001,"mute active effect without affecting music")
	move(track(UI.EFFECTS,1.9))
	check(g.effects_level==10,"drag clamps high")
	move(track(UI.EFFECTS,-0.3))
	check(g.effects_level==0,"drag clamps low")
	move(track(UI.EFFECTS,0.8))
	finger(track(UI.EFFECTS,0.8),false)
	check(g.effects_level==8 and g.dragging==-1,"touch slider release")
	tap(UI.MUTE_BOX.get_center())
	var cfg=ConfigFile.new()
	check(cfg.load(path)==OK and cfg.get_value("volume","muted",false),"persist mute")
	check(is_equal_approx(cfg.get_value("volume","music",0),3.8) and cfg.get_value("volume","effects",0)==8 and cfg.get_value("volume","master",0)==7.5,"persist all levels")
	tap(UI.MUTE_BOX.get_center())
	tap(UI.BACK_BOX.get_center())
	check(g.state=="title","title return")

func check_positions(layout,note):
	for i in Layout.COUNT:
		var pt=layout.center_at(i)
		var r=layout.hit_radius(i)
		check(layout.bounds.grow(-r).has_point(pt),note+" on screen "+str(i))
		for j in i:
			check(layout.center_at(j).distance_to(pt)>r+layout.hit_radius(j),note+" separate hit areas "+str([i,j]))
		for target in layout.reserved:
			check(pt.distance_to(target)>r+23.9,note+" interaction clearance "+str(i))
	var deck=layout.base(true)
	var rad=layout.hit_radius(Layout.MOVE,true)
	for box in [Layout.Halls.guide_rect(-1),Layout.Halls.guide_rect(1),
			Layout.Halls.guide_rect(-1,"lungmen"),Layout.Halls.guide_rect(1,"lungmen"),T.DECK_DOOR]:
		check(deck.distance_to(deck.clamp(box.position,box.end))>rad,note+" deck gates")

func check_editor():
	g.start_run(0)
	var total=g.run_time
	var song=g.music.current
	var floor_data=g.checkpoint.data.duplicate(true)
	finger(g.touch.base())
	tap(T.PAUSE.get_center(),1)
	tap(T.PAUSE_SETTINGS.get_center())
	check(g.state=="settings" and g.settings_return=="pause" and g.music.current==song,"settings keep area music")
	tap(UI.EDIT_BOX.get_center())
	check(g.state=="layout","pause editor")
	var draft=g.editor.draft
	check(g.touch.move.is_zero_approx() and g.touch.stick_id==-1,"input cleared")
	var new_attack=Vector2(1090,250)
	drag(draft.center_at(0),new_attack)
	check(draft.center_at(0).distance_to(new_attack)<0.1,"drag to free area")
	check(g.touch.center_at(0)==T.CENTERS[0],"edit without changing live bindings")
	var size_bar=Editor.TRACKS[0]
	drag(size_bar.get_center(),Vector2(size_bar.end.x-4,size_bar.get_center().y))
	check(draft.sizes[0]==150 and draft.sizes[1]==100,"slider maximum, independent")
	tool(Editor.MINUS)
	tool(Editor.MINUS)
	check(draft.sizes[0]==140,"size step")
	var alpha_bar=Editor.TRACKS[1]
	drag(alpha_bar.get_center(),alpha_bar.position+Vector2(9,32))
	check(draft.opacity[0]==30,"minimum opacity")
	tool(Editor.BRIGHT)
	check(draft.opacity[0]==35 and draft.opacity[1]==100,"opacity step")
	var saved=draft.center_at(0)
	finger(saved)
	move(Vector2(690,295))
	tool(Editor.SAVE,3)
	check(g.state=="layout","second finger cannot commit drag")
	finger(Vector2(690,295),false,0,true)
	check(draft.center_at(0).distance_to(saved)<0.1," OS cancel restores drag")
	finger(saved)
	move(Vector2(105,520))
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.editor.pointer==Editor.NONE and draft.center_at(0).distance_to(saved)<0.1,"focus loss cancels drag")
	drag(draft.center_at(2),draft.center_at(1))
	check_positions(draft,"occupied point")
	drag(draft.center_at(4),Vector2(-900,-180))
	check_positions(draft,"outside edge")
	drag(draft.center_at(3),g.Shop.SLOTS[2])
	check_positions(draft,"shop center")
	drag(draft.base(),Vector2(238,254))
	tool(Editor.PLUS)
	check(draft.sizes[T.MOVE]==105,"independent joystick size")
	var original=draft.points.duplicate()
	tool(Editor.FLIP)
	for i in Layout.COUNT:
		check(absf(1280-original[i].x-draft.center_at(i).x)<0.2,"left hand "+str(i))
	tool(Editor.FLIP)
	tool(Editor.SAVE)
	check(g.state=="settings" and not g.pref_error,"save returns to settings")
	check(g.touch.sizes[0]==140 and g.touch.opacity[0]==35 and g.touch.base().distance_to(Vector2(238,254))<0.1,"save applies draft")
	var saved_layout=g.touch.snapshot()
	tap(UI.EDIT_BOX.get_center())
	tool(Editor.RESET)
	check(draft.sizes[0]==100 and draft.center_at(1)==T.CENTERS[1],"restore default draft")
	tool(Editor.CANCEL)
	check(g.touch.snapshot()==saved_layout,"cancel restores prior layout")
	for i in 90:g._physics_process(1.0/60)
	check(g.run_time==total and g.music.current==song and g.checkpoint.data==floor_data,"time and checkpoint unchanged")
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(g.state=="pause","system back leaves action paused")
	key(KEY_P)
	check(g.state=="settings","P for pause settings")
	key(KEY_ESCAPE)
	tap(T.PAUSE_OPTIONS[3].get_center())
	check(g.state=="play" and g.music.current==song,"resume same field")
	g.enemies.clear()
	g.spawn(g.player+Vector2(120,0),1)
	g.target()
	var attack=g.touch.center_at(0)
	check(g.touch.button_at(attack+Vector2(113,0))==0 and g.touch.button_at(T.CENTERS[0])!=0,"resized hit area follows attack")
	finger(g.touch.base()+Vector2.RIGHT*T.TRAVEL*1.05)
	finger(attack+Vector2(113,0),true,1)
	tap(g.touch.center_at(1),2)
	check(g.touch.move.x>0.99 and g.touch.pressed(0) and g.attack_time>0 and g.buffs[0]>0,"moved controls in actual combat")
	finger(g.touch.base(),false)
	finger(attack,false,1)
	g.checkpoint.clear()
	return saved_layout

func check_reload(profile):
	var prev=g.touch.points.duplicate()
	g.queue_free()
	await process_frame
	load_game()
	g.setup_touch()
	g.load_preferences()
	check(g.touch.sizes==profile.sizes and g.touch.opacity==profile.opacity,"saved parameters after new instance")
	check(is_equal_approx(g.music_level,3.8) and g.master_level==7.5 and g.effects_level==8 and not g.muted,"saved mix after new instance")
	for i in Layout.COUNT:
		check(g.touch.center_at(i).distance_to(prev[i])<0.1,"restored position "+str(i))
	tap(g.title_button(2).get_center())
	tap(UI.EDIT_BOX.get_center())
	var draft=g.editor.draft
	finger(draft.center_at(1))
	move(Vector2(160,206))
	for view in [Vector2i(932,430),Vector2i(1024,768),Vector2i(430,932),Vector2i(1280,720)]:
		root.size=view
		await process_frame
		check(g.editor.pointer==Editor.NONE,"resize cancels pending drag")
		check_positions(draft,"resize "+str(view))
		var p=draft.center_at(3)
		tap(p)
		check(g.editor.selected==3,"transformed pointer "+str(view))
	for i in Layout.COUNT:
		check(draft.center_at(i).distance_to(prev[i])<0.1,"resize round trip "+str(i))
	tool(Editor.RESET)
	tool(Editor.SAVE)
	g.load_preferences()
	check(g.touch.anchors.is_empty() and g.touch.center_at(0)==T.CENTERS[0] and g.touch.base()==T.STICK,"reset saved")
	var broken=ConfigFile.new()
	broken.set_value("volume","master","bad")
	broken.set_value("volume","music",78)
	broken.set_value("touch","layout",{"anchors":[Vector2.INF],"sizes":[-1,"wrong",341,100,75,0],"opacity":[1]})
	broken.save(path)
	g.load_preferences()
	check(g.master_level==10 and g.music_level==10 and g.touch.sizes==[70,100,150,100,75,70],"clamp invalid saved values")
	check(g.touch.anchors.is_empty() and g.touch.opacity[0]==100,"reject broken arrays")

func check_limits():
	var layout=Layout.new()
	layout.set_targets(g.touch.reserved)
	var random=RandomNumberGenerator.new()
	random.seed=2701
	for view in [Vector2(1280,720),Vector2(1640,720),Vector2(1280,960)]:
		layout.layout(view)
		for pass_index in 12:
			var points=[]
			for i in Layout.COUNT:
				points.append(Vector2(random.randf(),random.randf()) if pass_index>1 else Vector2.ONE*pass_index)
			layout.restore({"anchors":points,"sizes":[150,150,150,150,150,150]})
			check_positions(layout,"max scale "+str(view))
			layout.mirror()
			check_positions(layout,"max mirrored "+str(view))

func run():
	root.size=Vector2i(1280,720)
	load_game()
	check_audio()
	var profile=check_editor()
	await check_reload(profile)
	check_limits()
	g.checkpoint.clear()
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Settings checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
