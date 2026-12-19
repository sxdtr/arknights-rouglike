extends "res://scripts/siracusa/base.gd"

const REACH=2.3*STEP
const TIDE=4.0*STEP
var drain=0
func _init():
	durations=[0.0,9.0,10.0]
	progress_limit=1
	reserve(0,3)

func snapshot():
	var data=super.snapshot()
	data.drain=drain
	return data

func load_snapshot(data):
	if not super.load_snapshot(data):return false
	var amount=data.get("drain")
	if not amount is int or amount<0 or amount>=100:return false
	drain=amount
	return true

func reason(_g,i):return "已蓄力" if i==0 and progress==1 else ""
func power_bonus(g):return (0.30 if g.buffs[1]>0 else 0.0)+(1.50 if g.buffs[2]>0 else 0.0)
func rate(g,value):return value*1.75 if g.buffs[1]>0 else value
func label(g):
	return ["唤醒  %d / 3"%charges[0],"已蓄力" if progress==1 else ("撑伞" if g.buffs[2]>0 else "收伞")]

func cast(g,i):
	if i==0:progress=1
	start(g,i)
	g.add_effect("east_pool",g.player,g.tint,[46.0,REACH,TIDE][i],0.5)

func advance(g,dt):
	for e in g.enemies:
		if g.squad==null and e.get("bind",0)>0:e.bind=maxf(0,e.bind-dt)

func attack(g):
	var prison=g.buffs[1]>0
	var mirror=g.buffs[2]>0
	var wake=progress==1
	var radius=TIDE if mirror else REACH
	var targets=near(g,g.player,radius)
	targets.sort_custom(func(a,b):return a.hp<b.hp)
	var power=g.attack_power()
	var art=g.skill_power()
	var kind=3 if mirror else (2 if prison else (1 if wake else 0))
	g.add_effect("east_tide",g.player,g.tint,radius,minf(0.46,g.attack_time+0.08),"",g.aim.angle())
	g.fx.back().mode=kind
	g.fx.back().wake=wake
	g.sound("cast",-19)
	for c in g.crates.duplicate():
		if c.distance_to(g.player)<=radius+22:g.break_box(c)
	if targets.is_empty():return
	progress=0
	for n in targets.size():
		var e=targets[n]
		var extra=0.0
		if wake and n==0:extra=1.5
		if prison and n<2:
			extra=maxf(extra,0.5)
			e.bind=maxf(e.get("bind",0),1.3*g.ctrl_scale())
		if mirror and n<3:
			extra=maxf(extra,0.5)
			e.stun=maxf(e.stun,g.ctrl_scale())
		g.strike(e,power*(3.0 if wake else 1.0))
		if extra>0 and e.hp>0:g.strike(e,art*extra,g.Damage.ARTS)
		g.add_effect("east_splash",e.p,g.tint,28 if extra>0 else 18,0.31)
	if mirror and targets.size()<3 and not g.training.active:
		# Accumulate fractions of one pip across swings, including after loading.
		drain+=12*g.max_hp
		var loss=mini(g.hp-1,floori(drain/100.0))
		drain%=100
		if loss>0:
			g.hp-=loss
			g.add_effect("num",g.player+Vector2.UP*58,Color("ff727f"),18,0.5,"-%d"%loss)
