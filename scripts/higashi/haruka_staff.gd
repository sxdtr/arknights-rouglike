extends RefCounted

# Anchor points use the 336 x 136 SVG viewBox. Both the casting lights and
# the free-hanging charms share the same mirrored transform as the staff.
const STAFF=preload("res://art/pixel/equipment/haruka.svg")
const FISH=preload("res://art/pixel/equipment/haruka_koi.svg")
const TAG=preload("res://art/pixel/equipment/haruka_tag.svg")
const GRIP=Vector2(102,68)
const LAMP=Vector2(250,68)
const FISH_PIN=Vector2(151,95)
const TAG_PIN=Vector2(143,80)
const REST=-1.045
const SCALE=0.327
const GLOVE=preload("res://art/pixel/equipment/haruka_glove.svg")

static func tilt(pitch,phase,t,walking):
	var rest=(-0.915 if walking else REST)+0.017*sin(t*2.8)
	if phase>=1:return rest
	# Only the extended hand can carry the near fin past the cheek.
	# Lead the descending arm on recovery so the crown does not dive underfoot.
	var lift=smoothstep(0.16,0.29,phase)*(1.0-smoothstep(0.46,0.625,phase))
	var relaxed=1.0-smoothstep(0,0.15,phase)+smoothstep(0.94,1.0,phase)
	var safe=-0.895-0.27*lift-0.17*relaxed
	var reach=smoothstep(0.0,0.34,phase)*(1.0-smoothstep(0.4,0.86,phase))
	return maxf(safe,lerpf(rest,minf(1.31,pitch-0.16),reach))

static func basis(anchor,face,angle,scale):
	var x=Vector2.from_angle(angle)*Vector2(face,1)*scale
	var y=Vector2.from_angle(angle+PI*0.5)*Vector2(face,1)*scale
	return Transform2D(x,y,anchor.round()-x*GRIP.x-y*GRIP.y)

static func pendant(g,tex,pin,face,angle,scale):
	# Only the attachment point follows the shaft. The silk hangs down even
	# when aiming straight up or when the character turns left.
	g.draw_set_transform(pin,angle*face,Vector2(face,1)*scale)
	var size=tex.get_size()/2.0
	g.draw_texture_rect(tex,Rect2(-size.x*0.5,-3.0,size.x,size.y),false)

static func lamp(g,t,phase):
	var flash=pow(maxf(0.0,sin(PI*phase)),3.0)
	g.glow(LAMP,31+17*flash,Color("ffaf4e"),0.16+0.06*sin(t*2.6)+0.41*flash)
	var lens=LAMP+Vector2(-8,-8)
	var bright=0.65+0.16*cos(t*2.3)+0.16*flash
	g.draw_circle(lens,1.95,Color("fffde3",bright))
	if flash>0.04:
		var gleam=LAMP+Vector2(6,6)
		g.draw_line(gleam-Vector2(8,0)*flash,gleam+Vector2(8,0)*flash,Color("ffffea",flash),1.9)
		g.draw_line(gleam-Vector2(0,5)*flash,gleam+Vector2(0,5)*flash,Color("fff6bd",flash),1.45)
	# Short enamel glints along the outer red arc.
	var shine=LAMP+Vector2.from_angle(-0.88+0.27*sin(t*1.7)+0.36*flash)*46.5
	g.glow(shine,9,Color("ffd393"),0.32+0.36*flash)
	g.draw_circle(shine,1.8,Color("fffbe0",bright))

# Small reflections outside the lamp, only on the large dossier model.
# The two pearls stay on the far side of the rim, clear of the face and title.
static func pearls(g,center,face,size,t,amount):
	for j in 2:
		var u=fposmod(t*0.225+0.38+j*0.33,1.0)
		var alpha=amount*smoothstep(0,0.24,u)*(1.0-smoothstep(0.75,1.0,u))
		if alpha<0.02:continue
		var x=54+5.5*sin(3.7*u+0.25)+5*j
		var p=center+Vector2(face*x,36-75*u)*size
		var r=(8.0 if j==0 else 4.3)*size
		g.glow(p,r*2.1,Color("ffccc2"),alpha*0.19)
		g.draw_circle(p,r,Color("ffecdc",alpha*0.24))
		g.draw_arc(p,r,0,TAU,32,Color("fffbee",0.87*alpha),1.15,true)
		g.draw_arc(p,r*0.78,-1.45,-0.35,10,Color("ffba96",0.85*alpha),1.65,true)
		g.draw_arc(p,r*0.8,0.55,2.35,12,Color("a6fbff",0.93*alpha),1.45,true)
		g.draw_circle(p-Vector2(0.36,0.42)*r,r*0.21,Color("ffffff",alpha))

static func draw(g,anchor,face,unit,phase,pitch,rear,walking):
	var t=g.clock if g.smooth_camera else 0.0
	# Gradually shorten during the dossier zoom to keep the split crest
	# below the nameplate and clear of the operator selection arrows.
	var size=unit*lerpf(SCALE,0.277,smoothstep(1.6,3.95,unit))
	var angle=tilt(pitch,phase,t,walking)
	var pose=basis(anchor,face,angle,size)
	var behind=angle>-0.21
	if rear and not behind:return
	g.draw_set_transform(pose.origin,angle*face,Vector2(face,1)*size)
	var rect=Rect2(0,0,336,136)
	if behind:
		if rear:rect.size.x=GRIP.x
		else:
			rect.position.x=GRIP.x
			rect.size.x-=GRIP.x
	g.draw_texture_rect_region(STAFF,rect,Rect2(rect.position*2,rect.size*2))
	if not rear:
		lamp(g,t,phase)
		if unit>2.4:
			g.draw_set_transform(Vector2.ZERO)
			pearls(g,pose*LAMP,face,size,t,smoothstep(2.4,3.85,unit))
		var sway=0.0
		if g.smooth_camera:
			sway=0.105*sin(t*2.8)+0.035*sin(t*4.2)
			if phase<1:sway+=0.37*sin(phase*TAU)
			elif walking:sway+=0.17*sin(g.motion.stride*TAU)
		pendant(g,TAG,pose*TAG_PIN,face,0.15+sway*0.67,size)
		pendant(g,FISH,pose*FISH_PIN,face,-0.09+sway,size)
		g.draw_set_transform(anchor.round(),angle*face,Vector2(face,1)*unit)
		g.draw_texture_rect(GLOVE,Rect2(-4.5,-4.5,9,9),false)
	g.draw_set_transform(Vector2.ZERO)
