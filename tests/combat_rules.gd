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
	var needle_id=g.D.find_item("白垩色治疗针")
	g.give(needle_id)
	g.give(needle_id)
	verify(g.max_hp==5 and g.hp==4 and not g.roll_items(needle_id,needle_id,1).has(needle_id),"rare health cap")

func amiya():
	reset(0)
	var e=dummy(Vector2.RIGHT*115)
	dummy(Vector2.DOWN*250)
	g.cast(0)
	verify(g.skill_cd[0]==15 and g.attack_rate()==1.3,"chant")
	g.cast(1)
	verify(g.skill_cd[1]==15 and g.bullets[0].power==13.5 and g.bullets[0].v.x>0,"first orb")
	e.hp=0
	g.special_tick(0.11)
	verify(g.bullets[1].v.y>0,"retarget")
	for i in 60:g.special_tick(1.0/60)
	verify(g.bullets.size()==8 and g.bullets.all(func(b):return b.orb and b.kind==g.Damage.ARTS and b.power==13.5 and b.r==11),"eight orbs at 90%")
	g.cast(2)
	g.attack()
	verify(g.skill_cd[2]==30 and g.attack_power()==52.5 and g.bullets.back().kind==g.Damage.TRUE,"chimera +250%")
	verify(g.bullets.back().chimera and g.bullets.back().r==12 and not g.bullets[0].chimera,"150% scale at launch")
	g.tick_status(5.01)
	verify(g.attack_rate()==1.0 and g.attack_power()==52.5,"chant independent expiry")
	g.tick_status(5.0)
	verify(g.attack_power()==15 and g.spell_type()==g.Damage.ARTS,"chimera expiry")
	g.attack()
	verify(g.bullets.back().r==8 and not g.bullets.back().chimera,"basic size restored")
	reset(0)
	dummy(Vector2.RIGHT*220)
	g.cast(2)
	g.cast(1)
	for i in 60:g.special_tick(1.0/60)
	verify(g.bullets.size()==8 and g.bullets.all(func(b):return b.chimera and b.r==16.5 and b.power==47.25 and b.kind==g.Damage.TRUE),"burst also gains lightning")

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
	var fan_id=g.D.find_item("老蒲扇")
	g.give(fan_id)
	g.cast(0)
	verify(is_equal_approx(g.skill_cd[0],10.0/(1.0+g.stats[4])) and g.stats[4]>0,"sheath uses standard skill haste")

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
	verify(g.attack_power()==17 and g.mon.hp==150 and g.mon_power()==21.25 and is_equal_approx(g.attack_rate(),1.7) and g.skill_cd[1]==25,"synergy and reinforce stack")
	g.mon_hurt(10)
	var saved=g.mon.hp
	g.tick_status(2)
	g.cast(2)
	verify(g.mon.hp==saved and saved<150 and g.mon_power()==89.25 and g.skill_cd[2]==35,"stack without healing")
	e.defense=100
	for i in 31:g.mon_tick(1.0/60)
	verify(e.hp==9910.75 and g.mon.p.distance_to(e.p)<70,"melee true damage")
	g.tick_status(8.01)
	g.mon_tick(0.01)
	verify(g.mon_power()==85 and g.attack_rate()==1.0 and not g.mon.is_empty(),"independent timers")
	var old_cd=g.mon.cd
	g.mon_tick(0.05)
	verify(is_equal_approx(g.mon.cd,old_cd-0.05),"claws resume normal speed after synergy")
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
	verify(g.mon.hp==saved and g.mon_power()==89.25 and g.attack_rate()==1.5,"reverse overlap and shared +50 haste")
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
		verify(g.attack_rate()==1.0 and g.mon_power()==85 and g.shield,"haste expires independently of guard and meltdown")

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
	verify(storm_fx[0].size==208 and g.texas.hand==0,"storm starts with red blade at unchanged radius")
	var arrival=dummy(Vector2.LEFT*105)
	for i in 17:g._physics_process(1.0/60)
	verify(g.texas.hand==0 and g.motion.phase==1.0,"red stroke has finished before the blue return")
	g._physics_process(1.0/60)
	verify(g.texas.hand==1 and g.motion.phase==0,"blue return starts at 0.30 seconds")
	g._physics_process(0.45)
	verify(inside_4.hp==hp_after_cast and arrival.hp==10000 and arrival.arts_down==0,"second cut and trails cannot damage or debuff late arrivals")
	g.enemies.erase(arrival)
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
	verify(is_equal_approx(g.motion.duration,0.13),"blue return stroke uses the full half interval")
	verify(g.bullets.is_empty() and is_equal_approx(hp_before_combo-inside_4.hp,81.0) and g.fx.any(func(f):return f.kind=="twin_slash" and f.color==g.texas.BLUE_EDGE),"combo hit 2 arts blue slash & bullet clear")
	g.foes_tick(10.01)
	verify(inside_4.arts_down==0.0 and is_equal_approx(g.damage_to(inside_4,40.0,g.Damage.ARTS),40.0),"arts_down expires at 10s")

	reset(g.D.TEXAS)
	var edge=dummy(Vector2.LEFT*208.0)
	var beyond=dummy(Vector2.RIGHT*208.1)
	g.cast(1)
	verify(edge.hp==9946 and beyond.hp==10000 and beyond.arts_down==0,"storm includes exactly 208 pixels, excludes 208.1")
	g._physics_process(0.27)
	g.attack()
	g._physics_process(0.04)
	verify(g.texas.action=="slash" and g.texas.hand==0 and g.motion.phase>0,"blue return respects an intervening basic attack")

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

func dash_motion():
	for id in g.D.HEROES.size():
		reset(id)
		g.room.cleared=true
		g.facing=-1
		g.smooth_camera=false
		g.slow_time=1
		g.stats[3]=0.5
		g.stats[4]=0.75
		g.start_dash()
		verify(g.dash_time==0.11 and g.dash_cd==0.8 and g.player==g.CENTER,"dash ready, no teleport or haste")
		verify(g.fx.any(func(f):return f.kind=="dash_dust" and f.life==0.24) and g.fx.any(func(f):return f.kind=="dash_wind"),"dash visible even with camera motion off")
		g._physics_process(0.055)
		verify(g.player==g.CENTER+Vector2.LEFT*26 and g.dash_time>0,"halfway, facing fallback")
		g.state="pause"
		g._physics_process(2.0)
		verify(g.dash_time==0.055 and is_equal_approx(g.dash_cd,0.745),"pause holds dash")
		g.state="play"
		g._physics_process(0.055)
		verify(g.player==g.CENTER+Vector2.LEFT*52 and g.dash_time==0,"one body regardless of operator")
		g._physics_process(0.689)
		g.start_dash()
		verify(g.dash_time==0 and g.dash_cd>0 and g.fx.is_empty(),"cannot recast early and both trails expire")
		g._physics_process(0.001)
		g.start_dash()
		verify(g.dash_time>0 and g.dash_cd==0.8,"available at exactly 0.8 seconds")
	g.smooth_camera=true
	reset(0)
	g.room.cleared=true
	g.player=Vector2(g.FIELD.end.x-24,346)
	g.start_dash()
	g._physics_process(0.11)
	verify(g.player.x==g.FIELD.end.x-17,"right wall stops the dash")
	for offset in [Vector2(70,0),Vector2(27,40)]:
		reset(1)
		g.room.cleared=true
		var box=g.player+offset
		g.crates=[box]
		g.start_dash()
		g._physics_process(0.11)
		verify(g.crates==[box] and is_equal_approx(g.player.distance_to(box),41) and g.player.x<box.x,"swept crate contact stops on the near side")
	for lock in ["freeze_left","player_stun","boss_intro"]:
		reset(0)
		g.set(lock,0.2)
		g.start_dash()
		verify(g.dash_time==0 and g.dash_cd==0 and g.fx.is_empty(),"blocked without cost by "+lock)

func dash_hits():
	for hero in [1,g.D.TEXAS]:
		reset(hero)
		g.room.cleared=true
		g.projectile(g.player+Vector2.RIGHT*26,Vector2.UP,1,6,false,g.RED,5)
		g.start_dash()
		g.attack()
		g._physics_process(0.11)
		verify(g.bullets.size()==1 and g.bullets[0].life==6.0 and g.armor==g.max_armor,"swept crossing does not consume a shot while swinging")
	for guard in [false,true]:
		reset(2)
		g.shield=guard
		g.armor-=1
		g.armor_wait=1.45
		g.start_dash()
		var hp=g.hp
		var armor=g.armor
		var saved=[]
		for style in ["","arrow","ice","fire","javelin"]:
			var speed=1200 if style=="javelin" else 600
			g.projectile(g.player+Vector2.LEFT*30,Vector2.RIGHT,speed,18,false,g.RED,8)
			g.bullets.back().style=style
			saved.append(g.bullets.back().duplicate())
		g.hazards_tick(0.05)
		verify(g.bullets.size()==saved.size(),"dash does not absorb bullets or javelins")
		for i in g.bullets.size():
			var b=g.bullets[i]
			var prev=saved[i]
			verify(b.style==prev.style and b.v==prev.v and b.p.is_equal_approx(prev.p+prev.v*0.05) and b.life==prev.life,"intact crossing "+b.style)
		g.hazards_tick(0.05)
		verify(g.bullets.size()==saved.size(),"shots continue beyond player")
		for i in g.bullets.size():
			verify(g.bullets[i].p.is_equal_approx(saved[i].p+saved[i].v*0.1),"uninterrupted trajectory")
		g.chill_left=2.0
		for kind in ["C4","投枪","冰","火","破甲","高能源石虫","冰爆源石虫"]:
			var slug=kind.ends_with("源石虫")
			var type="虫爆" if slug else {"冰":"ice","火":"灼息"}.get(kind,kind)
			g.Leaders.mark(g,g.player,156,0.01,10,type,kind.begins_with("冰"))
			g.warnings.back().source=g.player-Vector2(80,0)
		g.mark_ground(g.player,115,0.01,10)
		g.hazards_tick(0.02)
		g.hazards_tick(0.01)
		verify(g.warnings.is_empty() and g.fx.any(func(f):return f.kind=="ice_blast") and g.fx.any(func(f):return f.kind=="detonate"),"hazards resolve without suppressing explosions")
		for boss in [-1,4,6]:
			g.enemies.clear()
			g.spawn(g.player,0,boss)
			g.foes_tick(0.01)
		verify(g.hp==hp and g.armor==armor and g.shield==guard and g.armor_wait==1.45,"no HP, armor, shield or recovery loss")
		verify(g.hurt_time==0 and g.flash==0 and g.freeze_left==0 and g.chill_left==2 and g.burn_left==0 and g.slow_time==0,"no hit feedback, freeze, slow or fire")
		verify(g.knockback==Vector2.ZERO and g.player_stun==0,"no knockback or stun from swept spear")
		g.enemies.clear()
		g.room.cleared=true
		g._physics_process(0.11)
		verify(g.dash_time==0 and g.shield==guard and g.hurt_time==0 and g.armor==armor,"protected through landing")
		g.hurt(10)
		verify(g.hurt_time>0 and not g.shield and g.armor==armor-(0 if guard else 1),"normal hit immediately after dash")
	reset(0)
	g.room.cleared=true
	g.start_dash()
	g.burn_left=3
	g.burn_tick=0.03
	g._physics_process(0.05)
	verify(g.armor==g.max_armor and g.burn_tick>1.9,"existing burn advances without damage during dash")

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

func relics_catalog_and_specials():
	verify(g.D.ITEMS.size()==846,"846 unique IS1-IS7 collectibles")
	verify(g.RELICS_ATLAS.get_width()==2460 and g.RELICS_ATLAS.get_height()==2378,"PRTS 846-icon atlas loaded")
	var tier_hist=[0,0,0,0,0]
	var max_hp_relics=[]
	var fractional=RegEx.create_from_string("[0-9]+[.][0-9]+")
	for id in g.D.ITEMS.size():
		var it=g.D.ITEMS[id]
		var t=g.D.item_tier(id)
		verify(t>=0 and t<5 and g.D.item_unique(id) and g.D.item_icon_cell(id)>=0 and g.D.item_icon_cell(id)<=14 and not str(it[0]).is_empty() and not str(it[1]).is_empty(),"valid unique item "+str(id))
		var whole=not fractional.search(it[1])
		for value in g.D.item_eff(id).values():
			if value is float and not is_equal_approx(value*100.0,roundf(value*100.0)):
				whole=false
		verify(whole,"integer effect values and description for "+it[0])
		tier_hist[t]+=1
		if int(g.D.item_eff(id).get("max_hp",0))>0:
			max_hp_relics.append(id)
	verify(g.D.ITEMS[1][1]=="攻击 +5%，技伤 +3%；移速 -4%" and g.D.item_eff(1)=={"atk":0.05,"skill_dmg":0.03,"spd":-0.04},"updated description matches preserved bonuses and reduced speed penalty")
	verify(tier_hist.min()>50,"all 5 tiers populated")
	verify(max_hp_relics.size()==3,"strictly 3 max_hp collectibles")
	for old_placeholder in ["猎隼徽章","加速齿轮","琥珀吊坠","风向标","怀表","磨损的甲片","无字手稿","旅人药匣","熔金王冠","永动轴心","不凋之花","时间棱镜","铁城之心","坠星之书","月光泉眼"]:
		verify(g.D.find_item(old_placeholder)==-1,"deleted initial placeholder "+old_placeholder)
	reset(0)
	var common_id=g.D.find_item("战壕沙袋")
	g.give(common_id)
	var after_once=g.stats.duplicate()
	g.give(common_id)
	verify(g.inventory.size()==1 and g.stats==after_once and not g.roll_items(common_id,common_id,1).has(common_id),"every collectible can only be obtained once")

	# 1. Death Revive: restore 38% HP and 38% Armor once, then expire.
	reset(0)
	var rev_id=g.D.find_item("《世间的美与丑》")
	verify(rev_id>=0,"found revive relic")
	g.give(rev_id)
	g.zone=5
	g.armor=0
	g.hp=2
	g.chill_left=4.0
	g.burn_left=4.0
	g.hurt(20)
	verify(is_equal_approx(g.hurt_time,1.0) and g.hp==ceili(g.max_hp*0.38) and g.armor==ceili(g.max_armor*0.38) and g.revive_charges_left()==0 and g.chill_left==0 and g.burn_left==0,"death revive restores 38% HP and armor")
	g.hurt_time=0.0
	g.armor=0
	g.hp=1
	g.hurt(20)
	verify(g.hp==0,"no second revive without extra charge")

	# 2. Shield Gate (湖中神盾): damage > current armor consumes only armor, 0 HP overflow.
	reset(0)
	var shield_id=g.D.find_item("湖中神盾")
	verify(shield_id>=0,"found shield gate relic")
	g.give(shield_id)
	g.zone=5
	g.armor=1
	g.hp=4
	g.hurt_time=0.0
	g.hurt(25)
	verify(g.armor==0 and g.hp==4,"shield gate blocks HP bleed when armor > 0")
	g.hurt_time=0.0
	g.hurt(25)
	verify(g.hp==1,"unarmored hit damages HP normally")

	# 3. Freeze & Slow Immunity (不灭的火炬): blocks chill, freeze, and frost pool slow.
	reset(0)
	var torch_id=g.D.find_item("不灭的火炬")
	verify(torch_id>=0,"found frost immune relic")
	g.chill_left=3.0
	g.slow_time=1.0
	g.give(torch_id)
	verify(g.chill_left==0 and g.slow_time==0,"pickup clears existing chill and slow")
	var base_spd=g.speed()
	g.hurt_time=0.0
	g.hurt(10,true,false)
	g.hurt_time=0.0
	g.hurt(10,true,false)
	g.add_effect("frost",g.player,g.Leaders.ICE,90,2.0)
	g.hazards_tick(0.05)
	verify(g.chill_left==0 and g.freeze_left==0 and g.slow_time==0 and is_equal_approx(g.speed(),base_spd),"immune to chill, freeze and frost slow")

	# 4. Fire Immunity & Explosion Reduction (古旧的蒸汽甲胄).
	reset(1)
	var armor_id=g.D.find_item("古旧的蒸汽甲胄")
	verify(armor_id>=0,"found fire & blast ward relic")
	g.burn_left=4.0
	g.give(armor_id)
	verify(g.burn_left==0,"pickup clears burn")
	g.zone=5
	var full_ar=g.armor
	var full_hp=g.hp
	g.hurt_time=0.0
	g.projectile(g.player+Vector2.RIGHT*4,Vector2.LEFT,180,15,false,g.Leaders.FLAME)
	g.bullets.back().style="fire"
	g.hazards_tick(0.03)
	g.Leaders.mark(g,g.player,80,0.01,15,"灼息")
	g.hazards_tick(0.02)
	verify(g.armor==full_ar and g.hp==full_hp and g.burn_left==0,"completely immune to fireball and fire breath")
	g.hurt_time=0.0
	g.Leaders.mark(g,g.player,80,0.01,18,"C4")
	g.warnings.back().offset=Vector2.ZERO
	g.hazards_tick(0.02)
	verify(full_ar-g.armor==2 and g.hp==full_hp,"3-point C4 explosion reduced to 2 points")

	# 5. Coin scaling (金酒之杯 & 兵锋) with defensive trade-off.
	reset(1)
	var base_atk=g.attack_power()
	var base_rate=g.attack_rate()
	var base_areg=g.armor_regen_scale()
	g.coins=50
	g.give(g.D.find_item("金酒之杯"))
	g.give(g.D.find_item("兵锋"))
	verify(is_equal_approx(g.attack_rate(),base_rate+0.3) and is_equal_approx(g.attack_power(),base_atk*1.1) and is_equal_approx(g.armor_regen_scale(),base_areg-0.27),"coin-scaling relics boost ATK/ASPD with armor regen trade-off")

	reset(0)
	g.give(g.D.find_item("浅海轻唱"))
	verify(is_equal_approx(g.rstats.discount,-0.13),"shop surcharge falls from 15% to 13%")
	g.give(g.D.find_item("指中狼"))
	verify(is_equal_approx(g.skill_dmg_scale(),0.70) and is_equal_approx(g.haste_scale(),0.93),"both penalties on one item are rounded separately")
	reset(0)
	g.coins=90
	g.give(g.D.find_item("追忆仪"))
	verify(g.coins==13 and g.rstats.room_gold==-1,"85% coin loss rounds 76.5 up to 77 and keeps flat penalty")
	g.rebuild_relics()
	verify(g.coins==13,"rebuilding inventory does not charge coins again")

	# 6. Per-tier negative buff coverage and safety floors (HP >= 1, Armor >= 0, Speed/ASPD/CD floors).
	var drawback_tiers=[0,0,0,0,0]
	for id in g.D.ITEMS.size():
		var eff:Dictionary=g.D.item_eff(id)
		var has_neg=eff.get("hp_cost",0)>0 or eff.get("coin_loss",0)>0
		for v in eff.values():
			if (v is int or v is float) and v<0:
				has_neg=true
				break
		if has_neg:drawback_tiers[g.D.item_tier(id)]+=1
	verify(drawback_tiers.min()>=10,"all 5 quality tiers include calibrated trade-off relics")

	reset(0)
	var ami_base_ar=g.max_armor
	g.give(g.D.find_item("王命凡形"))
	verify(g.max_hp==2 and g.hp==2 and g.max_armor==ami_base_ar+3,"王命凡形 trades -2 max HP for +3 max armor")
	g.give(g.D.find_item("国王的铠甲"))
	g.give(g.D.find_item("诸王的冠冕"))
	verify(g.max_hp==1 and g.hp==1,"stacking -max_hp relics clamps max_hp and hp safely at 1")

	reset(3)
	g.give(g.D.find_item("折戟-破釜沉舟"))
	g.give(g.D.find_item("酒神的印记（重铸）"))
	g.give(g.D.find_item("诸王的冠冕"))
	verify(g.max_armor==0 and g.armor==0 and g.attack_power()>45.0,"stacking -armor_cap relics clamps max_armor safely at 0 while boosting offense")

	reset(1)
	verify(g.signed_pct(0.26)=="+26%" and g.signed_pct(-0.10)=="-10%","show percentage bonuses and penalties as signed integers")
	var chen_atk=g.attack_power()
	var chen_rate=g.attack_rate()
	var chen_spd=g.speed()
	g.give(g.D.find_item("发泡胶"))
	g.give(g.D.find_item("Blaze的电锯"))
	verify(is_equal_approx(g.attack_power(),chen_atk*1.26) and is_equal_approx(g.attack_rate(),chen_rate-0.20) and is_equal_approx(g.speed(),chen_spd*0.91),"round penalties per relic, preserving attack bonus")

	reset(2)
	g.give(g.D.find_item("祭日之契"))
	g.start_dash()
	verify(is_equal_approx(g.dash_cd,g.DASH_COOLDOWN/0.76),"negative dash_haste extends dash cooldown safely")

	reset(0)
	var dummy_foe=dummy(Vector2.RIGHT*180)
	dummy_foe.defense=0
	dummy_foe.resistance=1.0
	var base_phys=g.damage_to(dummy_foe,100.0,g.Damage.PHYSICAL)
	var base_arts=g.damage_to(dummy_foe,100.0,g.Damage.ARTS)
	g.give(g.D.find_item("Logos的骨笔"))
	verify(is_equal_approx(g.damage_to(dummy_foe,100.0,g.Damage.ARTS),base_arts*1.27) and is_equal_approx(g.damage_to(dummy_foe,100.0,g.Damage.PHYSICAL),base_phys*0.86),"Logos的骨笔 boosts Arts damage while penalizing Physical damage")

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=950
	defense()
	amiya()
	chen()
	kaltsit()
	texas()
	dash_motion()
	dash_hits()
	patterns()
	relics_catalog_and_specials()
	print("Combat assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
