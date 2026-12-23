extends "res://scripts/iberia/strokes.gd"
const Gear=preload("res://scripts/iberia/gear.gd")
const DEEP=Color("1750ab")
const AQUA=Color("65ffd7")
const SUN=Color("ffda7d")

static func ripple(b,p,r,t,a):
	var radius=r*(0.22+0.78*t)
	b.arc_ring(p,radius,-t,TAU,1.34,Color(ICE,a*(1.0-t)),24,0.39)
	b.arc_ring(p,radius*0.69,t*3,3.5,1.3,Color(AZURE,a*(1.0-t)),16,0.39)
	b.diamond(p,2.6*(1.0-t),Color(W,a))

static func field(g,b):
	if g.buffs[0]>0:
		var t=5-g.buffs[0]
		var p=g.sui.rain_at
		var r=g.sui.RAIN
		var a=minf(1.0,minf(t*4,g.buffs[0]*3))
		var corners=PackedVector2Array([p+Vector2(-r,-r),p+Vector2(r,-r),p+Vector2(r,r),p+Vector2(-r,r)])
		b.poly(corners,Color(DEEP,0.21*a))
		for i in 4:
			var q=corners[i]
			b.line(q,corners[i-1],2.3,Color(AZURE,0.64*a))
			b.line(q,q.lerp(corners[i-1],0.15),2.6,Color(ICE,a))
			b.line(q,q.lerp(corners[(i+1)%4],0.15),2.6,Color(ICE,a))
			b.glow(q,18,AZURE,0.41*a)
			glint(b,q,5.2,ICE,a)
		# Every streak and its own expanding impact are a single cyclic event.
		for j in 40:
			var end=p+Vector2(cos(6.81*j),sin(34.51*j))*r*0.93
			var f=fposmod(1.45*t+j*0.618034,1.0)
			if f<0.52:
				var head=end+Vector2(7,-82)*(1.0-f/0.52)
				var alpha=a*sin(f*PI/0.52)
				b.line(head,head+Vector2(1,-13),1.2,Color(ICE,alpha*0.73))
				b.diamond(head,1.49,Color(W,alpha))
			else:ripple(b,end,13.5,(f-0.52)/0.48,a*0.89)
		for j in 3:
			var u=fposmod(t*0.61+j/3.0,1.0)
			ripple(b,p,r*u,u,a)
	if g.buffs[2]<=0:return
	var time=g.run_time
	var center=g.player+Vector2.DOWN*11
	orbit(b,center,45,time*0.71,AZURE,0.91,0.40)
	for j in 8:
		var dir=Vector2.from_angle(TAU*j/8.0+time*0.71)
		var q=center+dir*Vector2(52,21)
		b.diamond(q,3.95,Color(INK,0.86))
		if j<int(g.buffs[2]):
			b.glow(q,8,SUN,0.4)
			glint(b,q,4.35,SUN,1.0)
	for j in 2:
		var angle=time*1.5+j*PI
		var pos=center+Vector2(sin(angle)*53.0,cos(angle)*18-12)
		crescent(b,center+Vector2.UP*12,PI*0.75-angle,53.0,0.79,7.4,Color(ICE,0.64),Color(AZURE,0.15),0.34,0.85)
		Gear.place(g,Gear.Ray,pos,1,atan2(0.34*sin(angle),-cos(angle)),0.147,Vector2(56,53))

static func helix(b,p,r,t,a):
	var top=p+Vector2.UP*102
	var base=p+Vector2.DOWN*9
	for signum in [-1,1]:
		var root=b.strip_begin()
		for i in 19:
			var u=i/18.0
			var wave=sin(1.54*TAU*u-t*6.0)
			var q=base.lerp(top,u)
			q.x+=signum*wave*r*0.68*(1.0-0.43*u)
			var width=(4.0+2.0*cos(6*u+t*2))*sin(u*PI)
			b.strip_push(q+Vector2.LEFT*width,q+Vector2.RIGHT*width,Color(ICE,a*(1.0-u)),Color(AZURE,a*0.22))
		b.strip_end(root,18)
		b.line(base+Vector2.RIGHT*17*signum,top+Vector2.RIGHT*17*signum,1.7,Color(ICE,0.42*a))
	for j in 13:
		var u=fposmod(j*0.618+1.11*t,1.0)
		var q=base.lerp(top,u)+Vector2.RIGHT*(sin(j*5.4+u*3.0)*30)
		glint(b,q,1.6+3.0*sin(PI*u),W,a*(1-u))
	b.poly_colors(PackedVector2Array([top+Vector2.LEFT*10,top+Vector2.RIGHT*10,base+Vector2.RIGHT*15,base+Vector2.LEFT*15]),
		PackedColorArray([Color(AZURE,0),Color(AZURE,0),Color(AZURE,0.42*a),Color(AZURE,0.42*a)]))

static func stream(b,f,t):
	var head=smoothstep(0.0,0.68,t)
	var tail=smoothstep(0.25,1.0,t)
	var a=sin(t*PI)
	var d=f.source.distance_to(f.p)
	var bow=clampf(0.29*d,33.0,99.0)
	var knot=f.source.lerp(f.p,0.5)+Vector2(42.0 if d<36 else 0.0,-bow*2)
	var previous=f.source.bezier_interpolate(knot,knot,f.p,tail)
	for j in range(1,16):
		var rate=j/15.0
		var u=lerpf(tail,head,rate)
		var next=f.source.bezier_interpolate(knot,knot,f.p,u)
		var c=AZURE.lerp(SUN if f.mode>0 else ICE,pow(u,3.0))
		b.line(previous,next,7.8*rate,Color(c,a*0.27))
		b.line(previous,next,2*rate,Color(c,a))
		if j%4==0:b.diamond(next+Vector2(3*sin(j),5*cos(j)),1.5,Color(W,a))
		previous=next
	glint(b,previous,9,ICE,a,0.2)
	b.glow(previous,17,SUN if f.mode else AZURE,a*0.64)

static func effect(b,f,t):
	var a=1.0-t
	var k=sin(PI*t)
	var p=f.p
	var r=f.size
	match f.kind:
		"ib_stream":stream(b,f,t)
		"ib_water","ib_beacon":
			var c=SUN if f.mode>0 else AZURE
			helix(b,p,r,t,k)
			b.glow(p+Vector2.UP*26,r*1.6,c,0.35*k)
			orbit(b,p+Vector2.DOWN*7,r*(1.0-0.61*a*a),t*2,c,a,0.43)
			if f.mode>0:
				glint(b,p+Vector2.UP*82,r*0.45,SUN,k,0.23)
				burst(b,p-Vector2.DOWN*21,r*1.6,t,15,ICE)
		"ib_splash":
			burst(b,p,r,t,9,ICE)
			b.glow(p,26,AZURE,0.44*a)
			b.arc_ring(p,r*(1-a*a),0,TAU,2*a,Color(ICE,a))
			glint(b,p,14,SUN if f.mode==2 else ICE,a,0.32)

static func bolt(b,shot,q):
	var v=shot.v.normalized()
	var color=SUN if shot.mode==2 else AZURE
	b.glow(q,22,color,0.46)
	for j in [-1,1]:
		var k=q-v*51+v.orthogonal()*sin(shot.age*19.0+j)*7.0
		spike(b,k,q,1.1,Color(AZURE,0.86))
	dart(b,q,v,13,color)
	b.circle(q,3.2,Color(W,0.86))
