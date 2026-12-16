extends "res://scripts/sui_base.gd"

# A straight one-body stroke. Targets, breakables and deflections use the
# same segment. Allied shots and heavy throws never enter the parry test.
const HALF_WIDTH=9.0
var thrusting=false

func within(offset,r,aim):
	var along=offset.dot(aim)
	return along>=0 and along<=STEP+r and absf(offset.cross(aim))<=HALF_WIDTH+r

func contact(_g,_e):pass

func thrust(g,kind,boost):
	thrusting=true
	g.motion.direction=g.motion.direction.normalized() if not g.motion.direction.is_zero_approx() else Vector2.RIGHT*g.facing
	var hit=false
	var power=g.attack_power()
	for e in g.enemies:
		if e.hp>0 and within(e.p-g.player,e.r,g.motion.direction):
			hit=true
			contact(g,e)
			if e.hp>0:g.strike(e,power,kind,25)
			g.add_effect("sui_hit",e.p-Vector2(0,10),g.tint,22,0.18)
			g.fx.back().boost=boost
	for p in g.crates.duplicate():
		if within(p-g.player,22,g.motion.direction):g.break_box(p)
	for b in g.bullets.duplicate():
		if parry(g,b,b.p,g.player):g.bullets.erase(b)
	g.sound("slash",-15)
	return hit

func parry(g,b,previous,player_from):
	if not thrusting or b.ally or b.style=="javelin" or g.dash_time>0:return false
	if g.motion.frame() not in [g.motion.WINDUP,g.motion.RELEASE] or g.action_locked():return false
	var aim=g.motion.direction
	var from=previous-player_from
	if from.dot(aim)<0:return false
	var to=b.p-g.player
	# Clip the swept centre in the moving player's frame. A fast bullet can
	# travel through the entire thrust in a single physics step.
	var span=to-from
	var start=0.0
	var end=1.0
	for axis in [aim,aim.orthogonal()]:
		var lo=0.0 if axis==aim else -HALF_WIDTH-b.r
		var hi=STEP+b.r if axis==aim else HALF_WIDTH+b.r
		var base=from.dot(axis)
		var speed=span.dot(axis)
		if is_zero_approx(speed):
			if base<lo or base>hi:return false
		else:
			var first=(lo-base)/speed
			var last=(hi-base)/speed
			start=maxf(start,minf(first,last))
			end=minf(end,maxf(first,last))
			if start>end:return false
	g.add_effect("thrust_guard",previous.lerp(b.p,start),g.tint,23,0.18,"",aim.angle())
	return true
