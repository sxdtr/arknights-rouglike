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
	verify(g.skill_cd[1]==15 and g.bullets[0].power==7.5 and g.bullets[0].v.x>0,"first orb")
	e.hp=0
	g.special_tick(0.11)
	verify(g.bullets[1].v.y>0,"retarget")
	for i in 60:g.special_tick(1.0/60)
	verify(g.bullets.size()==8 and g.bullets.all(func(b):return b.orb and b.kind==g.Damage.ARTS),"eight orbs")
	g.cast(2)
	g.attack()
	verify(g.skill_cd[2]==60 and g.attack_power()==30 and g.bullets.back().kind==g.Damage.TRUE,"chimera")
	g.tick_status(5.01)
	verify(g.attack_rate()==1.0 and g.attack_power()==30,"chant independent expiry")
	g.tick_status(5.0)
	verify(g.attack_power()==15 and g.spell_type()==g.Damage.ARTS,"chimera expiry")

func chen():
	reset(1)
	var e=dummy(Vector2.RIGHT*85)
	for n in 4:g.attack()
	g.cast(0)
	verify(g.sheath_hits==4 and e.stun==0,"need 5 hits")
	for n in 6:g.attack()
	verify(g.sheath_hits==5,"charge capped")
	var before=e.hp
	g.cast(0)
	g.cast(0)
	verify(before-e.hp==54 and g.sheath_hits==0 and e.stun==3,"sheath hit")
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
	verify(g.sheath_hits==0,"skills cannot charge sheath")

func kaltsit():
	reset(2)
	var e=dummy(Vector2.RIGHT*280)
	verify(g.mon.is_empty(),"no passive summon")
	g.hp-=1
	g.cast(0)
	verify(g.shield and g.hp==5 and g.skill_cd[0]==20,"healing & guard")
	g.hurt(15,true)
	verify(not g.shield and g.hp==5 and g.armor==4 and g.slow_time==0,"guard absorbs one")
	g.cast(1)
	verify(g.mon.hp==50 and g.mon_power()==15 and g.attack_rate()==1.3 and g.skill_cd[1]==25,"synergy")
	g.mon_hurt(10)
	var saved=g.mon.hp
	g.tick_status(2)
	g.cast(2)
	verify(g.mon.hp==saved and saved<50 and g.mon_power()==33 and g.skill_cd[2]==45,"stack without healing")
	e.defense=100
	for i in 31:g.mon_tick(1.0/60)
	verify(e.hp==9967 and g.mon.p.distance_to(e.p)<70,"melee true damage")
	g.tick_status(8.01)
	g.mon_tick(0.01)
	verify(g.mon_power()==30 and g.attack_rate()==1.0 and not g.mon.is_empty(),"independent timers")
	g.tick_status(7)
	g.mon_tick(0.01)
	verify(g.mon.is_empty(),"summon expires")
	reset(2)
	g.cast(2)
	g.projectile(g.mon.p,Vector2.ZERO,0,9,false,g.RED)
	g.hazards_tick(0.01)
	verify(g.mon.hp<50 and g.hp==g.max_hp and g.bullets.is_empty(),"summon catches bullet")
	g.mon.immune=0
	g.mark_ground(g.mon.p,14,0.1,9)
	var previous=g.mon.hp
	g.hazards_tick(0.11)
	verify(g.mon.hp<previous,"summon receives area damage")
	g.mon.immune=0
	g.mon_hurt(200)
	verify(g.mon.is_empty(),"summon death")
	g.special_tick(0.5)
	verify(g.mon.is_empty(),"no auto revive")
	reset(2)
	g.cast(2)
	g.mon_hurt(8)
	saved=g.mon.hp
	g.cast(1)
	verify(g.mon.hp==saved and g.mon_power()==33,"reverse overlap")
	g.enter_room(g.cell,g.CENTER)
	verify(g.mon.hp==saved and g.mon.p.distance_to(g.player)<90,"room transition")
	g.state="pause"
	g._physics_process(2.0)
	verify(g.buffs[1]==10 and g.buffs[2]==15,"paused duration")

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
	patterns()
	print("Combat assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
