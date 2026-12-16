extends RefCounted

const RANGE=156.0
const EXPANDED=208.0
const BURST_DURATION=8.0
const RECOVERY=8.0
const FAST_RECOVERY=3.0
var wall_wait=0.0

func radius(g) -> float:
	return EXPANDED if g.buffs[2]>0 else RANGE

func reform(g):
	wall_wait=0.0
	g.add_effect("glass_up",g.player,g.tint,57,0.45)

func tick(g,dt):
	if wall_wait<=0:return
	wall_wait=maxf(0.0,wall_wait-dt)
	if wall_wait<0.00001:reform(g)

func cast(g,i):
	match i:
		0:g.buffs[0]=10.0
		1:
			g.buffs[1]=8.0
			reform(g)
		2:g.buffs[2]=BURST_DURATION
	g.add_effect("prism",g.player,g.tint,radius(g),0.55)

func shatter(g):
	wall_wait=FAST_RECOVERY if g.buffs[1]>0 else RECOVERY
	var reach=radius(g)
	g.add_effect("glass_break",g.player,g.tint,reach,0.55)
	g.sound("bolt",-12)
	var power=g.skill_power()
	for e in g.enemies:
		if e.hp>0 and e.p.distance_to(g.player)<=reach+e.r:
			e.stun=maxf(e.stun,g.ctrl_scale())
			e.push=Vector2.ZERO
			g.strike(e,power,g.Damage.ARTS)

func absorb(g,loss) -> int:
	if wall_wait>0:return loss
	var stopped=mini(loss,3 if g.buffs[2]>0 else 1)
	shatter(g)
	g.add_effect("num",g.player-Vector2(0,52),g.tint,17,0.6,"琉璃璧  "+str(stopped))
	return loss-stopped

func attack(g):
	var reach=radius(g)
	var power=g.attack_power()
	var killed=false
	g.add_effect("prism",g.player,g.tint,reach,minf(g.motion.duration,0.37))
	g.sound("bolt",-15)
	for e in g.enemies:
		if e.hp<=0 or e.p.distance_to(g.player)>reach+e.r:continue
		if g.buffs[0]>0:e.slow=maxf(e.slow,g.ctrl_scale())
		g.strike(e,power,g.Damage.ARTS)
		if e.hp<=0:killed=true
	for c in g.crates.duplicate():
		if c.distance_to(g.player)<=reach+20:g.break_box(c)
	# Resolve after the entire pulse. A multikill causes one burst, and the
	# resulting Arts damage can never trigger a recursive chain.
	if killed and g.buffs[2]>0:
		shatter(g)
		reform(g)
