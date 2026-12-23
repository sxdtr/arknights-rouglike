extends RefCounted

# Small reusable shapes for the four effects. Oscillations use game time,
# never the combat RNG, and every point is batched in world coordinates.
const W=Color("fffef8")
const INK=Color("100f20")
const ROSE=Color("ff769d")
const PEARL=Color("ffdee0")
const GOLD=Color("ffd448")
const AZURE=Color("55caff")
const ICE=Color("c2f8ff")

static func glint(b,p,r,c,a=1.0,angle=0.0):
	if r<0.30 or a<0.012:return
	var u=Vector2.from_angle(angle)*r
	var v=u.orthogonal()
	b.quad(p-u,p-v*0.18,p+u,p+v*0.18,Color(c,a))
	b.quad(p-v*1.25,p-u*0.14,p+v*1.25,p+u*0.14,Color(c,a))
	b.diamond(p,0.19*r,Color(W,a))

static func spike(b,base,tip,w,c,side=0.0):
	var d=base.direction_to(tip).orthogonal()
	var p=base.lerp(tip,0.24)+d*side
	b.quad(base,p+d*w,tip,p-d*w,c)

static func orbit(b,p,r,t,c,a,aspect=1.0):
	b.arc_ring(p,r,t,TAU,1.0,Color(c,0.54*a),48,aspect)
	for j in 4:
		var start=t+PI*0.5*j
		b.arc_ring(p,r+2.6,start,0.7,1.7,Color(c,0.9*a),10,aspect)
		var pt=p+Vector2(cos(start),aspect*sin(start))*r
		b.diamond(pt,2.1,Color(W,a))

static func crescent(b,p,axis,r,half_width,thick,tip,core,skew=1.0,turn=0.0):
	var start=b.strip_begin()
	var steps=28
	for j in range(steps+1):
		var f=float(j)/steps
		var direction=Vector2.from_angle(axis+(2.0*f-1.0)*half_width)*Vector2(1,skew)
		var envelope=sin(PI*f)
		var w=thick*envelope*(1.0+turn*(2.0*f-1.0))
		b.strip_push(p+direction*r,p+direction*(r-w),Color(tip,tip.a*minf(1.0,envelope*3.5)),Color(core,core.a*envelope))
	b.strip_end(start,steps)

static func burst(b,p,r,t,count,c,tilt=0.0):
	var a=1.0-t
	for j in count:
		var v=Vector2.from_angle(tilt+TAU*j/count+0.13*sin(j*4.7))
		var end=p+v*r*(0.72+0.32*sin(j*19.7))*(0.28+0.91*(1.0-a*a))
		spike(b,end-v*r*0.51*a,end,1.9*a,Color(c,a))
		if j%3==0:b.diamond(end+v*5,a*2.1,Color(W,a))

static func dart(b,p,dir,r,c,a=1.0):
	var w=dir.orthogonal()
	b.tri(p+dir*r,p-w*(r*0.25),p-dir*(r*2.5),Color(c,0.87*a))
	b.tri(p+dir*r,p+w*(r*0.25),p-dir*(r*2.5),Color(c,0.52*a))
	spike(b,p-dir*r*1.5,p+dir*r,0.095*r,Color(W,a))
