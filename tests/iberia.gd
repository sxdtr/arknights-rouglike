extends SceneTree
const D=preload("res://scripts/data.gd")
const World=preload("res://scripts/joint/world.gd")
const Codec=preload("res://scripts/joint/codec.gd")
var g
var failures=0
var checks=0
var slot="user://iberia_%d.save"%OS.get_process_id()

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

func projectiles():
	for id in [D.LODESTAR,D.LUMEN,D.THORNS]:
		fresh(id)
		var e=foe(241)
		var base=g.attack_power()
		g.attack()
		var b=g.bullets.front()
		check(b.style=="iberia" and b.delay>0,"delayed release "+str(id))
		g.hazards_tick(b.delay*0.9,g.player)
		check(b.p==g.player and e.hp==e.max,"windup before release")
		g.hazards_tick(0.56,g.player)
		check(g.bullets.is_empty(),"sweep reaches locked target")
		approx(e.max-e.hp,base*(0.8 if id==D.THORNS else 1.0),"normal hit "+str(id))
		g.crates.append(g.player+Vector2(157,0)) # Beyond the initial sword sweep.
		var old=e.hp
		g.attack()
		g.hazards_tick(0.56,g.player)
		check(g.crates.is_empty() and e.hp==old,"cover blocks "+str(id))

func alchemy():
	fresh(D.LODESTAR)
	var s=g.sui
	approx(g.attack_power(),g.hero[7]*1.10,"heart")
	approx(g.attack_rate(),1.10,"clear lane")
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		g.crates.append(g.player+dir*110)
	approx(g.attack_rate(),1.05,"short lanes")
	g.crates.clear()
	var e=foe(184)
	var power=g.skill_power()
	g.hp=2
	g.cast(0)
	check(s.units.size()==1 and not s.contains(0,g.player),"flying unit cannot block")
	g.tick_status(s.THROW+0.001)
	check(s.contains(0,g.player) and not s.contains(0,e.p),"square defensive zone")
	var loss=0
	for n in 8:loss+=s.protect(g,1,e)
	check(loss==6,"fractional damage reduction")
	g.tick_status(8.0)
	check(s.units.is_empty() and g.hp==3,"eight pulses, no lingering ward")
	g.cast(1)
	g.tick_status(0.6)
	var unit=s.units.front()
	var origin=unit.p
	var radius=unit.radius
	check(s.contains(1,e.p) and e.hp==e.max,"tide deployed, no early damage")
	g.tick_status(1.0)
	approx(e.max-e.hp,1.8*power,"first tide pulse")
	check(unit.radius>radius and unit.p.x>origin.x,"tide grows while moving")
	var cd=g.skill_cd[1]
	g.cast(1)
	g.cast(1)
	check(s.units.size()==2 and g.skill_cd[1]==cd and s.charges[1]==0,"charge overlap, third denied")
	g.tick_status(15.4)
	check(s.units.is_empty(),"both tides expired")
	approx(e.max-e.hp,30.0*1.8*power,"large steps include final pulses")
	g.cast(2)
	check(s.units.front().shape.size()>=4,"solo buoys")
	g.tick_status(s.THROW)
	check(s.contains(2,e.p) and not s.contains(2,Vector2.ZERO),"solo polygon")
	approx(s.weakening(e.p),0.35,"initial armor and resistance down")
	e.defense=20.0
	e.resistance=2.0
	approx(g.damage_to(e,100,g.Damage.PHYSICAL),87.0,"armor integration")
	approx(g.damage_to(e,100,g.Damage.ARTS),100.0/1.65,"resistance integration")
	check(s.protect(g,20,e)==17,"initial attacker penalty")
	g.tick_status(15.0)
	approx(s.weakening(e.p),0.50,"full armor and resistance down")
	check(s.protect(g,20,e)==14,"full attacker penalty")
	var hp=e.hp
	g.tick_status(8.0)
	approx(hp-e.hp,8*power*3.9/1.5,"eight full-power pulses")
	check(s.units.is_empty() and s.weakening(e.p)==0,"no stale debuff")
	g.cast(0)
	g.enter_room(Vector2i.ZERO,g.CENTER)
	check(s.units.is_empty(),"no alchemy in next room")

func inquisitor():
	fresh(D.IRENE)
	var s=g.sui
	var e=foe(73)
	var other=foe(88)
	var power=g.attack_power()
	approx(g.attack_rate(),1.18,"inquisitor speed")
	g.attack()
	approx(e.max-e.hp,power,"first thrust")
	check(not s.follow.is_empty() and other.hp==other.max,"one double strike target")
	g.tick_status(0.22)
	approx(e.max-e.hp,2*power,"delayed thrust")
	g.cast(0)
	g.enemies.clear()
	g.attack()
	check(s.progress==1,"empty swing preserves gale")
	e=foe(81)
	g.attack()
	approx(e.loft,1.0,"first gale hit launches")
	var p=e.p
	var cd=e.cd
	g.foes_tick(0.32)
	check(e.p==p and not e.walk and e.cd==cd,"suspension stops movement and fire")
	g.tick_status(0.33)
	approx(e.max-e.hp,power*4.0,"empowered double thrust")
	e.defense=20
	var old=e.hp
	for n in 10:s.damage(g,e,40)
	approx(old-e.hp,300,"airborne defense bypass is guaranteed")
	g.foes_tick(0.68)
	check(not e.has("loft"),"lands precisely")
	g.enemies.clear()
	var heavy=foe(80,0,3)
	var light=foe(94)
	for n in 5:foe(112+n*10)
	var seventh=g.enemies.back()
	var rear=foe(-115)
	g.cast(1)
	check(heavy.hp<heavy.max and not heavy.has("loft") and light.loft==3.0,"weight threshold")
	check(seventh.hp==seventh.max and rear.hp==rear.max and s.charges[1]==1,"six forward hits")
	g.cast(1)
	approx(light.max-light.hp,power*4.0,"airborne target skipped on repeat")
	check(s.charges[1]==0 and seventh.hp<seventh.max,"second charge")
	for dt in [1.0/60.0,0.37,4.0]:
		fresh(D.IRENE)
		e=foe(143)
		other=foe(158,6)
		heavy=foe(-159,0,3)
		var distant=foe(-367,0,3)
		g.cast(2)
		check(e.loft==4.0 and heavy.loft==2.0 and g.attack_blocked(),"judgment launch and lock")
		g.cast(1)
		check(g.sui.charges[1]==2,"no cast while firing")
		for j in ceili(3.51/dt):g.tick_status(dt)
		var n=g.fx.filter(func(f):return f.kind=="ib_shot").size()
		check(n==12 and g.sui.rounds==12 and not g.attack_blocked(),"twelve distinct shots "+str(dt))
		approx(e.hp,other.hp,"adjacent target receives the same splash")
		approx(e.max-e.hp+heavy.max-heavy.hp,power*(6.0+12*2.5),"salvo and blast damage")
		check(distant.hp==distant.max,"outside judgment")
	fresh(D.IRENE)
	foe(95)
	g.attack()
	g.cast(2)
	g.enter_room(Vector2i.ZERO,g.CENTER)
	check(g.sui.follow.is_empty() and not g.attack_blocked(),"clear pending combo on transition")

func lightkeeper():
	fresh(D.LUMEN)
	var s=g.sui
	var base=g.attack_power()
	g.hp=1
	s.tending=6.0
	g.cast(0)
	step(4.99)
	check(g.hp==3 and s.resist(g) and g.buffs[0]>0,"four fractional rain pulses")
	g.tick_status(0.02)
	approx(s.healing,base*2.75/44.0-2.0,"includes final rain pulse")
	check(g.buffs[0]==0 and g.resist_scale()==0.5,"resistance remains after rain")
	g.hurt(1,true)
	approx(g.chill_left,2.5,"resistance halves a new cold effect")
	g.tick_status(0.05)
	check(s.emergency>11.9,"first abnormal status prompts emergency treatment")
	var emergency=s.emergency
	g.tick_status(0.2)
	check(s.emergency<emergency,"same condition cannot reset cooldown")
	g.freeze_left=1.0
	g.burn_left=3.0
	g.burn_tick=1.0
	g.player_stun=1.0
	g.game_key(KEY_O)
	check(g.buffs[2]==0 and g.skill_cd[2]==0,"freeze locks other actions")
	g.game_key(KEY_I)
	check(not s.sick(g) and g.burn_tick==0.0 and s.charges[1]==0,"charged self cleanse under control")
	g.tick_status(13.0)
	check(s.charges[1]==1,"one charge")
	g.chill_left=5
	g.hp=2
	g.cast(1)
	check(g.hp>2 and s.sick(g) and s.charges[1]==0,"one charge heals but does not cleanse")
	fresh(D.LUMEN)
	g.touch.enabled=true
	g.freeze_left=1.4
	touch_action(2)
	check(g.freeze_left==0 and g.sui.charges[1]==0,"touch self cleanse")
	g.tick_status(13)
	g.freeze_left=1.4
	touch_action(2)
	check(g.freeze_left>0 and g.sui.charges[1]==1,"one charge stays locked")
	g.touch.enabled=false
	fresh(D.LUMEN)
	s=g.sui
	g.cast(2)
	g.tick_status(72.0)
	check(g.buffs[2]==8 and g.skill_cd[2]==25,"beacon has charges not seconds")
	approx(g.attack_power(),base*1.55,"beacon power")
	approx(g.attack_rate(),1.3,"beacon attack speed")
	g.hp=2
	g.tick_status(0.01)
	check(g.hp>2 and g.buffs[2]==8,"normal beacon heal is free")
	for n in 8:
		s.tending=0.0
		g.freeze_left=0.5
		g.tick_status(0.02)
		check(not s.sick(g) and g.buffs[2]==7-n,"one light per cleanse "+str(n))
	g.tick_status(0.53)
	approx(g.skill_cd[2],24.47,"last round starts cooldown")
	g.tick_status(25.0)
	g.cast(2)
	g.cast(2)
	check(g.buffs[2]==0 and g.skill_cd[2]==25,"manual recall")

func swordmaster():
	fresh(D.THORNS)
	var s=g.sui
	var power=g.attack_power()
	var a=foe(65,0,0)
	g.attack()
	approx(a.max-a.hp,power,"no melee penalty")
	check(g.bullets.is_empty() and a.venom==3.0,"blade applies venom")
	var b=foe(236)
	s.poison(g,b)
	g.tick_status(0.7)
	s.poison(g,b)
	g.tick_status(0.3)
	approx(a.max-a.hp,power*1.18,"melee poison")
	approx(b.max-b.hp,power*0.36,"refresh does not delay first ranged tick")
	g.tick_status(2.6)
	check(not a.has("venom") and b.has("venom"),"independent expiry")
	approx(b.max-b.hp,power*1.08,"three poison hits")
	g.hp=1
	g.attack()
	g.tick_status(2.0)
	check(g.hp==1 and s.healing==0.0,"two seconds before regeneration")
	g.tick_status(5.0)
	check(g.hp==2,"rest heals a fractional health pool")
	g.cast(0)
	approx(g.attack_power(),power*2,"attack gamma")
	g.tick_status(12.0)
	g.enemies.clear()
	var rear=foe(-97)
	for n in 5:foe(135+n*17,n*9)
	g.cast(1)
	g.attack()
	check(g.attack_blocked() and g.bullets.is_empty(),"defensive stance blocks normal attacks")
	g.shield=true
	g.hurt(1,false,false,false,g.enemies[1])
	g.hurt(1,false,false,false,g.enemies[1])
	check(g.bullets.size()==4 and not g.shield,"four counters even on shield, no repeat")
	g.hazards_tick(0.48,g.player)
	check(rear.hp==rear.max and g.enemies[5].hp==g.enemies[5].max,"counter arc and target cap")
	check(g.enemies[1].venom==3,"counter also poisons")
	g.tick_status(0.6)
	g.hurt(1,false,false,false,g.enemies[1])
	check(g.bullets.size()==4,"counter recovers after 0.6 s")
	var total=0
	s.guard=0.0
	for n in 21:total+=s.defend(g,1,null)
	check(total==10,"110 percent defense across 21 pips")
	fresh(D.THORNS)
	s=g.sui
	g.cast(2,true)
	check(s.progress==0,"no automatic mastery")
	g.game_key(KEY_O)
	g.game_key(KEY_O)
	check(s.progress==1 and s.mastery(g)==1 and g.buffs[2]==15,"one activation per press window")
	approx(g.attack_power(),power*1.60,"mastery first activation")
	var far=foe(441)
	g.attack()
	g.hazards_tick(0.67,g.player)
	approx(far.max-far.hp,power*1.6,"extended reach and full damage")
	g.tick_status(15)
	check(s.mastery(g)==0 and s.progress==1,"temporary mastery expires")
	g.enter_room(Vector2i.ZERO,g.CENTER)
	g.tick_status(15)
	g.touch.enabled=true
	touch_action(3)
	g.touch.enabled=false
	check(s.mastery(g)==2 and s.progress==2 and g.buffs[2]==0,"second activation by touch in same floor")
	g.enter_room(Vector2i.ZERO,g.CENTER)
	g.tick_status(560.0)
	g.cast(2)
	check(s.progress==2 and g.skill_cd[2]==0 and s.reason(g,2)=="本层常驻","no third cost")
	approx(g.attack_power(),power*2.2,"double power")
	approx(g.attack_rate(),1.50,"double speed bonus")
	g.depth+=1
	g.next_floor()
	check(s.progress==0 and s.mastery(g)==0 and s.reach(g)==s.DISTANCE,"reset mastery on floor change")

func alliance():
	var roster=[D.LUMEN,D.THORNS,D.IRENE,D.LODESTAR]
	var world=World.new()
	world.begin(roster,0,g.tier_pools)
	var medic=world.members[1]
	var guard=world.members[2]
	var blade=world.members[3]
	var chem=world.members[4]
	var p=g.CENTER
	medic.player=p+Vector2(-89,-66)
	guard.player=p+Vector2(89,-66)
	blade.player=p+Vector2(89,66)
	chem.player=p+Vector2(-89,66)
	medic.enemies.clear()
	medic.crates.clear()
	medic.spawn(p,1)
	var e=medic.enemies.front()
	e.max=100000.0
	e.hp=e.max
	e.defense=20
	guard.hp=1
	chem.cast(0)
	chem.cast(2)
	var shore=chem.sui.units.front()
	var sea=chem.sui.units.back()
	check(shore.p==guard.player and shore.life==11 and sea.life==26,"aim at wounded teammate, extend both units")
	check(sea.shape.size()==4 and sea.shape.has(blade.player),"all operators define polygon")
	chem.tick_status(0.33)
	check(chem.sui.contains(2,p) and not chem.sui.contains(2,p+Vector2.UP*92),"precise team boundary")
	approx(guard.attack_rate(),1.10,"ally horizon")
	check(guard.damage_to(e,100,guard.Damage.PHYSICAL)>86,"ally receives armor bypass")
	check(chem.sui.protect(guard,4,null)==3,"ally protected by shore")
	guard.player+=Vector2.RIGHT*6
	check(shore.p!=guard.player,"deployed unit remains at landing point")
	medic.cast(0)
	check(medic.sui.rain_at==guard.player,"rain picks wounded teammate")
	medic.sui.tending=6.0
	medic.tick_status(2.0)
	check(guard.hp==2 and guard.resist_scale()==0.5,"rain helps other seats")
	medic.hp=3
	blade.hp=1
	chem.hp=chem.max_hp
	chem.freeze_left=1.2
	medic.cast(1)
	check(chem.freeze_left==0 and guard.hp>2 and blade.hp>1 and medic.hp==3,"charged Peilin prioritizes control and two wounds")
	medic.cast(2)
	guard.player_stun=0.9
	medic.tick_status(0.02)
	check(medic.buffs[2]==7 and guard.player_stun==0,"beacon dispels on another seat")
	guard.sui.poison(guard,e)
	blade.player=p+Vector2(70,0)
	blade.cast(0)
	blade.attack()
	check(not blade.sui.follow.is_empty() and e.has("loft"),"airborne combo begins on guest")
	chem.attack()
	var encoder=Codec.new()
	var decoder=Codec.new()
	var frame=Codec.decode(Codec.encode(encoder.capture(world)))
	check(decoder.valid(frame,roster,3),"four-operator wire projection")
	if not frame.is_empty():
		check(not frame.shots.is_empty() and not frame.shots.back().has("focus"),"no embedded target in projectile packet")
		check(not encoder.names(blade.sui).has("follow") and not encoder.names(medic.sui).has("credit"),"skip host-only references")
		Codec.assign_values(g,Codec.COMMON,frame.data)
		decoder.project(g,frame.team[4])
		check(g.sui.units.size()==2 and g.sui.contains(2,p),"guest sees sea geometry")
		decoder.project(g,frame.team[1])
		check(g.buffs[2]==7 and g.sui.rain_at==guard.player,"guest sees ammo and rain")
	world.set_paused(true)
	var age=sea.age
	world.tick(0.67)
	check(sea.age==age and e.venom==3 and e.loft==1,"all timers stay frozen")
	world.set_paused(false)
	world.tick(0.15)
	check(sea.age>age and e.venom<3 and e.loft<1,"all timers resume together")
	medic.cast(2)
	medic.tick_status(13)
	medic.tick_status(13)
	for member in world.members.values():member.freeze_left=0.66
	medic.hp=medic.max_hp
	chem.hp=1
	world.input(1,{"epoch":world.epoch,"action":"skill","n":1})
	check(not medic.sui.sick(medic) and medic.sui.charges[1]==0,"co-op host accepts charged dispel while frozen")
	check(world.members.values().filter(func(f):return f.freeze_left>0).size()==1,"three dispels including caster")
	world.depart(2)
	check(not e.has("venom") and not e.has("venom_tick"),"no abandoned poison")
	world.depart(4)
	check(blade.ally_role(D.LODESTAR)==null,"no abandoned modifiers")
	world.close()

func resume(id):
	fresh(id)
	foe(81)
	for i in 3:g.cast(i)
	g.tick_status(0.52)
	g.depth=2
	g.next_floor()
	var snapshot=g.sui.snapshot()
	var timers=g.buffs.duplicate()
	g.checkpoint.open(slot)
	var record=g.checkpoint.data
	check(record.has("iberia") and g.checkpoint.valid(record),"floor checkpoint "+str(id))
	if not record.has("iberia"):return
	var bad=record.duplicate(true)
	bad.students=bad.iberia
	check(not g.checkpoint.valid(bad),"reject mixed group")
	for field in ["progress","charges","healing","duration"]:
		bad=record.duplicate(true)
		match field:
			"progress":bad.iberia.progress=3
			"charges":bad.iberia.charges[1]=9
			"healing":bad.iberia.healing=INF
			"duration":bad.buffs[2]=1.5
		check(not g.checkpoint.valid(bad),"reject invalid "+field+" "+str(id))
	g.start_run(D.ROSA,false,true)
	g.continue_run()
	check(g.selected==id and g.depth==2 and g.sui.snapshot()==snapshot and g.buffs==timers,"restore floor "+str(id))

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.rng.seed=93777
	g.checkpoint.open(slot)
	projectiles()
	alchemy()
	inquisitor()
	lightkeeper()
	swordmaster()
	for id in g.Sui.IBERIA:resume(id)
	alliance()
	g.checkpoint.clear()
	print("Iberia: ",checks," checks. Failures: ",failures)
	quit(int(failures>0))
