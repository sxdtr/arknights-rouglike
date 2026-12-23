extends RefCounted
## Terminal artwork, landing page and the medal case share only the same emblem.
const Impact=preload("res://scripts/crossline/impact.gd")
const Mark=preload("res://scripts/cc_marks.gd")
const Settings=preload("res://scripts/settings_view.gd")
const Art=preload("res://scripts/joint/art.gd")
const PCB=preload("res://art/crossline/pcb.svg")
const CARDS=preload("res://art/crossline/cards.svg")
const IVORY=preload("res://art/crossline/ivory.svg")
const ONYX=preload("res://art/crossline/onyx.svg")
const WHITE=Color("ffffff")
const INK=Color("0b0b0b")
const DIM=Color("bebebe")
const TRACE_PATHS=[
	[Vector2(0,10),Vector2(22,10),Vector2(30,18),Vector2(55,18),Vector2(108,71),Vector2(108,91)],
	[Vector2(295,0),Vector2(295,31),Vector2(263,63),Vector2(263,98),Vector2(244,117)],
	[Vector2(0,314),Vector2(48,314),Vector2(53,309),Vector2(147,309),Vector2(163,293),Vector2(185,293)],
	[Vector2(0,655),Vector2(23,655),Vector2(48,680),Vector2(88,680),Vector2(125,643)],
	[Vector2(283,720),Vector2(283,681),Vector2(311,653)]
]
var headline:FontVariation
var white_fade:GradientTexture2D
var triangles=[]
var grid_extent=Vector2.ZERO
var grid_lines=[]

static func cards(g,center,width,c):
	var size=Vector2(width,width*340.0/370)
	g.draw_texture_rect(CARDS,Rect2(center-size*.5,size),false,c)

static func viewport(g):
	return Rect2(-g.touch.margin,g.SCREEN.size+2*g.touch.margin)

func prepare_cover():
	if headline!=null:return
	headline=FontVariation.new()
	headline.base_font=preload("res://art/fonts/NotoSansSC-UI.ttf")
	var weight=TextServerManager.get_primary_interface().name_to_tag("weight")
	headline.variation_opentype={weight:800}
	headline.spacing_glyph=1

func cover(g,u,frame):
	prepare_cover()
	var r=u.MAIN
	var t=u.motion_time if g.smooth_camera else 0.0
	g.draw_rect(viewport(g),Color("101010"))
	g.draw_rect(r,Color.BLACK)
	g.draw_set_transform(r.position,0,Vector2(r.size.x/1280.0,r.size.y/720.0))
	g.draw_texture_rect(PCB,Rect2(0,0,320,720),false,Color(WHITE,.29))
	traces(g,t)
	g.draw_set_transform(Vector2.ZERO)
	g.glow(Vector2(780,320),375,WHITE,.16)
	g.rect(155,203,44,4,WHITE)
	g.rect(204,203,44,4,Color(WHITE,.23))
	Impact.word(g,Vector2(304,245),298.0)
	g.draw_string(headline,Vector2(152,340),u.MODE_NAMES[u.mode],HORIZONTAL_ALIGNMENT_LEFT,-1,72,WHITE)
	g.label("卡牌对战",156,396,22,DIM,true)
	for i in 7:g.rect(266+8*i,383,3,11,Color(WHITE,.5))
	pair(g,Vector2(782,322+sin(t*1.4)*3),218,t)
	var hot=u.hover==u.PANEL
	g.plate(u.DEPLOY,WHITE if hot else Color("e7e7e7"))
	g.label("进入牌局",932,470,25,INK,true)
	g.arrow(Vector2(1100+(3 if hot else 0),460),1,INK,10)
	g.draw_rect(r,Color(WHITE,.36),false,1)
	frame.call(g,r.grow(3),WHITE)

static func traces(g,t):
	if t<=0:return
	for i in TRACE_PATHS.size():
		var d=fposmod(t*(79+i*5)+i*153,437.0)
		var path=TRACE_PATHS[i]
		for j in range(1,path.size()):
			var gap=path[j]-path[j-1]
			var length=gap.length()
			if d>0 and d<length+22:
				var tip=path[j-1]+gap*clampf(d/length,0,1)
				var tail=path[j-1]+gap*clampf((d-22)/length,0,1)
				g.draw_line(tail,tip,Color(WHITE,.85),1.5,true)
				if d<=length:
					g.glow(tip,10,WHITE,.4)
					g.draw_circle(tip,1.75,WHITE)
			d-=length

static func background(g,t,amount=1.0):
	var area=viewport(g)
	g.draw_rect(area,Color.BLACK)
	var board_size=Vector2(area.size.x*.25,area.size.y)
	g.draw_set_transform(area.position,0,board_size/Vector2(320,720))
	g.draw_texture_rect(PCB,Rect2(0,0,320,720),false,Color(WHITE,.84*amount))
	if amount>=1:traces(g,t)
	g.draw_set_transform(Vector2.ZERO)

func prepare_drift():
	white_fade=GradientTexture2D.new()
	white_fade.width=4
	white_fade.height=384
	white_fade.fill_to=Vector2.DOWN
	var ramp=Gradient.new()
	ramp.offsets=PackedFloat32Array([0,.24,.5,.7,.84,.94,1])
	ramp.colors=PackedColorArray([Color(WHITE,0),Color(WHITE,.012),Color(WHITE,.057),
		Color(WHITE,.135),Color(WHITE,.237),Color(WHITE,.363),Color(WHITE,.51)])
	white_fade.gradient=ramp
	# A private seed keeps the movement repeatable without advancing gameplay RNG.
	var rng=RandomNumberGenerator.new()
	rng.seed=7093
	for i in 88:
		var near=i%5==0
		triangles.append({
			"x":(.5+i+rng.randf_range(-.42,.42))/88.0,
			"phase":rng.randf(),"life":rng.randf_range(3.6,7.2),
			"drift":rng.randf_range(-14,14),"angle":rng.randf_range(-.46,.46),
			"rise":rng.randf_range(.8,1.0) if near else rng.randf_range(.53,1.0),
			"size":rng.randf_range(6,10) if near else rng.randf_range(2.5,6),
			"alpha":rng.randf_range(.32,.84),"hollow":i%6==0
		})

func drift(g,t):
	if white_fade==null:prepare_drift()
	var area=viewport(g)
	var left=area.position.x+area.size.x*.25
	var span=area.end.x-left
	var height=area.size.y*.292
	var floor_y=area.end.y
	var rect=Rect2(left,floor_y-height,span,height)
	g.draw_texture_rect(white_fade,rect,false)
	# Feather the join with the circuit board. Nothing is drawn under its traces.
	Art.gradient(g,Rect2(rect.position,Vector2(span*.15,height)),Color.BLACK,Color(Color.BLACK,0))
	for spark in triangles:
		var age=fposmod(t/spark.life+spark.phase,1.0)
		var y=floor_y+spark.size-(height*spark.rise+spark.size)*age
		var x=left+spark.x*span+spark.drift*sin(age*PI*1.5)
		var alpha=spark.alpha*smoothstep(.01,.16,age)*(1-smoothstep(.39,1.0,age))
		alpha*=smoothstep(left+spark.size,left+span*.12,x)
		if alpha<.012:continue
		var c=Color("c8c8c8",alpha)
		var size=spark.size*(1-.35*age)
		var direction=Vector2.UP.rotated(spark.angle+spark.drift*.035*age)*size
		var a=Vector2(x,y)+direction
		var b=Vector2(x,y)+direction.rotated(TAU/3)
		var d=Vector2(x,y)+direction.rotated(-TAU/3)
		if spark.hollow:
			g.draw_polyline(PackedVector2Array([a,b,d,a]),c,1.05,true)
		else:
			g.draw_colored_polygon(PackedVector2Array([a,b,d]),c)
			g.draw_polyline(PackedVector2Array([a,b,d,a]),Color(c,alpha*.58),.6,true)

static func trophy(g,p,c,k=1.0):
	g.draw_set_transform(p,0,Vector2.ONE*k)
	Mark.path(g,[-12,-15,12,-15,12,-6,9,3,3,8,-3,8,-9,3,-12,-6,-12,-15],c)
	Mark.path(g,[-11,-10,-18,-10,-18,-4,-14,1,-9,2],c,2.7)
	Mark.path(g,[11,-10,18,-10,18,-4,14,1,9,2],c,2.7)
	g.draw_rect(Rect2(-2,5,4,10),c)
	g.draw_rect(Rect2(-10,13,20,3),c)
	g.draw_set_transform(Vector2.ZERO)

static func pair(g,p,width,t):
	for front in [false,true]:
		var angle=deg_to_rad(-10 if front else 17)+sin(t*1.2)*.014
		var x=(-.27 if front else .29)*width
		g.draw_set_transform(p+Vector2(x,3 if front else -6),angle)
		var r=Rect2(-width/2,-width*.717,width,width*1.433)
		g.draw_rect(Rect2(r.position+Vector2(4,5),r.size),Color(Color.BLACK,.47))
		g.draw_texture_rect(IVORY if front else ONYX,r,false)
	g.draw_set_transform(Vector2.ZERO)

static func button(g,r,hot):
	g.draw_rect(r,WHITE if hot else Color("101010",.97))
	if not hot:g.draw_rect(r,Color("7d7d7d"),false,1.35)

static func toast(g,text,cy=664):
	var width=g.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+54
	var r=Rect2(640-width/2,cy-23,width,46)
	g.draw_rect(r,Color("141414",.99))
	g.draw_rect(r,Color("696969"),false,1)
	g.mid(text,640,cy+6,18,WHITE,true)

# Cache the projected grid with a per-vertex fade. Keep all strokes to the right of
# x=320, including the one-pixel antialias fringe on the leftmost rays.
func grid_line(a:Vector2,b:Vector2,alpha:float):
	var points=PackedVector2Array()
	var colors=PackedColorArray()
	var steps=ceili(a.distance_to(b)/16.0)
	for i in steps+1:
		var p=a.lerp(b,float(i)/steps)
		var fade=smoothstep(320,440,p.x)*(1.0-smoothstep(grid_extent.x-185,grid_extent.x,p.x))
		fade*=smoothstep(315,374,p.y)*(1.0-smoothstep(grid_extent.y-130,grid_extent.y,p.y))
		points.append(p)
		colors.append(Color(WHITE,alpha*fade))
	grid_lines.append([points,colors])

func prepare_grid(edge:Vector2):
	grid_extent=edge
	grid_lines.clear()
	var start_y=315.0
	var horizon=224.0
	var slope=.29
	var near=start_y-horizon
	var far=edge.y-horizon
	# Equal intervals in depth project to progressively wider gaps below.
	for i in range(1,15):
		var y=horizon+1.0/lerpf(1.0/near,1.0/far,i/15.0)
		grid_line(Vector2(322,roundf(y)+.5),Vector2(edge.x,roundf(y)+.5),.078)
	for i in range(-floori(318/(near*slope)),floori((edge.x-640)/(near*slope))+1):
		var dx=i*slope
		var length=far
		if i<0:length=minf(far,-318.0/dx)
		if i>0:length=minf(far,(edge.x-640)/dx)
		if length>near:
			grid_line(Vector2(640+near*dx,start_y),Vector2(640+length*dx,horizon+length),.086)

func chessboard(g):
	var edge=viewport(g).end
	if grid_extent!=edge:prepare_grid(edge)
	for line in grid_lines:g.draw_polyline_colors(line[0],line[1],1.0,true)
	var center=Vector2(640,491)
	Impact.stamp(g,center,336.0,Color(WHITE,.065))
	for x in [-1,1]:
		for y in [-1,1]:
			var p=center+Vector2(193*x,173*y)
			g.rect(p.x-4,p.y,8,1,Color(WHITE,.18))
			g.rect(p.x,p.y-4,1,8,Color(WHITE,.18))

static func terminal_strip(g,u,focus):
	var tint=Color(WHITE,.55)
	g.label("// CROSSLINE PROTOCOL",886,47,13,tint)
	var version=str(ProjectSettings.get_setting("application/config/version","")).trim_prefix("v")
	g.label("v"+version,1043,47,13,tint,false,112,HORIZONTAL_ALIGNMENT_RIGHT)
	g.draw_circle(Vector2(1174,42),3,WHITE,true,-1,true)
	g.label("READY",1186,47,13,Color(WHITE,.85),true,52,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(886,62,352,1,Color(WHITE,.24))
	for x in [886,1237]:g.rect(x,58,1,5,tint)
	for id in [u.CODEX,u.RECORDS,u.SETTINGS]:
		var r=u.BUTTONS[id]
		var active=focus==id
		var c=INK if active else Color("dedede")
		g.draw_rect(r,WHITE if active else Color("0b0b0b"))
		if not active:g.draw_rect(r,Color(WHITE,.35),false,1)
		var p=r.get_center()-Vector2(42 if id==u.CODEX else 24,0)
		match id:
			u.CODEX:
				for side in [-1,1]:
					var d=Vector2(side*10,0)
					g.draw_polyline(PackedVector2Array([p+Vector2(0,9),p+d+Vector2(0,6),p+d-Vector2(0,9),p-Vector2(0,6),p+Vector2(0,9)]),c,1.65,true)
			u.RECORDS:
				for i in 3:
					var height=[9,19,14][i]
					g.rect(p.x-9+7*i,p.y+9-height,4,height,c)
			u.SETTINGS:Settings.icon(g,Settings.MASTER,p,c)
		g.label(u.LABELS[id][0],p.x+20,p.y+6,17,c,true)

func home(g,u):
	background(g,u.clock)
	chessboard(g)
	drift(g,u.clock)
	Impact.stamp(g,Vector2(640,145),133.0)
	Impact.word(g,Vector2(640,243),315.0)
	g.mid("明日方舟：纵横策略",640,292,31,WHITE,true)
	var focus=g.terminal.crossline.highlight(g,u.focus)
	terminal_strip(g,u,focus)
	for i in [u.MEDALS,u.DECK,u.PLAY,u.BACK]:
		var r=u.BUTTONS[i]
		var hot=i==focus
		var c=INK if hot else WHITE
		var sub=Color("444444") if hot else DIM
		var p=r.get_center()
		button(g,r,hot)
		if i==u.DECK:
			g.mid(u.LABELS[i][0],p.x,r.position.y+52,26,c,true)
			g.mid(u.LABELS[i][1],p.x,r.position.y+78,14,sub)
			pair(g,p+Vector2(0,40),103 if hot else 99,u.clock if hot else 0.0)
		elif i==u.MEDALS:
			trophy(g,p+Vector2(-71,0),c,1.04)
			g.label(u.LABELS[i][0],p.x-29,p.y,26,c,true)
			g.label(u.LABELS[i][1],p.x-29,p.y+24,15,sub)
		else:
			g.label(u.LABELS[i][0],r.position.x+33,p.y,26,c,true)
			g.label(u.LABELS[i][1],r.position.x+34,p.y+24,15,sub)
			var sign_x=1 if i==u.PLAY else -1
			var end=Vector2(r.end.x-41,p.y)
			g.arrow(end,sign_x,c,11)
			g.draw_line(end-Vector2(sign_x*24,0),end+Vector2(sign_x*5,0),c,3,true)

static func back_button(g,r,hot):
	button(g,r,hot)
	var c=INK if hot else WHITE
	var p=r.get_center()
	g.arrow(p-Vector2(32,0),-1,c,9)
	g.draw_line(p-Vector2(36,0),p-Vector2(13,0),c,2.7,true)
	g.label("返回",p.x+1,p.y+7,20,c,true)

static func emblem(g,i,p,width,c):
	var k=width/38.0
	match i:
		0:Impact.stamp(g,p,width*.91,c)
		1:cards(g,p,width,c)
		2:Mark.glyph(g,"broken_shield",p,c,k)
		3:
			g.draw_set_transform(p,0,Vector2.ONE*k)
			Mark.path(g,[0,-12,14,11,-14,11,0,-12],c,2.4)
			for a in [Vector2(0,-12),Vector2(14,11),Vector2(-14,11)]:
				g.draw_circle(a,5.2,c)
				g.draw_circle(a,2.1,INK)
			g.draw_set_transform(Vector2.ZERO)
		4:
			g.draw_set_transform(p,0,Vector2.ONE*k)
			Mark.path(g,[-17,-12,17,-12,17,12,-17,12,-17,-12],c,2.8)
			Mark.path(g,[-17,-10,0,3,17,-10],c,2.5)
			g.draw_set_transform(Vector2.ZERO)
		5:trophy(g,p,c,k)

static func medal(g,i,p,lit,t):
	var c=WHITE if lit else Color("929292")
	g.glow(p,192,WHITE,.095 if lit else .035)
	for r in [115,121,133]:
		g.draw_arc(p,r,0,TAU,144,Color(c,.52 if r==121 else .23),1,true)
	for j in 60:
		var ray=Vector2.from_angle(j*TAU/60)
		var long_tick=j%5==0
		g.draw_line(p+ray*122,p+ray*(132 if long_tick else 126),Color(c,.85 if long_tick else .33),2 if long_tick else 1,true)
	for j in 4:
		var phase=PI*.5*j+t*.12
		g.draw_arc(p,138,phase,phase+PI*.17,20,c,2,true)
		g.diamond(p+Vector2.from_angle(j*PI/2)*109,5,c,true)
	g.diamond(p,98,c)
	g.diamond(p,89,Color(c,.45))
	emblem(g,i,p,70,c)

static func status(g,p,lit,c):
	var cut=WHITE if c==INK else INK
	if lit:
		g.draw_circle(p,14,c)
		g.draw_polyline(PackedVector2Array([p+Vector2(-7,-1),p+Vector2(-2,5),p+Vector2(7,-5)]),cut,2.8,true)
	else:
		g.draw_arc(p+Vector2.UP*3,6,PI,TAU,16,c,2.4,true)
		g.draw_rect(Rect2(p-Vector2(10,3),Vector2(20,14)),c)
		g.draw_circle(p+Vector2.DOWN*4,2,cut)

func achievements(g,u):
	background(g,0,.27)
	var focus=g.terminal.crossline.highlight(g,u.focus)
	var pick=focus-u.ROW if focus>=u.ROW else u.selected
	var book=u.records
	var lit=book.unlocked(pick)
	var entry=book.GOALS[pick]
	back_button(g,u.RETURN,focus==u.BACK)
	g.label("成就",546,81,34,WHITE,true)
	g.label("Achievements",636,81,19,DIM)
	g.label("已解锁   %02d  /  %02d"%[book.total(),book.GOALS.size()],970,81,18,DIM,true,231,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(546,109,655,2,Color("454545"))
	g.rect(546,109,655.0*book.total()/book.GOALS.size(),2,WHITE)
	medal(g,pick,Vector2(286,307),lit,u.clock)
	g.mid(entry[1],286,511,32,WHITE,true)
	g.mid(entry[2],286,553,18,DIM)
	g.mid("已解锁" if lit else "未解锁",286,605,17,WHITE if lit else DIM,true)
	for i in book.GOALS.size():
		var r=u.row_box(i)
		var active=i==pick
		var done=book.unlocked(i)
		var cy=r.get_center().y
		var c=INK if active else (WHITE if done else DIM)
		g.draw_rect(r,WHITE if active else Color("141414"))
		emblem(g,i,Vector2(593,cy),33,c)
		g.label(book.GOALS[i][1],643,cy+7,21,c,true)
		g.label("%d  /  %d"%[book.count[i],book.GOALS[i][3]],938,cy+6,17,c,true,159,HORIZONTAL_ALIGNMENT_RIGHT)
		status(g,Vector2(1151,cy),done,c)
	if book.save_failed:g.label("成就文件读写失败，本次进度仅在游戏中保留",546,675,17,WHITE)
