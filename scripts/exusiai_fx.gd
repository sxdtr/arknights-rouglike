extends RefCounted

const Kit=preload("res://scripts/exusiai.gd")
const Motion=preload("res://scripts/motion.gd")
const FX=preload("res://scripts/pixel_fx.gd")
const EQUIPMENT=preload("res://art/pixel/equipment/exusiai.svg")
const IVORY=Color("fff3cf")
const SUN=Color("ffc249")
const EMBER=Color("ff7a32")
# Hand centers in the eight poses relative to the foot pivots.
const PALMS=[
	Vector2(82,-170),Vector2(66,-164),Vector2(67,-161),Vector2(55,-144),
	Vector2(49,-126),Vector2(71,-178),Vector2(111,-205),Vector2(69,-180)
]

static func held(g,feet,frame,face,height,aim=Vector2.ZERO):
	var s=height/121.0
	var hand=feet+PALMS[frame]*Vector2(face,1)*(height/416.0)
	var dir=aim
	if dir.is_zero_approx():
		var tilt=0.93 if frame==Motion.IDLE else 0.32
		dir=Vector2(cos(tilt)*face,sin(tilt))
	var recoil=0.0
	if frame>=Motion.WINDUP:
		for effect in g.fx:
			if effect.kind=="ex_flash":recoil=maxf(recoil,effect.time/effect.life)
	hand-=dir*recoil*4.0*s
	g.draw_set_transform(hand.round(),dir.angle(),Vector2(s,s*face))
	g.draw_texture_rect(EQUIPMENT,Rect2(-13,-18,64,30),false)
	g.draw_set_transform(Vector2.ZERO)
	if recoil>0:
		var tip=hand+dir*49*s+Vector2(dir.y,-dir.x)*6*s*face
		g.glow(tip,20,SUN,0.55*recoil)
		FX.spark(g,tip,3+6*recoil,Color(IVORY,recoil))
		g.draw_line(tip,tip+dir*12*recoil,Color(SUN,recoil),2)

# A pair of feather fans, the backlit disc and the radial silhouettes
# are rendered under the operator and above the floor.
static func wing(g,center,side,s,alpha,overload,t):
	var white=Color(IVORY,0.89*alpha)
	var gold=Color(SUN if overload else IVORY,0.76*alpha)
	for i in 5:
		var tilt=-0.93+i*0.42+0.045*sin(t*3.5+i)
		var reach=[98,114,123,107,83][i]*s
		var dir=Vector2(cos(tilt)*side,sin(tilt))
		var normal=Vector2(-dir.y*side,dir.x*side)
		var p=center+dir*reach
		var out=PackedVector2Array([p,p-dir*25*s+normal*6*s,p-dir*57*s+normal*3*s,p-dir*31*s-normal*6*s])
		g.draw_colored_polygon(out,Color(IVORY,alpha*(0.66 if overload else 0.49)))
		g.draw_colored_polygon(PackedVector2Array([out[0],out[1],out[2]]),white)
		var bit=p-dir*17*s-normal*10*s
		g.draw_line(bit.round(),(bit-dir*16*s).round(),gold,2)
		if i%2==0:g.diamond((p+dir*7).round(),2.7,gold,true)
	for i in 4:
		var a=-0.79+0.44*i
		var dir=Vector2(cos(a)*side,sin(a))
		var start=center+dir*19*s
		var tip=start+dir*75*s
		g.draw_set_transform(start.round(),dir.angle(),Vector2(1.20*s,0.58*s*side))
		g.draw_texture_rect(EQUIPMENT,Rect2(0,-12,64,30),false,Color(1.28,1.11,0.9,alpha))
		g.draw_set_transform(Vector2.ZERO)
		g.draw_line(start+dir*8*s,tip,Color(SUN,0.48*alpha),1)
		var pulse=pow(maxf(0.0,cos(t*9.0-i*1.6)),5)
		g.glow(tip,10+8*pulse,SUN,alpha*(0.45+0.35*pulse))
		FX.spark(g,tip,2+3*pulse,Color(IVORY,0.85*alpha))

static func glory(g):
	var left=maxf(g.buffs[1],g.buffs[2])
	if left<=0:return
	var overload=g.buffs[2]>0
	var t=Kit.MODE_DURATION-left
	var bloom=smoothstep(0.0,0.24,t)
	var alpha=(0.38+0.62*bloom)*minf(1.0,left*6)
	var s=(1.0 if overload else 0.83)*(0.7+0.3*bloom)
	var center=g.player+Vector2.UP*18
	var rim=Color(SUN if overload else IVORY,alpha*0.74)
	g.glow(center,121*s,SUN,0.33*alpha)
	g.draw_arc(center,76*s,0,TAU,96,rim,2)
	for i in 16:
		var a=i*TAU/16+t*0.31
		g.draw_arc(center,81*s,a,a+0.28,9,Color(IVORY,alpha*0.58),3 if i%4==0 else 1)
		if i%2==0:
			g.diamond((center+Vector2.from_angle(a)*81*s).round(),3,rim,true)
	for side in [-1,1]:wing(g,center,side,s,alpha,overload,t)
	var sun=center+Vector2.UP*(44+sin(t*3)*2)
	g.glow(sun,51,IVORY,alpha*0.64)
	g.draw_circle(sun,23*s,Color(IVORY,alpha*(0.78 if overload else 0.52)))
	g.draw_set_transform(sun.round(),0,Vector2(1,0.24))
	for i in (3 if overload else 2):
		g.draw_arc(Vector2.ZERO,(24+i*6)*s,0,TAU,56,Color(IVORY,alpha),3)
	g.draw_set_transform(Vector2.ZERO)

static func tracer(g,b):
	var dir=b.v.normalized()
	var head=b.p+Vector2.UP*22
	var tail=head-dir*14
	var normal=dir.orthogonal()
	g.glow(head-dir*4,10,Kit.GOLD,0.29)
	# A thin gold dash with a warm tapered wake and a white-hot leading pixel.
	var wake=PackedVector2Array([tail-dir*5,head-dir*2+normal*2.5,head+dir,head-dir*2-normal*2.5])
	g.draw_polygon(wake,PackedColorArray([Color("ff7a1600"),Color("ff9c225e"),Color("ffd84494"),Color("ff9c225e")]))
	g.draw_line(tail,head-dir,Kit.GOLD,3)
	g.draw_line(tail+dir*3,head,Color("fff2aa"),1)
	g.draw_line(head-dir*3,head,IVORY,2)

static func hit(g,e):
	var k=e.time/e.life
	var p=e.p+Vector2.UP*22
	g.glow(p,27*k,SUN,k*0.72)
	var v=1.0-k*k
	for i in 8:
		var a=e.angle+0.16+i*TAU/8
		var dir=Vector2.from_angle(a)
		var q=p+dir*v*(e.size+(i%3)*4)
		var hue=IVORY if i%2==0 else EMBER
		g.draw_line(q.round(),(q-dir*(2+6*k)).round(),Color(hue,k),1 if i%2==0 else 2)
	FX.spark(g,p,11*k,Color(SUN,k))
	g.diamond(p.round(),5*k,Color(IVORY,k),true)
