extends SceneTree

const T=preload("res://scripts/touch_controls.gd")
const HUD=preload("res://scripts/touch_hud.gd")
var g
var failures=0
var checks=0

func _initialize():
	call_deferred("run")

func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func finger(id:int,p:Vector2,down=true,canceled=false):
	var event=InputEventScreenTouch.new()
	event.index=id
	event.position=p
	event.pressed=down
	event.canceled=canceled
	root.push_input(event,true)

func tap(p:Vector2,id=0):
	finger(id,p)
	finger(id,p,false)

func move(id:int,p:Vector2):
	var event=InputEventScreenDrag.new()
	event.index=id
	event.position=p
	root.push_input(event,true)

func ticks(count):
	for n in count:g._physics_process(1.0/60)

func layout():
	check(not ProjectSettings.get_setting("application/config/quit_on_go_back"),"Android back is handled in game")
	check(ProjectSettings.get_setting("display/window/handheld/orientation")==DisplayServer.SCREEN_SENSOR_LANDSCAPE,"sensor landscape")
	check(not Input.is_emulating_mouse_from_touch(),"no synthetic mouse clicks")
	check(HUD.ACTION_LABELS==["普攻","技能一","技能二","技能三","闪避"],"mobile action labels in input order")
	var ui_font=preload("res://art/fonts/NotoSansSC-UI.ttf")
	for i in T.KEYS.size():
		var title=HUD.ACTION_LABELS[i]
		for c in title:check(ui_font.has_char(c.unicode_at(0)),"bundled label glyph "+c)
		var r=T.RADII[i]-6
		if i==0:
			var attack_width=ui_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,HUD.ATTACK_SIZE).x
			check(Vector2(attack_width/2,35).length()<r,"attack label fits")
			continue
		var ready_width=ui_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,HUD.READY_SIZE).x
		var timer_width=ui_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,HUD.TIMER_LABEL_SIZE).x
		check(Vector2(ready_width/2,14).length()<r,"ready label fits "+title)
		check(Vector2(timer_width/2,31).length()<r,"timer label fits "+title)
	var guide=g.Halls.guide_rect(-1)
	check(T.DECK_STICK.y-T.DECK_RADIUS-8>guide.end.y,"joystick clear of deck guide")
	for i in T.CENTERS.size():
		var p=T.CENTERS[i]
		var r=T.RADII[i]
		check(g.SCREEN.grow(-r-5).has_point(p),"button fully on screen "+str(i))
		check(g.touch.button_at(p)==i,"correct button "+str(i))
		for j in range(i):
			check(p.distance_to(T.CENTERS[j])>r+T.RADII[j]+10,"separate fingers "+str(i)+"/"+str(j))
		for lot in g.Shop.SLOTS:
			var area=T.slot_rect(lot)
			check(p.distance_to(p.clamp(area.position,area.end))>r+5,"item clear of combat key "+str(i))
		for door in g.DOORS:
			var area=T.door_rect(door)
			check(p.distance_to(p.clamp(area.position,area.end))>r+5,"door clear of combat key "+str(i))
	check(T.CENTERS[4].x<T.CENTERS[1].x and T.CENTERS[1].y>T.CENTERS[0].y,"dash and U positions")
	check(T.CENTERS[2].x<T.CENTERS[0].x and T.CENTERS[3].x>T.CENTERS[0].x and T.CENTERS[3].y<T.CENTERS[2].y,"I/O arc")
	check(HUD.time_text(0.0001)=="0.1" and HUD.time_text(0.8)=="0.8" and HUD.time_text(10.0)=="10.0","ceiling tenths")

func lobby():
	check(not g.touch.enabled,"regular desktop starts in keyboard mode")
	tap(g.title_button(2).get_center())
	check(g.touch.enabled and g.state=="settings","first touch opens settings once")
	var track=Vector2(g.Settings.TRACK_LEFT,g.setting_row(g.Settings.MUSIC).get_center().y)
	var volume60=track+Vector2.RIGHT*g.Settings.TRACK_WIDTH*0.6
	finger(1,track)
	move(1,volume60)
	finger(1,volume60,false)
	check(g.music_level==6 and g.dragging==-1,"volume slider")
	tap(g.CONFIG_BACK.get_center())
	tap(g.title_button(3).get_center())
	check(g.state=="help","mobile help replaces quit")
	tap(HUD.HELP_BACK.get_center())
	tap(g.title_button(0).get_center())
	g._process(0.6)
	check(g.state=="select","touch starts selection")
	# A touch-to-mouse duplicate at an operator must not open a new screen.
	var simulated=InputEventMouseButton.new()
	simulated.device=InputEvent.DEVICE_ID_EMULATION
	simulated.button_index=MOUSE_BUTTON_LEFT
	simulated.pressed=true
	simulated.position=Vector2(289,315)
	g._input(simulated)
	check(g.state=="select","ignore emulated click")
	tap(g.Halls.guide_rect(1).get_center())
	g._process(0.6)
	check(g.hall=="penguin","open safehouse")
	tap(Vector2(915,310))
	g.tick_camera(1)
	check(g.state=="profile" and g.selected==4,"touch operator")
	tap(g.PREV.get_center())
	g.tick_camera(1)
	check(g.selected==3,"profile arrows")
	tap(g.ACCEPT.get_center())
	g.tick_camera(1)
	check(g.state=="deck","deploy")
	tap(g.DOOR)
	check(g.state=="deck","door requires proximity")
	finger(6,T.DECK_STICK)
	move(6,T.DECK_STICK+Vector2.RIGHT*70)
	ticks(69)
	move(6,T.DECK_STICK+Vector2.UP*75)
	ticks(13)
	finger(6,T.DECK_STICK,false)
	check(g.near_door(),"walk to door using joystick")
	tap(g.DOOR)
	check(g.state=="play" and g.selected==3 and g.depth==1,"touch door starts floor")

func aspect_ratios():
	for size in [Vector2i(1600,720),Vector2i(1024,768),Vector2i(932,430),Vector2i(1280,720)]:
		root.size=size
		await process_frame
		g.start_run(0)
		var offset=g.touch.margin
		var screen=g.get_viewport_rect()
		var excess=size.x*9-size.y*16
		check((offset.x>0)==(excess>0) and (offset.y>0)==(excess<0),"logical bounds "+str(size))
		for i in T.KEYS.size():
			var p=g.touch.center_at(i)
			var radius=T.RADII[i]+5
			check(screen.grow(-radius).has_point(p+offset),"safe area "+str(size))
			for j in range(i):
				check(p.distance_to(g.touch.center_at(j))>radius+T.RADII[j]+5,"separate buttons "+str(size))
			for door in g.DOORS:
				var box=T.door_rect(door)
				check(p.distance_to(p.clamp(box.position,box.end))>radius,"door clear at "+str(size))
			for lot in g.Shop.SLOTS:
				var box=T.slot_rect(lot)
				check(p.distance_to(p.clamp(box.position,box.end))>radius,"shop clear at "+str(size))
		finger(1,offset+g.touch.base()+Vector2.LEFT*61)
		finger(2,offset+g.touch.center_at(0))
		tap(offset+g.touch.center_at(1),3)
		check(g.touch.move.x<-0.9 and g.attack_time>0 and g.buffs[0]>0,"multi-touch after resize "+str(size))
		tap(offset+T.PAUSE.get_center(),3)
		check(g.state=="pause" and not g.touch.pressed(0),"pause on "+str(size))
		tap(offset+T.PAUSE_OPTIONS[3].get_center())
		check(g.state=="play","resume on "+str(size))
		g.state="win"
		tap(g.results.RETURN_BUTTON.get_center()+offset)
		check(g.state=="select","return on "+str(size))
	g.start_run(0)
	finger(0,T.CENTERS[0])
	root.size=Vector2i(430,932)
	await process_frame
	check(g.state=="pause" and g.touch.held.is_empty(),"turning upright pauses with no stuck input")
	root.size=Vector2i(1280,720)
	await process_frame

func combat():
	g.start_run(0)
	g.crates.clear()
	g.enemies.clear()
	g.spawn(g.player+Vector2(355,0),1)
	g.enemies[0].hp=9999
	g.enemies[0].cd=30
	var start=g.player
	finger(2,T.STICK)
	move(2,T.STICK+Vector2(3,4))
	check(g.movement_input()==Vector2.ZERO,"neutral dead zone")
	move(2,T.STICK+Vector2(36,0))
	check(g.movement_input().x>0.2 and g.movement_input().x<0.8,"analog speed")
	move(2,T.STICK+Vector2(110,-110))
	finger(5,T.CENTERS[0])
	check(g.bullets.size()==1 and g.touch.pressed(0),"instant attack")
	ticks(20)
	check(g.player.is_equal_approx(start+Vector2(1,-1).normalized()*80) and g.bullets.size()>=2,"move while holding J")
	finger(8,T.CENTERS[1])
	check(g.buffs[0]==5 and g.skill_cd[0]==15,"third finger casts U")
	move(8,T.CENTERS[3])
	finger(8,T.CENTERS[3],false)
	check(g.skill_cd[2]==0 and g.touch.pressed(0),"sliding across O cannot cast it")
	tap(T.CENTERS[4],9)
	check(g.dash_time>0 and g.dash_dir.is_equal_approx(Vector2(1,-1).normalized()),"dash uses current joystick")
	ticks(8)
	var remaining=g.dash_cd
	tap(T.CENTERS[4],9)
	check(g.dash_cd==remaining and g.dash_time==0,"dash respects cooldown")
	tap(T.CENTERS[2],9)
	check(g.buffs[1]==10 and g.spirit_active(),"I activates spirit")
	tap(T.CENTERS[3],9)
	check(g.buffs[2]==10 and g.attack_power()==52.5,"O while stick and J held")
	ticks(10)
	check(g.skill_cd[0]==15 and g.skill_cd[1]==20 and g.skill_cd[2]==30,"active duration before cooldown")
	finger(2,T.STICK,false,true)
	check(g.touch.move==Vector2.ZERO and g.touch.pressed(0),"cancel only joystick")
	finger(5,T.CENTERS[0],false,true)
	check(not g.touch.pressed(0),"cancel J")
	finger(0,T.STICK+Vector2.RIGHT*70)
	finger(1,T.CENTERS[0])
	tap(T.PAUSE.get_center(),4)
	check(g.state=="pause" and g.touch.move==Vector2.ZERO and g.touch.held.is_empty(),"pause resets all touches")
	var time=g.run_time
	ticks(4)
	check(time==g.run_time,"pause freezes game")
	finger(1,T.CENTERS[0],false)
	finger(0,T.STICK,false)
	tap(T.PAUSE_OPTIONS[3].get_center())
	check(g.state=="play" and not g.touch.pressed(0),"resume has no ghost attack")
	g.start_run(1)
	g.freeze_left=2.0
	finger(3,T.CENTERS[0])
	tap(T.CENTERS[2])
	tap(T.CENTERS[4])
	check(g.skill_cd[1]==0 and g.dash_time==0 and g.attack_time==0 and not g.touch.pressed(0),"freeze locks actions")
	g.freeze_left=0.0
	g.boss_intro=0.7
	tap(T.CENTERS[2])
	tap(T.CENTERS[4])
	check(g.skill_cd[1]==0 and g.dash_time==0,"intro locks abilities")
	g.boss_intro=0.0
	finger(3,T.CENTERS[0])
	move(3,T.CENTERS[1])
	check(not g.touch.pressed(0) and g.skill_cd[0]==0,"drag out stops J without U")
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.state=="pause" and g.touch.tap_id==T.NONE,"background pauses")
	g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(g.state=="play","Android back resumes")
	for index in g.D.HEROES.size():
		g.start_run(index)
		g.enemies[0].p=g.player+Vector2(55,0)
		g.enemies[0].hp=9999
		tap(T.CENTERS[0])
		check(g.attack_time>0,"J for "+str(index))
		tap(T.CENTERS[1])
		tap(T.CENTERS[2])
		tap(T.CENTERS[3])
		check(g.skill_cd.min()>0,"U/I/O for "+str(index))
		tap(T.CENTERS[4])
		check(g.dash_cd>0,"SHIFT for "+str(index))

func room_test(kind:String):
	g.enemies.clear()
	g.crates.clear()
	g.room.kind=kind
	g.room.cleared=true
	g.room.used=false
	g.room.exit=kind=="exit"
	g.player=g.CENTER
	g.door_delay=0

func interact():
	g.start_run(0)
	room_test("shop")
	g.room.stock=[g.Shop.MEDKIT,3,4,5,6,7]
	g.coins=1000
	var p=g.Shop.SLOTS[5]
	tap(p)
	check(g.coins==1000,"remote purchase refused")
	g.player=p
	tap(g.Shop.SLOTS[4])
	check(g.coins==1000,"tapping another lot never buys nearest")
	finger(3,p)
	move(3,p+Vector2(0,-90))
	finger(3,p,false)
	finger(4,p)
	finger(4,p,false,true)
	check(g.coins==1000,"drag or canceled tap never buys")
	var price=g.shop_price(5)
	tap(p+Vector2.UP*24)
	tap(p)
	check(g.coins==1000-price and g.inventory==[7] and g.room.stock[5]==g.Shop.SOLD,"buy exact item once")
	g.hp=1
	g.player=g.Shop.SLOTS[0]
	tap(g.player)
	check(g.hp==3,"tap medkit")
	room_test("treasure")
	tap(g.CENTER-Vector2(0,26))
	var coins=g.coins
	var owned=g.inventory.size()
	tap(g.CENTER)
	check(g.room.used and g.coins==coins and g.inventory.size()==owned,"no duplicate treasure")
	room_test("event")
	g.room.event=0
	tap(g.CENTER)
	check(g.state=="event","open event")
	tap(T.LEAVE.get_center())
	check(g.state=="play" and not g.room.used,"back without choosing")
	tap(g.CENTER)
	tap(T.card(1).get_center())
	check(g.choice==1 and g.state=="event","event choice requires confirmation")
	tap(T.PICK.get_center())
	check(g.coins==coins+10 and g.room.used,"confirm event")
	g.state="reward"
	g.options=[19,20,21]
	tap(T.card(2).get_center())
	tap(T.PICK.get_center())
	check(g.state=="play" and g.inventory.has(21),"touch reward")
	for i in 4:
		var neighbor=g.cell+g.Plan.DIRS[i]
		if neighbor in g.plan:
			g.player=g.DOORS[i]-Vector2(g.Plan.DIRS[i])*78
			tap(g.DOORS[i])
			check(g.cell==neighbor,"nearby open door")
			break
	room_test("exit")
	tap(g.CENTER)
	check(g.depth==2,"tap next floor")

func dialogs():
	g.inventory=range(38)
	tap(T.MAP.get_center())
	finger(2,T.LIST.get_center())
	move(2,Vector2(800,-120))
	finger(2,Vector2(800,-120),false)
	check(g.pause_scroll==12,"pause scrolling bounded")
	tap(T.PAUSE_OPTIONS[2].get_center())
	check(g.state=="abandon","ask before clearing")
	tap(T.CANCEL.get_center())
	check(g.state=="pause" and not g.checkpoint.data.is_empty(),"keep checkpoint")
	tap(T.PAUSE_OPTIONS[0].get_center())
	check(g.state=="title","return to title")
	tap(g.title_button(1).get_center())
	check(g.depth==2 and g.state=="play","continue floor")
	tap(T.PAUSE.get_center())
	tap(T.PAUSE_OPTIONS[0].get_center())
	tap(g.title_button(0).get_center())
	g._process(1.0)
	tap(g.roster()[0]-Vector2(0,70))
	g.tick_camera(1)
	tap(g.ACCEPT.get_center())
	g.tick_camera(1)
	g.deck_pos=g.DOOR+Vector2(0,49)
	tap(g.DOOR)
	check(g.replace_prompt,"confirm before replacing save")
	tap(T.CANCEL.get_center())
	check(not g.replace_prompt and g.checkpoint.data.depth==2,"cancel preserves save")
	tap(g.DOOR)
	tap(T.CONFIRM.get_center())
	check(g.depth==1 and g.state=="play","confirm replacement")
	tap(T.MAP.get_center())
	tap(T.PAUSE_OPTIONS[2].get_center())
	tap(T.CONFIRM.get_center())
	check(g.state=="select" and g.checkpoint.data.is_empty(),"confirmed abandon")
	for result in ["lost","win"]:
		g.start_run(0)
		g.inventory=range(18)
		g.state=result
		var p=g.results.VIEW.get_center()
		finger(2,p)
		move(2,p-Vector2(0,145))
		finger(2,p-Vector2(0,145),false)
		check(g.results.scroll_y==145,"touch scroll "+result)
		tap(g.results.RETURN_BUTTON.get_center())
		check(g.state=="select" and g.music.current=="selection","return from "+result)

func run():
	root.size=Vector2i(1280,720)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=7401
	g.set_physics_process(false)
	g.set_process(false)
	g.checkpoint.open("user://mobile_test_%d.save"%OS.get_process_id())
	layout()
	lobby()
	await aspect_ratios()
	combat()
	interact()
	dialogs()
	g.checkpoint.clear()
	print("Touch controls: ",checks," checks. Failures: ",failures)
	quit(int(failures>0))
