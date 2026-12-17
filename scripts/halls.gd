extends RefCounted

# Operator IDs are indices in Data.HEROES. Positions refer to feet on the unzoomed
# deck. Dictionary order defines the circuit, starting at the House of Sui.
const D=preload("res://scripts/data.gd")
const HOME = "rhodes"
const YAN_POT = Vector2(959,182)
const RESIDENT_HALLS = {
	"yan": {
		"title":"炎 · 岁", "guide":["前往","炎","岁"],
		# The new Blacksteel passage lands above Shu, clear of both rows.
		"entry_y":434,
		"art":preload("res://art/menu/cabin_yan.png"),
		"operators":{
			D.NIAN:Vector2(247,344), D.DUSK:Vector2(463,359),
			D.LING:Vector2(816,359), D.CHONGYUE:Vector2(1032,344),
			D.SHU:Vector2(333,582), D.YU:Vector2(625,606), D.WANG:Vector2(864,582)
		},
		"lights":[
			# Staggered paper lanterns over the study, then the stone lantern's flame.
			[Vector2(162,108),41,"ffdeaa",0.21], [Vector2(191,127),36,"fff1c9",0.18],
			[Vector2(454,201),30,"58faff",0.30],
			# Bronze lanterns, jade strips and the inlaid threshold.
			[Vector2(503,98),34,"ffbc62",0.18], [Vector2(777,98),34,"ffbc62",0.18],
			[Vector2(561,137),35,"91ffcf",0.16], [Vector2(719,137),35,"91ffcf",0.16],
			[Vector2(561,202),22,"73fdd0",0.19], [Vector2(719,202),22,"73fdd0",0.19],
			# Long ivory pendants, the square palace lantern and the banquet.
			[Vector2(850,109),34,"fff2c5",0.17], [Vector2(1079,109),38,"fff2c5",0.18],
			[Vector2(1017,101),52,"ffcb70",0.22], [YAN_POT,33,"ffae54",0.24]
		]
	},
	"lungmen": {
		"title":"炎-龙门", "guide":["前往","炎","龙门"], "return_guide":["返回","龙门","阵营"],
		# The two signs fit between the upper pair's feet and Chen's selection marker.
		"guide_y":388, "guide_height":128, "entry_y":437,
		"art":preload("res://art/menu/cabin_lungmen.png"),
		"operators":{
			D.CHEN:Vector2(235,614), D.HOSHIGUMA:Vector2(884,622),
			D.SWIRE:Vector2(322,294), D.LIN:Vector2(1097,303)
		},
		"lights":[
			# Inspector's office ceiling strips and glass display.
			[Vector2(210,78),55,"d7eeff",0.17], [Vector2(307,78),57,"d7eeff",0.17],
			[Vector2(404,78),55,"d7eeff",0.17], [Vector2(222,122),43,"e3f4ff",0.21],
			[Vector2(222,184),41,"d4eaff",0.16],
			# Gate frame and threshold.
			[Vector2(570,97),42,"9edaff",0.20], [Vector2(710,97),42,"9edaff",0.20],
			[Vector2(557,198),29,"9edaff",0.18], [Vector2(722,198),29,"9edaff",0.18],
			# Track lights above the case board and the walnut lattice's blue uplights.
			[Vector2(846,109),35,"ffd69b",0.19], [Vector2(907,109),35,"ffd69b",0.19],
			[Vector2(1042,109),36,"ffd69b",0.17], [Vector2(1108,109),36,"ffd69b",0.17],
			[Vector2(810,204),27,"72beff",0.22], [Vector2(991,202),31,"70baff",0.24],
			[Vector2(1038,187),30,"70baff",0.20], [Vector2(1077,185),31,"70baff",0.20]
		]
	},
	HOME: {
		"title":"选择出战干员", "guide":["返回","罗德","舰舱"],
		"art":preload("res://art/menu/cabin.png"),
		"operators":{0:Vector2(287,365), 2:Vector2(974,376)},
		"lights":[
			[Vector2(470,135),64,"ffc156",0.22], [Vector2(810,135),64,"ffc156",0.22],
			[Vector2(640,30),64,"ffc156",0.22], [Vector2(1127,226),51,"6be5d3",0.18]
		]
	},
	"penguin": {
		"title":"企鹅物流 · 安全屋", "guide":["前往","企鹅","物流"],
		"return_guide":["返回","企鹅","物流"],
		"art":preload("res://art/menu/cabin_penguin.png"),
		"operators":{3:Vector2(294,323), 4:Vector2(915,376)},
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
	},
	"siracusa": {
		"title":"叙拉古", "guide":["前往","叙拉古",""],
		"art":preload("res://art/menu/cabin_siracusa.png"),
		"operators":{
			D.LAPPLAND:Vector2(1010,668), D.VULPISFOGLIA:Vector2(877,339),
			D.PENANCE:Vector2(305,645), D.VIGIL:Vector2(230,307),
			D.BELLONE:Vector2(389,331), D.SUZURAN:Vector2(1018,351),
			D.ANGELINA:Vector2(490,581)
		}, "guide_y":427, "guide_height":136,
		"lights":[
			# Fitting-room sconce, two frosted pendants and the wide brass shade.
			[Vector2(240,132),27,"ffb74f",0.19],
			[Vector2(191,107),31,"ffe7ae",0.20], [Vector2(426,107),31,"ffe7ae",0.20],
			[Vector2(277,110),42,"ffd98c",0.15], [Vector2(339,110),42,"ffd98c",0.15],
			# Bronze lintel and green door indicators.
			[Vector2(639,45),47,"ffc463",0.19],
			[Vector2(528,132),19,"96dd85",0.15], [Vector2(746,132),19,"96dd85",0.15],
			# Jacket display, dusk window and glass lamp by the sofa.
			[Vector2(843,104),34,"ffbc60",0.18], [Vector2(954,104),34,"ffbc60",0.18],
			[Vector2(1105,130),55,"ffd38c",0.14], [Vector2(1132,192),29,"ffcb6c",0.24]
		]
	}
}

const VISITORS=preload("res://scripts/visitor_halls.gd")
static var ROOMS:Dictionary=build_ring()

static func build_ring() -> Dictionary:
	var rooms=RESIDENT_HALLS.duplicate()
	rooms.merge(VISITORS.ROOMS)
	var ids=rooms.keys()
	var start=ids.find(HOME)
	for i in ids.size():
		var id=ids[i]
		var room=rooms[id].duplicate()
		room.links={-1:ids[i-1], 1:ids[(i+1)%ids.size()]}
		# Esc always reduces the number of rooms to Rhodes, even across the seam.
		var east=posmod(start-i,ids.size())
		if east!=0:room.back=room.links[1 if east*2<=ids.size() else -1]
		room.number=i+1
		rooms[id]=room
	return rooms

static func residence(operator:int) -> String:
	for id in ROOMS:
		if ROOMS[id].operators.has(operator):return id
	return HOME

static func return_side(id:String):
	var room=ROOMS[id]
	return room.links.find_key(room.get("back",HOME))

static func guide_lines(id:String,side:int) -> Array:
	var target=ROOMS[ROOMS[id].links[side]]
	if side==return_side(id):return target.get("return_guide",target.guide)
	return target.guide

static func passage_label(id:String,side:int) -> String:
	if side==return_side(id):return "".join(guide_lines(id,side))
	return "前往"+ROOMS[ROOMS[id].links[side]].title

const SLIDE_TIME = 0.36
const MID_X = 640
const GUIDE_Y = 464
const HIT_SIZE = Vector2(150,152)
const CHEVRON = [Vector2(0,0), Vector2(42,-1), Vector2(62,-1),
	Vector2(20,0), Vector2(62,1), Vector2(42,1), Vector2(0,0)]

static func guide_rect(side:int,id:String=HOME) -> Rect2:
	var center=Vector2(MID_X+side*425,ROOMS[id].get("guide_y",GUIDE_Y))
	var size=Vector2(HIT_SIZE.x,ROOMS[id].get("guide_height",HIT_SIZE.y))
	return Rect2(center-size/2,size)

static func guide_path(side:int,id:String=HOME) -> PackedVector2Array:
	var box=guide_rect(side,id)
	var tip=box.get_center()+Vector2(side*64,0)
	var half_height=box.size.y/2-7
	var path=PackedVector2Array()
	for point in CHEVRON:
		path.append(tip+Vector2(-side*point.x,point.y*half_height))
	return path

static func text_center(side:int,line:int,id:String=HOME) -> Vector2:
	var lines=guide_lines(id,side)
	var middle=(lines.size()-1-(1 if lines[-1].is_empty() else 0))*0.5
	return guide_rect(side,id).get_center()+Vector2(-side*34,round((line-middle)*31))

static func draw_guide(g,side:int,hot:bool):
	# Both edges and the type share a single white light, mirrored around x=640.
	var lines=guide_lines(g.hall,side)
	var pulse=sin(g.clock*2.65) if g.smooth_camera else 0.0
	var ink=Color(Color.WHITE,1.0 if hot else 0.73+0.075*pulse)
	var intensity=1.9 if hot else 0.82+0.18*pulse
	var path=guide_path(side,g.hall)
	var center=guide_rect(side,g.hall).get_center()
	# Ivory and pale stone floors need a dark edge under the white light.
	var shadow=Color("101926",0.72 if ROOMS[g.hall].get("bright",false) else 0.29)
	g.draw_polyline(path,shadow,6.0,true)
	g.glow(center,112,Color.WHITE,0.075*intensity)
	for layer in [[16.0,0.024],[10.0,0.048],[6.0,0.095]]:
		g.draw_polyline(path,Color(Color.WHITE,layer[1]*intensity),layer[0],true)
	g.draw_polyline(path,ink,2.8,true)
	for row in lines.size():
		var text=lines[row]
		if text.is_empty():continue
		var size=21 if text.length()>2 else 23
		var baseline=text_center(side,row,g.hall)+Vector2(-32,8)
		g.draw_string_outline(g.bold,baseline,text,HORIZONTAL_ALIGNMENT_CENTER,64,size,4,shadow)
		for outline in [6,3]:
			g.draw_string_outline(g.bold,baseline,text,HORIZONTAL_ALIGNMENT_CENTER,64,size,outline,Color(Color.WHITE,0.16*intensity/outline))
		g.label(text,baseline.x,baseline.y,size,ink,true,64,HORIZONTAL_ALIGNMENT_CENTER)

static func light_room(g,id:String,offset:Vector2,zoom:float):
	var lights=ROOMS[id].lights
	for i in lights.size():
		var l=lights[i]
		var pulse=sin(g.clock*(2.0+0.36*(i%5))+i*0.45) if g.smooth_camera else 0.0
		g.glow(g.world(l[0])+offset,l[1]*zoom,Color(l[2]),l[3]*(1.0+0.31*pulse))
	if id=="yan" and g.smooth_camera:
		# Keep these details on the scenery during the slide, below actors and signs.
		for i in 3:
			var t=fposmod(g.clock*0.43+i/3.0,1.0)
			var p=YAN_POT+Vector2(sin(t*7+i)*3.0+(i-1)*5,-10-t*24)
			var steam=Color(0.97,1,0.96,0.23*sin(t*PI))
			g.draw_line(g.world(p)+offset,g.world(p+Vector2(1,-4))+offset,steam,2*zoom,true)
		for i in 2:
			var phase=g.clock*1.2+PI*i
			var p=Vector2(840+i*14,128+i*15+sin(phase)*3)
			var gold=Color(1,0.82,0.44,0.55+0.25*cos(phase))
			var diamond=PackedVector2Array()
			for corner in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
				diamond.append(g.world(p+corner*2.0)+offset)
			g.draw_polyline(diamond,gold,zoom,true)
