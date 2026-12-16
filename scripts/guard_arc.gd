extends RefCounted

# The same arc owns damage, prop contact, projectile blocking and its trail.
const REACH=78.0

var axis:Vector2
var reach:float
var half_angle:float
var boundaries:PackedVector2Array
var trail:Dictionary
var saw=false

func _init(direction:Vector2,radius:float,angle:float):
	axis=direction.normalized()
	reach=radius
	half_angle=angle
	var front=axis*sin(angle)
	var side=axis.orthogonal()*cos(angle)
	boundaries=PackedVector2Array([front+side,front-side])

func contains(offset:Vector2,r:float):
	return offset.length_squared()<=pow(reach+r,2) and offset.dot(boundaries[0])>=0 and offset.dot(boundaries[1])>=0

# Clip the relative path against both sides first, then the circular edge.
# An outgoing shot from behind cannot be parried after crossing the player.
func entry(start:Vector2,finish:Vector2,r:float) -> float:
	if start.dot(axis)<0:return -1.0
	var low=0.0
	var high=1.0
	for normal in boundaries:
		var a=normal.dot(start)
		var b=normal.dot(finish)
		if a<0 and b<0:return -1.0
		if a<0:low=maxf(low,a/(a-b))
		elif b<0:high=minf(high,a/(a-b))
	if low>high:return -1.0
	var first=start.lerp(finish,low)
	if first.length_squared()<=pow(reach+r,2):return low
	var last=start.lerp(finish,high)
	if first.is_equal_approx(last):return -1.0
	var hit=Geometry2D.segment_intersects_circle(first,last,Vector2.ZERO,reach+r)
	return lerpf(low,high,hit) if hit>=0 else -1.0

func parry(g,b,previous,player_from):
	if b.ally or g.dash_time>0 or g.action_locked():return false
	var u=entry(previous-player_from,b.p-g.player,b.r)
	if u<0:return false
	g.add_effect("burst",previous.lerp(b.p,u),g.GOLD if saw else g.tint,19,0.15)
	return true

func swing(g,style,power,kind,knock,hot=false):
	saw=style=="saw"
	var blade=style=="sui_sweep"
	g.motion.guard_arc=self
	g.add_effect(style,g.player,g.tint,reach,g.attack_time*1.15 if saw else g.motion.duration,"",axis.angle())
	trail=g.fx.back()
	trail.half_angle=half_angle
	trail.boost=hot
	trail.face=g.facing
	for e in g.enemies:
		if e.hp<=0 or not contains(e.p-g.player,e.r):continue
		# Divide the actual damage, so rapid ticks do not apply full armour
		# three times against the same skill's damage budget.
		g.strike(e,power,kind,knock,0.0,0.0,0.5 if saw else 1.0)
		if blade:
			g.add_effect("sui_hit",e.p-Vector2(0,10),g.tint,29,0.22)
			g.fx.back().boost=hot
	for p in g.crates.duplicate():
		if contains(p-g.player,22 if blade else 20):g.break_box(p)
	for b in g.bullets.duplicate():
		if parry(g,b,b.p,g.player):g.bullets.erase(b)
	g.sound("slash",-21 if saw else -15)
