extends SceneTree
const D=preload("res://scripts/data.gd")
var g
var failures=0
var checks=0
var slot="user://higashi_%d.save"%OS.get_process_id()

func check(ok,detail):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",detail)

func approx(a,b,detail):
	check(absf(a-b)<0.001,detail+" "+str([a,b]))

func _initialize():call_deferred("run")

func fresh(id):
	g.start_run(id)
	g.hurt_time=0
	g.enemies.clear()
	g.crates.clear()
	g.bullets.clear()

func victim(x=60,y=0,life=10000.0):
	g.spawn(g.player+Vector2(x,y),1)
	var e=g.enemies.back()
	e.hp=life
	e.max=life
	e.defense=0.0
	e.resistance=1.0
	return e

func saga():
	fresh(D.SAGA)
	var base=g.attack_power()
	var coins=g.coins
	var front=victim()
	var back=victim(-70)
	for style in ["","javelin"]:
		g.projectile(g.player+Vector2(40,0),Vector2.LEFT,500,1,false,Color.WHITE)
		g.bullets.back().style=style
	g.attack()
	check(g.bullets.size()==1 and g.bullets[0].style=="javelin","slash preserves Patriot javelin")
	approx(front.max-front.hp,base,"front hit")
	check(back.hp==back.max,"rear not hit")
	g.cast(0)
	approx(g.attack_power(),base*1.35,"rally")
	g.tick_status(7.0)
	g.cast(1)
	approx(g.attack_power(),base*1.35,"does not stack")
	approx(g.sui.spirit,4.0,"rally refreshed")
	approx(back.max-back.hp,base*1.35*4,"expel behind")
	g.cast(1)
	g.cast(1)
	var last=back.hp
	g.cast(1)
	check(g.sui.charges[1]==0 and back.hp==last,"only three charges")
	g.tick_status(8.0)
	check(g.sui.charges[1]==1 and g.coins==coins,"first recharge, no economy effect")
	approx(g.attack_power(),base,"attack returns to normal")
	fresh(D.SAGA)
	for n in 7:victim(40+n*8)
	var far=victim(260)
	g.enemies[0].hp=1100
	g.enemies[1].hp=1100
	g.enemies[1].boss=0
	g.cast(1)
	check(g.enemies[0].hp<=0 and g.enemies[1].hp>0,"execute only ordinary targets")
	check(g.enemies[5].hp<g.enemies[5].max and g.enemies[6].hp==g.enemies[6].max and far.hp==far.max,"six closest targets")
	fresh(D.SAGA)
	var half=victim(137)
	half.hp=4000
	g.attack()
	check(half.hp==4000,"outside normal reach")
	g.cast(2)
	approx(g.attack_power(),base*2.65,"anger with rally")
	g.attack()
	approx(4000-half.hp,base*2.65*2,"second cut on low HP at extended range")
	g.tick_status(10)
	approx(g.attack_power(),base,"anger ends")

func saga_effects():
	fresh(D.SAGA)
	g.aim=Vector2.RIGHT
	g.attack()
	var slash=g.motion.guard_arc.trail
	check(slash.kind=="east_sweep" and not slash.contact and not slash.boost,"miss keeps the blade but has no hit leaves")
	fresh(D.SAGA)
	var healthy=victim(84)
	var wounded=victim(120,20)
	wounded.hp=4000
	g.cast(2)
	check(g.sui.gesture==2 and g.fx.any(func(f):return f.kind=="east_rally" and f.boost),"anger ignition")
	g.attack()
	slash=g.motion.guard_arc.trail
	check(g.sui.gesture==-1 and slash.contact and slash.boost and g.sui.empowered_cut,"empowered blade and connected sweep")
	var cuts=g.fx.filter(func(f):return f.kind=="east_maple")
	check(cuts.size()==2 and not cuts[0].second and cuts[1].second,"follow-up flare only on second strike")
	approx(4000-wounded.hp,2.0*(healthy.max-healthy.hp),"damage follows actual second strike")
	fresh(D.SAGA)
	var base=g.attack_power()
	for i in 6:
		var p=Vector2.from_angle(i*TAU/6)*90
		victim(p.x,p.y)
	for i in 3:g.cast(1)
	check(g.sui.gesture==1 and g.fx.filter(func(f):return f.kind=="east_cross").size()==1,"successive charges renew the cross")
	var seals=g.fx.filter(func(f):return f.kind=="east_verdict")
	check(seals.size()==6,"one seal per target")
	for e in g.enemies:
		check(seals.filter(func(f):return is_same(f.foe,e)).size()==1,"moving target keeps its own seal")
		approx(e.max-e.hp,base*1.35*4.0*3,"all three strikes counted")
	var labels=g.fx.filter(func(f):return f.kind=="num")
	check(labels.size()==18,"rapid charges keep the damage numbers")
	for label in labels:
		var p=label.p-g.player
		check(absf(p.x)>=51 or p.y<=-103 or p.y>=36,"keep numbers off the face")

func haruka():
	fresh(D.HARUKA)
	var base=g.attack_power()
	var enemy=victim()
	g.attack()
	check(g.bullets.size()==1 and g.bullets[0].kind==g.Damage.ARTS,"arts shot")
	g.hazards_tick(0.09,g.player)
	check(enemy.hp<enemy.max,"bubble projectile connects")
	g.cast(0)
	approx(g.attack_rate(),1.6,"night festival haste")
	var total=0
	for n in 10:total+=g.sui.defend(g,1,enemy)
	check(total==7 and g.sui.bubbles==1,"fractional ward and automatic renewal")
	g.hp-=1
	for n in 15:g.attack()
	check(g.hp==g.max_hp,"fractional healing")
	g.tick_status(8.0)
	check(g.sui.bubbles==0,"bubble expires")
	fresh(D.HARUKA)
	for n in 4:victim(60+n*15)
	g.cast(1)
	g.attack()
	approx(g.enemies[2].max-g.enemies[2].hp,base*1.5,"healing attack")
	check(g.enemies[3].hp==g.enemies[3].max and g.sui.bubbles==2,"two bubbles, three targets")
	g.tick_status(25.0)
	check(g.sui.bubbles==0,"first duet ends")
	g.cast(1)
	g.tick_status(60.0)
	approx(g.attack_power(),base*1.4,"permanent duet")
	check(g.sui.bubbles==2 and g.sui.reason(g,1)!="","second activation stays active")
	fresh(D.HARUKA)
	enemy=victim()
	g.cast(2)
	g.hurt(1,false,false,false,enemy)
	check(enemy.stun==4.0 and g.sui.bubbles==0,"four second lift on incoming strike")
	g.tick_status(4.1)
	approx(enemy.max-enemy.hp,4*0.8*1.55*base,"four pulses, including final tick")
	g.attack()
	enemy=victim(104)
	enemy.boss=0
	g.hurt_time=0
	g.hurt(1,false,false,false,enemy)
	check(enemy.stun==2.0,"half duration for bosses")

func haruka_floors():
	fresh(D.HARUKA)
	var base=g.attack_power()
	g.cast(1)
	g.cast(1)
	check(g.sui.progress==1 and g.buffs[1]==9.0,"duet counts only successful casts")
	g.enter_room(Vector2i.ZERO,g.CENTER)
	check(g.sui.progress==1 and g.sui.bubbles==2,"a room change keeps the first duet")
	g.tick_status(9.0)
	check(not g.sui.duet(g.buffs) and g.sui.progress==1,"first duet ends after nine seconds")
	g.tick_status(16.0)
	g.cast(1)
	g.enter_room(Vector2i.ZERO,g.CENTER)
	g.tick_status(30.0)
	check(g.sui.progress==2 and g.sui.duet(g.buffs),"second duet lasts across rooms")
	check(g.sui.label(g)[1]=="本层常驻","show that the permanent effect lasts one floor")
	approx(g.attack_power(),base*1.4,"duet grants attack on this floor")

	# A pre-1.0.6 floor checkpoint can contain a previous floor's permanent duet.
	g.checkpoint.capture(g)
	g.checkpoint.open(slot)
	check(g.checkpoint.data.higashi.progress==2,"old permanent record is readable")
	g.continue_run()
	check(g.sui.progress==0 and g.sui.bubbles==0 and g.sui.reason(g,1)=="","old duet clears on floor entry")
	approx(g.attack_power(),base,"no bonus from an old save")

	fresh(D.HARUKA)
	g.cast(1)
	g.tick_status(1.0)
	var cooldown=g.skill_cd[1]
	g.depth+=1
	g.next_floor()
	check(g.sui.progress==0 and g.buffs[1]==0 and g.sui.bubbles==0,"partial duet clears with the floor")
	check(g.skill_cd[1]==cooldown,"floor transition preserves remaining cooldown")
	check(g.checkpoint.data.higashi.progress==0 and g.checkpoint.data.buffs[1]==0,"reset before checkpoint")
	g.tick_status(cooldown)
	g.cast(1)
	check(g.sui.progress==1 and g.buffs[1]==9.0,"first casts on different floors do not combine")
	approx(g.attack_power(),base,"new floor needs a second cast")
	g.tick_status(25.0)
	g.cast(1)
	g.cast(2)
	g.sui.ward=0.25
	g.sui.healing=0.5
	g.depth+=1
	g.next_floor()
	check(g.sui.progress==0 and not g.sui.duet(g.buffs) and g.sui.reason(g,1)=="","permanent duet clears and unlocks")
	check(g.sui.label(g)[1]=="栖萤 0 / 2","display zero on the new floor")
	approx(g.attack_power(),base*1.55,"only festival attack remains")
	check(g.sui.bubbles==1 and g.buffs[2]==10.0,"keep one bubble for an active festival")
	check(g.sui.ward==0.25 and g.sui.healing==0.5,"independent fractions survive")
	g.checkpoint.open(slot)
	g.continue_run()
	check(g.depth==3 and g.sui.progress==0 and g.sui.bubbles==1,"resume fresh floor without duet")
	g.tick_status(11.0)
	g.cast(1)
	g.tick_status(25.0)
	g.cast(1)
	check(g.sui.progress==2 and g.sui.bubbles==2,"duet can become permanent again")
	approx(g.attack_power(),base*1.4,"renewed duet after continue")

func mizuki():
	fresh(D.MIZUKI)
	var base=g.attack_power()
	g.cast(0)
	g.attack()
	g.cast(0)
	check(g.sui.progress==1 and g.sui.charges[0]==2,"miss keeps empowered hit, no double arming")
	var high=victim()
	var low=victim(-60,0,5000)
	var far=victim(203)
	g.attack()
	approx(high.max-high.hp,base*3,"empowered wave")
	approx(low.max-low.hp,base*4.5,"bonus arts on lowest hp")
	check(far.hp==far.max and g.sui.progress==0,"normal radius, consumes one")
	var middle=victim(0,85,7000)
	g.cast(1)
	g.attack()
	check(low.bind==1.3 and middle.bind==1.3 and not high.has("bind"),"bind two lowest")
	g.tick_status(1.31)
	check(low.bind==0 and middle.bind==0,"roots expire")
	fresh(D.MIZUKI)
	for n in 4:victim(170+n*5,0,8000+n*10)
	g.cast(2)
	g.attack()
	check(g.enemies[2].stun==1 and g.enemies[3].stun==0 and g.enemies[3].hp<g.enemies[3].max,"tide radius and stun cap")
	check(g.sui.drain==0,"no cost for three or more enemies")
	g.enemies.resize(1)
	for n in 2:g.attack()
	check(g.hp==g.max_hp-1 and g.sui.drain==20,"fractional cost")
	for n in 12:g.attack()
	check(g.hp==1,"last pip preserved")

func resume(id):
	fresh(id)
	for i in 3:g.cast(i)
	g.tick_status(0.75)
	var original=g.sui.snapshot()
	if id==D.HARUKA:
		# The other two skills overlap here and can keep only one bubble.
		original.progress=0
		original.bubbles=1
	g.depth=2
	g.next_floor()
	g.checkpoint.open(slot)
	var record=g.checkpoint.data
	check(record.has("higashi") and g.checkpoint.valid(record),"valid save "+str(id))
	if not record.has("higashi"):return
	var bad=record.duplicate(true)
	bad.higashi[["spirit","ward","drain"][id-D.SAGA]]=-1
	check(not g.checkpoint.valid(bad),"reject invalid partial state")
	bad.erase("higashi")
	check(not g.checkpoint.valid(bad),"reject missing role state")
	g.start_run(id,false,true)
	g.continue_run()
	check(g.selected==id and g.depth==2 and g.sui.snapshot()==original,"restore via training "+str(id))

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.muted=true
	g.rng.seed=3137
	g.checkpoint.open(slot)
	saga()
	saga_effects()
	haruka()
	haruka_floors()
	mizuki()
	for id in [D.SAGA,D.HARUKA,D.MIZUKI]:resume(id)
	g.checkpoint.clear()
	print("Higashi: ",checks," checks. Failures: ",failures)
	quit(int(failures>0))
