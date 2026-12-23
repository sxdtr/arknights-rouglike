extends "res://scripts/iberia/base.gd"

const THROW=0.32
const SHORE=STEP*1.5
const DRIFT=STEP*1.65
const REACH=STEP*6
var units=[]
var guards={}
var thrown=0

func _init():
	reserve(1,2)

func enter(_g):
	units.clear()
	thrown=0

func label(_g):return ["炼金单元","在场  %d"%units.size()]
func power_bonus(_g):return 0.10

# Long lanes are measured between walls and intact crates, in body lengths.
func horizon(g,p):
	var bounds=g.FIELD
	var left=bounds.position.x
	var right=bounds.end.x
	var top=bounds.position.y
	var bottom=bounds.end.y
	for box in g.crates:
		if absf(box.y-p.y)<24:
			if box.x<p.x:left=maxf(left,box.x+24)
			else:right=minf(right,box.x-24)
		if absf(box.x-p.x)<24:
			if box.y<p.y:top=maxf(top,box.y+24)
			else:bottom=minf(bottom,box.y-24)
	return 0.10 if maxf(right-left,bottom-top)>=REACH else 0.05

func attack(g):
	var e=g.nearest(g.player)
	missile(g,e,g.attack_power(),g.Damage.ARTS,860.0,0)
	thrown=(thrown+1)%6
	g.sound("shot",-19)

func contact(g,b,e):
	g.strike(e,b.power,b.kind)
	flash(g,"nova",b.p+Vector2.UP*14,31,0.34,b.v.angle())

func cast(g,i):
	var allies=patients(g)
	var span=[8.0,15.0,23.0][i]
	for ally in allies:
		if ally!=g and ally.player.distance_to(g.player)<=REACH:
			span+=3.0
			break
	var landing=g.player
	var shape=PackedVector2Array()
	if i==0:
		if not allies.is_empty():landing=allies.front().player
		shape=PackedVector2Array([landing+Vector2(-SHORE,-SHORE),landing+Vector2(SHORE,-SHORE),
			landing+Vector2(SHORE,SHORE),landing+Vector2(-SHORE,SHORE)])
	elif i==1:
		var target=g.nearest(g.player)
		var dist=STEP*2 if target==null else minf(REACH,g.player.distance_to(target.p)*0.68)
		landing=g.clamp_pos(g.player+g.aim*dist,14)
	else:
		shape=coastline(g,allies)
		landing=Vector2.ZERO
		for pt in shape:landing+=pt
		landing/=shape.size()
	var unit={"mode":i,"age":-THROW,"life":span,"p":landing,"origin":landing,"axis":g.aim,
		"shape":shape,"radius":SHORE,"power":g.skill_power()}
	units.append(unit)
	var targets=shape if i==2 else PackedVector2Array([landing])
	for point in targets:
		var f=flash(g,"toss",point,20,THROW,g.aim.angle(),i)
		f.source=g.player+Vector2.UP*31

# Respect a real squad's convex hull. Complete a short or collinear party
# with projected buoys, so that a solo player still has a playable polygon.
func coastline(g,allies):
	var points=PackedVector2Array()
	for actor in allies:points.append(actor.player)
	if points.size()>=3:
		var hull=Geometry2D.convex_hull(points)
		if hull.size()>3:
			hull.resize(hull.size()-1)
			var area=0.0
			for j in hull.size():area+=hull[j].cross(hull[j-1])
			if absf(area)>STEP*STEP*3:return hull
	var target=g.nearest(g.player)
	var offset=g.aim*STEP*2.0 if target==null else (target.p-g.player).limit_length(STEP*3.5)
	var center=g.clamp_pos(g.player+offset,STEP*3.2)
	var chord=Vector2(STEP*3.85,0.0)
	var normal=Vector2(0.0,STEP*3.1)
	for vertex in [center+chord,center+normal,center-chord,center-normal]:
		points.append(g.clamp_pos(vertex,8))
	var polygon=Geometry2D.convex_hull(points)
	polygon.resize(polygon.size()-1)
	return polygon

static func inside(u,p):
	if u.age<0:return false
	if u.mode==1:return u.p.distance_squared_to(p)<=u.radius*u.radius
	return Geometry2D.is_point_in_polygon(p,u.shape)

func contains(mode,p):
	for u in units:
		if u.mode==mode and inside(u,p):return true
	return false

func weakening(p):
	var strength=0.0
	for u in units:
		if u.mode==2 and inside(u,p):strength=maxf(strength,0.35+0.15*minf(1.0,u.age/15.0))
	return strength

# A single accumulator handles fractional loss from both the shore ward
# and a weakened attacker. Overlapping fields do not compound the debuff.
func protect(ally,loss,attacker):
	var factor=0.75 if contains(0,ally.player) else 1.0
	if attacker is Dictionary and attacker.has("p"):
		factor*=1.0-maxf(0.0,weakening(attacker.p)-0.20)
	if factor==1.0:return loss
	var total=guards.get(ally.seat,0.0)+loss*(1.0-factor)
	var saved=floori(total+0.000001)
	guards[ally.seat]=maxf(0.0,total-saved)
	if saved>0:ally.add_effect("ring",ally.player,Color("c2f8ff"),42,0.34)
	return maxi(0,loss-saved)

func drift(g,u,age):
	if u.mode!=1:return
	var t=minf(1.0,age/15.0)
	u.p=g.clamp_pos(u.origin+u.axis*DRIFT*t,10)
	u.radius=STEP*lerpf(1.65,3.75,t)

func beat(g,u,second):
	if u.mode!=0:
		var mult=1.8 if u.mode==1 else 2.10+1.8*minf(1.0,second/15.0)
		for e in g.enemies:
			if e.hp<=0 or not inside(u,e.p):continue
			g.strike(e,u.power*mult,g.Damage.ARTS)
			flash(g,"nova",e.p,23 if u.mode==1 else 34,0.39,e.phase,u.mode)
	if u.mode!=2:
		for ally in g.combatants():
			if ally.hp>0 and inside(u,ally.player):
				heal(g,ally,u.power*(0.20 if u.mode==0 else 0.18)/42.0)
				flash(g,"ward",ally.player,35,0.54)

func advance(g,dt):
	for i in range(units.size()-1,-1,-1):
		var u=units[i]
		var before=u.age
		var after=minf(u.life,before+dt)
		if before<0 and after>=0:
			if u.mode==2:
				for point in u.shape:flash(g,"nova",point,35,0.5,0.0,2)
			else:flash(g,"nova",u.p,38,0.54,0.0,u.mode)
		for n in range(1+floori(maxf(0.0,before)+0.00001),1+floori(after+0.00001)):
			u.age=float(n)
			drift(g,u,u.age)
			beat(g,u,n)
		u.age=after
		drift(g,u,after)
		if after>=u.life-0.00001:units.remove_at(i)
