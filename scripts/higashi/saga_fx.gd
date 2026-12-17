extends "res://scripts/higashi/saga_ink.gd"

const ECHO=preload("res://art/pixel/equipment/saga_echo.svg")
const WINE=Color("d31529")
const IRIS=Color("9566ff")
const GOLD=Color("ffad2b")
const RUST=Color("ff4525")

# Local path, starting over the shoulder and finishing under the lead hand.
# Keep some lateral reach at the end of a vertical cut instead of folding it
# back through the head. Both the geometry and the polearm read this path.
static func arc(r,vertical):
	var v=smoothstep(0.35,0.99,absf(vertical))
	var down=smoothstep(0.64,1.0,vertical)
	return PackedVector2Array([
		Vector2(0.14,-1.02)*r,
		Vector2(1.82-0.29*down,-0.50)*r,
		Vector2(1.0-0.23*down,0.86+0.17*v-0.083*down)*r,
		Vector2(lerpf(-0.58,-0.08,v),lerpf(0.10,0.82,v))*r])

static func progress(t):return smoothstep(0.08,0.72,t)

static func radius(reach,hot):
	return reach*(0.685 if hot else 1.0)

# Aim defines the forward vector. On the left, mirror the vertical part of
# the cut too, so the stroke still folds under the blade instead of over her face.
static func sweep(g,f,u):
	var hot=f.boost
	var k=smoothstep(0.015,0.17,u)*(1.0-smoothstep(0.55,1.0,u))
	var head=progress(u)
	var tail=0.91*smoothstep(0.41,1.03,u)
	var path=arc(radius(f.size,hot),sin(f.angle))
	var a=path[0]
	var b=path[1]
	var c=path[2]
	var d=path[3]
	g.draw_set_transform(f.p,f.angle,Vector2(1,f.face))
	var tip=a.bezier_interpolate(b,c,d,head)
	var dir=a.bezier_derivative(b,c,d,head).normalized()
	if k>0.015:
		var light=1.0-smoothstep(0.49,0.88,u)
		# An amber edge, two torn traces and a warm reflection inside the cut.
		brush(g,a,b,c,d,18 if not hot else 14,FIRE if not hot else BLOOD,k,tail,head,0.93)
		brush(g,a*0.95,b*0.94,c*0.85,d*0.81,6,BLOOD,k*0.73,tail+0.09,head-0.04)
		silk(g,a*0.83,b*1.005,c*1.1,d*1.04,Color(LIGHT,0.89*k),1.25,tail+0.01,head-0.04)
		silk(g,a*0.69,b*0.84,c*0.73,d*1.12,Color(HOT,0.92*k),1.4,tail+0.07,head-0.17)
		silk(g,a,b*1.13,c*1.12,d,Color("ff9538",0.6*k),0.9,tail+0.16,head-0.07)
		g.glow(tip,33,HOT,k*0.52)
		glint(g,tip,dir.angle(),15.0,k*(0.36+0.57*light))
		for j in 10:
			var q=0.16+j*0.069
			if q>head or q<tail:continue
			var point=a.bezier_interpolate(b,c,d,q)
			var heading=a.bezier_derivative(b,c,d,q).normalized()
			var normal=heading.orthogonal()
			point+=normal*(5+j%4*2)*(head-q)+heading*(u*15.0)
			spark(g,point,heading*(4+j%3*2),0.8,Color(LIGHT,k))
	if hot:twin_cut(g,f.size,u,smoothstep(0.39,0.95,-sin(f.angle)))
	g.draw_set_transform(Vector2.ZERO)
	if f.contact:flurry(g,f,u)

# Bring a few leaves across the *front* of the light. Their dark silhouette
# gives the pale blades a sense of speed even when the target is flashing.
static func flurry(g,f,u):
	var count=9 if f.boost else 4
	var v=Vector2.from_angle(f.angle)
	var n=Vector2(-v.y,v.x)*f.face
	for i in count:
		var t=(u-0.19-0.019*i)*1.54
		if t<=0.0 or t>=1.0:continue
		var q=1.0-pow(1.0-t,1.81)
		var x=f.size*(0.40+0.45*q+0.065*(i%4))
		var y=-37+(i*19%63)+13.0*sin(i*2.38+t*3.1)
		var p=f.p+v*x+n*y
		var k=smoothstep(0.0,0.13,t)*(1.0-smoothstep(0.57,1.0,t))
		k*=smoothstep(19.0,39.0,p.distance_to(g.player+Vector2(f.face*5,-41)))
		leaf(g,p,9.5+(i*7%5)*1.6,2.4*i+t*3,(i%3)*0.54+2.7*t,k*0.96)

static func twin_cut(g,r,u,up):
	# The two blue slashes travel across the same physical cone. The second
	# follows by a few frames, with the red inboard sweep still visible.
	var open=smoothstep(0.12,0.38,u)
	var wave=r*(0.48+0.51*open)
	var alpha=smoothstep(0.12,0.26,u)*(1-smoothstep(0.45,0.84,u))
	if alpha>0.01:
		var top=Vector2(0.84,-0.54)*wave
		var low=Vector2(0.87,0.39)*wave
		var right=Vector2(wave*1.08,-wave*0.24)
		var left=Vector2(wave*1.06,wave*0.18)
		brush(g,top,right,left,low,37,ICE,0.68*alpha)
		for i in 11:
			var t=0.05+i*0.082
			var tip=top.bezier_interpolate(right,left,low,t)
			var trail=Vector2(16+i%4*7,8.0-19*t)
			silk(g,tip-trail,tip-trail*0.57,tip-Vector2(4,4),tip,Color(PEARL,alpha*0.81),1.25)
		g.glow(Vector2(wave-4,-9),57,COLD,0.5*alpha)
	for j in 2:
		var q=u-0.064*j
		var k=smoothstep(0.11,0.25,q)*(1.0-smoothstep(0.50,0.91,q))
		if k<0.01:continue
		var from=Vector2(27+4*j+up*52,-43+29*j)
		var to=Vector2(r-5*j,-16+29*j)
		var first=from+Vector2((to.x-from.x)*0.27,-1)
		var last=to-Vector2(24,13)
		var head=smoothstep(0.115,0.34,q)
		var tail=0.92*smoothstep(0.38,0.94,q)
		brush(g,from,first,last,to,21-11*smoothstep(0.36,0.76,q),ICE,k,tail,head,-0.19)
		var edge=from.bezier_interpolate(first,last,to,head)
		glint(g,edge,0.2+j*0.23,18,k*(1.0-smoothstep(0.35,0.50,q)),COLD)
		for i in 3:
			var y=Vector2(0,(-1 if i%2==0 else 1)*(9+i*4))
			silk(g,from+y,first+y*0.91,last+y*0.65,to+y*0.76,Color(COLD,k*0.88),1.25,tail+i*0.045,head-i*0.087)
	for j in 10:
		var t=(u-0.1-j*0.014)*1.47
		if t<=0 or t>=1:continue
		var p=Vector2(lerpf(17+up*58,r*0.97,t),21+j%3*4-11*t)
		spark(g,p,Vector2(15+j%4*4,0),0.77,Color(COLD,0.86*sin(PI*t)))

# Temper the blade edge along its actual curve. The sheath end remains blue
# even while the blade itself passes behind the operator.
static func blade(g,t,front):
	if not front:
		brush(g,Vector2(-150,0),Vector2(-111,-4),Vector2(-47,-1),Vector2(-3,0),14,ICE,0.78)
		glint(g,Vector2(-138,0),0,15,0.74,COLD)
		return
	var a=Vector2(86,1)
	var b=Vector2(166,-1)
	var c=Vector2(225,6)
	var d=Vector2(266,-27)
	brush(g,a,b,c,d,26,BLOOD,0.88)
	brush(g,a,b,c,d,9,FIRE,1.0)
	var tip=a.bezier_interpolate(b,c,d,0.78+0.15*sin(t*3.7))
	g.glow(tip,48,HOT,0.65)
	glint(g,tip,-0.32,18,0.88)

# The horizontal component of the projected pole shortens as the blade
# turns into the depth of the scene. Its curved tip sits 27 source pixels
# above the shaft, so include that offset when solving for the angle.
static func pose(pitch,t,rest,hand,stance,reach,scale):
	if stance>=0:
		var lift=smoothstep(0,0.35,t)*(1.0-smoothstep(0.48,1,t))
		var cast=[0.97,-0.44,0.72][stance]
		return Vector2(rest+cast*lift,1.0-0.14*lift)
	var path=arc(reach,sin(pitch))
	var q=progress(t)
	var tip=path[0].bezier_interpolate(path[1],path[2],path[3],q).rotated(pitch)
	var delta=tip-hand
	var loft=27.0*scale
	var projected=sqrt(maxf(1,delta.length_squared()-loft*loft))
	var swing=delta.angle()+atan2(loft,projected)
	var horizontal=clampf(projected/(265.0*scale),0.39,1.27)
	var contact=smoothstep(0,0.095,t)*(1.0-smoothstep(0.70,1.0,t))
	var angle=lerp_angle(rest,swing,contact)
	return Vector2(angle,lerpf(1.0,horizontal,contact))

# Each hit owns its own short-lived leaves. Positions are analytic rather
# than random per draw so pausing, frame pacing and replays stay stable.
static func scatter(g,p,u,seed,face,count,reach,wind):
	if u<=0 or u>=1:return
	for j in count:
		var life=(u-j*0.013)/(1.0-0.051*(j%4))
		if life<=0 or life>=1:continue
		var q=1.0-pow(1-life,2.85)
		var angle=seed+2.4*j
		var v=Vector2.from_angle(angle)*Vector2(1.0,0.89)
		var drift=wind*(q*reach*0.4)
		var pos=p+v*(reach*(0.51+0.157*(j%4))*q)+drift
		pos.y+=34*life*life-22*q
		pos.x+=5.4*sin(6.2*life+angle)*q
		var fade=smoothstep(0,0.08,life)*(1-smoothstep(0.58,1.0,life))
		var size=11+(j*7%5)*2.0
		leaf(g,pos,size,angle+face*(1.9+j%3)*life,angle*2+life*4,fade,0.14*(j%4))

static func cut_mark(g,p,angle,length,u,cold):
	var k=1.0-smoothstep(0.24,1.0,u)
	if u<0 or k<0.01:return
	var v=Vector2.from_angle(angle)
	var r=length*(0.51+0.55*smoothstep(0,0.25,u))
	var bright=k*(1-smoothstep(0.25,0.76,u))
	g.glow(p,r, COLD if cold else HOT,0.74*k)
	brush(g,p-v*r,p-v*6,p+v*r*0.39,p+v*r,5+13*bright,ICE if cold else FIRE,k)
	glint(g,p,v.angle(),14+10*bright,bright,PEARL if cold else GOLD)
	for j in 8:
		var d=Vector2.from_angle(angle+2.40*j)
		var start=p+d*(7+(8+3*(j%4))*u)
		spark(g,start,d*(3+3*(j%3)),0.8+j%2*0.8,Color(PEARL if cold else LIGHT,k*0.91))

static func hit(g,f,u):
	var p=f.p+Vector2.UP*7
	var age=u*f.life
	var side=f.face
	var verdict=f.kind=="east_verdict"
	var seed=f.p.x*0.013+f.p.y*0.051
	var mark_angle=-0.68 if side>0 else -2.46
	var wind=Vector2.from_angle(f.angle)
	if verdict:
		p=f.foe.p+Vector2.UP*7
		# First a diagonal flash, then an ember-shaped seal drops down the
		# vertical seam. A finishing strike sends a larger spray of embers.
		cut_mark(g,p,mark_angle,42,(age-0.052)/0.24,false)
		var fall=smoothstep(0.13,0.44,age)
		var k=smoothstep(0.075,0.185,age)*(1-smoothstep(0.44,0.56,age))
		var q=p+Vector2(0,-56+59*fall)
		if k>0:
			var stem=Vector2(0,12-4*fall)
			var wing=Vector2(3.2,0)
			g.glow(q,19,HOT,k*0.56)
			g.draw_colored_polygon(PackedVector2Array([q-stem,q-wing,q+stem,q+wing]),Color("220d22",k))
			g.draw_polyline(PackedVector2Array([q-stem,q-wing,q+stem,q+wing,q-stem]),Color(RUST,k),1.4,true)
			silk(g,q-stem*3,q-stem*1.9,q-stem*1.6,q-stem,Color(GOLD,k),1.2)
			silk(g,q+stem,q+stem*1.6,p,p+Vector2.DOWN*24,Color(WINE,k),1.3)
		cut_mark(g,p,PI/2,61 if f.finish else 43,(age-0.398)/0.28,false)
		scatter(g,p,(age-0.39)/0.49,seed,side,8 if f.finish else 5,f.size,wind)
		return
	var elapsed=age-(0.055 if f.boost else 0.022)
	cut_mark(g,p,mark_angle,40,elapsed/0.23,f.boost)
	if f.second:cut_mark(g,p,-mark_angle,45,(age-0.155)/0.21,true)
	scatter(g,p,(elapsed-0.03)/0.53,seed,side,7 if f.boost else 4,f.size,wind)

# Let only the echoes cross behind the operator. Blades, impacts and drifting
# leaves are drawn on top of the terrain or their victims at separate times.
static func exorcism(g,f,u):
	var center=f.p
	var light=smoothstep(0.018,0.15,u)*(1.0-smoothstep(0.24,0.64,u))
	var length=f.size*smoothstep(0.06,0.29,u)
	var run=smoothstep(0.075,0.6,u)
	g.glow(center+Vector2.UP*9,94,COLD,light*0.67)
	g.glow(center,43,PEARL,light*0.73)
	# A pair of folded silhouettes split from a white flash at the hilt.
	for side in [-1,1]:
		for j in [2,1,0]:
			var pos=clampf(u-0.047*j,0,1)
			var x=35+smoothstep(0.06,0.43,pos)*f.size*0.69
			var alpha=smoothstep(0.032,0.145,pos)*(1.0-smoothstep(0.26,0.57,pos))*(1-j*0.39)
			if alpha<0.008:continue
			var p=center+Vector2(side*x,-28+8*run+j*1.3)
			var shade=Color(1.0,1.0,1.0,alpha) if j==0 else Color(0.27,0.84,1.0,alpha)
			g.glow(p,52,COLD,alpha*0.41)
			g.draw_set_transform(p,0,Vector2(side,1))
			g.draw_texture_rect(ECHO,Rect2(-82,-43,113,84),false,shade)
			g.draw_set_transform(Vector2.ZERO)
	if length>5:
		for j in 4:
			var side=PI*j/2
			var k=smoothstep(0.06,0.2,u)*(1.0-smoothstep(0.32,0.72,u))
			var mid=Vector2(length*0.68,0)
			g.draw_set_transform(center,side)
			var c=Vector2(length,0)
			var tail=0.9*smoothstep(0.285,0.67,u)
			brush(g,Vector2.ZERO,Vector2(38,1),mid,c,6.8,ICE,k*0.88,tail)
			silk(g,Vector2(0,-3),Vector2(56,-6),mid+Vector2(0,-2),c,Color(PEARL,k),1.28,tail)
			silk(g,Vector2(8,10),Vector2(70,7),mid+Vector2(0,5),c-Vector2(10,0),Color(COLD,k),1.28,tail)
			glint(g,c,0,10,k*0.78,COLD)
			g.draw_set_transform(Vector2.ZERO)
	if light>0.02:
		for side in [-1,1]:
			var x=length*side
			var foot=center+Vector2(0,7)
			var edge=center+Vector2(x,2)
			brush(g,edge,edge-Vector2(4,18),foot+Vector2(side*35,20),foot,5.0,ICE,0.82*light)
			silk(g,edge+Vector2(0,-8),edge+Vector2(-x*0.2,1),foot+Vector2(side*35,13),foot,Color(PEARL,0.97*light),1)
	# Cyan paper seals, then tiny embers carried outwards in the wake.
	for j in 16:
		var v=Vector2.from_angle(2.4*j+f.angle)
		var q=clampf(u-0.008*(j%5),0,1)
		var distance=21+13*(j%3)+f.size*0.57*smoothstep(0.09,0.7,q)
		var p=center+v*Vector2(1,0.52)*distance+Vector2.UP*(u*28)
		var alpha=smoothstep(0,0.14,q)*(1-smoothstep(0.32,0.8,q))
		if alpha<=0.011:continue
		if j%2==0 and q>0.24:
			leaf(g,p,13.0,3*j+3*q,j+4*q,alpha,0.37)
		else:
			var size=(2+j%3)*(1-q)
			g.glow(p,11,COLD,alpha*0.81)
			if j%3==0:g.diamond(p,size+2,Color(COLD,alpha*0.89),false)
			g.diamond(p,size,Color(PEARL,alpha),true)
			spark(g,p,v*16.0,1.1,Color(COLD,alpha*0.65))

# The rim is split at the feet. Its far half, banners and motes are under
# the sprite. Only the near edge and low leaves pass in front of the boots.
static func field(g):
	if g.buffs[0]<=0 and g.buffs[2]<=0:return
	var t=g.run_time if g.smooth_camera else 0.0
	if g.buffs[2]>0:autumn(g,t,false)
	if g.buffs[0]>0:prayer(g,t,false)

static func overlay(g):
	var t=g.run_time if g.smooth_camera else 0.0
	if g.buffs[2]>0:autumn(g,t,true)
	if g.buffs[0]>0:prayer(g,t,true)

static func autumn(g,t,front):
	var p=g.player+Vector2(0,8)
	var k=smoothstep(0.0,0.36,g.buffs[2])
	var beat=sin(t*3.85)
	var radius=55+beat*1.36
	var s=1 if front else -1
	if not front:
		g.glow(p,78,WINE,0.48*k)
		g.glow(p+Vector2.UP*15,57,IRIS,0.39*k)
		# Vertical ribbons peak on either side of the shoulders.
		for i in 8:
			var rise=fposmod(t*0.59+i*0.618,1)
			var side=1 if i%2 else -1
			var at=p+Vector2(side*(26+i%3*8),i%4*2)
			var h=31+34*rise
			var alpha=sin(PI*rise)*k
			var tip=at+Vector2(side*(4+8*sin(t*2+i)),-h)
			brush(g,at,at+Vector2(side*11,-18),tip-Vector2(side*11,-19),tip,8+2*beat,AURA,0.69*alpha)
			g.glow(tip,11,IRIS,0.32*alpha)
			spark(g,tip,Vector2(0,-4),1.2,Color(PEARL,alpha))
	var a=p+Vector2(-radius,0)
	var b=p+Vector2(-radius*1.04,23*s)
	var c=p+Vector2(radius*1.03,24*s)
	var d=p+Vector2(radius,-1)
	var cutoff=0.23+0.18*beat
	brush(g,a,b,c,d,9+beat*2,AURA,k*0.8,0.0,1.10-cutoff,0.0)
	brush(g,a,b-Vector2(0,3*s),c-Vector2(0,3*s),d,6,BLOOD,k,cutoff,1.0,0.16)
	silk(g,a,b+Vector2(0,3*s),c,d,Color("ff9399",k*0.67),1,0.13,0.82)
	if front:
		for j in [-1,1]:
			var side=p+Vector2(j*50,-12+4*sin(t*4.5+j))
			var end=p+Vector2(-j*27,6)
			var high=side+Vector2(j*13,19)
			var low=end+Vector2(j*6,23+5*sin(t*4+j))
			brush(g,side,high,low,end,13,AURA,0.63*k,0.01,0.85-j*beat*0.13,-0.27)
			silk(g,side,high+Vector2(j*3,6),low,end,Color(RUST,k*0.71),1.1,0.15,0.74)
	# Different amplitudes keep the leaves from moving as a single rigid halo.
	for j in 21:
		var angle=2.4*j+t*(0.51+0.11*sin(j*2.3))
		if (sin(angle)>0)!=front:continue
		var h=sin(angle*3+t*3.4+j)
		var z=Vector2.from_angle(angle)*Vector2(48+j%4*2,16+j%3)
		var drift=Vector2(3.5*cos(t*2.6+j),-4.0+4.0*h)
		if j%5==0:drift.y-=13.0+12.0*sin(2.3*t+j)
		var point=p+z+drift
		leaf(g,point,13+2*(j%4),angle+0.65*h+j,0.65*h+j,k*0.95,0.28*(j%3))
		if j%3==0:g.glow(point,10,GOLD,0.31*k)
	if front:
		for j in 9:
			var rise=fposmod(j*0.741+t*0.77,1.0)
			var sign_x=1 if j%2 else -1
			var at=p+Vector2(sign_x*(21+3*j+5*sin(rise*4)),15-50*rise)
			spark(g,at,Vector2(1,-2),0.93,Color(LIGHT,k*sin(rise*PI)))

static func prayer(g,t,front):
	var p=g.player+Vector2(0,5)
	var k=smoothstep(0,0.48,g.buffs[0])
	if g.buffs[2]>0:k*=0.61
	var beat=0.5+0.5*cos(t*2.9)
	var y=1 if front else -1
	var r=46 if g.buffs[2]<=0 else 64
	var a=p+Vector2(-r,-2)
	var b=p+Vector2(-r,25*y)
	var c=p+Vector2(r,25*y)
	var d=p+Vector2(r,-2)
	brush(g,a,b,c,d,5.5,ICE,0.61*k,-0.01,1.0)
	if not front:
		g.glow(p,70,COLD,k*0.23)
		for i in 7:
			var q=fposmod(i*0.571+t*0.64,1)
			var pole=p+Vector2((1 if i%2 else -1)*(24+i*3),5)
			var dy=37+26*q
			var shine=sin(q*PI)*k
			brush(g,pole,pole-Vector2(1,dy*0.4),pole-Vector2(0,dy*0.65),pole-Vector2(0,dy),3.3,ICE,0.59*shine)
			g.diamond(pole-Vector2(0,dy*0.85),2.4,Color(PEARL,0.79*shine),true)
	# A quiet rosary replaces the free-floating buff pointers.
	for side in [-1,1]:
		var center=p+Vector2((r-7)*side,1-5*beat)
		var top=center+Vector2(side*(3-6*beat),-24-4*beat)
		if not front:
			silk(g,p+Vector2(0,7),p+Vector2(28*side,18),center+Vector2(0,-2),top,Color(GOLD,0.83*k))
			for j in 5:
				var u=0.12+j*0.18
				var bead=center.lerp(top,u)+Vector2(side*sin(PI*u)*3,0)
				g.draw_circle(bead,2.75,Color("592139",k),true,-1,true)
				g.draw_circle(bead+Vector2(0,-0.3),2.1,Color(GOLD,k),true,-1,true)
				g.draw_circle(bead-Vector2.ONE*0.67,0.87,Color(LIGHT,k))
			glint(g,top,PI/2,7.5+beat*1.75,k,GOLD)
			continue
		var angle=fposmod(t*0.92+(0.5 if side==1 else 0.0),1.0)
		var v=a.bezier_interpolate(b,c,d,angle)
		g.glow(v,14,GOLD,k)
		g.diamond(v,3,Color(LIGHT,k),true)

static func rally(g,f,u):
	var p=f.p
	var hot=f.boost
	var k=smoothstep(0,0.09,u)*(1.0-smoothstep(0.32,1,u))
	var open=1.0-pow(1-u,3.6)
	var r=f.size*open
	g.glow(p,105,HOT if hot else COLD,0.52*k)
	for side in [-1,1]:
		var offset=Vector2(r*0.96*side,0)
		var start=p+Vector2(-r*side,0)
		var end=p+offset
		var arch=Vector2(0,0.51*side*r)
		brush(g,start,start+arch,end+arch,end,11,BLOOD if hot else ICE,k*0.94)
		var crest=end+Vector2(5*side,-90*open)
		brush(g,p+Vector2(-31*side,7),p+Vector2(41*side,36),end+Vector2(12*side,16),crest,14,AURA if hot else FIRE,k*0.85,0.75*smoothstep(0.36,1.0,u),open)
		silk(g,p+Vector2(-36*side,8),p+Vector2(28*side,47),end+Vector2(26*side,3),crest,Color(LIGHT,k*0.95),1.2,0.7*u,open)
		for i in 5:
			var rise=clampf((u-i*0.041)*1.34,0,1)
			var v=p+Vector2(side*(19+i*7),11-rise*(85+7*(i%3)))
			var alpha=sin(PI*rise)*k
			if hot:leaf(g,v,16,0.9*i+side*rise*4,i+u,alpha,0.44)
			else:
				var axis=Vector2(0,-16-36*(1.0-rise))
				brush(g,v-axis,v-axis*0.8,v-axis*0.35,v,5.6,ICE,alpha)
				glint(g,v,PI*0.5,10,alpha,GOLD)
		glint(g,p+Vector2(46*side,-8*open),0,28,k*(1.0-u),LIGHT if hot else PEARL)
