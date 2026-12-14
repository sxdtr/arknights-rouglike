extends SceneTree
var g
var failures=0
var checks=0

func _initialize():
	call_deferred("go")

func verify(condition,note):
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL ",note)

func reset(i):
	g.start_run(i)
	g.hurt_time=0
	g.crates.clear()
	g.enemies.clear()
	g.room.kind="fight"
	g.room.cleared=false

func dummy(offset):
	g.spawn(g.player+offset,1)
	var e=g.enemies.back()
	e.hp=10000.0
	e.max=e.hp
	e.defense=0
	e.resistance=1.0
	return e

func defense():
	reset(0)
	var e=dummy(Vector2.RIGHT*80)
	e.defense=22.0
	e.resistance=2.0
	verify(g.damage_to(e,20,g.Damage.PHYSICAL)==5,"physical minimum")
	verify(g.damage_to(e,40,g.Damage.PHYSICAL)==18,"physical defense")
	verify(g.damage_to(e,40,g.Damage.ARTS)==20,"arts resistance")
	verify(g.damage_to(e,40,g.Damage.TRUE)==40,"true bypass")
	g.stats[7]=0.5
	verify(g.damage_to(e,40,g.Damage.PHYSICAL)==29,"physical penetration")
	verify(is_equal_approx(g.damage_to(e,40,g.Damage.ARTS),40.0/1.5),"arts penetration")
	g.hurt(8)
	verify(g.armor==4 and g.hp==4,"armor first")
	g.tick_status(2.9)
	verify(g.armor==4,"recovery delay")
	g.tick_status(0.11)
	verify(g.armor==5,"armor regeneration")
	g.zone=2
	g.armor=1
	g.hurt_time=0
	g.hurt(15)
	verify(g.hp==3 and g.armor==0,"overflow")
	g.give(10)
	g.give(10)
	verify(g.max_hp==5 and g.hp==4 and not g.roll_items(8,14,6).has(10),"rare health cap")

func amiya():
	reset(0)
	var e=dummy(Vector2.RIGHT*115)
	dummy(Vector2.DOWN*250)
	g.cast(0)
	verify(g.skill_cd[0]==15 and g.attack_rate()==1.3,"chant")
	g.cast(1)
	verify(g.skill_cd[1]==15 and g.bullets[0].power==11.25 and g.bullets[0].v.x>0,"first orb")
	e.hp=0
	g.special_tick(0.11)
	verify(g.bullets[1].v.y>0,"retarget")
	for i in 60:g.special_tick(1.0/60)
	verify(g.bullets.size()==8 and g.bullets.all(func(b):return b.orb and b.kind==g.Damage.ARTS and b.power==11.25),"eight orbs at 75%")
	g.cast(2)
	g.attack()
	verify(g.skill_cd[2]==60 and g.attack_power()==37.5 and g.bullets.back().kind==g.Damage.TRUE,"chimera")
	g.tick_status(5.01)
	verify(g.attack_rate()==1.0 and g.attack_power()==37.5,"chant independent expiry")
	g.tick_status(5.0)
	verify(g.attack_power()==15 and g.spell_type()==g.Damage.ARTS,"chimera expiry")

func chen():
	reset(1)
	g.cast(0)
	verify(g.skill_cd[0]==0,"no target keeps sheath ready")
	var e=dummy(Vector2.RIGHT*85)
	var before=e.hp
	g.cast(0)
	verify(before-e.hp==54 and g.skill_cd[0]==10 and e.stun==3,"sheath ready without attacks, double damage and stun")
	g.cast(0)
	verify(before-e.hp==54 and g.skill_cd[0]==10,"no second use during cooldown")
	var start=e.p
	g.foes_tick(2.99)
	verify(e.p==start and g.bullets.is_empty() and e.stun>0,"stun blocks movement and fire")
	g.foes_tick(0.02)
	verify(e.stun==0,"stun expiry")
	var side=dummy(Vector2(146,63))
	var far=dummy(Vector2(321,0))
	var inside=dummy(Vector2(230,0))
	for pos in [Vector2(66,0),Vector2(100,50),Vector2(-75,0)]:
		g.projectile(g.player+pos,Vector2.RIGHT,50,1,false,g.RED)
	g.projectile(g.player+Vector2(66,0),Vector2.RIGHT,50,1,true,g.MINT)
	g.cast(1)
	verify(inside.hp==9919 and side.hp==10000 and far.hp==10000,"blade rectangular damage")
	verify(g.bullets.size()==3 and g.bullets.back().ally and g.skill_cd[1]==20,"blade selective clear")
	before=e.hp
	g.cast(2)
	for i in 60:g.special_tick(1.0/60)
	verify(is_equal_approx(before-e.hp,27*(0.75*9+2)) and g.ult_count==0 and g.skill_cd[2]==30,"ten strikes")
	verify(g.skill_cd==[10.0,20.0,30.0],"three independent Chen cooldowns")

	reset(1)
	e=dummy(Vector2.RIGHT*80)
	g.cast(0)
	for i in 5:g.attack()
	before=e.hp
	g.cast(0)
	verify(g.skill_cd[0]==10 and e.hp==before,"five hits do not bypass timer")
	g.state="pause"
	g._physics_process(2.0)
	verify(g.skill_cd[0]==10,"sheath paused")
	g.state="play"
	e.push=Vector2.ZERO
	e.stun=20.0
	for i in 599:g._physics_process(1.0/60)
	g.cast(0)
	verify(g.skill_cd[0]>0 and e.hp==before,"not ready one frame early")
	g._physics_process(1.0/60)
	verify(g.skill_cd[0]==0,"ready at 10 seconds")
	g.cast(0)
	verify(before-e.hp==54 and e.stun==3 and g.skill_cd[0]==10,"recast when timer expires")
	reset(1)
	dummy(Vector2.RIGHT*80)
	g.give(4)
	g.cast(0)
	verify(is_equal_approx(g.skill_cd[0],10.0/1.05),"sheath uses standard skill haste")

func kaltsit():
	reset(2)
	var e=dummy(Vector2.RIGHT*280)
	verify(g.mon.is_empty(),"no passive summon")
	g.hp-=1
	g.cast(0)
	verify(g.shield and g.hp==5 and g.skill_cd[0]==20,"healing & guard")
	verify(g.buffs[0]==10 and g.attack_rate()==1.2 and g.mon.is_empty(),"reinforce haste without summoning")
	g.hurt(15,true)
	verify(not g.shield and g.hp==5 and g.armor==4 and g.slow_time==0,"guard absorbs one")
	g.cast(1)
	verify(g.mon.hp==150 and g.mon_power()==15 and g.attack_rate()==1.5 and g.skill_cd[1]==25,"synergy and reinforce stack")
	g.mon_hurt(10)
	var saved=g.mon.hp
	g.tick_status(2)
	g.cast(2)
	verify(g.mon.hp==saved and saved<150 and g.mon_power()==51 and g.skill_cd[2]==35,"stack without healing")
	e.defense=100
	for i in 31:g.mon_tick(1.0/60)
	verify(e.hp==9949 and g.mon.p.distance_to(e.p)<70,"melee true damage")
	g.tick_status(8.01)
	g.mon_tick(0.01)
	verify(g.mon_power()==48 and g.attack_rate()==1.0 and not g.mon.is_empty(),"independent timers")
	g.tick_status(7)
	g.mon_tick(0.01)
	verify(g.mon.is_empty(),"summon expires")
	reset(2)
	g.cast(2)
	g.projectile(g.mon.p,Vector2.ZERO,0,9,false,g.RED)
	g.hazards_tick(0.01)
	verify(g.mon.hp<150 and g.hp==g.max_hp and g.bullets.is_empty(),"summon catches bullet")
	g.mon.immune=0
	g.mark_ground(g.mon.p,14,0.1,9)
	var previous=g.mon.hp
	g.hazards_tick(0.11)
	verify(g.mon.hp<previous,"summon receives area damage")
	g.mon.immune=0
	g.mon_hurt(400)
	verify(g.mon.is_empty(),"summon death")
	g.special_tick(0.5)
	verify(g.mon.is_empty(),"no auto revive")
	reset(2)
	g.cast(2)
	g.mon_hurt(8)
	saved=g.mon.hp
	g.cast(1)
	verify(g.mon.hp==saved and g.mon_power()==51,"reverse overlap")
	g.enter_room(g.cell,g.CENTER)
	verify(g.mon.hp==saved and g.mon.p.distance_to(g.player)<90,"room transition")
	g.state="pause"
	g._physics_process(2.0)
	verify(g.buffs[1]==10 and g.buffs[2]==15,"paused duration")
	for start in [75,137,150]:
		reset(2)
		g.cast(2)
		g.mon.hp=start
		g.cast(0)
		verify(g.mon.hp==mini(150,start+30) and g.shield,"heal only living Mon3tr up to 150")
		g.tick_status(10.0)
		verify(g.attack_rate()==1.0 and g.mon_power()==48 and g.shield,"haste expires independently of guard and meltdown")

func texas():
	reset(g.D.TEXAS)
	verify(g.max_hp==4 and g.max_armor==4 and g.hero[7]==27 and is_equal_approx(g.hero[8],0.26),"Texas base stats")
	var front=dummy(Vector2.RIGHT*78)
	for offset in [Vector2(68,0),Vector2(-68,0),Vector2(120,0)]:
		g.projectile(g.player+offset,Vector2.LEFT,180,5,false,g.RED)
	g.projectile(g.player+Vector2(62,0),Vector2.RIGHT,180,5,true,g.WHITE)
	g.attack()
	verify(front.hp==10000-27 and g.fx.any(func(f):return f.kind=="twin_slash" and f.color==g.texas.GOLD_EDGE),"physical golden basic slash")
	verify(g.bullets.size()==3 and g.bullets.back().ally and not g.bullets.any(func(b):return b.p==g.player+Vector2(68,0)),"basic slash clears front enemy bullets")

	# Skill 1: +70% ATK for 5s, 15s CD, 5s silence blocks both explosive slugs (including lethal one-shot) until silence expires.
	reset(g.D.TEXAS)
	var target_a=dummy(Vector2.RIGHT*78)
	g.cast(0)
	verify(g.skill_cd[0]==15 and g.buffs[0]==5.0 and is_equal_approx(g.attack_power(),27.0*1.7),"drizzle buff and cooldown")
	g.attack()
	verify(is_equal_approx(10000.0-target_a.hp,27.0*1.7) and target_a.silence==5.0,"silence applied on hit")
	for z in [1,3]:
		g.zone=z
		g.buffs[0]=5.0
		g.warnings.clear()
		g.spawn(g.player+Vector2.RIGHT*72,4,-1,4)
		var slug=g.enemies.back()
		slug.hp=10.0
		g.strike(slug,100.0,g.Damage.PHYSICAL)
		verify(slug.hp<=0 and g.warnings.is_empty(),"one-shot lethal silence blocks slug explosion in zone "+str(z))
		g.spawn(g.player+Vector2.RIGHT*72,4,-1,4)
		var slug2=g.enemies.back()
		slug2.defense=0
		slug2.hp=200.0
		g.strike(slug2,10.0,g.Damage.PHYSICAL)
		verify(slug2.silence==5.0,"non-lethal hit marks silence")
		g.buffs[0]=0.0
		g.foes_tick(5.01)
		verify(slug2.silence==0.0,"silence expires after 5s")
		g.strike(slug2,500.0,g.Damage.TRUE)
		verify(g.warnings.any(func(w):return w.get("type","")=="虫爆"),"slug explodes normally after silence expires in zone "+str(z))
		g.warnings.clear()

	# Skill 2: 4-body radius 200% Arts burst (single instance while lingering 1.5s), -30% Arts res for 10s, +50% ATK & Arts twin combo alternating red/blue & clearing bullets.
	reset(g.D.TEXAS)
	var inside_4=dummy(Vector2.RIGHT*(4.0*g.D.BODY-2.0))
	var outside_4=dummy(Vector2.LEFT*(4.0*g.D.BODY+4.0))
	inside_4.resistance=2.0
	var base_arts=g.damage_to(inside_4,40.0,g.Damage.ARTS)
	g.cast(1)
	verify(g.skill_cd[1]==20 and g.buffs[1]==10.0 and is_equal_approx(g.attack_power(),27.0*1.5),"storm cooldown and +50% ATK")
	verify(is_equal_approx(10000.0-inside_4.hp,27.0) and inside_4.arts_down==10.0 and outside_4.hp==10000.0,"4-body burst and arts_down debuff")
	var reduced_arts=g.damage_to(inside_4,40.0,g.Damage.ARTS)
	verify(is_equal_approx(reduced_arts,40.0/1.7) and reduced_arts>base_arts,"30% arts resistance reduction")
	var hp_after_cast=inside_4.hp
	var storm_fx=g.fx.filter(func(f):return f.kind=="storm")
	verify(storm_fx.size()==1 and is_equal_approx(storm_fx[0].life,1.5),"lingering 1.5s dual arc")
	g._physics_process(0.75)
	verify(inside_4.hp==hp_after_cast,"lingering arc deals no secondary damage")
	inside_4.p=g.player+Vector2.RIGHT*76
	inside_4.resistance=1.0
	outside_4.hp=0
	g.fx.clear()
	g.projectile(g.player+Vector2(66,0),Vector2.LEFT,120,4,false,g.RED)
	var hp_before_combo=inside_4.hp
	g.attack()
	verify(g.bullets.is_empty() and is_equal_approx(hp_before_combo-inside_4.hp,40.5) and g.fx.any(func(f):return f.kind=="twin_slash" and f.color==g.texas.RED_EDGE),"combo hit 1 arts red slash & bullet clear")
	g.fx.clear()
	g.projectile(g.player+Vector2(66,0),Vector2.LEFT,120,4,false,g.RED)
	g.special_tick(g.attack_time*0.51)
	verify(g.bullets.is_empty() and is_equal_approx(hp_before_combo-inside_4.hp,81.0) and g.fx.any(func(f):return f.kind=="twin_slash" and f.color==g.texas.BLUE_EDGE),"combo hit 2 arts blue slash & bullet clear")
	g.foes_tick(10.01)
	verify(inside_4.arts_down==0.0 and is_equal_approx(g.damage_to(inside_4,40.0,g.Damage.ARTS),40.0),"arts_down expires at 10s")

	# Skill 3: 5-body radius, 2 opening waves (165% Arts + 2s stun), then 8 follow-up waves over 8s (130% Arts + 0.2s stun) following player, 35s CD.
	reset(g.D.TEXAS)
	var near_a=dummy(Vector2.LEFT*(5.0*g.D.BODY-4.0))
	var far_b=dummy(Vector2.RIGHT*(5.0*g.D.BODY+160.0))
	g.cast(2)
	verify(g.skill_cd[2]==35 and g.buffs[2]==8.0,"sword rain cooldown and 8s follow duration")
	verify(is_equal_approx(10000.0-near_a.hp,27.0*1.65*2.0) and is_equal_approx(near_a.stun,2.0) and far_b.hp==10000.0,"two opening waves in 5-body radius")
	near_a.stun=0.0
	g.player+=Vector2.RIGHT*220.0
	var near_after_open=near_a.hp
	for sec in 8:
		g.tick_status(1.0)
	verify(g.buffs[2]==0.0 and is_equal_approx(10000.0-far_b.hp,27.0*1.30*8.0) and is_equal_approx(far_b.stun,0.2),"eight 130% follow-up waves track player position")
	verify(near_a.hp==near_after_open,"enemies left outside moved radius take no follow-up waves")
	var far_done=far_b.hp
	g.tick_status(2.0)
	verify(far_b.hp==far_done,"no extra waves after 8 seconds")

func patterns():
	for zone in 6:
		reset(0)
		var early=dummy(Vector2.RIGHT*225)
		var first_defense=early.defense
		g.depth=(zone+1)*g.D.FLOORS_PER_THEME
		g.zone=zone
		g.spawn(g.player+Vector2.RIGHT*224,1)
		verify(g.enemies.back().hp>40 and g.enemies.back().defense>first_defense,"scaling")
		for id in g.D.THEMES[zone][5]:
			g.bullets.clear()
			g.spawn(g.player+Vector2.RIGHT*300,1,id)
			var boss=g.enemies.back()
			g.boss_attack(boss)
			var count=g.bullets.size()
			verify(count>=[7,28,11,13,24,23,40][id],"boss pattern "+str(id))
			g.bullets.clear()
			boss.hp=boss.max*0.4
			boss.step=0
			g.boss_attack(boss)
			verify(g.bullets.size()>count,"enrage "+str(id))

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=950
	defense()
	amiya()
	chen()
	kaltsit()
	texas()
	patterns()
	print("Combat assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
