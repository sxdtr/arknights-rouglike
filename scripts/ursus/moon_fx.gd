extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const DAWN=Color("ffbb31")
const SUN=Color("ffed87")
const CREAM=Color("fffde8")
const VERMILION=Color("fc3915")
const DARK=Color("570918")
const SILVER=Color("ceddf8")

static func field(g):
	var t=g.run_time
	var p=g.player+Vector2(0,11)
	if g.buffs[1]>0:
		for d in [-1,1]:
			var loc=p+Vector2(d*24,0)
			for j in 3:
				var h=sin(t*4.7+2*j+d)
				var v=loc+Vector2(d*(4+j*2),0)
				var high=v+Vector2(d*(13+6*h),-46-j*9+h*8)
				W.dart(g,high,v,6-j,VERMILION,0.57-0.12*j,0.72)
				W.dart(g,high.lerp(v,0.16),v,2,DAWN,0.9,0.73)
		g.glow(p,73,DAWN,0.53)
		W.swirl(g,p,t,40,DAWN,14,-4,1.62)
		W.arc(g,p,46,t*1.14,5.4,7,DAWN,Color(VERMILION,0),0.81,0.36)
	if g.buffs[2]>0:
		g.glow(p,58,VERMILION,0.45)
		W.arc(g,p,43,0.2,5.96,17,DARK,Color(VERMILION,0),0.93,0.39)
		for i in 6:
			var q=p+W.polar(i*1.047+0.15,34,0.42)
			var v=Vector2(-g.facing*(8+3*sin(t*2+i)),-28-11*sin(t*3+i*2))
			W.dart(g,q+v*1.32,q,5,DARK,0.97,0.67)
			W.dart(g,q+v*1.2,q,2.7,VERMILION,0.95,0.48)
		W.swirl(g,p,t*0.9,48,SILVER,10,9,1.4)

static func overlay(g):
	var p=g.player
	var t=g.run_time
	if g.sui.progress>0:
		var q=p+Vector2(g.facing*40,-12)
		W.arc(g,q,14,0.84+t*0.37,4.9,5,CREAM,Color(SILVER,0),1)
		W.spark(g,q+W.polar(4.95+t*0.37,13),6,CREAM,0.94)
	if g.buffs[1]>0:
		var a=t*2.49
		var q=p+Vector2(0,-8)
		W.arc(g,q,39,a,2.35,3.5,DAWN,Color(VERMILION,0.02),0.85,0.94)
		W.arc(g,q,43,a+PI,1.75,2,SUN,Color(DAWN,0.02),0.92)
		for i in 4:
			var point=q+W.polar(a+PI*i/2,42)
			W.dart(g,point+W.polar(a+PI*i/2,4),point-W.polar(a+PI*i/2,4),2.5,SUN,0.98)
	if g.buffs[2]>0:
		var q=p+Vector2.DOWN*14
		for j in [-1,1]:
			var point=q+Vector2(28*j,2)
			var d=Vector2(7*j,-27+sin(t*4+j)*5)
			W.dart(g,point+d,point,4.5,DARK,0.98,0.77)
			W.dart(g,point+d,point,1.9,VERMILION,1,0.6)
			W.spark(g,point+d*0.76,4.6,DAWN,0.82)
		W.arc(g,q,34,0.01,3.07,5,VERMILION,Color(DARK,0.11),0.88,0.35)
		W.arc(g,q,33,0.77,1.76,1.7,CREAM,DAWN,0.88,0.43)

static func edge(g,f,u):
	var back=f.get("reverse",false)
	var direction=f.face*(-1 if back else 1)
	var full=f.mode==3
	var k=1.0-smoothstep(0.5,1.0,u)
	var r=f.size
	var p=f.p+Vector2(0,-8)
	var h=f.get("half_angle",1.12)
	var v0=lerpf(-h,h,smoothstep(0.36,1.0,u))
	var v1=lerpf(-h,h,smoothstep(0.01,0.50,u))
	var span=(v1-v0)*direction
	if absf(span)<0.05:return
	var a=f.angle+v0*direction
	if full:
		# Full moon draws several separate wind shears out to the longer reach.
		for i in 4:
			var outer=r*(1-i*0.178)
			var ink=0.7 if i==0 else 0.44
			var start=a+span*(0.09*i)
			var length=span*(1-0.15*i)
			W.arc(g,p,outer,start,length,31,Color(SILVER,0.55),Color(SILVER,0),k*ink)
			W.arc(g,p,outer,start,length,4,CREAM,Color(VERMILION,0.07),k*ink)
			W.arc(g,p,outer+1.3,start+length*0.64,length*0.27,2.5,DAWN,VERMILION,k)
		for j in 17:
			var angle=a+span*(0.3+0.7*fmod(j*0.481,1))
			var q=p+W.polar(angle,r*(0.42+fmod(j*0.729,0.56)))
			W.dart(g,q,q-W.polar(angle+direction*1.37,12+j%6),1.4,DAWN if j%2==0 else CREAM,k)
		# The near steel and long-range edge sweep at the same angular speed.
		r=87
		k*=0.82
	# The scabbard draw sweeps along a low, flattened path, distinct from
	# Talulah's upright fire crescent. Rotate the whole slash into aim space.
	var w=22 if f.mode else 14
	var start=1.53*v0*direction
	var length=span*1.53
	var tilt=(0.24 if f.mode==0 else 0.37)*direction
	var aspect=0.59 if f.mode else 0.48
	g.draw_set_transform(p,f.angle+tilt)
	var origin=Vector2(0,-sin(tilt)*r*0.68)
	W.arc(g,origin,r+1.5,start,length,w+5,DARK,Color(DARK,0.04),0.82*k,aspect)
	W.arc(g,origin,r+1,start,length,w,DAWN,Color("fc1515",0.12),k,aspect)
	W.arc(g,origin,r-3,start,length,w-3,VERMILION,Color(DARK,0.19),k,aspect)
	W.arc(g,origin,r+1.2,start+length*0.09,length*0.9,3.7,CREAM,SUN,k,aspect)
	W.arc(g,origin,r-4.5,start+length*0.5,length*0.44,4.8,DAWN,VERMILION,k,aspect)
	W.arc(g,origin,r+7,start+length*0.46,length*0.55,1.45,DAWN,Color(VERMILION,0.2),0.72*k,aspect)
	W.spark(g,origin+W.polar(start+length*0.93,r,aspect),9.4,DAWN,k,start+length)
	g.draw_set_transform(Vector2.ZERO)
	if f.mode in [1,2]:
		var q=p+W.polar(f.angle,r*0.76)
		var axis=Vector2.from_angle(f.angle+0.59*direction)*r
		W.ray(g,q-axis*0.58,q+axis*0.8,10.4,VERMILION,k)
		W.ray(g,q-axis*0.52,q+axis*0.71,4.8,DAWN,k)

static func impact(g,f,u):
	var p=f.p
	var k=1.0-u
	var axis=Vector2.from_angle(f.angle)
	var d=axis*f.size*(1+u)
	var c=VERMILION if f.mode else DAWN
	if f.mode==2:
		var q=p+Vector2.UP*5
		var r=41*(0.8+0.2*sqrt(u))
		g.glow(q,r*1.8,DAWN,k*0.5)
		g.draw_circle(q,r,Color(SUN,k*0.29))
		W.arc(g,q,r,3.14,3.12,r*0.32,SUN,Color(CREAM,0.0),0.79*k)
		for j in 6:
			var h=r*0.73*sin(j*2.4)
			var width=sqrt(maxf(0,r*r-h*h))
			var m=q+Vector2(0,h)
			W.dart(g,m+Vector2(width,0),m-Vector2(width,0),1.4,CREAM,k*0.69)
	W.ray(g,p-d,p+d,10.8,c,k)
	W.ray(g,p-d*0.63,p+d*0.9,6.3,DAWN,k)
	W.spark(g,p,f.size*0.71*k,CREAM if f.mode else SILVER,k,f.angle)
	W.burst(g,p,f.size*(1.69 if f.mode else 1.14),u,VERMILION,DAWN,12 if f.mode else 7,f.angle)

static func effect(g,f,u):
	var k=1-u
	match f.kind:
		"us_swing":edge(g,f,u)
		"us_cut":impact(g,f,u)
		"us_evade":
			for j in 6:
				var q=f.p+Vector2(-g.facing*u*39,-48+j*13)
				W.dart(g,q+Vector2.RIGHT*37,q-Vector2.RIGHT*35,2.2,CREAM,k*0.77)
			W.arc(g,f.p,f.size,-2.9+u*3,2.9,4,SUN,Color(DAWN,0.11),k,0.74)
		"us_moon":
			var p=g.player+Vector2.UP*14
			var r=f.size*(0.57+0.48*sqrt(u))
			var c=[SILVER,DAWN,VERMILION][f.mode]
			W.arc(g,p,r,1.72+u*2.4,5.55,13,CREAM,Color(c,0.04),k)
			W.arc(g,p,r+3,2.72+u*2.4,4.65,3.2,c,CREAM,k)
			W.burst(g,p,r*1.32,u,c,CREAM,13)
			if f.mode==0:
				W.line_arc(g,p,r,0,TAU,CREAM,k,1.28)
				for side in [-1,1]:
					var pos=p+Vector2(r*side,0)
					W.spark(g,pos,18*k,CREAM,k,0.87)
