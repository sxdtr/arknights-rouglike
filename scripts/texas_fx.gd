extends RefCounted

const Kit=preload("res://scripts/texas.gd")
const FX=preload("res://scripts/pixel_fx.gd")
const Motion=preload("res://scripts/motion.gd")
const BLADES=[
	preload("res://art/pixel/equipment/dark_chocolate.svg"),
	preload("res://art/pixel/equipment/blueberry.svg")
]
const COLORS=[Kit.RED_EDGE,Kit.BLUE_EDGE]
const LIGHTS=[Color("ffad83"),Color("92edff")]
const INK=Color("090a1b")

# Palm coordinates about the planted foot in the eight atlas poses.
const PALMS=[
	[Vector2(17,-122),Vector2(44,-148)],
	[Vector2(-39,-124),Vector2(66,-134)],
	[Vector2(35,-134),Vector2(47,-145)],
	[Vector2(-24,-116),Vector2(62,-124)],
	[Vector2(-54,-118),Vector2(70,-118)],
	[Vector2(-94,-171),Vector2(58,-137)],
	[Vector2(117,-170),Vector2(56,-125)],
	[Vector2(99,-78),Vector2(73,-105)]
]

static func blade(g,hand,at,angle,size,mod=Color.WHITE):
	g.draw_set_transform(at.round(),angle,Vector2.ONE*size)
	g.draw_texture_rect(BLADES[hand],Rect2(-11,-12,96,25),false,mod)
	g.draw_set_transform(Vector2.ZERO)

static func palm(feet,frame,index,face,height):
	return feet+PALMS[frame][index]*Vector2(face,1)*(height/398.0)

static func rest(g,feet,frame,face,height,scale_px,time):
	var sway=sin(time*2.8)*0.028 if frame==Motion.IDLE else [0.17,-0.05,-0.12,0.03][frame]
	for i in 2:
		var at=palm(feet,frame,i,face,height)
		var sign_x=face*(1 if i==1 else -1)
		var tilt=0.53+sway if i==0 else 0.45-sway
		var angle=tilt if sign_x>0 else PI-tilt
		blade(g,i,at,angle,scale_px)
		var gem=at+Vector2.from_angle(angle)*14*scale_px
		g.glow(gem,12*scale_px,COLORS[i],0.4)
		var phase=fposmod(time*0.67+0.4*i,1.0)
		if phase<0.24:
			var spark=at+Vector2.from_angle(angle)*(28+phase*203)*scale_px
			FX.spark(g,spark,(2+4*sin(phase/0.24*PI))*scale_px,Color(LIGHTS[i],0.95))

static func held(g,direction,face,wobble):
	var m=g.motion
	var feet=g.player+Vector2.DOWN*(19.0-wobble)
	if m.phase>=1.0:
		rest(g,feet,m.frame(),face,84.0,0.63,g.clock)
		return
	var frame=m.frame()
	var p=m.phase
	var act=g.texas.action
	var hand=g.texas.hand
	var at=palm(feet,frame,0,face,84.0)
	var other=palm(feet,frame,1,face,84.0)
	var angle=direction.angle()+face*Motion.swing_angle(p)*(1 if hand==0 else -1)
	var back=PI-0.42 if face>0 else 0.42
	if act=="storm":
		angle=direction.angle()+face*(smoothstep(0,0.92,p)*TAU-1.4)
		back=angle+PI
	elif act=="rain" or act=="silence":
		var lift=sin(PI*p)
		angle=-PI/2+face*(1.26-lift*1.52)
		back=-PI-angle
		if act=="silence":
			angle+=PI
			back+=PI
	blade(g,1-hand,other,back,0.65)
	blade(g,hand,at,angle,0.78)
	if act!="slash":FX.spark(g,at+Vector2.from_angle(angle)*64,7,Color(Color.WHITE,sin(PI*p)))

# A strip with per-vertex colour keeps the long curves smooth and both ends sharp.
# Widen the near edge and let the two blades weave across each other in the storm.
static func ribbon(g,center,start,arc,radius,thick,tail,tip,alpha,weave=0.0):
	if alpha<0.008 or absf(arc)<0.012:return
	var pts=PackedVector2Array()
	var colors=PackedColorArray()
	var count=maxi(12,ceili(absf(arc)*17))
	for edge in [1,-1]:
		for j in count+1:
			var t=float(j if edge==1 else count-j)/count
			var a=start+t*arc
			var span=pow(maxf(0.0,sin(t*PI)),0.70)
			var r=radius+weave*sin(2*a+0.4)-5*pow(1.0-t,2)
			var width=0.20+thick*span*(0.45+t*0.8)
			pts.append(center+Vector2.from_angle(a)*(r+edge*width*0.5))
			var col=tail.lerp(tip,smoothstep(0.02,0.94,t))
			colors.append(Color(col,alpha*(0.25+span*0.75)))
	g.draw_polygon(pts,colors)

static func swipe(g,e,k):
	var p=1.0-k
	var side=e.side*(1 if e.hand==0 else -1)
	var start=Motion.swing_angle(0)
	var stop=Motion.swing_angle(p)
	var a=e.angle+side*lerpf(start,stop,smoothstep(0.34,0.99,p))
	var end=e.angle+side*stop
	var alpha=smoothstep(0.0,0.14,p)*(1.0-smoothstep(0.48,1.0,p))
	if alpha<=0:return
	var center=e.p+Vector2(13*e.side,-11)
	var gold=e.color==Kit.GOLD_EDGE
	var dark=Color("f88d0a") if gold else INK
	var light=Color.WHITE if gold else LIGHTS[e.hand]
	var r=e.size-13
	var arc=end-a
	ribbon(g,center,a,arc,r-4,34,dark,e.color,alpha*0.43)
	ribbon(g,center,a,arc,r,23,dark,e.color,alpha)
	ribbon(g,center,a,arc,r+3,14,e.color,light,alpha)
	ribbon(g,center,a,arc,r+6,3,light,Color.WHITE,alpha)
	ribbon(g,center,a+arc*0.12,arc*0.76,r+14,2,e.color,light,alpha*0.76)
	ribbon(g,center,a+arc*0.06,arc*0.81,r-19,4,dark,e.color,alpha)
	var tip=center+Vector2.from_angle(end)*r
	g.glow(tip,37,e.color,alpha*0.67)
	FX.spark(g,tip,10,Color(light,alpha))
	for i in 12:
		var t=(i+0.5)/12
		var v=Vector2.from_angle(a+arc*t)
		var d=center+v*(r-7+(14+i%4*7)*p)
		g.diamond(d.round(),2+i%3,Color(light if i%3==0 else e.color,alpha),true)

static func storm(g,e):
	var age=e.life-e.time
	var alpha=pow(e.time/e.life,1.3)
	var extent=deg_to_rad(350.0)*smoothstep(0,0.14,age)
	if extent<=0.001:return
	for i in 2:
		var side=e.side*(1 if i==0 else -1)
		var angle=e.angle+i*PI+side*0.09
		var arc=extent*side
		var bright=COLORS[i]
		var rim=LIGHTS[i]
		var weave=side*15.0
		var r=(e.size-20+i*4)*(0.65+0.35*smoothstep(0.0,0.15,age))
		# Offset the start of each slash by half a turn to show both edges.
		ribbon(g,e.p,angle,arc,r-3,43,INK,bright,alpha*0.40,weave)
		ribbon(g,e.p,angle,arc,r,30,INK,INK,alpha,weave)
		ribbon(g,e.p,angle,arc,r+3,22,INK,bright,alpha,weave)
		ribbon(g,e.p,angle,arc,r+8,8,bright,rim,alpha,weave)
		ribbon(g,e.p,angle,arc,r+15,3,bright,rim,alpha*0.84,weave)
		ribbon(g,e.p,angle+arc*0.18,arc*0.71,r-21,4,INK,bright,alpha,weave)
		for j in 30:
			var a=angle+side*j*0.206
			if absf(a-angle)>extent:break
			var dir=Vector2.from_angle(a)
			var dist=r+weave*sin(a*2.0+0.4)
			var spot=e.p+dir*(dist+18+fposmod(37*j,42)*minf(age*3,1))
			if j%5==0:
				g.glow(e.p+dir*dist,52,bright,0.44*alpha)
				FX.spark(g,spot,3+j%6,Color(rim,alpha))
			else:
				g.draw_line(spot.round(),(spot+dir.orthogonal()*side*(4+j%11)).round(),Color(bright,alpha),2)

static func drizzle(g,e):
	var k=e.time/e.life
	g.draw_arc(e.p,e.size*(1-k*k),0,TAU,56,Color(e.color,k),2*k)
	for i in 16:
		var p=e.p+Vector2.from_angle(i*2.4)*e.size*(0.38+(i%4)*0.17)
		p.y-=k*(60+i%5*12)
		g.draw_line(p,p+Vector2(4,-16),Color(Color.WHITE,k),2)
		FX.spark(g,p,4,Color(e.color,k))

static func status(g,e,top):
	var at=top+Vector2.RIGHT*(e.r+12)
	if e.silence>0:
		# Crossed-out voice mark.
		g.draw_circle(at,9,INK)
		g.draw_arc(at,7,0,TAU,16,Kit.GOLD_EDGE,2)
		g.draw_line(at+Vector2(-5,-5),at+Vector2(5,5),Kit.GOLD_EDGE,2)
		at.x+=21
	if e.arts_down>0:
		g.diamond(at,10,INK,true)
		for offset in [-3,1]:
			var v=at+Vector2.DOWN*offset
			g.draw_polyline(PackedVector2Array([v+Vector2(-4,0),v+Vector2(0,3),v+Vector2(4,0)]),LIGHTS[1],2)

static func falling_blade(g,spot,hand,age,scale_px):
	if age<0.0 or age>0.73:return
	var flight=clampf(age/0.18,0.0,1.0)
	var impact=age-0.18
	var fade=1.0-smoothstep(0.04,0.55,impact)
	var dir=Vector2.from_angle(PI*0.5+(0.13 if hand==0 else -0.13))
	var tip=spot-dir*(1.0-flight*flight)*153
	var hilt=tip-dir*(84*scale_px)
	var color=LIGHTS[hand]
	var alpha=smoothstep(0,0.07,age)*fade
	if flight<1.0:
		g.draw_line(tip,hilt-dir*45,Color(COLORS[hand],alpha*0.34),8*scale_px)
		g.draw_line(tip,hilt-dir*54,Color(color,alpha*0.86),2)
		g.glow(tip,25,color,alpha*0.46)
	else:
		var f=1.0-smoothstep(0,0.28,impact)
		g.glow(spot,37,COLORS[hand],f*0.80)
		if f>0.01:
			FX.spark(g,spot,13*f,Color(color,f))
			for j in 5:
				var offset=Vector2.from_angle(PI+0.27+j*0.64)*(6+21*(1.0-f))
				g.diamond((spot+offset).round(),2+f,Color(color,f),true)
			g.draw_set_transform(spot,0,Vector2(1,0.32))
			g.draw_arc(Vector2.ZERO,6+20*(1-f),0,TAU,24,Color(color,f),3)
			g.draw_set_transform(Vector2.ZERO)
	var mod=INK.lerp(Color.WHITE,fade)
	blade(g,hand,hilt,dir.angle(),scale_px,Color(mod,alpha))

static func rain(g,e):
	var age=e.life-e.time-(0.14 if e.wave==1 else 0.0)
	if age<0.0:return
	var count=15 if e.wave<2 else 12
	for j in count:
		# A sunflower pattern fills a disc while leaving the operator clear.
		var angle=j*2.4+e.wave*1.18
		var spot=e.p+Vector2.from_angle(angle)*e.size*sqrt((j+1.0)/(count+0.35))
		if not g.FIELD.has_point(spot):continue
		falling_blade(g,spot,(j+e.wave)%2,age-(j%5)*0.022,0.55+0.09*(j%4))
	for i in e.hits.size():
		var spot=e.hits[i]+Vector2(14 if e.wave%2==0 else -14,8)
		falling_blade(g,spot,(i+e.wave)%2,age-0.055,0.95)

static func field(g):
	if g.buffs[2]>0:
		var r=Kit.RAIN_RADIUS
		var strength=minf(1.0,g.buffs[2])*(0.35+0.17*cos(TAU*g.buffs[2]))
		g.draw_arc(g.player,r,0,TAU,128,Color(LIGHTS[1],strength),1.5)
		for i in 16:
			var a=TAU*i/16+g.clock*0.18
			var color=LIGHTS[i%2]
			g.draw_arc(g.player,r-5,a,a+0.16,9,Color(color,strength),2)
			g.diamond((g.player+Vector2.from_angle(a)*r).round(),4,Color(color,strength),true)
	if g.buffs[0]>0:
		for i in 9:
			var a=i*2.4+g.clock*0.7
			var p=g.player+Vector2(cos(a)*43,12+sin(a)*18)
			var k=fposmod(g.clock*1.45+i*0.77,1)
			p.y-=k*54
			FX.spark(g,p,3,Color(Kit.GOLD_EDGE,sin(PI*k)))
