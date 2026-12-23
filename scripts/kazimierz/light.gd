extends RefCounted

const S=preload("res://scripts/iberia/strokes.gd")
const W=Color("fffef5")
const CREAM=Color("fff4b3")
const Y=Color("ffcf4a")
const AMBER=Color("ff9021")
const COPPER=Color("c35819")
const ROSE=Color("ff9077")
const CYAN=Color("6cedff")
const ICE=Color("ecfffb")
const RED=Color("ff3520")

# Reusable light strips. All particles are functions of the game clock
# or an effect's lifetime, so pause and network replay hold the same pose.
static func beam(b,p,q,w,c,a):
	var v=p.direction_to(q).orthogonal()
	b.poly_colors(PackedVector2Array([p+v*w,p-v*w,q-v*w*0.32,q+v*w*0.32]),
		PackedColorArray([Color(c,a),Color(c,a),Color(c,0),Color(c,0)]))

static func lens(b,p,axis,r,c,alpha,ratio=0.35):
	var u=Vector2.from_angle(axis)
	var v=u.orthogonal()
	var prev=p+u*r*ratio
	for j in range(1,33):
		var theta=TAU*j/32.0
		var point=p+(u*cos(theta)*ratio+v*sin(theta))*r
		b.line(prev,point,0.85+1.40*sin(theta*1.5)*sin(theta*1.5),Color(c,alpha))
		prev=point

static func fan(b,p,angle,r,span,w,color,a,aspect=1.0,tilt=0.0):
	if a<0.01 or w<0.1:return
	var base=b.strip_begin()
	var n=36 if r>145 else 24
	for i in n+1:
		var u=float(i)/n
		var theta=angle+(u-0.5)*span
		var dir=Vector2.from_angle(theta)*Vector2(1,aspect)
		var v=maxf(0,sin(PI*u))
		var tail=w*pow(v,0.72)*(1+tilt*(u-0.5))
		b.strip_push(p+dir*r,p+dir*(r-tail),Color(color,a*minf(1,v*3)),Color(color,0))
	b.strip_end(base,n)
	S.crescent(b,p,angle,r,span*0.5,minf(7,w*0.24),Color(W,a),Color(CREAM,0.53*a),aspect,tilt*0.36)

static func corona(b,p,r,t,c,a):
	var q=Vector2(1,0.40)
	b.arc_ring(p,r,t,TAU,1.6,Color(c,0.56*a),44,q.y)
	b.arc_ring(p,r-7,t,TAU,1.1,Color(c,0.34*a),44,q.y)
	for i in 8:
		var theta=t+TAU*i/8
		var dir=Vector2.from_angle(theta)
		var node=p+dir*q*(r+2)
		b.arc_ring(p,r+2,theta+0.09,0.59,2.7,Color(c,0.74*a),8,q.y)
		b.diamond(node,2.0+1.0*(i%2),Color(W,0.82*a))
		b.line(p+dir*q*(r-5),p+dir*q*(r-13),0.95,Color(CREAM,0.75*a))

static func mote(b,p,r,t,c,n,h,alpha):
	for i in n:
		var u=fposmod(0.61*t+i*0.382,1.0)
		var a=sin(PI*u)*alpha
		var q=p+Vector2(r*(sin(i*14.3)+0.1*sin(t*4+u*9)),8*sin(i*2.33)-h*u)
		if i%4==0:S.glint(b,q,4.6*a,c,a,0.14)
		else:b.diamond(q,1.1+0.86*a,Color(c,a))

static func flare(b,p,r,t,c,axis=0.0):
	var a=1.0-t
	b.glow(p,r*(1.3+0.3*a),c,0.79*a)
	b.glow(p,r*0.54,W,0.75*a)
	S.burst(b,p,r,t,9,c,axis)
	S.glint(b,p,r*0.76*a,CREAM,a,axis+0.55)
	S.glint(b,p,r*0.48*a,W,a,axis)
	b.arc_ring(p,r*(0.19+0.63*t),axis+3*t,4.84,1.8*a,Color(c,a*0.67),24)

static func feather(b,base,end,w,c,a):
	var dir=base.direction_to(end)
	var side=dir.orthogonal()*w
	var center=base.lerp(end,0.46)
	b.quad(base,center+side,end,center-side*0.54,Color(c,a))
	b.tri(base,center+side*0.73,end,Color(W,0.82*a))
	b.line(base,end,0.83,Color(CREAM,0.91*a))
	for j in 3:
		var pos=center.lerp(end,j*0.21)
		b.line(pos,pos+side*(0.65-0.14*j)+dir*w*0.83,0.73,Color(W,0.7*a))

static func wings(b,p,t,alpha,span,peach):
	var pulse=0.5+0.5*sin(t*3.2)
	for side in [-1,1]:
		var q=Vector2(side,1)
		var root=p+Vector2(6*side,0)
		var hinge=root+q*Vector2(25,-8-4*pulse)*span
		var hue=ROSE if peach else Y
		b.glow(hinge,52*span,hue,alpha*0.58)
		for j in range(8,-1,-1):
			var u=j/8.0
			var base=hinge+q*Vector2(-9*u,7*u)*span
			var tip=root+q*Vector2(68-31*u+7*sin(PI*u),-43+67*u-8*pulse*(1-u))*span
			feather(b,base,tip,7.5*span,hue,alpha*(0.78-0.3*u))
			if j%2==0:S.glint(b,tip+q*Vector2(2,-4),2.2*span,CREAM,alpha)
		for j in 5:
			var angle=-0.87+j*0.43
			var tip=hinge+Vector2.from_angle(angle)*q*(17.0+5.0*pulse)*span
			feather(b,root+q*Vector2(5,0),tip,5.4*span,CREAM,0.9*alpha)
		S.spike(b,root+Vector2.DOWN*7,hinge+q*Vector2(6,-7),4*span,Color(W,alpha))
		S.glint(b,hinge,8*span,CREAM,alpha)
