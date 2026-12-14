extends SceneTree
var failures=0
var checks=0
var slot="user://test_floor_%s.save"%OS.get_process_id()

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func instance():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.checkpoint.open(slot)
	return g

func press(g,key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	g._input(event)

func _initialize():
	call_deferred("test")

func test():
	var g=instance()
	g.title_action(1)
	check(g.state=="title" and g.hit(g.title_button(1).get_center())==-1,"empty slot disabled")
	g.rng.seed=123456
	g.start_run(2)
	check(not g.checkpoint.failed and FileAccess.file_exists(slot),"created")
	g.give(7)
	g.give(10)
	g.coins=81
	g.hp=3
	g.armor=2
	g.kills=51
	g.armor_wait=2.75
	g.cast(0)
	g.cast(1)
	g.mon.hp=31
	g.depth=15
	g.next_floor()
	check(not g.checkpoint.failed,"replace slot")
	var layout=g.plan.duplicate(true)
	var first=g.enemies.duplicate(true)
	var state=g.rng.state
	g.give(0)
	g.coins=0
	g.armor=0
	g.hp=1
	g.mon.hp=2
	g.buffs[1]=0.0
	g.skill_cd[0]=0
	g.room.cleared=true
	g.free()
	g=instance()
	check(g.checkpoint.data.get("depth")==15,"cold load")
	if not g.checkpoint.data.is_empty():
		g.click(g.title_button(1).get_center())
		check(g.state=="play" and g.player==g.CENTER and g.cell==Vector2i.ZERO,"resume at origin")
		check(g.zone==2 and g.depth==15 and g.plan==layout and g.enemies==first and g.rng.state==state,"exact map and enemies")
		check(g.hero==g.D.HEROES[2] and g.hp==4 and g.max_hp==6 and g.coins==81 and g.kills==51,"operator")
		check(g.armor==2 and g.armor_wait==2.75 and g.shield,"defenses")
		check(g.inventory==[7,10] and g.stats[0]==0.03 and g.stats[1]==0.02,"no farming")
		check(g.mon.hp==31 and g.buffs[1]==10 and g.skill_cd[0]==20,"summon and timers")
		g.inventory.append(6)
		press(g,KEY_TAB)
		press(g,KEY_Q)
		check(g.state=="title","pause to title")
		press(g,KEY_ENTER)
		check(g.inventory==[7,10] and g.plan==layout,"repeat resume")
		g.profile(0)
		g.deploy()
		g.deck_pos=g.DOOR
		press(g,KEY_E)
		check(g.replace_prompt and g.checkpoint.data.depth==15,"overwrite warning")
		press(g,KEY_ESCAPE)
		check(not g.replace_prompt and g.checkpoint.data.depth==15,"cancel")
		press(g,KEY_E)
		press(g,KEY_ENTER)
		check(g.state=="play" and g.checkpoint.data.depth==1,"confirmed replacement")
		g.hp=0
		g._physics_process(0.01)
		check(not FileAccess.file_exists(slot) and g.checkpoint.data.is_empty(),"death")
	for i in 3:
		g.start_run(i)
		for d in range(1,31):
			g.depth=d
			g.next_floor()
			var plan=g.plan.duplicate(true)
			g.checkpoint.open(slot)
			g.continue_run()
			check(g.plan==plan and g.selected==i and g.depth==d and not g.checkpoint.failed,"floor %d"%d)
		g.depth=31
		g.next_floor()
		check(not FileAccess.file_exists(slot),"victory")
	g.start_run(0)
	press(g,KEY_TAB)
	press(g,KEY_R)
	press(g,KEY_ENTER)
	check(not FileAccess.file_exists(slot),"abandon")
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	g.checkpoint.open(slot)
	check(g.checkpoint.failed and g.checkpoint.data.is_empty(),"reject corruption")
	g.checkpoint.clear()
	print("Checkpoint checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
