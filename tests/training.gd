extends SceneTree

var g
var failures=0
var checks=0

func _initialize():call_deferred("run")

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",note)

func key(code):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=code
	g._input(ev)

func tap(p):
	for down in [true,false]:
		var event=InputEventScreenTouch.new()
		event.index=0
		event.position=p
		event.pressed=down
		g._input(event)

func simulate(frames):
	for j in frames:g._physics_process(1.0/60)

func fixed_targets():
	if g.enemies.size()!=3:return false
	for i in 3:
		var e=g.enemies[i]
		if e.hp!=e.max or e.p!=g.CENTER+g.training.OFFSETS[i] or e.walk or e.pose>0:return false
	return true

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.smooth_camera=false
	var path="user://training_test_%d_%d.save"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.checkpoint.open(path)
	g.start_run(g.D.DUSK)
	var saved=FileAccess.get_sha256(path)
	var high=g.difficulty.highest
	var score=g.cc.best
	g.transition("title")
	g.title_action(0)
	g.switch_hall(1)
	g.switch_hall(1)
	g.profile(g.D.PENANCE)
	g.deploy()
	g.deck_pos=Vector2(640,265)
	key(KEY_E)
	key(KEY_LEFT)
	check(g.state=="terminal" and g.terminal.mode==3,"training follows the selection gate")
	key(KEY_D)
	check(g.terminal.mode==0,"fourth tab wraps to normal")
	key(KEY_A)
	key(KEY_ENTER)
	check(g.training.active and not g.cc.active and not g.replace_prompt and g.selected==g.D.PENANCE,"no overwrite prompt")
	check(g.depth==1 and g.zone==0 and g.difficulty.level==0 and g.plan.size()==1 and g.crates.is_empty(),"empty first district arena")
	check(fixed_targets(),"three full strength targets")
	simulate(900)
	check(fixed_targets() and g.hp==g.max_hp and g.armor==g.max_armor and g.bullets.is_empty(),"no movement or attacks during idle")
	key(KEY_O)
	key(KEY_J)
	simulate(21)
	check(g.training.hits==3 and g.training.damage>400 and fixed_targets(),"all three register shockwave and ignore knockback")
	key(KEY_E)
	check(g.training.hits==0 and g.training.damage==0 and g.buffs.max()==0 and g.skill_cd.max()==0,"keyboard reset")
	key(KEY_ESCAPE)
	key(KEY_R)
	check(not g.training.active and g.state=="select" and g.hall=="siracusa" and g.selected==g.D.PENANCE,"leave to same hall")
	g.touch.enabled=true
	g.terminal.open(g)
	tap(g.terminal.RANGE_TAB.get_center())
	tap(g.terminal.MAIN.get_center())
	check(g.terminal.mode==3 and g.state=="terminal","touch preview is inert")
	tap(g.terminal.DEPLOY.get_center())
	check(g.training.active and g.state=="play","touch deploy")
	g.cast(0)
	simulate(24)
	tap(g.training.RESET.get_center())
	check(g.skill_cd.max()==0 and g.training.damage==0 and fixed_targets(),"touch reset")
	tap(g.Touch.PAUSE.get_center())
	tap(g.Touch.PAUSE_OPTIONS[2].get_center())
	check(g.state=="select" and not g.training.active,"touch change operator")
	g.touch.enabled=false
	for id in g.D.HEROES.size():
		g.start_run(id,false,true)
		g.attack()
		simulate(48)
		for i in 3:
			g.cast(i)
			simulate(90)
		check(fixed_targets() and g.kills==0 and not g.room.cleared and g.state=="play","stationary targets for "+g.hero[4])
		check(g.bullets.all(func(b):return b.ally) and g.warnings.is_empty(),"no hostile projectiles for "+g.hero[4])
		g.strike(g.enemies[0],1.0e10,g.Damage.TRUE,1.0e6)
		simulate(3)
		check(g.training.damage>=1.0e10 and fixed_targets(),"unbounded damage "+g.hero[4])
	g.checkpoint.capture(g)
	g.finish_room()
	g.next_floor()
	key(KEY_ESCAPE)
	key(KEY_Q)
	check(g.state=="title" and not g.training.active and g.difficulty.highest==high and g.cc.best==score,"leave without progress")
	check(not saved.is_empty() and saved==FileAccess.get_sha256(path),"disk checkpoint unchanged")
	g.title_action(1)
	check(g.state=="play" and not g.training.active and g.selected==g.D.DUSK and g.plan.size()>1,"resume previous run")
	g.checkpoint.clear()
	g.start_run(g.D.SUZURAN,false,true)
	key(KEY_ESCAPE)
	key(KEY_Q)
	check(g.state=="title" and not g.training.active and g.checkpoint.data.is_empty() and not FileAccess.file_exists(path),"title exit without a campaign")
	print("Training assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
