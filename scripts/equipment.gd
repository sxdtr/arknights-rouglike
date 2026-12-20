extends RefCounted

const Motion=preload("res://scripts/motion.gd")
const LungmenFX=preload("res://scripts/lungmen_fx.gd")
const SuiGear=preload("res://scripts/sui_gear.gd")
const ExusiaiFX=preload("res://scripts/exusiai_fx.gd")
const TexasFX=preload("res://scripts/texas_fx.gd")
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

const KazimierzGear=preload("res://scripts/kazimierz/gear.gd")
const IberiaGear=preload("res://scripts/iberia/gear.gd")
const StudentGear=preload("res://scripts/students/gear.gd")
const UrsusGear=preload("res://scripts/ursus/gear.gd")
const EastGear=preload("res://scripts/higashi/gear.gd")
const SirGear=preload("res://scripts/siracusa/gear.gd")

static func in_battle(g,direction,face,wobble,beam=null):
	var m=g.motion
	var pulse=clampf(m.extension()/12.0,0,1)
	var t=g.clock
	if g.Sui.KAZIMIERZ.has(g.selected):
		return KazimierzGear.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,true)
	elif g.Sui.IBERIA.has(g.selected):
		return IberiaGear.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,true)
	elif g.Sui.STUDENTS.has(g.selected):
		return StudentGear.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,true)
	elif g.Sui.URSUS.has(g.selected):
		UrsusGear.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,true)
	elif g.Sui.HIGASHI.has(g.selected):
		EastGear.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,true)
	elif g.Sui.SIRACUSA.has(g.selected):
		var pose=m.RELEASE if beam!=null else m.frame()
		return SirGear.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),pose,face,84.0,true,beam)
	elif g.sui!=null:
		SuiGear.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,true)
	elif g.selected in [g.D.HOSHIGUMA,g.D.SWIRE,g.D.LIN]:
		LungmenFX.held(g,g.selected,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,true)
	elif g.selected==g.D.EXUSIAI:
		ExusiaiFX.held(g,g.player+Vector2.DOWN*(19-wobble),m.frame(),face,84.0,direction if m.phase<1.0 else Vector2.ZERO)
	elif g.selected==g.D.TEXAS:
		TexasFX.held(g,direction,face,wobble)
	elif g.selected==1:
		var angle=direction.angle()+m.blade_angle()*face
		sword(g,g.player+sword_grip(m.phase,face,wobble),angle,face,0.85,pulse,t)
	else:
		var center=g.player+Vector2(33*face,-14+direction.y*15+sin(t*4)*2.5)+direction*m.extension()
		if g.selected==0:dwdb(g,center,0.96,pulse,t)
		else:beacon(g,center,0.85,pulse,t)

static func in_cabin(g,id,pos,face,zoom,bob):
	var t=g.clock if g.smooth_camera else 0.0
	var origin=pos-Vector2(0,bob*zoom)
	if id>=g.D.TEXAS:
		var walking=g.state=="deck" and g.selected==id
		var frame=g.motion.frame() if walking else Motion.IDLE
		var height=123.0*0.91 if walking else (131.0 if g.state=="select" and id==g.selected else 123.0)
		if id==g.D.EXUSIAI:ExusiaiFX.held(g,origin,frame,face,height*zoom)
		elif id==g.D.TEXAS:TexasFX.rest(g,origin,frame,face,height*zoom,0.79*zoom,t)
		elif g.Sui.KAZIMIERZ.has(id):KazimierzGear.held(g,id,origin,frame,face,height*zoom,false)
		elif g.Sui.IBERIA.has(id):IberiaGear.held(g,id,origin,frame,face,height*zoom,false)
		elif g.Sui.STUDENTS.has(id):StudentGear.held(g,id,origin,frame,face,height*zoom,false)
		elif g.Sui.URSUS.has(id):UrsusGear.held(g,id,origin,frame,face,height*zoom,false)
		elif g.Sui.HIGASHI.has(id):EastGear.held(g,id,origin,frame,face,height*zoom,false)
		elif g.Sui.SIRACUSA.has(id):SirGear.held(g,id,origin,frame,face,height*zoom,false)
		elif id>=g.D.NIAN:SuiGear.held(g,id,origin,frame,face,height*zoom,false)
		else:LungmenFX.held(g,id,origin,frame,face,height*zoom)
		return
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

# A bright edge follows the same swing as Chixiao. Its outer trail can reach
# beyond the normal slash, and the small impact flash stays at the hit point.
static func sheath_slash(g,e,k):
	var phase=1.0-k
	var side=e.side
	var axis=Vector2.from_angle(e.angle)
	var gold=e.color
	var core=Color("fff9a0")
	var hit=e.hit-Vector2(0,13)
	var flash=1.0-smoothstep(0.32,0.96,phase)
	g.glow(hit,44,gold,0.37*flash)
	var flare=0.35+0.65*sin(PI*minf(phase*1.45,1.0))
	FX.spark(g,hit,roundf(16*flare),Color(core,flash))
	for j in 11:
		var ray=axis.rotated(side*(j*2.4+0.32))
		var p=hit+ray*((18+j%5*7)*sqrt(phase)+4)
		var size=(5+j%3*4)*k
		g.draw_line(p.round(),(p+ray*size).round(),Color(gold if j%2 else core,flash),2.0)
	var head=Motion.swing_angle(phase)
	var start=Motion.swing_angle(0.0)
	var half_arc=(Motion.swing_angle(1.0)-start)*0.5
	var rotation=e.angle+side*(start+half_arc)
	var lead=(head-start)/(2.0*half_arc)
	var tail=smoothstep(0.34,0.98,phase)
	var span=lead-tail
	if span<0.01:return
	var base=g.player+sword_grip(phase,side)
	var length=0.85*(SWORD.get_width()-11)
	var radius=length+8.0+8.0*span
	var wave=clampf(e.p.distance_to(e.hit)-8.0,radius+9.0,e.size)
	var alpha=smoothstep(0.0,0.13,phase)*(1.0-smoothstep(0.50,0.98,phase))
	var w=8+17*span
	# Amber wake, saturated yellow blade and a thin, hot cutting edge.
	crescent(g,base,rotation,side,half_arc,tail,lead,radius+3,w+13,Color("ff8c00",alpha*0.34))
	crescent(g,base,rotation,side,half_arc,tail,lead,radius+1,w+4,Color("ffaa09",alpha*0.82))
	crescent(g,base,rotation,side,half_arc,tail,lead,radius,w*0.90,Color(gold,alpha))
	crescent(g,base,rotation,side,half_arc,tail,lead,radius-1,w*0.32,Color(core,alpha))
	crescent(g,base,rotation,side,half_arc,tail+span*0.18,lead-span*0.06,radius-w-6,4,Color(gold,alpha))
	crescent(g,base,rotation,side,half_arc,tail,lead-span*0.23,radius+7,2.5,Color(gold,alpha*0.88))
	crescent(g,base,rotation,side,half_arc,tail+span*0.11,lead-span*0.09,wave,5,Color(gold,alpha*0.72))
	var blade_dir=Vector2.from_angle(e.angle+side*head)
	var tip=base+blade_dir*radius
	var edge=base+blade_dir*16
	g.draw_line(edge,tip,Color(gold,alpha*0.4),9,true)
	g.draw_line(edge,tip,Color(gold,alpha),4,true)
	g.draw_line(edge,tip,Color(core,alpha),1.5,true)
	g.glow(tip,32,gold,alpha*0.64)
	FX.spark(g,tip,10,Color(core,alpha))
	# Small stepped flecks peel off the crescent without consuming gameplay RNG.
	for j in 13:
		var u=(j+0.4)/13.0
		if u<tail or u>lead:continue
		var dir=Vector2.from_angle(rotation+side*half_arc*(u*2-1))
		var p=base+dir*(radius+6+(lead-u)*(18+j%5*6))
		var tint=Color(core if j%3==0 else gold,alpha*0.9)
		if j%4==0:FX.spark(g,p,4,tint)
		else:g.diamond(p.round(),2+j%2,tint,true)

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
