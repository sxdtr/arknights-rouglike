extends RefCounted

# This purse is an operator resource. It never touches the run's shop balance.
const CAP=10
const START=3
const INCOME=1.5
const COST=[3,1,0]
const BOTTLE_LIFE=12.0
const BOTTLE_RADIUS=39.0
const RIPEN=3.0
const PAY_INTERVAL=0.075
const CHARGE_EPSILON=0.00001
var tokens=START
var income_left=INCOME
var bottles=[]
var repeat_in=0.0
var tossing=0
var toss_in=0.0
var forward=Vector2.RIGHT

func reset():
	tokens=START
	income_left=INCOME
	bottles.clear()
	stop()

func stop():
	repeat_in=0.0
	tossing=0
	toss_in=0.0

func income(active_seconds):
	# Only the third skill's active time advances this clock. A full purse
	# skips the payment without moving the next scheduled tick.
	income_left-=active_seconds
	while income_left<=CHARGE_EPSILON:
		earn()
		# The saved timer must never exceed INCOME by one rounding error.
		income_left=minf(INCOME,income_left+INCOME)

func earn():
	tokens=mini(CAP,tokens+1)

func reason(g,i) -> String:
	if tokens<COST[i]:return "代币不足"
	if i==0 and g.hp>=g.max_hp:return "生命已满"
	return ""

func cast(g,i):
	tokens-=COST[i]
	match i:
		0:
			g.regen(2 if g.hp*10<g.max_hp*7 else 1)
			g.add_effect("dividend",g.player,g.GOLD,52,0.62)
			g.sound("heal")
		1:
			# An enemy already touching the trap has to leave before it can enter.
			var pos=g.player
			var occupants=g.enemies.filter(func(e):return inside(e,pos))
			bottles.append({"p":pos,"age":0.0,"occupants":occupants})
			g.add_effect("delivery",pos,g.GOLD,BOTTLE_RADIUS,0.28)
		2:
			income_left=INCOME
			earn()
			g.buffs[2]=10.0
			g.add_effect("dividend",g.player,g.GOLD,68,0.65)

func coin(g):
	g.target()
	g.projectile(g.player,g.aim,810,g.attack_power(),true,g.tint,7)
	var b=g.bullets.back()
	b.kind=g.Damage.PHYSICAL
	b.style="token"
	g.sound("shot",-17)

func attack(g):
	coin(g)
	if g.buffs[2]>0:repeat_in=minf(0.085,g.attack_time*0.46)

func inside(e,pos) -> bool:
	var reach=BOTTLE_RADIUS+e.r
	return e.hp>0 and e.p.distance_squared_to(pos)<=reach*reach

func charge(age) -> float:
	return minf(1.0,(age+CHARGE_EPSILON)/RIPEN)

func entrant(g,bottle):
	# Test each hit circle. A larger foe can overlap even if the closest
	# center belongs to a smaller foe just outside the ring.
	for i in range(bottle.occupants.size()-1,-1,-1):
		if not inside(bottle.occupants[i],bottle.p):bottle.occupants.remove_at(i)
	for e in g.enemies:
		if inside(e,bottle.p) and not bottle.occupants.has(e):return e
	return null

func trigger_bottles(g,dt):
	for i in range(bottles.size()-1,-1,-1):
		var bottle=bottles[i]
		bottle.age+=dt
		if bottle.age>=BOTTLE_LIFE-CHARGE_EPSILON:
			bottles.remove_at(i)
			continue
		var e=entrant(g,bottle)
		if e==null:continue
		e.slow=maxf(e.slow,2.0*g.ctrl_scale())
		var mature=charge(bottle.age)>=1.0
		var power=g.skill_power()*2.0
		g.strike(e,power)
		if mature:g.strike(e,power,g.Damage.PHYSICAL,0.0,36.0)
		g.add_effect("champagne",bottle.p,g.GOLD,61,0.49)
		if mature:
			g.add_effect("champagne",bottle.p,g.WHITE,79,0.60)
			g.fx.back().delay=0.11
		g.sound("boom",-14)
		bottles.remove_at(i)

func cash_out(g):
	g.buffs[2]=0.0
	income_left=INCOME
	var e=g.target()
	if e==null or tokens<=0:return
	forward=g.aim
	tossing=tokens
	toss_in=0.0
	g.motion.strike(forward,0.33)
	g.sound("coin")
	throw_next(g)

func throw_next(g):
	var targets=[]
	for e in g.enemies:
		if e.hp>0 and forward.dot(e.p-g.player)>=-e.r:targets.append(e)
	if targets.is_empty() or tokens==0:
		tossing=0
		return
	var e=targets[g.rng.randi_range(0,targets.size()-1)]
	tokens-=1
	tossing-=1
	toss_in+=PAY_INTERVAL
	g.add_effect("coin_stream",e.p,g.GOLD,18,0.21)
	g.fx.back().source=g.player
	g.strike(e,g.skill_power()*1.5,g.Damage.PHYSICAL,220)
	g.sound("shot",-17)

func tick(g,dt):
	trigger_bottles(g,dt)
	if g.action_locked():return
	if repeat_in>0:
		repeat_in-=dt
		if repeat_in<=0.00001:
			repeat_in=0.0
			coin(g)
	if tossing>0:
		toss_in-=dt
		while tossing>0 and toss_in<=0.00001:throw_next(g)
