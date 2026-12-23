extends "res://scripts/iberia/strokes.gd"
const Gear=preload("res://scripts/iberia/gear.gd")
const METAL=Color("c9ceda")
const LILAC=Color("b4aeff")

static func filaments(b,one,two,t,a,mode):
	var d=two-one
	var normal=d.normalized().orthogonal()
	var n=clampi(roundi(d.length()/10.0),9,40)
	b.line(one,two,3.6,Color(INK,0.72*a))
	b.line(one,two,1.1,Color(METAL,a*0.92))
	for signum in [-1,1]:
		var prev=one
		for j in range(1,n+1):
			var u=float(j)/n
			var q=one+d*u+normal*(2.5*signum*sin(t*3+u*19)*sin(PI*u))
			b.line(prev,q,0.95,Color(PEARL if signum==1 else ICE,a*(0.59+0.24*sin(u*14-t*4))))
			prev=q
		var fraction=fposmod(t*0.23+signum*0.27,1.0)
		var p=one+d*fraction
		spike(b,p-d.normalized()*13,p+d.normalized()*14,1.66,Color(W,0.88*a))
		if mode==2:glint(b,p,4.2,ICE,a)

static func cell(b,p,r,t,a,large=false):
	b.glow(p,2.6*r,Color("b6bbff"),0.3*a)
	b.circle(p,r*0.48,Color(INK,0.93*a))
	b.arc_ring(p,r*0.72,t,TAU,1.1,Color(METAL,a),16)
	for i in (12 if large else 8):
		var angle=TAU*i/(12 if large else 8)+t
		var dir=Vector2.from_angle(angle)
		var tip=p+dir*r*(1 if i%2 else 1.44)
		spike(b,p-dir*0.17*r,tip,0.19*r,Color(W if i%2==0 else METAL,a))
		spike(b,p,tip-dir*2,0.10*r,Color(INK,0.72*a))
	b.diamond(p,r*0.46,Color(INK,a))
	glint(b,p,r*0.68,W,a,0.27)

static func field(g,b):
	for u in g.sui.units:
		if u.age<0:continue
		var t=u.age
		var a=clampf(minf(t*6.0,(u.life-t)*3.5),0,1)
		if u.mode==1:
			var r=u.radius
			b.circle(u.p,r,Color(Color("1c2041"),0.19*a),64)
			b.arc_ring(u.p,r,0,TAU,4.8,Color(INK,0.35*a),76)
			orbit(b,u.p,r,t*0.43,METAL,a)
			b.arc_ring(u.p,r-5,-t*0.32,TAU,1.3,Color(ICE,0.29*a),64)
			for j in 52:
				var ang=j*TAU/52+t*0.24
				var v=Vector2.from_angle(ang)
				var q=u.p+v*(r-9)
				var opacity=a*(0.67+0.29*sin(t*4+j))
				if j%4==0:glint(b,q,3.9,PEARL,opacity,ang)
				else:b.line(q,q+v*(2 if j%2==0 else 4),1.1,Color(W,opacity))
			for j in 3:
				var f=fposmod(t*0.55+j/3.0,1.0)
				b.arc_ring(u.p,r*f,t+j*2.1,1.4,1.1,Color(METAL,a*(1-f)*0.48))
			cell(b,u.p,16,t*0.28,a,true)
		else:
			var shape=u.shape
			b.poly(shape,Color(Color("34264f") if u.mode==2 else Color("d7eeff"),a*(0.17 if u.mode==2 else 0.10)))
			for j in shape.size():
				filaments(b,shape[j],shape[j-1],t+j,a,u.mode)
			for j in shape.size():
				var p=shape[j]
				if u.mode==0:
					glint(b,p,7.0,W,a,PI*0.25)
				else:
					orbit(b,p,15+2*cos(t*3+j),t,LILAC,a,0.56)
					cell(b,p,12,t*0.31+j,a)
			if u.mode==2:
				var heat=clampf(t/15.0,0,1)
				orbit(b,u.p,21+13*heat,-t*0.56,LILAC,a*0.7)
				glint(b,u.p,11+5*heat,W,a*0.86,t*0.27)

static func nova(b,p,r,t,mode):
	var a=1.0-t
	var k=sin(PI*sqrt(t))
	var radius=r*(0.34+0.70*(1.0-a*a))
	b.glow(p,r*1.6,LILAC,0.45*a)
	b.circle(p,radius*0.71,Color(INK,k*0.83),24)
	for j in 3:
		crescent(b,p,j*2.094+t*4.6,radius,1.17,r*0.44,Color(ICE if j%2 else PEARL,a),Color(INK,k*0.89),1.0,0.8)
	b.arc_ring(p,radius*0.89,t*5,TAU,1.4,Color(W,0.85*a),27)
	glint(b,p,r*0.91,Color("c9bcff"),k,t*0.42)
	glint(b,p,r*0.47,W,k,PI*0.25)
	burst(b,p,r*1.44,t,10 if mode==2 else 7,METAL)

static func effect(g,b,f,t):
	var p=f.p
	var r=f.size
	var a=1.0-t
	match f.kind:
		"ib_toss":
			var v=f.p-f.source
			var q=f.source+v*t+Vector2.UP*sin(PI*t)*77.0
			for signum in [-1,1]:
				var start=maxf(0,t-0.38)
				var last=f.source+v*start+Vector2.UP*sin(PI*start)*77
				for j in range(1,11):
					var u=lerpf(start,t,j*0.10)
					var point=f.source+v*u+Vector2.UP*sin(PI*u)*77+v.normalized().orthogonal()*signum*2.8*sin(PI*j*0.10)
					b.line(last,point,j*0.20,Color(ICE if signum==1 else PEARL,0.09*j))
					last=point
			cell(b,q,11,t*PI,a*0.3+0.7)
		"ib_nova":nova(b,p,r,t,f.mode)
		"ib_ward":
			orbit(b,p+Vector2.DOWN*8,r*(1.0-0.43*a),-t*2,ICE,a,0.45)
			for j in 6:
				var q=p+Vector2(cos(j*1.05+t)*r*0.7,sin(j*1.05+t)*12-42*t)
				glint(b,q,5,W,sin(PI*t))

static func bolt(g,b,shot,pt):
	var v=shot.v.normalized()
	b.glow(pt,22,ICE,0.43)
	for j in [-1,1]:
		var offset=j*v.orthogonal()
		spike(b,pt-v*46+offset*5,pt,1.5,Color(W,0.75),-2.1*j)
	Gear.place(g,Gear.Mercury,pt,1,v.angle()+PI,0.218,Vector2(28,30))
	glint(b,pt-v*3,4.4,W)
