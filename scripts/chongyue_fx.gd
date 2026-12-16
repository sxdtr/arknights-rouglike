extends "res://scripts/sui_strokes.gd"

const AMBER=Color("da8b32")
const BRASS=Color("9c5d2c")
const SILK=Color("ffe6a1")
const PEARL=Color("fffef1")
const UP=Vector2.UP

# Project a spinning band onto the sprite plane. The thin back half
# stays visible through the flash, like the crossing orbits in 我无.
static func band(g,p,r,tilt,angle,phase,span,w,c):
	if r<2 or w<0.1 or c.a<=0.01:return
	g.draw_set_transform(p.round(),angle)
	ribbon(g,Vector2.ZERO,r,phase,span,w,c,tilt)
	g.draw_set_transform(Vector2.ZERO)

static func motes(g,p,r,age,n,a):
	for j in n:
		var d=Vector2.from_angle(2.4*j)
		var q=(p+d*(0.48+age*0.72)*r*(1+0.23*cos(j*4.6))+UP*age*11).round()
		g.rect(q.x,q.y,1+j%3,2,Color(SILK if j%2 else PEARL,a))
		if j%4==1:fleck(g,q,d*5,1.3,Color(GOLD,a*0.86))

static func impact(g,p,r,u,strong=false):
	if u<0 or u>=1:return
	var a=1.0-smoothstep(0.34,1.0,u)
	var peak=1.0-smoothstep(0.08,0.63,u)
	var wave=r*(0.52+0.50*smoothstep(0,0.75,u))
	var flash=peak if g.smooth_camera else peak*0.48
	g.glow(p,wave*1.6,AMBER,0.78*a)
	g.glow(p,r*0.87,SILK,flash)
	for i in (3 if strong else 2):
		var theta=i*2.2+u*1.9
		ribbon(g,p,wave,theta,2.55,r*0.13,Color(GOLD,0.63*a))
		ribbon(g,p,wave+1,theta+0.55,1.84,1.7,Color(PEARL,0.88*a))
	for i in (12 if strong else 7):
		var d=Vector2.from_angle(i*2.4+0.27)
		var q=p+d*wave*(0.65+0.37*sin(i*1.9))
		var ray=d*(0.19+0.37*peak)*r
		fleck(g,q,ray,2.5,Color(BRASS,0.93*a))
		fleck(g,q+d*2,ray*1.07,1.5,Color(PEARL,a))
	star(g,p,r*1.13*peak,r*0.90*peak,-0.29,Color(GOLD,a))
	star(g,p,r*0.77*a,r*0.61*a,0.55,Color(PEARL,a))
	star(g,p,r*0.91*flash,r*flash,-0.29,Color(PEARL,a))
	for j in (12 if strong else 6):
		var d=Vector2.from_angle(j*2.4)
		var point=(p+d*wave*(0.72+0.15*sin(j*1.79))).round()
		g.rect(point.x,point.y,2+j%3,3,Color(BRASS if j%2 else PEARL,a))
	motes(g,p,r,u,10 if strong else 5,a)

# The white tip leads two gold threads. Keep the start at the palm and
# let the ribbons dissolve before the next punch instead of drawing a beam.
static func gust(g,p,d,length,u,force):
	var fade=1.0-smoothstep(0.40,1.0,u)
	var n=d.orthogonal()
	var size=length*(0.60+0.40*smoothstep(0,0.32,u))
	var tip=p+d*size
	var h=(7.0+force*4.0)*fade
	if h<0.45:return
	var middle=p.lerp(tip,0.66)
	g.glow(middle,h*3.2,GOLD,0.65*fade)
	fleck(g,middle,d*size*0.52,h,Color(AMBER,0.62*fade))
	fleck(g,middle+d*3,d*size*0.43,h*0.69,Color(SILK,0.9*fade))
	for side in [-1,1]:
		var points=PackedVector2Array()
		for j in 21:
			var t=j/20.0
			var v=sin(t*7.3-2.2*u+0.5)*h*side*(1-t*0.65)
			points.append((p.lerp(tip,t)+n*v).round())
		g.draw_polyline(points,Color(GOLD,0.68*fade),3)
		g.draw_polyline(points,Color(PEARL,fade),1.2)
		if force>0:
			var q=p+n*side*(5+force*3)
			fleck(g,q,d*size*0.74,1.5,Color(SILK,0.77*fade))
	fleck(g,tip-d*9,d*14,h*0.54,Color(PEARL,fade))

static func punch(g,f,age):
	var d=Vector2.from_angle(f.angle)
	var p=f.p+UP*10
	var triple=f.beats==3
	var twin=f.beats==2
	# Each visual follows the same single-target damage transaction.
	for j in f.beats:
		var u=(age-j*(0.22 if triple else 0.29))/(0.56 if triple else (0.71 if twin else 1.0))
		if u<0 or u>=1:continue
		var offset=(j-1)*10 if triple else 0
		var force=(2 if triple else 1) if f.skill else 0
		if twin:
			var s=1 if j==0 else -1
			var phase=-2.9*s+u*1.6*s
			var tilt=f.angle-0.26*s
			var a=1.0-smoothstep(0.45,1,u)
			band(g,p,48,0.53,tilt,phase,s*3.56,9,Color(GOLD,0.80*a))
			band(g,p,47,0.53,tilt,phase+0.2*s,s*3.32,3.6,Color(PEARL,a))
		else:
			var length=47+force*10
			gust(g,p+d*12+d.orthogonal()*offset,d.rotated(-offset*0.014),length,u,force)
		if f.has("contact"):
			var q=f.contact+UP*(9-offset*0.72)
			var r=21 if not f.skill else (48 if triple and j==2 else 33)
			impact(g,q,r,u,f.skill)

# 拂尘 folds a low semicircle up through the marked targets.
static func lift(g,f,u):
	var a=1.0-smoothstep(0.44,1,u)
	var reach=f.size
	var p=f.p+UP*10
	var t=smoothstep(0,0.75,u)
	var r=reach*(0.36+0.64*t)
	for signum in [-1,1]:
		var phase=f.angle-signum*(3.2-0.8*t)
		ribbon(g,p,r,phase,signum*2.26,14,Color(GOLD,0.51*a))
		ribbon(g,p,r+2,phase+signum*0.2,signum*1.97,3,Color(PEARL,0.88*a))
	var d=Vector2.from_angle(f.angle)
	gust(g,p,d.rotated(0.67-1.25*t),69,u,1)
	for point in f.contacts:
		impact(g,point+UP*10,28,u*1.42)
		var normal=p.direction_to(point)
		if not normal.is_zero_approx():
			fleck(g,p.lerp(point,0.64)+UP*7,normal*p.distance_to(point)*0.36,3*a,Color(SILK,0.8*a))

static func airborne(g,p,lift_height):
	var a=smoothstep(0,23,lift_height)
	for s in [-1,1]:
		var q=p+Vector2(19*s,9)
		shaft(g,q,Vector2.DOWN*(lift_height+13),4,Color(GOLD,a*0.72))
		g.draw_line(q.round(),(q+UP*14).round(),Color(PEARL,a*0.83),2)
	band(g,p,33,0.55,-0.47,clock(g)*10,4.2,6,Color(SILK,a))

static func land(g,f,u):
	var q=f.p+UP*8
	impact(g,q,34,u,true)
	var a=1.0-smoothstep(0.2,1,u)
	band(g,f.p,f.size*(0.32+u*0.68),0.4,0,1.2,5.65,7,Color(SILK,a))
	fleck(g,q+UP*24,Vector2(14,-52),4,Color(PEARL,a))
	for j in 9:
		var d=Vector2.from_angle(j*2.4)
		var pos=(f.p+d*Vector2(54,18)*u+UP*(fposmod(j*0.37,1.0)*24*sin(PI*u))).round()
		g.rect(pos.x,pos.y,4,3,Color(BRASS,a))
		g.rect(pos.x,pos.y,3,1,Color(SILK,a))

# Three layers of stepped mountain silhouettes and a broken gold seal.
# This is drawn behind the player, from floor mastery rather than a timer.
static func mountains(g):
	var p=g.player.round()
	var t=clock(g)
	g.glow(p+UP*27,79,GOLD,0.39)
	for i in 5:
		var x=(i-2)*18
		var h=[41,61,76,55,37][i]
		var q=p+Vector2(x,13)
		var crest=q+UP*h
		var col=Color(SILK,0.68+0.19*sin(t*2.1+i))
		g.rect(q.x-10,crest.y,20,h,Color("bea46e",0.21))
		shaft(g,crest,UP*(12+6*sin(t*2+i)),4,Color(GOLD,0.28))
		var side=1 if i<2 else -1
		var cap=PackedVector2Array([q+Vector2(-side*12,-7),crest+Vector2(-side*12,12),
			crest+Vector2(-side*9,12),crest+Vector2(-side*9,0),crest+Vector2(side*9,0),crest+Vector2(side*9,9)])
		g.draw_polyline(cap,Color(BRASS,0.85),3)
		g.draw_polyline(cap,col,1.5)
		for j in 5:
			var v=crest+Vector2(-7+3*j,4+j*2)
			g.draw_line(v,v+Vector2(-4,8),Color(SILK,0.41),1.3)
	for i in 16:
		var u=fposmod(t*0.48+i*0.38,1.0)
		var v=(p+Vector2((40+12*sin(i*3.7))*(1 if i%2 else -1),14-80*u)).round()
		g.rect(v.x,v.y,2,2+i%3,Color(PEARL,sin(PI*u)*0.90))
	for i in 2:
		var phase=t*1.9+i*PI
		band(g,p+UP*20,53,0.56,-0.52,phase,2.58,4,Color(SILK,0.74))
		band(g,p+UP*20,54,0.55,-0.52,phase+0.8,1.84,1.6,Color(PEARL,0.89))

static func master(g,f,u):
	var p=f.origin+UP*11
	var q=f.p+UP*10
	var a=1.0-smoothstep(0.13,0.57,u)
	# A shoulder-high double flare traces the opening before the orbits unwind.
	for s in [-1,1]:
		for j in 3:
			var d=Vector2(s,-0.42+0.35*j)
			var b=p+Vector2(s*7,4*j)
			var end=b+d*(47+u*40-7*j)
			for l in 10:
				var frac=l*0.1
				var center=b.lerp(end,frac)+UP*(sin(frac*7.4-u*4+j*0.5)*5+frac*4)
				var w=(1-frac)*7*a
				fleck(g,center,d*11,w,Color(GOLD,0.74*a))
				fleck(g,center+UP*2,d*8,w*0.42,Color(PEARL,a))
	star(g,p,40*a,23*a,0,Color(PEARL,a))
	var t=smoothstep(0,0.42,u)
	var fade=1.0-smoothstep(0.53,1,u)
	var r=f.size*(0.25+0.75*t)
	g.glow(q,r*1.16,GOLD,0.46*fade)
	for i in (4 if f.twin else 3):
		var phase=u*4.8+i*2.4
		var angle=f.angle+[-0.9,0.0,-0.55,0.55][i]+u*0.45
		var ratio=[0.78,0.53,0.27,0.88][i]
		var size=r*[1.0,0.92,0.91,0.81][i]
		band(g,q,size,ratio,angle,phase,5.55,13,Color(SILK,fade*0.37))
		band(g,q,size,ratio,angle,phase+0.45,4.98,2.6,Color(PEARL,fade*0.96))
		band(g,q,size+2,ratio,angle,phase+0.18,2.60,1.3,Color(GOLD,fade*0.8))
		var bead=(q+(Vector2.from_angle(phase+3.5)*Vector2(size,size*ratio)).rotated(angle)).round()
		star(g,bead,7,4,angle,Color(PEARL,fade))
	impact(g,q,43,u*1.5,true)
	if f.twin:impact(g,q,57,(u-0.26)*1.4,true)
	motes(g,q,r,u,18,fade)
