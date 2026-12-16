extends RefCounted

# The airborne dragon has four separate paws. The raised pose extends past
# the atlas midpoint. Cut through the transparent gap below its hind claws.
static var atlas=flight_atlas()
const CELLS=[Rect2(0,0,768,544),Rect2(768,0,768,544),Rect2(0,544,768,480),Rect2(768,544,768,480)]
const SCALE=3.0/16.0
const BASE=[Vector2(536,500),Vector2(1342,484),Vector2(516,970),Vector2(1322,973)]
const MOUTH=[Vector2(668,168),Vector2(1448,81),Vector2(737,717),Vector2(1494,766)]
const REST=2.62
const WINDUP=0.15
const TIP=56.0
const INK=Color("07101f")

static func flight_atlas():
	# Apply the sprite's alpha cutoff once, before rendering. Keep full
	# colour and soft contour coverage on the talons and the mane.
	var pixels:Image=load("res://art/pixel/animations/xianjing.png").get_image()
	pixels.convert(Image.FORMAT_RGBA8)
	var rgba=pixels.get_data()
	for i in range(3,rgba.size(),4):
		if rgba[i]<32:rgba[i]=0
	pixels.set_data(pixels.get_width(),pixels.get_height(),false,Image.FORMAT_RGBA8,rgba)
	return ImageTexture.create_from_image(pixels)

static func mouth(frame):
	return (MOUTH[frame]-BASE[frame])*SCALE

static func stance(s,foe):
	var frame=0
	var face=s.face
	var angle=REST
	var dir=Vector2.ZERO
	if s.pose>0.0:
		# Finish the sweep on the side that was hit, even if that foe died.
		dir=s.swing_dir
		face=s.swing_face
		frame=2 if s.pose>0.21 else (3 if s.pose>0.06 else 0)
	elif s.cd>0.0 and s.cd<WINDUP and foe!=null and s.p.distance_to(foe.p)<foe.r+95:
		dir=s.p.direction_to(foe.p)
		if absf(dir.x)>0.001:face=signf(dir.x)
		frame=1
	var pitch=clampf(atan2(dir.y,absf(dir.x)),-0.94,1.16)
	var contact=pitch+0.14
	if frame==1:
		# The neck lifts before damage, sweeping from behind over the head.
		angle=lerpf(REST,TAU+contact,smoothstep(WINDUP,0.0,s.cd))
	elif s.pose>0.0:
		angle=lerpf(contact,1.28+pitch*0.35,smoothstep(0.32,0.15,s.pose))
		angle=lerpf(angle,REST,smoothstep(0.15,0.0,s.pose))
	return {"frame":frame,"face":face,"angle":angle}

static func flight_origin(s,pose):
	# The combat position and shadow stay on the ground. Use a simulation
	# clock so pausing stops the hover and camera preferences do not ground it.
	var phase=s.life*4.35
	var rise=4.0*sin(phase)
	var drift=2.5*sin(phase*0.5)
	return s.p+Vector2(pose.face*drift,-5.0+rise)

static func grip_transform(origin,pose):
	var local=Transform2D(pose.angle,mouth(pose.frame))
	return Transform2D(0.0,Vector2(pose.face,1),0.0,origin.round())*local

static func pommel(g,alpha):
	g.draw_line(Vector2(-11,0),Vector2.ZERO,Color(INK,alpha),4.8)
	g.draw_line(Vector2(-10,-0.4),Vector2.ZERO,Color("375676",alpha),2.4)
	for x in [-8,-5]:
		g.draw_line(Vector2(x+1,-1.4),Vector2(x,1.4),Color("43c9d5",alpha),1.0)
	g.diamond(Vector2(-11,0),3.1,Color(INK,alpha),true)
	g.diamond(Vector2(-11,0),1.9,Color("f9d187",alpha),true)

static func blade(g,alpha):
	var ink=Color(INK,alpha)
	var gold=Color("f9d187",alpha)
	var jade=Color("43c9d5",alpha)
	var light=Color("e4ffff",alpha)
	g.draw_line(Vector2(-1.5,0),Vector2(12,0),ink,4.8)
	g.draw_line(Vector2(-1,-0.4),Vector2(11,-0.4),Color("375676",alpha),2.4)
	for x in [1,4,7]:
		g.draw_line(Vector2(x+1,-1.4),Vector2(x,1.4),jade,1.1)
	g.draw_colored_polygon(PackedVector2Array([Vector2(10,-4.5),Vector2(45,-3.7),
			Vector2(TIP+1,0),Vector2(45,3.7),Vector2(10,4.5)]),ink)
	g.draw_colored_polygon(PackedVector2Array([Vector2(11,-3.1),Vector2(45,-2.4),
			Vector2(TIP-2,0),Vector2(45,2.4),Vector2(11,3.1)]),light)
	g.draw_colored_polygon(PackedVector2Array([Vector2(11,0),Vector2(TIP-3,0),
			Vector2(44,2.5),Vector2(11,3.1)]),Color("569ac0",alpha))
	g.draw_line(Vector2(13,0),Vector2(42,0),Color("8bedea",alpha),1.1)
	g.draw_line(Vector2(10,-6),Vector2(10,6),ink,4.0)
	g.draw_line(Vector2(10,-5),Vector2(10,5),gold,1.9)
	g.diamond(Vector2(10,0),3.5,ink,true)
	g.diamond(Vector2(10,0),2.2,jade,true)

static func draw(g,s,pose,alpha):
	var frame=pose.frame
	var cell=CELLS[frame]
	var target=Rect2((cell.position-BASE[frame])*SCALE,cell.size*SCALE)
	var origin=flight_origin(s,pose)
	var grip=grip_transform(origin,pose)
	var body=Transform2D(0.0,Vector2(pose.face,1),0.0,origin.round())
	g.shadow(s.p+Vector2(-21*pose.face,19),32+(origin.y-s.p.y)*0.35)
	g.glow(origin+Vector2(-14*pose.face,-32),58,Color("66e6ff"),0.14*alpha)
	# The short end is always on the far side of the muzzle. The blade
	# passes behind the mane only as the head tilts back for the cut.
	var behind=frame==1 and pose.angle<4.55 and pose.angle>2.72
	g.draw_set_transform_matrix(grip)
	pommel(g,alpha)
	if behind:blade(g,alpha)
	g.draw_set_transform_matrix(body)
	g.draw_texture_rect_region(atlas,target,cell,Color(Color.WHITE,alpha))
	if not behind:
		g.draw_set_transform_matrix(grip)
		blade(g,alpha)
		g.draw_set_transform_matrix(body)
	# The lower jaw and near fang overlap the middle of the grip. They follow
	# the head, never the sword angle.
	var p=mouth(frame)
	var jaw=PackedVector2Array([p+Vector2(-7,-0.9),p+Vector2(-3,1.7),p+Vector2(0.5,2.2),p+Vector2(2,1.4)])
	g.draw_polyline(jaw,Color(INK,alpha),3.1)
	g.draw_polyline(jaw,Color("55c9d0",alpha),1.45)
	g.draw_line(p+Vector2(-2.9,1.6),p+Vector2(0.2,2),Color("b7fbed",alpha),0.9)
	g.draw_colored_polygon(PackedVector2Array([p+Vector2(-3.4,-2.1),p+Vector2(-1.0,-2.3),
			p+Vector2(-2.6,1.35)]),Color("fff3cc",alpha))
	g.draw_set_transform(Vector2.ZERO)
