extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const Rig=preload("res://scripts/students/gear.gd")
const GOLD=Color("ffb436")
const SUN=Color("fff4be")
const BLUE=Color("208cff")
const AQUA=Color("54efff")
const PALE=Color("e0fbff")
const NAVY=Color("10182a")

static func crystal(g,p,axis,width,alpha):
	if alpha<0.005 or axis.length_squared()<0.04:return
	var d=axis.normalized().orthogonal()*width
	var end=p+axis
	var a=p+axis*0.42+d
	var b=p+axis*0.28-d
	var c=p+axis*0.22
	g.draw_colored_polygon(PackedVector2Array([p,a,end,b]),W.ink(BLUE,0.36*alpha))
	g.draw_colored_polygon(PackedVector2Array([p,a,end,c]),W.ink(AQUA,0.74*alpha))
	g.draw_colored_polygon(PackedVector2Array([c,end,b]),W.ink(BLUE,0.7*alpha))
	g.draw_line(a,end,W.ink(PALE,alpha),1.3,true)
	g.draw_line(b,end,W.ink(AQUA,alpha),1.0,true)
	W.dart(g,end,c,width*0.19,PALE,alpha)

static func field(g):
	var t=g.run_time
	var p=g.player+Vector2.DOWN*12
	if g.buffs[2]>0:
		var age=g.sui.durations[2]-g.buffs[2]
		var a=smoothstep(0,0.15,age)*(1-smoothstep(7.75,8.0,age))
		var dir=g.facing
		g.glow(p-Vector2.DOWN*20,68,BLUE,0.54*a)
		for j in 5:
			var q=p+Vector2(-dir*(8+j*3),-j*4.0)
			var v=Vector2(-dir*(32+9*sin(j*2.3+t)),2-j*10+4*sin(t*3.6+j))
			crystal(g,q,v*a,6+2*sin(t+j),a)
		for i in [0,1]:
			W.arc(g,p,46+i*6,PI*i+0.22,2.62,6.5,PALE,Color("1653ff17"),0.83*a,0.36)
		W.swirl(g,p,t,52,AQUA,22,-4*dir,1.54)
	elif g.buffs[0]>0 or g.buffs[1]>0:
		var split=g.buffs[1]>0
		var r=43 if split else 33
		g.glow(p,57,GOLD,0.35)
		W.swirl(g,p,t,r,SUN,18,0,1.7)
		if not split:
			for j in 3:
				var start=t*1.32+j*TAU/3
				var ring=34+3*sin(2*t+j)
				W.arc(g,p,ring,start,1.83,6,SUN,Color("ff8a1a04"),0.92,0.37)
				var q=p+W.polar(start+1.54,ring,0.37)
				W.spark(g,q,4+sin(t*6+j),GOLD,0.94,start)
			for j in 6:
				var u=fposmod(t*0.83+j*0.43,1.0)
				var q=p+Vector2((1 if j%2 else -1)*(21+j+3*sin(5*u+j)),5-65*u)
				W.dart(g,q-Vector2(0,14),q+Vector2(0,9),1.8,GOLD,sin(PI*u))
				W.flash(g,q,3.4,SUN,sin(PI*u),0.4*j)
		for side in [-1,1]:
			var q=p+Vector2(side*18,-6)
			var height=45+6*sin(t*4+side)
			W.dart(g,q+Vector2(side*15,-height),q,6,GOLD,0.52)
			W.ray(g,q+Vector2(side*15,-height),q,2.1,SUN,0.94)
			if split:
				W.arc(g,p,r+6,PI*side+side*0.7+t*0.67,2.3,4.8,SUN,Color("ff531200"),0.93,0.44)
				W.spark(g,q+Vector2(side*17,-height),4+sin(t*6),GOLD,0.9)

static func mark(g,e):
	if not e.get("tethered",false):return
	var p=e.p-Vector2(0,10)
	var t=g.run_time
	var r=e.r+6
	g.glow(p,r*1.5,BLUE,0.36)
	for k in [-1,1]:
		var q=p+Vector2(k*10,9)
		crystal(g,q,Vector2(k*(11+2*sin(t*3)),-21),4.1,0.81)
		W.arc(g,p+Vector2.DOWN*5,r,PI*0.51+k*PI*0.5+0.12*sin(t*3),2.42,3.1,PALE,Color("167bff23"),0.87,0.48)
	W.flash(g,p,6+1.7*cos(t*TAU),AQUA,0.97,t*0.37)

static func bolt(g,p,axis,amount,alpha):
	if alpha<0.006 or axis.is_zero_approx():return
	g.draw_set_transform(p,axis.angle(),Vector2.ONE*amount)
	g.draw_texture(Rig.Bolt,Vector2(-181,-43),Color(1,1,1,alpha))
	g.draw_set_transform(Vector2.ZERO)

# Collision starts at the player's centre so point-blank shots and cover
# still work. Visually the two shafts fan out from the same moving nozzle.
static func flight_tip(b):
	var pos=b.p-Vector2.DOWN*10
	var delta=b.nozzle-(b.origin-Vector2.DOWN*10)
	var travel=b.age*b.v.length()
	var target=b.get("focus")
	var left=maxf(0.0,b.p.distance_to(target.p)-target.r-b.r) if target!=null else maxf(0.0,220.0-travel)
	return pos+delta*(left/maxf(0.001,travel+left))

static func projectile(g,b):
	var p=flight_tip(b)
	var travel=p.distance_to(b.nozzle)
	if travel<2.0:return
	var axis=b.nozzle.direction_to(p)
	var c=GOLD if b.mode else BLUE
	var light=SUN if b.mode else PALE
	var length=minf(130 if b.mode else 80,travel)
	var end=p-axis*length
	W.dart(g,p,end,7,c,0.48,0.2)
	W.dart(g,p,end,2.7,light,0.84,0.2)
	for side in [-1,1]:
		if travel<21:break
		var drift=axis.orthogonal()*side*5.6
		W.dart(g,p+drift-axis*18,end+drift,0.9,c,0.72)
	bolt(g,p,axis,minf(0.222,travel/182),1)
	W.spark(g,p,5.5,c,0.88,axis.angle())
	if b.mode and travel>14:
		var q=p-axis*14
		W.spark(g,q,3.9,light,0.96,-0.4)

# A dark braided line stays legible against snow. Pulses run down the
# moving cable, with a second, thinner return strand and an inset ferrule.
static func cable(g,a,b,t,brightness,fade):
	var length=a.distance_to(b)
	if length<2 or fade<=0:return
	var d=a.direction_to(b)
	var n=d.orthogonal()
	g.draw_line(a,b,W.ink(NAVY,0.96*fade),4.1,true)
	g.draw_line(a+1.8*n,b+1.8*n,W.ink(AQUA,0.68*fade),0.94,true)
	g.draw_line(a-n,b-n,W.ink(Color("8fa7c4"),0.85*fade),0.94,true)
	if length>28:
		var count=mini(40,int(length/11))
		for j in count:
			var q=a.lerp(b,(j+0.5)/count)
			g.draw_line(q-n*1.3,q+d*2.1+n*1.3,W.ink(Color("abcada"),0.87*fade),0.86,true)
	for j in 2:
		var f=fposmod(t*1.0+j*0.5,1.0)
		var q=a.lerp(b,f)
		var h=d*minf(31,length*0.32)*sin(f*PI)
		W.ray(g,q-h,q+h,3.4,BLUE,fade)
		W.flash(g,q,3.7,PALE,0.94*fade,d.angle())
	W.ray(g,a,b,6.0,AQUA,brightness*fade)
	bolt(g,b,d,minf(0.158,length/199.0),fade)
	W.spark(g,b,5+6*brightness,AQUA,fade,-0.41)

static func muzzle(g,p,axis,c,a,scale_factor):
	if a<=0:return
	var normal=axis.orthogonal()
	var end=p+axis*(37+18*a)*scale_factor
	g.glow(p,44*scale_factor,c,0.61*a)
	W.dart(g,end,p-8*axis,10*scale_factor,c,a,0.78)
	W.dart(g,end,p-3*axis,4.4*scale_factor,Color.WHITE,a,0.74)
	W.ray(g,p-25*normal,p+25*normal,5,c,a)
	W.spark(g,p,14*scale_factor,c,a,axis.angle()+0.37)
	g.draw_set_transform(p+axis*4,axis.angle(),Vector2(0.28,1))
	W.line_arc(g,Vector2.ZERO,26*scale_factor,0,TAU,c,a,3.7)
	W.line_arc(g,Vector2.ZERO,24*scale_factor,0,TAU,PALE,a,1.3)
	g.draw_set_transform(Vector2.ZERO)

# Rear targets must never draw a bright cable across Rosa's face.
static func lines(g,tip):
	for b in g.bullets:
		if b.style=="harpoon":projectile(g,b)
	if g.buffs[2]>0:
		var age=g.sui.durations[2]-g.buffs[2]
		var beat=1.0-smoothstep(0.0,0.32,fposmod(age,1))
		var fade=smoothstep(0.0,0.04,age)
		var reach=smoothstep(0.0,0.15,age)
		for e in g.sui.cables:
			if e.hp<=0:continue
			var target=e.p-Vector2(0,10)
			cable(g,tip,tip.lerp(target,reach),age,beat,fade)
	for f in g.fx:
		if f.kind!="st_reel":continue
		var u=f.time/f.life
		cable(g,tip,tip.lerp(f.p,smoothstep(0.0,1.0,u)),g.run_time,0,u)

static func overlay(g,tip):
	var m=g.motion
	var axis=m.direction if m.phase<1.0 else g.aim
	if g.buffs[2]>0:
		var age=g.sui.durations[2]-g.buffs[2]
		var beat=1.0-smoothstep(0.0,0.32,fposmod(age,1))
		var fade=smoothstep(0,0.04,age)
		muzzle(g,tip,axis,AQUA,(0.58+beat*0.42)*fade,1.1)
		g.glow(tip,33,AQUA,0.39*fade)
		W.swirl(g,tip,age,14,PALE,8,5,1.2)
	elif g.sui.fired and m.phase<0.84 and m.phase>=g.sui.TRIGGER and not g.action_locked():
		var a=1-smoothstep(0.27,0.78,m.phase)
		var c=GOLD if g.sui.volley_mode else BLUE
		muzzle(g,tip,axis,c,a,1 if g.sui.volley_mode else 0.71)
		W.burst(g,tip,35,(m.phase-g.sui.TRIGGER)/0.63,c,SUN,11,axis.angle())

static func effect(g,f,t):
	var p=f.p
	var fade=1-t
	match f.kind:
		"st_gild":
			p.y+=10
			W.ring(g,p,f.size*sqrt(t),sin(PI*t),SUN,0.51,t*0.76)
			W.burst(g,p,f.size*1.17,t,GOLD,SUN,15,-0.31,0.85)
		"st_pierce":
			var cold=f.mode==3 or f.mode==0
			var c=AQUA if cold else GOLD
			var bright=PALE if cold else SUN
			var r=f.size
			var length=r*(0.65+0.50*sin(PI*t))
			var dir=Vector2.from_angle(f.angle)
			W.ray(g,p-dir*length,p+dir*length,10,c,fade*fade)
			W.ray(g,p-dir.orthogonal()*length*0.6,p+dir.orthogonal()*length*0.6,5,c,fade)
			W.burst(g,p,1.49*r,t,c,bright,13,f.angle)
			W.spark(g,p,28*fade,c,fade,f.angle+0.35)
			if f.mode==3:
				for j in 5:
					var v=Vector2.from_angle(j*TAU/5+0.28)
					crystal(g,p+v*10*t,v*(8+j*2)*sin(t*PI),2.18,fade)
