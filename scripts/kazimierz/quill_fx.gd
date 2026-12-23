extends "res://scripts/kazimierz/light.gd"

const Gear=preload("res://scripts/kazimierz/gear.gd")
const MINT=Color("7cffe7")
const COLORS=[ICE,MINT,CYAN,Y,CREAM]

static func sight(b,p,r,t,color):
	var turn=0.24*sin(t*3.7)
	b.arc_ring(p,r,0,TAU,1,Color(color,0.48),40)
	for j in 4:
		var angle=j*PI/2+turn
		var dir=Vector2.from_angle(angle)
		b.arc_ring(p,r+3,angle-0.38,0.76,1.9,Color(color,0.89),11)
		b.line(p+dir*(r-6),p+dir*(r+10),1.5,W)
		S.spike(b,p+dir*(r-2),p+dir*(r-9),2.9,Color(color,0.92))
		b.diamond(p+dir.rotated(PI/4)*r,1.6,CREAM)

static func field(g,b):
	var p=g.player+Vector2.UP*14
	var t=g.run_time
	var mode=g.sui.stance(g)
	var c=COLORS[mode]
	var steady=g.sui.still>=g.sui.SIGHT
	if steady:
		b.glow(p,52,Y,0.32)
		mote(b,p+Vector2.DOWN*30,31,t,CREAM,11,96,0.82)
	if mode==0:return
	var foot=p+Vector2.DOWN*29
	corona(b,foot,40,t*0.72,c,0.59)
	if mode==3:
		# Fletching resolves from a fan into a narrow gold shooting lane.
		for side in [-1,1]:
			for j in 4:
				var q=Vector2(side,1)
				feather(b,p+Vector2(0,14),p+q*Vector2(39+j*6,18-j*16+5*sin(t*3)),6,Y,0.78)
	var aim=g.sui.reticle
	if aim.is_zero_approx():return
	var target=aim+Vector2.UP*14
	var dir=p.direction_to(target)
	var r=25+2*cos(t*4)
	var distance=p.distance_to(target)
	if distance>78:
		var start=p+dir*49
		var end=target-dir*r
		b.line(start,end,1.1,Color(c,0.27))
		var n=clampi(int(distance/39.0),2,28)
		for j in n:
			var q=start.lerp(end,(j+fposmod(t*1.4,1))/n)
			b.line(q,q+dir*9,1.3,Color(c,0.66))
		if mode==3 and distance>g.sui.RANGE:
			var limit=p+dir*g.sui.RANGE
			lens(b,limit,dir.angle(),17,Y,0.81)
			S.glint(b,limit,6,Y,0.85)
	sight(b,target,r,t,c)

static func bolt(g,b,shot,muzzle):
	var mode=shot.mode
	var c=COLORS[mode]
	var dir=shot.v.normalized()
	var axis=dir.angle()
	var side=dir.orthogonal()
	var tip=shot.p+Vector2.UP*14
	var start=shot.origin+Vector2.UP*14
	var reach=tip.distance_to(start)
	# The bolt starts on the moving rail. Blend into the swept hit line
	# during the first few frames so it never jumps back through the bow.
	tip+=(muzzle-start)*(1.0-smoothstep(0.0,0.12,shot.age))
	var long_shot=mode==3
	var shaft=74 if long_shot else 49
	var length=minf(reach+24,399 if long_shot else 118)
	var tail=tip-dir*length
	beam(b,tip,tail,11 if long_shot else 5,c,0.79)
	beam(b,tip,tail,3.8,W,0.96)
	if long_shot:
		var far=reach>g.sui.RANGE
		for signum in [-1,1]:
			var offset=side*signum
			beam(b,tip+offset*6,tail+offset*18,1.6,CREAM,0.9)
			for j in 4:
				var base=tip-dir*(shaft*0.5+j*6)
				feather(b,base,base-dir*(16+j*7)+offset*(13+4*j),3.7,Y,0.91)
		for j in 8:
			var u=(j+1.0)/9
			var twist=shot.age*13.0+3*PI*u
			var anchor=tip.lerp(tail,u)+side*(18+u*13)*sin(twist)
			var angle=axis+0.53*signf(sin(twist))
			var fin=Vector2.from_angle(angle)
			feather(b,anchor-fin*21*(1-u),anchor+fin*5,3.2,CREAM,0.95-u*0.63)
			S.glint(b,anchor+side*5,4.6*(1-u),W,0.86)
		for j in 13:
			var d=length*(j+0.5)/13
			var dot=tip-dir*d+side*sin(j*8.77+shot.age*9)*(6+0.05*d)
			S.spike(b,dot-dir*13,dot,1.15,Color(CREAM,0.77))
		if far:lens(b,tip-dir*shaft,axis,31,CREAM,0.91)
	b.glow(tip,39 if long_shot else 19,c,0.71)
	b.flush(g)
	Gear.Paint.place(g,Gear.Quill,tip,1,axis,shaft/355.0,Vector2(361,29))
	S.glint(b,tip,13 if long_shot else 5,CREAM,0.91,axis)

static func effect(b,f,t,muzzle):
	var p=f.p+Vector2.UP*14
	var dir=Vector2.from_angle(f.angle)
	var side=dir.orthogonal()
	var c=COLORS[f.mode]
	var a=1.0-t
	var r=f.size
	match f.kind:
		"kz_scope":
			sight(b,p,r*(0.43+0.57*a),t,c)
			for i in 3:
				var center=p+dir*(43+24*i+113*t)
				lens(b,center,f.angle,(25+i*6)*a,c,a)
		"kz_release":
			var u=clampf((t-0.18)*2.3,0.0,1.0)
			var charge=sin(PI*minf(1.0,t/0.33))
			var strength=sin(PI*u)
			if charge>0:S.glint(b,muzzle,9*charge,c,charge,f.angle+0.66)
			if strength<0.01:return
			var q=muzzle+dir*32*u
			lens(b,q,f.angle,11+r*u,c,strength)
			b.glow(muzzle,33,c,0.76*strength)
			S.glint(b,q,14*strength,W,strength,f.angle)
			if f.mode==3:
				lens(b,q+dir*25,f.angle,10+r*u*0.68,CREAM,strength)
				for i in 9:
					var point=q+dir.orthogonal()*sin(i*2.83)*(10+r*u)
					beam(b,point,point+dir*(54+37*cos(i)),1.5,c,strength)
		"kz_plume":
			var long_shot=f.mode>=3
			flare(b,p,r,t,c,f.angle)
			lens(b,p+dir*r*t,f.angle,r*(0.33+0.45*t),c,a)
			if long_shot:
				beam(b,p,p-dir*(310+140*t),17*a,Y,0.79*a)
				S.spike(b,p-dir*217,p+dir*52,4*a,Color(W,a))
				for j in 10:
					var u=(j+1)/10.0
					var point=p-dir*(u*246)+side*(11+32*t)*sin(j*1.89+t*3.0)
					var vector=dir.rotated(sin(j*3.17+0.94)*0.95+0.5*t)
					feather(b,point-vector*13,point+vector*5,3.7,CREAM,0.76*a)
				for i in 9:
					var d=dir.rotated(0.22*(i-4))
					var q=p+d*r*(0.14+t)*(1.3+0.4*cos(i*8.3))
					feather(b,q,q+d*(16+18*t),3.6,c,a)
