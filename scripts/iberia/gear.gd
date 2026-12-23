extends RefCounted

const D=preload("res://scripts/data.gd")
const Rig=preload("res://scripts/ursus/gear.gd")
const Mount=preload("res://scripts/students/gear.gd")
const Case=preload("res://art/pixel/equipment/lodestar.svg")
const Mercury=preload("res://art/pixel/equipment/lodestar_drop.svg")
const Compass=preload("res://art/pixel/equipment/lodestar_axis.svg")
const Rapier=preload("res://art/pixel/equipment/irene.svg")
const Lantern=preload("res://art/pixel/equipment/irene_lamp.svg")
const Pistol=preload("res://art/pixel/equipment/irene_pistol.svg")
const Bag=preload("res://art/pixel/equipment/lumen.svg")
const Keys=preload("res://art/pixel/equipment/lumen_keys.svg")
const Ray=preload("res://art/pixel/equipment/lumen_ray.svg")
const Saber=preload("res://art/pixel/equipment/thorns.svg")

# Each pair is a palm in source atlas pixels. Facing and the animated foot
# pivot are applied once in anchor(), also for the padded idle card.
const HAND=[
	[314,256,734,278,1194,257,1625,270,297,754,757,735,1249,680,1675,764],
	[328,266,750,279,1221,245,1631,270,321,754,736,714,1248,682,1646,791],
	[296,266,733,283,1191,262,1621,280,294,760,745,738,1230,684,1631,789],
	[307,257,733,285,1196,254,1618,284,303,756,743,739,1233,667,1650,786]]
const OFF=[
	[168,289,665,287,1140,291,1577,288,186,759,651,710,1065,708,1519,763],
	[177,282,650,304,1058,276,1596,276,204,754,649,714,1092,723,1538,748],
	[157,286,681,291,1043,296,1548,296,174,769,626,726,1069,731,1612,782],
	[144,272,652,284,1022,268,1577,286,165,751,636,686,1026,738,1505,747]]
const PINS=[Vector2(83,14),Vector2(55,64),Vector2(128,13),Vector2(97,124)]
const PIECES=[Case,Rapier,Bag,Saber]

static func place(g,texture,p,face,angle,size,pin,mod=Color.WHITE):
	var matrix=Mount.basis(p,face,angle,size,pin)
	g.draw_set_transform_matrix(matrix)
	g.draw_texture(texture,Vector2.ZERO,mod)
	g.draw_set_transform(Vector2.ZERO)
	return matrix

static func glint(g,p,r,c):
	if r<0.2:return
	g.glow(p,3*r,c,0.44)
	g.draw_line(p-Vector2.RIGHT*r,p+Vector2.RIGHT*r,c,maxf(0.8,r*0.25),true)
	g.draw_line(p-Vector2.UP*r*1.4,p+Vector2.UP*r*1.4,Color.WHITE,maxf(0.8,r*0.22),true)
	g.diamond(p,0.48*r,Color.WHITE,true)

static func palm(g,p,face,scale_px,ivory=false):
	var q=Vector2(face,1)*scale_px
	g.draw_set_transform(p,0,q)
	g.draw_circle(Vector2.ZERO,4.16,Color("1a141e"),true,-1,true)
	g.draw_circle(Vector2.ZERO,3.4,Color("a5a0a1" if ivory else "32303a"),true,-1,true)
	for j in 3:
		var a=Vector2(-1.8+1.8*j,-1.6+0.67*absi(1-j))
		g.draw_line(a,a+Vector2(-0.18,2.35),Color("fff6ea" if ivory else "595161"),1.34,true)
	g.draw_set_transform(Vector2.ZERO)

static func constellation(g,feet,front,off,face,s,t,swing,combat,behind):
	var q=Vector2(face,1)*s
	if behind:
		var core=feet+Vector2(-23,-36)*q
		var flare=0.0 if not combat else sin(g.motion.phase*PI)
		g.glow(core,29*s,Color("c0d9ff"),0.27)
		g.draw_set_transform(core,face*(0.13+0.06*sin(t*1.7)),Vector2(0.58,1)*s)
		for j in 3:
			g.draw_arc(Vector2.ZERO,18+5*j+flare*3,-2.8+t*0.3+j,1.7+t*0.3+j,40,Color("dcecff",0.44-0.05*j),0.94,true)
		g.draw_set_transform(Vector2.ZERO)
		for j in 6:
			var a=PI+(j-2.5)*0.49+0.105*sin(t*1.4+j*0.36)
			var dir=Vector2.from_angle(a)
			var p=core+q*dir*Vector2(19+1.9*sin(t*2+j),26+flare*4)
			var shimmer=0.55+0.45*cos(j*1.047+t*3)
			var k=0.119+0.018*shimmer
			if combat and g.sui.thrown==j:k*=1.0-flare*0.61
			g.glow(p,11*s,Color("ffceb9"),0.18+0.35*shimmer)
			place(g,Mercury,p,face,a-PI,k*s,Vector2(28,30))
			if shimmer>0.72:glint(g,p+q*Vector2(-1,-2),s*12*(shimmer-0.72),Color("fbfdff"))
		return core
	var bag=place(g,Case,off,face,0.27+swing,0.129*s,PINS[0])
	palm(g,off,face,s)
	g.glow(bag*Vector2(94,104),6*s,Color("83bfff"),0.46)
	var focus=front+Vector2(5,-6)*q
	g.glow(focus,17*s,Color("96cfff"),0.47)
	place(g,Compass,focus,face,0.33+t*0.35+swing,0.136*s,Vector2(97,97))
	glint(g,focus,(2.7+0.8*sin(t*5))*s,Color("bfcaff"))
	return focus

static func inquisitor(g,front,off,face,s,t,phase,pitch,swing,combat):
	var matrix=place(g,Lantern,off,face,0.32+swing,0.126*s,Vector2(62,16))
	palm(g,off,face,s)
	var light=matrix*Vector2(62,131)
	g.glow(light,(12+1.8*sin(7*t))*s,Color("f53f7c"),0.60)
	g.glow(light,5*s,Color("fff2de"),0.83)
	var drawing=combat and g.buffs[2]>0 and g.sui.rounds>0
	var angle=0.32+swing*0.42
	if phase<1:
		angle=pitch+lerpf(-0.93,0.67,smoothstep(0.04,0.61,phase))-0.35*smoothstep(0.66,1.0,phase)
	if drawing:
		place(g,Rapier,off+Vector2(face,1)*Vector2(4,-9)*s,face,-0.17,0.167*s,PINS[1])
		var recoil=sin(phase*PI)*(1.0-phase)
		var gun=place(g,Pistol,front,face,pitch-0.40*recoil,0.177*s,Vector2(37,86))
		palm(g,front,face,s)
		var muzzle=gun*Vector2(219,39)
		g.glow(muzzle,16*s,Color("ffb6b3"),recoil)
		return muzzle
	var hilt=place(g,Rapier,front,face,angle,0.178*s,PINS[1])
	palm(g,front,face,s)
	var shine=fposmod(t*0.68,1.0)
	if shine<0.34:glint(g,hilt*Vector2(104+816*shine,63),s*3.8*sin(PI*shine/0.34),Color("ffd2d8"))
	g.glow(hilt*Vector2(94,64),6*s,Color("ff86a0"),0.48)
	return hilt*Vector2(395,65)

static func healer(g,front,off,face,s,t,swing,combat):
	var lit=combat and g.buffs[2]>0
	var q=Vector2(face,1)*s
	var bag=place(g,Bag,off,face,0.22+swing,0.125*s,PINS[2])
	palm(g,off,face,s)
	var lamp=bag*Vector2(239,162)
	g.glow(lamp,12*s,Color("ffd278"),0.52+0.10*cos(t*4))
	glint(g,lamp,2.2*s,Color("fff2b0"))
	var key=place(g,Keys,front,face,-0.33+swing+0.09*sin(3.7*t),0.137*s,Vector2(63,21))
	palm(g,front,face,s)
	var spark=key*Vector2(116,82)
	var col=Color("6ecfff")
	g.glow(spark,(13 if lit else 8)*s,col,0.63)
	if lit or not combat:
		var spirit=front+Vector2(11+sin(t*2.3)*3,-12+cos(t*2.1)*3.5)*q
		g.glow(spirit,(20 if lit else 10)*s,col,0.33)
		place(g,Ray,spirit,face,PI+0.18*sin(t*3.5),s*(0.151 if lit else 0.092),Vector2(65,56),Color(1,1,1,0.88))
	for j in 3:
		var u=fposmod(t*0.6+j*0.33,1.0)
		var pt=spark+Vector2(4*sin(t*3.8+u*4),-22*u)*q
		g.diamond(pt,s*1.36,Color("abedff",sin(PI*u)),true)
	return spark

static func swordsman(g,front,face,s,t,phase,pitch,swing,combat):
	var boost=0 if not combat else g.sui.mastery(g)
	var angle=0.43+0.43*swing
	if combat and g.buffs[1]>0:
		angle=-1.17+0.1*sin(t*3.4)
	elif phase<1.0:
		angle=pitch+lerpf(-1.25,1.03,smoothstep(0.02,0.55,phase))
		angle=lerpf(angle,0.43,smoothstep(0.58,1.0,phase))
	var matrix=place(g,Saber,front,face,angle,(0.192 if combat else 0.178)*s,PINS[3])
	palm(g,front,face,s,true)
	var tip=matrix*Vector2(440,35)
	var amber=Color("ffc428")
	for j in 3:
		var u=fposmod(t*0.64+j*0.33,1.0)
		var p=matrix*Vector2(213+206*u,137+39*u-108*u*u)
		g.glow(p,7*s,amber,(0.32+0.17*boost)*sin(u*PI))
		g.diamond(p,(1.03+0.41*boost)*s,Color("ffe68c",sin(PI*u)),true)
	var drip=fposmod(t*0.84,1.0)
	var origin=matrix*Vector2(282,165)
	var drop=origin+Vector2.DOWN*(4.8*s*drip*drip)
	g.draw_line(origin,drop,Color(amber,1.0-drip),s,true)
	g.draw_circle(drop,s*(1.4-drip),amber,true,-1,true)
	if boost>0:glint(g,tip,3.8*s,amber)
	return tip

static func held(g,id,feet,frame,face,height,combat,behind=false):
	if behind and id!=D.LODESTAR:return feet
	var k=id-D.LODESTAR
	var t=g.run_time if combat else (g.clock if g.smooth_camera else 0.0)
	var moving=combat or (g.state=="deck" and g.selected==id)
	var p=feet.round() if combat else feet
	var front=Rig.anchor(g,id,p,frame,face,height,HAND[k],moving)
	var off=Rig.anchor(g,id,p,frame,face,height,OFF[k],moving)
	var s=height/84.0
	var phase=g.motion.phase if combat else 1.0
	var pitch=atan2(g.motion.direction.y,absf(g.motion.direction.x)) if combat else 0.0
	var swing=0.065*sin(t*2.1)+(0.23*sin(TAU*g.motion.stride) if moving and g.motion.moving else 0.0)
	match id:
		D.LODESTAR:return constellation(g,p,front,off,face,s,t,swing,combat,behind)
		D.IRENE:return inquisitor(g,front,off,face,s,t,phase,pitch,swing,combat)
		D.LUMEN:return healer(g,front,off,face,s,t,swing,combat)
		D.THORNS:return swordsman(g,front,face,s,t,phase,pitch,swing,combat)
	return front
