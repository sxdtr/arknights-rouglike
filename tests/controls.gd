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

func _initialize():
	call_deferred("go")

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=422
	await process_frame
	tap(KEY_D)
	check(g.selected==1,"D")
	tap(KEY_A)
	tap(KEY_ENTER)
	check(g.state=="play" and g.selected==0,"start")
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
