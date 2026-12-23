extends "res://scripts/iberia/base.gd"

# Share the per-seat healing ledger, charge timers, and swept collisions.
# Retain a fractional pip of damage prevention over several small hits.
var guard=0.0
var follow=[]

func snapshot():
	var s=super.snapshot()
	s.guard=guard
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not scalar(s,"guard",1.0) or s.guard>=1.0:return false
	guard=s.guard
	return true

func prevent(loss,amount):
	guard+=loss*amount
	var saved=floori(guard+0.000001)
	guard=maxf(0.0,guard-saved)
	return maxi(0,loss-saved)

func stance(g):
	for i in 3:
		if g.buffs[i]>0:return i+1
	return 0

func light(g,tag,p,r,t,angle=0.0,mode=0):
	var f=flash(g,tag,p,r,t,angle,mode)
	f.kind="kz_"+tag
	return f

func near(g,center,radius=INF):
	var found=super.near(g,center,radius)
	if g.selected==D.BLEMISHINE:return found
	return found.filter(func(e):return e.get("slumber",0)<=0)

func slash(g,r,tag,mode,limit):
	var hits=arc(g,r,mode!=0)
	if g.selected!=D.BLEMISHINE:hits=hits.filter(func(e):return e.get("slumber",0)<=0)
	var trail=g.motion.guard_arc.trail
	trail.kind="kz_"+tag
	trail.mode=mode
	hits.sort_custom(func(a,b):return g.player.distance_squared_to(a.p)<g.player.distance_squared_to(b.p))
	return hits.slice(0,limit)

func partner(g,id):
	for ally in g.combatants():
		if ally.hp>0 and ally.selected==id:return ally
	return null

# Attribute the true damage to the caster rather than copying the ally's
# attack stats. Secondary damage never enters this path recursively.
func hit(g,e,power,kind=0,pierce=0.0):
	if e.hp<=0:return
	g.strike(e,power,kind,0,0,0.0,1.0,pierce)
	if e.hp<=0 or e.get("slumber",0)>0:return
	var knight=partner(g,D.MLYNAR)
	if knight!=null and knight.buffs[2]>0 and knight.sui.covers(knight,e):
		knight.strike(e,knight.skill_power()*0.12,g.Damage.TRUE)
		knight.sui.light(knight,"sigil",e.p,23,0.29)

# Lock the second cut to the first contact. No target dictionaries leave
# the host, and an interrupted swing cannot carry over to the next room.
func echo(g,e,amount,delay,mode):
	if e.hp<=0:return
	follow.append({"enemy":e,"power":amount,"delay":delay,"mode":mode,"angle":g.aim.angle()})

func echo_tick(g,dt):
	for j in range(follow.size()-1,-1,-1):
		var v=follow[j]
		v.delay-=dt
		if v.delay>0.00001:continue
		follow.remove_at(j)
		var e=v.enemy
		if e.hp<=0 or e.get("slumber",0)>0 or g.action_locked():continue
		hit(g,e,v.power)
		light(g,"return",e.p,43,0.23,v.angle,v.mode)

func cancel_sequence():
	follow.clear()

func recover(g,ally,amount,mode):
	if ally.hp>=ally.max_hp:return
	heal(g,ally,amount/58.0)
	var f=light(g,"mend",ally.player,43,0.58,0.0,mode)
	f.source=g.player
