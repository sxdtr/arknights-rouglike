extends RefCounted

# Operator IDs are indices in Data.HEROES. Positions refer to feet on the unzoomed
# deck. A missing link hides the guide. A linked room with no art is a preview.
const HOME = "rhodes"
const ROOMS = {
	"lungmen": {
		"title":"龙门阵营", "guide":["前往","龙门","阵营"],
		"art":null, "operators":{}, "links":{1:HOME}, "lights":[]
	},
	HOME: {
		"title":"选择出战干员", "guide":["返回","罗德","舰舱"],
		"art":preload("res://art/menu/cabin.png"),
		"operators":{0:Vector2(287,365), 1:Vector2(580,541), 2:Vector2(974,376)},
		"links":{-1:"lungmen", 1:"penguin"},
		"lights":[
			[Vector2(470,135),64,"ffc156",0.22], [Vector2(810,135),64,"ffc156",0.22],
			[Vector2(640,30),64,"ffc156",0.22], [Vector2(1127,226),51,"6be5d3",0.18]
		]
	},
	"penguin": {
		"title":"企鹅物流 · 安全屋", "guide":["前往","企鹅","物流"],
		"art":preload("res://art/menu/cabin_penguin.png"),
		"operators":{3:Vector2(294,323), 4:Vector2(915,376)}, "links":{-1:HOME},
		# Centres in the 1280 x 720 viewport, radius, colour and base opacity.
		"lights":[
			[Vector2(238,67),73,"d5eaff",0.21], [Vector2(375,67),73,"d5eaff",0.21],
			[Vector2(910,67),73,"d5eaff",0.21], [Vector2(1040,67),73,"d5eaff",0.21],
			[Vector2(835,170),64,"e6f5ff",0.34], [Vector2(974,176),39,"36eaff",0.26],
			[Vector2(1065,154),55,"c27bff",0.22], [Vector2(1023,174),23,"76daff",0.22],
			[Vector2(502,96),45,"ffc461",0.24], [Vector2(778,96),45,"ffc461",0.24],
			[Vector2(558,133),63,"ff5134",0.13], [Vector2(722,133),63,"ff5134",0.13],
			[Vector2(640,47),61,"70e7ff",0.23], [Vector2(1220,312),44,"ffb959",0.18]
		]
	}
}

const SLIDE_TIME = 0.36
const MID_X = 640
const GUIDE_Y = 464
const HIT_SIZE = Vector2(150,152)
const CHEVRON = [Vector2(0,0), Vector2(42,-69), Vector2(62,-69),
	Vector2(20,0), Vector2(62,69), Vector2(42,69), Vector2(0,0)]

static func guide_rect(side:int) -> Rect2:
	return Rect2(Vector2(MID_X+side*425,GUIDE_Y)-HIT_SIZE/2,HIT_SIZE)

static func guide_path(side:int) -> PackedVector2Array:
	var tip=Vector2(MID_X+side*489,GUIDE_Y)
	var path=PackedVector2Array()
	for point in CHEVRON:
		path.append(tip+Vector2(-side*point.x,point.y))
	return path

static func text_center(side:int,line:int) -> Vector2:
	return Vector2(MID_X+side*391,GUIDE_Y+(line-1)*31)

static func draw_guide(g,side:int,lines:Array,hot:bool):
	# Both edges and the type share a single white light, mirrored around x=640.
	var pulse=sin(g.clock*2.65) if g.smooth_camera else 0.0
	var ink=Color(Color.WHITE,1.0 if hot else 0.73+0.075*pulse)
	var intensity=1.9 if hot else 0.82+0.18*pulse
	var path=guide_path(side)
	var center=guide_rect(side).get_center()
	g.glow(center,112,Color.WHITE,0.075*intensity)
	for layer in [[16.0,0.024],[10.0,0.048],[6.0,0.095]]:
		g.draw_polyline(path,Color(Color.WHITE,layer[1]*intensity),layer[0],true)
	g.draw_polyline(path,ink,2.8,true)
	for row in 3:
		var baseline=text_center(side,row)+Vector2(-32,8)
		var text=lines[row]
		for outline in [6,3]:
			g.draw_string_outline(g.bold,baseline,text,HORIZONTAL_ALIGNMENT_CENTER,64,23,outline,Color(Color.WHITE,0.16*intensity/outline))
		g.label(text,baseline.x,baseline.y,23,ink,true,64,HORIZONTAL_ALIGNMENT_CENTER)

static func light_room(g,id:String,offset:Vector2,zoom:float):
	var lights=ROOMS[id].lights
	for i in lights.size():
		var l=lights[i]
		var pulse=sin(g.clock*(2.0+0.36*(i%5))+i*0.45) if g.smooth_camera else 0.0
		g.glow(g.world(l[0])+offset,l[1]*zoom,Color(l[2]),l[3]*(1.0+0.31*pulse))
