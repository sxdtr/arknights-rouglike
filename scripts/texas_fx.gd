extends RefCounted

const Kit=preload("res://scripts/texas.gd")
const FX=preload("res://scripts/pixel_fx.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const Motion=preload("res://scripts/motion.gd")

static func spark_b(b,p:Vector2,r:float,c:Color):
	if r<0.3 or c.a<=0.002:return
	var d=maxf(1.0,r*0.24)
	b.quad(p+Vector2(0,-r),p+Vector2(d,0),p+Vector2(0,r),p+Vector2(-d,0),c)
	b.quad(p+Vector2(-r,0),p+Vector2(0,-d),p+Vector2(r,0),p+Vector2(0,d),c)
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
		angle=sweep_angle(hand,smoothstep(0,Kit.STORM_SWEEP,p*m.duration))
		back=0.55 if hand==0 else PI-0.55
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
static func ribbon(g,center,start,arc,radius,thick,tail,tip,alpha):
	if alpha<0.008 or absf(arc)<0.012:return
	var pts=PackedVector2Array()
	var colors=PackedColorArray()
	var count=maxi(12,ceili(absf(arc)*17))
	for edge in [1,-1]:
		for j in count+1:
			var t=float(j if edge==1 else count-j)/count
			var a=start+t*arc
			var span=pow(maxf(0.0,sin(t*PI)),0.70)
			var r=radius-5*pow(1.0-t,2)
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
	var b=Batch.new()
	b.glow(tip,37,e.color,alpha*0.67)
	spark_b(b,tip,10,Color(light,alpha))
	for i in 12:
		var t=(i+0.5)/12
		var v=Vector2.from_angle(a+arc*t)
		var d=center+v*(r-7+(14+i%4*7)*p)
		b.diamond(d.round(),2+i%3,Color(light if i%3==0 else e.color,alpha))
	b.flush(g)

# Screen-space sweeps, independent of auto-aim. The two broad crescents
# overlap at their tips. Only the fine edge light spans the full 350°.
const STORM_START=[-142.0,19.0]
const STORM_END=[124.0,254.0]
const STORM_WIDTH=54.0
const STORM_ALPHA=0.90
const FADE_SPAN=0.52
const SEGMENTS=128
# Adjacent stops form crisp lit edges. All bands share one mesh so the
# colour layers cannot build back up to opaque over the floor.
const BANDS=[-0.12,-0.012,0.0,0.045,0.23,0.25,0.50,0.53,0.73,0.76,0.86,0.96,1.0,1.10]
const STORM_COLORS=[
	[Color("ff4f6400"),Color("ff465183"),Color("ff9b82"),Color("ff776c"),
	 Color("ff4658"),Color("d52248"),Color("ac1e47"),Color("6d1939"),
	 Color("410e29"),Color("180d24"),Color("100c1e"),Color("761c40bb"),
	 Color("fa325499"),Color("f3294b00")],
	[Color("52baff00"),Color("56afff83"),Color("91dcff"),Color("63bcff"),
	 Color("47a7f8"),Color("2877d4"),Color("1959ac"),Color("12366c"),
	 Color("0a244e"),Color("071128"),Color("070c1e"),Color("164b8cbb"),
	 Color("288aff99"),Color("288aff00")]
]

static var storm_indices=build_indices()

static func build_indices():
	# Reuse the topology across both blades. Two triangles per slice keep
	# opacity interpolation along the arc, including the tapered ends.
	var stride=BANDS.size()
	var indices=PackedInt32Array()
	for i in range(1,SEGMENTS+1):
		for j in range(1,stride):
			var k=i*stride+j
			indices.append_array(PackedInt32Array([k-stride-1,k-stride,k,k-stride-1,k,k-1]))
	return indices

static func sweep_angle(hand,t):
	return deg_to_rad(lerpf(STORM_START[hand],STORM_END[hand],t))

static func storm_opacity(age,t):
	# Both cuts run on local time. The hilt end fades first, then the tip.
	var duration=Kit.STORM_LIFE-Kit.STORM_DELAY
	var start=lerpf(Kit.STORM_SWEEP,duration-FADE_SPAN,t)
	return STORM_ALPHA*(1.0-smoothstep(start,start+FADE_SPAN,age))

static func storm(g,e):
	var elapsed=e.life-e.time
	# The red tip crosses in front at the bottom. The blue tip rises outside
	# it on the left, keeping both silhouettes visible as they fade.
	for hand in [1,0]:
		var age=elapsed-hand*Kit.STORM_DELAY
		if age<=0.00001 or age>=Kit.STORM_LIFE-Kit.STORM_DELAY:continue
		var progress=smoothstep(0.0,Kit.STORM_SWEEP,age)
		if progress<0.003:continue
		storm_blade(g,e,hand,progress,age)

static func storm_blade(g,e,hand,progress,age):
	var bright=STORM_COLORS[hand][4]
	var rim=STORM_COLORS[hand][2]
	var count=maxi(5,ceili(SEGMENTS*progress))
	var points=PackedVector2Array()
	var colors=PackedColorArray()
	var outline=PackedVector2Array()
	var lights=PackedColorArray()
	var edge=e.p
	var stride=BANDS.size()
	var b=Batch.new()
	for i in count+1:
		var t=progress*i/count
		var alpha=storm_opacity(age,t)
		var a=sweep_angle(hand,t)
		var v=Vector2.from_angle(a)
		# Concentric arcs with a smooth taper at both ends. Never bend
		# the radius back on itself to narrow the leading tip.
		var r=e.size-(14.0 if hand==0 else 6.0)
		edge=e.p+v*r
		var span=sin(PI*i/count)
		var width=STORM_WIDTH*span*sqrt(progress)
		for j in stride:
			var c=STORM_COLORS[hand][j]
			points.append(edge-v*width*BANDS[j])
			colors.append(Color(c,c.a*alpha))
		var dir=Vector2.from_angle(sweep_angle(hand,0)+deg_to_rad(350.0)*t)
		outline.append(e.p+dir*(e.size-4+3*sin(t*TAU)))
		lights.append(Color(bright,alpha*span*0.77))
		if i%8==2 and alpha>0.01:
			var offset=9.0+fposmod(37*i,39)*minf(age*2.6,1.0)
			var spot=e.p+v*minf(r+offset,e.size)
			if i%32==2:
				spark_b(b,spot,4+i%5,Color(rim,alpha))
			else:
				b.line(spot.round(),(spot+v.orthogonal()*(3+i%13)).round(),2,Color(bright,alpha*0.85))
	b.polyline_colors(outline,lights,2)
	var indices=storm_indices if count==SEGMENTS else storm_indices.slice(0,count*(stride-1)*6)
	RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(),indices,points,colors)
	var flash=STORM_ALPHA*(1.0-smoothstep(Kit.STORM_SWEEP-0.03,Kit.STORM_SWEEP+0.1,age))
	if flash>0:
		b.glow(edge,47,bright,flash)
		spark_b(b,edge,11*flash,Color(rim,flash))
	b.flush(g)

static func drizzle(g,e):
	var k=e.time/e.life
	var b=Batch.new()
	b.arc_ring(e.p,e.size*(1-k*k),0,TAU,2*k,Color(e.color,k),44)
	for i in 16:
		var p=e.p+Vector2.from_angle(i*2.4)*e.size*(0.38+(i%4)*0.17)
		p.y-=k*(60+i%5*12)
		b.line(p,p+Vector2(4,-16),2,Color(Color.WHITE,k))
		spark_b(b,p,4,Color(e.color,k))
	b.flush_polys(g)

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

static func falling_blade_b(b,blades:Array,spot,hand,age,scale_px):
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
		b.line(tip,hilt-dir*45,8*scale_px,Color(COLORS[hand],alpha*0.34))
		b.line(tip,hilt-dir*54,2,Color(color,alpha*0.86))
		b.glow(tip,25,color,alpha*0.46)
	else:
		var f=1.0-smoothstep(0,0.28,impact)
		b.glow(spot,37,COLORS[hand],f*0.80)
		if f>0.01:
			spark_b(b,spot,13*f,Color(color,f))
			for j in 5:
				var offset=Vector2.from_angle(PI+0.27+j*0.64)*(6+21*(1.0-f))
				b.diamond((spot+offset).round(),2+f,Color(color,f))
			b.arc_ring(spot,6+20*(1-f),0,TAU,3,Color(color,f),20,0.32)
	var mod=INK.lerp(Color.WHITE,fade)
	blades.append([hand,hilt,dir.angle(),scale_px,Color(mod,alpha)])

static func rain(g,e):
	var age=e.life-e.time-(0.14 if e.wave==1 else 0.0)
	if age<0.0:return
	var b=Batch.new()
	var blades=[]
	var count=15 if e.wave<2 else 12
	for j in count:
		# A sunflower pattern fills a disc while leaving the operator clear.
		var angle=j*2.4+e.wave*1.18
		var spot=e.p+Vector2.from_angle(angle)*e.size*sqrt((j+1.0)/(count+0.35))
		if not g.FIELD.has_point(spot):continue
		falling_blade_b(b,blades,spot,(j+e.wave)%2,age-(j%5)*0.022,0.55+0.09*(j%4))
	for i in e.hits.size():
		var offset=e.hits[i]-e.p+Vector2(14 if e.wave%2==0 else -14,8)
		var spot=e.p+offset.limit_length(e.size)
		falling_blade_b(b,blades,spot,(i+e.wave)%2,age-0.055,0.95)
	b.flush(g)
	if not blades.is_empty():
		for item in blades:
			g.draw_set_transform(item[1].round(),item[2],Vector2.ONE*item[3])
			g.draw_texture_rect(BLADES[item[0]],Rect2(-11,-12,96,25),false,item[4])
		g.draw_set_transform(Vector2.ZERO)

static func field(g):
	var b=null
	if g.buffs[2]>0:
		b=Batch.new()
		var r=Kit.RAIN_RADIUS
		var strength=minf(1.0,g.buffs[2])*(0.35+0.17*cos(TAU*g.buffs[2]))
		b.arc_ring(g.player,r,0,TAU,1.5,Color(LIGHTS[1],strength),72)
		for i in 16:
			var a=TAU*i/16+g.clock*0.18
			var color=LIGHTS[i%2]
			b.arc_ring(g.player,r-5,a,0.16,2,Color(color,strength),6)
			b.diamond((g.player+Vector2.from_angle(a)*r).round(),4,Color(color,strength))
	if g.buffs[0]>0:
		if b==null:b=Batch.new()
		for i in 9:
			var a=i*2.4+g.clock*0.7
			var p=g.player+Vector2(cos(a)*43,12+sin(a)*18)
			var k=fposmod(g.clock*1.45+i*0.77,1)
			p.y-=k*54
			spark_b(b,p,3,Color(Kit.GOLD_EDGE,sin(PI*k)))
	if b!=null:b.flush_polys(g)
