extends RefCounted

const D=preload("res://scripts/data.gd")
const PIECES=[
	preload("res://art/pixel/equipment/lappland.svg"),
	preload("res://art/pixel/equipment/vulpisfoglia.svg"),
	preload("res://art/pixel/equipment/penance.svg"),
	preload("res://art/pixel/equipment/vigil.svg"),
	preload("res://art/pixel/equipment/bellone.svg"),
	preload("res://art/pixel/equipment/suzuran.svg"),
	preload("res://art/pixel/equipment/angelina.svg")
]
# Grip in pixels from the feet of an 84px actor. The briefcase occupies
# Bellone's near hand, so the knuckle guard stays on the other one.
const HANDS=[
	[3,-26, -7,-23, 4,-27, -6,-23, 13,-24, 12,-28, 21,-35, 22,-16],
	[2,-25, -8,-24, 2,-25, -5,-23, 13,-24, 12,-29, 23,-36, 20,-15],
	[10,-24, 11,-24, 10,-24, 11,-24, 13,-22, 11,-27, 24,-35, 21,-16],
	[2,-26, -7,-26, 9,-29, -5,-26, 15,-22, 15,-29, 23,-38, 19,-16],
	[8,-30, 13,-27, 7,-31, 12,-29, 14,-26, 12,-30, 19,-38, 17,-19],
	[7,-28, -7,-27, 8,-30, -4,-27, 15,-26, 11,-30, 26,-38, 19,-18],
	[2,-24, -6,-24, 8,-27, -5,-23, 14,-23, 12,-30, 21,-36, 17,-16]
]
const SCALE=[0.26,0.37,0.42,0.70,0.32,0.20,0.218]
const HANDLE=[36,28,26,11,112,232,152]
const REST=[0.48,0.30,0.13,0.44,-1.12,-0.78,-1.32]

# Fingers wrap over the shaft. The palm and cuff belong to the actor atlas.
static func fingers(g,glove):
	var ink=Color("14141d") if glove else Color("4a2f36")
	var shadow=Color("332c32") if glove else Color("d3977f")
	var skin=Color("625957") if glove else Color("f6c6a7")
	var light=Color("b1a297") if glove else Color("fff0d5")
	g.draw_circle(Vector2.ZERO,3.34,ink)
	for j in 3:
		var p=Vector2((j-1)*1.86,0.45 if j==1 else 0.0)
		g.draw_line(p+Vector2(-0.25,-1.6),p+Vector2(0.25,1.6),shadow,2.05)
		g.draw_line(p+Vector2(-0.25,-1.4),p+Vector2(0.2,0.9),skin,1.58)
		g.draw_rect(Rect2(p-Vector2(0.74,1.14),Vector2(1.17,0.66)),light)
	g.draw_line(Vector2(-0.45,-1.5),Vector2(1.8,-2.0),shadow,1.7)
	g.draw_line(Vector2(-0.45,-1.9),Vector2(1.6,-2.3),skin,1.0)

# The charm hangs from the lower turn of the cable, independently of the shaft.
static func charm(g,anchor,angle,face,s,battle):
	var hinge=anchor.round()+Vector2(100,22).rotated(angle)*Vector2(face,1)*s
	var tilt=0.0
	if g.smooth_camera:
		tilt=sin(g.clock*3.4)*0.075
		if battle and g.motion.phase<1.0:tilt+=0.23*sin(PI*g.motion.phase)
		elif g.state=="deck" and g.motion.moving:tilt+=0.16*sin(g.motion.stride*TAU)
	g.draw_set_transform(hinge,tilt*face,Vector2(face,1)*s)
	g.draw_rect(Rect2(-2,-3,4,12),Color("151521"))
	g.draw_rect(Rect2(-1,-2,2,8),Color("d6c6a9"))
	g.draw_rect(Rect2(-5,5,10,37),Color("161622"))
	g.draw_rect(Rect2(-3,7,6,31),Color("2b4b60"))
	g.draw_rect(Rect2(-3,8,5,22),Color("589fc7"))
	g.draw_rect(Rect2(-3,9,1.5,18),Color("c2eff6"))
	for y in [12,16,21,23]:g.draw_rect(Rect2(-1,y,3,1),Color("213a4d"))
	g.draw_rect(Rect2(-3,36,6,2),Color("b3ad9e"))
	g.draw_set_transform(Vector2.ZERO)

static func held(g,id,feet,frame,face,height,battle,beam=null):
	var slot=id-D.LAPPLAND
	var factor=height/84.0
	var grip=Vector2(HANDS[slot][frame*2],HANDS[slot][frame*2+1])
	# The stationary cabin icons are centred on the atlas crop, not the foot pivot.
	if not battle and not (g.state=="deck" and g.selected==id):
		if id==D.SUZURAN:grip=Vector2(17,-23)
		if id==D.ANGELINA:grip=Vector2(16,-23)
	var angle=REST[slot]
	if id==D.LAPPLAND and not battle:angle=lerpf(-0.64,0.70,g.focus)
	if battle and g.motion.phase<1.0:
		var aim=g.motion.direction
		var pitch=atan2(aim.y,absf(aim.x))
		var k=g.motion.phase
		var arc=id in [D.PENANCE,D.VULPISFOGLIA,D.BELLONE]
		var swing=g.motion.blade_angle() if arc else (-0.28 if id!=D.VIGIL else 0.0)
		# Turn the fist through the cut. The spur projects behind the knuckles.
		if id==D.BELLONE:swing-=2.82
		angle=lerp_angle(pitch+swing,angle,smoothstep(0.65,1.0,k))
	if battle and id==D.SUZURAN and g.buffs[2]>0:
		angle=-1.36
	var tex=PIECES[slot]
	var anchor=feet+Vector2(grip.x*face,grip.y)*factor
	if beam!=null:
		var aim_offset=(beam-anchor.round())*Vector2(face,1)
		angle=atan2(aim_offset.y,maxf(0.0,aim_offset.x))
	var s=SCALE[slot]*factor
	if not battle and g.focus>0:
		s*=lerpf(1.0,[0.66,0.64,0.72,0.92,0.83,0.80,0.96][slot],g.focus)
		if id==D.PENANCE:angle+=0.13*g.focus
	if battle and id==D.PENANCE and g.sui.hammering and g.motion.phase<1:
		# Foreshorten the handle, keeping the cast head rigid at the point of impact.
		var contact=g.player+g.motion.direction*D.BODY if g.sui.pending else g.sui.slam_point
		var offset=(contact-anchor)*Vector2(face,1)
		var down=smoothstep(0.02,g.sui.CONTACT,g.motion.phase)
		var lift=smoothstep(0.38,0.93,g.motion.phase)
		angle=lerpf(lerpf(-1.65,offset.angle(),down),REST[slot],lift)-0.53*sin(PI*lift)
		var seam=lerpf(76.0,maxf(2,offset.length()/s-32),down*(1-lift))
		g.draw_set_transform(anchor.round(),angle*face,Vector2(face*s,s))
		g.draw_texture_rect_region(tex,Rect2(-26,-56,seam+26,112),Rect2(0,0,102,112))
		g.draw_texture_rect_region(tex,Rect2(seam,-56,86,112),Rect2(102,0,86,112))
		if g.sui.judgment:
			var crown=Vector2(seam+32,0)
			var shine=1-smoothstep(g.sui.CONTACT,0.59,g.motion.phase)
			g.glow(crown,94,Color("ffb61b"),0.68*shine)
			g.diamond(crown,11*shine,Color("fffcc4"),true)
	else:
		g.draw_set_transform(anchor.round(),angle*face,Vector2(face*s,s))
		g.draw_texture(tex,Vector2(-HANDLE[slot],-20 if id==D.VIGIL else -tex.get_height()*0.5))
	g.draw_set_transform(Vector2.ZERO)
	if id in [D.SUZURAN,D.ANGELINA]:
		if id==D.SUZURAN:charm(g,anchor,angle,face,s,battle)
		g.draw_set_transform(anchor.round(),angle*face,Vector2(face,1)*factor)
		fingers(g,id==D.ANGELINA)
		g.draw_set_transform(Vector2.ZERO)
		if battle and (beam!=null or g.motion.phase<1.0):
			return anchor.round()+Vector2.from_angle(angle)*Vector2(face,1)*(tex.get_width()-2-HANDLE[slot])*s
	if id==D.PENANCE:
		var book=feet+Vector2(-17*face,-31)*factor
		g.glow(book,23*factor,Color("ffce64"),0.36)
		g.draw_set_transform(book,-0.2*face,Vector2(face,1)*factor)
		for sign_x in [-1,1]:
			var a=Vector2(sign_x*10,-4)
			g.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,a,a+Vector2(0,13),Vector2(0,15)]),Color("583934" if sign_x==1 else "392632"))
			g.draw_colored_polygon(PackedVector2Array([Vector2(0,-1),a,a+Vector2(-sign_x,-2),Vector2(sign_x*3,-4)]),Color("ffe39a"))
			g.draw_line(a+Vector2(0,2),Vector2(0,2),Color("b18050"),0.8)
			g.draw_line(Vector2.ZERO,a,Color("fffaba"),3)
			g.draw_line(Vector2(0,14),a+Vector2(0,12),Color("f4bd4a"),1.5)
			g.draw_line(a+Vector2(0,1),a+Vector2(0,12),Color("df9f48"),0.8)
			g.draw_line(a*0.19+Vector2(0,2),a*0.82+Vector2(0,2),Color("ecb464"),0.7)
			g.draw_line(a*0.19+Vector2(0,12),a*0.82+Vector2(0,12),Color("ecb464"),0.7)
			var seal=Vector2(sign_x*5,5)
			g.draw_polyline(PackedVector2Array([a+Vector2(0,9),seal+Vector2(sign_x,1),seal,seal+Vector2(0,-2)]),Color("ce9057"),0.8)
			g.diamond(seal,2.2,Color("ffe493"),true)
			g.diamond(seal,1,Color("9b6246"),true)
			g.draw_line(seal+Vector2(0,1),Vector2(sign_x*2,12),Color("d5a152"),0.65)
		g.draw_line(Vector2.ZERO,Vector2.DOWN*14,Color("cc8647"),1.0)
		g.draw_set_transform(Vector2.ZERO)
