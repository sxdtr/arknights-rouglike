extends SceneTree
var g
var failures=0
var checks=0
var power=0.0

func _initialize():
	call_deferred("go")

func verify(condition,note):
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL ",note)

func reset(i):
	g.start_run(i)
	power=float(g.D.HEROES[i][7])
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

func roster_stats():
	# Lock the balance sheet separately from damage and multiplier checks.
	var profiles=[
		["amiya",4,5,28,0.24,1.30],
		["chen",6,7,27,0.33,1.00],
		["kaltsit",5,7,22,0.30,1.15],
		["texas",5,6,26,0.31,0.95],
		["exusiai",4,5,23,0.29,1.05],
		["hoshiguma",7,8,30,0.46,1.05],
		["swire",5,5,44,0.24,1.35],
		["lin",4,6,53,0.40,1.30],
		["nian",7,7,34,0.45,1.00],
		["dusk",4,5,45,0.55,1.30],
		["ling",5,6,29,0.35,1.20],
		["chongyue",5,6,24,0.24,1.00],
		["shu",7,6,50,0.30,1.30],
		["yu",5,7,44,0.36,1.30],
		["wang",3,4,37,0.30,1.10],
		["lappland",4,6,35,0.30,1.30],
		["vulpisfoglia",5,5,38,0.26,0.90],
		["penance",5,6,54,0.43,1.20],
		["vigil",4,5,30,0.28,1.25],
		["bellone",4,5,33,0.21,0.90],
		["suzuran",4,5,40,0.26,1.30],
		["angelina",4,5,40,0.28,1.30],
		["saga",6,6,43,0.32,1.05],
		["haruka",4,5,29,0.32,1.20],
		["mizuki",5,5,48,0.56,1.10],
		["talulah",6,6,39,0.36,1.10],
		["toska",5,5,32,0.34,1.20],
		["hellagur",7,4,41,0.34,1.05],
		["dominion",5,5,51,0.54,1.10],
		["viy",5,5,58,0.44,1.30],
		["zima",6,6,35,0.50,1.12],
		["rosa",5,5,68,0.48,1.30],
		["lodestar",5,5,39,0.38,1.25],
		["irene",6,6,30,0.42,1.05],
		["lumen",5,5,40,0.34,1.25],
		["thorns",6,6,42,0.36,1.10],
		["mlynar",6,6,42,0.52,1.1],
		["nearl",6,5,44,0.48,1.05],
		["blemishine",6,8,36,0.46,1.14],
		["flametail",6,5,35,0.34,1.06],
		["fartooth",5,5,73,0.61,1.3]
	]
	verify(profiles.size()==g.D.HEROES.size() and profiles.size()==g.D.ARMOR.size() and profiles.size()==g.D.HIT_GRACE.size(),"one profile per operator")
	for i in profiles.size():
		var p=profiles[i]
		reset(i)
		var note=" "+p[0]
		dummy(Vector2(244,0)).stun=10.0
		verify(g.hero[4]==p[0] and g.max_hp==p[1] and g.hp==p[1] and g.max_armor==p[2] and g.armor==p[2],"starting defenses"+note)
		verify(is_equal_approx(g.attack_power(),p[3]*{g.D.ROSA:1.08,g.D.LODESTAR:1.10,g.D.MLYNAR:1.10}.get(i,1.0)) and is_equal_approx(g.hero[8],p[4]),"base attack and interval"+note)
		g.attack()
		verify(is_equal_approx(g.attack_time,p[4]/{g.D.VIY:1.15,g.D.LODESTAR:1.10,g.D.IRENE:1.18}.get(i,1.0)),"actual basic timer"+note)
		g.shield=true
		g.hurt(1)
		verify(not g.shield and is_equal_approx(g.hurt_time,p[5]) and g.armor==p[2],"guard starts protection"+note)
		g.shield=true
		g._physics_process(p[5]-0.001)
		g.hurt(1)
		verify(g.shield and g.hurt_time>0,"last protected instant"+note)
		g._physics_process(0.002)
		g.hurt(1)
		verify(not g.shield and is_equal_approx(g.hurt_time,p[5]),"protection expires"+note)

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
	verify(g.armor==g.max_armor-1 and g.hp==g.max_hp,"armor first")
	g.tick_status(2.9)
	verify(g.armor==g.max_armor-1,"recovery delay")
	g.tick_status(0.11)
	verify(g.armor==g.max_armor,"armor regeneration")
	g.zone=2
	g.armor=1
	g.hurt_time=0
	g.hurt(15)
	verify(g.hp==g.max_hp-1 and g.armor==0,"overflow")
	var needle_id=g.D.find_item("白垩色治疗针")
	g.give(needle_id)
	g.give(needle_id)
	verify(g.max_hp==g.hero[6]+1 and g.hp==g.hero[6] and not g.roll_items(needle_id,needle_id,1).has(needle_id),"rare health cap")

func amiya():
	reset(0)
	var e=dummy(Vector2.RIGHT*115)
	dummy(Vector2.DOWN*250)
	g.cast(0)
	verify(g.skill_cd[0]==15 and g.attack_rate()==1.3,"chant")
	g.cast(1)
	verify(g.skill_cd[1]==20 and g.buffs[1]==10 and is_equal_approx(g.bullets[0].power,power*0.8) and g.bullets[0].v.x>0,"first orb")
	e.hp=0
	g.tick_status(0.11)
	verify(g.bullets[1].v.y>0,"retarget")
	for i in 48:g.tick_status(1.0/60)
	verify(g.bullets.size()==8 and g.bullets.all(func(b):return b.orb and b.kind==g.Damage.ARTS and is_equal_approx(b.power,power*0.8) and b.r==11),"eight orbs at 80% while chant is active")
	g.cast(2)
	g.attack()
	verify(g.bullets.size()==8 and g.attack_time==0,"Chimera does not bypass Spirit Burst's basic attack lock")
	g.tick_status(5.01)
	verify(g.attack_rate()==1.0 and g.attack_power()==power*3.5,"chant independent expiry")
	g.tick_status(4.08)
	g.attack()
	verify(g.skill_cd[2]==30 and g.attack_power()==power*3.5 and g.bullets.back().kind==g.Damage.TRUE,"chimera +250%")
	verify(g.bullets.back().chimera and g.bullets.back().r==12 and not g.bullets[0].chimera,"150% scale at launch")
	g.tick_status(0.92)
	verify(g.attack_power()==power and g.spell_type()==g.Damage.ARTS,"chimera expiry")
	g.attack()
	verify(g.bullets.back().r==8 and not g.bullets.back().chimera,"basic size restored")
	reset(0)
	dummy(Vector2.RIGHT*220)
	g.cast(2)
	g.cast(1)
	for i in 59:g.tick_status(1.0/60)
	verify(g.bullets.size()==8 and g.bullets.all(func(b):return b.chimera and b.r==16.5 and is_equal_approx(b.power,power*3.5*0.8) and b.kind==g.Damage.TRUE),"burst also gains lightning")

func spirit_burst():
	reset(0)
	g.cast(1)
	verify(g.buffs[1]==0 and g.skill_cd[1]==0,"no target keeps burst ready")
	dummy(Vector2.RIGHT*300)
	g.cast(1)
	g.cast(1)
	for wave in 10:
		verify(g.bullets.size()==wave*8+1,"one volley starts at second "+str(wave))
		for i in 59:g.tick_status(1.0/60)
		g.attack()
		verify(g.bullets.size()==(wave+1)*8 and g.skill_cd[1]==20,"eight per second with frozen cooldown")
		g.tick_status(1.0/60)
	verify(g.bullets.size()==80,"no eleventh volley at t=10")
	verify(g.buffs[1]==0 and is_equal_approx(g.skill_cd[1],20.0),"full cooldown at the end of the tenth second")
	g.tick_status(19.99)
	g.cast(1)
	verify(g.bullets.size()==80 and g.skill_cd[1]>0,"cooldown blocks recast until t=30")
	g.tick_status(0.01)
	g.cast(1)
	verify(g.bullets.size()==81 and g.buffs[1]==10,"ready again at t=30")
	g.attack()
	verify(g.bullets.size()==81 and g.attack_time==0,"basic attacks suppressed throughout Spirit Burst")
	g.bullets.clear()
	g.tick_status(2.22)
	verify(g.bullets.size()==18,"long step finishes first volley, adds second and three more shots")
	g.enemies.clear()
	g.tick_status(1.77)
	verify(g.bullets.size()==18,"no stray shots in an empty room")
	dummy(Vector2.UP*200)
	g.tick_status(0.01)
	verify(g.bullets.size()==19 and g.bullets.back().v.y<0,"resume at next scheduled shot without backfill")

func chen():
	reset(1)
	g.cast(0)
	verify(g.skill_cd[0]==0,"no target keeps sheath ready")
	var e=dummy(Vector2.RIGHT*85)
	var before=e.hp
	g.cast(0)
	verify(before-e.hp==power*2 and g.skill_cd[0]==10 and e.stun==2,"sheath ready without attacks, double damage and stun")
	g.cast(0)
	verify(before-e.hp==power*2 and g.skill_cd[0]==10,"no second use during cooldown")
	var start=e.p
	g.foes_tick(1.99)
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
	verify(inside.max-inside.hp==power*(3+3) and side.hp==10000 and far.hp==10000,"blade rectangular damage, 300% physical and 300% Arts")
	verify(inside.stun==2.0 and e.stun==2.0 and side.stun==0.0 and far.stun==0.0,"blade stuns hit enemies for two seconds")
	verify(g.bullets.size()==3 and g.bullets.back().ally and g.skill_cd[1]==20,"blade selective clear")
	g.foes_tick(2.01)
	verify(inside.stun==0.0 and e.stun==0.0,"blade stun expiry")
	before=e.hp
	g.cast(2)
	for i in 9:
		g.special_tick(0.095)
		verify(is_equal_approx(before-e.hp,power*1.5*(i+1)) and e.stun==0,"150% physical and no stun on cut "+str(i+1))
	g.special_tick(0.095)
	verify(is_equal_approx(before-e.hp,power*(9*1.5+2+2)) and g.ult_count==0 and g.skill_cd[2]==30,"ten cuts including 200% physical and 200% Arts finisher")
	verify(e.stun==2.0 and inside.stun==0.0,"only the finisher target is stunned for two seconds")
	verify(g.skill_cd==[10.0,20.0,30.0],"three independent Chen cooldowns")

	reset(1)
	e=dummy(Vector2.RIGHT*120)
	e.defense=10
	e.resistance=2.0
	before=e.hp
	g.cast(1)
	verify(is_equal_approx(before-e.hp,(power*3.0-10)+power*3.0/2.0) and e.stun==2.0,"blade checks physical defense and Arts resistance separately")
	g.foes_tick(2.01)
	before=e.hp
	g.cast(2)
	for i in 9:g.special_tick(0.095)
	verify(is_equal_approx(before-e.hp,9*(power*1.5-10)) and e.stun==0,"first nine cuts are physical only")
	before=e.hp
	g.special_tick(0.095)
	verify(is_equal_approx(before-e.hp,(power*2.0-10)+power*2.0/2.0) and e.stun==2.0,"split finisher damage and stun")
	start=e.p
	g.foes_tick(1.99)
	verify(e.p==start and e.stun>0,"finisher holds target for two seconds")
	g.foes_tick(0.01)
	verify(e.stun==0,"finisher stun expires")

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
	verify(before-e.hp==power*2 and e.stun==2 and g.skill_cd[0]==10,"recast when timer expires")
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
	verify(g.shield and g.hp==g.max_hp and g.skill_cd[0]==20,"healing & guard")
	verify(g.buffs[0]==10 and g.attack_rate()==1.2 and g.mon.is_empty(),"reinforce haste without summoning")
	g.hurt(15,true)
	verify(not g.shield and g.hp==g.max_hp and g.armor==g.max_armor and g.slow_time==0,"guard absorbs one")
	g.cast(1)
	verify(g.attack_power()==power and g.mon.hp==150 and g.mon_power()==power*1.25 and is_equal_approx(g.attack_rate(),1.7) and g.skill_cd[1]==25,"synergy and reinforce stack")
	g.mon_hurt(10)
	var saved=g.mon.hp
	g.tick_status(2)
	g.cast(2)
	verify(g.mon.hp==saved and saved<150 and g.mon_power()==power*4.75 and g.skill_cd[2]==35,"stack without healing")
	e.defense=100
	for i in 31:g.mon_tick(1.0/60)
	verify(e.max-e.hp==power*4.75 and g.mon.p.distance_to(e.p)<70,"melee true damage")
	g.tick_status(8.01)
	g.mon_tick(0.01)
	verify(g.mon_power()==power*4.5 and g.attack_rate()==1.0 and not g.mon.is_empty(),"independent timers")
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
	verify(g.mon.hp==saved and g.mon_power()==power*4.75 and g.attack_rate()==1.5,"reverse overlap and shared +50 haste")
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
		verify(g.attack_rate()==1.0 and g.mon_power()==power*4.5 and g.shield,"haste expires independently of guard and meltdown")

func texas():
	reset(g.D.TEXAS)
	verify(g.selected==g.D.TEXAS and g.attack_power()==power,"Texas base stats")
	var front=dummy(Vector2.RIGHT*78)
	for offset in [Vector2(68,0),Vector2(-68,0),Vector2(120,0)]:
		g.projectile(g.player+offset,Vector2.LEFT,180,5,false,g.RED)
	g.projectile(g.player+Vector2(62,0),Vector2.RIGHT,180,5,true,g.WHITE)
	g.attack()
	verify(front.max-front.hp==power and g.fx.any(func(f):return f.kind=="twin_slash" and f.color==g.texas.GOLD_EDGE),"physical golden basic slash")
	verify(g.bullets.size()==3 and g.bullets.back().ally and not g.bullets.any(func(b):return b.p==g.player+Vector2(68,0)),"basic slash clears front enemy bullets")

	# Skill 1: +70% ATK for 5s, 15s CD, 5s silence blocks both explosive slugs (including lethal one-shot) until silence expires.
	reset(g.D.TEXAS)
	var target_a=dummy(Vector2.RIGHT*78)
	g.cast(0)
	verify(g.skill_cd[0]==15 and g.buffs[0]==5.0 and is_equal_approx(g.attack_power(),power*1.7),"drizzle buff and cooldown")
	g.attack()
	verify(is_equal_approx(10000.0-target_a.hp,power*1.7) and target_a.silence==5.0,"silence applied on hit")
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

	# Skill 2: 3-body radius two 100% Arts strikes 0.30s apart, no lingering damage, -30% Arts res for 10s, +50% ATK & Arts twin combo alternating red/blue & clearing bullets.
	reset(g.D.TEXAS)
	var inside_3=dummy(Vector2.RIGHT*(3.0*g.D.BODY-2.0))
	var outside_3=dummy(Vector2.LEFT*(3.0*g.D.BODY+4.0))
	inside_3.resistance=2.0
	inside_3.stun=0.9
	outside_3.stun=0.9
	var base_arts=g.damage_to(inside_3,40.0,g.Damage.ARTS)
	g.cast(1)
	verify(g.skill_cd[1]==20 and g.buffs[1]==10.0 and is_equal_approx(g.attack_power(),power*1.5),"storm cooldown and +50% ATK")
	verify(is_equal_approx(10000.0-inside_3.hp,power/2.0) and inside_3.arts_down==10.0 and outside_3.hp==10000.0,"3-body burst and arts_down debuff")
	var reduced_arts=g.damage_to(inside_3,40.0,g.Damage.ARTS)
	verify(is_equal_approx(reduced_arts,40.0/1.7) and reduced_arts>base_arts,"30% arts resistance reduction")
	var hp_after_cast=inside_3.hp
	var storm_fx=g.fx.filter(func(f):return f.kind=="storm")
	verify(storm_fx.size()==1 and is_equal_approx(storm_fx[0].life,1.5),"lingering 1.5s dual arc")
	verify(storm_fx[0].size==156 and g.texas.hand==0,"storm starts with red blade at 3-body radius")
	var arrival=dummy(Vector2.LEFT*105)
	arrival.stun=0.9
	for i in 17:g._physics_process(1.0/60)
	verify(inside_3.hp==hp_after_cast and arrival.hp==10000 and arrival.arts_down==0,"no blue hit before 0.3s")
	verify(g.texas.hand==0 and g.motion.phase==1.0,"red stroke has finished before the blue return")
	g._physics_process(1.0/60)
	verify(g.texas.hand==1 and g.motion.phase==0,"blue return starts at 0.30 seconds")
	verify(is_equal_approx(hp_after_cast-inside_3.hp,power/1.7) and arrival.hp==10000-power and arrival.arts_down>9.9,"blue hit uses original power against current resistance and hits new arrivals")
	var after_blue=inside_3.hp
	g._physics_process(0.45)
	verify(inside_3.hp==after_blue and arrival.hp==10000-power and outside_3.hp==10000,"neither residual arc deals damage")
	g.enemies.erase(arrival)
	inside_3.p=g.player+Vector2.RIGHT*76
	inside_3.resistance=1.0
	outside_3.hp=0
	g.fx.clear()
	g.projectile(g.player+Vector2(66,0),Vector2.LEFT,120,4,false,g.RED)
	var hp_before_combo=inside_3.hp
	g.attack()
	verify(g.bullets.is_empty() and is_equal_approx(hp_before_combo-inside_3.hp,power*1.5) and g.fx.any(func(f):return f.kind=="twin_slash" and f.color==g.texas.RED_EDGE),"combo hit 1 arts red slash & bullet clear")
	g.fx.clear()
	g.projectile(g.player+Vector2(66,0),Vector2.LEFT,120,4,false,g.RED)
	g.special_tick(g.attack_time*0.51)
	verify(is_equal_approx(g.motion.duration,g.hero[8]*0.5),"blue return stroke uses the full half interval")
	verify(g.bullets.is_empty() and is_equal_approx(hp_before_combo-inside_3.hp,power*3.0) and g.fx.any(func(f):return f.kind=="twin_slash" and f.color==g.texas.BLUE_EDGE),"combo hit 2 arts blue slash & bullet clear")
	g.foes_tick(10.01)
	verify(inside_3.arts_down==0.0 and is_equal_approx(g.damage_to(inside_3,40.0,g.Damage.ARTS),40.0),"arts_down expires at 10s")

	reset(g.D.TEXAS)
	var edge=dummy(Vector2.LEFT*156.0)
	var beyond=dummy(Vector2.RIGHT*156.1)
	g.cast(1)
	verify(edge.hp==10000-power and beyond.hp==10000 and beyond.arts_down==0,"storm includes exactly 156 pixels, excludes 156.1")
	edge.stun=1.0
	beyond.stun=1.0
	g._physics_process(0.27)
	g.attack()
	g._physics_process(0.04)
	verify(g.texas.action=="slash" and g.texas.hand==0 and g.motion.phase>0,"blue return respects an intervening basic attack")

	verify(edge.hp==10000-2*power and beyond.hp==10000,"exactly two 100% hits on the edge even while attacking")

	reset(g.D.TEXAS)
	var departed=dummy(Vector2.LEFT*110)
	var stationary=dummy(Vector2.RIGHT*110)
	g.cast(1)
	departed.p=g.player+Vector2.LEFT*170
	g.player+=Vector2.LEFT*90
	g._physics_process(0.37)
	verify(departed.hp==10000-power and stationary.hp==10000-2*power,"late step resolves blue hit at the original arc, not on the moving player")

	# Skill 3: 4-body radius, 2 opening waves (165% Arts + 2s stun), then 8 follow-up waves over 8s (130% Arts + 0.2s stun) following player, 35s CD.
	reset(g.D.TEXAS)
	var near_a=dummy(Vector2.LEFT*208.0)
	var far_b=dummy(Vector2.RIGHT*208.1)
	g.cast(2)
	verify(g.fx.back().size==208 and g.skill_cd[2]==35 and g.buffs[2]==8.0,"sword rain cooldown and 8s follow duration")
	verify(is_equal_approx(10000.0-near_a.hp,power*1.65*2.0) and is_equal_approx(near_a.stun,2.0) and far_b.hp==10000.0,"two opening waves in 4-body radius")
	near_a.stun=0.0
	g.player+=Vector2.RIGHT*220.0
	var near_after_open=near_a.hp
	for sec in 8:
		g.tick_status(1.0)
	verify(g.buffs[2]==0.0 and is_equal_approx(10000.0-far_b.hp,power*1.30*8.0) and is_equal_approx(far_b.stun,0.2),"eight 130% follow-up waves track player position")
	verify(near_a.hp==near_after_open,"enemies left outside moved radius take no follow-up waves")
	var far_done=far_b.hp
	g.tick_status(2.0)
	verify(far_b.hp==far_done,"no extra waves after 8 seconds")

func exusiai():
	reset(g.D.EXUSIAI)
	verify(g.selected==g.D.EXUSIAI and g.attack_power()==power,"Exusiai base stats")
	var far=dummy(Vector2.RIGHT*292)
	var near=dummy(Vector2.RIGHT*129)
	g.attack()
	var shot=g.bullets.front()
	verify(shot.ally and shot.kind==g.Damage.PHYSICAL and shot.power==power and shot.v.length()>1500,"fast physical basic shot")
	g.hazards_tick(0.55)
	verify(near.max-near.hp==power and far.hp==10000 and g.bullets.is_empty(),"sweep hits closest before wall even on long steps")
	verify(g.fx.any(func(e):return e.kind=="ex_hit"),"golden impact")
	g.crates=[g.player+Vector2.RIGHT*64]
	g.attack()
	g.hazards_tick(0.35)
	verify(g.crates.is_empty() and near.max-near.hp==power and far.hp==10000,"crate intercepts tracer")
	g.cast(0)
	g.cast(0)
	verify(g.skill_cd[0]==8 and g.bullets.size()==1,"U immediate first shot and no recast")
	near.p=g.player+Vector2.UP*70
	g.special_tick(0.04)
	g.special_tick(0.04)
	verify(g.bullets.size()==3 and g.bullets.all(func(b):return b.v.x>0 and b.v.y==0 and is_equal_approx(b.power,power*1.45)),"3 x 145% locked to initial aim")
	g.hazards_tick(0.25)
	verify(is_equal_approx(10000-far.hp,power*1.45*3),"all three hit")
	for slot in [1,2]:
		reset(g.D.EXUSIAI)
		var foe=dummy(Vector2.RIGHT*230)
		g.cast(slot)
		g.attack()
		g.special_tick(0.20)
		var count=4 if slot==1 else 5
		var raw=power*(1.0 if slot==1 else 1.1)
		verify(g.bullets.size()==count and g.bullets.all(func(b):return is_equal_approx(b.power,raw)),"mode volley count and damage")
		verify(is_equal_approx(g.attack_rate(),1.0 if slot==1 else 1.2),"mode attack speed")
		g.hazards_tick(0.36)
		verify(is_equal_approx(10000-foe.hp,count*raw),"mode damage total")
		g.tick_status(10.0)
		verify(g.buffs[slot]==0 and g.skill_cd[slot]==(20 if slot==1 else 25) and g.attack_rate()==1 and g.attack_power()==power,"10s duration and independent full cooldown")
		g.attack()
		verify(g.bullets.size()==1,"single shot restored")
	reset(g.D.EXUSIAI)
	dummy(Vector2.RIGHT*440)
	g.cast(0)
	for i in 8:g._physics_process(1.0/60)
	for i in [1,2]:
		verify(is_equal_approx(g.bullets[i-1].p.distance_to(g.bullets[i].p),62.4),"even tracer spacing at 60 Hz")
	reset(g.D.EXUSIAI)
	g.cast(1)
	g.tick_status(2.0)
	g.cast(2)
	g.tick_status(0.5)
	verify(g.buffs[1]==0 and g.buffs[2]==9.5 and g.skill_cd[1]==19.5 and g.skill_cd[2]==25,"mode replacement releases the old cooldown only")
	g.cast(0)
	g.attack()
	g.end_sequence()
	g.special_tick(0.4)
	verify(g.bullets.size()==2 and g.exusiai.volleys.is_empty(),"interrupt both queued volleys")

func duration_cooldowns():
	for pair in [[0,0],[0,1],[0,2],[2,0],[2,1],[2,2],[g.D.TEXAS,0],[g.D.TEXAS,1],[g.D.TEXAS,2],[g.D.EXUSIAI,1],[g.D.EXUSIAI,2]]:
		reset(pair[0])
		var slot=pair[1]
		var foe=dummy(Vector2.RIGHT*350)
		g.cast(slot)
		var span=g.buffs[slot]
		var cd=g.skill_cd[slot]
		g.tick_status(span-0.25)
		g.rstats.kill_haste=2.0
		g.strike(foe,50000)
		verify(span>0 and g.buffs[slot]==0.25 and g.skill_cd[slot]==cd,"hold cooldown including kill haste "+str(pair))
		g.tick_status(0.5)
		verify(g.buffs[slot]==0 and g.skill_cd[slot]==cd-0.25,"cooldown starts after duration "+str(pair))
	reset(g.D.EXUSIAI)
	dummy(Vector2.RIGHT*240)
	g.cast(1)
	g.cast(0)
	g.tick_status(1.0)
	verify(g.skill_cd[0]==7 and g.skill_cd[1]==20,"instant skill cooldown runs during other buff")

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

func enemy_stats():
	reset(0)
	# First-floor values for all six archetypes, including the elite bonuses.
	for kind in 6:
		var health=[32,44,41,82,31,52][kind]*1.1286
		var defense_base=[1,2,1,6,1,2][kind]+0.18
		var arts_base=[0.03,0.08,0.14,0.02,0.17,0.12][kind]+0.009
		for elite in [false,true]:
			g.room.kind="elite" if elite else "fight"
			g.spawn(g.CENTER,kind)
			var unit=g.enemies.back()
			var note="%s class %d"%[g.room.kind,kind]
			var expected_hp=health*(2.145 if elite else 1.0)*2.0
			var expected_def=(defense_base+(1.5 if elite else 0.0))*1.5
			var expected_res=1.0+(arts_base+(0.05 if elite else 0.0))*1.5
			verify(is_equal_approx(unit.max,expected_hp) and unit.hp==unit.max,note+" starts at double health")
			verify(is_equal_approx(g.damage_to(unit,100.0,g.Damage.PHYSICAL),100.0-expected_def),note+" physical defense")
			verify(is_equal_approx(g.damage_to(unit,100.0,g.Damage.ARTS),100.0/expected_res),note+" Arts resistance")
			verify(g.damage_to(unit,100.0,g.Damage.TRUE)==100.0,note+" true damage")

func patterns():
	for zone in 6:
		reset(0)
		g.depth=(zone+1)*g.D.FLOORS_PER_THEME
		g.zone=zone
		g.spawn(g.player+Vector2.RIGHT*224,1)
		var ranged=g.enemies.back()
		verify(is_equal_approx(ranged.hp,88.0*(1.0+g.depth*0.125+g.depth*g.depth*0.0036)),"scaled HP growth")
		verify(is_equal_approx(ranged.defense,3.0+g.depth*0.27) and is_equal_approx(ranged.resistance,1.12+g.depth*0.0135),"scaled defense growth")
		for id in g.D.THEMES[zone][5]:
			g.bullets.clear()
			g.spawn(g.player+Vector2.RIGHT*300,1,id)
			var boss=g.enemies.back()
			var hp=[2380.0,4140.0,4191.2,4191.2,10460.0,15520.0,21700.0][id]
			var armor=(6.0+g.depth*0.36)*(1.45 if id==5 else 1.0)
			var arts=1.18+g.depth*0.018+(0.42 if id==5 else 0.0)
			verify(is_equal_approx(boss.max,hp) and boss.hp==boss.max,"boss health "+str(id))
			verify(is_equal_approx(boss.defense,armor) and is_equal_approx(boss.resistance,arts),"boss defenses "+str(id))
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
	verify(g.max_hp==g.hero[6]-2 and g.hp==g.max_hp and g.max_armor==ami_base_ar+3,"王命凡形 trades -2 max HP for +3 max armor")
	g.give(g.D.find_item("国王的铠甲"))
	g.give(g.D.find_item("诸王的冠冕"))
	verify(g.max_hp==1 and g.hp==1,"stacking -max_hp relics clamps max_hp and hp safely at 1")

	reset(3)
	g.give(g.D.find_item("折戟-破釜沉舟"))
	g.give(g.D.find_item("酒神的印记（重铸）"))
	g.give(g.D.find_item("诸王的冠冕"))
	verify(g.max_armor==1 and g.armor==1,"Texas retains one of six armor after -5")
	g.give(g.D.find_item("铁卫-推进"))
	g.give(g.D.find_item("鬼血"))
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

func hammer_contact():
	var D=g.D
	for dir in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		reset(D.PENANCE)
		var spot=dir*D.BODY
		var center=dummy(spot)
		var tangent=dummy(spot+dir.orthogonal()*(D.BODY*0.5+center.r))
		var beyond=dummy(spot-dir.orthogonal()*(D.BODY*0.5+center.r+1))
		var outside=dummy(spot+dir*(D.BODY*0.5+center.r+1))
		g.projectile(g.player+spot,-dir,100,8,false,g.RED)
		g.projectile(g.player+spot+dir*33,-dir,100,8,false,g.RED)
		g.projectile(g.player+spot,dir,100,8,true,g.GOLD)
		var spared=g.bullets.slice(1)
		g.attack()
		g.motion.tick(0.05)
		g.tick_status(0.05)
		verify(center.hp==center.max and g.bullets.size()==3,"hammer wind-up")
		g.motion.tick(0.04)
		g.tick_status(0.04)
		g.tick_status(0.05)
		verify(center.hp==center.max-power and tangent.hp==tangent.max-power,"hammer hits disk once")
		verify(beyond.hp==beyond.max and outside.hp==outside.max,"no residual hammer sector")
		verify(g.bullets==spared and g.motion.guard_arc==null,"hammer only clears hostile bullets in disk")
		var slams=g.fx.filter(func(f):return f.kind=="sir_slam")
		verify(slams.size()==1 and slams[0].p==g.player+spot and slams[0].size==D.BODY*0.5,"hammer FX matches disk")
	reset(D.PENANCE)
	var foe=dummy(Vector2.RIGHT*D.BODY)
	g.attack()
	g.player_stun=0.5
	g.motion.tick(0.1)
	g.tick_status(0.1)
	g.tick_status(0.5)
	verify(foe.hp==foe.max,"interrupted wind-up cannot fire later")
	reset(D.PENANCE)
	foe=dummy(Vector2.RIGHT*D.BODY)
	g.attack()
	g.cast(0)
	verify(g.attack_time<0.18,"replacing an unspent attack does not waste its recovery")
	g.motion.tick(0.12)
	g.tick_status(0.12)
	verify(is_equal_approx(foe.max-foe.hp,power*4.8),"verdict replaces the normal hit cleanly")

func heavy_throws():
	var D=g.D
	for id in [D.CHEN,D.TEXAS,D.HOSHIGUMA,D.NIAN,D.SHU,D.YU,D.VULPISFOGLIA,D.PENANCE,D.BELLONE]:
		reset(id)
		dummy(Vector2(68,0))
		for style in ["arrow","javelin"]:
			g.projectile(g.player+Vector2(50,0),Vector2.LEFT,670,10,false,g.RED,8)
			g.bullets.back().style=style
		g.attack()
		if id==D.PENANCE:
			g.motion.tick(0.1)
			g.tick_status(0.1)
		verify(g.bullets.size()==1 and g.bullets[0].style=="javelin","only light shot cleared "+str(id))
		g.hazards_tick(0.02)
		verify(g.bullets.size()==1 and g.bullets[0].p.x<g.player.x+50,"spear crosses moving parry "+str(id))
		g.hazards_tick(0.05)
		var struck=g.sui.progress==2 if id==D.NIAN else g.player_stun>0
		verify(g.bullets.is_empty() and struck,"spear still hits "+str(id))
	reset(D.VIGIL)
	g.cast(0)
	g.sui.wolf.p=g.player+Vector2(70,0)
	var health=g.sui.wolf.hp
	g.projectile(g.player+Vector2(110,0),Vector2.LEFT,670,10,false,g.RED,8)
	g.bullets.back().style="javelin"
	g.hazards_tick(0.1)
	verify(g.bullets.size()==1 and g.sui.wolf.hp==health,"wolf cannot swallow a heavy throw")
	for pair in [[D.CHEN,1],[D.HOSHIGUMA,2],[D.NIAN,2],[D.PENANCE,0],[D.PENANCE,2],[D.VULPISFOGLIA,0],[D.BELLONE,0]]:
		reset(pair[0])
		dummy(Vector2(70,0))
		g.projectile(g.player+Vector2(50,0),Vector2.LEFT,670,10,false,g.RED,8)
		g.bullets.back().style="javelin"
		g.cast(pair[1])
		if pair[1]==2:g.attack()
		g.motion.tick(0.12)
		g.tick_status(0.12)
		verify(g.bullets.size()==1 and g.bullets[0].style=="javelin","skill cannot delete heavy throw "+str(pair))

func siracusa():
	var D=g.D
	for id in [D.VULPISFOGLIA,D.PENANCE,D.BELLONE]:
		reset(id)
		var front=dummy(Vector2(65,0))
		var back=dummy(Vector2(-70,0))
		for side in [-1,1]:g.projectile(g.player+Vector2(side*56,0),Vector2.LEFT,100,8,false,g.RED)
		g.attack()
		if id==D.PENANCE:
			g.motion.tick(0.09)
			g.tick_status(0.09)
		verify(front.hp<front.max and back.hp==back.max,"front strike "+str(id))
		verify(g.bullets.size()==1 and g.bullets[0].p.x<g.player.x,"front bullets only "+str(id))
	reset(D.LAPPLAND)
	var a=dummy(Vector2(110,0))
	for i in 8:
		var before=a.hp
		g.attack()
		g.hazards_tick(0.18)
		verify(is_equal_approx(before-a.hp,power*(1.0+0.06*mini(i,5))),"chain cap on actual projectile")
	var b=dummy(Vector2(-70,0))
	g.attack()
	g.hazards_tick(0.12)
	verify(b.hp==b.max-power,"new target resets chain")
	for zone in [1,3]:
		reset(D.LAPPLAND)
		g.zone=zone
		var slug=dummy(Vector2.RIGHT*120)
		slug.skin=4
		slug.hp=1
		g.cast(0)
		verify(g.sui.wolves.size()==1 and g.attack_power()>power,"extra wolf")
		g.tick_status(0.05)
		verify(slug.hp<=0 and slug.silence>0 and g.warnings.is_empty(),"lethal silence before fuse "+str(zone))
		verify(g.fx.any(func(f):return f.kind=="sir_beam" and f.hunt==0),"silver silence volley")
	reset(D.LAPPLAND)
	a=dummy(Vector2(92,0))
	b=dummy(Vector2(230,0))
	g.cast(1)
	g.tick_status(0.15)
	verify(g.sui.wolves.size()==3 and a.hp<a.max and b.hp<b.max,"split pack fire")
	verify(g.fx.any(func(f):return f.kind=="sir_beam" and f.hunt==1),"crimson pursuit volley")
	a.hp=0
	g.tick_status(0.42)
	verify(g.sui.wolves.all(func(w):return is_same(w.target,b)) and b.slow>0,"retarget dead foe and slow")
	g.cast(2)
	for i in 35:g.tick_status(1.0/60)
	verify(g.sui.wolves.size()==4 and b.get("fear",0)>0,"hunt makes contact")
	var far=dummy(Vector2(-300,0))
	var hp=b.hp
	g.tick_status(0.42)
	verify(b.hp<hp and far.hp==far.max,"damage confined to wolf auras")
	g.tick_status(9.0)
	verify(g.sui.wolves.is_empty() and g.fx.any(func(f):return f.kind=="sir_return"),"pack recalls on expiration")

	reset(D.VULPISFOGLIA)
	a=dummy(Vector2(80,0))
	b=dummy(Vector2(-120,0))
	far=dummy(Vector2(166,166))
	g.armor-=1
	g.cast(0)
	verify(is_equal_approx(a.max-a.hp,power*4.1) and g.armor==g.max_armor,"rapier dual damage and armor")
	a.slow=0.7
	g.cast(1)
	verify(a.stun==2.0 and b.slow==3 and b.stun==0 and far.hp==far.max,"falling blades circle and control conversion")
	g.cast(2)
	verify(is_equal_approx(g.attack_rate(),2.5),"fox starts at high speed")
	g.tick_status(4.5)
	a.hp=1
	g.attack()
	verify(a.hp<=0 and not g.shield and is_equal_approx(g.attack_rate(),1.75),"fox delayed reward and decay")
	g.tick_status(4.5)
	verify(g.shield and g.attack_rate()==1.0,"fox shield on expiration")

	reset(D.PENANCE)
	a=dummy(Vector2(83,0))
	var spot=Vector2.RIGHT*D.BODY
	var edge=dummy(spot+Vector2.UP*(2.5*D.BODY+a.r))
	var past=dummy(spot+Vector2.DOWN*(2.5*D.BODY+a.r+1))
	g.projectile(g.player+spot+Vector2.UP*120,Vector2.DOWN,100,3,false,g.RED)
	g.cast(0)
	g.attack()
	g.motion.tick(0.09)
	g.tick_status(0.09)
	verify(a.hp==a.max and g.bullets.size()==1 and g.sui.pending,"verdict waits for hammer contact even with J held")
	g.motion.tick(0.03)
	g.tick_status(0.03)
	verify(edge.stun>0 and past.hp==past.max and g.bullets.is_empty(),"verdict clears and stuns inside forward disk")
	verify(g.fx.any(func(f):return f.kind=="sir_slam" and f.size==2.5*D.BODY and f.p==g.player+spot),"verdict visual matches disk")
	verify(is_equal_approx(a.max-a.hp,power*4.8) and a.stun>0,"hammer verdict")
	g.cast(1)
	hp=a.hp
	g.attack()
	verify(g.attack_blocked() and a.hp==hp,"penance stops attacking")
	far=dummy(Vector2(150,150))
	g.tick_status(5)
	verify(is_equal_approx(hp-a.hp,5*2.6*power) and far.hp==far.max and not g.attack_blocked(),"five circular thorn pulses")
	verify(g.fx.filter(func(f):return f.kind=="sir_thorns" and f.p==a.p).size()==5,"one thorn eruption per damage tick")
	b=dummy(Vector2(-178,0))
	var outside=dummy(Vector2(-3.6*D.BODY-b.r-1,0))
	g.armor-=3
	g.armor_wait=g.ARMOR_STEP
	g.cast(2)
	g.projectile(b.p,Vector2.RIGHT,140,3,false,g.RED)
	g.attack()
	g.motion.tick(0.10)
	g.tick_status(0.10)
	verify(g.shield and g.armor==g.max_armor-1 and g.attack_rate()<1 and g.bullets.is_empty(),"hammer raises shield and clears behind")
	verify(is_equal_approx(b.max-b.hp,3.1*power) and b.push.length()>200,"enlarged shockwave")
	verify(outside.hp==outside.max and g.fx.any(func(f):return f.kind=="sir_judgment" and f.size==3.6*D.BODY and f.p==g.player and f.impact==g.sui.slam_point),"3.6 body shockwave centred on Penance")

	reset(D.VIGIL)
	g.rstats.summon=0.5
	g.cast(0)
	var w=g.sui.wolf
	verify(w.hp==150 and w.life==18.0,"wolf receives relics")
	g.projectile(w.p+Vector2(65,0),Vector2.LEFT,800,7,false,g.RED)
	g.hazards_tick(0.15)
	verify(g.bullets.is_empty() and w.hp==143 and g.armor==g.max_armor,"wolf intercepts a fast shot")
	g.tick_status(12.1)
	g.cast(0)
	verify(w.hp==150 and w.rush==6 and w.life==18,"existing wolf refreshed")
	reset(D.VIGIL)
	a=dummy(Vector2(240,0))
	b=dummy(Vector2(246,49))
	far=dummy(Vector2(310,124))
	g.cast(1)
	verify(not g.sui.wolf.is_empty() and a.hp==a.max-3*power and b.hp==a.hp and far.hp==far.max,"summon on pounce, radial bite")
	verify(g.bullets.size()==1 and is_equal_approx(g.bullets[0].power,2.2*power),"pounce gunshot")
	g.bullets.clear()
	g.cast(2)
	g.attack()
	verify(g.bullets.size()==1,"burst is staggered")
	hp=a.hp
	g.tick_status(0.14)
	verify(g.bullets.size()==3 and g.bullets.all(func(shot):return shot.extra>0),"three enchanted rounds")
	verify(is_equal_approx(hp-a.hp,1.65*power),"enchanted wolf bite")
	g.bullets.clear()
	g.attack()
	g.end_sequence()
	g.tick_status(0.15)
	verify(g.bullets.size()==1,"interrupt clears pending rounds")
	g.tick_status(18)
	verify(g.sui.wolf.is_empty(),"wolf expires")

	reset(D.BELLONE)
	a=dummy(Vector2(85,0))
	a.defense=20
	g.cast(0)
	verify(a.fracture==3 and is_equal_approx(g.damage_to(a,100,g.Damage.PHYSICAL),89),"break defense by 45 percent")
	g.foes_tick(5.1)
	verify(a.fracture==0,"armor recovers")
	reset(D.BELLONE)
	a=dummy(Vector2(110,0))
	b=dummy(Vector2(120,50))
	g.cast(1)
	for i in 3:g.attack()
	verify(a.fracture==3 and b.slow>0 and g.attack_rate()>1,"stacking on multiple targets")
	a.hp=a.max*0.49
	hp=a.hp
	g.cast(2)
	g.attack()
	verify(is_equal_approx(hp-a.hp,power*1.8*1.5),"execute below half")

	for id in [D.SUZURAN,D.ANGELINA]:
		reset(id)
		a=dummy(Vector2(90,0))
		g.attack()
		g.hazards_tick(0.15)
		verify(a.slow>0 and a.hp==a.max-power,"basic Arts slow "+str(id))
		g.cast(0)
		verify(g.attack_rate()>1 and g.attack_power()>power,"support buff "+str(id))
		for j in 5:dummy(Vector2(120,0).rotated((j+1)*1.05))
		g.cast(1 if id==D.SUZURAN else 2)
		g.attack()
		var expected=3 if id==D.SUZURAN else 5
		var targets=[]
		for shot in g.bullets:
			verify(not targets.has(shot.focus) and shot.slow_time>0,"distinct slow targets")
			targets.append(shot.focus)
		verify(targets.size()==expected,"target count "+str(id))
		if id==D.ANGELINA:
			g.hazards_tick(0.18)
			verify(a.push.length()>0,"gravity pushes on impact")
			g.cast(1)
			hp=a.hp
			g.attack()
			verify(g.attack_rate()>=4 and g.buffs[2]==0 and a.hp<hp and a.slow>=0.55,"particle focus and mode switch")
		else:
			far=dummy(Vector2(190,190))
			g.hp-=2
			g.armor=0
			g.armor_wait=60
			g.cast(2)
			verify(is_equal_approx(g.damage_to(a,100,g.Damage.ARTS),130) and far.get("foxfire",0)==0,"vulnerable inside disk only")
			hp=a.hp
			g.tick_status(5.0)
			verify(g.hp==g.max_hp-1 and g.armor==2 and hp>a.hp and far.hp==far.max,"foxfire healing and armor cadence")

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=950
	roster_stats()
	hammer_contact()
	heavy_throws()
	siracusa()
	defense()
	amiya()
	spirit_burst()
	chen()
	kaltsit()
	texas()
	exusiai()
	duration_cooldowns()
	dash_motion()
	dash_hits()
	enemy_stats()
	patterns()
	relics_catalog_and_specials()
	print("Combat assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
