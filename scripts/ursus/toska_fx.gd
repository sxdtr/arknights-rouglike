extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const ARROW=preload("res://art/pixel/equipment/toska_arrow.svg")
const JADE=Color("31cf8a")
const DEEP=Color("0c7564")
const ICE=Color("a3fff7")
const LEAF=Color("a1f58a")
const GOLD=Color("ffcd54")
const PEARL=Color("fffbdb")

static func leaf(g,p,angle,length,tint,k):
	if length<1 or k<0.01:return
	var d=Vector2.from_angle(angle)*length
	var n=d.orthogonal()
	var tip=p+d
	var l=p+d*0.46
	var v=n*0.24
	g.draw_colored_polygon(PackedVector2Array([p,l+v,tip,l-v*0.7]),W.ink(tint,k))
	g.draw_colored_polygon(PackedVector2Array([p,l+v,tip,l+n*0.035]),W.ink(tint.lightened(0.45),k))
	g.draw_line(p,l+d*0.19,W.ink(PEARL,0.92*k),0.75,true)

static func petal(g,p,r,t,k):
	g.glow(p,r*1.8,GOLD,0.46*k)
	for j in 6:
		var a=t*0.42+TAU*j/6
		leaf(g,p,a,r*(0.73+0.17*cos(3*a+t)),GOLD if j%2==0 else PEARL,k)
	W.spark(g,p,r*0.44,GOLD,k,t)

static func snowflake(g,p,r,k,t):
	for j in 6:
		var d=Vector2.from_angle(t+PI*j/3)*r
		g.draw_line(p,p+d,W.ink(ICE,k),1.2,true)
		for side in [-1,1]:
			var x=p+d*0.53
			g.draw_line(x,x+d.rotated(side*0.86)*0.4,W.ink(Color.WHITE,k),0.99,true)
	W.spark(g,p,r*0.44,Color.WHITE,k,t)

static func wreath(g,p,r,t,front,flowers):
	# Tilt opposite loops, drawing only the near half in front of the archer.
	var tilt=0.18*cos(t*1.8)
	for side in [-1,1]:
		g.draw_set_transform(p,side*(0.32+tilt))
		var a=0.01 if front else PI+0.01
		var c=JADE if side==1 else LEAF
		W.arc(g,Vector2.ZERO,r,a,PI,9,c,Color(c,0.02),0.71,0.52)
		W.arc(g,Vector2.ZERO,r+2,a+0.1,2.8,1.9,PEARL,c,0.92,0.53)
		for j in 8:
			var v=fposmod(t*0.86*side+TAU*j/8,TAU)
			if (v>PI)==front:continue
			var q=W.polar(v,r+0.9,0.55)
			leaf(g,q,v-1.2*side,5.5+2.5*cos(j*6.7),LEAF if j%3 else GOLD,0.88)
			if j%3==1:W.spark(g,q,4.5,PEARL,0.86,v)
	g.draw_set_transform(Vector2.ZERO)
	if flowers:
		var n=2 if front else 4
		for j in n:
			var a=(0.46+2.22*j) if front else (3.56+j*0.74)
			var q=p+W.polar(a,r-1.5+sin(t*3.7+j)*1.7,0.67)
			leaf(g,q,a-0.93,14,JADE,0.92)
			leaf(g,q,a+0.9,12,LEAF,0.83)
			petal(g,q,10 if front else 13,t+j,0.92)

static func field(g):
	var t=g.run_time
	var s=g.sui
	var p=g.player+Vector2(0,13)
	if g.buffs[1]>0 or g.buffs[2]>0 or s.spring>0:
		g.glow(p,65,JADE,0.48)
		W.ring(g,p,38,0.83,LEAF,0.43,t*1.5)
		W.line_arc(g,p,32,0,TAU,GOLD,0.73,1.25,0.43)
		for i in 12:
			var v=fposmod(t*0.81+i*0.618,1.0)
			var a=t*0.7+i*2.4-v
			var q=p+W.polar(a,25+18*v,0.57)-Vector2.DOWN*(v*55)
			leaf(g,q,a+v*4,5+i%6,LEAF if i%3 else GOLD,sin(v*PI))
	if g.buffs[2]>0:
		g.glow(p-Vector2(0,28),88,JADE,0.59)
		wreath(g,p+Vector2.UP*25,45,t,false,true)
	if s.progress or s.barrier:
		g.glow(p-Vector2(0,30),65,GOLD,0.28)

static func overlay(g):
	var t=g.run_time
	var s=g.sui
	var p=g.player+Vector2(0,-20)
	if s.snow:
		var q=p+Vector2(34*g.facing,-14+sin(t*3)*1.8)
		g.glow(q,17,ICE,0.79)
		snowflake(g,q,8.2,1,t*0.43)
	if g.buffs[2]>0:wreath(g,p+Vector2.DOWN*8,45,t,true,false)
	if s.progress:
		var tip=g.player+Vector2(-34*g.facing,2)
		for side in [-1,1]:
			W.arc(g,tip,12,PI*0.5*side+t*0.52,2.78,3,GOLD,Color(LEAF,0.23),1,1.12)
		petal(g,tip,10,t,1)
	if s.barrier>0:
		var r=47+sin(t*3)
		var k=minf(1.0,s.guard_time*2.0)
		g.draw_circle(p,r,Color(JADE,0.075*k))
		W.line_arc(g,p,r,0,TAU,GOLD,0.78*k,1.1)
		for j in 3:
			var a=TAU*j/3+t*0.66
			W.arc(g,p,r,a,2.08,9,Color("ffefa1"),Color(JADE,0),0.87*k)
			W.arc(g,p,r+1.25,a+0.1,1.7,2.3,PEARL,GOLD,k)
			W.spark(g,p+W.polar(a,r),5,PEARL,k)
		for j in s.barrier:
			var a=PI/2+(j-(s.barrier-1)*0.5)*0.18
			leaf(g,p+W.polar(a,r-6),a,8,GOLD,k)

static func mark(g,e):
	if e.get("winter",0.0)<=0:return
	var k=clampf(e.winter*2.1,0,1)
	var p=e.p+Vector2(0,e.r*0.62)
	W.arc(g,p,e.r+3,0.1,2.92,3,ICE,Color(LEAF,0),k,0.39)
	var q=p+Vector2(-e.r,-e.r*1.65)
	g.glow(q,15,ICE,k*0.57)
	snowflake(g,q,6.3,k,g.run_time*0.7)
	W.swirl(g,p,g.run_time*0.6,e.r+2,ICE,5,-2,1.6)

static func projectile(g,b):
	var bloom=b.mode==2
	var dir=b.v.normalized()
	var d=b.age*b.v.length()
	var flight=b.get("path_length",0.0)
	var h=clampf(flight*0.22,0,73) if bloom else 0.0
	var lift=0.0
	var a=dir.angle()
	if h>0.5:
		var f=clampf(d/flight,0,1)
		lift=sin(PI*f)*h
		a=(dir+Vector2.UP*(PI*h*cos(PI*f)/flight)).angle()
		for side in [-1,1]:
			var pts=PackedVector2Array()
			var colors=PackedColorArray()
			for j in 11:
				var v=j/10.0
				var dx=v*minf(127,d)
				var rise=h*sin(PI*clampf((d-dx)/flight,0,1))+sin(v*PI)*side*3.5
				pts.append(b.p-dir*dx-Vector2(0,rise))
				colors.append(W.ink(JADE if side==1 else GOLD,1-v))
			g.draw_polyline_colors(pts,colors,2.45 if side==1 else 1.51,true)
	var p=b.p+Vector2.UP*lift
	var c=ICE if b.snow else (LEAF if bloom else GOLD)
	g.draw_set_transform(p,a)
	g.glow(Vector2.ZERO,23,c,0.61)
	W.dart(g,Vector2(4,0),Vector2(-67,0),4,c,0.65)
	g.draw_texture_rect(ARROW,Rect2(-46,-5,52,10),false)
	if b.snow or bloom:
		W.spark(g,Vector2(1,0),7,c,1)
		for i in 5:
			var v=fposmod(b.age*5+i*0.618,1)
			leaf(g,Vector2(-8-44*v,sin(i*7+v*6)*7),2.84+v,7,c,1-v)
	g.draw_set_transform(Vector2.ZERO)

static func effect(g,f,u):
	var k=1-u
	var gain=1-k*k*k
	var p=f.p
	var r=f.size
	match f.kind:
		"us_seal":
			p=g.player-Vector2(0,17)
			W.ring(g,p,r*gain,k,GOLD,1.0,u+0.7)
			W.line_arc(g,p,r*(0.56+0.48*gain),0,TAU,ICE,k,1.15)
			for j in 5:
				var a=u+TAU*j/5
				var q=p+W.polar(a,r*gain)
				W.spark(g,q,8.2*k,GOLD,k,a)
				leaf(g,q,a+1.1,9,LEAF,k)
			if f.mode:W.burst(g,p,r,u,GOLD,ICE)
		"us_gust","us_boughs":
			var snow=f.kind=="us_gust" and f.mode==2
			var garden=f.kind=="us_boughs"
			if not snow:p=g.player-Vector2(0,3)
			var aspect=0.72 if garden else (1.0 if snow else 0.49)
			var c=ICE if snow else (LEAF if garden else GOLD)
			var h=0.24+0.76*gain
			for i in (3 if garden else 2):
				var a=2.2*i+u*2.8+f.angle
				W.arc(g,p,r*h,a,2.13,11,c,Color(JADE,0),k,aspect)
				W.arc(g,p,r*h+2,a+0.32,1.9,2.9,PEARL,c,k,aspect)
				W.spark(g,p+W.polar(a+1.98,r*h,aspect),10,c,k,a)
			for i in (16 if garden else 10):
				var a=i*2.4+u*0.8
				var q=p+W.polar(a,r*h*(0.62+0.13*(i%4)),aspect)+Vector2.UP*19*u
				if snow and i%4==0:snowflake(g,q,5,k,a)
				elif garden and i%3==0:petal(g,q,10*k,g.run_time,k)
				else:leaf(g,q,a+u*3,8+i%5,c,k)
		"us_sprout":
			W.ring(g,g.player+Vector2.DOWN*10,r*gain,k,LEAF,0.39)
			for side in [-1,1]:
				var q=g.player+Vector2(side*(r*0.67+7*sin(u*3)),20-72*u)
				leaf(g,q,-1.52-side*0.55,13,LEAF,k)
				W.spark(g,q,8,GOLD,k)
		"us_leaf_hit":
			var c=GOLD if f.mode==2 else ICE
			g.glow(p,r*1.5,JADE,0.85*k)
			for i in 4:
				var a=TAU*i/4-0.66
				var q=p+W.polar(a,r*(0.5+0.3*gain))
				leaf(g,q,a+2.3,r*0.39,c,k)
				W.dart(g,q,p+W.polar(a,r*0.24),3.4,LEAF,k)
			W.flash(g,p,r*(1-u*0.56),c,k,-0.68,0.94)
			W.spark(g,p,r*(1-u*0.73),PEARL,k,0.67)
			W.burst(g,p,r*1.38,u,GOLD,ICE,6,f.angle)
