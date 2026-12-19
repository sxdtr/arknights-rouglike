extends "res://scripts/ursus/base.gd"

# Kind 3 is the armored front liner. Elites and leaders are always heavy.
const WEIGHTS=[1,2,1,4,1,2]
const LIMIT=4
const TRIGGER=0.21
var cables=[]
var pending=[]
var draw_time=0.0
var volley_mode=0
var spool=0.0
var fired=false

func _init():
	durations=[12.0,18.0,8.0]

func begin_floor(g):stop(g)
func valid_timers(timers):return super.valid_timers(timers) and timers[2]==0
func blocking(g):return g.buffs[2]>0

func label(g):
	if blocking(g):return ["雪崩击","束缚 %d / 4"%cables.size()]
	return ["深入骨髓","双发" if g.buffs[1]>0 else "重敌优先"]

func power_bonus(g):
	var bonus=0.08
	if g.buffs[0]>0:bonus+=1.0
	if g.buffs[1]>0:bonus+=0.90
	if blocking(g):bonus+=0.25
	return bonus

func reason(g,i):
	if i==2 and priority(g)==null:return "无目标"
	return ""

static func weight(e):
	if e.boss>=0:return 6
	return WEIGHTS[e.kind]+(2 if e.r>=23 else 0)

# Resolve ties by distance then spawn order. No shuffling between equal targets.
func priority(g,exclude=[]):
	var best=null
	var highest=-1
	var nearest=INF
	var pool=cables if not cables.is_empty() and exclude.is_empty() else g.enemies
	for e in pool:
		if e.hp<=0 or exclude.has(e):continue
		var rank=weight(e)
		var distance=e.p.distance_squared_to(g.player)
		if rank>highest or (rank==highest and distance<nearest):
			best=e
			nearest=distance
			highest=rank
	return best

func acquire(g,count):
	var picked=[]
	for j in count:
		var e=priority(g,picked)
		if e==null:break
		picked.append(e)
	return picked

func cast(g,i):
	start(g,i)
	if i==2:
		pending.clear()
		fired=false
		cables=acquire(g,LIMIT)
		for e in cables:
			e.tethered=true
			e.push=Vector2.ZERO
		g.motion.strike(g.aim,0.54)
		g.sound("shot",-12)
	else:
		g.add_effect("st_gild",g.player,g.tint,52,0.52)
		g.fx.back().mode=i

func release(g,e):
	e.erase("tethered")
	g.add_effect("st_reel",e.p+Vector2.UP*11,g.tint,18,0.24)

func drop_cables(g):
	for e in cables:release(g,e)
	cables.clear()

func trim_cables(g):
	for j in range(cables.size()-1,-1,-1):
		if cables[j].hp<=0:
			release(g,cables[j])
			cables.remove_at(j)

func stop(g):
	pending.clear()
	fired=false
	drop_cables(g)
	g.buffs[2]=0.0

func attack(g):
	fired=false
	volley_mode=2 if g.buffs[1]>0 else int(g.buffs[0]>0)
	pending=acquire(g,2 if volley_mode==2 else 1)
	if pending.is_empty():pending.append(null)
	draw_time=g.motion.duration*TRIGGER

func fire_bolts(g,overrun):
	var nozzle=g.Equipment.StudentGear.at_trigger(g,TRIGGER)
	for e in pending:
		if e!=null and e.hp<=0:continue
		var b=launch(g,e,g.attack_power(),g.Damage.PHYSICAL,970.0)
		fired=true
		b.style="harpoon"
		b.nozzle=nozzle
		b.origin=g.player
		b.mode=volley_mode
		b.r=5.0
		b.life=1.8
		# The trigger can fall between physics ticks. Advance the round by
		# just that fraction on its first sweep, including point-blank hits.
		b.delay=maxf(0.0,overrun)
	pending.clear()
	if fired:
		spool=fposmod(spool+0.72,TAU)
		g.sound("shot",-14)

func window(g,dt):
	if g.action_locked():
		stop(g)
		return
	if not pending.is_empty():
		draw_time-=dt
		if draw_time<=0.00001:fire_bolts(g,dt+draw_time)
	if not blocking(g):return
	trim_cables(g)
	if cables.is_empty():
		stop(g)
		return
	super.window(g,dt)

func pulse(g,i,beat):
	if i!=2 or cables.is_empty():return
	for e in cables:
		if e.hp<=0:continue
		shoot(g,e,g.skill_power(),3,g.player.direction_to(e.p).angle())
	g.sound("shot",-21)
	trim_cables(g)
	if cables.is_empty():
		# tick_status subtracts dt after this window. Credit cooldown only
		# for time after the fatal pulse, even across several beats.
		g.buffs[2]=maxf(0.0,beat-(durations[2]-g.buffs[2]))

func finish(g,i):
	if i==2:drop_cables(g)

func contact(g,b,e):
	shoot(g,e,b.power,b.mode,b.v.angle())

func shoot(g,e,power,mode,angle):
	var pierce=0.6 if weight(e)>=3 else 0.0
	g.strike(e,power,g.Damage.PHYSICAL,0,0,0,1.0,pierce)
	g.add_effect("st_pierce",e.p+Vector2.UP*12,g.tint,38 if mode else 25,0.32,"",angle)
	g.fx.back().mode=mode
