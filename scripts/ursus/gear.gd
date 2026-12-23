extends RefCounted

const D=preload("res://scripts/data.gd")
const BLADES=[
	preload("res://art/pixel/equipment/talulah.svg"),
	preload("res://art/pixel/equipment/toska.svg"),
	preload("res://art/pixel/equipment/hellagur.svg"),
	preload("res://art/pixel/equipment/dominion.svg"),
	preload("res://art/pixel/equipment/viy.svg")]
const ARROW=preload("res://art/pixel/equipment/toska_arrow.svg")
const STEEL=preload("res://art/pixel/equipment/dominion_steel.svg")
const SAYA=preload("res://art/pixel/equipment/hellagur_saya.svg")
const SHEATH=preload("res://art/pixel/equipment/viy_saya.svg")
# Actual knuckle coordinates in the eight original atlas cells. Keep the
# pivot and hand in the same space so changing scale or direction is lossless.
const HAND=[
	[311,289,657,302,1194,267,1527,290,320,763,601,725,1240,690,1644,791],
	[295,278,655,296,1183,265,1523,292,303,763,741,737,1232,682,1630,785],
	[177,306,648,306,1064,308,1524,309,186,765,590,716,1238,703,1639,797],
	[189,282,639,282,1035,280,1498,272,171,744,561,695,1244,680,1626,786],
	[205,302,658,302,1085,305,1528,303,187,767,597,715,1229,693,1628,791]]
const AUX=[
	[309,268,748,276,1196,264,1634,262,311,741,763,716,1024,722,1527,741],
	[294,283,732,281,1180,281,1624,279,300,757,726,724,1072,737,1525,746]]
const PINS=[Vector2(42,50),Vector2(77,212),Vector2(59,36),Vector2(33,60),Vector2(39,54)]
const SIZE=[0.226,0.194,0.241,0.169,0.196]
const REST=[0.334,0.84,0.247,2.57,0.36]
const GLOVE=["ffd2bd","302831","3b3441","393039","b82b48"]

static func anchor(g,id,feet,frame,face,height,points,equipped):
	var j=frame*2
	var loc=Vector2(points[j],points[j+1])-g.PIVOTS[id][frame]
	if equipped:return feet+loc*Vector2(face,1)*(height/g.HEIGHTS[id])
	# The dossier and the lobby share the slightly padded idle AtlasTexture.
	var texture=g.pics[g.D.HEROES[id][4]]
	return feet+(Vector2(points[j],points[j+1])-texture.region.get_center())*Vector2(face,1)*height/texture.region.size.x-Vector2.DOWN*0.48*height

static func place(g,p,face,a,scale_x,scale_y):
	g.draw_set_transform(p,a*face,Vector2(face*scale_x,scale_y))

static func fingers(g,k,s=1.0):
	var c=Color(GLOVE[k])
	var dark=Color("161320") if k else Color("58323d")
	g.draw_circle(Vector2.ZERO,4.0*s,dark)
	g.draw_circle(Vector2.ZERO,3.3*s,c)
	for j in [-1,0,1]:
		var a=Vector2(j*1.88,-1.2-0.5*int(j==0))*s
		g.draw_line(a,a+Vector2(0.42,3.25)*s,c.darkened(0.27),1.85*s,true)
		g.draw_line(a,a+Vector2(0.32,1.59)*s,c.lightened(0.31),1.55*s,true)
	g.draw_line(Vector2(-2.6,-0.9)*s,Vector2(-0.4,-2.6)*s,c.lightened(0.15),1.95*s,true)
	g.draw_line(Vector2(-1.2,2.35)*s,Vector2(2.05,2.05)*s,c.darkened(0.44),0.76*s,true)

static func pose(k,phase,pitch,idle):
	if phase>=1:return idle
	# Wind-up travels behind the head. The actual edge leads the bright arc
	# by a few degrees until it clears the far side of the target.
	var base=idle
	if k==3:base-=TAU
	var up=pitch-1.25
	var down=pitch+0.98
	if phase<0.18:return lerp_angle(base,up,smoothstep(0.0,0.18,phase))
	if phase<0.63:return lerpf(up,down,smoothstep(0.18,0.63,phase))
	return lerp_angle(down,base,smoothstep(0.63,1,phase))

static func bow(g,p,face,unit,phase,pitch,rest,t,hot,rear):
	var active=smoothstep(0.0,0.18,phase)*(1.0-smoothstep(0.52,0.87,phase))
	var rotation=lerpf(rest,clampf(pitch,-1.22,1.22),active)
	var draw=smoothstep(0.025,0.21,phase)*(1.0-smoothstep(0.21,0.31,phase))
	var pluck=sin(phase*62.0)*exp(-15.0*maxf(0.0,phase-0.31)) if phase>=0.31 else 0.0
	var nock=Vector2(-61-119*draw+pluck*10,0)
	var scale=SIZE[1]*unit
	var colour=Color("88ffd6") if hot else Color("ffe4a1")
	place(g,p,face,rotation,scale,scale)
	# While aiming upwards the top horn crosses the eye line. Draw that
	# half and its string behind the sprite; the grip stays in front.
	var hidden_limb=rotation< -0.26
	if rear and not hidden_limb:
		g.draw_set_transform(Vector2.ZERO)
		return
	for side in [-1,1]:
		if rear!=(hidden_limb and side<0):continue
		var end=Vector2(-60,side*202)
		g.draw_line(end,nock,Color("201919"),5.0,true)
		g.draw_line(end,nock,colour,2.2,true)
	if hidden_limb:
		var limb=Rect2(0,0 if rear else 179,150,179 if rear else 245)
		g.draw_texture_rect_region(BLADES[1],Rect2(limb.position-PINS[1],limb.size),limb)
	else:g.draw_texture(BLADES[1],-PINS[1])
	if rear:
		g.draw_set_transform(Vector2.ZERO)
		return
	if draw>0.08:
		g.draw_texture_rect(ARROW,Rect2(nock+Vector2(-12,-44),Vector2(270,43)),false,Color(1,1,1,minf(1.0,draw*3)))
	for side in [-1,1]:
		if side<0 and hidden_limb:continue
		var jewel=Vector2(24,55*side)
		g.glow(jewel,27 if hot else 19,Color("66ffbd"),0.54 if hot else 0.21)
		g.draw_circle(jewel,3.3,Color("dcfff3"))
		if hot:
			var pos=Vector2(25,side*(92+sin(t*4+side)*26))
			g.draw_line(pos-Vector2(0,13),pos+Vector2(0,13),colour,3)
			g.draw_line(pos-Vector2(9,0),pos+Vector2(9,0),Color.WHITE,3)
	place(g,p,face,rotation,unit,unit)
	fingers(g,1)
	g.draw_set_transform(Vector2.ZERO)

static func hilt(g,k,hot,t):
	match k:
		0:
			var c=Color("ff6c32") if hot else Color("e73920")
			g.glow(Vector2(78,50),24,c,0.65 if hot else 0.36)
			if hot:
				g.draw_polyline(PackedVector2Array([Vector2(98,46),Vector2(190,50),Vector2(317,50)]),Color("ff6123",0.86),10)
				g.draw_line(Vector2(108,49),Vector2(327,50),Color("fff3b8"),4)
				for j in 4:
					var a=fposmod(0.83*t+j*0.25,1)
					g.glow(Vector2(105+201*a,50),36,Color("ff4f17"),0.58*sin(a*PI))
		2:
			if hot:
				g.draw_polyline(PackedVector2Array([Vector2(130,46),Vector2(198,44),Vector2(269,37),Vector2(343,22),Vector2(360,10)]),Color("ffb535"),5,true)
				g.glow(Vector2(98,34),36,Color("ff9443"),0.65)
		3,4:
			var c=Color("ef2337") if k==3 else Color("ff305c")
			g.glow(Vector2(80,56),34,c,0.42)
			if hot:
				var point=Vector2(100+fposmod(t*125,130.0),55)
				g.glow(point,46,c,0.76)
				g.draw_line(point+Vector2(-14,0),point+Vector2(14,0),Color("ffb378"),3)

static func held(g,id,feet,frame,face,height,battle,rear=false):
	var k=id-D.TALULAH
	var unit=height/84.0
	var equipped=battle or (g.state=="deck" and g.selected==id)
	var p=anchor(g,id,feet,frame,face,height,HAND[k],equipped)
	var phase=g.motion.phase if battle else 1.0
	var pitch=atan2(g.motion.direction.y,absf(g.motion.direction.x))
	var t=(g.run_time if battle else g.clock) if g.smooth_camera else 0.0
	var walking=equipped and frame<4
	var idle=REST[k]+(0.038 if walking else 0.012)*sin(t*(10 if walking else 2.5))
	var hot=battle and (g.buffs[0]>0 or g.buffs[1]>0 or g.buffs[2]>0)
	if k==1:
		bow(g,p,face,unit,phase,pitch,idle,t,hot,rear)
		return
	if k==2 and rear:
		var hip=feet+Vector2(5*face,-22)*unit
		place(g,hip,face,2.94+0.05*sin(t*3),unit*0.185,unit*0.18)
		g.draw_texture(SAYA,Vector2(-8,-18))
	if k>=3 and (rear==(phase<1 or walking)):
		var offhand=anchor(g,id,feet,frame,face,height,AUX[k-3],equipped)
		var a=0.59 if k==3 else 0.58
		if rear:a=2.78
		place(g,offhand,face,a+sin(t*2.3)*0.02,unit*0.173,unit*0.173)
		g.draw_texture(STEEL if k==3 else SHEATH,Vector2(-29,-23 if k==3 else -20))
		if not rear:
			place(g,offhand,face,0.0,unit,unit)
			fingers(g,k,0.89)
	var angle=pose(k,phase,pitch,idle)
	if battle and id==D.TALULAH and g.buffs[2]>0:
		angle=clampf(pitch,-0.30,0.30)-0.17
	var size=SIZE[k]*unit
	if not battle and k==0:size*=0.88 if height>235.0 else 0.90
	if height>235.0 and k==2:size*=0.91
	var chin=Vector2(4,-58)-(p-feet)*Vector2(face,1)/unit
	var axis=Vector2.from_angle(angle)
	var behind=phase<1.0 and chin.dot(axis)>0 and absf(chin.cross(axis))<21
	# Split at the grip when turning through the upper half plane, so even
	# vertical shots and backswings leave the eyes and hair in front.
	var grip=PINS[k]
	var tex=BLADES[k]
	var tail=rear!=behind
	var clip=Rect2(0,0,grip.x,tex.get_height()) if tail else Rect2(grip.x,0,tex.get_width()-grip.x,tex.get_height())
	if not battle:
		clip=Rect2(Vector2.ZERO,tex.get_size())
		tail=false
	if battle or not rear:
		place(g,p,face,angle,size,size)
		g.draw_texture_rect_region(tex,Rect2(clip.position-grip,clip.size),clip)
		if not tail:
			place(g,p-(grip.rotated(angle)*Vector2(face,1))*size,face,angle,size,size)
			hilt(g,k,hot or (battle and id==D.TALULAH and not g.sui.stances.is_empty()),t)
	if not rear:
		place(g,p,face,angle,unit,unit)
		fingers(g,k)
	g.draw_set_transform(Vector2.ZERO)
