extends SceneTree
const STEP=1.0/60.0
var g
var checks=0
var failures=0

func _initialize():
	call_deferred("go")

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func advance(count):
	for i in count:g._physics_process(STEP)

func lost(points):
	return g.armor==maxi(0,g.max_armor-points) and g.hp==g.max_hp-maxi(0,points-g.max_armor)

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func enter(zone,play_intro=false):
	g.smooth_camera=play_intro
	g.start_run(1)
	g.depth=(zone+1)*g.D.FLOORS_PER_THEME
	g.next_floor()
	for p in g.plan:
		if g.plan[p].exit:
			g.enter_room(p,Vector2(275,372))
			break
	g.hurt_time=0
	for e in g.enemies:e.cd=900.0
	return g.enemies.front()

func intro():
	var e=enter(2,true)
	var p=g.player
	var other=e.p
	check(g.boss_intro==g.BOSS_INTRO_TIME and g.enemies.size()==2,"double boss intro")
	key(KEY_J)
	key(KEY_I)
	Input.action_press("ui_left")
	advance(36)
	Input.action_release("ui_left")
	check(e.p==other and p==g.player and g.run_time==0 and g.skill_cd[1]==0 and g.attack_time==0,"combat waits")
	key(KEY_TAB)
	var t=g.boss_intro
	advance(120)
	check(t==g.boss_intro and g.state=="pause","pause during intro")
	key(KEY_ESCAPE)
	advance(63)
	check(g.boss_intro==0 and g.run_time==0,"1.65 seconds")
	advance(1)
	check(g.run_time>0 and e.p!=other,"both sides released")
	for boss in g.enemies:g.strike(boss,99999,g.Damage.TRUE)
	advance(1)
	g.confirm_option()
	g.enter_room(g.cell,g.CENTER)
	check(g.boss_intro==0 and g.room.cleared,"no replay on cleared room")
	e=enter(3)
	check(g.boss_intro==0 and g.D.BOSSES[e.boss]=="霜星-冬痕","reduced motion and updated name")

func direct_hits():
	for z in 6:
		var amount=[1,1,2,2,3,3][z]
		for power in [1,10,17,99]:
			g.start_run(1)
			g.zone=z
			g.hurt_time=0
			check(g.hurt(power) and lost(amount),"tier %d power %d"%[z+1,power])
			check(not g.hurt(power) and lost(amount),"hit immunity")
			g.armor=1
			g.hurt_time=0
			g.mark_ground(g.player,30,0.1,power)
			g.hazards_tick(0.1)
			check(g.armor==0 and g.hp==g.max_hp+1-amount,"ground damage overflows armor")
		g.start_run(1)
		g.zone=z
		g.enemies.clear()
		g.crates.clear()
		g.spawn(g.player+Vector2.RIGHT*30,0)
		g.hurt_time=0
		g.foes_tick(STEP)
		check(lost(amount),"contact")
		g.hurt_time=0
		g.projectile(g.player,Vector2.RIGHT,100,7,false,g.RED)
		g.hazards_tick(STEP)
		check(lost(2*amount),"projectile")

func slug():
	for z in 6:
		g.start_run(1)
		g.zone=z
		g.enemies.clear()
		g.crates.clear()
		g.hurt_time=0
		var p=g.player+Vector2.RIGHT*156
		g.spawn(p,4,-1,4)
		var bug=g.enemies[0]
		g.strike(bug,9999)
		g.strike(bug,9999)
		if z not in [1,3]:
			check(g.warnings.is_empty(),"other atlas cells cannot detonate")
			continue
		check(g.warnings.size()==1 and g.warnings.front().r==156 and g.warnings.front().p==p,"one stationary 3-body radius")
		var icy=z==3
		check(g.warnings[0].ice==icy and g.warnings[0].life==2.0,"correct slug type and fuse")
		var coins=g.coins
		var reward=4 if icy else 3
		advance(1)
		check(g.room.cleared and g.enemies.is_empty() and g.coins==coins+reward,"open doors and award coins on the kill")
		advance(118)
		check(g.warnings.size()==1 and lost(0),"last slug fuse stays active in a cleared room")
		key(KEY_ESCAPE)
		advance(90)
		check(g.room.cleared and lost(0) and g.warnings.size()==1,"fuse pauses with doors open")
		key(KEY_ESCAPE)
		advance(1)
		check(lost(2 if icy else 1) and g.room.cleared and g.warnings.is_empty() and g.burn_left==0,"damage at 2 s in the cleared room")
		check(g.chill_left==(5.0 if icy else 0.0),"only cold explosions leave a snowflake")
		check(g.coins==coins+reward,"detonation cannot repeat clear rewards")
		var effect="ice_blast" if icy else "detonate"
		check(g.fx.any(func(f):return f.kind==effect and f.p==p),"explosion persists after clear")
	g.start_run(1)
	g.zone=1
	g.room.kind="elite"
	g.crates.clear()
	g.enemies.clear()
	g.spawn(g.player,4,-1,4)
	g.strike(g.enemies[0],9999)
	advance(1)
	check(g.state=="reward" and g.warnings.size()==1,"elite clear offers relics with pending blast")
	var fuse=g.warnings[0].time
	advance(180)
	check(g.warnings[0].time==fuse and lost(0),"elite selection freezes the fuse")
	g.confirm_option()
	Input.action_press("ui_right")
	advance(37)
	Input.action_release("ui_right")
	advance(82)
	check(g.room.cleared and lost(0) and g.player.x>g.CENTER.x+156,"run outside blast")

func ice_slug():
	g.start_run(1)
	g.depth=10
	g.next_floor()
	g.enemies.clear()
	g.crates.clear()
	g.room.kind="elite"
	g.hurt_time=0
	var p=g.player+Vector2.RIGHT*112
	g.spawn(p,4,-1,4)
	g.spawn(p+Vector2.DOWN*24,4,-1,4)
	# Keep the second slug within the 156px blast radius for its death.
	g.enemies.back().stun=1.5
	g.strike(g.enemies[0],9999)
	advance(60)
	g.strike(g.enemies[0],9999)
	advance(1)
	check(g.state=="reward" and g.warnings.size()==2,"both cold fuses survive elite selection")
	g.confirm_option()
	advance(59)
	check(g.room.cleared and g.chill_left==5.0 and g.freeze_left==0 and lost(2),"ice slug marks even after elite clear")
	advance(60)
	check(g.chill_left==0 and g.freeze_left==2.0 and lost(4),"a second ice blast consumes the mark and freezes")
	check(not g.fx.any(func(f):return f.kind=="frost"),"no extra ice floor")
	for guarded in [true,false]:
		g.start_run(2)
		g.depth=10
		g.next_floor()
		g.enemies.clear()
		g.crates.clear()
		g.shield=guarded
		g.spawn(g.player+Vector2.RIGHT*(120 if guarded else 157),4,-1,4)
		g.strike(g.enemies[0],9999)
		advance(120)
		check(g.chill_left==0 and g.freeze_left==0 and lost(0) and not g.shield,"shield or one pixel outside the ice blast")

func exit_before_blast(floor_number):
	g.start_run(1)
	g.depth=floor_number
	g.next_floor()
	g.enemies.clear()
	g.crates.clear()
	var start=g.cell
	var side=0
	while start+g.Plan.DIRS[side] not in g.plan:side+=1
	var neighbor=start+g.Plan.DIRS[side]
	g.player=g.DOORS[side]-Vector2(g.Plan.DIRS[side])*39
	g.door_delay=0
	g.hurt_time=0
	g.spawn(g.player,4,-1,4)
	g.spawn(g.player+Vector2(8,0),4,-1,4)
	g.strike(g.enemies.front(),9999)
	advance(1)
	check(not g.room.cleared and g.warnings.size()==1,"a living enemy still locks the room")
	g.strike(g.enemies.front(),9999)
	advance(1)
	check(g.room.cleared and g.warnings.size()==2,"multiple active fuses do not delay clear")
	var coins=g.coins
	var armor=g.armor
	var move=["ui_right","ui_down","ui_left","ui_up"][side]
	Input.action_press(move)
	advance(1)
	Input.action_release(move)
	check(g.cell==neighbor and g.warnings.is_empty(),"cross the door immediately without carrying hazards")
	g.enter_room(start,g.CENTER)
	advance(125)
	check(g.room.cleared and g.warnings.is_empty() and g.armor==armor and g.coins==coins,"no stale blast or duplicate reward on return")

func shot(style):
	g.projectile(g.player+Vector2.RIGHT*5,Vector2.LEFT,200,10,false,g.RED)
	g.bullets.back().style=style
	g.hazards_tick(STEP)

func frost():
	var e=enter(3)
	g.shield=true
	shot("ice")
	check(g.chill_left==0 and lost(0) and not g.shield,"shield rejects chill")
	g.hurt_time=0
	shot("ice")
	check(g.chill_left==5.0 and g.freeze_left==0 and lost(2),"ice shot marks through armor")
	shot("ice")
	check(g.freeze_left==0 and lost(2),"no duplicate during immunity")
	advance(299)
	check(g.chill_left>0,"last marked frame")
	advance(1)
	check(g.chill_left==0,"mark expires at five seconds")
	g.Leaders.mark(g,g.player,66,STEP,11,"ice")
	advance(1)
	check(g.chill_left==5.0 and g.freeze_left==0,"new mark from ground ice")
	advance(61)
	g.cast(2)
	shot("ice")
	check(g.chill_left==0 and g.freeze_left==2.0 and g.ult_count==0,"consume mark, freeze and interrupt")
	var p=g.player
	key(KEY_I)
	key(KEY_J)
	Input.action_press("ui_right")
	advance(119)
	check(g.freeze_left>0 and g.player==p and g.attack_time<=0 and g.skill_cd[1]==0,"ice prevents actions")
	key(KEY_ESCAPE)
	var remaining=g.freeze_left
	advance(120)
	check(remaining==g.freeze_left,"freeze pauses")
	key(KEY_ESCAPE)
	advance(1)
	Input.action_release("ui_right")
	check(g.freeze_left==0 and g.player.x>p.x and g.fx.any(func(f):return f.kind=="thaw"),"break free at 2 seconds")
	e=enter(3)
	e.p=g.player
	advance(1)
	check(g.chill_left==5,"direct boss contact marks")
	g.enter_room(g.cell,g.CENTER)
	check(g.chill_left==0 and g.freeze_left==0,"ice does not leak across rooms")

func burning():
	var e=enter(5)
	g.shield=true
	shot("fire")
	check(g.burn_left==0 and not g.shield,"shield resists ignition")
	g.hurt_time=0
	shot("fire")
	check(lost(3) and g.burn_left==4.0 and g.burn_tick==2.0,"three direct plus mark")
	key(KEY_TAB)
	advance(130)
	check(g.burn_left==4.0 and g.burn_tick==2.0,"fire pauses")
	key(KEY_ESCAPE)
	advance(119)
	check(lost(3),"no early tick")
	advance(1)
	check(lost(4),"first tick at 2")
	advance(119)
	check(lost(4),"no early second tick")
	advance(1)
	check(lost(5) and g.burn_left==0 and g.burn_tick==0,"last tick at 4")
	advance(60)
	check(lost(5),"no residual damage")
	e=enter(5)
	g.Leaders.mark(g,g.player,64,STEP,10,"引燃")
	advance(1)
	check(g.burn_left==4,"ground flame ignites")
	advance(103)
	var next=g.burn_tick
	shot("fire")
	check(lost(6) and g.burn_left==4 and next==g.burn_tick,"refresh without delaying tick")
	advance(17)
	check(g.hurt_time>0 and lost(7),"ongoing tick despite recent hit")
	advance(120)
	check(lost(8) and g.burn_left>0,"no stacking")
	advance(103)
	check(lost(8) and g.burn_left==0,"refreshed lifetime expires")
	e=enter(5)
	e.p=g.player
	advance(1)
	check(g.burn_left==4,"boss contact ignites")
	g.start_run(0)
	check(g.burn_left==0 and g.burn_tick==0,"restart clears burn")
	g.hurt_time=0
	g.Leaders.mark(g,g.player,64,1,16,"C4")
	g.warnings[0].offset=Vector2.ZERO
	g.hazards_tick(1.0)
	check(g.burn_left==0,"unrelated explosions never ignite")

func fire_rain():
	var gaps={}
	for i in 36:
		var e=enter(5)
		g.player=Vector2(98,[137,372,606][i%3])
		e.second=true
		e.step=0
		g.boss_attack(e)
		g.projectile(g.player,Vector2.RIGHT,100,5,true,g.WHITE)
		g.boss_attack(e)
		var gap=g.rain.gap
		gaps[gap]=true
		var y=g.rain.y
		check(g.bullets.size()==1 and g.bullets[0].ally and g.warnings.is_empty(),"no hostile leftovers")
		check(absf(y-g.player.y)<=g.speed()*g.Leaders.RAIN_LEAD and gap>=1 and gap<=9,"reachable at either wall")
		g.bullets.clear()
		var direction="ui_up" if y<g.player.y else "ui_down"
		Input.action_press(direction)
		for frame in 89:
			if absf(g.player.y-y)<3:Input.action_release(direction)
			advance(1)
		Input.action_release(direction)
		check(g.bullets.is_empty() and g.rain.y==y and absf(g.player.y-y)<3,"fixed 1.5 s warning")
		advance(1)
		check(g.bullets.size()==10 and g.bullets.all(func(b):return b.r==21 and b.v.x>0 and b.v.y==0 and b.style=="fire"),"10 fireballs moving to the right")
		check(g.bullets[gap].p.y-g.bullets[gap-1].p.y-42==84,"exactly two adjacent diameters")
		e.p=Vector2(104,y)
		for frame in 250:
			if g.rain.is_empty():break
			advance(1)
		check(g.rain.is_empty() and lost(0) and g.burn_left==0,"gap safe through entire crossing")
	check(gaps.size()>=6,"varied lanes")
	var e=enter(5)
	e.step=1
	e.second=true
	g.boss_attack(e)
	g.player=Vector2(200,g.rain.y-63)
	advance(121)
	check(lost(3) and g.burn_left>0,"one row outside the gap is dangerous")

func room_populations():
	g.checkpoint.path=""
	g.start_run(0)
	var seen={}
	var checked=0
	for floor_id in range(1,19):
		g.depth=floor_id
		g.next_floor()
		var cell=Vector2i.ZERO
		for layout in g.BOX_LAYOUTS.size():
			for origin in [g.CENTER,g.DOORS[0],g.DOORS[1],g.DOORS[2],g.DOORS[3]]:
				g.plan[cell].layout=layout
				g.plan[cell].kind="fight"
				g.rng.seed=5381*floor_id+layout*62+int(origin.x+3*origin.y)
				var state=g.rng.state
				var base=3+floori(floor_id/6.0)+g.rng.randi_range(0,1)
				var extra=g.rng.randi_range(2,5)
				seen[extra]=true
				g.rng.state=state
				g.enter_room(cell,origin)
				check(g.enemies.size()==base+extra,"fight count plus 2-5")
				var safe=true
				for e in g.enemies:
					if e.p.distance_to(origin)<=288:safe=false
					if g.crates.any(func(c):return c.distance_to(e.p)<=60):safe=false
					if g.enemies.any(func(other):return not is_same(other,e) and other.p.distance_to(e.p)<=86):safe=false
				check(safe,"spawn clearance at floor %d layout %d"%[floor_id,layout])
				g.plan[cell].kind="elite"
				g.rng.state=state
				g.enter_room(cell,origin)
				check(g.enemies.size()==base,"elites keep the old headcount")
				checked+=1
	check(seen.size()==4 and checked==720,"all four increments and all door directions")
	g.rng.seed=2564

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.rng.seed=2564
	room_populations()
	intro()
	direct_hits()
	slug()
	ice_slug()
	exit_before_blast(4)
	exit_before_blast(10)
	frost()
	burning()
	fire_rain()
	print("Encounter checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
