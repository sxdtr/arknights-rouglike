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

func write_snapshot(g,record):
	var payload=var_to_bytes(record)
	var file=FileAccess.open(slot,FileAccess.WRITE)
	file.store_buffer(g.checkpoint.checksum(payload))
	file.store_buffer(payload)
	file.close()

func chen_cooldown(g):
	g.start_run(1)
	g.enemies[0].p=g.player+Vector2.RIGHT*120
	press(g,KEY_U)
	g._physics_process(0.25)
	g.depth=2
	g.next_floor()
	g.checkpoint.open(slot)
	check(not g.checkpoint.data.has("sheath_hits"),"no hit counter in new snapshots")
	g.skill_cd[0]=0
	g.continue_run()
	check(g.selected==1 and g.skill_cd[0]==9.75,"restore remaining sheath cooldown")
	var old=g.checkpoint.data.duplicate(true)
	old["sheath_hits"]=3
	old.skill_cd[0]=0.0
	write_snapshot(g,old)
	g.checkpoint.open(slot)
	g.continue_run()
	g.enemies[0].p=g.player+Vector2.RIGHT*100
	press(g,KEY_U)
	check(not g.checkpoint.failed and g.skill_cd[0]==10,"legacy partial charge does not block sheath")

func swire_income(g):
	g.start_run(g.D.SWIRE)
	g.cast(2)
	g.checkpoint.capture(g)
	var old=g.checkpoint.data.duplicate(true)
	check(old.get("income_interval")==1.5,"save current token interval")
	old.erase("income_interval")
	# Include old timers below 1.5 s as well as timers above the new limit.
	for remaining in [3.0,2.0,1.0]:
		old.income_left=remaining
		old.buffs[2]=7.0+remaining
		write_snapshot(g,old)
		var before=FileAccess.get_sha256(slot)
		g.checkpoint.open(slot)
		check(not g.checkpoint.failed,"open old Swire timer "+str(remaining))
		g.continue_run()
		check(g.swire.tokens==4 and g.swire.income_left==remaining*0.5,"resume proportional token progress")
		check(FileAccess.get_sha256(slot)==before,"loading leaves the old checkpoint intact")
		g.tick_status(remaining*0.5-0.01)
		check(g.swire.tokens==4,"no early credit on old save")
		g.tick_status(0.01)
		check(g.swire.tokens==5,"one credit on the converted boundary")
	old.income_left=3.01
	check(not g.checkpoint.valid(old),"reject oversized legacy timer")
	old.income_interval=1.5
	old.income_left=1.51
	check(not g.checkpoint.valid(old),"reject oversized current timer")
	old.income_interval=0.0
	old.income_left=0.0
	check(not g.checkpoint.valid(old),"reject invalid token interval")

func roster_migration(g):
	# v0.19.1 entry saves contained absolute values, including the old caps.
	var hp=[4,6,5,4,3,6,4,4]
	var armor=[5,6,4,4,4,8,5,4]
	for i in hp.size():
		g.start_run(i)
		var old=g.checkpoint.data.duplicate(true)
		old.max_hp=hp[i]
		old.max_armor=armor[i]
		old.skill_cd[2]=3.5
		old.depth=14
		for wounded in [false,true]:
			old.hp=2 if wounded else hp[i]
			old.armor=1 if wounded else armor[i]
			write_snapshot(g,old)
			g.checkpoint.open(slot)
			check(not g.checkpoint.failed and not g.checkpoint.data.is_empty(),"read v0.19.1 operator %d"%i)
			g.options=[1,2,3]
			g.continue_run()
			check(g.selected==i and g.sui==null and g.depth==14 and g.options.is_empty(),"restore operator, floor and clear stale rewards")
			check(g.max_hp==g.D.HEROES[i][6] and g.max_armor==g.D.ARMOR[i],"new base caps on resume")
			check(g.hp==mini(old.hp,g.max_hp) and g.armor==mini(old.armor,g.max_armor),"apply lower caps without refilling on load")
			check(g.skill_cd[2]==3.5,"keep remaining skill cooldown")

func legacy(g):
	g.start_run(1)
	g.coins=99
	g.give(6)
	g.checkpoint.capture(g)
	var old=g.checkpoint.data.duplicate(true)
	old.version=1
	for depth in range(1,31):
		old.depth=depth
		write_snapshot(g,old)
		var hash_before=FileAccess.get_sha256(slot)
		g.checkpoint.open(slot)
		var theme=floori((depth-1)/5.0)
		var expected=theme*3+[1,2,2,2,3][(depth-1)%5]
		check(not g.checkpoint.failed and g.checkpoint.data.get("depth")==expected,"migrate floor %d"%depth)
		if g.checkpoint.data.is_empty():continue
		g.title_action(1)
		check(g.zone==theme and g.depth==expected and g.coins==99 and g.inventory==[6],"migrate inventory and theme")
		check(g.plan.values().any(func(r):return r.kind=="boss")==(depth%5==0),"preserve boss floor")
		check(g.music.current=="theme_%d_field"%(theme+1),"resume with correct music")
		press(g,KEY_TAB)
		press(g,KEY_Q)
		check(g.music.current=="title" and FileAccess.get_sha256(slot)==hash_before,"read-only migration and title music")
	for pair in [[1,0],[1,31],[2,0],[2,19],[3,1]]:
		old.version=pair[0]
		old.depth=pair[1]
		write_snapshot(g,old)
		g.checkpoint.open(slot)
		check(g.checkpoint.failed and g.checkpoint.data.is_empty(),"reject invalid save")
	old.version=1
	old.depth=29
	write_snapshot(g,old)
	g.checkpoint.open(slot)
	g.title_action(1)
	for cell in g.plan:
		if g.plan[cell].exit:
			g.enter_room(cell,g.CENTER)
			break
	g.interact()
	g.checkpoint.open(slot)
	check(g.checkpoint.data.get("version")==2 and g.checkpoint.data.get("depth")==18,"save new version on next floor")

func siracusa_saves(g):
	for id in range(15,22):
		for skill in 3:
			g.start_run(id)
			g.cast(skill)
			if id==g.D.VIGIL and skill==2:
				g.cast(0)
				g.sui.wolf.hp=43
			if id==g.D.VULPISFOGLIA and skill==2:g.strike(g.enemies[0],10000)
			g.tick_status(0.375)
			var buffs=g.buffs.duplicate()
			var cooldowns=g.skill_cd.duplicate()
			var role=g.sui.snapshot()
			g.depth=4
			g.next_floor()
			var layout=g.plan.duplicate(true)
			g.checkpoint.open(slot)
			var tag=str([id,skill])
			check(not g.checkpoint.failed and g.checkpoint.data.has("siracusa"),"separate siracusa state "+tag)
			if g.checkpoint.failed:continue
			var bad=g.checkpoint.data.duplicate(true)
			bad.buffs[skill]=INF
			check(not g.checkpoint.valid(bad),"reject invalid timers "+tag)
			bad.buffs[skill]=10000.0
			check(not g.checkpoint.valid(bad),"reject impossible durations "+tag)
			if id==g.D.LAPPLAND:
				bad=g.checkpoint.data.duplicate(true)
				bad.siracusa.clocks.clear()
				check(not g.checkpoint.valid(bad),"missing active wolves")
			if id==g.D.VIGIL:
				bad=g.checkpoint.data.duplicate(true)
				bad.siracusa.wolf.life=-1.5
				check(not g.checkpoint.valid(bad),"negative wolf timer")
				bad=g.checkpoint.data.duplicate(true)
				bad.siracusa.wolf.hp=0.25
				check(not g.checkpoint.valid(bad),"fractional wolf hp")
			if id in [g.D.LAPPLAND,g.D.ANGELINA,g.D.PENANCE] and skill>0:
				bad=g.checkpoint.data.duplicate(true)
				bad.buffs[3-skill]=1.5
				check(not g.checkpoint.valid(bad),"conflicting skill modes "+tag)
			g.sui=null
			g.buffs.fill(0.0)
			g.continue_run()
			check(g.selected==id and g.depth==4 and g.plan==layout,"same operator and layout "+tag)
			check(g.buffs==buffs and g.skill_cd==cooldowns and g.sui.snapshot()==role,"exact counters after restore "+tag)
			g.enemies.clear()
			g.tick_status(0.125)
			check(g.buffs[skill]==maxf(0,buffs[skill]-0.125),"clock continues "+tag)
			if id==g.D.VULPISFOGLIA and skill==2:
				g.tick_status(g.buffs[2])
				check(g.shield,"pending fox shield survives next floor")
			if id==g.D.VIGIL and skill==2:
				check(g.sui.wolf.hp==43 and g.sui.wolf.rush==5.5 and g.sui.wolf.life==17.5,"saved wolf is not refreshed")
			if id==g.D.LAPPLAND:
				check(g.sui.wolves.all(func(w):return w.target==null and w.p.distance_to(g.player)<65),"no stale target in next room")

func test():
	var g=instance()
	g.title_action(1)
	check(g.state=="title" and g.hit(g.title_button(1).get_center())==-1,"empty slot disabled")
	g.rng.seed=123456
	g.start_run(2)
	check(not g.checkpoint.failed and FileAccess.file_exists(slot),"created")
	var cup_id=g.D.find_item("金酒之杯")
	var needle_id=g.D.find_item("白垩色治疗针")
	var rev_id=g.D.find_item("《世间的美与丑》")
	g.give(cup_id)
	g.give(needle_id)
	g.give(rev_id)
	g.revive_used=1
	g.coins=81
	g.hp=3
	g.armor=2
	g.kills=51
	g.armor_wait=2.75
	g.cast(0)
	g.cast(1)
	g.mon.hp=31
	g.depth=9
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
	check(g.checkpoint.data.get("depth")==9,"cold load")
	if not g.checkpoint.data.is_empty():
		g.click(g.title_button(1).get_center())
		check(g.state=="play" and g.player==g.CENTER and g.cell==Vector2i.ZERO,"resume at origin")
		check(g.zone==2 and g.depth==9 and g.plan==layout and g.enemies==first and g.rng.state==state,"exact map and enemies")
		check(g.hero==g.D.HEROES[2] and g.hp==4 and g.max_hp==6 and g.coins==81 and g.kills==51,"operator")
		check(g.armor==2 and g.armor_wait==2.75 and g.shield,"defenses")
		check(g.inventory==[cup_id,needle_id,rev_id] and is_equal_approx(g.rstats.coin_aspd,float(g.D.item_eff(cup_id).coin_aspd)) and is_equal_approx(g.stats[5],float(g.D.item_eff(cup_id).armor_regen)) and g.revive_used==1 and g.revive_charges_left()==0,"no farming")
		check(g.mon.hp==31 and g.buffs[1]==10 and g.skill_cd[0]==20,"summon and timers")
		g.inventory.append(6)
		press(g,KEY_TAB)
		press(g,KEY_Q)
		check(g.state=="title","pause to title")
		press(g,KEY_ENTER)
		check(g.inventory==[cup_id,needle_id,rev_id] and g.plan==layout,"repeat resume")
		g.profile(0)
		g.deploy()
		g.deck_pos=g.DOOR
		press(g,KEY_E)
		check(g.state=="terminal" and not g.replace_prompt,"gate is safe with a save")
		press(g,KEY_ENTER)
		check(g.replace_prompt and g.checkpoint.data.depth==9,"overwrite warning")
		press(g,KEY_ESCAPE)
		check(not g.replace_prompt and g.checkpoint.data.depth==9,"cancel")
		press(g,KEY_ENTER)
		press(g,KEY_ENTER)
		check(g.state=="play" and g.checkpoint.data.depth==1,"confirmed replacement")
		g.hp=0
		g._physics_process(0.01)
		check(not FileAccess.file_exists(slot) and g.checkpoint.data.is_empty(),"death")
	siracusa_saves(g)
	for i in g.D.HEROES.size():
		g.start_run(i)
		for d in range(1,19):
			g.depth=d
			g.next_floor()
			var plan=g.plan.duplicate(true)
			g.checkpoint.open(slot)
			g.continue_run()
			check(g.plan==plan and g.selected==i and g.depth==d and not g.checkpoint.failed,"floor %d"%d)
		g.depth=19
		g.next_floor()
		check(not FileAccess.file_exists(slot),"victory")
	g.start_run(0)
	press(g,KEY_TAB)
	press(g,KEY_R)
	press(g,KEY_ENTER)
	check(not FileAccess.file_exists(slot),"abandon")
	chen_cooldown(g)
	g.start_run(1)
	g.start_dash()
	g._physics_process(0.04)
	g.depth=2
	g.next_floor()
	g.checkpoint.open(slot)
	g.dash_cd=0
	g.continue_run()
	check(is_equal_approx(g.dash_cd,0.76) and g.dash_time==0 and g.player==g.CENTER,"floor saves cooldown but not displacement")
	var pre_dash=g.checkpoint.data.duplicate(true)
	pre_dash.erase("dash_cd")
	write_snapshot(g,pre_dash)
	g.checkpoint.open(slot)
	g.continue_run()
	check(g.dash_cd==0 and g.dash_time==0 and not g.checkpoint.failed,"v0.10 slot starts ready")
	g.start_run(g.D.TEXAS)
	for i in 3:g.cast(i)
	g.tick_status(1.25)
	g.depth=2
	g.next_floor()
	g.checkpoint.open(slot)
	g.continue_run()
	check(g.selected==g.D.TEXAS and g.buffs==[3.75,8.75,6.75],"Texas checkpoint carries independent clocks")
	g.tick_status(0.74)
	check(g.fx.is_empty(),"no extra sword showers on load")
	g.tick_status(0.01)
	check(g.fx.size()==1 and g.fx[0].wave==3,"resume the next sword shower on the original beat")
	g.start_run(g.D.EXUSIAI)
	g.cast(2)
	g.tick_status(2.5)
	g.attack()
	g.depth=2
	g.next_floor()
	g.checkpoint.open(slot)
	g.continue_run()
	check(g.hero[4]=="exusiai" and g.buffs[2]==7.5 and g.skill_cd[2]==25,"overload and frozen cooldown survive load")
	check(g.exusiai.volleys.is_empty() and g.bullets.is_empty(),"no cross-room bursts")
	g.tick_status(7.75)
	check(g.skill_cd[2]==24.75,"only time after mode ends is counted")
	g.start_run(0)
	g.cast(1)
	g.tick_status(3.25)
	g.depth=2
	g.next_floor()
	g.checkpoint.open(slot)
	g.continue_run()
	check(g.buffs[1]==6.75 and g.skill_cd[1]==20,"Spirit Burst keeps remaining duration and full cooldown on load")
	g.attack()
	check(g.bullets.is_empty() and g.attack_time==0,"loaded Spirit Burst still suppresses basic attacks")
	g.tick_status(0.74)
	check(g.bullets.size()==5,"reload resumes the five remaining shots of the t=3 volley")
	g.tick_status(0.01)
	check(g.bullets.size()==6 and g.bullets.back().orb,"resume Spirit Burst at t=4")
	g.tick_status(6.25)
	check(g.buffs[1]==0.0 and g.skill_cd[1]==19.75,"Spirit Burst cooldown starts after remaining duration")
	swire_income(g)
	roster_migration(g)
	legacy(g)
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	g.checkpoint.open(slot)
	check(g.checkpoint.failed and g.checkpoint.data.is_empty(),"reject corruption")
	g.checkpoint.clear()
	print("Checkpoint checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
