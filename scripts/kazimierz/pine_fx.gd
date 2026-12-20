extends "res://scripts/kazimierz/light.gd"

const EMBER=Color("ff591d")
const WATER=Color("53d7ff")

# The two halves of the Red Pine pennant are a single mirrored inlay.
static func crest(b,base,r,t,a):
	for side in [-1,1]:
		var q=Vector2(side,1)*r
		var color=RED if side<0 else WATER
		for j in 3:
			var p=base+q*Vector2(0.04,j*0.29-0.56)
			var tip=p+q*Vector2(0.78-j*0.13,-0.52+0.12*j)
			b.tri(p,tip,p+q*Vector2(0,0.41),Color(color,a))
			b.line(tip,p,1.1,Color(W,a*0.86))
		var sq=base+q*Vector2(0.73,0.18)
		b.diamond(sq,r*0.17,Color(color,a*0.8))
	S.glint(b,base+Vector2.DOWN*r*0.49,r*0.23,W,a,t)

static func fire(b,base,height,width,t,a):
	var last=base
	for i in range(1,7):
		var u=i/6.0
		var point=base+Vector2(sin(t*7+3.7*u)*width*u,-height*u)
		var v=Vector2.RIGHT*width
		b.quad(last+v*(1.15-u),point+v*(1-u),point-v*(1-u),last-v*(1.15-u),Color(RED,a*(1.0-u)*0.89))
		b.line(last,point,(1-u)*width,Color(AMBER,a*(1.0-u)))
		if i<4:b.line(last,point,(1-u)*width*0.42,Color(CREAM,a))
		last=point

static func afterimage(g,f,t):
	if not f.get("counter",false):return
	var dir=Vector2.from_angle(f.angle)
	for j in [2,1]:
		var q=f.p+Vector2.DOWN*19-dir*j*(11+20*t)
		var tint=EMBER if f.mode==1 else WATER
		g.draw_operator(g.selected,q,84,f.face,Color(tint,(1.0-t)*(0.51-0.13*j)),0)

static func field(g,b):
	var p=g.player+Vector2.DOWN*14
	var t=g.run_time
	if g.sui.perfect or g.sui.riposte:
		var c=Y if g.sui.riposte else CYAN
		for j in 3:
			var angle=t*3.3+j*TAU/3
			fan(b,p,angle,49,1.76,10,c,0.82,0.39)
			S.glint(b,p+Vector2.from_angle(angle)*Vector2(49,19),5.3,c)
	if g.buffs[1]>0:
		crest(b,p+Vector2(37*g.facing,-67-3*cos(4*t)),13,t,0.92)
		b.glow(p,48,CYAN,0.20)
	var hot=g.buffs[2]>0
	if hot:
		b.glow(p+Vector2.UP*24,63,RED,0.44)
		for j in 8:
			var q=p+Vector2.from_angle(t*3.1+j*PI/4)*Vector2(37,12)
			fire(b,q,27+12*sin(t*7+2*j),6,t+j*0.7,0.78)
		for j in 3:
			var angle=t*4.8+TAU*j/3
			fan(b,p,angle,54,1.77,17,EMBER,0.82,0.4)
		mote(b,p,48,t*1.7,AMBER,21,97,0.90)
	for j in g.sui.stock:
		var d=Vector2.from_angle(-2.58+j*2.04/25.0)
		var pt=p+Vector2(1,0.54)*d.rotated(PI)*55
		b.diamond(pt,1.65,Color(Y if hot else ICE,0.85))

static func trail(b,f,t):
	var angle=f.angle
	var p=f.p+Vector2.UP*11
	var flame=f.mode>=2
	var counter=f.mode%2==1
	var c=RED if flame else CYAN
	var speed=smoothstep(0.01,0.61,t)
	var axis=angle+f.face*(0.96-1.51*speed)
	var a=sin(t*PI)
	var r=f.size*(0.68+0.32*speed)
	fan(b,p,axis,r,2.02,28 if flame else 16,c,a,1.0,f.face)
	fan(b,p,axis+f.face*0.29,r-9,2.09,9,AMBER if flame else RED,a*0.87)
	if counter:
		fan(b,p,2*angle-axis,r*0.86,2.21,26,CREAM if flame else RED,a)
		crest(b,p+Vector2.from_angle(angle)*r*0.57,18,angle,a)
	for j in 12:
		var u=j/12.0
		var d=Vector2.from_angle(axis+(u-0.5)*2.0)
		var tip=p+d*(r+18*t+4*sin(j*2.89))
		S.spike(b,tip-d*(9+11*u),tip,1.8*a,Color(AMBER if flame else ICE,a))
		if j%3==0:b.glow(tip,22,c,a*0.55)

static func effect(b,f,t):
	var p=f.p+Vector2.UP*14
	var r=f.size
	var a=1.0-t
	var dir=Vector2.from_angle(f.angle)
	var side=dir.orthogonal()
	match f.kind:
		"kz_trail":trail(b,f,t)
		"kz_evade":
			var c=EMBER if f.mode==1 else CYAN
			for j in range(-4,5):
				var q=p+side*j*7+dir*(23*t+8*sin(j))
				beam(b,q,q-dir*(37+61*t),2,c,a)
				S.spike(b,q-dir*35,q,1.35,Color(W,a))
			fan(b,p,f.angle+PI+t*2.7,r*(0.5+t),2.86,22,c,a)
			S.glint(b,p+dir*38,13,c,a,f.angle-0.68)
		"kz_rally":
			var foot=p+Vector2.DOWN*24
			var radius=r*(1.0-pow(a,4))
			var c=[CYAN,RED,EMBER][f.mode]
			for j in 4:
				var u=PI*j/2+3.6*t
				fan(b,foot,u,radius,1.61,32,c if j%2==0 or f.mode==2 else CYAN,a,0.67)
				var q=foot+Vector2.from_angle(u)*Vector2(1,0.67)*radius
				S.glint(b,q,11,c,a)
				if f.mode==2:fire(b,q,63,12,t*1.3+j,a)
			crest(b,p+Vector2.UP*(38+46*t),30,t,a)
			S.burst(b,p,r,t,14,c)
		"kz_banner":
			var root=p+Vector2.UP*(45*t+20)
			for j in [-1,1]:
				var q=root+Vector2(j*27,4)
				beam(b,q,q+Vector2.DOWN*65,7,CYAN,a)
			crest(b,root,r*0.44,t,a)
		"kz_pine":
			var c=[RED,ICE,EMBER][f.mode]
			if f.mode==0:
				var axis=Vector2(0.25,-1)
				beam(b,p,p+axis*102,13*a,RED,0.92*a)
				S.spike(b,p-axis*38,p+axis*98,4*a,Color(W,a))
				crest(b,p+axis*69,13,t,a)
			flare(b,p,r,t,c,f.angle)
			if f.mode==2:
				fire(b,p+Vector2.DOWN*14,r*1.9,12,t,a)
				for i in 6:
					var d=Vector2.from_angle(PI*i/3+0.3)
					var q=p+d*(16+20*t)
					S.spike(b,q-d*11,q+d*20,3.1*a,Color(EMBER,a))
					b.diamond(q+Vector2.UP*(37*t),3.2*a,Color(Y,a))
