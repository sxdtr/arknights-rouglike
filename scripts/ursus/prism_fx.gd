extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const NIGHT=Color("180d29")
const SLATE=Color("252042")
const BLUE=Color("594fff")
const LILAC=Color("a478ff")
const PINK=Color("ff7abb")
const WINE=Color("9b103b")
const RUBY=Color("ff2859")
const GLASS=Color("fff1ff")

static func gem_b(b,p,r,c,a,spin=0.0):
	if r<0.2 or a<0.005:return
	var d=Vector2.from_angle(spin)*r
	var n=d.orthogonal()
	b.glow(p,r*2.26,c,a*0.64)
	W.dart_b(b,p+n*1.63,p-n*1.35,r*0.57,NIGHT,a,0.55)
	W.dart_b(b,p+n*1.51,p-n*1.21,r*0.34,c,a,0.55)
	W.dart_b(b,p+d*1.23,p-d*1.23,r*0.21,c,a*0.89,0.5)
	W.dart_b(b,p+n*1.22,p-n,r*0.13,GLASS,a,0.57)
	W.flash_b(b,p,r*0.46,GLASS,a,spin)
	b.line(p-d*0.6,p+d*0.6,0.93,W.ink(GLASS,a))

static func gem(g,p,r,c,a,spin=0.0):
	var b=Batch.new()
	gem_b(b,p,r,c,a,spin)
	b.flush(g)

static func field(g):
	if g.buffs[0]<=0 and g.buffs[1]<=0 and g.buffs[2]<=0:return
	var p=g.player
	var t=g.run_time
	var b=Batch.new()
	if g.buffs[0]>0:
		b.glow(p,59,BLUE,0.52)
		for j in 3:
			var q=p+Vector2((-35+j*6)*g.facing,j*8-26)
			W.dart_b(b,q+Vector2(16*g.facing,8),q-Vector2(25*g.facing,3),2.6,WINE,0.91)
			W.dart_b(b,q+Vector2(12*g.facing,7),q-Vector2(15*g.facing,2),0.97,RUBY,0.94)
			gem_b(b,q,6.3,RUBY,0.8,0.09)
	if g.buffs[1]>0:
		var q=p+Vector2(-7*g.facing,17)
		b.glow(q-Vector2.DOWN*33,78,NIGHT,0.67)
		for j in 6:
			var x=g.facing*(-18+4*j)
			var v=Vector2(-g.facing*(26+11*sin(j*2.7)),-43-6*j-4*sin(t*3+j))
			var foot=q+Vector2(x,0)
			var w=Vector2(g.facing*9,-1.5)
			var a=foot+v*0.36
			var tip=foot+v
			b.quad(foot,a-w,tip,a+w,SLATE)
			b.quad(foot,a-w,tip,a,NIGHT)
			b.line(a-w,tip,0.94,W.ink(PINK if j%3 else BLUE,0.64))
			W.dart_b(b,a,tip,1.0,WINE,0.83)
		W.swirl_b(b,q,t,42,LILAC,10,7,1.2)
	if g.buffs[2]>0:
		var q=p+Vector2(0,-19)
		b.glow(q,78,BLUE,0.48)
		W.line_arc_b(b,q,46,0,TAU,LILAC,0.57,1.45)
		W.arc_b(b,q,47,2.51,4.85,16,BLUE,Color(NIGHT,0.15),0.79)
		W.arc_b(b,q,47.2,3.54,2.84,3,PINK,LILAC,0.87)
		W.swirl_b(b,p+Vector2.DOWN*18,t*0.85,48,PINK,13,3,1.73)
		for j in 9:
			var q2=q+W.polar(3.64+0.26*j,50)
			W.dart_b(b,q2+Vector2.UP*5,q2+Vector2.DOWN*4,2.6,RUBY if g.buffs[2]>j*3 else SLATE,1)
	b.flush(g)

static func socket(g,index,depth):
	var t=g.run_time
	if g.buffs[2]>0:
		return g.player+Vector2(-g.facing*44*cos(0.36+index*1.16),-16+sin(0.36+index*1.16)*34)
	var offsets=[Vector2(-38,-9),Vector2(-36,-37),Vector2(38,-21)]
	if g.buffs[1]>0:offsets=[Vector2(37,-24),Vector2(31,-47),Vector2(-32,-41)]
	var v=offsets[index]
	v.y+=sin(t*2.65+index*2.06)*2.35
	v.x+=depth*4.0
	v.x*=g.facing
	return g.player+v

static func overlay(g):
	var t=g.run_time
	var s=g.sui
	var b=Batch.new()
	if g.buffs[2]>0:
		var q=g.player+Vector2.UP*19
		W.arc_b(b,q,46,-0.6,3.56,10,LILAC,Color(BLUE,0.07),0.73)
		W.arc_b(b,q,47.2,0.12,2.55,2.3,GLASS,BLUE,0.96)
		W.arc_b(b,q,43,0.36+0.2*sin(t*3),2.35,2.1,PINK,LILAC,0.64)
		W.spark_b(b,q+W.polar(t*1.3,46),5.3,LILAC,0.87)
	if g.buffs[1]>0:
		for i in s.stacks:
			var p=g.player+Vector2((i-4)*6,19)
			W.dart_b(b,p+Vector2(1,-7),p+Vector2(-1,0.5),2.6,RUBY,1)
			W.flash_b(b,p,2.8,PINK,1)
	var count=s.progress
	for j in 3:
		var n=clampi(count-3*j,0,3)
		if n<=0:break
		var pos=socket(g,j,0)
		if n==3:
			if g.buffs[2]>0:W.line_arc_b(b,pos,9.5,0,TAU,PINK,0.85,1.2)
			gem_b(b,pos,9.2+0.78*sin(t*4.71+j),RUBY,1,0.1)
			W.flash_b(b,pos,5.2,GLASS,0.99)
		else:
			for i in n:
				gem_b(b,pos+Vector2(i*5,i*11),5.5,LILAC,0.95,0.18)
	if g.buffs[0]>0:
		var p=g.player+Vector2(0,11)
		W.arc_b(b,p,36,0.34,2.6,6,RUBY,Color(BLUE,0.17),0.81,0.48)
		W.swirl_b(b,p,t*1.22,39,PINK,7,-4,0.87)
	b.flush(g)

static func mark(g,e):
	if e.get("inscribed",0.0)<=0:return
	var q=e.p+Vector2(e.r*0.75,-e.r*0.83)
	var k=minf(1,e.inscribed*2.0)
	var b=Batch.new()
	b.glow(q,14,WINE,0.59*k)
	W.line_arc_b(b,q,8,-PI/2,TAU*e.inscribed/5.0,LILAC,k*0.9,1.03)
	for j in e.layers:
		var p=q+Vector2((j-(e.layers-1)*0.5)*4,0)
		W.dart_b(b,p-Vector2(1.2,5.2),p+Vector2(1.2,5.2),2.5,NIGHT,k)
		W.dart_b(b,p-Vector2(1.2,4.7),p+Vector2(1.2,4.7),1.55,RUBY,k)
	b.flush(g)

static func projectile(g,b_shot):
	var red=b_shot.mode==3 or b_shot.links>0
	var tint=RUBY if red else LILAC
	var glow_c=WINE if red else BLUE
	var h=clampf(b_shot.age*8.0,0.0,1.0)
	var offset=b_shot.offset
	var dist=b_shot.p.distance_to(b_shot.focus.p) if b_shot.get("focus")!=null else 40.0
	var spread=h*minf(1.0,maxf(0,dist-18)/89)
	var lift=[0,-24,21,-12][offset] if offset>=0 else (9 if offset==-1 else -8)
	var y=lift*spread
	var ang=b_shot.v.angle()
	var ca=cos(ang)
	var sa=sin(ang)
	var q=b_shot.p
	var lp=Vector2(-absf(offset)*3.0*spread,y)
	var wp=q+W.rot(lp,ca,sa)
	var l=lerpf(30,83,h)
	var b=Batch.new()
	for j in [-1,1]:
		var pts=PackedVector2Array()
		var colours=PackedColorArray()
		for i in 10:
			var v=i/9.0
			var a=sin(v*11+b_shot.age*15+offset*2.41)*v
			pts.append(q+W.rot(lp-Vector2(v*l,y*v*v*0.83+(a*7+2.4*v)*j),ca,sa))
			colours.append(W.ink(glow_c if j==1 else NIGHT,0.92-v*0.88))
		b.polyline_colors(pts,colours,1.37)
	for i in 4:
		var v=fposmod(b_shot.age*3+i*0.618+offset*0.37,1.0)
		var dust=lp-Vector2(v*l,y*v*v*0.83+sin(i*7.21+v*8)*v*13)
		W.dart_b(b,q+W.rot(dust,ca,sa),q+W.rot(dust-Vector2(7,-2.7),ca,sa),1.37,NIGHT,1.0-v)
	W.dart_b(b,q+W.rot(lp+Vector2(9,0),ca,sa),q+W.rot(lp-Vector2(l,y*0.67),ca,sa),3.7,glow_c,0.73)
	W.dart_b(b,q+W.rot(lp+Vector2(9,0),ca,sa),q+W.rot(lp-Vector2(l*0.72,y*0.45),ca,sa),1.12,tint,0.94)
	gem_b(b,wp,9.2 if red else 6.8,tint,1,ang+1.5)
	W.spark_b(b,wp,5.2,tint,0.89,ang)
	b.flush(g)

static func link_b(b,f,u):
	var k=1-u
	var p=f.source
	var q=f.p
	if q.distance_squared_to(p)<12:
		W.arc_b(b,q,9+29*sqrt(u),4.71-1.97*u,5.56,6.4,LILAC,Color(WINE,0.03),k,0.64)
		W.arc_b(b,q,9+29*sqrt(u),-1.25-1.97*u,2.45,2.7,GLASS,RUBY,k,0.72)
		return
	var d=q-p
	var n=d.normalized().orthogonal()
	W.ray_b(b,p,q,7.4,LILAC,k)
	W.dart_b(b,q,p,1.5,RUBY,0.98*k,0.42)
	for i in 3:
		var pts=PackedVector2Array()
		pts.resize(13)
		for j in 13:
			var x=j/12.0
			var h=sin(PI*x)*sin(x*8.6+f.mode*2.4+i*2.09+u*5)*9
			pts[j]=p+d*x+n*h
		b.polyline(pts,1.27,W.ink(RUBY if i==1 else BLUE,k*0.91))
	gem_b(b,p.lerp(q,smoothstep(0,0.37,u)),8,LILAC,k,d.angle())

static func effect(g,f,u):
	var k=1.0-u
	var p=f.p
	var r=f.size
	var b=Batch.new()
	match f.kind:
		"us_rune_cut":
			var a=f.angle+f.face*(-1.39+1.7*smoothstep(0.45,1,u))
			var span=f.face*(0.21+2.65*smoothstep(0.06,0.46,u)-1.68*smoothstep(0.45,1,u))
			var q=p+Vector2.UP*8
			W.arc_b(b,q,r,a,span,15,LILAC,Color(BLUE,0.0),k*1.22)
			W.arc_b(b,q,r+1,a+span*0.06,span*0.92,3.3,GLASS,LILAC,k)
			if f.mode:W.arc_b(b,q,r-5,a+span*0.24,span*0.76,6,RUBY,Color(WINE,0),k)
			W.spark_b(b,q+W.polar(a+span,r),9,PINK,k)
		"us_sealbreak":
			var c=[RUBY,PINK,LILAC][f.mode]
			var q=g.player+Vector2.UP*13
			W.ring_b(b,q,r*(0.53+0.55*sqrt(u)),k,c,0.83,0.49+1.88*u)
			if u>0.13:W.burst_b(b,q,r*1.45,u,LILAC,RUBY,16)
			for j in 5:
				var a=j*TAU/5.0+0.5*u
				var side=q+W.polar(a,r*(0.68+0.23*sqrt(u)),0.83)
				gem_b(b,side,9,c,k,a+1.57)
		"us_focus":
			if f.mode<=0:return
			var q=socket(g,clampi(floori((f.mode-1)/3.0),0,2),0)
			var c=RUBY if f.mode%3==0 else BLUE
			W.arc_b(b,q,19*k,-1.38+u*3.5,4.9,4,c,Color(LILAC,0.14),k)
			W.spark_b(b,q,13*sin(PI*u),c,k)
		"us_relay":link_b(b,f,u)
		"us_ruby":
			var c=RUBY if f.mode>=2 else LILAC
			var t=k*k
			W.flash_b(b,p,r*1.53*t,NIGHT,k,0.71,0.97)
			if f.mode>=2:W.flash_b(b,p,r*1.21*k,RUBY,k,0.74,0.96)
			W.flash_b(b,p,r*1.49*k,BLUE,k,0,0.98)
			W.spark_b(b,p,r*1.38*k,c,0.96*k,-0.02)
			W.ray_b(b,p-Vector2.UP*r*k,p+Vector2.UP*r*k,4.8,LILAC,k)
			W.flash_b(b,p,r*0.88*k,GLASS,k,0.02,0.93)
			W.burst_b(b,p,r*1.31,u,c,NIGHT,9,f.angle)
	b.flush(g)
