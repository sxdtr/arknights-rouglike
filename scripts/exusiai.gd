extends RefCounted

const SPEED=1560.0
const GOLD=Color("ffcd14")
const BURST_GAP=0.04
const MODE_DURATION=10.0

# J and U can overlap. Each volley owns its release cadence and damage.
# U keeps its original bearing, while sustained fire can acquire a new foe.
var volleys=[]

func attack(g):
	var shots=5 if g.buffs[2]>0 else (4 if g.buffs[1]>0 else 1)
	g.motion.strike(g.aim,g.attack_time*0.78)
	fire(g,shots,g.attack_power(),minf(BURST_GAP,g.attack_time/shots),false)

func cast(g,slot):
	if slot==0:
		fire(g,3,g.skill_power()*1.45,BURST_GAP,true)
		return
	# Selecting a new mode ends the other mode and releases its cooldown.
	g.buffs[3-slot]=0.0
	g.buffs[slot]=MODE_DURATION
	g.add_effect("ex_open",g.player,GOLD,104,0.34)

func fire(g,shots,power,gap,locked):
	emit(g,g.aim,power)
	if shots>1:
		volleys.append({"left":shots-1,"gap":gap,"wait":gap,"power":power,"bearing":g.aim,"locked":locked})

func tick(g,dt):
	for i in range(volleys.size()-1,-1,-1):
		var v=volleys[i]
		v.wait-=dt
		while v.left>0 and v.wait<=0.00001:
			if not v.locked:g.target()
			emit(g,v.bearing if v.locked else g.aim,v.power,clampf(dt+v.wait,0.0,dt))
			v.left-=1
			v.wait+=v.gap
		if v.left==0:volleys.remove_at(i)

func emit(g,dir,power,delay=0.0):
	g.projectile(g.player,dir,SPEED,power,true,GOLD,3)
	var shot=g.bullets.back()
	shot.style="tracer"
	# A shot released partway through this physics step only travels for
	# the remaining fraction. Adjacent tracers keep a constant separation.
	shot.delay=delay
	shot.kind=g.Damage.PHYSICAL
	g.add_effect("ex_flash",g.player,Color("ffdf72"),13,0.062,"",dir.angle())
	g.sound("shot",-20)

# Keep the rapid hits readable without changing any of the damage rolls.
static func number_pos(foe,clock):
	var index=(foe.get("tracer_index",0)+1)%5 if clock-foe.get("tracer_at",-1.0)<0.23 else 0
	foe.tracer_index=index
	foe.tracer_at=clock
	return foe.p+Vector2([0,-27,27,-54,54][index],-62+abs(2-index)*2)

# Entry distance along a ray, including an overlap at its origin.
static func entry(start:Vector2,axis:Vector2,center:Vector2,radius:float) -> float:
	var delta=center-start
	var along=axis.dot(delta)
	var across=axis.cross(delta)
	var square=radius*radius-across*across
	if square<0:return INF
	var span=sqrt(square)
	if along+span<0:return INF
	return maxf(0.0,along-span)

# Sweep the entire step, so even a long frame cannot tunnel through cover
# or skip the first enemy when targets are stored in a different order.
func impact(g,b,start):
	var axis=b.v.normalized()
	var first=INF
	var victim=null
	var box=null
	for c in g.crates:
		var distance=entry(start,axis,c,24+b.r)
		if distance<first:
			first=distance
			box=c
	for e in g.enemies:
		if e.hp<=0:continue
		var distance=entry(start,axis,e.p,e.r+b.r)
		if distance<first:
			first=distance
			victim=e
	if first>start.distance_to(b.p):return false
	if victim!=null:g.strike(victim,b.power,b.kind)
	else:g.break_box(box)
	g.add_effect("ex_hit",start+axis*first,GOLD,15,0.18,"",axis.angle())
	return true
