extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const ARROW=preload("res://art/pixel/equipment/toska_arrow.svg")
const JADE=Color("31cf8a")
const DEEP=Color("0c7564")
const ICE=Color("a3fff7")
const LEAF=Color("a1f58a")
const GOLD=Color("ffcd54")
const PEARL=Color("fffbdb")

static func leaf_b(b,p,angle,length,tint,k):
	if length<1 or k<0.01:return
	var d=Vector2.from_angle(angle)*length
	var n=d.orthogonal()
	var tip=p+d
	var l=p+d*0.46
	var v=n*0.24
	b.quad(p,l+v,tip,l-v*0.7,W.ink(tint,k))
	b.quad(p,l+v,tip,l+n*0.035,W.ink(tint.lightened(0.45),k))
	b.line(p,l+d*0.19,0.75,W.ink(PEARL,0.92*k))

static func leaf(g,p,angle,length,tint,k):
	var b=Batch.new()
	leaf_b(b,p,angle,length,tint,k)
	b.flush_polys(g)

static func petal_b(b,p,r,t,k):
	b.glow(p,r*1.8,GOLD,0.46*k)
	for j in 6:
		var a=t*0.42+TAU*j/6
		leaf_b(b,p,a,r*(0.73+0.17*cos(3*a+t)),GOLD if j%2==0 else PEARL,k)
	W.spark_b(b,p,r*0.44,GOLD,k,t)

static func petal(g,p,r,t,k):
	var b=Batch.new()
	petal_b(b,p,r,t,k)
	b.flush(g)

static func snowflake_b(b,p,r,k,t):
	var c_ice=W.ink(ICE,k)
	var c_w=W.ink(Color.WHITE,k)
	for j in 6:
		var d=Vector2.from_angle(t+PI*j/3)*r
		b.line(p,p+d,1.2,c_ice)
		var x=p+d*0.53
		for side in [-1,1]:
			b.line(x,x+d.rotated(side*0.86)*0.4,0.99,c_w)
	W.spark_b(b,p,r*0.44,Color.WHITE,k,t)

static func snowflake(g,p,r,k,t):
	var b=Batch.new()
	snowflake_b(b,p,r,k,t)
	b.flush(g)

static func arc_rot_b(b,p,tilt,r,start,span,w,outer,inner,alpha,aspect=1.0):
	if r<2 or absf(span)<0.052 or w<0.11 or alpha<0.006:return
	var n=clampi(ceili(absf(span)*sqrt(r)*0.82),6,32)
	var ct=cos(tilt)
	var st=sin(tilt)
	var base=b.strip_begin()
	for i in n+1:
		var t=float(i)/n
		var h=pow(maxf(0.002,sin(t*PI)),0.76)
		var a=start+span*t
		var dx=cos(a)
		var dy=sin(a)*aspect
		var rx=dx*ct-dy*st
		var ry=dx*st+dy*ct
		var width=clampf(w*h,0.088,0.82*r)
		b.strip_push(p+Vector2(rx*r,ry*r),p+Vector2(rx*(r-width),ry*(r-width)),W.ink(outer,alpha*minf(1,h*3.1)),W.ink(inner,alpha*minf(1,h*2)))
	b.strip_end(base,n)

static func wreath_b(b,p,r,t,front,flowers):
	var tilt=0.18*cos(t*1.8)
	for side in [-1,1]:
		var ang=side*(0.32+tilt)
		var ca=cos(ang)
		var sa=sin(ang)
		var a=0.01 if front else PI+0.01
		var c=JADE if side==1 else LEAF
		arc_rot_b(b,p,ang,r,a,PI,9,c,Color(c,0.02),0.71,0.52)
		arc_rot_b(b,p,ang,r+2,a+0.1,2.8,1.9,PEARL,c,0.92,0.53)
		for j in 8:
			var v=fposmod(t*0.86*side+TAU*j/8,TAU)
			if (v>PI)==front:continue
			var local_q=W.polar(v,r+0.9,0.55)
			var q=p+W.rot(local_q,ca,sa)
			leaf_b(b,q,ang+v-1.2*side,5.5+2.5*cos(j*6.7),LEAF if j%3 else GOLD,0.88)
			if j%3==1:W.spark_b(b,q,4.5,PEARL,0.86,ang+v)
	if flowers:
		var n=2 if front else 4
		for j in n:
			var a=(0.46+2.22*j) if front else (3.56+j*0.74)
			var q=p+W.polar(a,r-1.5+sin(t*3.7+j)*1.7,0.67)
			leaf_b(b,q,a-0.93,14,JADE,0.92)
			leaf_b(b,q,a+0.9,12,LEAF,0.83)
			petal_b(b,q,10 if front else 13,t+j,0.92)

static func wreath(g,p,r,t,front,flowers):
	var b=Batch.new()
	wreath_b(b,p,r,t,front,flowers)
	b.flush(g)

static func field(g):
	var t=g.run_time
	var s=g.sui
	var p=g.player+Vector2(0,13)
	var b=Batch.new()
	if g.buffs[1]>0 or g.buffs[2]>0 or s.spring>0:
		b.glow(p,65,JADE,0.48)
		W.ring_b(b,p,38,0.83,LEAF,0.43,t*1.5)
		W.line_arc_b(b,p,32,0,TAU,GOLD,0.73,1.25,0.43)
		for i in 12:
			var v=fposmod(t*0.81+i*0.618,1.0)
			var a=t*0.7+i*2.4-v
			var q=p+W.polar(a,25+18*v,0.57)-Vector2.DOWN*(v*55)
			leaf_b(b,q,a+v*4,5+i%6,LEAF if i%3 else GOLD,sin(v*PI))
	if g.buffs[2]>0:
		b.glow(p-Vector2(0,28),88,JADE,0.59)
		wreath_b(b,p+Vector2.UP*25,45,t,false,true)
	if s.progress or s.barrier:
		b.glow(p-Vector2(0,30),65,GOLD,0.28)
	b.flush(g)

static func overlay(g):
	var t=g.run_time
	var s=g.sui
	var p=g.player+Vector2(0,-20)
	var b=Batch.new()
	if s.snow:
		var q=p+Vector2(34*g.facing,-14+sin(t*3)*1.8)
		b.glow(q,17,ICE,0.79)
		snowflake_b(b,q,8.2,1,t*0.43)
	if g.buffs[2]>0:wreath_b(b,p+Vector2.DOWN*8,45,t,true,false)
	if s.progress:
		var tip=g.player+Vector2(-34*g.facing,2)
		for side in [-1,1]:
			W.arc_b(b,tip,12,PI*0.5*side+t*0.52,2.78,3,GOLD,Color(LEAF,0.23),1,1.12)
		petal_b(b,tip,10,t,1)
	if s.barrier>0:
		var r=47+sin(t*3)
		var k=minf(1.0,s.guard_time*2.0)
		b.circle(p,r,Color(JADE,0.075*k),28)
		W.line_arc_b(b,p,r,0,TAU,GOLD,0.78*k,1.1)
		for j in 3:
			var a=TAU*j/3+t*0.66
			W.arc_b(b,p,r,a,2.08,9,Color("ffefa1"),Color(JADE,0),0.87*k)
			W.arc_b(b,p,r+1.25,a+0.1,1.7,2.3,PEARL,GOLD,k)
			W.spark_b(b,p+W.polar(a,r),5,PEARL,k)
		for j in s.barrier:
			var a=PI/2+(j-(s.barrier-1)*0.5)*0.18
			leaf_b(b,p+W.polar(a,r-6),a,8,GOLD,k)
	b.flush(g)

static func mark(g,e):
	if e.get("winter",0.0)<=0:return
	var k=clampf(e.winter*2.1,0,1)
	var p=e.p+Vector2(0,e.r*0.62)
	var b=Batch.new()
	W.arc_b(b,p,e.r+3,0.1,2.92,3,ICE,Color(LEAF,0),k,0.39)
	var q=p+Vector2(-e.r,-e.r*1.65)
	b.glow(q,15,ICE,k*0.57)
	snowflake_b(b,q,6.3,k,g.run_time*0.7)
	W.swirl_b(b,p,g.run_time*0.6,e.r+2,ICE,5,-2,1.6)
	b.flush(g)

static func projectile(g,b_shot):
	var bloom=b_shot.mode==2
	var dir=b_shot.v.normalized()
	var d=b_shot.age*b_shot.v.length()
	var flight=b_shot.get("path_length",0.0)
	var h=clampf(flight*0.22,0,73) if bloom else 0.0
	var lift=0.0
	var a=dir.angle()
	var b=Batch.new()
	if h>0.5:
		var f=clampf(d/flight,0,1)
		lift=sin(PI*f)*h
		a=(dir+Vector2.UP*(PI*h*cos(PI*f)/flight)).angle()
		for side in [-1,1]:
			var pts=PackedVector2Array()
			var colors=PackedColorArray()
			for j in 9:
				var v=j/8.0
				var dx=v*minf(127,d)
				var rise=h*sin(PI*clampf((d-dx)/flight,0,1))+sin(v*PI)*side*3.5
				pts.append(b_shot.p-dir*dx-Vector2(0,rise))
				colors.append(W.ink(JADE if side==1 else GOLD,1-v))
			b.polyline_colors(pts,colors,2.45 if side==1 else 1.51)
	var p=b_shot.p+Vector2.UP*lift
	var ca=cos(a)
	var sa=sin(a)
	var c=ICE if b_shot.snow else (LEAF if bloom else GOLD)
	b.glow(p,23,c,0.61)
	W.dart_b(b,p+W.rot(Vector2(4,0),ca,sa),p+W.rot(Vector2(-67,0),ca,sa),4,c,0.65)
	if b_shot.snow or bloom:
		W.spark_b(b,p+W.rot(Vector2(1,0),ca,sa),7,c,1)
		for i in 5:
			var v=fposmod(b_shot.age*5+i*0.618,1)
			var lp=p+W.rot(Vector2(-8-44*v,sin(i*7+v*6)*7),ca,sa)
			leaf_b(b,lp,a+2.84+v,7,c,1-v)
	b.flush(g)
	g.draw_set_transform(p,a)
	g.draw_texture_rect(ARROW,Rect2(-46,-5,52,10),false)
	g.draw_set_transform(Vector2.ZERO)

static func effect(g,f,u):
	var k=1-u
	var gain=1-k*k*k
	var p=f.p
	var r=f.size
	var b=Batch.new()
	match f.kind:
		"us_seal":
			p=g.player-Vector2(0,17)
			W.ring_b(b,p,r*gain,k,GOLD,1.0,u+0.7)
			W.line_arc_b(b,p,r*(0.56+0.48*gain),0,TAU,ICE,k,1.15)
			for j in 5:
				var a=u+TAU*j/5
				var q=p+W.polar(a,r*gain)
				W.spark_b(b,q,8.2*k,GOLD,k,a)
				leaf_b(b,q,a+1.1,9,LEAF,k)
			if f.mode:W.burst_b(b,p,r,u,GOLD,ICE)
		"us_gust","us_boughs":
			var snow=f.kind=="us_gust" and f.mode==2
			var garden=f.kind=="us_boughs"
			if not snow:p=g.player-Vector2(0,3)
			var aspect=0.72 if garden else (1.0 if snow else 0.49)
			var c=ICE if snow else (LEAF if garden else GOLD)
			var h=0.24+0.76*gain
			for i in (3 if garden else 2):
				var a=2.2*i+u*2.8+f.angle
				W.arc_b(b,p,r*h,a,2.13,11,c,Color(JADE,0),k,aspect)
				W.arc_b(b,p,r*h+2,a+0.32,1.9,2.9,PEARL,c,k,aspect)
				W.spark_b(b,p+W.polar(a+1.98,r*h,aspect),10,c,k,a)
			for i in (16 if garden else 10):
				var a=i*2.4+u*0.8
				var q=p+W.polar(a,r*h*(0.62+0.13*(i%4)),aspect)+Vector2.UP*19*u
				if snow and i%4==0:snowflake_b(b,q,5,k,a)
				elif garden and i%3==0:petal_b(b,q,10*k,g.run_time,k)
				else:leaf_b(b,q,a+u*3,8+i%5,c,k)
		"us_sprout":
			W.ring_b(b,g.player+Vector2.DOWN*10,r*gain,k,LEAF,0.39)
			for side in [-1,1]:
				var q=g.player+Vector2(side*(r*0.67+7*sin(u*3)),20-72*u)
				leaf_b(b,q,-1.52-side*0.55,13,LEAF,k)
				W.spark_b(b,q,8,GOLD,k)
		"us_leaf_hit":
			var c=GOLD if f.mode==2 else ICE
			b.glow(p,r*1.5,JADE,0.85*k)
			for i in 4:
				var a=TAU*i/4-0.66
				var q=p+W.polar(a,r*(0.5+0.3*gain))
				leaf_b(b,q,a+2.3,r*0.39,c,k)
				W.dart_b(b,q,p+W.polar(a,r*0.24),3.4,LEAF,k)
			W.flash_b(b,p,r*(1-u*0.56),c,k,-0.68,0.94)
			W.spark_b(b,p,r*(1-u*0.73),PEARL,k,0.67)
			W.burst_b(b,p,r*1.38,u,GOLD,ICE,6,f.angle)
	b.flush(g)
