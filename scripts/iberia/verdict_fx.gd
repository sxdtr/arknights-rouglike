extends "res://scripts/iberia/strokes.gd"

static func lift(e):
	var left=e.get("loft",0.0)
	if left<=0:return 0.0
	var age=e.loft_duration-left
	var top=30.0+3.3*sin(7.0*age)
	return top*smoothstep(0.0,0.14,age)*smoothstep(0.0,0.19,left)

static func feather(b,root,axis,extent,a):
	var u=Vector2.from_angle(axis)*extent
	var v=u.orthogonal()
	var tip=root+u+v*0.17
	var bend=root+u*0.66
	var end=root+u*0.28
	b.quad(root,end+v*0.13,bend+v*0.22,tip,Color(PEARL,a))
	b.quad(root,end-v*0.12,bend-v*0.11,tip,Color(W,a))
	b.line(root-u*0.27,bend,0.86,Color(W,a))
	b.line(bend,tip,0.74,Color(W,a))
	b.tri(end+v*0.16,end+u*0.17+v*0.16,end+u*0.05,Color(ROSE,0.61*a))

static func mark(b,e,t):
	var a=minf(1,e.loft*6.0)
	var base=e.p+Vector2.DOWN*10
	orbit(b,base,e.r*1.35,t*2.5,PEARL,a,0.37)
	for j in 3:
		var angle=t*3.35+j*TAU/3.0+e.phase
		var u=fposmod(t*0.76+j/3.0,1.0)
		var q=base+Vector2(cos(angle)*e.r*1.33,sin(angle)*11-40*u)
		feather(b,q,angle+1.2,9.7,sin(u*PI)*a)

static func field(g,b):
	if not g.sui.blocking(g):return
	var t=g.run_time
	var a=minf(1,g.buffs[2]*4)
	var p=g.player+Vector2.DOWN*10
	b.arc_ring(g.player,g.sui.VERDICT,0,TAU,1.0,Color(ROSE,0.31*a),76)
	orbit(b,p,49,t*1.73,PEARL,a,0.48)
	for j in 12:
		var q=p+Vector2.from_angle(j*PI/6+0.1*t)*Vector2(55,26)
		var left=j>=g.sui.rounds
		b.diamond(q,3.3 if left else 1.7,Color(ROSE if left else INK,a))
		if left:b.diamond(q,1.7,Color(W,a))

static func flurry(b,p,r,t,count):
	for j in count:
		var ang=j*TAU/count+0.31*sin(11.7*j)
		var dir=Vector2.from_angle(ang-0.5*t)
		var q=p+dir*r*(0.18+t*(0.71+0.23*sin(j*4.1)))+Vector2.DOWN*22*t*t
		feather(b,q,ang+0.56+2.0*t,13.0+5*sin(j*9.2),sin(PI*pow(t,0.7)))

static func pistol(b,f,t,muzzle):
	var p=f.p
	var a=1.0-t
	var axis=Vector2.from_angle(f.angle)
	var barrel=muzzle if muzzle!=null and t<0.8 else f.source+axis*32.0+Vector2.UP*26
	var dist=barrel.distance_to(p)
	var dir=barrel.direction_to(p)
	var impact=1.0-(1.0-t)*(1.0-t)
	# Streaks never cross the next target as the operator turns.
	if t<0.68 and dist>12:
		var start=barrel.lerp(p,smoothstep(0.16,0.68,t))
		var end=barrel.lerp(p,minf(1.0,0.63+t*3.6))
		b.line(start,end,4.8*a,Color(ROSE,0.72*a))
		b.line(start,end,1.4,Color(W,a))
		spike(b,barrel-dir*4,barrel+dir*39*a,10*a,Color(PEARL,a))
		glint(b,barrel,15*a,W,a,0.17)
		b.glow(barrel,31,ROSE,0.51*a)
		var shell=barrel-axis*(13+22*t)+Vector2.UP*(23*sin(t*PI))
		b.line(shell,shell+Vector2.from_angle(11*t)*6.8,2.45,Color(GOLD,a))
	var k=sin(PI*pow(t,0.56))
	var r=f.size*(0.31+0.61*impact)
	b.glow(p,60,ROSE,0.55*k)
	b.circle(p,r*0.78,Color(ROSE,0.20*a),24)
	b.arc_ring(p,r,0,TAU,3*a,Color(PEARL,a),30)
	var angle=0.55*f.mode
	for j in 3:
		var u=Vector2.from_angle(angle+PI/3*j)
		spike(b,p-u*r*0.52,p+u*r,4*a,Color(ROSE,a))
		spike(b,p-u*r*0.84,p+u*r*1.18,2.2*a,Color(W,a))
	burst(b,p,f.size,t,9,PEARL,angle)
	glint(b,p,16,W,a,angle)
	feather(b,p+Vector2(12*f.face+15*t,-r),angle,13,a)

static func effect(b,f,t,muzzle):
	var p=f.p
	var a=1.0-t
	var k=sin(t*PI)
	var r=f.size
	var dir=Vector2.from_angle(f.angle)
	match f.kind:
		"ib_edge":
			var start=f.angle+f.face*(1.48*t-0.62)
			crescent(b,p,start,r,1.1,13.0,Color(W,k),Color(ROSE,0.2*k),1.0,f.face*0.83)
			crescent(b,p,start-0.23*f.face,r-11,0.92,3.2,Color(ROSE,k),Color(PEARL,0.32*k))
			if t>0.3:
				var high=sin((t-0.3)*PI/0.7)
				crescent(b,p,f.angle+(0.88-t)*f.face,r-4,0.94,7.0,Color(PEARL,high),Color(W,0.13*high),0.83)
			if f.mode:flurry(b,p+dir*63,57,t,6)
		"ib_cross":
			b.glow(p,27,ROSE,0.45*a)
			glint(b,p,r*a,PEARL,a,0.45)
			burst(b,p,r,t,9,PEARL)
		"ib_up":
			var origin=p+Vector2.DOWN*13
			var tip=p-Vector2(0,22+74*sqrt(t))
			b.glow(p-Vector2(0,24),39,PEARL,0.56*a)
			spike(b,origin,tip,8.4*a,Color(INK,a))
			spike(b,origin,tip,4.8*a,Color(W,a))
			for side in [-1,1]:
				var point=p+Vector2(side*r*0.8,-24)
				crescent(b,point,PI if side>0 else 0.0,r*0.78,1.15,7,Color(PEARL,a),Color(W,0.1*a),1.61)
			flurry(b,p,r*1.4,t,7)
		"ib_gale":
			var side=dir.orthogonal()
			var head=p+dir*r*smoothstep(0.0,0.59,t)
			for j in [-1,0,1]:
				var d=side*48*j
				spike(b,p+d*0.29,head+d,8.1*a,Color(PEARL,0.74*a))
				spike(b,p+d*0.32,head+d,2.7*a,Color(W,a))
				feather(b,head+d,f.angle+0.49*j,22,a)
			crescent(b,head-dir*107,f.angle,110,0.87,15,Color(W,a),Color(ROSE,0.14*a))
			flurry(b,p+dir*r*0.57,r*0.62,t,15)
		"ib_rose","ib_judgment":
			var rad=r*(1.0-a*a)
			orbit(b,p,rad,t*2,PEARL,a)
			for j in 4:
				crescent(b,p,j*PI/2.0+t*2.4,rad,0.77,14,Color(W,a),Color(ROSE,0.06*a))
			flurry(b,p,r,t,22 if r>60 else 8)
		"ib_shot":pistol(b,f,t,muzzle)
