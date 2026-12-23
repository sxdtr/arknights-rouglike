extends "res://scripts/kazimierz/light.gd"

const Gear=preload("res://scripts/kazimierz/gear.gd")
const SLEEP=Color("b4c8ff")
const HALO=Color("ffa456")

static func escutcheon(b,p,r,angle,a):
	var nodes=PackedVector2Array()
	for point in [Vector2(0,-1),Vector2(0.84,-0.61),Vector2(0.63,0.43),Vector2(0,1.1),Vector2(-0.63,0.43),Vector2(-0.84,-0.61)]:
		nodes.push_back(p+point.rotated(angle)*r)
	b.poly(nodes,Color(Y,a*0.27))
	nodes.push_back(nodes[0])
	b.polyline(nodes,1.6,Color(CREAM,a))
	b.line(nodes[0],nodes[3],1.0,Color(W,a))
	b.line(nodes[1].lerp(nodes[2],0.4),nodes[5].lerp(nodes[4],0.4),1.1,Color(W,a))
	b.diamond(p,r*0.31,Color(W,a))

static func radiant(g,b):
	var mode=g.sui.stance(g)
	if mode==0:return
	var t=g.run_time
	var p=g.player+Vector2.DOWN*15
	var tick=0.5+0.5*cos(t*3.9)
	b.glow(p+Vector2.UP*22,68,Y,0.25)
	mote(b,p,30,t,CREAM,11,94,0.78)
	if mode==1:
		for side in [-1,1]:
			var root=p+Vector2(side*11,1)
			for j in 3:
				var d=Vector2(side*(45-9*j+tick*3),-14+9*j)
				feather(b,root,root+d,3.7,Y,0.65)
	elif mode==2:
		for j in g.sui.shields:
			var rot=t*1.7+j*PI*0.5
			var at=p+Vector2(49*cos(rot),19*sin(rot)-34)
			b.glow(at,23,Y,0.67)
			escutcheon(b,at,10+1.7*sin(rot),-cos(rot)*0.16,0.95)
			b.arc_ring(p+Vector2.UP*34,49,rot-1.1,0.84,1.45,Color(Y,0.77),11,0.39)
	else:
		wings(b,p+Vector2.UP*39,t,0.82,0.85,false)
		var foot=g.sui.sun+Vector2.DOWN*11
		var center=foot+Vector2.UP*47
		corona(b,foot,g.sui.AURA,t*0.56,Y,0.86)
		b.glow(center,74,Y,0.69)
		beam(b,foot,center+Vector2.UP*138,21,Y,0.48)
		for i in 12:
			var u=Vector2.from_angle(t*0.33+i*PI/6)
			S.spike(b,center+u*24,center+u*(38+tick*6+(10 if i%3==0 else 0)),2,Color(CREAM,0.68))
		b.arc_ring(center,28,0,TAU,1.2,Color(W,0.78),48)
		b.arc_ring(center,24,0,TAU,1.2,Color(Y,0.78),48)
		mote(b,foot,33,t,Y,14,101,0.92)
		# Use the same crossguard and pommel as the blade over her shoulder.
		b.flush(g)
		Gear.Paint.place(g,Gear.Sun,center,1,PI,0.285,Vector2(92,197))
		S.glint(b,center,11+5*tick,CREAM,0.85,0.8)
		S.glint(b,foot,14,W,0.9,0)

static func paladin(g,b):
	var p=g.player+Vector2.DOWN*14
	var t=g.run_time
	if g.sui.primed:
		b.glow(p+Vector2.UP*26,51,ROSE,0.48)
		for i in 3:
			var q=p+Vector2.from_angle(i*TAU/3+t*1.93)*Vector2(41,15)
			S.glint(b,q,6.7,CREAM)
			b.arc_ring(p,41,t*1.93+i*TAU/3-1.83,1.67,2.6,Color(ROSE,0.69),12,0.36)
	match g.sui.stance(g):
		2:
			var r=g.sui.REST
			corona(b,p,r,t*0.42,HALO,0.69)
			for j in 7:
				var angle=j*TAU/7-t*0.85
				var pos=p+Vector2.from_angle(angle)*Vector2(r*0.85,r*0.32)-Vector2.DOWN*(17+9*sin(angle*3))
				b.arc_ring(pos,5.6,angle,5.2,1.1,Color(CREAM,0.64),14)
				S.glint(b,pos+Vector2(-3,-3),2.8,CREAM,0.65)
			mote(b,p,50,t,ROSE,15,90,0.7)
		3:
			wings(b,p+Vector2.UP*38,t,0.96,1.19,true)
			var halo=p+Vector2.UP*(87+3*sin(t*3.2))
			corona(b,halo,23,t,HALO,0.89)
			b.glow(halo,40,HALO,0.32)
			mote(b,p,69,t,Y,17,119,0.85)

static func mark(b,e,height,t):
	var p=e.p+Vector2(e.r+12,-height-maxf(e.r+27,52))
	if e.get("slumber",0)>0:
		# A crescent and two floating bubbles, distinct from the stun stars.
		var q=p+Vector2(0,3.0*sin(t*3))
		b.glow(q,20,SLEEP,0.76)
		S.crescent(b,q,-3.93,9.5,2.33,5.4,CREAM,W)
		S.glint(b,q+Vector2(3,-3),4.5,W)
		for j in 2:
			var pos=q+Vector2(11+6*j,-7-6*j+2.6*sin(t*3+j))
			b.arc_ring(pos,3.4-1.2*j,0,TAU,1.2,Color(SLEEP,0.9),12)
			b.diamond(pos-Vector2.ONE,1.2,W)
	if e.get("sunlit",false):
		var base=e.p+Vector2.DOWN*9
		corona(b,base,e.r+11,t,Y,0.8)
		for i in [-1,1]:
			var q=base+Vector2(i*(e.r+5),0)
			beam(b,q,q+Vector2.UP*51,3.4,CREAM,0.78)
			S.glint(b,q+Vector2.UP*9,6,Y)
		S.glint(b,p,8,Y)
		b.diamond(p,4,W)

static func spear(b,f,t,muzzle):
	var p=f.p+Vector2.UP*10
	var dir=Vector2.from_angle(f.angle)
	var side=dir.orthogonal()
	var a=smoothstep(0.03,0.16,t)*(1.0-smoothstep(0.4,0.91,t))
	var r=f.size*(0.5+0.5*smoothstep(0.03,0.37,t))
	if f.mode in [0,2]:
		fan(b,p,f.angle+f.face*(0.7-1.2*t),r,1.83,21 if f.mode==0 else 45,Y,a)
		if f.mode==2:fan(b,p,f.angle-0.28*f.face,r*0.73,1.92,16,CREAM,a)
		return
	var base=p.lerp(muzzle,0.55)
	var tip=p+dir*(r+14)
	var width=13 if f.mode==1 else 22
	for j in [-1,1]:
		var q=base+side*j*width
		b.tri(q,base-dir*8,tip,Color(Y,a*0.61))
		S.spike(b,q+dir*9,tip+side*j*4,2.2*a,Color(CREAM,a))
		feather(b,tip-dir*9,tip-dir*53+side*j*(16+8*t),4.7,Y,a)
		for i in 5:
			var fragment=p+dir*(0.34+r*(0.1+i*0.16+t*0.29))+side*(10+0.3*width+10*sin(i*3.2+t*3))*j
			beam(b,fragment,fragment-dir*38,1.75,Y,a)
	S.spike(b,base,tip,5.1*a,Color(W,a))
	b.glow(tip,54,Y,a*0.69)
	lens(b,p+dir*r*0.60,f.angle,(21+16*t)*a,CREAM,a)
	S.glint(b,tip,18*a,W,a,f.angle+0.8)

static func landing(b,f,t):
	var p=f.p+Vector2.DOWN*10
	var a=1.0-t
	var r=f.size*(1.0-pow(a,4))
	corona(b,p,r,2.5*t,Y,a)
	var top=p+Vector2.UP*310
	beam(b,p,top,(31+28*t)*a,Y,a*0.91)
	beam(b,p,top,15*a,W,a)
	b.glow(p,r,AMBER,a*0.84)
	for j in 12:
		var dir=Vector2.from_angle(PI*j/6)
		var q=p+dir*Vector2(1,0.4)*r
		var h=59+(j%3)*25
		beam(b,q,q+Vector2.UP*h,6*a,Y,a)
		S.spike(b,q,q+Vector2.UP*h*0.61,2.5*a,Color(W,a))
		S.glint(b,q,9*a,CREAM,a)
		var splinter=p+dir*Vector2(1,0.54)*r*1.16-Vector2.DOWN*h*sin(t*PI)*0.68
		b.diamond(splinter,4.6*a,Color(CREAM,a))

static func treatment(b,f,t):
	var p=f.p+Vector2.UP*21
	var origin=f.source+Vector2.UP*15
	var a=sin(t*PI)
	if origin.distance_to(p)>20:
		var last=origin
		for j in 16:
			var u=minf(1.0,t*1.65)*(j+1)/16.0
			var point=origin.lerp(p,u)+Vector2.UP*65*sin(u*PI)
			b.line(last,point,1.0+j*0.1,Color(CREAM,a*(j+1)/16.0))
			if j%5==0:S.glint(b,point,3.8,CREAM,a)
			last=point
		feather(b,last+Vector2(-14,7),last+Vector2(3,-5),3.2,HALO,a)
	var q=p-Vector2.DOWN*(27*t)
	b.glow(q,39,HALO,a*0.67)
	for i in 2:
		var v=Vector2.from_angle(PI*i*0.5)
		b.line(q-v*11,q+v*11,5.5,Color(ROSE,a))
		b.line(q-v*9,q+v*9,3.25,Color(W,a))
	mote(b,p+Vector2.DOWN*34,24,t*1.4,CREAM,9,73,a)

static func effect(b,f,t,muzzle):
	var p=f.p+Vector2.UP*14
	var a=1.0-t
	var r=f.size
	match f.kind:
		"kz_fall":landing(b,f,t)
		"kz_lance":spear(b,f,t,muzzle)
		"kz_mend":treatment(b,f,t)
		"kz_leap":
			for j in range(-3,4):
				var y=Vector2.DOWN*(j*8)
				beam(b,p+y,f.source+y+Vector2.UP*14,3.0,CREAM,0.93*a)
		"kz_oath","kz_bloom":
			var pal=f.kind=="kz_bloom"
			var c=ROSE if pal else Y
			var root=p+Vector2.DOWN*27
			var size=r*(1.0-pow(a,3))
			corona(b,root,size,t,c,a)
			b.glow(p,size*1.15,c,a*0.55)
			for i in 14:
				var dir=Vector2.from_angle(i*TAU/14+0.55*t)
				var at=root+Vector2(1,0.44)*dir*size-Vector2.DOWN*45*t
				feather(b,at-dir*17,at+dir*8-Vector2.DOWN*13,4.6,c,a)
				S.glint(b,at,5.2*a,CREAM,a)
		"kz_seal":
			escutcheon(b,p,r*0.78,0,a)
			for j in 10:
				var dir=Vector2.from_angle(j*PI/5+f.mode)
				var piece=p+dir*r*(0.38+1.28*t)
				S.spike(b,piece,piece+dir*19*a,4*a,Color(CREAM,a))
		"kz_sunhit":
			flare(b,p,r,t,Y,f.angle)
			if f.mode==4:
				S.spike(b,p+Vector2.DOWN*30,p+Vector2.UP*129,5*a,Color(CREAM,a))
				S.glint(b,p,31*a,W,a)
		"kz_crescent":
			var axis=f.angle+f.face*(1.0-2.0*smoothstep(0.0,0.71,t))
			var k=sin(PI*t)
			var col=CREAM if f.mode==2 else HALO
			fan(b,p,axis,r,2.15,34 if f.mode>0 else 20,col,k)
			if f.mode>0:
				fan(b,p,axis+0.4*f.face,r*0.87,1.7,17,ROSE,k)
				for i in 7:
					var dir=Vector2.from_angle(axis+0.27*(i-3))
					feather(b,p+dir*(r-4),p+dir*(r+13*t)+dir.orthogonal()*15*f.face,3.6,col,k)
		"kz_blossom":
			flare(b,p,r,t,HALO)
			if f.mode>0:
				for j in 6:
					var ray=Vector2.from_angle(j*PI/3+t)
					feather(b,p+ray*6,p+ray*r*(0.5+t),7,ROSE,a)
