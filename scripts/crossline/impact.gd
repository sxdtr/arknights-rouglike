extends RefCounted
## The frame, moving rook and fragments share the 256-unit emblem grid.
## All timings are absolute so a slow frame cannot delay the next screen.
const ROOK=preload("res://art/crossline/rook.svg")
const MARK=preload("res://art/crossline/impact.svg")
const WORD=preload("res://art/crossline/title.svg")
const HIT=0.70
const REVEAL=2.735
const END=3.23
const SIZE=0.935/1.5
const BASE=Vector2(96,222)
const SPLINTERS=[
	[Vector2(40,179),Vector2(21,102),Vector2(60,161)],
	[Vector2(44,199),Vector2(-25,153),Vector2(15,206)],
	[Vector2(62,217),Vector2(-22,235),Vector2(23,242)],
	[Vector2(134,254),Vector2(41,267),Vector2(78,229)],
	[Vector2(-26,198),Vector2(-13,203),Vector2(-23,213)],
	[Vector2(8,264),Vector2(12,251),Vector2(25,255)]
]
# Pivot, impulse, turn in degrees, settling time.
const MOTION=[
	[Vector2(45,151),Vector2(-13,-5),-16,.125],
	[Vector2(11,185),Vector2(-18,-8),-5,.143],
	[Vector2(22,225),Vector2(-17,4),14,.133],
	[Vector2(87,249),Vector2(-6,12),-9,.16],
	[Vector2(-20,205),Vector2(-18,-4),19,.21],
	[Vector2(15,256),Vector2(-12,13),-33,.188]
]
const CHIPS=[
	[23,182,-107,-91,5,16,101,.33,0],
	[34,170,-48,-113,9,13,128,.30,.02],
	[20,221,-98,-17,8,11,211,.35,.02],
	[12,211,-121,-42,4,8,256,.28,.01],
	[46,247,-82,5,10,7,92,.24,0],
	[69,250,-36,12,6,10,216,.23,.01],
	[119,252,31,13,3,10,230,.19,.015]
]
var background:GradientTexture2D

func prepare():
	if background!=null:return
	var ramp=Gradient.new()
	for i in range(1,32):
		var v=86.0/255.0*smoothstep(.597,.903,float(i)/32)
		ramp.add_point(float(i)/32,Color(v,v,v))
	ramp.set_color(ramp.get_point_count()-1,Color("565656"))
	background=GradientTexture2D.new()
	background.width=4
	background.height=1080
	background.fill_from=Vector2.ZERO
	background.fill_to=Vector2.DOWN
	background.gradient=ramp

static func stamp(g,center:Vector2,width:float,c=Color.WHITE):
	var scale=width/256
	g.draw_texture_rect(MARK,Rect2(center-Vector2(161,139)*scale,Vector2.ONE*296*scale),false,c)

static func word(g,center:Vector2,width:float,c=Color.WHITE):
	var size=Vector2(width,width*28/556.0)
	g.draw_texture_rect(WORD,Rect2(center-size/2,size),false,c)

static func span(t,a,b):
	return clampf((t-a)/(b-a),0,1)

static func bounce(v):
	return 4*v*(1-v)

static func rise(t,a,b,c,h):
	if t<=b:return (825+h)*pow(1-span(t,a,b),2)-h
	return -h*(1-smoothstep(b,c,t))

static func debris(g,p,d):
	for i in SPLINTERS.size():
		var m=MOTION[i]
		var u=span(d,0,m[3])
		var spread=1-pow(1-minf(1,u*2.25),3)
		var kick=bounce(u)
		var k=.53+.47*spread+.053*kick
		var center=m[0]+(Vector2(71,238)-m[0])*(1-spread)*.58+m[1]*kick
		var pts=PackedVector2Array()
		for v in SPLINTERS[i]:
			pts.append(p+(center+(v-m[0]).rotated(deg_to_rad(m[2]*kick))*k)*SIZE)
		g.draw_colored_polygon(pts,Color.WHITE)
	for a in CHIPS:
		var u=span(d,a[8],a[7]+a[8])
		if u<=0 or u>=1:continue
		var location=Vector2(a[0]+a[2]*u,a[1]+a[3]*u+(24 if a[1]>235 else 67)*u*u)
		var k=(.9+.1*sin(PI*u))*(1-.6*u)
		g.draw_set_transform(p+location*SIZE,deg_to_rad(a[6]*(u+.7)),Vector2(a[4],a[5])*SIZE*k)
		g.draw_colored_polygon(PackedVector2Array([Vector2(-.58,-.5),Vector2(.55,-.22),Vector2(.26,.63),Vector2(-.46,.12)]),Color(Color.WHITE,1-smoothstep(.46,.99,u)))
	g.draw_set_transform(Vector2.ZERO)

static func fall(g,p,t):
	var d=t-HIT
	var lift=smoothstep(.14,.462,t)
	var u=span(t,.462,HIT)
	var fly=lift*(1-u*u*(.78+.22*u))
	var dig=pow(span(d,-.084,0),2) if d<0 else 1-smoothstep(0,.073,d)
	var recoil=bounce(span(d,.025,.166))
	var pos=BASE+Vector2(70,-136)*fly+Vector2(3.4,-7.2)*recoil+Vector2(-6,15)*dig
	var angle=27-5*lift*(1-u*u)-1.35*recoil
	g.draw_set_transform(p+pos*SIZE,deg_to_rad(angle),Vector2.ONE*SIZE)
	if fly>.07:
		# Knock out the frame behind the lifted piece, including the narrow window.
		g.draw_rect(Rect2(-54,-207,108,71),Color.BLACK)
		g.draw_rect(Rect2(-40,-142,80,109),Color.BLACK)
		g.draw_rect(Rect2(-63,-40,126,44),Color.BLACK)
	g.draw_texture_rect(ROOK,Rect2(-64,-206,128,210),false)
	g.draw_set_transform(Vector2.ZERO)

func draw(g,t):
	prepare()
	var viewport=Rect2(-g.touch.margin,g.SCREEN.size+2*g.touch.margin)
	g.draw_texture_rect(background,viewport,false,Color(Color.WHITE,1-smoothstep(REVEAL,END,t)))
	if t<=.043 or t>=2.75:return
	var f=span(t,2.20,2.75)
	var tint=Color(Color.WHITE,1-smoothstep(2.216,2.75,t))
	var origin=Vector2(640,222+(230.0/1.5)*(.28*f+.72*f*f))
	var d=t-HIT
	if d>.4:
		stamp(g,origin+Vector2.DOWN*128*SIZE,256*SIZE,tint)
	else:
		var shake=bounce(span(d,0,.062))-.29*bounce(span(d,.062,.148))
		var p=origin+Vector2(-128-3*shake,rise(t,.043,.428,.60,25)+6*shake)*SIZE
		var edge=Rect2(p+Vector2.ONE*4*SIZE,Vector2.ONE*248*SIZE)
		if d<0:g.draw_rect(edge,Color.WHITE,false,8*SIZE)
		else:
			var pts=PackedVector2Array([p+Vector2(4,153)*SIZE,edge.position,Vector2(edge.end.x,edge.position.y),edge.end,p+Vector2(164,252)*SIZE])
			g.draw_polyline(pts,Color.WHITE,8*SIZE,true)
			debris(g,p,d)
		fall(g,p,t)
	var y=313+rise(t,.061,.464,.643,16)+2*bounce(span(d,.015,.11))
	word(g,origin+Vector2.DOWN*y*SIZE,556*SIZE,tint)
