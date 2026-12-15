extends RefCounted

const D=preload("res://scripts/data.gd")
const STORM_RADIUS=3.0*D.BODY
const STORM_DELAY=0.30
const STORM_SWEEP=0.20
const STORM_LIFE=1.50
const RAIN_RADIUS=4.0*D.BODY
const RED_EDGE=Color("ff214b")
const BLUE_EDGE=Color("288aff")
const GOLD_EDGE=Color("ffbf43")

# Only the return stroke is transient. The three skill clocks travel with
# the operator through doors and are already saved in the floor checkpoint.
var follow_wait=0.0
var follow_damage=0.0
var follow_span=0.0
var hand=0
var next_hand=0
var action=""

func reset():
	follow_wait=0.0
	follow_damage=0.0
	hand=0
	next_hand=0
	action=""

func attack(g):
	var paired=g.buffs[1]>0
	var power=g.attack_power()
	if paired:
		follow_span=g.attack_time*0.5
		follow_wait=follow_span
		follow_damage=power
		next_hand=0
	slash(g,paired,power,g.attack_time*(0.50 if paired else 0.82))

func slash(g,paired,power,duration):
	hand=next_hand
	next_hand=1-hand
	action="slash"
	g.motion.strike(g.aim,duration)
	var color=(RED_EDGE if hand==0 else BLUE_EDGE) if paired else GOLD_EDGE
	g.add_effect("twin_slash",g.player,color,g.BASIC_REACH,duration,"",g.aim.angle())
	g.fx.back().side=g.facing
	g.fx.back().hand=hand
	g.melee_sweep(power,g.Damage.ARTS if paired else g.Damage.PHYSICAL,65 if paired else 115)
	g.sound("slash",-16 if paired else -14)

func tick_combo(g,dt):
	if follow_wait<=0:return
	follow_wait-=dt
	if follow_wait>0.00001:return
	follow_wait=0.0
	if g.action_locked():return
	# Both strokes belong to one basic attack, but the second can retarget.
	g.target()
	slash(g,true,follow_damage,follow_span)

func cast(g,slot):
	match slot:
		0:
			g.buffs[0]=5.0
			action="silence"
			g.add_effect("drizzle",g.player,GOLD_EDGE,86,0.54)
		1:
			action="storm"
			hand=0
			# Both cuts use pre-buff power and the same world-space center.
			var power=g.skill_power()
			g.buffs[1]=10.0
			g.add_effect("storm",g.player,RED_EDGE,STORM_RADIUS,STORM_LIFE)
			var arc=g.fx.back()
			arc.power=power
			storm_hit(g,arc)
			g.sound("slash",-10)
		2:
			action="rain"
			g.buffs[2]=8.0
			rain_hit(g,0)
			rain_hit(g,1)

func storm_hit(g,arc):
	for e in g.enemies:
		if e.hp<=0 or arc.p.distance_squared_to(e.p)>arc.size*arc.size:continue
		g.strike(e,arc.power,g.Damage.ARTS)
		e.arts_down=10.0*g.ctrl_scale()

func storm_return(g,arc):
	# Resolve the blue hit even if a newer attack owns the animation.
	storm_hit(g,arc)
	g.sound("slash",-12)
	if action=="storm" and not g.action_locked():
		hand=1
		g.motion.strike(g.motion.direction,0.28)

func tick_rain(g,before,after):
	# Count 8 -> 7, ... 1 -> 0 exactly once, even on a long simulation step.
	# No separate countdown to drift, reroll, or replay on continue.
	var first=ceili(before-0.00001)
	var last=ceili(after-0.00001)
	for remaining in range(first,last,-1):
		rain_hit(g,10-remaining)

func rain_hit(g,wave):
	var opening=wave<2
	var power=g.skill_power()*(1.65 if opening else 1.30)
	var duration=(2.0 if opening else 0.2)*g.ctrl_scale()
	var hits=[]
	for e in g.enemies:
		if e.hp<=0 or g.player.distance_squared_to(e.p)>RAIN_RADIUS*RAIN_RADIUS:continue
		hits.append(e.p)
		e.stun=maxf(e.stun,duration)
		e.push=Vector2.ZERO
		g.strike(e,power,g.Damage.ARTS,0.0,(-19 if wave==0 else 19) if opening else 0)
	g.add_effect("sword_rain",g.player,BLUE_EDGE,RAIN_RADIUS,0.98 if wave==1 else 0.84)
	g.fx.back().wave=wave
	g.fx.back().hits=hits
	if wave!=1:g.sound("bolt",-11 if opening else -18)
