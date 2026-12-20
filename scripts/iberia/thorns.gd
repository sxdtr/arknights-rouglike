extends "res://scripts/iberia/base.gd"

const MELEE=STEP*1.9
const DISTANCE=STEP*7
const EXTENDED=STEP*11
const RETURN=0.60
var quiet=0.0
var guard=0.0
var counter=0.0

func _init():
	durations=[12.0,12.0,15.0]
	progress_limit=2

func snapshot():
	var s=super.snapshot()
	s.guard=guard
	s.quiet=quiet
	return s

func load_snapshot(record):
	if not super.load_snapshot(record) or not scalar(record,"guard",1.0) or record.guard>=1.0 or not scalar(record,"quiet",2.0):return false
	guard=record.guard
	quiet=record.quiet
	return true

func valid_timers(timers):
	return super.valid_timers(timers) and (timers[2]==0.0 or progress==1)

func begin_floor(g):
	progress=0
	g.buffs[2]=0.0
	counter=0.0

func reason(_g,i):return "本层常驻" if i==2 and progress==2 else ""
func label(_g):return ["至高之术","本层常驻" if progress==2 else "手动  %d / 2"%progress]
func blocking(g):return g.buffs[1]>0
func mastery(g):return 2 if progress==2 else int(g.buffs[2]>0)
func reach(g):return EXTENDED if mastery(g)>0 else DISTANCE
func power_bonus(g):
	return (1.0 if g.buffs[0]>0 else 0.0)+(0.60 if blocking(g) else 0.0)+0.60*mastery(g)
func rate(g,value):return value+0.25*mastery(g)

func cast(g,i):
	start(g,i)
	if i==2:
		progress+=1
		if progress==2:
			g.buffs[2]=0.0
			g.skill_cd[2]=0.0
	if i==1:counter=0.0
	flash(g,"crown",g.player,66,0.56,g.aim.angle(),i+int(i==2 and progress==2))

func poison(g,e):
	if e.hp<=0:return
	if e.get("venom",0.0)<=0:e.venom_tick=1.0
	e.venom=3.0
	var ranged=e.kind not in [0,3] or e.boss>=0
	e.venom_power=g.attack_power()*(0.36 if ranged else 0.18)
	flash(g,"ink",e.p,33,0.34,g.aim.angle())

func attack(g):
	quiet=0.0
	var e=g.nearest(g.player)
	var rank=mastery(g)
	var enemies=cut(g,MELEE,"saber",rank)
	if e!=null and e in enemies:
		g.strike(e,g.attack_power(),g.Damage.PHYSICAL)
		poison(g,e)
		return
	if e!=null and g.player.distance_to(e.p)>reach(g)+e.r:e=null
	var b=missile(g,e,g.attack_power()*(1.0 if rank>0 else 0.80),g.Damage.PHYSICAL,970.0,3+rank)
	b.life=reach(g)/970.0

func contact(g,b,e):
	g.strike(e,b.power,b.kind)
	poison(g,e)

func retaliate(g,attacker):
	if counter>0.00001 or not blocking(g) or g.action_locked():return
	var targets=near(g,g.player,reach(g))
	if targets.is_empty():return
	var who=attacker if attacker is Dictionary and attacker.get("hp",0)>0 else targets[0]
	var axis=g.player.direction_to(who.p)
	if axis.is_zero_approx():axis=g.aim
	counter=RETURN
	if absf(axis.x)>0.025:g.facing=signf(axis.x)
	g.motion.strike(axis,0.32)
	flash(g,"retort",g.player,54,0.34,axis.angle())
	var n=0
	for e in targets:
		if (e.p-g.player).dot(axis)<0:continue
		var b=missile(g,e,g.skill_power(),g.Damage.PHYSICAL,900.0,6)
		b.delay=0.0
		n+=1
		if n==4:break
	g.sound("shot",-14)

func defend(g,loss,_attacker):
	if not blocking(g):return loss
	guard+=loss*(1.0-1.0/2.10)
	var saved=floori(guard+0.000001)
	guard=maxf(0.0,guard-saved)
	return maxi(0,loss-saved)

func advance(g,dt):
	counter=maxf(0.0,counter-dt)
	var rest=maxf(0.0,quiet+dt-2.0)
	quiet=minf(2.0,quiet+dt)
	if rest>0:mend(g,rest*g.max_hp*0.035)
	for e in g.enemies:
		if e.hp<=0 or e.get("venom",0.0)<=0:continue
		e.venom_tick-=minf(e.venom,dt)
		e.venom=maxf(0.0,e.venom-dt)
		while e.venom_tick<=0.00001 and e.hp>0:
			e.venom_tick+=1.0
			g.strike(e,e.venom_power,g.Damage.ARTS)
			flash(g,"ink",e.p,21,0.27,e.phase,1)
		if e.venom<0.00001:
			e.erase("venom")
			e.erase("venom_tick")
			e.erase("venom_power")
