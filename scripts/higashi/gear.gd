extends RefCounted
const D=preload("res://scripts/data.gd")
const Rig=preload("res://scripts/ursus/gear.gd")
const SagaFX=preload("res://scripts/higashi/saga_fx.gd")
const HarukaStaff=preload("res://scripts/higashi/haruka_staff.gd")
const BLADES=[
	preload("res://art/pixel/equipment/saga.svg"),
	HarukaStaff.STAFF,
	preload("res://art/pixel/equipment/mizuki.svg")]
const OPEN=preload("res://art/pixel/equipment/mizuki_open.svg")
# The hand location in each source frame, including the idle atlas crop.
const GRIPS=[
	[206,303,658,302,1064,303,1557,291,181,770,746,738,1223,688,1644,787],
	[290,274,752,275,1157,279,1637,275,309,739,734,731,1222,671,1621,776],
	[186,310,638,302,1084,310,1551,295,167,757,733,736,1214,687,1625,793]]
const HANDLE=[152,int(HarukaStaff.GRIP.x*2),36]
const SCALE=[0.346,HarukaStaff.SCALE*0.5,0.269]
const REST=[2.88,HarukaStaff.REST,2.51]

static func clasp(g,id):
	var glove=Color(["ffdbbc","c53a36","343450"][id-D.SAGA])
	var high=glove.lightened(0.38)
	g.draw_circle(Vector2.ZERO,3.8,Color("1c1625"))
	for x in [-2,0,2]:
		g.draw_rect(Rect2(x-0.95,-2.35,1.9,4.7),glove)
		g.draw_rect(Rect2(x-0.95,-1.85,1.6,1.8),high)
	g.draw_line(Vector2(-2,-2),Vector2(0,-3),high,1.6)
	g.draw_line(Vector2(-2.5,1.95),Vector2(2.5,1.95),glove.darkened(0.28),1.0)
	g.draw_line(Vector2(1.2,-2.4),Vector2(3.0,-0.9),glove.lightened(0.14),1.7)

# The upper ribs and translucent fabric are always behind the hair.
static func parasol(g,feet,face):
	var t=g.clock if g.smooth_camera else 0.0
	var tilt=-1.74+0.032*sin(t*2.8)+0.08*sin(g.motion.phase*PI)
	var anchor=feet+Vector2(17*face,-28)
	g.draw_set_transform(anchor.round(),tilt*face,Vector2(face,1)*0.368)
	g.draw_texture(OPEN,Vector2(-37,-OPEN.get_height()*0.5))
	g.draw_set_transform(Vector2.ZERO)

static func held(g,id,feet,frame,face,height,battle,rear=false):
	var k=id-D.SAGA
	var unit=height/84.0
	var equipped=battle or (g.state=="deck" and g.selected==id)
	var anchor=Rig.anchor(g,id,feet,frame,face,height,GRIPS[k],equipped)
	var phase=g.motion.phase if battle else 1.0
	if id==D.HARUKA:
		var axis=g.motion.direction
		HarukaStaff.draw(g,anchor,face,unit,phase,atan2(axis.y,absf(axis.x)),rear,equipped and g.motion.moving)
		return
	var hand=(anchor-feet)*Vector2(face,1)/unit
	var angle=REST[k]
	var projection=1.0
	var tex=BLADES[k]
	var scale=SCALE[k]
	var grip=HANDLE[k]
	var canopy=battle and id==D.MIZUKI and g.buffs[2]>0
	if canopy:return
	# Shift the grip on the lacquered shaft to display both tips in the dossier.
	if not battle and height>230:
		if id==D.SAGA:
			grip=215
			scale=0.245
	if phase<1:
		var aim=g.motion.direction
		var pitch=atan2(aim.y,absf(aim.x))
		match id:
			D.SAGA:
				var hot=g.sui.empowered_cut
				var reach=SagaFX.radius(g.sui.reach(hot),hot)
				var pose=SagaFX.pose(pitch,phase,angle,hand+Vector2(0,19),g.sui.gesture,reach,scale)
				angle=pose.x
				projection=pose.y
			D.MIZUKI:angle+=TAU*smoothstep(0.04,0.87,phase)
	g.draw_set_transform(anchor.round(),angle*face,Vector2(face*projection,1)*scale*unit)
	# Pass the pole's trailing half and the upward umbrella sweep behind the head.
	var start=0
	var end=tex.get_width()
	var tip_visible=true
	if battle and phase<1:
		if id==D.SAGA:
			# On a high backswing the blade passes behind the head.
			var chin=Vector2(3,-58)-hand
			var axis=Vector2.from_angle(angle)
			tip_visible=chin.dot(axis)<0 or absf(chin.cross(axis))>21
			if rear==tip_visible:end=grip
			else:start=grip
		elif id==D.MIZUKI and rear!=(sin(angle)<-0.22):
			end=0
	var strip=Rect2(start,0,end-start,tex.get_height())
	if end>start:
		g.draw_texture_rect_region(tex,Rect2(Vector2(start-grip,-tex.get_height()*0.5),strip.size),strip)
	if id==D.SAGA and battle and g.buffs[2]>0:
		if end>grip:SagaFX.blade(g,g.run_time,true)
		if start<grip:SagaFX.blade(g,g.run_time,false)
	if rear:
		g.draw_set_transform(Vector2.ZERO)
		return
	g.draw_set_transform(anchor.round(),angle*face,Vector2(face,1)*unit)
	clasp(g,id)
	g.draw_set_transform(Vector2.ZERO)
