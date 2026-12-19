extends SceneTree
const D=preload("res://scripts/data.gd")
var g
var failures=0
var checks=0
var slot="user://ursus_%d.save"%OS.get_process_id()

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
	g.hurt_time=0.0
	g.enemies.clear()
	g.crates.clear()
	g.bullets.clear()
	g.player=g.CENTER

func foe(x=66,y=0):
	g.spawn(g.player+Vector2(x,y),1)
	var e=g.enemies.back()
	e.hp=100000.0
	e.max=e.hp
	e.defense=0.0
	e.resistance=1.0
	return e

func advance(seconds):
	for i in roundi(seconds*60):g.tick_status(1.0/60.0)

func talulah():
	fresh(D.TALULAH)
	g.cast(0)
	check(g.skill_cd[0]==0,"out of reach does not spend the finisher")
	var close=foe()
	var pair=foe(92,5)
	var rear=foe(-86)
	var atk=g.attack_power()
	g.attack()
	approx(close.max-close.hp,atk,"first sword strike")
	approx(close.heat,atk*0.11,"burn gauge")
	check(pair.hp==pair.max and rear.hp==rear.max,"base strike is single target")
	g.cast(0)
	approx(pair.max-pair.hp,atk*6,"arts cleave")
	check(pair.fear==3.0 and rear.get("fear",0)==0,"fear inside the impact only")
	g.attack()
	check(close.ignited==10 and close.heat==0 and g.sui.footprints.size()==1,"eight hits worth of burn start a trail")
	approx(close.max-close.hp,atk*8+224,"elemental detonation")
	close.resistance=1.45
	approx(g.damage_to(close,100,g.Damage.ARTS),80,"resistance reduced by 20 points")
	var before=close.hp
	advance(0.35)
	check(close.hp<before,"trail deals timed damage")
	fresh(D.TALULAH)
	var sniper=foe(258,0)
	var guard=foe(280,24)
	var enemy=foe(42,0)
	var taken=0
	for n in 5:
		g.cast(1)
		g.cast(1)
		check(g.sui.charges[1]==4-n and g.sui.progress==1,"repeated input cannot burn a second charge")
		taken+=g.sui.defend(g,1,sniper)
		check(g.sui.progress==0 and g.sui.stances.size()==n+1,"one stack per counter")
	check(taken<=1 and guard.hp<guard.max and enemy.hp==enemy.max,"ranged counter centres on attacker and mitigates damage")
	approx(g.attack_power(),4*atk,"five counter stacks")
	advance(7.1)
	check(g.sui.charges[1]==1 and g.sui.stances.is_empty(),"independent recharge and stack timers")
	fresh(D.TALULAH)
	var victim=foe(340,0)
	g.cast(2)
	var wave=g.bullets.duplicate()
	g.attack()
	g.cast(0)
	check(wave.size()==5 and g.bullets.size()==5 and g.skill_cd[0]==0,"channel excludes normal and first skill")
	approx(wave[0].power,atk*2.4*2.5,"channel damage")
	g.sui.contact(g,wave[0],victim)
	g.sui.contact(g,wave[1],victim)
	approx(victim.max-victim.hp,wave[0].power*1.15,"same wave splash attenuation")
	g.bullets.clear()
	advance(6.8)
	var over=g.bullets.filter(func(b):return b.mode==1)
	check(over.size()==13,"thirteen lanes fit in a centred room")
	var lanes=[]
	for b in over:
		check(not lanes.has(b.p.y) and g.FIELD.has_point(b.p),"overload uses separate viable lanes")
		lanes.append(b.p.y)
	g.cast(2)
	check(not g.attack_blocked() and g.buffs[2]==0 and g.sui.wave_clock==0 and g.skill_cd[2]>0,"interrupt a channel")
	g.bullets.clear()
	advance(2)
	check(g.bullets.is_empty(),"cancelled channel emits no stragglers")
	g.player=g.FIELD.position+Vector2(4,7)
	g.enemies.clear()
	foe(140,1)
	g.sui.emit_wave(g,true)
	check(g.bullets.size()>0 and g.bullets.size()<13,"wall clips parallel lanes")
	for b in g.bullets:check(g.FIELD.has_point(b.p),"no lane outside arena")

func toska():
	fresh(D.TOSKA)
	var atk=g.attack_power()
	var e=foe()
	for i in 3:check(not g.sui.automatic(i),"all slots are manual")
	advance(40)
	check(g.buffs==[0.0,0.0,0.0] and g.skill_cd==[0.0,0.0,0.0] and not g.sui.snow and not g.sui.progress,"no automatic activation on initial readiness")
	g.cast(1)
	approx(g.attack_rate(),1.50,"hand-triggered second skill")
	advance(12.0)
	check(g.buffs[1]>0 and g.skill_cd[0]==0 and g.skill_cd[2]==0 and g.sui.progress==0 and g.buffs[2]==0,"haste never activates slots one and three")
	g.attack()
	g.hazards_tick(0.16,g.player)
	check(e.winter==6.0 and not g.sui.snow,"snow shot follows activation")
	advance(6.1)
	approx(e.max-e.hp,atk*(1.0+6*0.8),"all six winter ticks")
	advance(29)
	check(g.buffs==[0.0,0.0,0.0] and g.skill_cd==[0.0,0.0,0.0] and g.sui.progress==0 and not g.sui.snow,"no retrigger after recharge")
	g.cast(0)
	check(g.sui.progress==1 and g.sui.barrier==0,"seal waits for a hit")
	var vitals=g.hp+g.armor
	g.hurt(1,false,false,false,e)
	check(g.sui.progress==0 and g.sui.barrier==1 and e.stun==3 and g.hp+g.armor==vitals,"reactive barrier, one stun, no lost pip")
	advance(11.0)
	check(g.sui.barrier==0 and g.sui.guard_time==0,"barrier decays")
	fresh(D.TOSKA)
	for x in [77,153,229,305,410]:foe(x)
	g.cast(2)
	g.attack()
	check(g.bullets.size()==4 and g.bullets.all(func(b):return b.style=="ursus" and b.mode==2 and b.kind==g.Damage.PHYSICAL),"four individually locked arrows")
	g.hazards_tick(0.50,g.player)
	for target in g.enemies.slice(0,4):
		approx(target.max-target.hp,atk*2.2,"one arrow per target")
		check(target.stun==0.5 and target.winter==6.0,"winter and stun")
	check(g.enemies[4].hp==g.enemies[4].max and g.sui.spring==0,"no fifth arrow or unprompted buff")
	g.cast(1)
	approx(g.attack_power(),atk*2.2,"a second manual skill calls spring")
	advance(7.5)
	approx(g.attack_power(),atk*1.6,"spring fades continuously")
	advance(40)
	check(g.sui.spring==0 and g.buffs==[0.0,0.0,0.0] and g.skill_cd==[0.0,0.0,0.0] and not g.sui.progress,"post-spring idle")

func hellagur():
	fresh(D.HELLAGUR)
	g.cast(0)
	g.attack()
	check(g.sui.progress==1,"missing preserves the new moon")
	var e=foe()
	var atk=g.attack_power()
	g.attack()
	approx(e.max-e.hp,1.75*atk,"opener")
	g.tick_status(0.125)
	approx(e.max-e.hp,3.5*atk,"timed return stroke")
	check(g.sui.progress==0 and g.sui.echoes.is_empty(),"new moon spent once")
	g.hp=2
	approx(g.attack_rate(),2,"haste cap at low HP")
	g.cast(1)
	approx(g.attack_power(),atk*1.8,"waxing moon")
	for j in 5:
		g.attack()
		g.tick_status(0.13)
	check(g.hp==3,"ten contacts restore one pip")
	var dodges=0
	for j in 240:if g.sui.dodge(g):dodges+=1
	check(dodges>=159 and dodges<205,"physical dodge sample "+str(dodges))
	g.attack()
	g.end_sequence()
	check(g.sui.echoes.is_empty(),"ice or stun interrupts the second stroke")
	fresh(D.HELLAGUR)
	for x in [140,153,195,209]:foe(x)
	g.attack()
	check(g.enemies[0].hp==g.enemies[0].max,"outside normal reach")
	g.cast(2)
	g.attack()
	for target in g.enemies.slice(0,3):approx(target.max-target.hp,atk*2.0,"full moon reaches three targets")
	check(g.enemies[3].hp==g.enemies[3].max,"three-target cap")

func dominion():
	fresh(D.DOMINION)
	var atk=g.attack_power()
	var a=foe()
	var b=foe(-81)
	var far=foe(251)
	g.attack()
	check(a.hp==a.max-atk and b.hp==b.max-atk and far.hp==far.max,"domain ignores facing and respects radius")
	g.cast(0)
	approx(g.attack_rate(),1.8,"first skill haste")
	advance(1.01)
	approx(a.max-a.hp,atk*1.13,"passive domain tick")
	check(a.slow==5 and a.checked and not far.get("checked",false),"first entry slows")
	a.slow=0.0
	a.p=g.player+Vector2.RIGHT*233
	g.tick_status(0.02)
	a.p=g.player+Vector2.LEFT*72
	g.tick_status(0.02)
	check(a.slow==0,"leaving and re-entering does not reapply halt")
	g.cast(2)
	g.sui.defend(g,1,far)
	check(g.sui.tiles.size()==4 and g.sui.inside(g,far.p+Vector2.RIGHT*52,0),"cross-shaped extension at the source")
	var extra=foe(303,0)
	g.attack()
	check(extra.hp<extra.max and g.sui.tiles.size()==4,"attack reaches extended tiles")
	g.sui.defend(g,1,a)
	check(g.sui.tiles.size()==4,"one spread per half-second")
	advance(12.1)
	check(g.sui.tiles.is_empty() and not g.sui.inside(g,extra.p,0),"temporary domain closes exactly once")
	var old=b.hp
	g.take_points(99)
	check(b.stun==5 and b.hp<old,"fall burst")
	var left=b.hp
	g.sui.on_fall(g)
	check(b.hp==left,"one death burst")

func domain_floors():
	fresh(D.DOMINION)
	var atk=g.attack_power()
	var size=g.sui.radius(g)
	check(g.sui.progress==0 and not g.sui.enhanced(g),"no second-skill carry from another run")
	g.cast(1)
	g.cast(1)
	check(g.sui.progress==1 and g.buffs[1]==10 and g.sui.radius(g)>size,"only a successful first cast counts")
	approx(g.attack_power(),atk*1.75,"first use power")
	approx(g.attack_rate(),1.0,"first use grants no permanent speed")
	g.enter_room(Vector2i.ZERO,g.CENTER)
	check(g.sui.progress==1 and g.buffs[1]==10,"entering a room preserves the first use")
	g.tick_status(10)
	check(g.sui.progress==1 and not g.sui.enhanced(g) and g.sui.radius(g)==size,"temporary use expires without losing count")
	g.cast(1)
	check(g.sui.progress==1,"blocked shortcut during cooldown")
	g.tick_status(16)
	g.cast(1)
	g.enter_room(Vector2i.ZERO,g.CENTER)
	g.tick_status(61)
	check(g.sui.progress==2 and g.buffs[1]==0 and g.skill_cd[1]==0 and g.sui.enhanced(g),"second use persists between rooms without fake timer")
	check(g.sui.label(g)[1]=="本层常驻" and g.sui.reason(g,1)=="本层常驻","passive state visible")
	approx(g.attack_power(),atk*1.75,"floor-long power")
	approx(g.attack_rate(),1.3,"floor-long speed")
	check(g.sui.radius(g)>size,"floor-long radius")
	g.cast(1)
	check(g.sui.progress==2 and g.skill_cd[1]==0,"no third activation")
	g.cast(2)
	g.depth+=1
	g.next_floor()
	check(g.sui.progress==0 and g.sui.reason(g,1)=="" and g.buffs[1]==0 and g.buffs[2]==12,"floor change removes only the second skill")
	approx(g.attack_power(),atk*2.0,"ultimate survives the move")
	check(g.checkpoint.data.ursus.progress==0,"reset occurs before the floor save")
	g.checkpoint.open(slot)
	g.continue_run()
	g.tick_status(30)
	check(g.sui.progress==0 and g.sui.radius(g)==size and not g.sui.enhanced(g),"new floor resumes without prior permanent effect")
	approx(g.attack_power(),atk,"power reset")
	approx(g.attack_rate(),1.0,"speed reset")
	g.cast(1)
	g.tick_status(2)
	var cooldown=g.skill_cd[1]
	g.depth+=1
	g.next_floor()
	check(g.sui.progress==0 and g.buffs[1]==0 and g.skill_cd[1]==cooldown,"discard a partial count at new floor; keep cooldown")
	g.tick_status(cooldown)
	g.cast(1)
	check(g.sui.progress==1 and g.buffs[1]==10,"casts on two floors do not combine")
	g.tick_status(26)
	g.cast(1)
	check(g.sui.progress==2,"rearm on the new floor")
	g.start_run(D.DOMINION,false,true)
	check(g.sui.progress==0 and g.training.active,"training resets the floor counter")

func viy():
	fresh(D.VIY)
	advance(5)
	check(g.sui.progress==9,"idle storage is capped at three clusters")
	var first=foe(120)
	var atk=g.attack_power()
	g.attack()
	check(g.bullets.size()==4 and g.sui.progress==0 and g.bullets.filter(func(b):return b.mode==3).size()==3,"three clusters plus one base projectile")
	g.hazards_tick(0.25,g.player)
	approx(first.max-first.hp,10*atk,"converted energy keeps triple damage")
	check(first.layers==3 and first.inscribed==5 and g.sui.focus(g)==null,"capped etch excludes foe")
	g.tick_status(1.2)
	var life=first.hp
	approx(first.max-life,10*atk+3*g.hero[7]*0.35,"three layers tick together")
	g.attack()
	check(g.bullets.is_empty() and g.sui.progress>0,"wait and store while target marked")
	var fresh_target=foe(199,15)
	check(is_same(g.sui.focus(g),fresh_target),"prefer a fresh target")
	g.cast(0)
	check(g.attack_rate()>=2,"first skill speeds storage")
	g.tick_status(3.81)
	check(first.inscribed==0,"mark expires")
	fresh(D.VIY)
	foe()
	g.cast(1)
	g.sui.progress=8
	g.attack()
	check(g.sui.stacks==9,"ordinary, extra and converted projectiles each advance the second skill")
	approx(g.attack_power(),g.hero[7]*2.35,"stacked attack")
	g.tick_status(10.2)
	check(g.sui.stacks==0,"blood stacks end on time")
	fresh(D.VIY)
	g.cast(2)
	advance(20)
	check(g.buffs[2]==27 and g.skill_cd[2]==27,"ammo does not count down as seconds")
	var left=foe(89,0)
	var other=foe(160,0)
	var third=foe(204,22)
	g.attack()
	check(g.bullets.size()==1 and g.bullets[0].links==9 and g.buffs[2]==18,"nine rounds paid for nine links")
	g.hazards_tick(0.14,g.player)
	check(left.hp<left.max and other.hp==other.max and g.sui.relays.size()==1,"first hit only")
	g.tick_status(0.25)
	check(other.hp<other.max and third.hp==third.max and g.sui.relays[0].left==8,"first leap chooses a different foe")
	g.tick_status(0.25)
	check(third.hp<third.max,"unvisited targets have priority")
	g.tick_status(1.76)
	check(g.sui.relays.is_empty() and g.fx.filter(func(f):return f.kind=="us_relay").size()==9,"nine separate impacts including after frame skips")
	g.cast(2)
	check(g.buffs[2]==0 and g.skill_cd[2]==27,"early recall")
	fresh(D.VIY)
	var boss=foe()
	g.cast(2)
	g.sui.progress=9
	g.attack()
	g.hazards_tick(0.14,g.player)
	advance(5.55)
	check(boss.inscribed==0 and g.sui.focus(g)==boss,"repeated jumps cannot extend a full mark")
	g.buffs[2]=2.0
	g.sui.progress=5
	g.attack()
	check(g.buffs[2]==0 and g.sui.progress==3 and g.bullets.back().links==2,"last two rounds leave the other three energy stored")

func resume(id):
	fresh(id)
	var e=foe(77)
	for i in 3:g.cast(i)
	if id==D.TALULAH or id==D.TOSKA:g.sui.defend(g,1,e)
	g.tick_status(0.65)
	g.depth=2
	g.next_floor()
	var original=g.sui.snapshot()
	var saved_buffs=g.buffs.duplicate()
	g.checkpoint.open(slot)
	var record=g.checkpoint.data
	check(record.has("ursus") and g.checkpoint.valid(record),"valid floor snapshot "+str(id))
	if not record.has("ursus"):return
	for key in ["healing","progress"]:
		var bad=record.duplicate(true)
		bad.ursus[key]=-1
		check(not g.checkpoint.valid(bad),"negative resource rejected "+key)
	var mixed=record.duplicate(true)
	mixed.higashi=mixed.ursus
	check(not g.checkpoint.valid(mixed),"more than one faction state")
	mixed.erase("higashi")
	mixed.erase("ursus")
	check(not g.checkpoint.valid(mixed),"missing operator state")
	var bad=record.duplicate(true)
	match id:
		D.TALULAH:bad.ursus.stances=[7.0]
		D.TOSKA:bad.ursus.guard=0.0
		D.HELLAGUR:bad.buffs[1]=8.5
		D.DOMINION:
			bad.buffs[1]=5.0
			bad.ursus.progress=2
		D.VIY:bad.buffs[2]=5.75
	check(not g.checkpoint.valid(bad),"bad skill resource "+str(id))
	g.start_run(D.VIY,false,true)
	g.continue_run()
	check(g.selected==id and g.depth==2 and g.sui.snapshot()==original and g.buffs==saved_buffs,"restore after leaving training "+str(id))

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.muted=true
	g.rng.seed=14071
	g.checkpoint.open(slot)
	for pos in g.Halls.ROOMS.ursus.operators.values():
		check(pos.y+19<658,"selected halo stays clear of the instructions")
	talulah()
	toska()
	hellagur()
	dominion()
	domain_floors()
	viy()
	for id in g.Sui.URSUS:resume(id)
	g.checkpoint.clear()
	print("Ursus: ",checks," checks. Failures: ",failures)
	quit(int(failures>0))
