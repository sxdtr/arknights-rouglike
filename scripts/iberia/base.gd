extends "res://scripts/ursus/base.gd"

# Keep support credit per seat. Four partial treatments on four operators
# must not be rounded into a whole life point on the last patient.
var credit={}

func patients(g,within=INF):
	var result=[]
	for ally in g.combatants():
		if ally.hp>0 and ally.player.distance_to(g.player)<=within:result.append(ally)
	result.sort_custom(func(a,b):
		if a.hp*b.max_hp==b.hp*a.max_hp:return a.seat<b.seat
		return a.hp*b.max_hp<b.hp*a.max_hp)
	return result

func heal(g,ally,pips):
	if ally.hp<=0 or ally.hp>=ally.max_hp:return
	if g==ally:
		mend(g,pips)
		return
	var amount=credit.get(ally.seat,0.0)+pips
	var points=floori(amount+0.000001)
	credit[ally.seat]=maxf(0.0,amount-points)
	if points>0:ally.regen(points)

func flash(g,tag,p,r,duration,angle=0.0,mode=0):
	g.add_effect("ib_"+tag,p,g.tint,r,duration,"",angle)
	var f=g.fx.back()
	f.face=g.facing
	f.mode=mode
	return f

func missile(g,target,amount,kind,speed,mode):
	var b=launch(g,target,amount,kind,speed)
	b.style="iberia"
	b.mode=mode
	# Hold the round until the release frame. Delay is part of the motion,
	# so faster attacks also show the projectile earlier.
	b.delay=0.18*g.motion.duration
	return b

func cut(g,radius,tag,mode=0):
	var hits=arc(g,radius)
	var f=g.motion.guard_arc.trail
	f.kind="ib_"+tag
	f.mode=mode
	return hits
