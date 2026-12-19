extends RefCounted

const W=preload("res://scripts/ursus/strokes.gd")
const Rig=preload("res://scripts/students/gear.gd")
const RED=Color("fc3952")
const COAL=Color("681d32")
const EMBER=Color("ff805b")
const PINK=Color("ffb6a1")
const IVORY=Color("fff3dc")
const LIGHT=Color("fffaf6")

static func field(g):
	var p=g.player+Vector2.DOWN*12
	var t=g.run_time
	var b=null
	if g.sui.rally(g):
		b=W.Batch.new()
		var eternal=g.sui.progress==2
		var heavy=g.buffs[2]>0
		var r=40 if heavy else (34 if eternal else 28)
		b.glow(p,r*1.54,RED,0.22)
		for j in (4 if eternal else 2):
			var a=j*PI*0.5+t*0.62
			W.arc_b(b,p,r+4*sin(a*2),a,1.85,3.8,PINK,Color("fb233000"),0.8,0.36)
		for j in 7:
			var u=fposmod(t*(0.88+0.22*(j%2))+j*0.618,1)
			var q=p+Vector2((1 if j%2==0 else -1)*(18+j*2+2*sin(u*6+j)),5-u*63)
			var fade=sin(u*PI)
			W.dart_b(b,q-Vector2(0,20),q+Vector2(2,23),2.7,RED,fade*0.62)
			W.dart_b(b,q-Vector2(0,20),q+Vector2(1,12),0.62,IVORY,fade*0.88)
		W.swirl_b(b,p,t,r,PINK,14,-4,1.55)
	for f in g.fx:
		if f.kind=="st_ripple":
			if b==null:b=W.Batch.new()
			ripple_b(b,f,1.0-f.time/f.life)
		elif f.kind=="st_impact":
			if b==null:b=W.Batch.new()
			var phase=1.0-f.time/f.life
			ground_b(b,f,phase)
			if f.mode==5:thunder_b(b,f.p+Vector2.DOWN*8,phase)
		elif f.kind=="st_rise":
			if b==null:b=W.Batch.new()
			var a=1-f.time/f.life
			var radius=(38+f.mode*10)*(1-pow(1-a,3))
			W.ring_b(b,p,radius,sin(PI*sqrt(a)),PINK,0.49,0.35*a)
			W.burst_b(b,p,radius*1.36,a,RED,IVORY,13,0,0.76)
	if b!=null:b.flush(g)

static func mark(g,e):
	if e.get("bind",0)<=0:return
	var p=e.p+Vector2.DOWN*7
	var t=g.run_time
	var fade=minf(1.0,e.bind*4)
	var b=W.Batch.new()
	for k in [0,1]:
		var start=t*0.9+k*PI
		W.arc_b(b,p,e.r+4,start,2.65,2.8,IVORY,RED,0.88*fade,0.42)
		var q=p+W.polar(start+2.48,e.r+4,0.42)
		W.dart_b(b,q-Vector2(0,10),q+Vector2(0,6),2.9,RED,fade)
		W.flash_b(b,q,4,IVORY,fade)
	b.flush_polys(g)

# Trace a tapered double crescent across the same angles as the haft. The
# near rim follows the face of the moving axe and burns out after impact.
static func overlay(g,head):
	var m=g.motion
	var u=m.phase
	if u<0.17 or u>0.65:return
	var side=signf(m.direction.x) if absf(m.direction.x)>0.025 else g.facing
	var pitch=atan2(m.direction.y,absf(m.direction.x))
	var heavy=g.buffs[2]>0
	var a=Rig.hammer_angle(u,pitch,-0.17)
	var len_haft=(332-Rig.GRIP[0].x)*Rig.SCALE[0]*(1.12 if heavy else 1)
	var center=head-W.polar(a,len_haft)*Vector2(side,1)
	var lead=smoothstep(0.17,0.43,u)
	var tail=smoothstep(0.33,0.63,u)
	var alpha=smoothstep(0.17,0.25,u)*(1.0-smoothstep(0.43,0.65,u))
	var arc=(lead-tail)*2.2
	var ang=(0 if side>0 else PI)+side*(a+0.21-arc)
	var r=len_haft+14.0
	var b=W.Batch.new()
	W.arc_b(b,center,r+7,ang,arc*side,19,Color("ff526127"),RED,alpha*0.6)
	W.arc_b(b,center,r+1,ang,arc*side,11,PINK,Color("ff1b2300"),alpha*0.97)
	W.arc_b(b,center,r,ang,arc*side,3,LIGHT,Color("ffcdc1"),alpha)
	W.line_arc_b(b,center,r+4,ang+0.18*side,arc*side*0.75,IVORY,alpha*0.81,1.06)
	W.line_arc_b(b,center,r-9,ang,arc*side*0.79,RED,alpha*0.84,1.52)
	if heavy:W.arc_b(b,center,r+11,ang-0.15*side,arc*side*0.84,4,EMBER,Color("ff705000"),alpha)
	for j in 9:
		var angle=ang+side*arc*(0.11+j*0.098)
		var q=center+W.polar(angle,r+5+6*sin(j*2.7)+12*tail)
		W.dart_b(b,q,q-W.polar(angle+1.24*side,4+(j%4)*3),1.15,IVORY if j%3==0 else EMBER,alpha)
	b.flush_polys(g)

# Long strikes leave a short, tapering wake. The ember at the outer
# edge rises with the direction of the swing, clear of the wielder.
static func wake_b(b,start,end,side,t,fade):
	var span=start.distance_to(end)
	var normal=start.direction_to(end).orthogonal()*side
	var bend=minf(21,span*0.26)
	var tail=pow(t,1.32)
	var prev=start
	for j in 15:
		var u=lerpf(tail,1.0,j/14.0)
		var wave=sin(PI*u)+(0.48-1.28*u)*sin(2*PI*u+1.9*t)
		var p=start.lerp(end,u)+normal*bend*wave
		if j>0:
			var s=(j-0.5)/14.0
			var width=sin(PI*s)*sqrt(0.2+s)
			b.line(prev,p,1.2+9.2*width,W.ink(COAL,0.72*fade))
			b.line(prev,p,0.6+5.1*width,W.ink(RED,0.92*fade))
			b.line(prev+normal*0.85,p+normal*0.85,1.5*width+0.26,W.ink(PINK,fade))
			if j%3==0:
				var fleck=p+normal*(5.0+8.0*sin(j*7.1)+5.0*t)-Vector2.DOWN*(17*t)
				W.dart_b(b,fleck+Vector2(2,-5),fleck,1.4,IVORY,fade*width)
		prev=p

static func ground_b(b,f,t):
	var p=f.p+Vector2.DOWN*11
	var heavy=f.mode>0
	var r=f.size
	var grow=1-pow(1-t,3)
	var fade=1-smoothstep(0.24,1.0,t)
	if f.hot and f.p.distance_to(f.start)>25:
		wake_b(b,f.start+Vector2.DOWN*6,p,f.side,t,fade)
	var splits=11 if heavy else 6
	for j in splits:
		var a=j*2.39996+f.mode
		var d=W.polar(a,r*(0.61+0.45*fmod(j*0.72,1.0))*grow,0.64)
		var begin=p+d*0.11
		var joint=p+d*0.59+Vector2(-d.y,d.x)*(0.11 if j%2 else -0.1)
		var finish=p+d
		b.line(begin,joint,4.4,W.ink(COAL,fade))
		b.line(joint,finish,2.6,W.ink(COAL,fade))
		W.dart_b(b,joint,begin,1.7,EMBER,fade)
		W.dart_b(b,finish,joint,1.0,PINK,fade)
		if j%2:W.dart_b(b,joint+d.rotated(0.78)*0.26,joint,1.08,RED,fade)
	b.glow(p,r*1.35,RED,0.4*fade)
	for j in 3:
		var a=j*TAU/3+0.13*f.mode
		W.arc_b(b,p,r*grow,a,1.99,9 if heavy else 6,PINK,Color("fe252100"),0.97*fade,0.7)
		W.line_arc_b(b,p,r*grow+3,a+0.31,1.12,IVORY,0.78*fade,1.05,0.7)

static func ripple_b(b,f,t):
	var alpha=sin(PI*pow(t,0.65))
	var r=f.size*(0.53+0.53*(1-pow(1-t,3)))
	for p in f.dots:
		var q=p+Vector2.DOWN*(11.0-t*4)
		# Each shock is two off-centre brush strokes, like a burning footprint.
		for j in [0,1]:
			var a=0.32+PI*j+0.34*t
			W.arc_b(b,q,r,a,2.94,5,PINK,Color("ed1d2e0a"),alpha,0.81)
			W.line_arc_b(b,q,r-2.2,a+0.3,1.65,LIGHT,alpha*0.83,0.92,0.81)
			if f.strong:
				W.arc_b(b,q-Vector2(0,4),r+2,a-0.4,1.68,2.9,EMBER,Color("ff754609"),alpha*0.78,0.79)
				var c=q+W.polar(a,r-3,0.81)
				W.dart_b(b,c+Vector2(-2,-9),c,0.9,PINK,alpha)
		if not f.strong:W.flash_b(b,q,r*0.56,IVORY,alpha*0.52,0.3)

static func lightning_b(b,start,end,bend,seed,fade,width):
	var last=start
	var d=end-start
	var n=d.normalized().orthogonal()*bend
	for j in range(1,10):
		var u=j/9.0
		var pt=start+u*d+n*(sin(u*PI)*sin(j*17.9+seed)*0.82+sin(u*TAU)*0.46)
		var stroke=width*lerpf(0.12,1.0,smoothstep(0.0,0.66,u)) if width>3 else width
		b.line(last,pt,stroke*5.7,W.ink(RED,0.33*fade))
		b.line(last,pt,stroke*2.12,W.ink(PINK,0.85*fade))
		b.line(last,pt,stroke,W.ink(LIGHT,fade))
		last=pt

static func thunder_b(b,p,t):
	var fade=1.0-smoothstep(0.09,0.59,t)
	if fade<0.006:return
	var height=clampf(p.y-90,54,182)
	var seed=3.91*floorf(t*16)
	var origin=p+Vector2(6*sin(3*seed),-height)
	lightning_b(b,origin,p,12.5,seed,fade,3.25)
	for side in [-1,1]:
		var branch=origin.lerp(p,0.43+0.15*side)
		lightning_b(b,branch,p+Vector2(49*side,-8),8.5,seed+side,0.9*fade,1.41)
	var size=(78+56*t)
	b.glow(p,118,PINK,0.79*fade)
	b.glow(p,56,LIGHT,0.85*fade)
	for j in 10:
		var a=j*TAU*0.1+0.24
		var outer=p+W.polar(a,size*(1.0+0.2*sin(4*j)),0.71)
		var kink=p+W.polar(a+0.21,size*0.68,0.66)
		W.dart_b(b,outer,p,11.5,RED,0.86*fade)
		W.dart_b(b,outer,p,6.4,LIGHT,fade*0.96)
		if j%2==0:
			lightning_b(b,p,kink,7,j+seed,fade,1.52)
			lightning_b(b,kink,outer,5,seed,0.8*fade,1.14)
		var r=size*(0.91+0.16*sin(j*6.9+t*7))
		W.arc_b(b,p,r,a+0.07,0.58,9.4,PINK,Color("fa365907"),fade,0.81)
		W.line_arc_b(b,p,r-3,a+0.15,0.27,IVORY,fade,1.32,0.81)

static func effect(g,f,t):
	var p=f.p
	var fade=1-t
	var b=W.Batch.new()
	match f.kind:
		"st_impact":
			var large=f.mode>0
			var final_blow=f.mode==5
			var power=1.4 if final_blow else (1.09 if large else 0.81)
			p.y+=8
			var flash=pow(fade,3.2)
			W.burst_b(b,p,88*power,t,EMBER,LIGHT,24 if large else 14,f.mode,0.82)
			W.ray_b(b,p-Vector2(74*power,0),p+Vector2(74*power,0),12*power,RED,flash)
			W.spark_b(b,p,51*flash*power,PINK,flash,-0.35)
			for j in (12 if large else 6):
				var a=j*2.39996
				var axis=W.polar(a,37+(j%5)*9,0.55)
				var q=p+axis*sqrt(t)*power-Vector2(0,(17+j%3*14)*sin(PI*t))
				W.dart_b(b,q,q+Vector2.from_angle(a+t*5)*(5+j%4),2.9*fade,Color("482337"),fade)
				W.dart_b(b,q,q+Vector2.from_angle(a+t*5)*4,1.7*fade,PINK,fade)
		"st_cut":
			p.y-=11
			W.ray_b(b,p-W.polar(f.angle-0.54,f.size),p+W.polar(f.angle-0.54,f.size),5,RED,fade)
			W.spark_b(b,p,f.size*fade,IVORY,fade,0.61)
			if g.sui.enhanced(g):
				var side=1 if cos(f.angle)>=0 else -1
				var start=(PI if side<0 else 0.0)-side*(2.3-0.37*t)
				var r=f.size*(0.93+0.36*t)
				W.arc_b(b,p,r,start,side*2.64,8.3,RED,Color("8119280a"),fade,1.31)
				W.line_arc_b(b,p,r+2,start+side*0.46,side*1.65,PINK,0.8*fade,1.14,1.31)
				W.burst_b(b,p,44,t,EMBER,PINK,8,f.angle,0.84)
		"st_steel":
			W.ring_b(b,p,f.size*(0.68+0.32*t),fade,IVORY,0.78)
			W.burst_b(b,p,64,t,EMBER,PINK,9)
	b.flush(g)
