extends RefCounted
const CASTLE=preload("res://art/joint/citadel.png")
const MODEL=preload("res://art/joint/relief.png")
const TEAL=Color("17ebc1")
const MINT=Color("9efde7")
const ORANGE=Color("ff9c32")
const PAPER=Color("f1f6f3")
const DARK=Color("050a0d")
const INK=Color("10191e")
const BRASS=Color("f5d9a1")
const MUTED=Color("96aaa9")
const SCARLET=Color("ff5038")
# Face centers and view widths in a normalized 160 px portrait. No duplicate
# avatar atlas: the same artwork is also used by the profile and equipment UI.
const FACES=[
	[82,34,30],[80,24,30],[75,22,31],[85,17,31],[79,21,32],[88,22,28],[75,21,34],[67,17,34],
	[77,36,34],[80,27,30],[83,40,30],[84,19,32],[81,24,35],[84,24,34],[94,21,29],[82,38,31],
	[78,23,37],[81,22,32],[85,29,34],[81,18,32],[81,35,38],[71,23,34],[87,30,34],[66,21,38],
	[78,31,35],[88,19,32],[81,14,30],[80,18,32],[77,20,33],[88,15,26],[70,26,36],[81,34,32],
	[89,17,32],[94,30,29],[90,16,32],[81,17,32],
	[81,13,26],[96,23,30],[74,32,36],[92,33,40],[80,43,31]
]
var topography:Texture2D

static func face(g,id,box,tint=Color.WHITE):
	var image=g.portraits[g.D.HEROES[id][4]]
	var params=FACES[id]
	var scale_px=float(image.get_width())/160
	var side=params[2]*scale_px
	var crop=Rect2(maxf(0,params[0]*scale_px-side*0.5),maxf(0,params[1]*scale_px-side*0.5),side,side)
	g.draw_texture_rect_region(image,box,crop,tint)

static func emblem(g,pos,r,col):
	for row in 6:
		var t=row/5.0
		var step=r*(0.43-0.065*t)
		for j in row+1:
			var center=pos+Vector2((j-row*0.5)*step,(row-2.5)*r*0.295)
			g.diamond(center,r*(0.24-0.126*t),col,true)

static func gradient(g,box,c1,c2,vertical=false):
	var a=box.position
	var b=box.end
	var points=PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
	var colors=PackedColorArray([c1,c1 if vertical else c2,c2,c2 if vertical else c1])
	g.draw_polygon(points,colors)

static func corners(g,box,c,length=13.0,weight=2.0):
	for i in 4:
		var dx=-1 if i%2 else 1
		var dy=-1 if i>1 else 1
		var p=box.get_center()-box.size*Vector2(dx,dy)*0.5
		g.draw_polyline(PackedVector2Array([p+Vector2(dx*length,0),p,p+Vector2(0,dy*length)]),c,weight,true)

static func lines(g,box,opacity=0.08,step=4):
	for y in range(int(box.position.y),int(box.end.y),step):
		g.rect(box.position.x,y,box.size.x,1,Color(Color.BLACK,opacity))

static func cross(g,p,c,r=6.0,w=1.0):
	g.draw_line(p+Vector2.UP*r,p+Vector2.DOWN*r,c,w,true)
	g.draw_line(p+Vector2.LEFT*r,p+Vector2.RIGHT*r,c,w,true)

static func lock(g,p,r,c):
	g.draw_arc(p+Vector2.UP*r*0.29,r*0.51,PI,TAU,24,c,r*0.24,true)
	for dx in [-1,1]:
		g.draw_line(p+Vector2(dx*r*0.51,-r*0.33),p+Vector2(dx*r*0.51,r*0.1),c,r*0.24,true)
	g.rect(p.x-r*0.83,p.y-r*0.03,r*1.66,r*1.05,c)
	g.draw_circle(p+Vector2.DOWN*r*0.44,r*0.19,DARK)
	g.rect(p.x-r*0.08,p.y+r*0.35,r*0.16,r*0.44,DARK)

static func tower(g,p,r,col,blades=0):
	g.draw_set_transform(p,0,Vector2.ONE*r/32.0)
	g.draw_colored_polygon(PackedVector2Array([Vector2(-16,-29),Vector2(-10,-29),Vector2(-10,-24),Vector2(-4,-24),Vector2(-4,-29),Vector2(4,-29),Vector2(4,-24),Vector2(10,-24),Vector2(10,-29),Vector2(16,-29),Vector2(16,-15),Vector2(10,-10),Vector2(14,14),Vector2(20,20),Vector2(20,24),Vector2(-20,24),Vector2(-20,20),Vector2(-14,14),Vector2(-10,-10),Vector2(-16,-15)]),col)
	g.rect(-23,27,46,5,col)
	g.rect(-15,-15,30,2,DARK)
	g.diamond(Vector2.ZERO,5,DARK,true)
	if blades>0:
		for s in [-1,1]:
			g.draw_line(Vector2(s*30,32),Vector2(-s*30,-21),DARK,11,true)
			g.draw_line(Vector2(s*30,32),Vector2(-s*30,-21),col,5,true)
			g.draw_line(Vector2(s*15,30),Vector2(s*28,16),col,4,true)
	if blades>1:
		g.draw_arc(Vector2.ZERO,38,0.52,2.44,32,Color(col,0.5),1.4,true)
		g.draw_arc(Vector2.ZERO,38,3.66,5.58,32,Color(col,0.5),1.4,true)
	g.draw_set_transform(Vector2.ZERO)

static func count(stats):
	return int(stats.started>0)+int(stats.cleared>=10)+int(stats.wins>0)+int(stats.highest>=9)+int(stats.full_party>0)+int(stats.rescues>0)

static func trophy(g,box,stats,hot):
	var p=box.get_center()
	g.plate(box,Color("163330",0.97) if hot else Color(DARK,0.88),9)
	g.draw_rect(box.grow(-2),Color(TEAL if hot else PAPER,0.36),false,1)
	tower(g,Vector2(box.position.x+35,p.y-2),16,PAPER)
	g.label("成就统计",box.position.x+65,p.y+7,21,PAPER,true)
	g.mid("%d/6"%count(stats),box.end.x-31,p.y+6,15,BRASS,true)

static func strip(g,rect,col,opacity):
	for i in int(rect.size.x/9):
		var p=rect.position+Vector2(9*i,0)
		g.draw_line(p,p+Vector2(-6,rect.size.y),Color(col,opacity),3,true)

static func seal(g,box,text,hot=false,c=TEAL,disabled=false,plus=false):
	var col=Color("516364") if disabled else c
	var p=box.get_center()
	if not disabled:g.glow(p,box.size.x*0.63,col,0.22 if hot else 0.1)
	g.plate(box.grow(2),Color(col,0.57),10)
	g.plate(box,col.lightened(0.16) if hot else col,10)
	g.rect(box.position.x+4,box.position.y+3,box.size.x-17,2,Color(PAPER,0.47))
	var mark=Vector2(box.position.x+34,p.y)
	g.draw_rect(Rect2(mark-Vector2(13,13),Vector2(26,26)),DARK,false,3)
	if disabled:lock(g,mark-Vector2(0,1),9,DARK)
	elif plus:cross(g,mark,DARK,8,3)
	else:
		g.draw_polyline(PackedVector2Array([mark+Vector2(-7,0),mark+Vector2(-2,6),mark+Vector2(9,-7)]),DARK,3.5,true)
	g.mid(text,p.x+14,p.y+10,27,DARK,true)
	strip(g,Rect2(box.end-Vector2(36,13),Vector2(32,11)),DARK,0.5)

static func scene(g,t):
	g.draw_texture_rect(CASTLE,g.SCREEN,false)
	gradient(g,Rect2(0,0,1280,185),Color(Color.BLACK,0.42),Color(Color.BLACK,0),true)
	gradient(g,Rect2(0,442,1280,278),Color(Color.BLACK,0),Color(Color.BLACK,0.74),true)
	for i in 48:
		var p=Vector2(fposmod(137*i+21*sin(t*0.6+i),1280),710-fposmod(173*i+t*(8+i%17),590))
		var alpha=sin((710-p.y)*PI/590.0)
		g.rect(p.x,p.y,1+i%2,2+i%2,Color(ORANGE,alpha*0.68))
		if i%4==0:g.glow(p,11,SCARLET,0.5*alpha)

static func portal(g,u):
	g.draw_rect(g.SCREEN,Color("d0d1cf"))
	gradient(g,Rect2(0,0,1280,580),Color("ededeb"),Color("b7baba"),true)
	for x in range(40,1280,100):
		g.rect(x,0,1,586,Color(INK,0.045))
		for y in range(70,586,100):cross(g,Vector2(x,y),Color(INK,0.24),3)
	g.rect(125,86,1030,482,Color("768080",0.24))
	var box=u.MAIN
	for i in range(9,0,-1):
		g.draw_rect(Rect2(box.position+Vector2(0,6),box.size).grow(i*1.9),Color(DARK,0.038))
	var crop=Rect2(0,51,1672,640)
	g.draw_texture_rect_region(CASTLE,box,crop)
	gradient(g,box,Color(DARK,0.94),Color(DARK,0.03))
	gradient(g,Rect2(94,116,383,418),Color(DARK,0.56),Color(DARK,0.0))
	g.draw_rect(box,Color(PAPER,0.54) if u.hover==u.PANEL else Color(DARK,0.5),false,1.4)
	emblem(g,Vector2(268,209),68,BRASS)
	g.mid("J O I N T    O P E R A T I O N",268,294,18,Color("ff7053"),true)
	g.mid("联合行动：破阵",268,355,38,PAPER,true)
	g.mid("陷阵协议    /    2 — 4 人联机",268,389,17,Color("bbbdb8"))
	trophy(g,u.TROPHY_BOX,g.joint.stats,u.hover==u.MEDALS)
	var entry=Rect2(938,452,210,52)
	g.plate(entry,Color(TEAL,0.94) if u.hover==u.PANEL else Color("313534",0.92),7)
	g.draw_circle(Vector2(967,478),5,INK if u.hover==u.PANEL else TEAL)
	g.mid("同盟模拟开放中",1047,485,19,INK if u.hover==u.PANEL else PAPER,true)
	g.mid("//  JOINT  OPERATION    —    BREAKTHROUGH",640,558,12,INK,true)

func prepare():
	var map=Image.create(740,580,false,Image.FORMAT_RGBA8)
	var surface=FastNoiseLite.new()
	surface.seed=2475
	surface.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	surface.frequency=0.009
	surface.fractal_octaves=5
	var heights=surface.get_image(740,580,false,false,false)
	for y in range(0,580,2):
		for x in range(0,740,2):
			var dir=(Vector2(x,y)-Vector2(365,290))/Vector2(355,267)
			var distance=dir.length()
			if distance>1.06:continue
			var val=heights.get_pixel(x,y).r+0.24-distance*0.39
			var a=clampf((val-0.45)*2.4,0.0,0.42)
			if val>=0.47 and fmod(val,0.065)<0.009:a+=0.16
			if absf(val-0.458)<0.014:a+=0.28
			if a>0:
				a*=smoothstep(1.07,0.8,distance)
				map.set_pixel(x,y,Color(0.08,0.66,0.52,a))
				map.set_pixel(x+1,y,Color(0.04,0.68,0.56,a*0.82))
				map.set_pixel(x,y+1,Color(0,0.64,0.49,a*0.72))
	topography=ImageTexture.create_from_image(map)

static func base(g):
	g.draw_rect(g.SCREEN,Color("06090b"))
	gradient(g,Rect2(0,0,1280,208),Color("161b1f"),Color("070b0e"),true)
	gradient(g,Rect2(0,520,1280,200),Color(DARK,0),Color("090f12"),true)
	for i in 320:g.rect(i*4,0,1,720,Color(Color.WHITE,0.025))
	for x in range(32,1280,96):
		for y in range(94,720,96):cross(g,Vector2(x,y),Color(PAPER,0.08),3)

func radar(g,t,active=true):
	var p=Vector2(374,378)
	g.glow(p,373,TEAL,0.09)
	if topography!=null:g.draw_texture(topography,p-Vector2(370,290),Color(PAPER,0.87))
	for i in range(-8,9):
		var x=p.x+42*i
		var y=p.y+42*i
		g.rect(x,103,1,542,Color(TEAL,0.09 if i%2 else 0.15))
		if abs(i)<7:g.rect(38,y,669,1,Color(TEAL,0.13))
	for radius in [66,127,195,254]:
		g.draw_arc(p,radius,0,TAU,160,Color(TEAL,0.34 if radius!=127 else 0.68),2 if radius==127 else 1,true)
	for j in 120:
		var dir=Vector2.from_angle(TAU*j/120)
		var big=j%10==0
		g.draw_line(p+dir*257,p+dir*(268 if big else 261),Color(TEAL,0.65 if big else 0.3),1.7 if big else 1,true)
	var angle=fposmod(t*1.28-1.19,TAU)
	for i in 72:
		var a=angle-0.017*i
		var points=PackedVector2Array([p,p+Vector2.from_angle(a)*253,p+Vector2.from_angle(a-0.0174)*253])
		g.draw_colored_polygon(points,Color(TEAL,0.38*pow(1-i/72.0,2)))
	var tip=p+Vector2.from_angle(angle)*297
	for width in [16,8,4,2]:
		g.draw_line(p,tip,Color(TEAL,1.75/width),width,true)
	cross(g,p,TEAL,13,3)
	for i in 5:
		var pt=p+Vector2.from_angle(i*2.23+0.2)*[166,204,117,231,84][i]
		var hit=exp(-2.3*fposmod(angle-p.angle_to_point(pt),TAU))
		var color=ORANGE if i==1 else TEAL
		g.glow(pt,18+27*hit,color,0.31+hit*0.68)
		g.diamond(pt,4+hit*3,color,true)
		g.draw_arc(pt,7+24*(1-hit),0,TAU,42,Color(color,0.16+0.69*hit),1.3,true)
	corners(g,Rect2(35,102,676,548),Color(TEAL,0.33),18,1.5)
	g.label("SCANNING   /   %03d°"%roundi(rad_to_deg(angle)),53,133,15,Color(TEAL,0.82),true)
	g.label("XZ – 04     •     "+("ALLIANCE" if active else "STANDBY"),522,631,13,Color(TEAL,0.7),true)
	lines(g,Rect2(37,103,670,546),0.13,3)
