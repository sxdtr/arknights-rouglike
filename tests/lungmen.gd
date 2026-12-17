extends SceneTree

var g
var failures=0
var checks=0
var slot="user://lungmen_test_%d.save"%OS.get_process_id()
const D=preload("res://scripts/data.gd")
const STEP=1.0/60

func _initialize():
	call_deferred("run")

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func near(actual,expected,note):
	check(absf(actual-expected)<0.001,note+" [%s vs %s]"%[actual,expected])

func fresh(id):
	g.start_run(id)
	g.hurt_time=0
	g.enemies.clear()
	g.crates.clear()
	g.armor_wait=4.0

func dummy(x,y=0,kind=1,boss=-1):
	g.spawn(g.player+Vector2(x,y),kind,boss)
	var e=g.enemies.back()
	e.cd=99
	e.max=10000.0
	e.hp=e.max
	e.resistance=1.0
	e.defense=0.0
	return e

func count_fx(kind):
	return g.fx.filter(func(effect):return effect.kind==kind).size()

func rosters():
	var listed=[]
	for hall in g.Halls.ROOMS:
		for id in g.Halls.ROOMS[hall].operators:
			check(not listed.has(id),"operator listed only once")
			listed.append(id)
			check(g.Halls.residence(id)==hall,"home hall for "+str(id))
	listed.sort()
	check(listed==range(D.HEROES.size()),"no unassigned operators")
	check(g.Halls.ROOMS.rhodes.operators.keys()==[0,2],"home has Amiya and Kal'tsit")
	check(D.HEROES[1][0]=="陈" and D.HEROES[4][0]=="能天使","old saves preserve IDs")
	for id in [D.CHEN,D.HOSHIGUMA,D.SWIRE,D.LIN]:
		var h=D.HEROES[id]
		check(g.pics.has(h[4]) and g.portraits.has(h[4]),"both portraits for "+h[0])
		var portrait=Rect2(Vector2.ZERO,g.portraits[h[4]].get_size())
		check(portrait.encloses(g.ART[h[4]]),"portrait crop inside source "+h[0])
		check(g.font.get_string_size(g.INFO[id],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<=313,"intro fits "+h[0])
		for skill in h[9]:
			var lines=skill[2].split("\n")
			check(lines.size()<=3,"no vertical overflow "+skill[0])
			for line in lines:
				check(g.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=313,"line fits "+line)
		for key in ["boss_intro","freeze_left","player_stun"]:
			fresh(id)
			dummy(60)
			g.hp-=1
			g.set(key,1.0)
			for n in 3:g.cast(n)
			g.attack()
			check(g.attack_time==0 and g.skill_cd.max()==0,"lock "+key+" "+h[0])
			g.set(key,0)
		for n in 3:
			fresh(id)
			dummy(60)
			g.hp-=1
			g.cast(n)
			var cd=h[9][n][1]
			near(g.skill_cd[n],cd,"real cooldown "+h[9][n][0])
			if g.buffs[n]>0:
				var t=g.buffs[n]
				g.tick_status(t*0.5)
				near(g.skill_cd[n],cd,"no ticking during buff")
				g.tick_status(t*0.5+0.2)
			else:g.tick_status(0.2)
			near(g.skill_cd[n],cd-0.2,"tick after end")
			g.cast(n)
			near(g.skill_cd[n],cd-0.2,"no early recast")

func hoshiguma():
	fresh(D.HOSHIGUMA)
	var source=dummy(350)
	var neighbor=dummy(55)
	var power=g.hero[7]
	g.foe_attack(source)
	for b in g.bullets:check(b.attacker==source,"fan knows attacker")
	g.bullets[1].p=g.player
	g.hazards_tick(STEP)
	near(source.max-source.hp,power,"reflect to source, not nearest")
	near(neighbor.hp,neighbor.max,"neighbor unaffected")
	check(g.armor==g.max_armor-1,"passive is not invulnerability")
	g.hurt(1,false,false,false,source)
	near(source.max-source.hp,power,"no repeated reflect during recovery")
	g.hurt_time=0
	g.cast(1)
	g.dash_time=0.11
	g.hurt(1,true,false,false,source)
	check(g.hoshi.guards==2 and source.hp==source.max-power,"dash preserves charges")
	g.dash_time=0.0
	for block in [1,0]:
		g.hurt_time=0
		check(not g.hurt(1,true,true,false,source),"guarded hit")
		check(g.hoshi.guards==block and g.chill_left==0 and g.burn_left==0,"block status")
	near(source.max-source.hp,5.8*power,"two enhanced counters")
	check(g.buffs[1]==6.0 and g.armor==g.max_armor-1,"last block does not end Thorns")
	g.hurt_time=0
	g.hurt(1,true,false,false,source)
	check(g.chill_left>0 and g.armor==g.max_armor-2,"third hit gets through")
	near(source.max-source.hp,8.2*power,"third hit still gets enhanced counter")
	g.tick_status(5.99)
	g.hurt_time=0
	g.hurt(1,false,false,false,source)
	near(source.max-source.hp,10.6*power,"Thorns stays enhanced through final instant")
	near(g.skill_cd[1],18.0,"cooldown waits for whole window")
	g.tick_status(0.11)
	near(g.skill_cd[1],17.9,"cooldown starts after sixth second")
	g.hurt_time=0
	g.hurt(1,false,false,false,source)
	near(source.max-source.hp,11.6*power,"ordinary counter after expiry")
	fresh(D.HOSHIGUMA)
	source=dummy(270)
	neighbor=dummy(-118)
	g.cast(1)
	g.shield=true
	for shooter in [source,neighbor,source]:
		g.projectile(g.player,Vector2.RIGHT,100,5,false,g.RED)
		g.bullets.back().attacker=shooter
	g.hazards_tick(STEP)
	near(source.max-source.hp,power*4.8,"two bullets from the same shooter under grace")
	near(neighbor.max-neighbor.hp,power*2.4,"simultaneous second shooter")
	check(not g.shield and g.hoshi.guards==2 and g.armor==g.max_armor,"shield and grace do not spend guards")
	source.p=g.player
	for i in 12:g.foes_tick(STEP)
	near(source.max-source.hp,power*4.8,"body overlap cannot cause per-frame counter damage")
	g.hurt_time=0
	g.foes_tick(STEP)
	near(source.max-source.hp,power*7.2,"next contact retaliates once")
	g.enemies.erase(source)
	g.hurt(1,false,false,false,source)
	near(neighbor.max-neighbor.hp,power*2.4,"removed attacker cannot redirect a counter")
	fresh(D.HOSHIGUMA)
	var boss=dummy(280,0,1,0)
	g.boss_attack(boss)
	check(g.warnings.size()==1 and g.warnings[0].attacker==boss,"delayed C4 owner")
	g.bullets.clear()
	g.hazards_tick(3.3)
	near(boss.max-boss.hp,power,"C4 retaliates once")
	fresh(D.HOSHIGUMA)
	boss=dummy(200,0,1,5)
	boss.step=1
	boss.second=true
	g.boss_attack(boss)
	g.hazards_tick(0.69)
	check(g.bullets.size()==1 and g.bullets[0].attacker==boss,"javelin inherits warning owner")
	g.cast(1)
	g.hazards_tick(0.32)
	check(g.player_stun==0 and g.hoshi.guards==1,"block javelin without stun")
	near(boss.max-boss.hp,power*2.4,"javelin counter")
	fresh(D.HOSHIGUMA)
	g.armor-=3
	g.zone=5
	g.cast(0)
	check(g.armor==g.max_armor-2,"restore one armor")
	near(g.attack_power(),power*1.4,"stance damage")
	g.hurt(3)
	check(g.armor==g.max_armor-4,"reduce 3 to 2")
	g.zone=0
	g.hurt_time=0
	g.hurt(1)
	check(g.armor==g.max_armor-5,"minimum one")
	fresh(D.HOSHIGUMA)
	var front=dummy(88)
	var behind=dummy(-105)
	var edge=dummy(159)
	var outside=dummy(160)
	g.attack()
	check(front.hp<front.max and edge.hp==edge.max,"bash reach")
	g.cast(2)
	g.projectile(g.player+Vector2(140,0),Vector2.LEFT,100,10,false,g.RED)
	g.projectile(g.player-Vector2(75,0),Vector2.RIGHT,100,10,false,g.RED)
	g.projectile(g.player+Vector2(75,0),Vector2.RIGHT,100,10,true,g.RED)
	g.dash_time=0.05
	g.attack()
	check(g.bullets.size()==3,"saw respects dash pass-through")
	g.dash_time=0
	g.attack()
	check(g.bullets.size()==2 and g.bullets.back().ally,"cut only frontal enemy projectiles")
	check(outside.hp==outside.max and behind.hp==behind.max,"saw range and direction")
	near(edge.max-edge.hp,2.0*power,"two half-strength saw cuts")
	near(g.attack_rate(),4.2,"three cuts per old beat")
	near(g.attack_time,0.46/4.2,"saw interval")
	front.defense=23
	var before=front.hp
	g.attack()
	near(before-front.hp,(power*2-23)*0.5,"cut halves damage after armor")
	# A 60 Hz held press must not lose one fractional frame every cut.
	fresh(D.HOSHIGUMA)
	var steel=dummy(63)
	steel.stun=10.0
	steel.defense=20.0
	g.cast(2)
	g.touch.held[71]=0
	for i in 180:g._physics_process(STEP)
	g.touch.held.erase(71)
	var dealt=steel.max-steel.hp
	near(dealt,28*(power*2-20)*0.5,"three seconds of sustained, armor-adjusted saw damage")
	var labels=g.fx.filter(func(f):return f.kind=="num")
	check(labels.size() in [2,3],"short-lived labels during sustained cuts")
	var columns=[]
	for f in labels:
		check(f.p.x not in columns,"simultaneous cuts use separate columns")
		columns.append(f.p.x)
	for i in 12:g._physics_process(STEP)
	near(steel.max-steel.hp,dealt,"releasing attack immediately stops sustained cuts")
	for i in 228:g._physics_process(STEP)
	near(g.attack_rate(),1.0,"original attack interval restored on skill end")
	near(g.attack_power(),power,"original damage restored on skill end")

func guard_and_repair():
	fresh(D.HOSHIGUMA)
	var attacker=dummy(330)
	g.cast(1)
	g.shield=true
	for style in ["","ice","fire"]:
		g.projectile(g.player+Vector2(60,12),Vector2.LEFT,150,10,false,g.RED)
		g.bullets.back().style=style
		g.bullets.back().attacker=attacker
	# Radius 6 overlaps a 78 px swing at 84, but not at 85.
	g.projectile(g.player+Vector2(84,0),Vector2.LEFT,150,10,false,g.RED)
	var hits=g.bullets.size()
	for offset in [Vector2(-60,0),Vector2(0,-65),Vector2(85,0)]:
		g.projectile(g.player+offset,Vector2.RIGHT,150,10,false,g.RED)
	g.projectile(g.player+Vector2(45,0),Vector2.RIGHT,150,10,true,g.GOLD)
	g.projectile(g.player+Vector2(60,12),Vector2.LEFT,670,10,false,g.RED)
	g.bullets.back().style="javelin"
	var safe=g.bullets.slice(hits)
	g.dash_time=0.11
	g.attack()
	check(g.bullets.size()==hits+safe.size(),"basic cannot intercept during dash")
	g.dash_time=0.0
	g.attack()
	check(g.bullets==safe,"basic blocks only enemy bullets in the bash arc")
	check(g.shield and g.hoshi.guards==2 and g.hurt_time==0 and attacker.hp==attacker.max,"blocking with J costs no charges or hit events")
	attacker.p=g.player+Vector2(-300,0)
	g.attack()
	check(g.bullets.size()==4 and g.bullets[0].p==g.player+Vector2(0,-65) and g.bullets.back().style=="javelin","shield turns with auto aim and leaves spear intact")
	fresh(D.HOSHIGUMA)
	g.armor-=4
	g.armor_wait=1.10
	g.cast(1)
	near(g.armor_regen_scale(),1.10,"Thorns adds 10 percent to recovery speed")
	g.tick_status(0.5)
	near(g.armor_wait,0.55,"partly recharged armor immediately benefits")
	g.tick_status(0.5)
	check(g.armor==g.max_armor-3,"accelerated armor restoration")
	g.tick_status(g.ARMOR_STEP/1.1)
	check(g.armor==g.max_armor-2,"accelerated full step")
	g.stats[5]=0.30
	near(g.armor_regen_scale(),1.43,"Thorns stacks with the permanent rate")
	g.buffs[1]=0.2
	g.armor_wait=1.0
	g.tick_status(0.5)
	near(g.armor_wait,0.48,"only active time is boosted on expiry")
	near(g.armor_regen_scale(),1.30,"no lingering bonus")
	fresh(D.HOSHIGUMA)
	g.cast(1)
	for i in 2:
		g.hurt_time=0
		g.hurt(1)
	near(g.armor_regen_scale(),1.10,"last guard preserves the recovery bonus")
	g.tick_status(6.0)
	near(g.armor_regen_scale(),1.0,"recovery boost expires on time after both guards")
	fresh(D.LIN)
	g.cast(1)
	near(g.armor_regen_scale(),1.0,"other second skills do not modify armor")

func swire():
	fresh(D.SWIRE)
	var cash=g.coins
	var power=g.hero[7]
	var enemy=dummy(108)
	g.cast(0)
	check(g.swire.tokens==3 and g.skill_cd[0]==0,"full HP costs nothing")
	g.hp=2
	g.cast(0)
	check(g.hp==4 and g.swire.tokens==0,"heal under 70% costs three tokens")
	g.skill_cd[0]=0
	g.hp=g.max_hp-1
	g.tick_status(13)
	check(g.swire.tokens==0,"no timed income outside third skill, even in combat")
	for i in 3:
		g.cast(0)
		check(g.hp==g.max_hp-1 and g.swire.tokens==i and g.skill_cd[0]==0,"healing cannot spend fewer than three")
		var victim=dummy(182)
		g.strike(victim,20000)
		g.strike(victim,20000)
		check(g.swire.tokens==i+1,"one token per kill even on repeat hit")
	g.cast(0)
	check(g.hp==g.max_hp and g.swire.tokens==0,"heal over 70% costs three tokens")
	g.hp=1
	g.skill_cd=[0.0,0.0,0.0]
	g.cast(1)
	g.cast(0)
	check(g.skill_cd.max()==0 and g.hp==1 and g.swire.bottles.is_empty(),"empty purse")
	g.tick_status(2.99)
	g.cast(2)
	check(g.swire.tokens==1,"immediate payment")
	for i in 6:
		g.tick_status(1.49)
		check(g.swire.tokens==1+i,"no early income")
		g.tick_status(0.01)
		check(g.swire.tokens==2+i,"income every 1.5 s through 9 s")
	g.strike(enemy,20000)
	check(g.swire.tokens==8,"third skill does not double-count kills")
	g.cast(2)
	g.tick_status(30)
	check(g.swire.tokens==8,"income ends on early recast")
	g.swire.tokens=0
	g.cast(2)
	g.tick_status(20)
	check(g.swire.tokens==7,"even a long step grants only six timed payments")
	for i in 4:g.strike(dummy(210),20000)
	check(g.swire.tokens==10 and g.coins==cash,"token cap and shop balance")
	fresh(D.SWIRE)
	g.swire.tokens=9
	g.cast(2)
	for n in 90:g.tick_status(STEP)
	check(g.swire.tokens==10 and g.swire.income_left<=g.swire.INCOME,"full purse keeps a valid timer at the first 1.5 s boundary")
	for n in 30:g.tick_status(STEP)
	g.cast(1)
	for n in 59:g.tick_status(STEP)
	check(g.swire.tokens==9,"spending a token does not bank or accelerate capped ticks")
	g.tick_status(STEP)
	check(g.swire.tokens==10,"three-second payment stays on schedule")
	fresh(D.SWIRE)
	var front=dummy(220)
	var back=dummy(-255)
	g.attack()
	check(g.bullets.size()==1 and g.bullets[0].kind==g.Damage.PHYSICAL and g.bullets[0].style=="token","coin normal")
	g.bullets.clear()
	g.cast(2)
	check(g.swire.tokens==4 and g.buffs[2]==10,"opening credit")
	g.attack()
	g.special_tick(0.05)
	check(g.bullets.size()==1,"double shot spaced")
	g.special_tick(0.04)
	check(g.bullets.size()==2,"double shot second")
	g.bullets.clear()
	var weak=dummy(300)
	weak.hp=1
	g.strike(weak,power)
	check(g.swire.tokens==5,"kill credit")
	g.cast(2)
	check(g.buffs[2]==0 and g.swire.tokens==4 and g.swire.tossing==4,"early payout starts immediately")
	g.special_tick(0.5)
	near(front.max-front.hp,power*7.5,"five thrown coins")
	check(g.swire.tokens==0 and g.coins==cash and back.hp==back.max and front.push.x>0,"forward knockback and shop isolation")
	fresh(D.SWIRE)
	front=dummy(300)
	g.cast(2)
	g.tick_status(10.0)
	g.special_tick(0.7)
	check(g.buffs[2]==0 and g.swire.tokens==0 and count_fx("coin_stream")==10,"automatic payout after 10 s")
	near(front.max-front.hp,15.0*power,"cash out three starting tokens plus seven new ones")
	fresh(D.SWIRE)
	g.cast(1)
	g.special_tick(12.1)
	check(g.swire.bottles.is_empty(),"empty placement eventually expires")
	g.cast(2)
	g.cast(2)
	check(g.swire.tokens==3 and g.swire.tossing==0,"no enemy keeps unspent tokens")
	g.room.cleared=true
	g.tick_status(12)
	check(g.swire.tokens==3,"no passive farming between encounters")

func champagne():
	fresh(D.SWIRE)
	var foot=g.player
	var target=dummy(240)
	var power=g.hero[7]
	g.cast(1)
	check(g.swire.tokens==2 and g.swire.bottles[0].p==foot,"deploy at feet despite a visible target")
	g.player+=Vector2(125,42)
	g.special_tick(1.4)
	check(g.swire.bottles.size()==1 and g.swire.bottles[0].p==foot and target.hp==target.max,"stationary bottle, no on-sight detonation")
	target.p=foot+Vector2(g.swire.BOTTLE_RADIUS+target.r+0.2,0)
	g.special_tick(1.58)
	check(g.swire.bottles.size()==1 and target.slow==0,"no trigger outside hit circle")
	target.p.x-=0.2
	g.special_tick(0.01)
	near(target.max-target.hp,2*power,"entry before 3 s gives one hit")
	near(target.slow,2,"champagne slow")
	check(g.swire.bottles.is_empty() and count_fx("champagne")==1,"bottle consumed once")
	fresh(D.SWIRE)
	var standing=dummy(20)
	g.cast(1)
	for i in 180:g.special_tick(STEP)
	check(g.swire.bottles.size()==1 and standing.hp==standing.max,"standing on the placement point never triggers it")
	standing.p+=Vector2.RIGHT*130
	g.special_tick(STEP)
	standing.p-=Vector2.RIGHT*130
	g.special_tick(STEP)
	near(standing.max-standing.hp,4*power,"leaving and re-entering triggers a mature bottle")
	check(count_fx("champagne")==2 and g.fx.back().delay>0,"mature bottle produces two distinct sprays")
	g.special_tick(STEP)
	near(standing.max-standing.hp,4*power,"double hit has no residual damage")
	fresh(D.SWIRE)
	var small=dummy(63)
	var large=dummy(120,0,1,0)
	g.cast(1)
	for i in 179:g.special_tick(STEP)
	large.p=g.player+Vector2(74,0)
	g.special_tick(STEP)
	near(large.max-large.hp,4*power,"exact 3 s threshold and larger enemy reaches the edge")
	near(small.max-small.hp,0,"closer center outside the ring ignored")
	fresh(D.SWIRE)
	standing=dummy(28)
	var runner=dummy(100)
	runner.hp=1
	g.cast(1)
	g.special_tick(3.5)
	runner.p=g.player+Vector2(53,0)
	g.special_tick(STEP)
	check(standing.hp==standing.max and runner.hp<=0 and g.swire.tokens==3 and g.kills==1,"only new entrant triggers, lethal double hit grants a single token")
	fresh(D.SWIRE)
	g.cast(1)
	g.tick_status(4)
	g.special_tick(4)
	g.player+=Vector2(220,0)
	g.cast(1)
	target=dummy(-130)
	g.special_tick(STEP)
	target.p=foot
	g.special_tick(STEP)
	check(g.swire.bottles.size()==1 and g.swire.bottles[0].p==g.player,"two traps hold independent position and age")
	g.finish_room()
	check(g.swire.bottles.is_empty(),"no leftover bottles after clearing")

func lin():
	fresh(D.LIN)
	var e=dummy(88)
	var edge=dummy(-175)
	var far=dummy(-176)
	var power=g.hero[7]
	g.attack()
	check(e.hp==e.max-power and edge.hp==edge.max-power and far.hp==far.max,"three-body radial Arts range includes enemy radius")
	g.dash_time=0.1
	g.hurt(1,true,true)
	check(g.lin.wall_wait==0 and count_fx("glass_break")==0,"dash does not break glass")
	g.dash_time=0
	g.shield=true
	g.hurt(1,true,true)
	check(not g.shield and g.lin.wall_wait==0,"white shield protects glass")
	g.hurt_time=0
	check(not g.hurt(1,true,true),"glass stops tier one hit")
	check(g.armor==g.max_armor and g.chill_left==0 and g.burn_left==0 and g.armor_wait==4,"fully absorbed status and armor")
	near(g.lin.wall_wait,8,"shattered")
	near(e.max-e.hp,2*power,"glass retaliates once")
	check(e.stun==1 and far.stun==0,"glass stun area")
	g.tick_status(7.99)
	check(g.lin.wall_wait>0,"not reformed early")
	g.tick_status(0.01)
	near(g.lin.wall_wait,0,"natural reform")
	g.zone=5
	g.hurt_time=0
	check(g.hurt(1,true),"partial block allows status")
	check(g.armor==g.max_armor-2 and g.chill_left>0,"one of three absorbed")
	g.cast(1)
	check(g.lin.wall_wait==0,"instant reforge")
	near(g.attack_rate(),1.60,"shelter haste")
	g.hurt_time=0
	g.hurt(1)
	near(g.lin.wall_wait,3.0,"shelter cooldown")
	g.tick_status(3)
	g.cast(0)
	g.attack()
	near(g.attack_power(),power*1.60,"focused damage")
	near(g.attack_rate(),1.60/1.35,"focused interval")
	near(e.slow,1.0,"slow effect")
	g.cast(0)
	check(g.buffs[0]==0 and g.skill_cd[0]==5,"toggle off before timeout")
	fresh(D.LIN)
	g.zone=5
	g.cast(2)
	check(g.lin.radius(g)==4*D.BODY,"expanded radius")
	g.hurt(3,true,true)
	check(g.armor==g.max_armor and g.chill_left==0 and g.burn_left==0,"enhanced glass blocks all three")
	e=dummy(227)
	far=dummy(-228)
	var weak1=dummy(60)
	var weak2=dummy(-80)
	var split=dummy(95)
	weak1.hp=1
	weak2.hp=1
	split.hp=g.attack_power()*1.5
	g.fx.clear()
	g.attack()
	near(e.max-e.hp,2*power*1.95,"ordinary pulse plus one burst")
	check(far.hp==far.max and weak1.hp<=0 and weak2.hp<=0 and split.hp<=0,"expanded kills and range")
	check(count_fx("glass_break")==1 and count_fx("glass_up")==1 and g.lin.wall_wait==0,"no multikill recursion")
	g.attack()
	check(count_fx("glass_break")==1,"no shatter without kill")
	fresh(D.LIN)
	e=dummy(126,0,0)
	e.slow=0.5
	var pos=e.p
	g.foes_tick(0.10)
	near(e.p.distance_to(pos),(113+g.depth*1.06)*0.02,"actual 80% movement slow")
	g.foes_tick(0.4)
	check(e.slow==0,"slow expires")

func persistence():
	g.checkpoint.open(slot)
	for id in [D.CHEN,D.HOSHIGUMA,D.SWIRE,D.LIN]:
		fresh(id)
		if id==D.HOSHIGUMA:
			g.cast(1)
			g.hurt(1)
			g.hurt_time=0
			g.hurt(1)
			g.tick_status(2.5)
			check(g.hoshi.guards==0 and g.buffs[1]==3.5,"save Thorns with depleted guards")
		elif id==D.SWIRE:
			dummy(225)
			g.swire.tokens=7
			g.cast(1)
			g.cast(2)
			for i in 255:g.tick_status(STEP)
			near(g.swire.income_left,0.25,"in-progress income before save")
			check(g.swire.tokens==9,"two intervals paid before saving")
			g.attack()
		elif id==D.LIN:g.hurt(1)
		var snapshot=[g.hoshi.guards,g.lin.wall_wait,g.swire.tokens,g.swire.income_left,g.skill_cd.duplicate(),g.buffs.duplicate()]
		g.state="pause"
		g._physics_process(3.0)
		check(snapshot==[g.hoshi.guards,g.lin.wall_wait,g.swire.tokens,g.swire.income_left,g.skill_cd,g.buffs],"pause freezes local timers")
		g.state="play"
		g.depth=2
		g.next_floor()
		check(g.swire.bottles.is_empty() and g.swire.repeat_in==0 and g.swire.tossing==0,"no stale targets next floor")
		g.checkpoint.open(slot)
		check(not g.checkpoint.failed and g.checkpoint.data.selected==id,"load slot "+str(id))
		var corrupt=g.checkpoint.data.duplicate(true)
		for key in ["wall_wait","guards","tokens","income_left"]:
			var invalid=corrupt.duplicate(true)
			invalid[key]=9999 if key in ["guards","tokens"] else NAN
			check(not g.checkpoint.valid(invalid),"reject invalid "+key)
		g.hoshi.guards=0
		g.lin.wall_wait=0.0
		g.swire.reset()
		g.selected=0
		g.continue_run()
		check(g.selected==id and g.depth==2 and g.hero==D.HEROES[id],"restore operator")
		check(snapshot==[g.hoshi.guards,g.lin.wall_wait,g.swire.tokens,g.swire.income_left,g.skill_cd,g.buffs],"exact floor snapshot "+str(id))
		if id==D.HOSHIGUMA:
			var attacker=dummy(180)
			g.hurt_time=0
			check(g.hurt(1,false,false,false,attacker),"no extra guard after resume")
			near(attacker.max-attacker.hp,g.skill_power()*2.4,"active counter after resume")
		if id==D.SWIRE:
			g.tick_status(0.24)
			check(g.swire.tokens==9,"reload does not grant opening credit again")
			g.tick_status(0.01)
			check(g.swire.tokens==10,"reload resumes the next payment on time")
		g.state="lost"
		g.browse()
		check(g.hall=="lungmen" and g.selected==id and g.focus==0,"result goes to correct station")
	g.checkpoint.clear()
	g.checkpoint.path=""
	fresh(0)
	check(g.swire.tokens==3 and g.lin.wall_wait==0 and g.hoshi.guards==0,"fresh run resets all three")

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.checkpoint.path=""
	g.muted=true
	g.rng.seed=730011
	rosters()
	hoshiguma()
	guard_and_repair()
	swire()
	champagne()
	lin()
	persistence()
	print("Lungmen rules: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
