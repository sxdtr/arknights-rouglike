extends "res://scripts/siracusa/base.gd"

# Timings are tied to the contact pose, never to the render frame rate.
const CONTACT=0.43
const GAP=0.90
const SWING=0.69
const HITS=5
const DELAY=0.10
const NEIGHBORS=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
var pending={}
var waves=[]
var blows=0
var mitigation=0.0

func _init():
	progress_limit=2
	durations=[12.0,16.0,GAP*HITS]

func snapshot():
	var record=super.snapshot()
	record.mitigation=mitigation
	return record

func load_snapshot(record):
	if not super.load_snapshot(record):return false
	var remainder=record.get("mitigation")
	if not remainder is float or not is_finite(remainder) or remainder<0 or remainder>=1:return false
	mitigation=remainder
	return true

func valid_timers(timers):
	return super.valid_timers(timers) and (timers[1]==0 or progress==1) and timers[2]==0

func begin_floor(g):
	# Same lifetime as Dominion: keep a pending recharge, not an old floor's stance.
	progress=0
	g.buffs[1]=0.0
	stop(g)

func stop(g):
	pending.clear()
	waves.clear()
	blows=0
	g.buffs[2]=0.0

func enhanced(g):return progress==2 or g.buffs[1]>0
func rally(g):return enhanced(g) or g.buffs[0]>0 or g.buffs[2]>0
func reach(g):return STEP*(3.26 if enhanced(g) else 1.72)
func blocking(g):return g.buffs[2]>0
func reason(_g,i):return "本层常驻" if i==1 and progress==2 else ""

func label(_g):
	return ["绝不罢休","本层常驻" if progress==2 else "手动 %d / 2"%progress]

func power_bonus(g):
	var bonus=0.28 if rally(g) else 0.0
	if g.buffs[0]>0:bonus+=0.50
	if enhanced(g):bonus+=1.80 if progress==2 else 0.90
	if blocking(g):bonus+=1.0+0.30*blows
	return bonus

func rate(g,value):return value+(0.50 if g.buffs[0]>0 else 0.0)

func defend(g,loss,_attacker):
	if not rally(g):return loss
	var defense=0.28
	if enhanced(g):defense+=1.20 if progress==2 else 0.60
	# Carry fractional armor between hits instead of rounding a one-pip hit.
	mitigation+=loss*(1.0-1.0/(1.0+defense))
	var saved=floori(mitigation+0.000001)
	mitigation=maxf(0,mitigation-saved)
	if saved>0:g.add_effect("st_steel",g.player,g.tint,47,0.32)
	return maxi(0,loss-saved)

func cast(g,i):
	start(g,i)
	if i==1:
		progress+=1
		if progress==2:
			g.buffs[1]=0.0
			g.skill_cd[1]=0.0
	if i==2:
		pending.clear()
		blows=0
		raise_hammer(g)
	g.add_effect("st_rise",g.player,g.tint,reach(g),0.57,"",g.aim.angle())
	g.fx.back().mode=i+int(i==1 and progress==2)

func raise_hammer(g):
	g.target()
	g.motion.strike(g.aim,SWING)
	g.motion.guard_arc=Arc.new(g.aim,1.5*STEP,1.12)

func attack(g):
	g.motion.guard_arc=Arc.new(g.aim,1.45*STEP,1.04)
	pending={"axis":g.aim,"time":g.motion.duration*CONTACT}
	g.sound("slash",-19)

func window(g,dt):
	for e in g.enemies:
		if g.squad==null and e.get("bind",0)>0:e.bind=maxf(0.0,e.bind-dt)
	if g.action_locked():
		stop(g)
		return
	for wave in waves.duplicate():propagate(g,wave,dt)
	if not pending.is_empty():
		pending.time-=dt
		if pending.time<=0.00001:
			land(g,pending.axis,0,-pending.time)
			pending.clear()
	if not blocking(g):return
	var age=durations[2]-g.buffs[2]
	var end=age+dt
	for j in HITS:
		var wind=j*GAP
		var hit=wind+SWING*CONTACT
		if j>0 and age+0.00001<wind and end+0.00001>=wind:
			raise_hammer(g)
			g.motion.tick(maxf(0.0,end-wind))
		if age+0.00001<hit and end+0.00001>=hit:
			land(g,g.motion.direction,j+1,maxf(0.0,end-hit))
			blows+=1

func land(g,axis,index,overrun):
	var heavy=index>0
	var center=g.player+axis*STEP
	var main=null
	var radius=STEP*(1.5 if heavy else 1.0)
	var power=g.skill_power() if heavy else g.attack_power()
	var hot=enhanced(g)
	if not heavy:
		var area=Arc.new(axis,reach(g),1.04)
		var dist=INF
		for e in g.enemies:
			var d=g.player.distance_to(e.p)
			if e.hp>0 and d<dist and area.contains(e.p-g.player,e.r):
				dist=d
				main=e
		if main!=null:center=main.p
		else:
			for c in g.crates:
				var d=g.player.distance_to(c)
				if d<dist and area.contains(c-g.player,22):
					center=c
					dist=d
	center=g.clamp_pos(center,5)
	var seeds={}
	if heavy:seeds[Vector2i.ZERO]=true
	for c in g.crates.duplicate():
		if c.distance_to(center)<=radius+22:
			seeds[tile(center,c)]=true
			g.break_box(c)
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(center)>radius+e.r:continue
		seeds[tile(center,e.p)]=true
		if heavy:g.strike(e,power*2.4)
		elif is_same(e,main):g.strike(e,power)
		else:g.strike(e,power*0.50,g.Damage.PHYSICAL,0,0,0,1.24)
		g.add_effect("st_cut",e.p,g.tint,35 if heavy else 23,0.24,"",axis.angle())
	var strong=heavy or hot
	g.add_effect("st_impact",center,g.tint,radius,0.57 if heavy else 0.39,"",axis.angle())
	var stamp=g.fx.back()
	stamp.mode=index
	stamp.hot=hot
	stamp.start=g.player+axis*STEP
	stamp.side=g.facing
	g.sound("hit",-11 if heavy else -17)
	if seeds.is_empty():return
	# The arena has no raised tiles. Seed the occupied cells of the splash,
	# then expand by Manhattan distance. One contact per enemy per wave.
	var wave={"center":center,"edge":seeds.keys(),"seen":seeds,"victims":[],
		"power":power*0.24*(3.5 if heavy else 1.0),"depth":maxi(0,index-1),
		"heavy":heavy,"hot":strong,"wait":DELAY}
	waves.append(wave)
	propagate(g,wave,overrun)

static func tile(center,p):return Vector2i(((p-center)/STEP).round())

func propagate(g,wave,dt):
	wave.wait-=dt
	while wave.wait<=0.00001:
		wave.wait+=DELAY
		var next=[]
		var zone={}
		var dots=[]
		for cell in wave.edge:
			var p=wave.center+Vector2(cell)*STEP
			if not g.FIELD.has_point(p):continue
			dots.append(p)
			zone[cell]=true
			for dir in NEIGHBORS:
				var adjacent=cell+dir
				zone[adjacent]=true
				if wave.depth>0 and not wave.seen.has(adjacent):
					wave.seen[adjacent]=true
					next.append(adjacent)
		if g.buffs[1]<=0 and progress==1:
			g.skill_cd[1]=maxf(0.0,g.skill_cd[1]-dots.size())
		for e in g.enemies:
			if e.hp<=0 or not zone.has(tile(wave.center,e.p)) or wave.victims.has(e):continue
			wave.victims.append(e)
			if wave.heavy:e.bind=maxf(e.get("bind",0.0),2.0*g.ctrl_scale())
			else:slow(g,e,0.5)
			g.strike(e,wave.power)
		if not dots.is_empty():
			g.add_effect("st_ripple",wave.center,g.tint,STEP*0.54,0.44 if wave.heavy else 0.30)
			g.fx.back().dots=dots
			g.fx.back().strong=wave.hot
		if next.is_empty():
			waves.erase(wave)
			break
		wave.edge=next
		wave.depth-=1
