extends SceneTree
const D=preload("res://scripts/data.gd")
var g
var failures=0
var checks=0
var slot="user://students_%d.save"%OS.get_process_id()

func check(ok,detail):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",detail)

func approx(a,b,detail):
	check(absf(a-b)<0.002,detail+" "+str([a,b]))

func _initialize():call_deferred("run")

func fresh(id):
	g.start_run(id)
	g.hurt_time=0
	g.enemies.clear()
	g.crates.clear()
	g.player=g.CENTER

func foe(x,y=0,kind=1):
	g.spawn(g.player+Vector2(x,y),kind)
	var e=g.enemies.back()
	e.hp=100000.0
	e.max=e.hp
	e.defense=0.0
	e.resistance=1.0
	return e

func step(t):
	for i in roundi(t*60):g.tick_status(1.0/60.0)

func touch_action(i):
	var p=g.touch.center_at(i)
	g.touch.press(g,8,p)
	g.touch.release(g,8,p,false)

func floor_rule():
	fresh(D.ZIMA)
	var z=g.sui
	var base=g.hero[7]
	var reach=z.reach(g)
	check(not z.automatic(1) and not z.enhanced(g),"manual on entry")
	g.cast(1,true)
	g.tick_status(100)
	check(z.progress==0 and not z.enhanced(g),"automatic calls cannot advance the floor count")
	g.game_key(KEY_I)
	g.game_key(KEY_I)
	check(z.progress==1 and g.buffs[1]==16.0 and z.reach(g)>reach,"one activation despite keyboard repeats")
	approx(g.attack_power(),base*2.18,"first use +90% plus rally")
	var saved=0
	for i in 47:saved+=1-z.defend(g,1,null)
	check(saved==22,"88% defense rounds across hits")
	g.enter_room(Vector2i.ZERO,g.CENTER)
	check(z.progress==1 and g.buffs[1]==16.0,"first charge travels to next room")
	g.tick_status(16.0)
	check(not z.enhanced(g) and z.progress==1 and g.skill_cd[1]==16,"first effect ends but the counter persists")
	g.cast(1)
	check(z.progress==1 and not z.enhanced(g),"cooldown cannot advance counter")
	g.tick_status(48.0)
	check(z.progress==1 and not z.enhanced(g),"ready is not active")
	g.touch.enabled=true
	touch_action(2)
	g.touch.enabled=false
	check(z.progress==2 and g.skill_cd[1]==0 and g.buffs[1]==0,"second manual use in this floor")
	g.enter_room(Vector2i.ZERO,g.CENTER)
	g.tick_status(900)
	check(z.enhanced(g) and z.reach(g)>reach and z.label(g)[1]=="本层常驻" and z.reason(g,1)=="本层常驻","no expiry or timer trick")
	approx(g.attack_power(),base*3.08,"only the second skill's +90% doubles")
	saved=0
	for i in 62:saved+=1-z.defend(g,1,null)
	check(saved==37,"permanent +120% defense with one +28% rally")
	g.cast(1)
	check(z.progress==2 and g.skill_cd[1]==0,"third press spends nothing")
	g.cast(0)
	g.depth+=1
	g.next_floor()
	check(z.progress==0 and z.reach(g)==reach and not z.enhanced(g) and g.buffs[0]==12,"clear I before floor save while U continues")
	check(g.checkpoint.data.students.progress==0,"counter saved after reset")
	g.checkpoint.open(slot)
	g.continue_run()
	g.tick_status(30.0)
	check(g.sui.progress==0 and not g.sui.rally(g) and g.sui.reach(g)==reach,"resume is unenhanced")
	g.cast(1)
	g.tick_status(2)
	var cooldown=g.skill_cd[1]
	g.depth+=1
	g.next_floor()
	check(g.sui.progress==0 and g.buffs[1]==0 and g.skill_cd[1]==cooldown,"partial count expires but remaining cooldown carries")
	g.tick_status(cooldown)
	g.cast(1)
	check(g.sui.progress==1 and g.buffs[1]==16,"no combination across floors")
	g.start_run(D.ZIMA,false,true)
	g.touch.enabled=true
	g.touch.press(g,9,g.touch.center_at(2))
	for i in 34*60:g._physics_process(1.0/60)
	check(g.sui.progress==1 and g.skill_cd[1]==0 and not g.sui.enhanced(g),"holding I never casts a second time")
	g.touch.release(g,9,g.touch.center_at(2),false)
	touch_action(2)
	check(g.sui.progress==2,"a new touch activates permanence")
	g.touch.enabled=false
	g.game_key(KEY_E)
	check(g.training.active and g.sui.progress==0 and not g.sui.enhanced(g),"training reset clears floor state")

func hammer():
	fresh(D.ZIMA)
	var base=g.attack_power()
	var a=foe(65)
	var b=foe(100,22)
	var other=foe(-140)
	b.defense=4.0
	g.attack()
	g.tick_status(0.10)
	check(a.hp==a.max and b.hp==b.max,"raise before impact")
	g.tick_status(0.06)
	approx(a.max-a.hp,base,"direct hit")
	approx(b.max-b.hp,(base*0.5-4.0)*1.24,"splash amplifier after armor")
	g.tick_status(0.11)
	approx(a.max-a.hp,base*1.24,"one echo despite two adjacent occupied tiles")
	check(a.slow>0 and b.slow>0 and other.hp==other.max,"cross-shaped slow and out of reach")
	fresh(D.ZIMA)
	g.cast(0)
	approx(g.attack_rate(),1.5,"U haste")
	approx(g.attack_power(),base*1.78,"U rally")
	g.cast(1)
	approx(g.attack_power(),base*2.68,"rally never stacks")
	var far=foe(170)
	g.attack()
	step(0.3)
	check(far.hp<far.max,"extended hammer")
	fresh(D.ZIMA)
	g.cast(1)
	g.tick_status(16)
	g.crates=[g.player+Vector2(52,0)]
	g.attack()
	step(0.3)
	check(g.crates.is_empty(),"hammer breaks prop")
	approx(g.skill_cd[1],14.7,"one second saved by one prop")
	step(17)
	check(g.sui.progress==1 and not g.sui.enhanced(g),"echo recovery still requires player input")
	fresh(D.ZIMA)
	g.cast(1)
	g.tick_status(16)
	foe(54)
	foe(56)
	foe(104)
	g.attack()
	step(0.3)
	approx(g.skill_cd[1],13.7,"distinct cells credit only once each")
	fresh(D.ZIMA)
	a=foe(52)
	b=foe(260)
	other=foe(400)
	g.cast(2)
	g.attack()
	check(g.sui.blocking(g) and g.sui.pending.is_empty(),"combo blocks J")
	g.tick_status(0.28)
	check(a.hp==a.max,"heavy raise")
	g.tick_status(0.04)
	approx(a.max-a.hp,base*2.28*2.4,"first impact")
	g.tick_status(0.1)
	approx(a.max-a.hp,base*2.28*(2.4+0.84),"amplified echo")
	check(a.bind==2 and b.hp==b.max,"ult roots at first ring only")
	step(2.3)
	check(b.hp==b.max,"third wave short of fourth cell")
	step(1.7)
	check(g.sui.blows==5 and b.hp<b.max and other.hp==other.max,"five growing waves")
	step(0.3)
	approx(a.max-a.hp,base*5*(2.28+0.6)*(2.4+0.84),"five hits independent of frame boundaries")
	check(g.sui.waves.is_empty() and not g.attack_blocked(),"combo ended")
	step(2.3)
	check(is_zero_approx(a.bind),"root expires")
	for dt in [1.0/30,1.0/60,1.0/120,0.25,0.75]:
		fresh(D.ZIMA)
		a=foe(52)
		g.stats[1]=1.7
		g.cast(2)
		for j in roundi(4.5/dt):g.tick_status(dt)
		approx(a.max-a.hp,base*5*2.88*3.24,"fixed rhythm at "+str(dt))
		check(not g.attack_blocked() and g.sui.blows==5,"five and only five strikes")
	fresh(D.ZIMA)
	a=foe(52)
	g.cast(2)
	g.tick_status(0.14)
	g.end_sequence()
	step(6)
	check(a.hp==a.max and g.sui.waves.is_empty() and not g.attack_blocked(),"interrupted wind-up cannot hit")

func marksman():
	fresh(D.ROSA)
	var r=g.sui
	var base=g.hero[7]
	approx(g.attack_power(),base*1.08,"student talent")
	g.cast(2)
	check(g.skill_cd[2]==0 and g.buffs[2]==0 and r.cables.is_empty(),"no target no spend")
	var close=foe(68)
	var heavy=foe(288,0,3)
	var twin=foe(272,155,3)
	var elite=foe(128,-85,0)
	elite.r=23
	var boss=foe(448,-173,0)
	boss.boss=0
	check(r.acquire(g,5)==[boss,heavy,twin,elite,close],"rank by weight then distance")
	check(is_same(g.target(),boss) and g.aim.is_equal_approx(g.player.direction_to(boss.p)),"weapon faces priority enemy")
	g.stats[7]=0.25
	heavy.defense=40
	close.defense=40
	r.shoot(g,heavy,100,0,0.0)
	r.shoot(g,close,100,0,0.0)
	approx(heavy.max-heavy.hp,88,"60% ignore applied to the defense left after relics")
	approx(close.max-close.hp,70,"no weight bonus on scouts")
	approx(g.damage_to(heavy,100,g.Damage.PHYSICAL),70,"armor is not permanently lowered")
	fresh(D.ROSA)
	r=g.sui
	close=foe(64)
	heavy=foe(204,0,3)
	twin=foe(280,126,3)
	g.cast(0)
	approx(g.attack_power(),base*2.08,"gamma power")
	g.cast(1)
	approx(g.attack_power(),base*2.98,"simultaneous buffs")
	g.attack()
	check(r.pending==[heavy,twin] and g.bullets.is_empty(),"pair latched before launch")
	g.tick_status(0.1)
	check(g.bullets.size()==2 and g.bullets[0].style=="harpoon" and not is_same(g.bullets[0].focus,g.bullets[1].focus),"two unique harpoons")
	var nozzle=g.Equipment.StudentGear.at_trigger(g,r.TRIGGER)
	check(nozzle.x>g.player.x+48 and r.fired,"muzzle clears caster at release")
	for b in g.bullets:
		check(b.nozzle.is_equal_approx(nozzle) and g.StudentFX.Rosa.flight_tip(b).is_equal_approx(nozzle),"shared release point")
	g.hazards_tick(0.7,g.player)
	approx(heavy.max-heavy.hp,base*2.98,"first heavy behind light")
	approx(twin.max-twin.hp,base*2.98,"second heavy")
	check(close.max==close.hp and g.bullets.is_empty(),"light target not hit in passing")
	fresh(D.ROSA)
	heavy=foe(168,0,3)
	g.crates=[g.player+Vector2(93,0)]
	g.cast(1)
	g.attack()
	g.tick_status(0.18)
	check(g.bullets.size()==1,"no duplicate shot on a single enemy")
	g.hazards_tick(0.5,g.player)
	check(g.crates.is_empty() and heavy.hp==heavy.max,"cover blocks the shot")
	g.attack()
	g.end_sequence()
	step(0.5)
	check(g.bullets.is_empty() and not g.sui.fired,"aborted windup cannot leak a bolt")
	fresh(D.ROSA)
	var rear=foe(-220)
	g.attack()
	step(0.13)
	check(g.bullets.front().nozzle.x<g.player.x-48,"left-facing launcher")
	g.hazards_tick(0.41,g.player)
	check(rear.hp<rear.max,"left-facing impact")
	fresh(D.ROSA)
	foe(10)
	g.attack()
	g.tick_status(0.1)
	g.hazards_tick(0.1,g.player)
	check(g.bullets.is_empty() and g.enemies[0].hp<g.enemies[0].max,"no blind spot between gun and player")

func avalanche():
	fresh(D.ROSA)
	var close=foe(40,0,0)
	var heavy=foe(146,26,3)
	var next=foe(175,-65,3)
	var rear=foe(-160,0,3)
	var last=foe(278,21,3)
	var r=g.sui
	g.game_key(KEY_O)
	check(r.cables.size()==4 and not close.has("tethered") and heavy.tethered,"only four heaviest")
	g.attack()
	check(g.bullets.is_empty() and r.pending.is_empty() and g.attack_blocked(),"channel locks ordinary shots")
	var origin=heavy.p
	heavy.push=Vector2(700,0)
	heavy.cd=0.0
	g.foes_tick(1.0/60)
	check(heavy.p==origin and heavy.push==Vector2.ZERO and not heavy.walk,"no walking or displacement")
	var power=g.hero[7]*1.33
	g.tick_status(0.99)
	check(heavy.hp==heavy.max,"no early damage")
	g.tick_status(0.01)
	approx(heavy.max-heavy.hp,power,"first tick")
	next.hp=0
	g.tick_status(2.25)
	check(r.cables.size()==3 and not next.has("tethered") and not close.has("tethered"),"drop exactly one without retarget")
	g.state="pause"
	g._physics_process(12.0)
	approx(g.buffs[2],4.75,"pause suspends timer")
	g.state="play"
	g.tick_status(4.75)
	for e in [heavy,rear,last]:
		approx(e.max-e.hp,8*power,"eight ticks per persistent victim")
		check(not e.has("tethered"),"every tether releases")
	check(not g.attack_blocked() and r.cables.is_empty() and close.hp==close.max,"normal firing resumes")
	approx(g.skill_cd[2],26.0,"cooldown starts after eight seconds, even on a long tick")
	fresh(D.ROSA)
	var mortal=foe(-150)
	mortal.hp=1
	var second=foe(175)
	second.hp=1.5*power
	g.cast(2)
	g.tick_status(1.0)
	check(g.sui.cables.size()==1 and not mortal.has("tethered") and second.tethered,"reel in on the lethal beat")
	g.tick_status(3.0)
	check(g.buffs[2]==0 and g.sui.cables.is_empty() and not second.has("tethered"),"last victim ends channel immediately")
	approx(g.skill_cd[2],24.0,"only excess time advances the cooldown after a lethal beat")
	for mode in ["death","frozen","stun","door"]:
		fresh(D.ROSA)
		heavy=foe(90,0,3)
		heavy.bind=1.5
		g.cast(2)
		match mode:
			"death":heavy.hp=0
			"frozen":g.freeze_left=1.0
			"stun":g.player_stun=1.0
			"door":g.enter_room(Vector2i.ZERO,g.CENTER)
		g.tick_status(0.03)
		check(g.sui.cables.is_empty() and g.buffs[2]==0 and not heavy.has("tethered") and heavy.bind==1.5,"release without consuming other bind "+mode)
		check(g.skill_cd[2]>0,"interruption keeps cooldown "+mode)
	fresh(D.ROSA)
	var shooter=foe(204)
	shooter.cd=0
	g.cast(2)
	var before=shooter.p
	g.foes_tick(0.016)
	check(shooter.p==before and shooter.cd>0 and not g.bullets.is_empty(),"tethered archer still fires")
	g.start_run(D.ROSA,false,true)
	g.cast(2)
	for j in 480:g._physics_process(1.0/60)
	check(g.training.hits==24 and g.enemies.size()==3 and g.sui.cables.is_empty(),"three training dummies, 24 impacts in eight seconds")

func resume(id):
	fresh(id)
	foe(77)
	for i in 3:g.cast(i)
	g.tick_status(0.56)
	g.depth=2
	g.next_floor()
	var data=g.sui.snapshot()
	var timers=g.buffs.duplicate()
	g.checkpoint.open(slot)
	var record=g.checkpoint.data
	check(record.has("students") and g.checkpoint.valid(record) and timers[2]==0,"safe student floor checkpoint "+str(id))
	if not record.has("students"):return
	for key in ["ursus","siracusa","sui","higashi"]:
		var mixed=record.duplicate(true)
		mixed[key]=mixed.students
		check(not g.checkpoint.valid(mixed),"cannot mix "+key)
	for field in ["progress","charges","transient","resource"]:
		var bad=record.duplicate(true)
		match field:
			"progress":bad.students.progress=3
			"charges":bad.students.charges[2]=4
			"transient":bad.buffs[2]=2.0
			"resource":bad.students["mitigation" if id==D.ZIMA else "healing"]=NAN
		check(not g.checkpoint.valid(bad),"malformed snapshot "+field)
	g.start_run(D.ROSA,false,true)
	g.continue_run()
	check(g.selected==id and g.depth==2 and g.sui.snapshot()==data and g.buffs==timers,"restore "+str(id))

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.muted=true
	g.rng.seed=58312
	g.checkpoint.open(slot)
	floor_rule()
	hammer()
	marksman()
	avalanche()
	for id in g.Sui.STUDENTS:resume(id)
	g.checkpoint.clear()
	print("Student Union: ",checks," checks. Failures: ",failures)
	quit(int(failures>0))
