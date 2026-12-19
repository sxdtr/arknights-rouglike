extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const COAL=Color("4f0b13")
const RED=Color("e63216")
const LAVA=Color("ff701d")
const GOLD=Color("ffcd58")
const WHITE=Color("fff8cc")

static func tongue_b(b,foot,w,h,lean,k,t):
	if h<1 or k<0.01:return
	var v=Vector2(lean,-h)
	var a=foot+v*0.29
	var mid=foot+v*0.62
	var axis=Vector2.RIGHT*w
	var curl=axis*0.67*sin(t+lean*0.41)
	var path=PackedVector2Array([foot-axis*0.55,a-axis-curl*0.41,mid-axis*0.38+curl,foot+v,mid+axis*0.81+curl,a+axis-curl*0.41,foot+axis*0.6])
	var base=W.ink(RED,k*0.72)
	var core=W.ink(LAVA,k*0.9)
	b.poly_colors(path,PackedColorArray([base,core,base,W.ink(LAVA,k*0.18),base,core,base]))
	var top=foot+v*(0.55+sin(t)*0.14)
	W.dart_b(b,top,foot,0.71*w,LAVA,k,0.63)
	W.dart_b(b,top.lerp(foot,0.24),foot,0.32*w,WHITE,k,0.77)

static func tongue(g,foot,w,h,lean,k,t):
	var b=Batch.new()
	tongue_b(b,foot,w,h,lean,k,t)
	b.flush_polys(g)

static func pool_b(b,p,t,r,k,full):
	b.glow(p,1.83*r,RED,0.58*k)
	W.arc_b(b,p,r,t*0.63,4.86,r*0.65,RED,Color(COAL,0.18),k*0.72,0.47)
	W.arc_b(b,p,r*1.05,3.5-t*0.59,2.95,r*0.16,LAVA,RED,k*0.92,0.51)
	for j in (11 if full else 5):
		var x=t*4.75+j*3.579
		var v=fposmod(t*1.21+j*0.618,1.0)
		var pos=p+W.polar(j*2.4+sin(x)*0.16,r*(0.48+0.43*v),0.42)
		tongue_b(b,pos,2.8+2.2*sin(v*PI),r*(0.37+0.57*sin(v*PI)),sin(x)*5,k*sin(v*PI),x)
	W.swirl_b(b,p,t*1.26,r,GOLD,8 if full else 4,4,1.55)

static func field(g):
	var t=g.run_time
	var b=Batch.new()
	for patch in g.sui.footprints:
		pool_b(b,patch.p+Vector2.DOWN*10,t+patch.p.x*0.1,25.0,minf(1.0,patch.life*1.7),false)
	for bullet in g.bullets:
		if bullet.style=="ursus" and behind(g,bullet):comet_b(g,b,bullet)
	if g.buffs[2]>0:
		var hot=g.buffs[2]<=6
		var p=g.player+Vector2.DOWN*15
		var r=47 if hot else 39
		b.glow(p,86,RED,0.57)
		for i in 3:
			var a=t*(2.05+0.31*i)+i*2.094
			W.arc_b(b,p,r+i*3,a,3.1+0.13*i,7+i,COAL,Color(RED,0),0.9,0.40)
			W.arc_b(b,p,r+i*3+1,a+0.4,2.71,2.5,RED,GOLD,0.94,0.40)
			W.flash_b(b,p+W.polar(a,r,0.4),7.0,GOLD,0.8,a)
		pool_b(b,p,t,36,1,true)
		if hot:
			for side in [-1,1]:
				for j in 3:
					var q=p+Vector2((26+j*7)*side,-6+sin(t*3.6+j)*4)
					tongue_b(b,q,6,48-j*6,side*(11.0+6*sin(t*4+j)),0.85,t*7+j)
	b.flush(g)

static func overlay(g):
	var s=g.sui
	if not s.progress and s.stances.is_empty() and g.buffs[2]<=0:return
	var p=g.player
	var t=g.run_time
	var b=Batch.new()
	if s.progress:
		var q=p+Vector2(0,-12)
		var a=g.aim.angle()
		W.arc_b(b,q,48,a-1.12,2.24,11,Color("ffb031"),Color(RED,0.02),0.67,0.94)
		W.arc_b(b,q,48.5,a-0.92,1.84,2,WHITE,GOLD,0.9)
		W.spark_b(b,q+W.polar(a,48),6.5+2*sin(t*4),GOLD,0.95,a)
	if s.stances.size()>0:
		W.swirl_b(b,p+Vector2.DOWN*14,t,37,LAVA,9)
		for i in s.stances.size():
			var q=p+Vector2(8*(i-(s.stances.size()-1)*0.5),19)
			W.dart_b(b,q+Vector2.UP*9,q+Vector2.DOWN*3,3.6,COAL,1)
			W.dart_b(b,q+Vector2.UP*7,q+Vector2.DOWN*2,2.2,GOLD,minf(1,s.stances[i]*3))
	if g.buffs[2]>0:
		W.arc_b(b,p+Vector2(0,14),41,0.35,2.56,8,RED,Color(LAVA,0.06),0.76,0.36)
		W.arc_b(b,p+Vector2(0,13),42,0.48,1.84,2.5,GOLD,WHITE,0.94,0.36)
		W.swirl_b(b,p+Vector2.DOWN*16,t*1.6,46,GOLD,15,-g.facing*17,1.23)
	b.flush(g)

static func mark(g,e):
	var has_ign=e.get("ignited",0.0)>0
	var has_heat=e.get("heat",0.0)>0
	var has_fear=e.get("fear",0)>0
	if not has_ign and not has_heat and not has_fear:return
	var t=g.run_time
	var p=e.p+Vector2(0,e.r*0.45)
	var b=Batch.new()
	if has_ign:
		var q=p+Vector2(e.r,-e.r*1.6)
		var k=clampf(e.ignited*2.5,0,1)
		b.glow(q,16,LAVA,k)
		tongue_b(b,q,5.5,16+sin(t*11)*3,3,k,t*5)
		W.swirl_b(b,p,t*1.36,e.r+4,GOLD,5,-6,1.8)
	elif has_heat:
		var h=clampf(e.heat/g.sui.threshold(e),0,1)
		W.line_arc_b(b,p,e.r+1,0.26,2.62,COAL,0.77,3,0.54)
		W.line_arc_b(b,p,e.r+1,0.26,2.62*h,GOLD,1,1.5,0.54)
	if has_fear:
		var q=e.p+Vector2(e.r+12,-39+1.7*sin(6*t))
		b.glow(q,19,Color("a731ed"),0.74)
		for d in [-1,1]:
			var pts=PackedVector2Array([q+Vector2(0,4),q+Vector2(7*d,1),q+Vector2(10*d,-6),q+Vector2(4*d,-1),q+Vector2(0,-9)])
			b.polyline(pts,3.6,Color("640392"))
			b.polyline(pts,1.6,Color("f5a0ff"))
		W.spark_b(b,q,4,Color("ffb5ff"),0.91)
	b.flush(g)

# The ascending and descending filaments share one axis. Their changing
# thickness and phase read as a helix without rotating the whole projectile.
static func behind(g,b):
	var eye=g.player+Vector2.UP*43
	var spine=b.v.normalized()
	var closest=Geometry2D.get_closest_point_to_segment(eye,b.p+spine*13,b.p-spine*95)
	return closest.distance_squared_to(eye)<31*31

static func projectile(g,b_shot):
	if not behind(g,b_shot):
		var b=Batch.new()
		comet_b(g,b,b_shot)
		b.flush(g)

static func comet_b(g,b,bullet):
	var over=bullet.mode>0
	var t=g.run_time
	var l=clampf(bullet.age*560,20.0,103.0 if over else 86.0)
	var w=12.5 if over else 10.5
	var angle=bullet.v.angle()
	var ca=cos(angle)
	var sa=sin(angle)
	var p=bullet.p
	var tip=p+W.rot(Vector2(13,0),ca,sa)
	var tail=p+W.rot(Vector2(-l,0),ca,sa)
	b.glow(p+W.rot(Vector2(-10,0),ca,sa),41,LAVA,0.69)
	W.dart_b(b,tip,tail,w*1.35,RED,0.43,0.31)
	W.dart_b(b,tip,p+W.rot(Vector2(-l*0.93,0),ca,sa),w,Color("ff9330"),0.82,0.27)
	W.dart_b(b,tip,p+W.rot(Vector2(-l*0.87,0),ca,sa),w*0.47,WHITE,0.96,0.22)
	for signum in [-1,1]:
		var pts=PackedVector2Array()
		var colours=PackedColorArray()
		for j in 13:
			var u=j/12.0
			var a=u*8.5-t*16+signum*0.2+bullet.wave*0.76
			var height=(0.25+cos(a)*0.82)*sin(sqrt(u)*PI)*w*signum
			pts.append(p+W.rot(Vector2(11.0-(11.0+l)*u,height),ca,sa))
			colours.append(W.ink(GOLD.lerp(WHITE,0.53+0.45*sin(a)),1.0-u*u))
		b.polyline_colors(pts,colours,2.1)
		var a=0.03 if signum==1 else PI+0.03
		var org=p+W.rot(Vector2(-11,0),ca,sa)
		W.arc_b(b,org,23,angle+a,2.84,3.1,WHITE,LAVA,0.91,0.46)
		W.dart_b(b,tip,p+W.rot(Vector2(-16,signum*w),ca,sa),1.88,WHITE,0.95)
	W.spark_b(b,p+W.rot(Vector2(3,0),ca,sa),8.0+sin(t*21+bullet.wave),GOLD,1,angle+0.22)
	for j in 10:
		var z=fposmod(bullet.age*3.47+j*0.618,1.0)
		var lp=Vector2(-z*l,(w+7*z)*sin(7.6*z+j*3.25))
		var lt=lp-Vector2(4+7*z,cos(j*3.77)*3)
		W.dart_b(b,p+W.rot(lp,ca,sa),p+W.rot(lt,ca,sa),1.7,WHITE if j%3==0 else GOLD,1-z)

static func swing_b(b,f,u):
	var r=f.size
	var enhanced=f.mode>0
	var full=f.mode==2
	var p=f.p+Vector2(0,-6)
	var direction=f.face
	var half=f.get("half_angle",1.12)
	var end=-half+2.0*half*smoothstep(0.04,0.55,u)
	var start=-half+2.0*half*smoothstep(0.38,1.0,u)
	var span=(end-start)*direction
	if absf(span)<0.05:return
	var k=1.0-smoothstep(0.49,1,u)
	var angle=f.angle+start*direction
	var thick=(24 if enhanced else 16)*pow(k,0.35)
	W.arc_b(b,p,r+3,angle,span,thick+6,Color(COAL,0.5),Color(RED,0.12),k)
	W.arc_b(b,p,r,angle,span,thick,Color("ffec86"),Color(RED,0.4),k)
	W.arc_b(b,p,r+0.5,angle,span,4.1,WHITE,GOLD,k)
	W.arc_b(b,p,r+5,angle+span*0.2,span*0.68,1.8,LAVA,GOLD,k)
	W.arc_b(b,p,r-5,angle+span*0.54,span*0.45,7,WHITE,LAVA,k)
	if full:
		W.arc_b(b,p,r-14,angle-0.1*direction,span*0.94,13,GOLD,Color(RED,0.2),k)
		W.arc_b(b,p,r-14,angle,span*0.88,3,WHITE,LAVA,k)
	for j in (14 if enhanced else 8):
		var v=fmod((j+1)*0.618,1.0)
		var a=angle+v*span
		var point=p+W.polar(a,r-2+sin(j*6.8+u*4)*9)
		var tail=point-W.polar(a+direction*1.57,7+j%6)
		W.dart_b(b,point,tail,1.56,GOLD if j%2==0 else LAVA,k)
	W.spark_b(b,p+W.polar(angle+span,r-2),8+4*int(full),GOLD,k,angle+span)

static func effect(g,f,u):
	var p=f.p
	var r=f.size
	var k=1.0-u
	var t=g.run_time
	var b=Batch.new()
	match f.kind:
		"us_swing":swing_b(b,f,u)
		"us_cut":
			var d=Vector2.from_angle(f.angle+1.39)
			W.ray_b(b,p-d*r*(0.85+0.57*u),p+d*r*(1+u),9*k,RED,k)
			W.ray_b(b,p-W.polar(-0.74,r*0.79),p+W.polar(-0.74,r*0.98),4,LAVA,k)
			W.spark_b(b,p,r*(1.0-u*0.68),RED,k,-0.64)
			W.burst_b(b,p,r*1.36,u,WHITE,GOLD,9,f.angle)
		"us_guard","us_cinder":
			var q=g.player+Vector2(0,-9 if f.kind=="us_guard" else 15)
			var axis=1.0 if f.kind=="us_guard" else 0.38
			W.ring_b(b,q,r*(0.6+0.4*sqrt(u)),k,GOLD,axis,0.38+u*1.61)
			W.burst_b(b,q,r*1.12,u,RED,GOLD,14,1.5,axis)
		"us_flare","us_nova":
			var blast=f.kind=="us_nova"
			var v=1.0-k*k*k
			b.glow(p,r*1.72,RED,k)
			if not blast:
				var h=r*(1.6+0.45*int(f.mode==2))
				for j in 7:
					var n=j-3
					var pos=p+Vector2(n*r*(0.10+0.13*u),13+5*sin(j)-u*13)
					var height=h*(1.0-absf(n)*0.21)*(1.0+0.15*sin(t*17+j*5.17))
					height*=sin(PI*pow(u,0.77+0.31*cos(j*6.91)))
					tongue_b(b,pos,r*(0.14+0.08*sin(t*18+j)),height,n*4+sin(t*15+j)*8,k*1.12,t*9+j)
					var fleck=pos+Vector2(sin(j*4+t*12)*8,-height*0.95-5-u*20)
					W.dart_b(b,fleck,fleck+Vector2(-4,12),1.6,GOLD,k)
				for j in 3:
					var q=p+Vector2(6*sin(t*11+j),8-u*(29+j*23))
					var start=0.24+j*1.41+t*8
					W.arc_b(b,q,r*(0.67-0.17*j)*v,start,3.47,5,GOLD,Color(RED,0.05),k,0.32)
				W.ray_b(b,p+Vector2.DOWN*r*0.44,p+Vector2.UP*h*v,14*k,GOLD,k)
				W.ring_b(b,p+Vector2.DOWN*13,r*v,k,LAVA,0.46,u*0.8)
			else:
				b.circle(p,r*0.74*k,Color(WHITE,0.4*k),20)
				b.circle(p,r*0.23*v,Color(COAL,0.78*k),16)
				W.line_arc_b(b,p,r*v,0,TAU,WHITE,k,1.5+1.54*k)
				W.arc_b(b,p,r*v*0.91,-1.0+u*2.8,5.47,14*k,WHITE,Color(LAVA,0),k)
				W.arc_b(b,p,r*v*0.67,1.8-u*2.8,4.73,9*k,GOLD,Color(RED,0),k)
			W.spark_b(b,p,r*0.66*k,GOLD,k,-0.63+u*0.45)
			W.burst_b(b,p,r*1.18,u,GOLD,LAVA,16,-0.6)
	b.flush(g)
