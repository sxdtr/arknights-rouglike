extends "res://scripts/sui_strokes.gd"

const Blades=preload("res://scripts/sui_blades.gd")
const AURA=4.0*D.BODY
const AMBER=Color("ffb72c")
const YELLOW=Color("ffeb73")
const SKY=Color("75eaff")
const BLUE=Color("2162ef")
const GUARD_TIME=3.0
const IRON_TIME=10.0

# Pale floating blade behind the shoulder. The short red blade remains
# separate, including during the attack and recovery frames.
static var pale=Blades.shapes([
	["172133", -10,-2, -7,-4, -3,-3, 5,-3, 8,-6, 16,-4, 22,-6, 51,-4, 61,-2, 66,0, 55,4, 23,5, 19,3, 13,6, 9,4, 6,7, 4,3, -9,3],
	["727585", -9,-2, -6,-3, 6,-2, 7,2, -9,2],
	["f5efe0", -9,-1, -5,-2, -5,1, -8,2],
	["b73730", -4,-1, 5,-1, 5,1, -4,1],
	["6c818c", 10,-2, 16,-2, 23,-5, 54,-3, 64,0, 52,3, 23,4, 17,1, 12,4],
	["d2dfdd", 20,-3, 23,-5, 53,-3, 63,0, 49,0, 26,-2],
	["fffee9", 24,-4, 48,-3, 38,-2, 26,-2],
	["93abab", 18,0, 33,-1, 54,0, 61,1, 43,3, 23,3],
	["edfffc", 22,1, 52,1, 63,0, 53,3, 24,4],
	["3d535d", 16,0, 24,-2, 49,-1, 33,0, 26,1, 23,-1, 21,1],
	["b5fff4", 39,-2, 50,-2, 51,-1, 44,-1],
	["edf0e4", 4,-2, 8,-5, 13,-4, 16,-1, 13,2, 11,5, 7,3, 5,5],
	["95b8ad", 5,-1, 11,-4, 17,-2, 23,-3, 19,0, 13,1, 13,4, 9,3],
	["335665", 7,0, 11,-2, 17,-1, 13,0, 11,3],
	["e04c31", 7,0, 10,-2, 13,0, 10,2],
	["fff4b2", 8,0, 10,-1, 11,1, 9,1]
])

static func long_blade(g,at,angle,face,scale_px,t,blue):
	g.draw_set_transform(at.round(),angle*face,Vector2(face,1)*scale_px)
	for layer in pale:g.draw_colored_polygon(layer[1],layer[0])
	for i in 6:
		var p=Vector2(14+(i*19)%41,(5.0+sin(t*3+i)*1.4)*(1 if i%2 else -1))
		g.diamond(p,1.35 if i%3 else 2.25,Color("b7dad4",0.87),true)
	if blue:
		g.glow(Vector2(35,0),30,BLUE,0.56)
		g.draw_line(Vector2(15,2),Vector2(61,1),SKY,2)
		for i in 6:
			var base=Vector2(11+8*i,0)
			var height=8+5*sin(13*t+2*i)
			fleck(g,base+Vector2(-2,-height*0.33),Vector2(-5,-height),4,Color(BLUE,0.71))
			fleck(g,base,Vector2(-4,-height*0.8),2.7,Color(SKY,0.89))
	g.draw_set_transform(Vector2.ZERO)

static func swinging(g):
	return g.sui!=null and g.selected==D.NIAN and g.sui.swinging and g.motion.phase<1.0 and not g.sui.blocking(g)

static func behind(g,feet,face,height,battle):
	if battle and swinging(g):return
	var t=g.clock if g.smooth_camera else 0.0
	var scale_px=height/84.0
	var p=feet+Vector2(2*face,-31+1.2*sin(t*3))*scale_px
	long_blade(g,p,-0.74,face,scale_px,t,false)

static func swing(g,feet,face,scale_px,hand,frame,t):
	var back=frame==5
	var axis=(g.motion.direction*Vector2(face,1)).angle()
	var theta=PI+0.92 if back else axis+lerpf(-0.68,0.71,smoothstep(0.18,0.79,g.motion.phase))
	var at=feet+hand*Vector2(face,1)*scale_px
	long_blade(g,at,theta,face,scale_px,t,g.buffs[0]>0)

static func raise_shield(g,texture,region,t):
	var up=smoothstep(0.0,0.17,GUARD_TIME-g.buffs[1])
	var q=Vector2(22+11*up,-18-12*up)
	var r=19.5+7*up
	var size=Vector2(region.size.x/region.size.y,1)*r*2
	g.glow(q,r*1.9,AMBER,0.85)
	g.glow(q,r*1.52,YELLOW,0.77)
	g.draw_texture_rect_region(texture,Rect2(q-size*0.5,size),region,Color(1.27,1.18,0.65))
	g.draw_circle(q,r*0.86,Color(YELLOW,0.14+0.04*sin(6*t)))
	g.draw_arc(q,r*0.88,0,TAU,36,Color(AMBER,0.78),1.4,true)
	for i in 6:
		var a=TAU*i/6+t*0.67
		var p=q+Vector2.from_angle(a)*r
		g.draw_arc(q,r,a-0.27,a+0.27,10,Color(YELLOW,0.9),1.65,true)
		g.glow(p,11,AMBER,0.69)
		star(g,p,3.4,4.8,-0.12,LIGHT)
	for side in [-1,1]:
		var p=q+Vector2(side*5.3,-1.3)
		g.glow(p,9,YELLOW,0.82)
		g.draw_line(p-Vector2(2,side),p+Vector2(2,side),LIGHT,1.25)

static func sweep(g,f,k):
	var age=1.0-k
	var hot=f.boost
	var main=BLUE if hot else Color("c14e45")
	var edge=SKY if hot else Color("ffcc98")
	var tail=0.72*smoothstep(0.48,1,age)
	var start=f.angle+f.face*f.half_angle*(2.0*tail-1.0)
	var span=f.face*2.0*f.half_angle*(0.16+smoothstep(0,0.43,age)*0.84-tail)
	var p=f.p+Vector2.UP*9
	var r=f.size
	var a=smoothstep(0,0.34,k)
	ribbon(g,p,r+5,start,span,30,Color(main,0.31*a))
	ribbon(g,p,r,start,span,18,Color(main,0.91*a))
	ribbon(g,p,r-1,start,span,5,Color(edge,0.98*a))
	ribbon(g,p,r-1,start,span,2.3,Color(LIGHT,a))
	ribbon(g,p,r-24,start+span*0.11,span*0.82,3.5,Color(edge,a*0.75))
	for i in (18 if hot else 7):
		var u=(i+0.5)/18.0 if hot else (i+0.5)/7.0
		var v=Vector2.from_angle(start+span*u)
		var point=p+v*(r-11-6*sin(3.7*i))-Vector2.DOWN*age*16
		var h=11+8*sin(i*4.77+age*6)
		var wind=-v.orthogonal()*f.face*7+Vector2.UP*h
		if hot:
			g.glow(point,19,BLUE,0.48*a)
			fleck(g,point,wind*1.22,6,Color(BLUE,0.73*a))
			fleck(g,point,wind*0.78,3,Color(SKY,0.79*a))
		var q=point+wind*(0.4+age)
		g.diamond(q,3.5 if i%3==0 else 1.8,Color(edge,a),true)

const TABLETS=8

# The glowing tablets are decorations, independent of the melee cone.
static func iron(g):
	var t=clock(g)
	var a=smoothstep(0,0.28,IRON_TIME-g.buffs[2])*smoothstep(0,0.25,g.buffs[2])
	if a<0.01:return
	for i in TABLETS:
		var v=Vector2.from_angle(i*TAU/TABLETS)
		var p=g.player+v*AURA
		if not g.FIELD.grow(-10).has_point(p):continue
		var pulse=0.72+0.24*sin(t*2.6+i*2.2)
		var q=p+Vector2.UP*(9+sin(t*2.6+i)*2.0)
		g.glow(q,33,GOLD,pulse*a*0.55)
		shaft(g,p,Vector2.UP*51,8,Color(YELLOW,pulse*0.38*a))
		g.draw_line(q-Vector2(0,13),q+Vector2(0,13),Color(GOLD,0.88*a),10)
		g.draw_line(q-Vector2(0,12),q+Vector2(0,12),Color("261e26",0.96*a),8)
		g.draw_line(q-Vector2(0,11),q-Vector2(0,3),Color("ba432d",a),6)
		g.draw_line(q-Vector2(0,14),q-Vector2(0,30),Color(LIGHT,0.72*a*pulse),1)
		g.draw_line(p+Vector2.DOWN*3,p+Vector2.DOWN*16,Color(GOLD,a*pulse),1)
		star(g,q-Vector2(0,13),6,3,-1.55,Color(LIGHT,a*pulse))
		for j in 2:
			var u=fposmod(t*0.73+i*0.63+j*0.5,1.0)
			var x=q+Vector2((6+sin(i+u*5)*2)*(1 if j else -1),13-42*u)
			fleck(g,x,Vector2(1,-6),0.8,Color(LIGHT,a*sin(PI*u)))

static func operator(g):
	var p=g.player+Vector2.UP*18
	var t=clock(g)
	if g.buffs[2]>0:
		var pulse=0.92+sin(4.0*t)*0.08
		for i in [-1,0,1]:
			var q=p+Vector2(14*i,8*abs(i)+5)
			var hex=PackedVector2Array()
			for j in 6:hex.append(q+Vector2.from_angle(j*TAU/6)*8.8)
			g.glow(q,18,AMBER,0.49*pulse)
			g.draw_colored_polygon(hex,Color(YELLOW,0.23*pulse))
			hex.append(hex[0])
			g.draw_polyline(hex,Color(AMBER,0.66),3.2,true)
			g.draw_polyline(hex,Color("fff9ae",pulse),1.35,true)
			g.draw_line(hex[3],hex[4],LIGHT,1.8,true)
		return
	var guard=g.sui.blocking(g)
	var n=g.sui.guards if guard else g.sui.progress
	for i in n:
		var q=p+Vector2(42,32)*Vector2.from_angle(t*1.6+i*TAU/n)
		g.diamond(q,8,DARK,true)
		g.diamond(q,7,GOLD if guard else g.tint)
		g.diamond(q,3,LIGHT,true)
