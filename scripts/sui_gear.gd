extends RefCounted

# All anchors are relative to the feet at the battle height of 84 pixels.
const D=preload("res://scripts/data.gd")
const Blades=preload("res://scripts/sui_blades.gd")
const NianFX=preload("res://scripts/nian_fx.gd")
const SuiFX=preload("res://scripts/sui_fx.gd")
const REST={D.WANG:PI-0.29,D.YU:PI+0.51,D.SHU:PI-0.48,D.NIAN:PI+0.27}
# The near arm swings past the chest on step one. Follow the fist in
# each sprite instead of leaving the equipment fixed to the hip.
const WALK={
	D.WANG:[Vector2(3,-26),Vector2(-7,-26),Vector2(-13,-25),Vector2(-3,-26)],
	D.YU:[Vector2(0,-26),Vector2(-15,-24),Vector2(-14,-26),Vector2(-14,-24)],
	D.SHU:[Vector2(4,-26),Vector2(-8,-25),Vector2(-13,-26),Vector2(-5,-26)],
	D.NIAN:[Vector2(5,-26),Vector2(-10,-25),Vector2(-14,-26),Vector2(-6,-25)]
}
const TALISMANS=preload("res://art/pixel/sui_artifacts.png")
const DISC=Rect2(9,0,608,583)
const STOVE=Rect2(717,0,450,600)
const LAMP=Rect2(75,587,474,652)
const JADE_LOCK=Rect2(659,612,536,558)
const EDGE=Color("0d101b")
const BRONZE=Color("a47a46")
const GOLD=Color("f4cc75")
const MILK=Color("fff4cc")
const JADE=Color("82e5d0")
const ZERO=Vector2.ZERO
const GRIP=[Vector2(16,-25),Vector2(15,-24),Vector2(13,-26),Vector2(14,-25),
	Vector2(14,-24),Vector2(10,-30),Vector2(26,-35),Vector2(15,-16)]
const BACK=[Vector2(-12,-23),Vector2(-16,-25),Vector2(-14,-26),Vector2(-11,-23),
	Vector2(-13,-24),Vector2(-18,-35),Vector2(20,-34),Vector2(10,-15)]

static func poly(g,points,c):
	g.draw_colored_polygon(PackedVector2Array(points),c)

static func dusk_blade(g):
	var light=Color("ff6444")
	var end=Vector2(51,0)
	g.draw_line(Vector2(-8,0),Vector2(8,0),EDGE,4)
	g.draw_line(Vector2(-7,-1),Vector2(5,-1),BRONZE,1)
	poly(g,[Vector2(3,-6),Vector2(44,-4),end+Vector2(2,-2),end+Vector2(-3,3),Vector2(4,5)],EDGE)
	poly(g,[Vector2(6,-4),end+Vector2(-1,-2),end-Vector2(4,-2),Vector2(6,3)],Color("a01928"))
	poly(g,[Vector2(6,1),end+Vector2(-3,0),end-Vector2(4,-2),Vector2(6,3)],light)
	g.draw_line(Vector2(6,3),end-Vector2(4,-2),Color("ffc184"),1)
	for j in 7:
		var p=Vector2(10+5*j,-1)
		g.draw_polyline(PackedVector2Array([p-Vector2(2,1),p+Vector2.DOWN,p+Vector2(2,-1)]),light,1)
	g.draw_line(Vector2(7,-4),end+Vector2(-5,-3),Color("9db8c7"),1.2)
	g.draw_line(Vector2(3,-8),Vector2(3,7),EDGE,4)
	g.draw_line(Vector2(3,-7),Vector2(3,6),BRONZE,2)
	g.diamond(Vector2(3,0),4.0,EDGE,true)
	g.diamond(Vector2(3,0),2.4,light,true)
	g.draw_circle(Vector2(-7,0),1.8,GOLD)

static func prop(g,src,at,height):
	var size=src.size*height/src.size.y
	g.draw_texture_rect_region(TALISMANS,Rect2(at-size*0.5,size),src)

static func forge(g,p,t):
	prop(g,DISC,p,39)
	for side in [-1,1]:
		g.glow(p+Vector2(4.2*side,-0.8),5,Color("ff6429"),0.32+0.13*sin(t*3.4))

static func lantern(g,hand,t,pose):
	var tilt=clampf(-25-hand.y,-7,1) if pose else 3.5
	var far=hand+Vector2(-24,tilt)
	var end=hand+Vector2(35,-tilt*1.46)
	g.draw_line(far,end,EDGE,5)
	g.draw_line(far,end,Color("745644"),2.7)
	g.draw_line(far-Vector2(1,1),end-Vector2(1,1),GOLD,1)
	for p in [far,end,hand+Vector2(-9,tilt*0.375)]:
		g.draw_circle(p,3.5,EDGE)
		g.draw_circle(p,2.3,BRONZE)
		g.draw_circle(p-Vector2(1,1),1.1,MILK)
	var center=far+Vector2(1.6*sin(t*3),12)
	g.draw_line(far,center,EDGE,2)
	g.glow(center,23,Color("fbb53b"),0.5+0.1*sin(t*4))
	prop(g,LAMP,center,27)
	var bead=end+Vector2(2,minf(13,1-end.y))
	g.draw_line(end,bead,BRONZE,1)
	g.diamond(bead,3,JADE,true)

static func stove(g,hand,t):
	var p=hand+Vector2(10,3)
	prop(g,STOVE,p,39)
	g.glow(p+Vector2(-5,10),6,Color("ff8344"),0.51+0.12*sin(t*7))
	for i in 2:
		var k=fposmod(0.84*t+i*0.5,1.0)
		var q=p+Vector2(10+sin(k*TAU)*1.9,-13-k*13)
		var fade=sin(PI*k)
		g.glow(q,5,Color.WHITE,0.3*fade)
		g.draw_polyline(PackedVector2Array([q,q+Vector2(2,-2),q+Vector2(-2,-4),q+Vector2(1,-6)]),Color(MILK,0.82*fade),1.15)

static func held(g,id,feet,frame,face,height,battle):
	var t=g.clock if g.smooth_camera else 0.0
	var s=height/84.0
	var mirror=Vector2(face,1)
	var hand=GRIP[frame]
	var back=BACK[frame]
	var pose=battle and frame>=5
	var raised=id==D.NIAN and battle and g.sui!=null and g.sui.blocking(g)
	var long_swing=id==D.NIAN and pose and NianFX.swinging(g)
	# In thrust and recovery poses both hands reach forward. Keep the
	# secondary ornament at the belt, below the jaw and clear of the swing.
	var belt=[hand+Vector2(10,9),Vector2(-9,-20),Vector2(-7,-18)][frame-5] if pose else hand+Vector2(7,5)
	g.draw_set_transform(feet.round(),0,mirror*s)
	match id:
		D.NIAN:
			if raised:NianFX.raise_shield(g,TALISMANS,DISC,t)
			else:forge(g,belt,t)
		D.LING:
			lantern(g,back,t,pose)
		D.CHONGYUE:
			for p in [hand,back]:
				g.draw_arc(p,5.6,0.8,4.5,8,BRONZE,1.2)
				g.diamond(p+Vector2.UP*2,1.7,GOLD,true)
				if pose:g.glow(p,16,GOLD,0.58)
		D.SHU:
			var block=belt+Vector2(2,0)
			prop(g,JADE_LOCK,block,27)
			g.glow(block+Vector2(-3,2),6,JADE,0.18+0.09*sin(t*3.8))
		D.YU:
			stove(g,belt-Vector2(10,3) if pose else hand,t)
		D.WANG:
			for i in 2:
				var p=hand+Vector2(11+i*8,-11+cos(2*t+i*PI)*5)
				SuiFX.Wang.piece(g,p,4.7,i==1)
	if id==D.NIAN and pose:
		# The red blade stays behind the swing or raised shield.
		Blades.draw(g,id,feet,Vector2(-12,-20),REST[id],face,s,t,4)
		if long_swing:
			NianFX.swing(g,feet,face,s,back if frame==5 else hand,frame,t)
	elif id==D.DUSK:
		var angle=0.46
		if pose:angle=(g.motion.direction*mirror).angle()+[-1.06,0.01,0.48][frame-5]
		g.draw_set_transform((feet+hand*mirror*s).round(),angle*face,mirror*s)
		dusk_blade(g)
	elif REST.has(id):
		var angle=REST[id]
		var anchor=Vector2(-11,-22) if id==D.WANG else back
		if frame<4:
			anchor=WALK[id][frame]
			angle+=[0.11,0.0,-0.11,0.0][frame]
		if pose:
			if id==D.WANG:
				# The extended hand casts stones. The sword stays on the other side.
				anchor=Vector2(-12,-31) if frame==5 else belt
				angle=PI-[0.18,0.28,0.20][frame-5]
			elif g.sui.thrusting:
				# Keep the blade parallel to the locked aim, including recovery.
				var dir=g.motion.direction*mirror
				angle=dir.angle()
				anchor=hand+dir*(g.motion.extension()*0.4-5.0)
				var grip=feet+anchor*mirror*s
				SuiFX.thrust(g,grip,id,s)
			elif frame==5:
				angle=PI+0.78
			else:
				anchor=hand
				angle=(g.motion.direction*mirror).angle()
		Blades.draw(g,id,feet,anchor,angle,face,s,t,frame)
	g.draw_set_transform(ZERO)
