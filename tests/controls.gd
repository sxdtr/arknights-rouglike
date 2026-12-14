extends SceneTree

var g
var failures=0

func check(ok,what):
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func key(code,down):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func mouse(pos,pressed):
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=pressed
	ev.position=pos
	root.push_input(ev,true)

func click(pos):
	mouse(pos,true)
	mouse(pos,false)

func _initialize():
	call_deferred("go")

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=422
	await process_frame
	check(g.state=="title","title")
	click(g.title_button(2).get_center())
	check(g.state=="settings","settings")
	click(Vector2(683,242))
	click(Vector2(645,314))
	check(g.music_level==5 and g.effects_level==3,"volume controls")
	click(Vector2(780,460))
	check(not g.smooth_camera,"reduce motion")
	click(g.CONFIG_BACK.get_center())
	check(g.state=="title","back to title")
	click(g.title_button(0).get_center())
	check(g.state=="select","cabins")
	click(g.SPOTS[1]-Vector2(0,34))
	check(g.state=="profile" and g.selected==1 and g.focus==1,"no-motion focus from sprite")
	click(g.CROSS.get_center())
	check(g.state=="select" and g.focus==0,"close profile")
	g.smooth_camera=true
	for i in 3:
		click(g.SPOTS[i]-Vector2(0,46))
		check(g.state=="profile" and g.selected==i,"click operator")
		g.tick_camera(0.25)
		check(g.focus>0.0 and g.focus<1.0,"smooth focus")
		g.tick_camera(0.4)
		check(g.world(g.SPOTS[i]-Vector2(0,55)).distance_to(g.HOME)<1,"camera centered")
		click(g.NEXT.get_center())
		check(g.selected==(i+1)%3,"next")
		click(g.PREV.get_center())
		check(g.selected==i,"previous")
		g.tick_camera(1.0)
		click(g.ACCEPT.get_center())
		check(g.state=="deck" and g.deck_pos==g.SPOTS[i],"selection")
		g.tick_camera(1.0)
		tap(KEY_E)
		check(g.state=="deck","cannot deploy from far away")
		tap(KEY_ESCAPE)
		g.tick_camera(1.0)
	tap(KEY_ESCAPE)
	check(g.state=="title","return to title")
	tap(KEY_ENTER)
	tap(KEY_1)
	g.tick_camera(1.0)
	tap(KEY_ESCAPE)
	g.tick_camera(1.0)
	tap(KEY_D)
	check(g.selected==1,"D")
	tap(KEY_A)
	tap(KEY_ENTER)
	g.tick_camera(1.0)
	tap(KEY_ENTER)
	g.tick_camera(1.0)
	key(KEY_D,true)
	for i in 70:g._physics_process(1.0/60)
	key(KEY_D,false)
	key(KEY_W,true)
	for i in 24:g._physics_process(1.0/60)
	key(KEY_W,false)
	check(g.near_door(),"walk to door")
	tap(KEY_E)
	check(g.state=="play" and g.selected==0 and g.depth==1,"start")
	var p=g.player
	key(KEY_W,true)
	for i in 10: g._physics_process(0.016)
	key(KEY_W,false)
	check(g.player.y<p.y,"W")
	key(KEY_J,true)
	for i in 41: g._physics_process(0.016)
	key(KEY_J,false)
	check(g.attack_time>0 and g.attack_time<0.29,"J held")
	tap(KEY_U)
	tap(KEY_I)
	tap(KEY_O)
	check(g.skill_cd.min()>0,"skills")
	tap(KEY_TAB)
	var t=g.run_time
	g._physics_process(0.016)
	check(g.state=="pause" and g.run_time==t,"pause")
	tap(KEY_ESCAPE)
	for i in 500:
		if g.room.cleared: break
		if i==0: key(KEY_J,true)
		g._physics_process(1.0/60)
	key(KEY_J,false)
	check(g.room.cleared,"playable clear")
	for i in 4:
		var next=g.cell+g.Plan.DIRS[i]
		if next in g.plan:
			g.player=g.DOORS[i]-Vector2(g.Plan.DIRS[i])*54
			var code=[KEY_D,KEY_S,KEY_A,KEY_W][i]
			key(code,true)
			for j in 7: g._physics_process(0.016)
			key(code,false)
			check(g.cell==next,"door transition")
			break
	for pos in g.plan:
		if g.plan[pos].exit:
			g.enter_room(pos,g.CENTER)
			break
	tap(KEY_E)
	check(g.depth==2,"E early exit")
	print("Input and transitions. Failures: ",failures)
	quit(int(failures>0))
