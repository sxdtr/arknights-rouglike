extends "res://scripts/kazimierz/light.gd"

# MŁYNAR's stance meter and delayed slash are independent. A second hit
# keeps the angle of the original thrust after the camera or player turns.
static func field(g,b):
	var p=g.player+Vector2.DOWN*15
	var t=g.run_time
	var mode=g.sui.stance(g)
	var fill=g.sui.stored/g.sui.FULL
	var radius=37+5.0*int(mode>0)
	b.arc_ring(p,radius,PI,TAU,2,Color(AMBER,0.22),48,0.41)
	b.arc_ring(p,radius,PI*0.5,TAU*fill,4.2,Color(Y,0.87),48,0.41)
	for i in 8:
		var d=Vector2.from_angle(i*PI/4)*Vector2(1,0.41)
		b.diamond(p+d*radius,2.6,Color(CREAM,0.38+0.58*int(i<8*fill)))
	if mode==0 and fill<0.5:return
	if mode==3:corona(b,p,56,t*0.54,Y,0.70)
	b.glow(p+Vector2.UP*34,62,AMBER,0.16+0.11*mode)
	for j in 9:
		var pulse=fposmod(t*0.67+j*0.61,1.0)
		var origin=p+Vector2(30*sin(j*5.69),2.3*cos(j*3.9))
		var top=origin-Vector2(8*sin(j),46+57*pulse)
		beam(b,origin,top,3.4 if j%3==0 else 1.2,Y,0.36*sin(PI*pulse))
	mote(b,p,35,t,CREAM,13,106,0.9)

static func slash_light(b,f,t):
	var p=f.p+Vector2.UP*12
	var angle=f.angle
	var k=f.mode
	var a=smoothstep(0.0,0.14,t)*(1.0-smoothstep(0.55,1.0,t))
	var r=f.size*(0.53+0.47*smoothstep(0.02,0.52,t))
	var sweep=smoothstep(0.0,0.44,t)
	var axis=angle+f.face*(sweep-1.0)*0.94
	var arc=f.half_angle*2.0*(0.30+0.70*sweep)
	if k==0:
		fan(b,p,axis,r,arc,18,AMBER,0.70*a,0.94)
		return
	if k==1:
		fan(b,p,axis,r,arc,38,Y,a,1,0.57*f.face)
		fan(b,p,axis-0.22*f.face,r*0.74,arc*0.80,16,AMBER,0.79*a)
		S.glint(b,p+Vector2.from_angle(axis+arc*0.30*f.face)*r,17*a,CREAM,a)
	if k==2:
		for side in [-1,1]:
			var u=clampf((t-(0.31 if side==1 else 0.0))*1.5,0.0,1.0)
			var power=sin(u*PI)
			if power<0.01:continue
			var q=p+Vector2.from_angle(angle).orthogonal()*side*13
			var center=angle+side*(0.74-1.21*u)
			fan(b,q,center,r*(0.72+0.24*u),2.15,46,AMBER if side>0 else Y,power,1,0.74*side)
			S.crescent(b,q,center,r*(0.84+0.16*u),0.84,5,Color(W,power),Color(CREAM,0),1,-0.52*side)
			S.glint(b,q+Vector2.from_angle(center)*r*0.90,22*power,Y,power)
	if k!=3:return
	# The sweeping front is a feathered band with short interior sun rays.
	var dir=Vector2.from_angle(angle)
	b.glow(p+dir*r*0.72,r*0.87,AMBER,0.21*a)
	fan(b,p,axis,r,arc,r*0.72,AMBER,a*0.76)
	fan(b,p,axis,r,arc,r*0.17,Y,a)
	fan(b,p,axis,r+7,arc*0.89,9,CREAM,a*0.71)
	fan(b,p,axis-0.20*f.face,r*0.75,arc*0.70,16,Y,a*0.6)
	for i in 33:
		var u=(i+0.5)/33.0
		var ray=Vector2.from_angle(axis+(u-0.5)*arc)
		var tip=p+ray*(r-3.4-5.0*sin(i*8.1))
		var alpha=sin(u*PI)*a
		var length=0.17+0.20*(1.0+sin(i*17.25+2.7*t))
		var pull=dir.lerp(ray,0.43)+ray.orthogonal()*f.face*0.14
		beam(b,tip,tip-pull*length*r,1.2 if i%3 else 5.5,CREAM,0.63*alpha)
		var shard=tip+ray*(sin(i*7.3+5*t)*15-9+26*t)
		S.spike(b,shard-pull*(14+8*sin(9*i)),shard,2.3*alpha,Color(Y,alpha))
		if i%4==1:
			S.glint(b,tip,8+9*alpha,W,alpha,0.36+angle)
			b.glow(tip,41,AMBER,alpha*0.65)
		elif i%2==0:
			S.crescent(b,p,ray.angle()+0.03*f.face,r*(0.89+0.07*sin(i)),0.13,3.6,Color(CREAM,alpha),Color(AMBER,0))
			b.diamond(tip-pull*length*0.38*r,2.9,Color(CREAM,alpha))

static func effect(b,f,t):
	var p=f.p+Vector2.UP*14
	var r=f.size
	var a=1.0-t
	match f.kind:
		"kz_gold":slash_light(b,f,t)
		"kz_draw":
			var reach=r*(1.0-pow(a,3))
			corona(b,p+Vector2.DOWN*26,reach,2.4*t,Y,a)
			for i in 8:
				var base=p+Vector2(cos(i*PI/4),0.41*sin(i*PI/4))*reach
				beam(b,base,base+Vector2.UP*(54+80*t),2.4+2*f.mode,Y,a)
				S.glint(b,base,10*a,CREAM,a)
			S.spike(b,p-Vector2.UP*20,p+Vector2.UP*127*t,3.6*a,Color(W,a))
		"kz_spark":
			flare(b,p,r,t,Y,f.angle)
			if f.mode==3:
				var d=Vector2.from_angle(f.angle)
				beam(b,p,p-d*r*(1.1+t),9*a,AMBER,a)
				S.spike(b,p-d*r*1.7,p+d*r,3.2*a,Color(W,a))
		"kz_sigil":
			for j in 2:
				var theta=PI*0.5*j+t
				var offset=Vector2.from_angle(theta)*r*(0.7+0.53*t)
				var norm=offset.orthogonal()
				b.line(p+offset,p+norm,1.5*a,Color(CREAM,a))
				b.line(p-offset,p-norm,1.5*a,Color(Y,a))
			S.glint(b,p,14*a,W,a)
		"kz_retort":
			var start=f.source+Vector2.UP*13
			beam(b,p,start,5*a,Y,0.69*a)
			b.line(start.lerp(p,t),p,1.6*a,Color(W,a))
			flare(b,p,r,t,AMBER)

static func second(b,f,t):
	var p=f.p+Vector2.UP*15
	var col=[Y,CYAN,RED][f.mode]
	var dir=Vector2.from_angle(f.angle+f.face*(0.93-0.37*t))
	var a=1.0-t
	var r=f.size
	S.spike(b,p-dir*r,p+dir*r,4*a,Color(col,a))
	S.spike(b,p-dir*r*0.85,p+dir*r*0.94,1.4*a,Color(W,a))
	flare(b,p,r*0.71,t,col,f.angle)
