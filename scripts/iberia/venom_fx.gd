extends "res://scripts/iberia/strokes.gd"
const HONEY=Color("ffb400")
const CITRON=Color("ffef56")
const SOOT=Color("090913")
const EARTH=Color("603819")

static func spine(b,p,v,length,w,a):
	var end=p+v*length
	var side=v.orthogonal()
	spike(b,p-v*5,end,w+1.5,Color(SOOT,a))
	spike(b,p+side*w*0.14,end-v*3,w*0.74,Color(HONEY,a))
	b.tri(p+side*w*0.68,p+v*length*0.48,p+v*1.1,Color(CITRON,a))
	b.line(p+side*w*0.86,p+v*length*0.74,0.88,Color(W,a*0.64))

static func flecks(b,p,r,t,a,n=12):
	for j in n:
		var v=Vector2.from_angle(2.4*j+0.33)
		var q=p+v*r*(0.25+0.77*t)*(0.63+0.34*cos(15*j))+Vector2.DOWN*17*t*t
		var w=(1.2+0.93*sin(j*5.3))*a
		b.circle(q,w+0.76,Color(SOOT,a),6)
		if j%4:b.circle(q,w,Color(HONEY,a),6)
		if j%3==0:spike(b,q,q+v*r*0.33*a,w,Color(SOOT,a))

static func hero(g,b,behind):
	var t=g.run_time
	var rank=g.sui.mastery(g)
	var guard=g.buffs[1]>0
	if not guard and rank==0 and g.buffs[0]<=0:return
	var p=g.player+Vector2.UP*21
	var r=44.0+1.12*sin(3*t)
	var floor_pt=g.player+Vector2.DOWN*12
	if behind:
		b.glow(floor_pt,53,HONEY,0.25)
		b.arc_ring(floor_pt,38,t*1.75,TAU,4.9,Color(SOOT,0.72),36,0.33)
		orbit(b,floor_pt,36,t*1.52,GOLD,0.8,0.34)
		for j in 17:
			var x=sin(j*6.71)
			var q=floor_pt+Vector2(x*37,cos(j*19.3)*7)
			var axis=Vector2(x*0.52,-0.9)
			spine(b,q,axis,(6+absf(x)*(9.0+7.8*sin(j*12.1+t*4)))*(1+rank*0.24),1.7,0.82)
	if guard:
		var first=PI if behind else 0.0
		b.arc_ring(p,r,first,PI,3.9,Color(SOOT,0.85),28)
		b.arc_ring(p,r,first,PI,1.6,Color(GOLD,0.95),28)
		b.arc_ring(p,r-4,first,PI,1.0,Color(EARTH,0.85),28)
		for j in range(9):
			var rad=first+fposmod(j*PI/9.0+t*0.84,PI)
			var v=Vector2.from_angle(rad)
			var q=p+v*r
			spine(b,q,v.rotated(-0.31),8.8+4.6*sin(rad*5-t*5),1.9,0.93)
			b.diamond(q,1.8,Color(W,0.82))
	elif rank>0 and behind:
		for j in rank:
			var side=g.facing if j==0 else -g.facing
			var root=p+Vector2(19*side,-8)
			var d=Vector2(side,-0.33).normalized()
			spine(b,root,d,39+3*sin(t*3),4,0.96)
			spine(b,root+Vector2.DOWN*3,d.rotated(0.23*side),26,2,0.82)
	if not behind:
		for j in 8:
			var f=fposmod(t*0.93+j*0.618,1.0)
			var q=floor_pt+Vector2(cos(j*5.65+t)*36,-66*f)
			b.diamond(q,1.4,Color(CITRON,sin(f*PI)))

static func mark(b,e,t,h):
	var p=e.p+Vector2(0,10-h)
	var a=minf(1.0,e.venom*4.0)
	for j in 4:
		var f=fposmod(t*1.18+0.25*j+e.phase,1.0)
		var q=p+Vector2((j-1.5)*8+sin(f*6.1)*3,-39*f)
		var end=q+Vector2(-2,-11)
		spike(b,q,end,2.6,Color(SOOT,a*sin(PI*f)))
		spike(b,q,end,1.1,Color(CITRON,a*sin(PI*f)))
	b.arc_ring(p,e.r*0.93,t,4.84,2.4,Color(SOOT,0.83*a),16,0.34)
	b.arc_ring(p,e.r*0.93,t,2.71,1.2,Color(HONEY,0.97*a),12,0.34)

static func sweep(b,f,t):
	var p=f.p
	var r=f.size
	var grit=f.mode
	var k=sin(smoothstep(0,1,t)*PI)
	var axis=f.angle+lerpf(-0.97,0.91,smoothstep(0.0,0.85,t))*f.face
	var half_angle=0.62+0.78*k
	var w=(22.0+4.5*grit)*k
	crescent(b,p,axis,r+2,half_angle,w,Color(SOOT,k),Color(SOOT,k*0.1),1.0,f.face*0.7)
	crescent(b,p,axis,r-3,half_angle*0.96,w*0.74,Color(HONEY,k),Color(EARTH,k*0.75),1.0,0.64*f.face)
	crescent(b,p,axis,r-5,half_angle*0.92,w*0.36,Color(CITRON,k),Color(HONEY,0.52*k),1.0,0.85*f.face)
	for j in 7:
		var extra=sin(j*41.32)
		var color=SOOT if j%3==0 else (CITRON if j%2 else HONEY)
		crescent(b,p,axis+extra*0.39,r-9.2+14.7*cos(j*8.41),half_angle*0.71,2.9+extra,Color(color,k*0.82),Color(color,0.08*k))
	for j in 18:
		var radial=Vector2.from_angle(axis+sin(j*13.7)*half_angle)
		var tip=p+radial*r*(0.87+0.26*sin(j*13.1)+0.11*t)
		var offset=radial.orthogonal()*f.face
		spike(b,tip-offset*5,tip+offset*(5.0+18.0*sin(j*3.91)),1.36*k,Color(GOLD if j%2 else SOOT,k))
		b.circle(tip,(1.25+0.7*cos(j))*k,Color(CITRON,k),6)
	glint(b,p+Vector2.from_angle(axis)*r*0.92,11*k,CITRON,k,0.44)

static func effect(b,f,t):
	var a=1.0-t
	var p=f.p
	var r=f.size
	match f.kind:
		"ib_saber":sweep(b,f,t)
		"ib_ink":
			b.glow(p,34,HONEY,0.47*a)
			flecks(b,p,r*1.5,t,a,15)
			for j in 3:
				var dir=Vector2.from_angle(j*2.09+f.angle)
				spine(b,p,dir,r*(0.35+t),2.7*a,a)
			glint(b,p,13*a,GOLD,a,f.angle)
		"ib_crown","ib_retort":
			var rad=r*(1.0-0.67*a*a)
			var center=p+Vector2.UP*20
			b.arc_ring(center,rad,f.angle,TAU,3.4*a,Color(SOOT,a),48)
			b.arc_ring(center,rad-2,f.angle,TAU,1.9*a,Color(GOLD,a),48)
			for j in 14:
				var d=Vector2.from_angle(f.angle+TAU*j/14+t*0.45)
				spine(b,center+d*rad*0.76,d,22+t*8,2.7,a)
			flecks(b,center,r*1.32,t,a,21)

static func bolt(b,shot,q):
	var v=shot.v.normalized()
	var r=31 if shot.mode==6 else 43
	var d=v.orthogonal()
	spike(b,q-v*(r+14),q,4.7,Color(EARTH,0.80))
	spine(b,q-v*r*0.69,v,0.96*r,3.3,1.0)
	for signum in [-1,1]:
		var w=d*signum
		spike(b,q-w*3.0-v*4,q-w*(5.6+1.7*sin(shot.age*41))-v*56,1.35,Color(GOLD,0.89))
		for j in 3:
			var t=fposmod(shot.age*7+j/3.0,1)
			var point=q-v*(r+t*31)+w*(5+4.7*sin(j*7+t*3))
			b.diamond(point,1.38,Color(HONEY,1.0-t))
