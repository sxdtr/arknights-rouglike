extends SceneTree
const D=preload("res://scripts/data.gd")
const World=preload("res://scripts/joint/world.gd")
const Codec=preload("res://scripts/joint/codec.gd")
var g
var failures=0
var checks=0
var slot="user://kazimierz_%d.save"%OS.get_process_id()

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

func knight():
	fresh(D.MLYNAR)
	var s=g.sui
	var e=foe(83)
	var base=g.hero[7]*1.1
	approx(g.attack_power(),base,"wanderer's base bonus")
	g.tick_status(32.0)
	approx(s.stored,32.0,"potential")
	g.attack()
	approx(e.max-e.hp,base*0.80,"unreleased strike")
	approx(s.stored,32.0,"no expenditure outside sword stance")
	g.tick_status(49)
	approx(s.stored,40,"charge limit")
	check(s.label(g)==["剑势  100%","待发 +200%"],"potential on standby")
	g.cast(0)
	var damage=g.attack_power()
	approx(damage,base*3.0,"full potential")
	var before=e.hp
	g.attack()
	approx(before-e.hp,2*damage,"anger")
	g.cast(2)
	check(s.stance(g)==1 and g.skill_cd[2]==0.0,"no stacked stances or lost cooldown")
	approx(s.defend(g,8,null),5,"guard stance")
	g.tick_status(12.5)
	approx(g.skill_cd[0],15.5,"cooldown starts after stance")
	approx(s.stored,0.5,"partial step into resting charge")
	g.tick_status(19.5)
	g.cast(1)
	g.attack()
	before=e.hp
	approx(g.attack_time,g.hero[8]+0.30,"slower double cut")
	check(s.follow.size()==1,"scheduled second cut")
	g.tick_status(0.12)
	check(e.hp==before,"second cut is delayed")
	g.tick_status(0.13)
	approx(before-e.hp,base*2.0*1.90,"matching second cut")
	e.hp=1
	g.attack()
	check(s.preserve,"kill stores charge")
	g.cast(1)
	check(g.buffs[1]==0 and s.stored==20 and not s.preserve,"early cancellation after a kill")
	g.tick_status(22.0)
	g.enemies.clear()
	for i in 6:foe(58+7*i,8*i)
	var back=foe(-120)
	approx(g.attack_power(),g.hero[7]*1.15,"crowd bonus")
	approx(s.defend(g,20,null),17,"crowd reduction")
	g.cast(2)
	approx(g.attack_power(),g.hero[7]*1.15*5.0,"radiance on full charge")
	check(s.label(g)==["剑势  100%","生效 +400%"],"applied charge in radiance")
	for line in s.label(g):
		check(g.bold.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=120,"charge label stays in column")
	var power=g.skill_power()
	g.attack()
	approx(g.enemies[0].max-g.enemies[0].hp,power*1.92,"sweep and additional true damage")
	check(g.enemies.filter(func(v):return v.hp<v.max).size()==5 and back.hp==back.max,"front arc and maximum five")
	g.enemies[0].hp=1
	g.attack()
	check(s.losses==1 and g.skill_power()<power,"sweep declines on defeat")
	for j in 20:s.on_kill(g)
	check(s.losses==10 and s.multiplier(g)==2.0,"falloff floor")
	g.tick_status(14.0)
	check(s.stored==0 and s.losses==0,"expiry")
	fresh(D.MLYNAR)
	e=foe(82)
	g.cast(1)
	g.attack()
	before=e.hp
	g.player_stun=0.5
	g.tick_status(0.26)
	check(g.sui.follow.is_empty() and e.hp==before,"interrupted return")
	g.tick_status(1.0)
	g.attack()
	g.enter_room(g.cell,g.CENTER)
	check(g.sui.follow.is_empty(),"return discarded on room change")

func radiant():
	fresh(D.NEARL)
	var s=g.sui
	var e=foe(78)
	e.defense=20
	g.attack()
	approx(e.max-e.hp,g.hero[7]-16,"twenty percent defense bypass")
	e.p=g.player+Vector2.RIGHT*189
	g.attack()
	var before=e.hp
	g.touch.enabled=true
	touch_action(1)
	g.touch.enabled=false
	check(s.stance(g)==1 and g.skill_cd[0]==0,"one manual cast on this floor")
	approx(g.attack_rate(),1.50,"lance speed")
	approx(g.attack_power(),g.hero[7]*1.70,"lance force")
	g.attack()
	check(e.hp<before,"extended range")
	g.cast(0)
	check(g.skill_cd[0]==0 and s.stance(g)==1,"no second cost")
	var origin=g.player
	g.cast(1)
	check(g.player.x>origin.x and g.player.distance_to(e.p)>e.r,"landing distance")
	check(s.shields==4 and s.stance(g)==2 and e.stun==3,"shield and stun")
	approx(g.skill_cd[1],25,"solo return delay")
	var bars=g.hp+g.armor
	for i in 4:
		g.hurt_time=0
		check(not g.hurt(1,true) and s.shields==3-i and g.chill_left==0,"deflect "+str(i))
	check(g.hp+g.armor==bars,"four deflections")
	g.hurt_time=0
	check(g.hurt(1) and g.hp+g.armor<bars,"next hit lands")
	g.cast(2)
	check(g.skill_cd[2]==0,"sun locked during leap stance")
	g.tick_status(12.0)
	check(s.stance(g)==1 and s.shields==0,"long blade restored")
	g.enter_room(g.cell,g.CENTER)
	check(s.stance(g)==1,"preserve long blade on room change")
	g.enemies.clear()
	g.crates.clear()
	e=foe(65)
	foe(82,31)
	foe(103,-20)
	e.defense=500
	g.cast(2)
	check(s.sun==g.player+Vector2.RIGHT*52 and s.stance(g)==3,"plant one tile ahead")
	check(g.enemies.filter(func(v):return v.get("sunlit",false)).size()==2,"hold at most two")
	approx(e.max-e.hp,g.skill_power()*1.10,"sun's true landing")
	before=e.hp
	g.attack()
	approx(before-e.hp,g.attack_power(),"held foe takes true damage")
	approx(s.defend(g,6,null),3,"solar guard")
	e.p+=Vector2.RIGHT*320
	s.block(g)
	check(not e.has("sunlit") and g.enemies[2].sunlit,"release moved target")
	g.tick_status(15.0)
	check(g.enemies.all(func(v):return not v.has("sunlit")) and s.sun==Vector2.ZERO and s.stance(g)==1,"summon expires")
	g.depth+=1
	g.next_floor()
	check(s.stance(g)==0,"floor resets long blade")
	fresh(D.NEARL)
	e=foe(53)
	g.crates.append(e.p)
	g.cast(2)
	check(not g.crates.has(g.sui.sun),"alternate free tile")
	fresh(D.NEARL)
	e=foe(69)
	g.sui.opening=true
	g.tick_status(0.05)
	g.tick_status(0.25)
	approx(e.max-e.hp,g.skill_power()*0.8,"landing once per combat entry")

func defender():
	fresh(D.BLEMISHINE)
	var s=g.sui
	g.hp=2
	g.cast(0)
	g.cast(0)
	g.attack()
	check(s.charges[0]==2 and s.primed and g.hp==2,"prime stays on a miss, rejected double priming")
	var e=foe(84)
	g.attack()
	approx(e.max-e.hp,g.skill_power()*2.60,"sword overcharge")
	check(not s.primed and g.hp>=2 and s.healing>0.0,"fractional treatment")
	g.tick_status(0.5)
	g.cast(0)
	approx(g.skill_cd[0],3.5,"charge timer preserved")
	g.attack()
	check(g.hp==3,"credit becomes life")
	g.cast(0)
	g.attack()
	check(s.charges[0]==0 and not s.primed,"three available charges")
	g.tick_status(3.51)
	check(s.charges[0]==1 and g.skill_cd[0]>3.90,"regain one charge at a time")
	foe(171)
	g.cast(1)
	check(e.slumber==6.0 and not g.enemies[1].has("slumber"),"sleep circle")
	var old=e.p
	g.foes_tick(1.0)
	check(e.p==old and e.slumber==5.0,"sleep suppresses movement")
	g.cast(2)
	check(g.buffs[2]==0.0 and g.skill_cd[2]==0.0,"exclusive radiance")
	var closer=foe(-30)
	check(s.priority(g)==e,"sleep first")
	var before=e.hp
	g.attack()
	approx(before-e.hp,g.attack_power()*1.4,"merciful blade")
	check(closer.hp==closer.max,"one victim")
	g.hp=1
	# Keep awake adds from moving or landing extra hits during this time jump.
	g.enemies.assign([e])
	g.tick_status(6.0)
	g.foes_tick(5.0)
	closer=foe(-37)
	check(g.hp>1 and not e.has("slumber"),"sleep ends after six pulses")
	g.attack()
	approx(g.skill_cd[1],11.60,"attack shortens cooldown")
	g.hurt_time=0
	g.hurt(1)
	approx(g.skill_cd[1],11.20,"hit shortens cooldown")
	g.cast(2)
	before=closer.hp
	var hp=g.hp
	g.attack()
	approx(before-closer.hp,g.skill_power()*2.0,"arts plus sword")
	check(g.hp==hp,"third skill only heals others")
	check(s.defend(g,8,null)==5,"defender guard")

func vanguard():
	fresh(D.FLAMETAIL)
	var s=g.sui
	g.touch.enabled=true
	touch_action(1)
	g.touch.enabled=false
	check(s.stock==6 and s.perfect,"reserve and perfect dodge")
	var bars=g.hp+g.armor
	check(not g.hurt(1) and s.riposte and not s.perfect and bars==g.hp+g.armor,"evade triggers riposte")
	g.attack()
	check(s.riposte,"no wasted counter on miss")
	var e=foe(74)
	foe(84,18)
	foe(89,-28)
	g.attack()
	check(s.follow.size()==3 and not s.riposte,"multiple counters")
	g.tick_status(0.12)
	for target in g.enemies:approx(target.max-target.hp,g.attack_power()*2,"second counter cut")
	g.start_dash()
	approx(g.dash_cd,0.50,"discount next dash")
	check(s.stock==0 and g.dash_time>0,"dash travel not shortened")
	g.cast(1)
	approx(g.dash_cd,0.20,"discount active dash")
	check(s.stock==7,"no waste below floor")
	fresh(D.FLAMETAIL)
	for i in 8:foe(40+11*i)
	s=g.sui
	g.cast(1)
	check(s.follow.size()==6 and s.stock==13,"six foes only")
	check(g.enemies[5].stun==0.5 and g.enemies[6].stun==0.0,"half-second stun")
	g.tick_status(0.16)
	for i in 8:
		var target=g.enemies[i]
		approx(target.max-target.hp,g.skill_power()*(4.8 if i<6 else 0.0),"two slashes, cap of six")
	g.cast(2)
	approx(g.attack_power(),g.hero[7]*1.9,"flame heart power")
	approx(g.hero[8]/g.attack_rate(),g.hero[8]*0.70,"shorter attack")
	for target in g.enemies:target.hp=target.max
	g.attack()
	check(g.enemies.filter(func(v):return v.hp<v.max).size()==2,"extra opponent")
	step(8)
	check(s.stock==21 and g.buffs[2]==0,"eight time-based points")
	s.supply(g,19)
	check(s.stock==26,"reserve limit")
	g.tick_status(2)
	check(s.allies.is_empty(),"aura expires")
	fresh(D.FLAMETAIL)
	g.cast(0)
	check(g.hurt(1,true) and g.sui.perfect,"magic cannot consume physical certainty")
	var count=0
	g.rng.seed=182146
	for i in 500:
		if g.sui.dodge(g,g,true):count+=1
	check(count==0,"base dodge is physical")
	g.cast(2)
	for i in 500:
		if g.sui.dodge(g,g,true):count+=1
	check(count>340 and count<454,"seeded magic evasion during flame heart")

func archer():
	fresh(D.FARTOOTH)
	var s=g.sui
	var first=foe(95)
	var lock=foe(282,27)
	var remote=foe(479)
	first.defense=80
	lock.defense=10
	check(s.priority(g)==lock,"lowest defense in range")
	g.attack()
	var arrow=g.bullets.back()
	check(arrow.style=="quill" and arrow.origin==g.player and arrow.delay>0,"quill stored at nock")
	g.hazards_tick(arrow.delay*0.77,g.player)
	check(arrow.p==g.player,"arrow follows release frame")
	g.hazards_tick(0.6,g.player)
	approx(lock.max-lock.hp,g.attack_power()-10,"swept hit on chosen opponent")
	check(g.bullets.is_empty() and first.hp==first.max,"aim past front armor")
	g.tick_status(10.0)
	approx(g.attack_power(),g.hero[7]*1.15,"steady sight")
	g.hurt(1)
	check(s.still==0,"reset after taking damage")
	g.cast(0)
	approx(g.attack_power(),g.hero[7]*1.45,"swift strike")
	approx(g.attack_rate(),1.45,"swift speed")
	g.cast(1)
	check(g.skill_cd[1]==0 and s.stance(g)==1,"one sight mode")
	g.tick_status(14)
	g.cast(1)
	approx(g.attack_rate(),2.1,"ally cover speed")
	remote.stun=2.0
	check(s.priority(g)==remote and s.engaged(g,remote),"control extends sight")
	g.attack()
	g.hazards_tick(0.7,g.player)
	check(remote.hp<remote.max,"ally support reaches beyond circle")
	remote.stun=0.0
	check(not s.engaged(g,remote) and s.priority(g)==lock,"release from control restores limit")
	g.tick_status(15)
	g.cast(2)
	g.attack()
	check(not g.bullets.back().has("focus"),"lightfeather is not homing")
	g.hazards_tick(0.6,g.player)
	check(first.hp<first.max,"first foe intercepts lightfeather")
	g.enemies.clear()
	remote=foe(453)
	g.attack()
	g.hazards_tick(0.65,g.player)
	approx(remote.max-remote.hp,g.attack_power()*1.4,"long shot at swept impact")
	g.enemies.clear()
	remote=foe(348)
	g.attack()
	g.hazards_tick(0.65,g.player)
	approx(remote.max-remote.hp,g.attack_power(),"near edge of large target remains in range")
	g.crates.append(g.player+Vector2.RIGHT*150)
	var old=remote.hp
	g.attack()
	g.hazards_tick(0.4,g.player)
	check(g.crates.is_empty() and old==remote.hp,"cover stops the bolt")
	g.attack()
	remote.p.y+=80
	g.hazards_tick(0.4,g.player)
	check(old==remote.hp,"does not curve after moving foe")
	fresh(D.FARTOOTH)
	remote=foe(441)
	g.attack()
	g.hazards_tick(0.8,g.player)
	check(g.bullets.is_empty() and remote.hp==remote.max,"no unbuffed range leak")

func alliance():
	var roster=[D.MLYNAR,D.NEARL,D.BLEMISHINE,D.FARTOOTH]
	var world=World.new()
	world.begin(roster,0,g.tier_pools)
	var m=world.members[1]
	var n=world.members[2]
	var b=world.members[3]
	var f=world.members[4]
	m.enemies.clear()
	m.crates.clear()
	var p=g.CENTER
	for actor in world.members.values():
		actor.player=p
		actor.hurt_time=0
	m.spawn(p+Vector2.RIGHT*91,1)
	var e=m.enemies.front()
	e.hp=50000.0
	e.max=e.hp
	e.defense=0
	e.resistance=1
	m.sui.stored=23.5
	m.cast(2)
	n.cast(0)
	n.attack()
	approx(e.max-e.hp,n.attack_power()+m.skill_power()*0.12,"team true damage exactly once")
	var before=e.hp
	n.hurt(1,false,false,false,e)
	approx(before-e.hp,m.attack_power()*0.15,"physical retaliation")
	n.cast(1)
	check(n.skill_cd[1]==20 and n.sui.shields==4,"fellow knight shortens return")
	approx(before-e.hp,m.attack_power()*0.15+2*(n.skill_power()*0.80+m.skill_power()*0.12),"two landings with fellow knight")
	n.tick_status(12.0)
	n.cast(2)
	check(e.get("sunlit",false),"shared solar CC")
	f.player=p-Vector2.RIGHT*326
	f.cast(1)
	f.attack()
	check(f.sui.priority(f)==e and f.bullets.back().style=="quill","snipe at ally-held opponent")
	m.hp=1
	b.hp=1
	b.cast(2)
	b.attack()
	check(m.hp>1 and b.hp==1,"only nearby ally healed")
	var encoder=Codec.new()
	var decoder=Codec.new()
	var frame=Codec.decode(Codec.encode(encoder.capture(world)))
	check(decoder.valid(frame,roster,4),"four-seat projection")
	if not frame.is_empty():
		check(not frame.shots.is_empty() and not frame.shots.back().has("focus"),"compact projectile")
		check(not encoder.names(b.sui).has("credit") and not encoder.names(m.sui).has("follow"),"no host-only references")
		Codec.assign_values(g,Codec.COMMON,frame.data)
		decoder.project(g,frame.team[4])
		check(g.sui.reticle==e.p,"guest reticle")
		decoder.project(g,frame.team[2])
		check(g.sui.sun==n.sui.sun and g.sui.progress==1,"guest sun")
		decoder.project(g,frame.team[1])
		approx(g.sui.stored,23.5,"guest sword charge")
	world.set_paused(true)
	var age=n.buffs[2]
	var arrow=f.bullets.back()
	var delay=arrow.delay
	world.tick(1.0)
	check(arrow.delay==delay and n.buffs[2]==age and e.sunlit,"vote holds bow, aura and mark")
	world.set_paused(false)
	world.tick(0.05)
	check(arrow.delay<delay and n.buffs[2]<age,"resume timers")
	n.hp=0
	world.collect_living()
	check(not e.has("sunlit") and f.ally_role(D.NEARL)==null,"down removes blockade")
	n.revive()
	world.collect_living()
	world.tick(0.01)
	check(e.get("sunlit",false),"blockade resumes with living owner")
	world.depart(2)
	check(not e.has("sunlit"),"depart removes solar mark")
	b.tick_status(12.0)
	b.cast(1)
	before=e.hp
	m.attack()
	f.strike(e,120.0,f.Damage.TRUE)
	check(e.get("slumber",0)>0 and before==e.hp,"other fighters cannot hit sleeping foe")
	b.attack()
	check(e.hp<before,"owner can hit sleeping foe")
	world.depart(3)
	check(not e.has("slumber"),"depart wakes sleeping foe")
	world.close()
	world=World.new()
	world.begin([D.FLAMETAIL,D.FARTOOTH,D.NEARL,D.LUMEN],0,g.tier_pools)
	var v=world.members[1]
	f=world.members[2]
	n=world.members[3]
	var medic=world.members[4]
	v.player=p
	medic.player=p+Vector2.LEFT*21
	n.player=p+Vector2.RIGHT*246
	f.player=p+Vector2.RIGHT*70
	v.cast(1)
	check(v.sui.allies.has(4) and v.sui.allies.has(2) and not v.sui.allies.has(3),"aura uses nearby seats")
	v.rng.seed=4738
	var count=0
	for i in 300:
		if v.sui.dodge(v,medic,false):count+=1
	check(count>106 and count<198,"nearby non-Kazimierz ally receives aura")
	count=0
	for i in 300:
		if v.sui.dodge(v,n,false):count+=1
	check(count>23 and count<111,"distant knight receives base talent")
	v.hp=0
	world.collect_living()
	check(n.ally_role(D.FLAMETAIL)==null,"no evasion from a downed ally")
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
	check(record.has("kazimierz") and g.checkpoint.valid(record),"floor checkpoint "+str(id))
	if not record.has("kazimierz"):return
	var bad=record.duplicate(true)
	bad.students=bad.kazimierz
	check(not g.checkpoint.valid(bad),"reject mixed group")
	for field in ["progress","charges","healing","guard","duration","specific"]:
		bad=record.duplicate(true)
		match field:
			"progress":bad.kazimierz.progress=3
			"charges":bad.kazimierz.charges[0]=9
			"healing":bad.kazimierz.healing=INF
			"guard":bad.kazimierz.guard=1.0
			"duration":bad.buffs[2]=80.0
			"specific":
				match id:
					D.MLYNAR:bad.kazimierz.stored=40.001
					D.NEARL:bad.kazimierz.shields=5
					D.BLEMISHINE:bad.kazimierz.primed=4
					D.FLAMETAIL:bad.kazimierz.stock=-1
					D.FARTOOTH:bad.kazimierz.still=NAN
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
	knight()
	radiant()
	defender()
	vanguard()
	archer()
	for id in g.Sui.KAZIMIERZ:
		for i in 3:
			fresh(id)
			foe(78)
			g.touch.enabled=true
			touch_action(i+1)
			g.touch.enabled=false
			check(g.skill_cd[i]>0 or (id==D.NEARL and g.sui.progress==1),"touch "+str([id,i]))
		resume(id)
	alliance()
	g.checkpoint.clear()
	print("Kazimierz: ",checks," checks. Failures: ",failures)
	quit(int(failures>0))
