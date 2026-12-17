extends "res://scripts/siracusa/base.gd"

const THORNS=3.0*D.BODY
const WAVE=3.6*D.BODY
const VERDICT=2.5*D.BODY
const RADIUS=0.5*D.BODY
const CONTACT=0.24
var hammering=false
var pending=false
var empowered=false
var judgment=false
var power=0.0
var slam_point=Vector2.ZERO
func _init():durations=[0.0,5.0,9.0]
func valid_timers(values):return super.valid_timers(values) and minf(values[1],values[2])==0
func blocking(g):return g.buffs[1]>0 or (pending and judgment)
func power_bonus(g):return 2.1 if g.buffs[2]>0 else 0.0
func rate(g,value):return value/1.15 if g.buffs[2]>0 else value
func defend(g,loss,_attacker):return maxi(1,loss-1) if g.buffs[1]>0 else loss

func enter(_g):
	hammering=false
	pending=false
	judgment=false

func attack(g):
	prepare(g,false)

func prepare(g,skill):
	# Lock the direction at wind-up. The footprint is fixed when the head lands.
	hammering=true
	pending=true
	judgment=skill
	empowered=not skill and g.buffs[2]>0
	power=g.skill_power() if skill else g.attack_power()
	if skill:
		g.motion.duration=0.44
		# A held normal attack may follow as soon as the head starts to lift.
		g.attack_time=maxf(g.attack_time,g.motion.duration*0.38)

func advance(g,_dt):
	if not pending:return
	if g.action_locked():
		enter(g)
		return
	if g.motion.phase<CONTACT:return
	pending=false
	slam_point=g.player+g.motion.direction*STEP
	var center=g.player if empowered else slam_point
	var radius=VERDICT if judgment else (WAVE if empowered else RADIUS)
	g.add_effect("sir_slam",slam_point,g.tint,VERDICT if judgment else RADIUS,0.53 if judgment else 0.37,"",g.motion.direction.angle())
	if empowered:
		g.add_effect("sir_judgment",center,g.tint,radius,0.42)
		g.fx.back().impact=slam_point
	for c in g.crates.duplicate():
		if center.distance_to(c)<=radius+22:g.break_box(c)
	for b in g.bullets.duplicate():
		if g.can_clear_shot(b) and center.distance_to(b.p)<=radius+b.r:
			g.add_effect("burst",b.p,g.tint,16,0.17)
			g.bullets.erase(b)
	for e in near(g,center,radius):
		if judgment:
			e.stun=maxf(e.stun,2.0*g.ctrl_scale())
			g.strike(e,power*3)
			g.strike(e,power*1.8,g.Damage.ARTS)
			g.add_effect("sir_star",e.p,g.tint,32,0.34)
			continue
		g.strike(e,power,g.Damage.PHYSICAL,240 if empowered else 45)
		hit_flash(g,e)
	g.sound("boom",-16)

func cast(g,i):
	if i==0:
		# Replacing a normal wind-up should not charge its full recovery.
		if pending:g.attack_time=0.0
		prepare(g,true)
		return
	if not (pending and judgment):enter(g)
	g.buffs[3-i]=0.0
	start(g,i)
	if i==2:
		g.shield=true
		restore_armor(g,2)

func pulse(g,i,_beat):
	if i!=1:return
	g.add_effect("sir_circle",g.player,g.tint,THORNS,0.45)
	for e in near(g,g.player,THORNS):
		g.strike(e,g.skill_power()*2.6,g.Damage.ARTS)
		g.add_effect("sir_thorns",e.p,g.tint,46,0.46)
