extends SceneTree

const D=preload("res://scripts/data.gd")
const Ink=preload("res://scripts/sui_ink.gd")
const Xianjing=preload("res://scripts/xianjing.gd")
const Gear=preload("res://scripts/sui_gear.gd")
const STEP=1.0/60.0
const IDS=[D.NIAN,D.DUSK,D.LING,D.CHONGYUE,D.SHU,D.YU,D.WANG]
var g
var failures=0
var checks=0
var slot="user://sui_test_%d.save"%OS.get_process_id()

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
	g.hurt_time=0.0
	g.enemies.clear()
	g.crates.clear()
	g.armor_wait=4.0
	g.rng.seed=7194

func dummy(x,y=0,boss=-1):
	g.spawn(g.player+Vector2(x,y),1,boss)
	var e=g.enemies.back()
	e.cd=99
	e.max=10000.0
	e.hp=e.max
	e.resistance=1.0
	e.defense=0.0
	return e

func count_fx(kind):
	return g.fx.filter(func(effect):return effect.kind==kind).size()

func tick(n):
	for i in n:g.tick_status(STEP)

func equipment():
	var art={D.WANG:Gear.Blades.wang,D.YU:Gear.Blades.yu,D.SHU:Gear.Blades.shu,D.NIAN:Gear.Blades.nian}
	for id in art:
		var name_tag=D.HEROES[id][0]
		check(Gear.WALK[id].size()==4 and Gear.REST.has(id),"hand anchors "+name_tag)
		for layer in art[id]:
			check(not Geometry2D.triangulate_polygon(layer[1]).is_empty(),"drawable pixel shapes "+name_tag)
		var extent=0.0
		for point in art[id][0][1]:extent=maxf(extent,point.x)
		if id==D.WANG:check(extent>55,"long sword silhouette")
		if id in [D.YU,D.NIAN]:check(extent<40,"short silhouette "+name_tag)
		if id==D.SHU:
			var end_points=0
			for point in art[id][0][1]:
				if point.x==extent:end_points+=1
			check(end_points==2,"flat jade ruler end")

func roster():
	check(g.Halls.ROOMS.yan.operators.keys()==IDS,"all seven Sui at the western end")
	check(IDS==range(8,15) and g.D.ARMOR.size()==g.D.HEROES.size(),"all Sui IDs stable")
	check(Ink.FREELING!=Ink.DRAGONS and Ink.FREELING.get_size()==Vector2(1263,1246),"coiled ink dragon has its own atlas")
	var pose={"cd":0.55,"appear":0.0,"pose":0.0}
	check(Ink.coil_frame(pose)==0,"the little dragon rests with its body curled")
	pose.cd=0.12
	check(Ink.coil_frame(pose)==2,"the dragon coils tighter before the bite")
	pose.cd=0.84
	pose.pose=0.32
	check(Ink.coil_frame(pose)==3,"the head extends at the instant of damage")
	pose.pose=0.12
	check(Ink.coil_frame(pose)==1,"the dragon lifts its head to recover")
	check(Ink.DRAGONS.get_size()==Vector2(1774,887),"unmerged companions retain their small dragon atlas")
	check(Xianjing.atlas.get_size()==Vector2(1536,1024),"independent four-pose flight atlas for the fused dragon")
	for i in 4:
		var region=PackedVector2Array(Ink.COIL[i])
		check(Geometry2D.triangulate_polygon(region).size()==3*(region.size()-2),"UV boundary for pose "+str(i))
		check(Geometry2D.is_point_in_polygon(Ink.COIL_FEET[i]-Vector2.DOWN*245,region),"coil centre stays in pose "+str(i))
	for id in IDS:
		fresh(id)
		var role=g.sui
		check(role!=null and g.hero[9].size()==3 and g.Halls.residence(id)=="yan","operational resident "+str(id))
		check(g.portraits.has(g.hero[4]) and g.pics.has(g.hero[4]),"portrait and pixel sprite "+str(id))
		for line in g.hero[9]:
			check(line[1]>0 and line[2].split("\n").size()<=3,"skill panel length "+line[0])
			for part in line[2].split("\n"):
				check(g.font.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=314,"skill line width "+part)
		var foe=dummy(77)
		for key in ["boss_intro","freeze_left","player_stun"]:
			g.set(key,1.0)
			g.attack()
			for i in 3:g.cast(i)
			check(g.skill_cd==[0.0,0.0,0.0] and g.attack_time==0 and foe.hp==foe.max,"lock "+key+" for "+str(id))
			g.set(key,0.0)
		g.start_run(0)
		check(g.sui==null,"other operators do not inherit "+str(id))

func nian():
	fresh(D.NIAN)
	var e=dummy(90)
	var p=g.attack_power()
	g.dash_time=0.04
	g.hurt(1,true,true,false,e)
	check(g.sui.progress==3 and g.hurt_time==0,"dash precedes all guards")
	g.dash_time=0.0
	g.shield=true
	g.hurt(1)
	check(not g.shield and g.sui.progress==3,"white shield is independent")
	for j in 3:
		g.hurt_time=0.0
		g.hurt(1,true,true,false,e)
		check(g.sui.progress==2-j and g.chill_left==0 and g.burn_left==0 and g.armor==g.max_armor,"initial shield "+str(j))
	g.armor-=3
	g.cast(0)
	check(g.armor==g.max_armor-1,"hot blade restores two armor")
	near(g.attack_power(),p*1.45,"heated attack")
	e.defense=500
	for x in [-70,65]:g.projectile(g.player+Vector2(x,0),Vector2.LEFT,100,5,false,g.RED)
	g.attack()
	near(e.max-e.hp,p*1.45,"arts bypasses physical defense")
	check(g.bullets.size()==1 and g.bullets[0].p.x<g.player.x,"only forward shots cleared")
	g.cast(1)
	var old=g.attack_time
	g.attack()
	check(g.attack_blocked() and g.attack_time==old,"guard suppresses J")
	for j in 3:
		g.hurt_time=0.0
		g.hurt(1,true,false,false,e)
		check(g.sui.guards==2-j and e.silence==5.0 and g.chill_left==0,"counter and silence")
	near(e.max-e.hp,p*1.45*(1+3*2.1),"three counter hits")
	check(not g.attack_blocked() and g.buffs[1]==0,"guard releases after third hit")
	g.cast(2)
	g.hurt_time=0.0
	g.hurt(1,true)
	near(g.chill_left,2.5,"cold halved")
	g.hurt_time=0.0
	g.hurt(1,true)
	near(g.freeze_left,g.FREEZE_DURATION*0.5,"freeze halved")
	tick(60)
	near(g.skill_cd[0],g.hero[9][0][1],"buff cooldown held")
	near(g.skill_cd[1],g.hero[9][1][1]-1,"ended guard cools")
	g.enter_room(g.cell,g.CENTER)
	check(g.sui.progress==0,"doors do not grant free shields")
	g.depth=2
	g.next_floor()
	check(g.sui.progress==3,"floor replenishes guards")
	fresh(D.NIAN)
	g.cast(1)
	g.cast(1)
	check(not g.attack_blocked() and g.skill_cd[1]>0,"voluntary guard release")

func ranged_counters():
	for id in [D.NIAN,D.YU]:
		fresh(id)
		var attacker=dummy(280)
		var neighbor=dummy(-78)
		g.foe_attack(attacker)
		check(g.bullets.size()>=3 and g.bullets.all(func(b):return is_same(b.get("attacker"),attacker)),"fan tracks shooter for "+str(id))
		g.cast(1 if id==D.NIAN else 0)
		g.bullets[1].p=g.player
		g.hazards_tick(STEP)
		if id==D.NIAN:
			near(attacker.max-attacker.hp,2.1*g.skill_power(),"Nian counters the original ranged enemy")
			check(attacker.silence>0 and g.sui.guards==2,"ranged counter silences and spends one guard")
		else:
			check(attacker.get("heat",0)==2,"Yu heats the original ranged enemy")
		check(neighbor.get("heat",0)==0 and neighbor.hp==neighbor.max and neighbor.silence==0,"nearer enemy not countered")
		fresh(id)
		var boss=dummy(280,0,0)
		g.boss_attack(boss)
		check(g.warnings.size()==1 and is_same(g.warnings[0].get("attacker"),boss),"delayed attack tracks original source")
		g.bullets.clear()
		g.cast(1 if id==D.NIAN else 0)
		g.hazards_tick(3.3)
		check((boss.hp<boss.max if id==D.NIAN else boss.get("heat",0)==2),"counter triggers after warning")
		fresh(id)
		var snake=dummy(235,0,6)
		g.Leaders.start_rain(g)
		g.Leaders.tick_rain(g,1.51)
		check(g.bullets.size()==10 and g.bullets.all(func(b):return is_same(b.get("attacker"),snake)),"fire rain tracks boss")

func dusk():
	fresh(D.DUSK)
	g.cast(0)
	check(g.sui.charges[0]==3 and g.skill_cd[0]==0,"no target preserves brush")
	check(count_fx("ink_bloom")==0,"failed brush does not splash")
	var p=g.attack_power()
	var a=dummy(200)
	var b=dummy(200,54)
	var c=dummy(200,120)
	g.attack()
	check(g.bullets.size()==1 and g.bullets[0].style=="ink_drop" and g.sui.first,"brush travels before summoning")
	for j in 15:g.hazards_tick(STEP)
	near(a.max-a.hp,p,"direct impact hits once")
	near(b.max-b.hp,p,"ink splash on bystander")
	near(c.max-c.hp,0.0,"normal splash limit")
	check(g.sui.spirits.size()==1 and g.sui.spirits[0].kind=="freeling","first ink impact summons exactly one coiled dragon")
	g.sui.impact(g,{"wide":false,"power":p},c.p)
	check(g.sui.spirits.size()==1,"first-hit talent once in room")
	g.fx.clear()
	g.cast(0)
	near(c.max-c.hp,p*3.2,"U larger splash")
	check(count_fx("ink_arc")==1 and count_fx("ink")==1,"U swing and landing ink")
	check(count_fx("ink_bloom")==1,"first charge splashes")
	tick(60)
	g.cast(0)
	g.cast(0)
	check(g.sui.charges[0]==0,"three brush charges")
	near(g.skill_cd[0],5.0,"later charges do not reset oldest timer")
	var before=a.hp
	g.cast(0)
	near(a.hp,before,"empty brush cannot fire")
	check(count_fx("ink_bloom")==3,"each charge splashes once")
	tick(300)
	check(g.sui.charges[0]==1 and g.skill_cd[0]==6,"refill one at a time")
	tick(720)
	check(g.sui.charges[0]==3 and g.skill_cd[0]==0,"stop at three")
	fresh(D.DUSK)
	a=dummy(120)
	b=dummy(-176)
	b.hp=4000
	c=dummy(345)
	g.cast(1)
	g.attack()
	near(a.max-a.hp,g.attack_power(),"I all targets first")
	near(4000-b.hp,g.attack_power()*1.30,"I execute modifier")
	near(c.max-c.hp,0,"I radius")
	check(count_fx("ink_bloom")==1,"one cast splash, independent of victim count")
	check(count_fx("ink_cut")==2 and g.bullets.is_empty(),"one flash per victim")
	fresh(D.DUSK)
	g.cast(2)
	check(count_fx("ink_bloom")==1,"O splash without a target")
	near(g.attack_rate(),1.0/1.4,"O heavy swing delay")
	for offset in [Vector2(168,-95),Vector2(-154,-87),Vector2(185,122),Vector2(-168,147)]:
		var foe=dummy(offset.x,offset.y)
		g.sui.impact(g,{"wide":true,"power":g.attack_power()},foe.p)
	check(g.sui.spirits.size()==3,"O maintains maximum three")
	var dragon=g.sui.spirits[2]
	dragon.life=1.0
	g.sui.impact(g,{"wide":true,"power":g.attack_power()},g.enemies[3].p)
	check(g.sui.spirits.size()==3 and dragon.life==9.0,"nearby hit refreshes instead of duplicating")
	tick(21)
	check(g.sui.spirits.any(func(s):return s.pose>0) and g.enemies.any(func(e):return e.slow>0),"coiled dragon attacks independently")
	for j in 17:
		var foe=dummy(80)
		g.strike(foe,11000.0)
	check(g.sui.progress==15,"kill power capped at fifteen")
	g.enter_room(g.cell,g.CENTER)
	check(g.sui.first and g.sui.spirits.is_empty() and g.sui.progress==15,"room-local companions, run-wide stacks")
	check(g.sui.label(g)[1]=="15 / 15","status count")
	fresh(D.DUSK)
	for offset in [Vector2(96,0),Vector2(0,163),Vector2(-226,30)]:
		dummy(offset.x,offset.y)
	var fringe=dummy(-335,30)
	g.cast(1)
	g.cast(2)
	for i in 3:g.attack()
	for i in 3:
		near(g.enemies[i].max-g.enemies[i].hp,3.0*g.attack_power(),"overlapping ink never hits twice")
		check(is_same(g.sui.spirits[i].focus,g.enemies[i]),"O chooses a new enemy until all have a dragon")
	near(fringe.max-fringe.hp,g.attack_power(),"O still splashes beyond the flood edge")

func summon_numbers():
	for id in [D.DUSK,D.LING,D.WANG]:
		fresh(id)
		var a=dummy(166)
		var b=dummy(266)
		var points=[]
		for i in 9:
			g.strike(a,50,g.Damage.ARTS)
			var point=g.fx.back().p
			check(points.all(func(p):return absf(p.x-point.x)>=36 or absf(p.y-point.y)>=21),"simultaneous hits have separate labels")
			points.append(point)
		near(a.max-a.hp,450,"each strike deals its own damage")
		g.strike(b,50,g.Damage.ARTS)
		check(g.fx.back().p-b.p==points[0]-a.p,"independent damage labels per enemy")
		g.run_time+=0.3
		g.strike(b,50,g.Damage.ARTS)
		check(g.fx.back().p-b.p==points[0]-a.p,"return to centre after a pause")

func ling():
	fresh(D.LING)
	var a=dummy(208)
	var b=dummy(210,-60)
	var c=dummy(390)
	g.attack()
	check(g.bullets.back().style=="lantern","gold lantern projectile")
	g.cast(0)
	var s=g.sui.spirits[0]
	var start=s.p
	check(s.kind=="qingping" and g.buffs[0]==10 and s.life==14,"Qingping independent lifespan")
	tick(36)
	check(s.p!=start and a.hp<a.max and s.life>13,"autonomous melee on arrival")
	g.cast(1)
	check(g.sui.charges[1]==1 and g.sui.spirits.size()==2 and g.sui.spirits[1].kind=="xiaoyao","second summon and first charge")
	check(a.bind==2.0 and b.bind==2.0 and not c.has("bind"),"each origin selects two nearest targets")
	check(count_fx("azure_cast")==3 and count_fx("azure_stroke")==6,"source flashes and brush paths for the caster and two dragons")
	check(count_fx("azure_bloom")==2,"shared targets only receive one ink bloom per cast")
	var pos=a.p
	g.foes_tick(STEP)
	check(a.p==pos and not a.walk,"bind prevents enemy movement")
	g.cast(1)
	check(g.sui.charges[1]==0 and g.sui.spirits.size()==2,"Xiaoyao refresh without clones")
	tick(120)
	check(a.bind<0.00001 and b.bind<0.00001,"bind expires")
	g.cast(2)
	check(g.sui.split.size()==2 and g.sui.merging>0 and g.sui.spirits.size()==2,"two visible precursors")
	tick(30)
	check(count_fx("tide")==2,"first half-second pulses from existing dragons")
	tick(17)
	check(g.sui.merging>0 and g.sui.spirits.size()==2,"no early sword form")
	tick(1)
	check(g.sui.split.is_empty() and g.sui.spirits.size()==3 and g.sui.spirits[2].kind=="xianjing","fuse at 0.8 seconds")
	tick(28)
	check(count_fx("dragon_arc")>0,"sword form attacks on its own")
	var life=g.sui.spirits[1].life
	var pulse=g.sui.next_pulse
	g.enter_room(g.cell,g.CENTER)
	near(g.sui.spirits[1].life,life,"doors keep summon lifetime")
	near(g.sui.next_pulse,pulse,"doors preserve pulse beat")
	tick(524)
	check(g.buffs[2]==0 and g.sui.spirits.size()==1 and g.sui.spirits[0].kind=="qingping","Qingping outlasts burst")
	near(g.skill_cd[2],30.0,"O cooldown starts on expiry")
	tick(30)
	near(g.skill_cd[2],29.5,"O cooldown counts after expiry")
	tick(55)
	check(g.sui.spirits.is_empty(),"Qingping expires after 14s")

func xianjing():
	for side in [-1,1]:
		fresh(D.LING)
		var foe=dummy(62*side)
		var back=dummy(-85*side)
		var far=dummy(164*side)
		var s=g.sui.spirit(g,"xianjing",g.player,8.0)
		g.sui.spirits.append(s)
		s.face=side
		s.appear=0.0
		var rest=Xianjing.stance(s,foe)
		s.cd=0.08
		var lift=Xianjing.stance(s,foe)
		check(rest.frame==0 and lift.frame==1 and lift.angle>rest.angle,"lift the clamped sword before contact")
		check(Xianjing.stance(s,null).frame==0 and foe.hp==foe.max,"no dry windup or premature damage")
		s.cd=0.0
		g.sui.animate(g,STEP)
		var cut=Xianjing.stance(s,foe)
		var arcs=g.fx.filter(func(f):return f.kind=="dragon_arc")
		check(cut.frame==2 and arcs.size()==1,"extend the muzzle at the instant the sweep lands")
		if arcs.is_empty():continue
		var arc=arcs[0]
		check(arc.sweep_face==side and arc.size==108 and arc.life==0.32,"arc and strike share facing, reach and time")
		near(cos(arc.half_span),-0.25,"arc follows the forward hit sector")
		near(foe.max-foe.hp,g.damage_to(foe,g.attack_power()*1.05,g.Damage.ARTS),"one unchanged front strike")
		check(back.hp==back.max and far.hp==far.max,"sword cannot hit behind or outside its reach")
		foe.hp=0
		s.face=-side
		s.pose=0.15
		var finish=Xianjing.stance(s,back)
		check(finish.frame==3 and finish.face==side and finish.angle>cut.angle,"finish on the original side after a kill")
		var ground=s.p
		var high=Xianjing.flight_origin(s,finish)
		s.life-=0.6
		check(absf(high.y-Xianjing.flight_origin(s,finish).y)>1 and s.p==ground,"hover independently of combat position")
		for pose in [rest,lift,cut,finish]:
			var origin=Xianjing.flight_origin(s,pose)
			var grip=Xianjing.grip_transform(origin,pose)
			var offset=(Xianjing.MOUTH[pose.frame]-Xianjing.BASE[pose.frame])*Xianjing.SCALE
			check(grip.origin.is_equal_approx(origin.round()+offset*Vector2(side,1)),"clamp at the mouth in pose "+str(pose.frame))
			near((grip*Vector2(Xianjing.TIP,0)).distance_to(grip.origin),Xianjing.TIP,"constant blade length")
		s.pose=0.0
		check(Xianjing.stance(s,back).face==-side,"release the facing lock when the swing ends")

func chongyue():
	fresh(D.CHONGYUE)
	g.cast(2)
	check(g.sui.progress==0 and g.skill_cd[2]==0,"missing target never advances mastery")
	var e=dummy(270)
	g.cast(2)
	check(g.sui.progress==0 and g.skill_cd[2]==0,"no training outside reach")
	e.p=g.player+Vector2.RIGHT*105
	var p=g.attack_power()
	g.cast(0)
	near(e.max-e.hp,3*2.9*p,"full U triple punch")
	check(g.fx.filter(func(f):return f.kind=="fist" and f.beats==3 and f.contact==e.p).size()==1,"one three-beat burst on a full charge")
	check(g.sui.charges[0]==0,"U spends full stack")
	tick(300)
	var before=e.hp
	g.cast(0)
	near(before-e.hp,2.9*p,"partial U single punch")
	check(g.fx.filter(func(f):return f.kind=="fist" and f.beats==1 and f.skill).size()==1,"partial charge uses a single heavy hit")
	e.truce=0.22
	g.cast(1)
	check(e.air>0 and e.stun>0 and g.sui.charges[1]==1,"marked I lift")
	before=e.hp
	tick(26)
	near(e.hp,before,"no early landing")
	tick(1)
	near(before-e.hp,3.0*1.30*p,"landing restores mark before additional hit")
	check(e.air==0 and e.truce>0,"landing resolves once")
	check(count_fx("uplift")==1 and count_fx("landing")==1,"sweep and ground flash")
	fresh(D.CHONGYUE)
	e=dummy(106)
	for j in 5:
		if j==2:
			g.enter_room(g.cell,g.CENTER)
			g.enemies.clear()
			g.crates.clear()
			e=dummy(106)
		g.cast(2)
		check(g.sui.progress==j+1 and g.sui.automatic(2)==(j==4),"O mastery cast "+str(j+1))
		if j<4:tick(roundi(g.hero[9][2][1]*60))
	var outer=dummy(181)
	e.hp=0
	outer.truce=4.0
	g.attack()
	near(outer.max-outer.hp,p*1.30*2.0,"enlarged range and two punches")
	check(g.fx.filter(func(f):return f.kind=="fist" and f.beats==2).size()==1,"two-beat sweep after mastery")
	before=outer.hp
	g.cast(2)
	near(outer.hp,before,"automated O rejects manual cast")
	g.player_stun=1.0
	tick(180)
	near(outer.hp,before,"no automatic cast while stunned")
	g.player_stun=0.0
	outer.truce=1.0
	tick(1)
	near(before-outer.hp,p*2.7*1.30*2,"two hits on automatic O")
	g.enter_room(g.cell,g.CENTER)
	check(g.sui.automatic(2) and g.sui.progress==5,"mastery survives a door")
	g.depth=2
	g.next_floor()
	check(not g.sui.automatic(2) and g.sui.progress==0 and g.sui.reach()<150,"mastery expires at the next floor")

func guard_arcs():
	for id in [D.HOSHIGUMA,D.NIAN]:
		for enhanced in [false,true]:
			fresh(id)
			var nian_role=id==D.NIAN
			var reach=(128 if nian_role else 140) if enhanced else 78
			var half=(acos(0.36) if nian_role else (1.23 if enhanced else 0.95))-deg_to_rad(15)
			dummy(40)
			var edge=dummy(reach)
			edge.p.x+=edge.r
			var far=dummy(reach+edge.r+1)
			var inside=dummy(50)
			inside.p=g.player+Vector2.from_angle(-half+0.01)*52
			var aside=dummy(50)
			aside.p=g.player+Vector2.from_angle(half+0.01)*52
			if enhanced:g.cast(2)
			for angle in [half-0.01,-half+0.01,half+0.02,-half-0.02,PI]:
				g.projectile(g.player+Vector2.from_angle(angle)*60,Vector2.LEFT,100,9,false,g.RED)
			var safe=g.bullets.slice(2)
			g.attack()
			check(edge.hp<edge.max and far.hp==far.max,"arc reaches its contracted boundary")
			check(inside.hp<inside.max and aside.hp==aside.max,"arc narrowed by thirty degrees")
			check(g.bullets==safe,"deflection uses the same half angle")
			var arc=g.fx.filter(func(f):return f.kind in ["bash","saw","sui_sweep"])[0]
			near(arc.half_angle,half,"visible arc matches hit angle")
			near(arc.size,reach,"visible radius matches reach")
			var guard=g.motion.guard_arc
			var start=Vector2.RIGHT*(reach+22)
			near(guard.entry(start,Vector2(-22,0),6),16.0/(reach+44),"first contact at curved edge")
			var x=reach*0.42
			var y=x*tan(half)
			var up=Vector2(x,reach)
			var down=Vector2(x,-reach)
			near(guard.entry(up,down,0),(reach-y)/(reach*2.0),"enters through upper edge")
			near(guard.entry(down,up,0),(reach-y)/(reach*2.0),"enters through lower edge")
			check(guard.entry(Vector2(-30,0),start,6)<0,"no rear deflection on a through shot")
			check(guard.entry(up,Vector2(x,y+1),6)<0,"grazing shot just outside arc")
			g.bullets.clear()
			g.motion.tick(g.motion.duration*0.35)
			g.aim=Vector2.LEFT
			g.projectile(g.player+start,Vector2.LEFT,(reach+44)/STEP,1,false,g.RED)
			g.projectile(g.player+up,Vector2.UP,reach*2/STEP,1,false,g.RED)
			# Start the allied projectile inside the sector but clear of the
			# dummy at x=40, which would otherwise absorb it in this tick.
			g.projectile(g.player+Vector2.RIGHT*8,Vector2.RIGHT,50,3,true,g.tint)
			g.projectile(g.player+Vector2.LEFT*60,Vector2.RIGHT,50,3,false,g.RED)
			safe=g.bullets.slice(2)
			g.hazards_tick(STEP)
			check(g.bullets==safe,"swept frontal shots blocked during release, aim locked")
			g.bullets.clear()
			g.projectile(g.player+start,Vector2.ZERO,0,1,false,g.RED)
			g.player.x+=18
			g.hazards_tick(STEP,g.player-Vector2.RIGHT*18)
			check(g.bullets.is_empty(),"moving guard reaches stationary shot")
			check(arc.p==g.player,"moving guard and visible trail share the same origin")
			g.projectile(g.player+Vector2.RIGHT*49,Vector2.ZERO,0,1,false,g.RED)
			g.dash_time=0.03
			g.hazards_tick(STEP)
			check(g.bullets.size()==1,"guard does not consume shots during dash")
			g.dash_time=0
			g.motion.tick(g.motion.duration*0.35)
			g.hazards_tick(STEP)
			check(g.bullets.size()==1 and g.motion.guard_arc==null,"recovery ends the guard")
			g.bullets.clear()
			g.attack()
			g.cast(0)
			check(g.motion.guard_arc==null,"skill pose cannot reactivate guard")
			g.attack()
			g.enter_room(g.cell,g.CENTER)
			check(g.motion.guard_arc==null,"no stale guard after changing rooms")

func thrusts():
	for id in [D.SHU,D.YU]:
		for facing in [-1,1]:
			fresh(id)
			var front=dummy(31*facing)
			var edge=dummy((D.BODY+front.r)*facing)
			var far=dummy((D.BODY+front.r+1)*facing)
			var flank=dummy(38*facing,front.r+11)
			var back=dummy(-44*facing)
			for delta in [Vector2(38,0),Vector2(58,0),Vector2(59,0),Vector2(40,16),Vector2(-33,0)]:
				g.projectile(g.player+delta*facing,Vector2.LEFT*facing,80,1,false,g.RED)
			g.projectile(g.player+Vector2(40*facing,0),Vector2.RIGHT*facing,80,1,true,g.GOLD)
			var safe=g.bullets.slice(2)
			g.attack()
			check(front.hp<front.max and edge.hp<edge.max and far.hp==far.max,"one body, including target radius")
			check(flank.hp==flank.max and back.hp==back.max,"thrust leaves the sides and back untouched")
			check(g.bullets==safe and count_fx("thrust_guard")==2,"only enemy shots on the stroke blocked")
			g.bullets.clear()
			g.aim=Vector2.LEFT*facing
			g.projectile(g.player+Vector2(85*facing,0),g.aim,6500,5,false,g.RED)
			g.hazards_tick(STEP)
			check(g.bullets.is_empty() and count_fx("thrust_guard")==3,"swept fast shot, original attack direction")
			g.motion.tick(g.motion.duration*0.7)
			g.projectile(g.player+Vector2(48*facing,0),g.aim,180,1,false,g.RED)
			g.hazards_tick(STEP)
			check(g.bullets.size()==1,"no immunity during recovery")
			g.dash_time=0.08
			g.attack()
			g.hazards_tick(STEP)
			check(g.bullets.size()==1,"dash remains transparent")
			g.dash_time=0
			g.cast(0 if id==D.YU else 2)
			g.hazards_tick(STEP)
			check(g.bullets.size()==1,"skill poses cannot deflect like a thrust")

func shu():
	for order in [[1,2],[2,1]]:
		fresh(D.SHU)
		g.hp=1
		g.armor=1
		g.cast(order[0])
		g.cast(order[1])
		check(g.sui.fields.size()==2 and g.hp==2,"coincident seeds preserve both sources and initial heal")
		check(not g.sui.field_at(g.player).second,"harvest wins in either cast order")
		for bed in g.sui.fields:
			near(g.sui.field_radius(bed),78 if bed.second else 208,"skill-specific seed radius")
		tick(48)
		check(g.armor==1,"no accelerated recovery in harvest overlap")
		tick(24)
		check(g.armor==2,"one normal armor beat in overlap")
		tick(17)
		check(g.hp==2,"no early overlapping heal")
		tick(1)
		check(g.hp==3,"overlap preserves second healing pulse")
		tick(90)
		check(g.hp==4 and not g.attack_blocked() and g.sui.fields.size()==2,"overlap preserves final healing pulse")
	fresh(D.SHU)
	g.hp=1
	g.cast(2)
	var seed=g.player
	g.player+=Vector2.RIGHT*280
	g.cast(1)
	var visitor=dummy(70)
	g.armor=1
	tick(48)
	check(g.armor==2,"faster armor beat on isolated second skill bed")
	check(g.sui.field_at(g.player+Vector2.RIGHT*78).second and g.sui.field_at(g.player+Vector2.RIGHT*79)==null,"second bed remains 1.5 bodies during harvest")
	check(not g.sui.occupied and not visitor.has("sown") and g.sui.power_bonus(g)==0.5 and g.attack_rate()==1.0,"second bed grants no harvest bonuses or return mark")
	visitor.p.x+=115
	tick(1)
	check(visitor.p.x>g.player.x+180,"no pull from isolated second skill bed")
	g.player+=Vector2.DOWN*88
	tick(41)
	g.player+=Vector2.DOWN*88
	tick(90)
	check(g.sui.fields.size()==3 and g.sui.field_at(seed)!=null and not g.sui.field_at(seed).second,"healing pulses keep original harvest at bed limit")
	fresh(D.SHU)
	g.cast(1)
	g.cast(2)
	g.enter_room(g.cell,g.CENTER)
	check(g.sui.fields.size()==2 and not g.sui.field_at(g.player).second,"room transition restores both sources and harvest priority")
	g.buffs[2]=STEP
	tick(1)
	for bed in g.sui.fields:near(g.sui.field_radius(bed),78,"harvest expiry restores ordinary size")
	fresh(D.SHU)
	g.cast(0)
	check(g.sui.charges[0]==3 and g.sui.fields.is_empty(),"full health refuses to waste a heal")
	g.hp=4
	g.cast(0)
	check(g.sui.charges[0]==3 and g.hp==4,"four of seven HP still above half")
	g.hp=3
	g.cast(0)
	check(g.hp==4 and g.sui.charges[0]==2 and g.sui.fields.size()==1,"three of seven HP accepted")
	check(g.sui.field_at(g.player+Vector2.RIGHT*78)!=null and g.sui.field_at(g.player+Vector2.RIGHT*79)==null,"circular bed radius")
	check(g.sui.field_at(g.player+Vector2(52,52))!=null and g.sui.field_at(g.player+Vector2(56,56))==null,"circular diagonal boundary")
	g.armor-=2
	g.armor_wait=4.0
	tick(71)
	check(g.armor==g.max_armor-2,"no early armor beat")
	tick(1)
	check(g.armor==g.max_armor-1,"field restores one armor after 1.2 seconds")
	fresh(D.SHU)
	g.hp=1
	g.cast(1)
	g.attack()
	check(g.hp==2 and g.attack_blocked() and g.attack_time==0,"I initial heal and no basic")
	g.armor-=3
	g.armor_wait=4.0
	tick(47)
	check(g.armor==g.max_armor-3,"enhanced field waits until 0.8 seconds")
	tick(1)
	check(g.armor==g.max_armor-2,"enhanced field recovers armor in 0.8 seconds")
	tick(42)
	check(g.hp==3,"I second beat")
	tick(90)
	check(g.hp==4 and not g.attack_blocked(),"I third and last beat")
	fresh(D.SHU)
	g.hp=1
	g.cast(1)
	g.cast(1)
	tick(180)
	check(g.hp==2 and not g.attack_blocked(),"I cancel stops future heals")
	fresh(D.SHU)
	g.hp=3
	var e=dummy(48)
	var boss=dummy(-48,0,1)
	var p=g.attack_power()
	g.cast(2)
	tick(1)
	near(g.attack_power(),p*1.75,"enemy in field bonus")
	near(g.attack_rate(),1.25,"field haste")
	check(g.sui.radius==208 and g.sui.field_at(g.player+Vector2.RIGHT*208)!=null and g.sui.field_at(g.player+Vector2.RIGHT*209)==null,"harvest includes the four-body rim")
	e.p=g.player+Vector2.RIGHT*208
	boss.p=g.player-Vector2.RIGHT*208
	tick(1)
	var start=e.p
	e.p+=Vector2.RIGHT*103
	tick(1)
	check(e.p!=start,"do not return too early")
	e.p+=Vector2.RIGHT
	boss.p-=Vector2.RIGHT*105
	tick(1)
	check(e.p==start and boss.slow>0 and boss.p.x<g.player.x-140,"pull normal foe, only slow bosses")
	e.p=g.player+Vector2.RIGHT*48
	for i in 3:g.attack()
	check(g.hp==4,"harvest after three basic contacts")
	for i in 3:g.attack()
	check(g.hp==4,"harvest cooldown")
	tick(601)
	check(g.sui.fields.is_empty() and not e.has("sown"),"field and marks expire")
	fresh(D.SHU)
	g.player=g.FIELD.position+Vector2(34,42)
	g.cast(2)
	check(g.sui.fields[0].p==g.player,"wall does not shift the harvest center")
	tick(540)
	g.hp=2
	g.cast(0)
	tick(60)
	check(g.sui.fields.size()==1 and g.sui.radius==78 and g.sui.field_at(g.player+Vector2.RIGHT*100)==null,"later seed remains with normal radius when harvest ends")

func yu():
	fresh(D.YU)
	check(g.max_hp==5 and g.hp==5 and g.max_armor==7 and g.armor==7,"Yu base health and armor")
	var e=dummy(90)
	var boss=dummy(-90,0,1)
	var far=dummy(185)
	g.armor=1
	g.cast(0)
	check(g.armor==4,"U repairs armor")
	g.zone=4
	g.hurt(1,false,false,false,e)
	check(e.heat==2 and g.armor==2,"U incoming tier damage reduced and attacker heated")
	tick(120)
	check(e.scorch==4.0 and e.arts_down==4.0 and g.sui.detonations==1,"first heat burst")
	check(boss.heat==2 and not far.has("heat"),"aura limited by distance")
	tick(240)
	check(g.sui.detonations==2 and boss.scorch==4,"six stacks on a boss")
	var boss_pos=boss.p
	g.cast(1)
	check(boss.p==boss_pos and e.p!=g.player+Vector2(90,0),"I pulls regular enemies only")
	e.defense=999
	var old=e.hp
	g.attack()
	near(old-e.hp,g.attack_power(),"banquet attacks are arts")
	fresh(D.YU)
	e=dummy(60)
	g.cast(2)
	var start=g.player+Vector2.RIGHT*86
	var finish=g.player-Vector2.RIGHT*23
	var b={"p":finish,"style":"","ally":false}
	var hits=0
	for j in 2000:
		if g.sui.intercept(g,b,start):hits+=1
	check(hits>=330 and hits<=470,"wall intercepts about 20 percent, got "+str(hits))
	check(g.sui.across(start,finish) and not g.sui.across(start,start+Vector2.UP*50),"crossing only")
	g.attack()
	check(e.heat==1,"basic attack crossing the wall applies heat")
	for skip in ["dash","ally","javelin","parallel"]:
		g.dash_time=0.10 if skip=="dash" else 0.0
		b.ally=skip=="ally"
		b.style="javelin" if skip=="javelin" else ""
		var state=g.rng.state
		var from=finish if skip=="parallel" else start
		check(not g.sui.intercept(g,b,from) and g.rng.state==state,"no roll for "+skip)
	g.dash_time=0.11
	for i in 32:g.projectile(start,Vector2.LEFT,600,1,false,g.RED)
	g.hazards_tick(0.16)
	check(g.bullets.size()==32 and g.armor==g.max_armor,"wall cannot consume enemy bullets during dash")

func wang():
	for style in 3:
		fresh(D.WANG)
		var foe=dummy(100)
		g.sui.place(g,style,4 if style==2 else 2)
		var probe=g.sui.stones[0]
		g.sui.stones.resize(1)
		var limit=54.0 if style==2 else 48.0
		foe.p=probe.p+Vector2.RIGHT*(limit+foe.r)
		tick(14)
		check(g.sui.stones.size()==1,"falling stone cannot trigger early")
		foe.p.x+=0.1
		tick(2)
		check(g.sui.stones.size()==1,"outside trigger radius "+str(style))
		foe.p.x=probe.p.x+limit+foe.r
		tick(1)
		check(g.sui.stones.is_empty() and count_fx("go_hit")==1,"contact at exact radius "+str(style))
		if style==0:check(foe.slow>0 and foe.drain_left==4,"outer edge starts drain")
		if style==1:check(foe.go_slow>0 and foe.hp<foe.max,"outer edge triggers line")
	fresh(D.WANG)
	var small=dummy(145)
	g.sui.place(g,0,2)
	g.sui.stones.resize(1)
	var anchor=g.sui.stones[0].p
	small.r=10
	small.p=anchor+Vector2.RIGHT*59
	var large=dummy(0)
	large.r=32
	large.p=anchor+Vector2.DOWN*79
	tick(15)
	check(large.get("drain_left",0)==4 and small.get("drain_left",0)==0,"larger hitbox still reaches stone behind nearer miss")
	fresh(D.WANG)
	var core=dummy(120)
	g.sui.place(g,2,4)
	var stone=g.sui.stones[0]
	var edge=dummy(0)
	var outer=dummy(0)
	edge.p=stone.p+Vector2.RIGHT*(135.1+edge.r)
	outer.p=stone.p+Vector2.RIGHT*(135.3+outer.r)
	g.sui.trigger(g,stone,core)
	near(edge.max-edge.hp,stone.power,"O hit up to 2.6 bodies plus collision radius")
	near(outer.hp,outer.max,"O outside 2.6 bodies")
	near(g.fx.filter(func(f):return f.kind=="go_hit")[0].size,135.2,"O ink ring radius")
	fresh(D.WANG)
	for i in 3:g.cast(i)
	check(g.sui.stones.is_empty() and g.skill_cd==[0.0,0.0,0.0],"no pieces wasted without a foe")
	var first=dummy(237)
	g.attack()
	check(g.bullets.back().kind==g.Damage.PHYSICAL and g.bullets.back().style=="go_stone","basic black stone")
	g.cast(0)
	check(g.sui.stones.size()==2,"paired automatic placement")
	var a=g.sui.stones[0]
	var b=g.sui.stones[1]
	near(a.p.distance_to(b.p),g.sui.SPACING,"pieces on adjacent intersections")
	var original=first.p
	first.p+=Vector2(0,170)
	tick(24)
	check(first.hp==first.max and g.sui.stones.size()==2 and g.sui.stones[0].p==a.p,"settled stones do not home")
	first.p=original
	tick(1)
	check(first.slow>0 and first.drain_left==4 and g.sui.stones.is_empty(),"contact starts one drain")
	tick(240)
	near(first.max-first.hp,4*a.power,"four ticks, no double drain")
	fresh(D.WANG)
	first=dummy(212)
	var inline=dummy(341)
	var outside=dummy(212,-170)
	first.resistance=1.5
	g.cast(1)
	var amount=g.sui.stones[0].power
	tick(20)
	near(first.max-first.hp,amount*2/(1+0.5*0.88),"line bonus partially ignores arts resistance")
	near(inline.max-inline.hp,amount*2,"adjacent line continues through enemies")
	check(inline.go_slow>0 and outside.hp==outside.max,"line slow and width")
	fresh(D.WANG)
	first=dummy(277)
	g.cast(2)
	g.attack()
	check(g.sui.ammo==20 and g.sui.stones.is_empty() and g.attack_time==0,"ink opening blocks J, no early stones")
	tick(29)
	check(g.sui.serial==0 and g.sui.stones.is_empty(),"no wave before frame 30")
	tick(1)
	check(g.sui.ammo==16 and g.sui.stones.size()==4,"first four after half a second")
	for s in g.sui.stones:
		var grid=(s.p-g.CENTER)/g.sui.SPACING-Vector2.ONE*0.5
		check(grid.is_equal_approx(grid.round()),"placed on a glowing intersection")
	tick(38)
	check(g.sui.ammo==16 and g.sui.serial==1,"no early wave")
	tick(1)
	check(g.sui.ammo==12 and g.sui.serial==2,"second wave on beat")
	tick(117)
	check(g.sui.ammo==0 and g.sui.serial==5 and not g.attack_blocked(),"all twenty pieces deployed automatically")
	near(g.skill_cd[2],26.0,"cooldown does not decrease during deployment")
	tick(33)
	check(g.sui.stones.is_empty() and count_fx("go_hit")==20,"each stone triggers once")
	check(g.sui.fade_left==0.0,"board fades after the final wave")
	fresh(D.WANG)
	dummy(134)
	g.cast(2)
	tick(21)
	g.cast(2)
	tick(60)
	check(g.sui.serial==0 and g.sui.fade_left==0 and g.sui.progress==8,"cancel opening without a ghost wave")
	fresh(D.WANG)
	dummy(-527,-219)
	g.cast(2)
	tick(30)
	check(g.sui.stones.size()==4,"edge wave actually placed")
	for s in g.sui.stones:check(g.FIELD.has_point(s.p),"edge placement stays in room")
	g.cast(2)
	check(not g.attack_blocked() and g.sui.progress==8 and g.sui.ammo==0,"early close returns capped stock")
	g.cast(0)
	check(g.sui.progress==7 and g.sui.stones.size()==7,"one refund joins the next pair")
	g.enter_room(g.cell,g.CENTER)
	check(g.sui.stones.is_empty() and g.sui.progress==7,"no pieces leak to new rooms")

func saves():
	g.checkpoint.open(slot)
	for id in IDS:
		fresh(id)
		var foe=dummy(81)
		if id==D.SHU:g.hp=2
		g.cast(0)
		g.cast(1)
		g.cast(2)
		if id==D.DUSK:g.strike(foe,50000.0)
		tick(16)
		g.state="pause"
		var stopped=g.sui.snapshot()
		var buff=g.buffs.duplicate()
		g._physics_process(1.0)
		check(g.sui.snapshot()==stopped and g.buffs==buff,"pause preserves "+str(id))
		g.state="play"
		g.depth=2
		g.next_floor()
		var active=g.sui.snapshot()
		var cd=g.skill_cd.duplicate()
		g.checkpoint.open(slot)
		check(not g.checkpoint.failed and g.checkpoint.data.has("sui"),"load floor "+str(id))
		if g.checkpoint.failed:continue
		var bad=g.checkpoint.data.duplicate(true)
		bad.sui.progress=100
		check(not g.checkpoint.valid(bad),"reject excessive stacks")
		bad=g.checkpoint.data.duplicate(true)
		bad.sui.charges[0]=-1
		check(not g.checkpoint.valid(bad),"reject invalid charges")
		g.sui=null
		g.continue_run()
		check(g.selected==id and g.sui.snapshot()==active and g.skill_cd==cd,"restore exact role "+str(id))
		if id==D.LING:
			check(g.sui.split.size()==2 and g.sui.spirits.size()==2,"resume incomplete fusion")
			tick(32)
			check(g.sui.spirits.size()==3 and g.sui.merging==0,"resume reaches fused form at original time")
		if id==D.CHONGYUE:check(g.sui.progress==0,"no previous-floor mastery on reload")
	g.checkpoint.clear()
	g.checkpoint.path=""

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.checkpoint.path=""
	g.muted=true
	g.rng.seed=5117
	equipment()
	roster()
	nian()
	guard_arcs()
	thrusts()
	ranged_counters()
	dusk()
	summon_numbers()
	ling()
	xianjing()
	chongyue()
	shu()
	yu()
	wang()
	saves()
	print("Sui checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
