extends RefCounted

const D=preload("res://scripts/data.gd")
const Rig=preload("res://scripts/ursus/gear.gd")
const Mount=preload("res://scripts/students/gear.gd")
const Paint=preload("res://scripts/iberia/gear.gd")
const Glove=preload("res://art/pixel/equipment/kazimierz_glove.svg")
const Longsword=preload("res://art/pixel/equipment/mlynar.svg")
const Paper=preload("res://art/pixel/equipment/mlynar_paper.svg")
const Sheath=preload("res://art/pixel/equipment/mlynar_sheath.svg")
const Lance=preload("res://art/pixel/equipment/nearl.svg")
const Sun=preload("res://art/pixel/equipment/nearl_sun.svg")
const Plume=preload("res://art/pixel/equipment/nearl_pennon.svg")
const Inscription=preload("res://art/pixel/equipment/blemishine.svg")
const Shield=preload("res://art/pixel/equipment/blemishine_shield.svg")
const Rapier=preload("res://art/pixel/equipment/flametail.svg")
const Scabbard=preload("res://art/pixel/equipment/flametail_sheath.svg")
const Arbalest=preload("res://art/pixel/equipment/fartooth.svg")
const Quill=preload("res://art/pixel/equipment/fartooth_quill.svg")

# Contacts are measured independently in the eight source cels. The
# shield uses HAND, the sword uses OFF. The arbalest joins both grips.
const HAND=[
	[318,266,748,280,1212,264,1626,275,297,757,737,714,1246,683,1655,782],
	[322,273,747,276,1205,263,1630,276,315,754,746,715,1245,683,1652,769],
	[333,269,758,280,1221,269,1640,284,329,760,766,731,1252,680,1646,785],
	[322,278,749,294,1202,278,1631,295,315,769,747,739,1241,699,1649,782],
	[317,279,736,294,1212,266,1625,291,303,760,752,731,1237,692,1633,796]]
const OFF=[
	[211,310,671,302,1118,312,1606,279,198,767,658,729,1081,743,1558,753],
	[178,292,650,296,1053,287,1593,283,177,755,654,712,1077,723,1630,794],
	[177,293,674,295,1059,295,1609,283,179,764,660,715,1098,729,1628,775],
	[180,316,670,314,1070,316,1583,295,192,774,650,737,1095,745,1563,772],
	[176,308,648,312,1064,307,1574,292,180,765,626,733,1083,737,1610,788]]
const PINS=[Vector2(64,66),Vector2(127,78),Vector2(65,82),Vector2(74,67),Vector2(119,132)]
const GOLD=Color("ffcc65")
const PEARL=Color("fffbdc")
const STEEL=Color("b3e8f6")

static func grip(g,p,face,s,gilded=false):
	var color=Color(1.9,1.43,0.84) if gilded else Color.WHITE
	Paint.place(g,Glove,p,face,0,0.109*s,Vector2(40,39),color)

static func rest(g,id,feet,front,off,face,s,t,moving,swing):
	var q=Vector2(face,1)*s
	match id:
		D.MLYNAR:
			Paint.place(g,Sheath,feet+q*Vector2(3,-25),face,PI-0.37+swing,0.117*s,Vector2(23,26))
		D.NEARL:
			Paint.place(g,Plume,feet+q*Vector2(-7,-38),face,-0.12+swing,0.151*s,Vector2(130,46))
			var blade=feet+q*Vector2(-25,-45+1.7*sin(t*2.4))
			g.glow(blade,15*s,GOLD,0.46)
			Paint.place(g,Sun,blade,face,swing*0.5,0.087*s,Vector2(92,192))
			Paint.glint(g,blade,(2.4+sin(t*3))*s,PEARL)
		D.FLAMETAIL:
			Paint.place(g,Scabbard,off+q*Vector2(7,-5),face,PI-0.57+swing,0.119*s,Vector2(42,29))
		D.FARTOOTH:
			Paint.place(g,Quill,feet+q*Vector2(-12,-21),face,2.45+swing,0.106*s,Vector2(144,29))
			if moving:Paint.place(g,Quill,front,face,2.96+swing,0.118*s,Vector2(66,29))
	return front

static func shine(g,basis,a,b,s,t,color,lit):
	var u=0.5+0.48*sin(t*1.95)
	var p=basis*a
	var q=basis*b
	if lit:
		g.draw_line(p,q,Color(color,0.24),8*s,true)
		g.draw_line(p,q,Color(color,0.69),3.4*s,true)
		g.draw_line(p,q,PEARL,1.24*s,true)
		g.glow(q,10*s,color,0.52)
	Paint.glint(g,p.lerp(q,u),s*(1.5+sin(t*4.1)*0.61+int(lit)),color)

# Use a continuous tip angle while the hands change cel. Reach is
# measured from the palm, including when the actor looks to the left.
static func edge(phase,pitch,idle,reverse=false):
	var arc=lerpf(-1.18,1.08,smoothstep(0.07,0.59,phase))
	if reverse:arc=-arc
	return lerpf(pitch+arc,idle,smoothstep(0.64,1.0,phase))

static func knight(g,front,off,face,s,t,swing,phase,pitch,mode):
	var rest_angle=0.34+swing*0.4
	if mode==2:rest_angle=-0.91+swing
	elif mode==3:rest_angle=-0.53+swing
	var angle=edge(phase,pitch,rest_angle)
	if mode==2:
		angle=pitch+lerpf(-0.98,1.03,smoothstep(0.02,0.33,phase))-1.95*smoothstep(0.38,0.74,phase)
		angle=lerpf(angle,rest_angle,smoothstep(0.75,1,phase))
	if phase>=1.0 and mode==0:
		Paint.place(g,Paper,off,face,-0.19+swing,0.122*s,Vector2(139,106))
		grip(g,off,face,s,true)
	var m=Paint.place(g,Longsword,front,face,angle,0.144*s,PINS[0])
	grip(g,front,face,s)
	shine(g,m,Vector2(158,66),Vector2(471,66),s,t,GOLD,mode>0)
	return m*Vector2(471,66)

static func radiant(g,front,off,face,s,t,swing,phase,pitch,mode):
	var thrust=mode in [1,3]
	var angle=0.26+swing*0.4
	if thrust:
		angle=lerpf(pitch+0.22*(1.0-smoothstep(0.02,0.21,phase)),0.055+swing*0.37,smoothstep(0.56,1.0,phase))
	else:angle=edge(phase,pitch,angle,true)
	var m=Paint.place(g,Lance,front,face,angle,(0.153 if thrust else 0.132)*s,PINS[1])
	grip(g,front,face,s)
	var gem=m*Vector2(197,78)
	g.glow(gem,7*s,STEEL,0.51)
	shine(g,m,Vector2(270,78),Vector2(588,78),s,t,PEARL,mode>0)
	if mode==3:Paint.glint(g,m*Vector2(268,78),4*s,GOLD)
	return m*Vector2(588,78)

static func paladin(g,front,off,face,s,t,swing,phase,pitch,mode):
	var thrust=sin(phase*PI)
	var tilt=-0.20+swing*0.45-0.16*thrust
	var shield=Paint.place(g,Shield,front,face,tilt,0.133*s,Vector2(96,153))
	var hinge=shield*Vector2(114,132)
	g.glow(hinge,9*s,GOLD,0.24+0.34*int(mode>0))
	var angle=edge(phase,pitch,2.44+swing*0.46)
	var m=Paint.place(g,Inscription,off,face,angle,0.141*s,PINS[2])
	grip(g,off,face,s)
	shine(g,m,Vector2(175,82),Vector2(426,82),s,t,Color("ffd48c"),mode>0)
	return m*Vector2(426,82)

static func ribbons(g,p,face,s,t,thrust):
	var q=Vector2(face,1)*s
	for side in [-1,1]:
		var line=PackedVector2Array()
		for j in 13:
			var u=j/12.0
			var h=sin(3.9*u-t*5.5+side*0.58)*3.3*u
			line.append(p+Vector2(-u*(28+side*3+thrust*7),sin(u*2.7)*6.2+side*u*2.8+h)*q)
		var fabric=Color("5dc9dd" if side==1 else "d73024")
		g.draw_polyline(line,Color("322439"),1.97*s,true)
		g.draw_polyline(line,fabric,1.19*s,true)
		for k in [3,7,9,10,11]:
			var normal=line[k].direction_to(line[k+1]).orthogonal()*0.69*s
			g.draw_line(line[k]-normal,line[k]+normal,Color("fff2cf"),0.56*s,true)

static func vanguard(g,front,face,s,t,swing,phase,pitch,mode):
	var angle=edge(phase,pitch,0.29+0.45*swing,mode==3)
	var m=Mount.basis(front,face,angle,0.139*s,PINS[3])
	ribbons(g,m*Vector2(46,81),face,s,t,sin(phase*PI))
	Paint.place(g,Rapier,front,face,angle,0.139*s,PINS[3])
	grip(g,front,face,s)
	shine(g,m,Vector2(174,67),Vector2(496,67),s,t,Color("ff5838") if mode==3 else STEEL,mode>0)
	return m*Vector2(496,67)

static func archer(g,front,off,face,s,t,swing,phase,pitch,mode):
	# The winding drum is fixed to the receiver. String and bolt follow
	# a separate draw/release curve and meet at the same moving nock.
	var aim=lerpf(pitch,0.12+swing*0.52,smoothstep(0.60,1.0,phase))
	var anchor=off
	if phase<1.0:anchor+=Vector2.from_angle(aim)*Vector2(face,1)*s*2.1*sin(PI*phase)
	var m=Mount.basis(anchor,face,aim,0.144*s,PINS[4])
	var drawn=smoothstep(0.24,0.96,phase)+1.0-smoothstep(0.16,0.28,phase)
	var nock=Vector2(316-182*drawn,112)
	for y in [13,211]:
		g.draw_line(m*Vector2(327,y),m*nock,Color("171c2a"),1.87*s,true)
		g.draw_line(m*Vector2(327,y),m*nock,Color("fffbdf"),0.85*s,true)
	Paint.place(g,Arbalest,anchor,face,aim,0.144*s,PINS[4])
	if phase<0.23 or phase>0.62:
		var alpha=1.0 if phase<0.23 else smoothstep(0.62,0.8,phase)
		Paint.place(g,Quill,m*nock,face,aim,0.178*s,Vector2(12,29),Color(1,1,1,alpha))
	grip(g,anchor,face,s)
	if front.distance_to(anchor)>14*s:
		var rail=m*Vector2(414,123)
		var support=Geometry2D.get_closest_point_to_segment(front,anchor,rail)
		if support.distance_to(front)<9*s:grip(g,support.lerp(front,0.28),face,s)
	var lens=m*Vector2(263,47)
	Paint.glint(g,lens,s*(2.0+0.76*cos(t*2)),STEEL)
	if mode>0:
		var axis=(m*Vector2(552,112)-lens).normalized()
		g.draw_line(lens,lens+axis*28*s,Color(GOLD,0.7),s,true)
		shine(g,m,Vector2(330,111),Vector2(594,111),s,t,PEARL,mode==3)
	return m*Vector2(594,111)

static func held(g,id,feet,frame,face,height,combat,behind=false):
	var k=id-D.MLYNAR
	var t=g.run_time if combat else (g.clock if g.smooth_camera else 0.0)
	var moving=combat or (g.state=="deck" and g.selected==id)
	var p=feet.round() if combat else feet
	var front=Rig.anchor(g,id,p,frame,face,height,HAND[k],moving)
	var off=Rig.anchor(g,id,p,frame,face,height,OFF[k],moving)
	var s=height/84.0
	var phase=g.motion.phase if combat else 1.0
	var pitch=atan2(g.motion.direction.y,absf(g.motion.direction.x)) if combat else 0.0
	var swing=0.057*sin(t*2.2)+(0.16*sin(TAU*g.motion.stride) if moving and g.motion.moving else 0.0)
	var mode=g.sui.stance(g) if combat else 0
	if behind:return rest(g,id,p,front,off,face,s,t,moving,swing)
	match id:
		D.MLYNAR:return knight(g,front,off,face,s,t,swing,phase,pitch,mode)
		D.NEARL:return radiant(g,front,off,face,s,t,swing,phase,pitch,mode)
		D.BLEMISHINE:
			if combat and g.sui.primed:mode=1
			return paladin(g,front,off,face,s,t,swing,phase,pitch,mode)
		D.FLAMETAIL:
			if combat and g.buffs[2]>0:mode=3
			return vanguard(g,front,face,s,t,swing,phase,pitch,mode)
		D.FARTOOTH:return archer(g,front,off,face,s,t,swing,phase,pitch,mode)
	return front
