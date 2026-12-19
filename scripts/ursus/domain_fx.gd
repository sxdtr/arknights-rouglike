extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const VOID=Color("0e0c13")
const ASH=Color("423941")
const RUST=Color("731227")
const BLOOD=Color("dc163b")
const EDGE=Color("ff423e")
const PALE=Color("ffe0d5")

static func spine_b(b,p,v,w,alpha):
	if w<0.01 or v.length_squared()<0.1 or alpha<=0.01:return
	var side=v.normalized().orthogonal()*w
	var q=p+v
	var left=p+v*0.19+side
	var right=p+v*0.33-side*0.72
	var rib=p+v*0.36+side*0.1
	b.quad(p,left,q,right,W.ink(VOID,alpha))
	b.tri(left,q,rib,W.ink(RUST,alpha))
	b.tri(p,rib,right,W.ink(ASH,alpha))
	W.dart_b(b,q,p+0.08*v,w*0.31,BLOOD,alpha)
	W.dart_b(b,q,rib,w*0.095,EDGE,alpha)

static func spine(g,p,v,w,alpha):
	var b=Batch.new()
	spine_b(b,p,v,w,alpha)
	b.flush_polys(g)

static func fissure_b(b,p,r,k,t,raised):
	b.glow(p,1.6*r,RUST,k*0.81)
	W.arc_b(b,p,r,0.34,5.81,0.60*r,RUST,Color(VOID,0.06),k*0.76,0.49 if raised else 1.0)
	W.line_arc_b(b,p,r,0.06,TAU-0.06,BLOOD,k*0.75,1.1,0.49 if raised else 1.0)
	for j in (7 if raised else 4):
		var a=j*2.39996+t*0.08
		var foot=p+W.polar(a,0.76*r,0.45 if raised else 0.93)
		var v=Vector2(cos(a)*0.21*r,-r*(0.45+0.37*absf(sin(t*2+j*2))))
		if raised:v*=1.5
		spine_b(b,foot,v,0.14*r,k)
		if j%3==0:W.flash_b(b,foot+v*0.78,4,EDGE,k*0.88)
	if raised:W.swirl_b(b,p,t,r,EDGE,8,-8,1.3)

static func fissure(g,p,r,k,t,raised):
	var b=Batch.new()
	fissure_b(b,p,r,k,t,raised)
	b.flush(g)

static func field(g):
	var s=g.sui
	var p=g.player
	var r=s.radius(g)
	var t=g.run_time
	var fast=g.buffs[0]>0
	var enhanced=s.enhanced(g)
	var deep=g.buffs[2]>0
	var red=deep or enhanced
	var fog=RUST if red else VOID
	var ink=EDGE if red else Color("d55350")
	var b=Batch.new()
	b.circle(p,r,Color(fog,0.11 if red else 0.13),40)
	W.line_arc_b(b,p,r,0,TAU,ink,0.67,1.25)
	for i in 12:
		var a=i*TAU/12
		var axis=Vector2.from_angle(a)
		var x=p+axis*r
		var height=12 if i%3==0 else 6
		W.dart_b(b,x-axis*height,x+axis*5,2.35,RUST,1)
		W.dart_b(b,x-axis*height*0.66,x+axis*2,1.36,EDGE,0.95)
		if i%3==0:
			W.arc_b(b,p,r-2,a-0.51,1.02,r*0.126,Color(fog,0.39),Color(VOID,0),0.9)
			W.arc_b(b,p,r+1.2,a-0.28,0.55,3.7,BLOOD,RUST,0.73)
	for j in (36 if red else 24):
		var f=fposmod(t*0.34+j*0.618,1)
		var a=2.39996*j+0.04*sin(t+j)
		var q=p+W.polar(a,r*(0.57+0.42*f))
		var k=sin(f*PI)
		if j%3==0:b.glow(q,r*0.36,fog,0.26*k)
		W.dart_b(b,q,q+Vector2(1.2+sin(a)*4,-2-j%5),1.25,BLOOD if j%4 else VOID,k)
	if fast:
		for side in [-1,1]:
			var a=t*0.93+side*1.57
			W.arc_b(b,p,r-6,a,1.98,8,Color("bbbbbd"),Color(VOID,0),0.47)
			W.arc_b(b,p,r-10,a+0.48,1.33,2,VOID,Color(ASH,0),0.77)
	if deep:
		for tile in s.tiles:fissure_b(b,tile,s.RADIUS,0.84,t+tile.x*0.1,false)
		fissure_b(b,p+Vector2(0,14),37,1,t,true)
	if enhanced:
		for i in 2:
			var a=t*0.51+PI*i
			W.arc_b(b,p,r*0.78,a,1.83,5,BLOOD,Color(RUST,0),0.28)
	for f in g.fx:
		if f.kind=="us_rift":
			rift_b(b,f,1.0-f.time/f.life,false)
	b.flush(g)

static func rune_b(b,p,r,t):
	var c=Vector2.UP*r
	var d=Vector2.RIGHT*r*0.62
	b.glow(p,r*2.4,BLOOD,0.49)
	var poly=PackedVector2Array([p+c,p+d,p-c,p-d])
	b.quad(poly[0],poly[1],poly[2],poly[3],VOID)
	poly.append(poly[0])
	b.polyline(poly,1.55,BLOOD)
	W.dart_b(b,p+c*0.68,p-c*0.68,2.8,EDGE,1,0.57)
	W.ray_b(b,p-d*2,p+d*2,1.8,EDGE,0.78+0.18*sin(t*4))
	W.flash_b(b,p,3.8,PALE,0.89)

static func rune(g,p,r,t):
	var b=Batch.new()
	rune_b(b,p,r,t)
	b.flush(g)

static func overlay(g):
	var p=g.player
	var s=g.sui
	var t=g.run_time
	if not s.enhanced(g) and g.buffs[2]<=0:return
	var b=Batch.new()
	if s.enhanced(g):
		for d in [-1,1]:
			var q=p+Vector2(d*34,-19+sin(t*2.73+d)*2.6)
			rune_b(b,q,9,t+d)
			if s.progress==2:
				W.dart_b(b,q+Vector2.UP*12,q+Vector2.UP*19,1.9,EDGE,1)
				W.dart_b(b,q+Vector2.DOWN*12,q+Vector2.DOWN*19,1.9,EDGE,1)
	if g.buffs[2]>0:
		var q=p+Vector2(0,17)
		for j in [-1,1]:
			spine_b(b,q+Vector2(j*25,2),Vector2(j*8,-25+sin(t*3+j)*4),6,1)
			W.spark_b(b,q+Vector2(j*28,-12),5,EDGE,0.83)
		W.arc_b(b,q,32,0.08,2.98,9,VOID,Color(RUST,0.05),0.91,0.43)
		W.arc_b(b,q,34,0.46,2.11,3.3,BLOOD,EDGE,0.92,0.46)
	b.flush(g)

static func mark(g,e):
	if not e.get("domain",false):return
	var t=g.run_time
	var p=e.p+Vector2.DOWN*e.r*0.63
	var r=e.r*0.9
	var b=Batch.new()
	b.glow(p,r*2.24,VOID,0.45)
	W.arc_b(b,p,r,t,4.78,3,RUST,Color(VOID,0.08),0.78,0.45)
	if g.buffs[0]>0 and e.get("checked",false) and e.get("slow",0)>0:
		for j in [-1,1]:
			var q=p+Vector2(0,2.8*j)
			W.line_arc_b(b,q,r+4,0.45,2.23,Color("a7d3df"),0.79,1.25,0.45)
			var anchor=p+Vector2(j*(r+1),0)
			var v=Vector2(-j*4,4+sin(t*3+e.p.x))
			for i in 2:
				var tip=anchor+Vector2(0,4*i)
				W.dart_b(b,tip-v,tip,1.8,Color("72d6fc"),0.87)
				W.dart_b(b,tip+Vector2(-v.x,v.y),tip,1.8,Color("c5f7ff"),0.83)
	if g.sui.enhanced(g):
		W.flash_b(b,p+Vector2(r*0.63,-4),5+sin(t*3),EDGE,0.79,0.12)
	b.flush(g)

static func halt_b(b,f,u,front):
	var p=f.p+Vector2.UP*8
	var scale=1.0-pow(1.0-u,2.8)
	var r=f.size*0.68*(0.48+0.52*scale)
	var a=1.0-smoothstep(0.29,1.0,u)
	var shell=Color("d3d1ca")
	if not front:
		b.circle(p,r,W.ink(VOID,0.23*a),28)
		W.arc_b(b,p,r,-2.96,3.23,0.47*r,shell,Color(ASH,0),0.40*a)
		W.arc_b(b,p,r,0.12,2.99,0.42*r,VOID,Color(ASH,0),0.8*a)
		W.line_arc_b(b,p,r,0,TAU,shell,0.49*a,1.05)
		for j in 8:
			var ang=2.4*j+u*1.22
			W.arc_b(b,p,r*(0.6+0.05*j),ang,0.75+sin(j)*0.32,5,ASH,Color(VOID,0),0.77*a)
		return
	W.arc_b(b,p,r+1,0.57,1.92,5.5,shell,Color(ASH,0.1),0.6*a)
	W.arc_b(b,p,r*0.92,-2.83,1.47,2.8,PALE,Color(ASH,0.03),0.55*a)
	var pos=p+Vector2(31*f.face,-3)
	var light=1.0-smoothstep(0.12,0.72,u)
	if light<=0:return
	b.glow(pos,29,BLOOD,0.93*light)
	b.circle(pos,8,W.ink(RUST,0.86*light),14)
	W.line_arc_b(b,pos,8.5,0,TAU,EDGE,light,1.75)
	W.line_arc_b(b,pos,6.4,0.2,2.75,PALE,light,1.15)
	W.ray_b(b,pos-Vector2(28,0),pos+Vector2(28,0),3.4,EDGE,light)
	W.flash_b(b,pos,7,PALE,light)

static func rift_b(b,f,u,front):
	if f.get("halt",false):halt_b(b,f,u,front)
	var red=f.mode>0
	var deep=f.mode==2
	var c=BLOOD if red else VOID
	var shade=RUST if red else ASH
	var p=f.p
	var v=1.0-pow(1.0-u,3.1)
	var k=1.0-smoothstep(0.22,1.0,u)
	var r=f.size*(0.41+0.59*v)
	var a=f.angle-f.face*(v*3.44-0.7)
	if front:
		for j in 2:
			var o=a+j*PI
			W.arc_b(b,p,r,o,1.72,7,VOID,Color(c,0),k*0.8)
			W.arc_b(b,p,r+1.2,o+0.08,1.45,2.3,EDGE if red else RUST,Color(VOID,0.1),k*0.98)
			if deep:
				var q=p+W.polar(o,r*0.79)
				spine_b(b,q,W.polar(o+0.52,51),5,k)
		return
	b.glow(p,r*1.13,shade,0.61*k)
	for j in 3:
		var o=a+TAU*j/3.0
		W.arc_b(b,p,r,o,2.41,0.26*r,c,Color(VOID,0.04),0.47*k)
		W.arc_b(b,p,r*0.83,o+0.24,1.79,0.16*r,shade,Color(VOID,0),0.53*k)
		W.arc_b(b,p,r*0.69,o+0.62,1.74,0.11*r,VOID,Color(c,0.06),0.68*k)
	for j in 26:
		var angle=j*2.4-u*1.1
		var q=p+W.polar(angle,r*(0.52+fmod(j*0.347,0.50)))
		if j%2==0:b.glow(q,r*0.26,VOID,k*0.37)
		W.dart_b(b,q,q-W.polar(angle+1.83,8+j%9),1.93,c,k)

static func rift(g,f,u,front):
	var b=Batch.new()
	rift_b(b,f,u,front)
	b.flush(g)

static func effect(g,f,u):
	var k=1-u
	var p=f.p
	var r=f.size
	var b=Batch.new()
	match f.kind:
		"us_breach":
			var v=1.0-pow(k,2.2)
			var c=BLOOD if f.mode else Color("bcafa8")
			W.arc_b(b,p,r*v,0.34+u*2.2,5.82,13,c,Color(VOID,0.02),0.67*k)
			W.line_arc_b(b,p,r*v,0,TAU,c,k,1.5)
			for i in 12:
				var a=TAU*i/12
				var q=p+W.polar(a,r*v)
				W.dart_b(b,q+W.polar(a,11),q-W.polar(a,19),4.3,VOID,k)
				W.dart_b(b,q+W.polar(a,7),q-W.polar(a,14),1.2,c,k)
		"us_rift":rift_b(b,f,u,true)
		"us_thorn":
			var v=1-k*k
			b.glow(p,r*1.5,BLOOD,k*0.77)
			for j in (5 if f.mode else 3):
				var a=j*2.4+0.75
				var axis=W.polar(a,r*(0.8+float(j%3)*0.24))
				var q=p+axis*v
				W.dart_b(b,q,p-axis*0.35,4*k+1,VOID,0.93*k,0.78)
				W.dart_b(b,q,p,1.7,EDGE,k)
			W.spark_b(b,p,r*(0.84-u*0.55),EDGE,k,0.08)
			W.line_arc_b(b,p,r*v*0.46,0,TAU,EDGE,0.72*k,1.44)
			W.burst_b(b,p,r*1.37,u,EDGE,VOID,9,-0.55)
		"us_spires":
			var v=sin(PI*pow(u,0.65))
			var pos=p+Vector2.DOWN*12
			for j in 6:
				var a=j*1.047+0.17
				var q=pos+W.polar(a,r*0.7,0.46)
				spine_b(b,q,Vector2(cos(a)*13,-v*(0.78+0.21*sin(j))*r),6.3,k*1.35)
			W.burst_b(b,pos,r*1.33,u,BLOOD,VOID,15,-1.4,0.65)
		"us_veil":
			var q=p+Vector2.UP*(13 if f.mode==0 else 3)
			var z=r*(0.57+0.47*sqrt(u))
			b.circle(q,z,Color(VOID,k*0.23),22)
			W.line_arc_b(b,q,z,0,TAU,Color("d9dbdd"),0.54*k,1.2)
			W.arc_b(b,q,z,-1.57+u,4.8,11,Color("c3c0bd"),Color(VOID,0),0.74*k)
			W.arc_b(b,q,z-2,1.76-u,3.1,9,VOID,Color(VOID,0),0.74*k)
	b.flush(g)
