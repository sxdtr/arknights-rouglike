extends RefCounted

const D=preload("res://scripts/data.gd")
const Rig=preload("res://scripts/ursus/gear.gd")
const Hammer=preload("res://art/pixel/equipment/zima.svg")
const Launcher=preload("res://art/pixel/equipment/rosa.svg")
const Wheel=preload("res://art/pixel/equipment/rosa_wheel.svg")
const Bolt=preload("res://art/pixel/equipment/rosa_bolt.svg")
const HAND=[
	[289,285,742,294,1182,275,1626,285,292,761,729,735,1229,689,1627,782],
	[304,292,743,282,1192,281,1638,280,302,761,736,744,1225,696,1620,786]]
const GRIP=[Vector2(124,102),Vector2(97,40)]
const SCALE=[0.201,0.190]
const AXLE=Vector2(95,84)
const NOZZLE=Vector2(305,80)
const COLLAR=Vector2(224,126)
const LACE=Vector2(34,105)

static func basis(p,face,angle,scale_factor,pin):
	var transform=Transform2D(face*angle,Vector2(face,1)*scale_factor,0.0,Vector2.ZERO)
	transform.origin=p-transform.basis_xform(pin)
	return transform

static func fingers(g,p,face,s):
	g.draw_set_transform(p,0,Vector2(face,1)*s)
	g.draw_circle(Vector2.ZERO,4.06,Color("271e2a"))
	g.draw_circle(Vector2(-0.2,-0.23),3.38,Color("d7917b"))
	for k in 3:
		var q=Vector2(-1.7+1.85*k,-1.72+0.57*absi(k-1))
		g.draw_line(q,q+Vector2(0.19,3.31),Color("a56762"),1.87,true)
		g.draw_line(q,q+Vector2(0.17,2.52),Color("ffe6ce"),1.55,true)
	g.draw_line(Vector2(-2.9,-0.22),Vector2(-0.9,-2.03),Color("fff1d7"),1.74,true)
	g.draw_set_transform(Vector2.ZERO)

static func strap(g,p,face,s,t,phase):
	var a=p
	var thrust=sin(phase*PI)*6.4
	for j in range(1,10):
		var u=j/9.0
		var b=p+Vector2(face*u*(1.7*sin(t*3.5-3.6*u)-thrust-3),15*u-2.7*u*u)*s
		g.draw_line(a,b,Color("331423"),2.8*s,true)
		g.draw_line(a,b,Color("c74151") if j<7 else Color("7e2b42"),1.48*s,true)
		a=b
	g.draw_circle(p,s*1.65,Color("e8bd8d"))

static func chain(g,p,face,s,t,phase):
	# Gravity stays down even when the weapon is mirrored or held vertically.
	var drift=sin(t*3.6)*0.14-0.80*sin(TAU*phase-0.3)*sin(phase*PI)
	for j in 4:
		var a=drift*(1+j*0.17)*face
		var axis=Vector2.DOWN.rotated(a)
		g.draw_set_transform(p+axis*1.31*s,a,Vector2(s*(1 if j%2==0 else 0.57),s))
		g.draw_rect(Rect2(-1.35,-1.77,2.7,3.58),Color("291824"),false,1.56,true)
		g.draw_rect(Rect2(-1.35,-1.77,2.7,3.58),Color("d4aa7f"),false,0.9,true)
		g.draw_line(Vector2(-1.35,0.7),Vector2(-1.35,-1.4),Color("ffe4ba"),0.78,true)
		p+=axis*2.91*s
	g.draw_set_transform(Vector2.ZERO)

static func hammer_angle(phase,pitch,rest):
	if phase>=1.0:return rest
	var lift=-1.32-0.44*smoothstep(0.0,0.17,phase)
	var end=0.52+clampf(pitch*0.65,-1.42,0.48)
	var angle=lerpf(lift,end,smoothstep(0.175,0.433,phase))
	angle-=0.12*sin(PI*smoothstep(0.43,0.67,phase))
	return lerpf(angle,rest,smoothstep(0.62,1.0,phase))

static func hammer(g,p,face,s,phase,pitch,t,heavy,hot,behind,resting):
	var rest=0.008+0.026*sin(t*3.1)
	var a=hammer_angle(phase,pitch,rest)
	var scale_factor=s*SCALE[0]*(1.12 if heavy else 1.0)
	var transform=basis(p,face,a,scale_factor,GRIP[0])
	var head=transform*Vector2(332,103)
	var at_back=a< -1.11 and phase<0.33
	if behind==at_back:
		strap(g,transform*LACE,face,s,t,phase)
		chain(g,transform*COLLAR,face,s,t,phase)
		if hot or heavy:g.glow(head,s*(28 if heavy else 21),Color("ff5849"),0.42)
		g.draw_set_transform_matrix(transform)
		# The ferrule extends past the supporting hand in the rest pose.
		g.draw_rect(Rect2(-21,93,36,19),Color("17111b"))
		g.draw_rect(Rect2(-19,96,33,13),Color("342b34"))
		g.draw_rect(Rect2(-18,96,33,3),Color("8d7768"))
		g.draw_rect(Rect2(-20,92,8,22),Color("17111b"))
		g.draw_rect(Rect2(-19,94,6,17),Color("c49671"))
		g.draw_texture(Hammer,Vector2.ZERO)
		if hot or heavy:
			var power=0.59+0.37*sin(t*8)
			g.draw_line(Vector2(312,104),Vector2(340,104),Color("ff8562"),5,true)
			g.draw_line(Vector2(282,184),Vector2(390,184),Color(1,0.39,0.27,power),6,true)
			g.draw_line(Vector2(284,188),Vector2(387,188),Color(1,0.94,0.79,power),2,true)
		g.draw_set_transform(Vector2.ZERO)
	if not behind:
		if resting and not heavy:fingers(g,transform*Vector2(6,102),face,s*0.96)
		fingers(g,p,face,s)
	return head

static func launcher_pose(p,face,s,phase,pitch,t,linked):
	var kick=(1.0-smoothstep(0.26,0.90,phase))*smoothstep(0.18,0.30,phase)
	var tilt=clampf(pitch,-1.27,0.85)
	var angle=lerpf(-0.066+0.03*sin(t*3),tilt,smoothstep(0.0,0.18,phase)*(1.0-smoothstep(0.59,1.0,phase)))
	if linked:angle=tilt*0.81
	return basis(p,face,angle-0.24*kick,s*SCALE[1],GRIP[1])

# Capture one release pose for both harpoons, independent of frame rate.
static func at_trigger(g,phase):
	var dir=g.motion.direction
	var face=signf(dir.x) if absf(dir.x)>0.025 else g.facing
	var p=Rig.anchor(g,D.ROSA,(g.player+Vector2.DOWN*19).round(),g.motion.RELEASE,face,84,HAND[1],true)
	return launcher_pose(p,face,1.0,phase,atan2(dir.y,absf(dir.x)),g.run_time,false)*NOZZLE

static func gun(g,p,face,s,phase,pitch,t,combat,behind):
	var linked=combat and g.buffs[2]>0
	var transform=launcher_pose(p,face,s,phase,pitch,t,linked)
	var muzzle=transform*NOZZLE
	if behind:return muzzle
	var rotation=0.12*sin(t*1.7)
	if combat:
		rotation=g.sui.spool
		if g.sui.fired:rotation-=0.72*(1.0-smoothstep(g.sui.TRIGGER,0.8,phase))
	if linked:rotation+=t*1.52
	var running=linked or (combat and (g.buffs[1]>0 or g.buffs[0]>0))
	if running:g.glow(muzzle,19*s,Color("47caff") if linked else Color("ffad42"),0.48)
	strap(g,transform*Vector2(22,42),face,s*0.86,t,phase)
	g.draw_set_transform_matrix(transform)
	var loaded=1.0 if phase<0.21 else smoothstep(0.44,0.84,phase)
	if not linked and loaded>0.01:
		g.draw_texture(Bolt,Vector2(263-62*(1-loaded),37),Color(1,1,1,loaded))
	g.draw_texture(Launcher,Vector2.ZERO)
	var coil=Transform2D(0.0,Vector2(0.91,1),0.0,AXLE)*Transform2D(rotation,Vector2.ZERO)
	g.draw_set_transform_matrix(transform*coil)
	g.draw_texture(Wheel,Vector2(-50,-50))
	g.draw_set_transform(Vector2.ZERO)
	fingers(g,p,face,s)
	return muzzle

static func held(g,id,feet,frame,face,height,combat,behind=false):
	var t=g.run_time if combat else (g.clock if g.smooth_camera else 0.0)
	var phase=g.motion.phase if combat else 1.0
	var dir=g.motion.direction if phase<1.0 else g.aim
	var pitch=atan2(dir.y,absf(dir.x)) if combat else 0.0
	var walking=combat or (g.state=="deck" and g.selected==id)
	var p=Rig.anchor(g,id,feet.round() if combat else feet,frame,face,height,HAND[id-D.ZIMA],walking)
	var s=height/84.0
	if id==D.ZIMA:
		return hammer(g,p,face,s,phase,pitch,t,combat and g.buffs[2]>0,combat and g.sui.enhanced(g),behind,frame==g.motion.IDLE)
	return gun(g,p,face,s,phase,pitch,t,combat,behind)
