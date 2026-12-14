extends RefCounted

const Motion=preload("res://scripts/motion.gd")
const FX=preload("res://scripts/pixel_fx.gd")
const DWDB=preload("res://art/pixel/equipment/dwdb_221e.svg")
const SWORD=preload("res://art/pixel/equipment/chixiao.svg")
const BEACON=preload("res://art/pixel/equipment/beacon.svg")
const ICE_WHITE=Color("b9edff")
const CHARTREUSE=Color("bdff57")
const SCARLET=Color("ff103d")

static func dwdb(g,center,s,charge,time):
	# The frame stays upright. Only the two red glints move around its edges.
	var size=DWDB.get_width()*s
	var r=size*0.47
	center=center.round()
	var arms=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	for arm in arms:
		var corner=center+arm*r
		g.glow(corner,s*(12+charge*7),SCARLET,0.32+charge*0.38)
	FX.stamp(g,DWDB,center,Vector2.ONE*size)
	var loop=fposmod(time*1.65,4.0)
	var phase=loop-floorf(loop)
	var edge=arms[int(loop)].lerp(arms[(int(loop)+1)%4],phase)
	for side in [-1,1]:
		var p=(center+side*edge*r).round()
		g.glow(p,s*7,SCARLET,0.58)
		g.rect(p.x-s,p.y-s,s*2,s*2,Color("ff9e91"))
	if charge>0.05:
		g.diamond(center,r+(2+6*charge)*s,Color(SCARLET,charge*0.85))

static func sword(g,grip,angle,face,s,charge,time):
	# Keep the wrap centred in the palm and mirror details when facing left.
	g.draw_set_transform(grip.round(),angle,Vector2(s,face*s))
	g.draw_texture_rect(SWORD,Rect2(-11,-11,100,23),false)
	g.draw_set_transform(Vector2.ZERO)
	var dir=Vector2.from_angle(angle)
	var gem=grip+dir*12*s
	g.glow(gem,9*s,Color("ff541b"),0.26+charge*0.44)
	var shine=fposmod(time*0.56,1.0)
	if shine<0.28:
		var tip=grip+dir*s*(26+51*shine/0.28)+Vector2(-dir.y,dir.x)*face*2*s
		FX.spark(g,tip,(2+3*sin(shine*PI/0.28))*s,Color(Color.WHITE,0.88))
	# A short red ribbon hangs in world space, even on the mirrored sprite.
	var knot=grip-dir*9*s
	var p=knot
	for i in 5:
		var q=knot+Vector2(-face*(1.5*i+sin(time*5-i*0.7)*i*0.85),2.2*(i+1))*s
		g.draw_line(p,q,Color("420d28"),3.5*s)
		g.draw_line(p,q,Color("ff263c") if i<3 else Color("bc1234"),1.7*s)
		p=q
	g.diamond(knot,2*s,Color("ffe395"),true)

static func beacon(g,center,s,charge,time):
	var frame=floori(time*4.0)%6
	var tilt=sin(time*2.8)*0.11
	var size=Vector2(27,57)*s
	g.glow(center,34*s,CHARTREUSE,0.23+charge*0.29)
	g.draw_set_transform(center.round(),tilt)
	g.draw_texture_rect_region(BEACON,Rect2(-size/2,size),Rect2(frame*27,0,27,57))
	g.draw_set_transform(Vector2.ZERO)
	var normal=Vector2.UP.rotated(tilt)
	var top=center+normal*23*s
	g.glow(top,12*s,CHARTREUSE,0.38+charge*0.31)
	for i in 3:
		var t=fposmod(time*0.75+i/3.0,1)
		var p=center+Vector2(14*sin(time*3+i*2.1),24-49*t)*s
		g.diamond(p,1.75*s,Color(CHARTREUSE,sin(t*PI)),true)
	if charge>0.2:FX.spark(g,top,s*5,Color(CHARTREUSE,charge))

static func sword_grip(phase,face,wobble=0.0):
	var rest=Vector2(15*face,-5-wobble)
	var grip=Vector2(12,-10).lerp(Vector2(23,-14),smoothstep(0,0.21,phase))
	grip=grip.lerp(Vector2(13,1),smoothstep(0.51,0.7,phase))
	grip.x*=face
	return grip.lerp(rest,smoothstep(0.8,1,phase))

static func in_battle(g,direction,face,wobble):
	var m=g.motion
	var pulse=clampf(m.extension()/12.0,0,1)
	var t=g.clock
	if g.selected==1:
		var angle=direction.angle()+m.blade_angle()*face
		sword(g,g.player+sword_grip(m.phase,face,wobble),angle,face,0.85,pulse,t)
	else:
		var center=g.player+Vector2(33*face,-14+direction.y*15+sin(t*4)*2.5)+direction*m.extension()
		if g.selected==0:dwdb(g,center,0.96,pulse,t)
		else:beacon(g,center,0.85,pulse,t)

static func in_cabin(g,id,pos,face,zoom,bob):
	var t=g.clock if g.smooth_camera else 0.0
	var origin=pos-Vector2(0,bob*zoom)
	match id:
		0:dwdb(g,origin+Vector2(46*face,-30)*zoom,0.89*zoom,0,t)
		1:sword(g,origin+Vector2(24*face,-27)*zoom,0.49 if face>0 else PI-0.49,face,0.75*zoom,0,t)
		2:beacon(g,origin+Vector2(46*face,-31+sin(t*3)*1.5)*zoom,0.84*zoom,0,t)

# A closed, tapered strip. The thinner outer edge and short inner trails are
# separate silhouettes so there is never a flat circular ring at full extension.
static func crescent(g,origin,angle,side,half_arc,start,end,radius,width,color):
	if end-start<0.006 or width<0.08:return
	var outer=PackedVector2Array()
	var inner=PackedVector2Array()
	var count=maxi(6,ceili((end-start)*52))
	for i in count+1:
		var t=float(i)/count
		var a=angle+side*half_arc*(lerpf(start,end,t)*2.0-1.0)
		var dir=Vector2.from_angle(a)
		var thick=width*pow(maxf(0,sin(t*PI)),0.72)*(0.52+0.66*t)
		var rim=radius-7.0*pow(1.0-t,2.0)
		outer.append(origin+dir*rim)
		if i!=0 and i!=count:inner.append(origin+dir*(rim-thick))
	inner.reverse()
	outer.append_array(inner)
	g.draw_colored_polygon(outer,color)

static func white_slash(g,e,k):
	var phase=1.0-k
	var half_arc=g.BASIC_HALF_ANGLE
	var lead=clampf(1.0+(Motion.swing_angle(phase)-0.90)/(2*half_arc),0.0,1.0)
	var tail=smoothstep(0.36,0.95,phase)
	var intensity=smoothstep(0.0,0.12,phase)*(1.0-smoothstep(0.47,0.96,phase))
	if intensity<0.005 or lead<=tail:return
	var span=lead-tail
	var radius=0.85*(SWORD.get_width()-11)
	var side=e.side
	var base=g.player+sword_grip(phase,side)
	var rotation=e.angle+side*(0.90-half_arc)
	var w=7.0+13.0*span
	crescent(g,base,rotation,side,half_arc,tail,lead,radius+2,w+5,Color("243951",intensity*0.68))
	crescent(g,base,rotation,side,half_arc,tail,lead,radius,w,Color(ICE_WHITE,intensity*0.70))
	crescent(g,base,rotation,side,half_arc,tail,lead,radius,w*0.74,Color(Color.WHITE,intensity))
	crescent(g,base,rotation,side,half_arc,tail+span*0.13,lead-span*0.18,radius-20,4,Color(Color.WHITE,intensity*0.92))
	crescent(g,base,rotation,side,half_arc,tail,lead-span*0.12,radius+6,2.5,Color(Color.WHITE,intensity*0.88))
	var front_angle=rotation+side*half_arc*(lead*2-1)
	var tip=base+Vector2.from_angle(front_angle)*radius
	g.glow(tip,24,ICE_WHITE,intensity*0.64)
	FX.spark(g,tip,9,Color(Color.WHITE,intensity))
	for j in 10:
		var f=fposmod(0.68*j+0.035,1.0)
		var t=lead-f
		if t<=0 or f<tail:continue
		var dir=Vector2.from_angle(rotation+side*half_arc*(f*2-1))
		var p=base+dir*(radius-23-j%3*7+34*t)
		var col=Color(Color.WHITE,intensity*(1.0-t*0.66))
		if j%4==0:FX.spark(g,p,5,col)
		else:g.draw_line(p,p+dir*(3+(j%3)*2),col,2)
