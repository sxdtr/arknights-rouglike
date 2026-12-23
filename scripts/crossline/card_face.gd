extends RefCounted
## Shared face for operators, equipment, arts (including traps) and fields.
## Measurements are in a 320 x 420 design space. Draw type at its displayed size.
const Art=preload("res://scripts/joint/art.gd")
const Mark=preload("res://scripts/cc_marks.gd")
const FRAME=preload("res://art/crossline/operator_frame.svg")
const WINDOW=preload("res://art/crossline/operator_window.svg")
const GEM=preload("res://art/crossline/cost.svg")
const SWORD=preload("res://art/crossline/attack.svg")
const SHIELD=preload("res://art/crossline/life.svg")
const SIZE=Vector2(320,420)
const WHITE=Color.WHITE
const BLACK=Color.BLACK
const FIELD_VIEWS=[
	Rect2(491,3,228,200),Rect2(1195,3,228,200),
	Rect2(246,366,228,200),Rect2(735,366,228,200),
	Rect2(143,728,228,200),Rect2(1198,728,228,200)
]

# Several fields share the same fallback district. Dedicated art is keyed by card ID.
const FIELD_FOCUS={"field_tower":Vector2(.61,.5),"field_spire":Vector2(.45,.5),"field_city":Vector2(.54,.5)}
static var field_textures={}

static func field_texture(id):
	if not field_textures.has(id):
		var path="res://art/crossline/fields/%s.png"%id
		field_textures[id]=load(path) if ResourceLoader.exists(path) else null
	return field_textures[id]

static func field_region(id,source,window):
	var size=window*minf(source.x/window.x,source.y/window.y)
	var center=source*FIELD_FOCUS.get(id,Vector2(.5,.5))
	return Rect2((center-size*.5).clamp(Vector2.ZERO,(source-size).max(Vector2.ZERO)),size)

# Source windows on the full PNGs. Keep only the card-sized regions on the GPU.
const PORTRAIT_VIEWS={
	"pub_scout":Rect2i(347,48,296,260),
	"pub_guard":Rect2i(425,0,320,281),
	"pub_medic":Rect2i(375,67,302,265),
	"pub_agent":Rect2i(438,50,355,311),
	"tequila":Rect2i(786,110,468,410),
	"muelsyse":Rect2i(780,28,530,465),
	"gnosis":Rect2i(823,39,440,386),
	"eyjafjalla":Rect2i(358,52,296,260),
	"pallas":Rect2i(649,193,580,509),
	"savage":Rect2i(395,140,240,210),
	"typhon":Rect2i(743,434,541,474),
	"passenger":Rect2i(1024,84,463,406),
	"saileach":Rect2i(866,434,388,340),
	"ascalon":Rect2i(535,69,391,343),
	"theresia":Rect2i(546,79,396,347),
	"skadi":Rect2i(407,35,261,229),
	"jessica":Rect2i(794,129,546,479),
	"indra":Rect2i(424,8,241,211),
	"silverash":Rect2i(565,13,351,308),
	"saria":Rect2i(349,4,281,246),
	"ceylon":Rect2i(346,66,268,235),
	"reed":Rect2i(731,385,480,421)
}
static var portraits={}
# The 22 PNG regions retain their handcrafted crop. Only the most recently
# viewed expansion textures stay strongly referenced (one cache for both types).
const CACHE_LIMIT=48
static var recent={}

static func picture(folder,id,extension="webp"):
	if id.is_empty():return null
	var path="res://art/crossline/%s/%s.%s"%[folder,id,extension]
	var texture=recent.get(path)
	if texture!=null:recent.erase(path)
	elif ResourceLoader.exists(path):texture=load(path)
	if texture!=null:
		recent[path]=texture
		if recent.size()>CACHE_LIMIT:recent.erase(recent.keys()[0])
	return texture

# Decode one of the large legacy PNG imports at a time during the entrance.
# Only its cropped portrait is retained. The new WebP set stays demand-loaded.
static var warming=""
static var warm_index=0

static func warm_portraits():
	if warm_index>=PORTRAIT_VIEWS.size() and warming=="":return
	if warming!="":
		var path="res://art/crossline/operators/%s.png"%warming
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		var image=ResourceLoader.load_threaded_get(path)
		if image!=null and not portraits.has(warming):cache_region(warming,image)
		warming=""
	if warm_index>=PORTRAIT_VIEWS.size():return
	var id=PORTRAIT_VIEWS.keys()[warm_index]
	warm_index+=1
	if portraits.has(id):return
	if ResourceLoader.load_threaded_request("res://art/crossline/operators/%s.png"%id)==OK:
		warming=id

static func card_portrait(id):
	if portraits.has(id):return portraits[id]
	if not PORTRAIT_VIEWS.has(id):return picture("operators",id)
	var path="res://art/crossline/operators/%s.png"%id
	if not ResourceLoader.exists(path):return null
	return cache_region(id,load(path))

static func cache_region(id,image:Image):
	if image==null or not Rect2i(Vector2i.ZERO,image.get_size()).encloses(PORTRAIT_VIEWS[id]):
		return null
	var region=image.get_region(PORTRAIT_VIEWS[id])
	region.fix_alpha_edges()
	region.generate_mipmaps()
	portraits[id]=ImageTexture.create_from_image(region)
	return portraits[id]

const INSIGNIA={
	"先锋":"boot","近卫":"blade","重装":"shield","狙击":"bullet",
	"术师":"burst","辅助":"crystal","医疗":"cross","特种":"sluggish","召唤物":"tower"
}

# Never let a missing portrait index select an unrelated operator.
static func emblem(g,data,box,k):
	var silver=Color("dedfe2")
	var p=box.get_center()-Vector2(0,36)*k
	g.draw_rect(box,Color("0c0d10"))
	var crest=PackedVector2Array()
	for i in 7:crest.append(p+Vector2.from_angle(PI/3*i+PI/6)*61*k)
	g.draw_colored_polygon(crest.slice(0,6),Color("202227"))
	g.draw_polyline(crest,Color("999da4"),maxf(.8,2*k),true)
	for sign_x in [-1,1]:
		var anchor=p+Vector2(sign_x*71,0)*k
		g.draw_line(anchor,anchor+Vector2(sign_x*52,0)*k,Color("656971"),maxf(.65,k))
		g.diamond(anchor,4*k,silver,true)
	Mark.glyph(g,INSIGNIA.get(data.detail,"tower"),p,silver,k*1.98)
	g.mid(data.get("faction","召唤物"),p.x,roundf(p.y+81*k),maxi(6,roundi(21*k)),silver,true)

# Keep icon silhouettes above the name band. Painted portraits fill the window.
const PAINTED_SUMMONS=["bena_double","specter_double"]

const TOKEN_REGIONS={
	"snow_merc":Rect2(311,13,423,371),
	"recruit":Rect2(310,20,440,386),
	"seaborn_larva":Rect2(148,200,713,625),
	"wolf_spirit":Rect2(0,40,514,451)
}

static func summon_face(g,data,box,k):
	var id=data.summon_art
	var texture=picture("summons",id,"png")
	if texture==null:
		emblem(g,data,box,k)
		return
	var source=texture.get_size()
	if id in TOKEN_REGIONS:
		g.draw_texture_rect(WINDOW,box,false)
		g.draw_texture_rect_region(texture,box,TOKEN_REGIONS[id])
		return
	if id in PAINTED_SUMMONS:
		var region=field_region(id,source,box.size)
		region.position.y=0
		g.draw_texture_rect_region(texture,box,region)
		return
	g.draw_texture_rect(WINDOW,box,false,Color(.39,.40,.43))
	var extent=source*minf(188.0/source.x,156.0/source.y)*k
	var center=box.get_center()-Vector2(0,20)*k
	g.draw_texture_rect(texture,Rect2(center-extent*.5,extent),false)

static func portrait(g,index,box):
	g.draw_texture_rect(WINDOW,box,false)
	# Use the existing portrait's landmark. The wide window must not squash faces.
	var texture=g.portraits[g.D.HEROES[index][4]]
	var face=Art.FACES[index]
	var unit=texture.get_width()/160.0
	var height=face[2]*unit*1.04
	var width=height*box.size.x/box.size.y
	var left=clampf(face[0]*unit-width*.5,0,texture.get_width()-width)
	var top=clampf(face[1]*unit-height*.43,0,texture.get_height()-height)
	g.draw_texture_rect_region(texture,box,Rect2(left,top,width,height))

static func art_window(g,data,box,k):
	if data.has("scene"):
		var photo=picture("scenes",data.scene)
		if photo!=null:
			g.draw_texture_rect(photo,box,false)
			for i in 5:
				g.draw_rect(box.grow(-i*3*k),Color(BLACK,.19-.033*i),false,3*k)
			var badge=box.position+Vector2(214,63 if data.get("core",false) else 38)*k
			if data.category==3:
				g.diamond(badge,17*k,Color(BLACK,.72),true)
				g.diamond(badge,11*k,WHITE,true)
				g.diamond(badge,6*k,BLACK,true)
			elif data.trap:
				var center=box.get_center()-Vector2(0,20)*k
				for radius in [78,88]:
					var q=Vector2(radius*1.18,radius)*k
					var points=PackedVector2Array([center-Vector2(q.x,0),center-Vector2(0,q.y),center+Vector2(q.x,0),center+Vector2(0,q.y),center-Vector2(q.x,0)])
					g.draw_polyline(points,Color(BLACK,.5),5*k,true)
					g.draw_polyline(points,Color(WHITE,.94),maxf(1,2.6*k),true)
			return
	var p=box.get_center()-Vector2(0,18)*k
	if data.category==1:
		g.draw_texture_rect(WINDOW,box,false,Color("ababab"))
		g.diamond(p,88*k,Color(WHITE,.35))
		g.draw_circle(p,68*k,Color("101113"),true,-1,true)
		g.draw_arc(p,68*k,0,TAU,64,Color(WHITE,.56),2*k,true)
		g.shop_icon(data.art,p,122*k,null,false)
		return
	if data.category==3:
		var id=data.get("field_id","")
		var scene=field_texture(id)
		if scene:
			g.draw_texture_rect_region(scene,box,field_region(id,scene.get_size(),box.size))
			return
		g.draw_texture_rect_region(g.DISTRICTS,box,FIELD_VIEWS[data.art])
		# A survey marker above the terrain, clear of the name plate.
		var lens=Rect2(p-Vector2(49,40)*k,Vector2(98,80)*k)
		Art.corners(g,lens,Color(WHITE,.74),12*k,2*k)
		g.draw_circle(p,32*k,Color(BLACK,.65),true,-1,true)
		for dy in [2,12]:
			g.draw_polyline(PackedVector2Array([p+Vector2(-19,dy)*k,p+Vector2(0,dy+9)*k,p+Vector2(19,dy)*k]),WHITE,3*k,true)
		g.draw_colored_polygon(PackedVector2Array([p+Vector2(-20,-8)*k,p+Vector2(0,-18)*k,p+Vector2(20,-8)*k,p+Vector2(0,2)*k]),WHITE)
		return
	g.draw_texture_rect(WINDOW,box,false,Color("999999"))
	g.draw_circle(p,69*k,Color("0d0e10"),true,-1,true)
	if data.trap:
		for dy in [-1,1]:
			var points=PackedVector2Array([p+Vector2(-93,0)*k,p+Vector2(0,83*dy)*k,p+Vector2(93,0)*k])
			g.draw_polyline(points,Color(WHITE,.83),2.5*k,true)
	else:g.draw_arc(p,77*k,0,TAU,80,Color(WHITE,.85),2*k,true)
	for i in 4:
		var angle=PI*i*.5
		g.draw_arc(p,63*k,angle+.12,angle+PI*.5-.12,20,Color(WHITE,.54),2*k,true)
		g.diamond(p+Vector2.from_angle(angle)*63*k,4.5*k,WHITE,true)
	Mark.glyph(g,data.art,p,WHITE,2.15*k)

static func number(g,value,p,scale,color=WHITE):
	var word=str(value)
	var size=maxi(11,roundi(scale*(49 if word.length()==1 else 41 if word.length()==2 else 31)))
	var width=roundf(scale*92)
	var baseline=Vector2(p.x-width*.5,p.y+size*.365).round()
	var edge=maxi(3,roundi(size*.23))
	if color!=WHITE:
		# The red flash stays inside the life badge, clear of the attack value.
		var pulse=1-color.g
		g.draw_circle(p,scale*39,Color("2f0608",pulse*1.12),true,-1,true)
		g.draw_arc(p,scale*39,-.85*PI,.52*PI,26,Color("ff7660",pulse),1.4,true)
	g.draw_string_outline(g.bold,baseline,word,HORIZONTAL_ALIGNMENT_CENTER,width,size,edge,BLACK)
	g.draw_string(g.bold,baseline,word,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

static func fit_text(font,text,limit,initial):
	var size=maxi(4,roundi(initial))
	while size>4 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>limit:
		size-=1
	return size

static func typography(g,data,k):
	var lines=data.effect.split("\n")
	if data.has("scene") and lines.size()==2 and lines[1].length()>17:
		var split=lines[1].find("（")
		if split<6:split=lines[1].find("，")+1
		if split>=6 and split<lines[1].length()-4:
			lines.append(lines[1].substr(split))
			lines[1]=lines[1].left(split)
	var spacing=mini(30,floori(78.0/lines.size()))
	var size=roundi(mini(spacing-2,22 if k>.7 else 26)*k)
	for line in lines:size=fit_text(g.font,line,211*k,size)
	return {"name":fit_text(g.bold,data.name,224*k,40*k),"lines":lines,"size":size,"spacing":spacing*k}

static func draw(g,data,r,copies=0,hot=false,remaining=-1,health_color=WHITE):
	var k=minf(r.size.x/SIZE.x,r.size.y/SIZE.y)
	var origin=r.get_center()-SIZE*k*.5
	var mid_x=r.get_center().x
	if hot:
		g.draw_style_box(highlight,Rect2(origin+Vector2(10,4)*k,Vector2(300,405)*k))
	var box=Rect2(origin+Vector2(34,26)*k,Vector2(252,221)*k)
	if data.has("summon_art"):
		summon_face(g,data,box,k)
	elif data.category==0 and data.art==-3:
		var texture=card_portrait(data.get("portrait",""))
		if texture:
			g.draw_texture_rect(WINDOW,box,false)
			g.draw_texture_rect(texture,box,false)
		else:emblem(g,data,box,k)
	elif data.category==0:portrait(g,data.art,box)
	else:art_window(g,data,box,k)
	g.draw_texture_rect(FRAME,Rect2(origin,SIZE*k),false)
	var layout=typography(g,data,k)
	g.mid(data.name,mid_x,roundf(origin.y+215*k+layout.name*.35),layout.name,WHITE,true)
	var middle=302 if data.category==0 else 305
	var y=origin.y+middle*k+layout.size*.35-layout.spacing*(layout.lines.size()-1)*.5
	for line in layout.lines:
		var offset=layout.size*.21 if line.ends_with("。") or line.ends_with("，") else 0.0
		g.mid(line,mid_x+offset,roundf(y),layout.size,Color("111111"))
		y+=layout.spacing
	var detail=data.detail
	if data.category==1:
		detail="耐久 %d · 每击 -1"%data.durability if remaining<0 else "耐久 %d/%d"%[remaining,data.durability]
		if data.get("shielded",false) and remaining<0:detail="耐久 %d · 盾保护"%data.durability
	elif data.category==3:
		detail=("场地 · %d 回合"%data.duration) if remaining<0 else ("场地 · 余 %d 回合"%remaining)
	if data.category==1 and remaining>=0 and k<.3:
		# Keep the wear counter legible in the small equipment slots.
		g.draw_rect(Rect2(mid_x-18,roundf(origin.y+355*k),36,9),Color("080808"))
		g.mid("%d/%d"%[remaining,data.durability],mid_x,roundf(origin.y+355*k)+8,10,WHITE,true)
	else:
		if data.category in [1,3]:
			g.draw_rect(Rect2(origin+Vector2(72,357)*k,Vector2(176,30)*k),Color("080808"))
		g.mid(detail,mid_x,roundf(origin.y+383*k),fit_text(g.bold,detail,171*k if data.category in [1,3] else 80*k,k*(20 if detail.length()>2 else 23)),WHITE,true)
	g.draw_texture_rect(GEM,Rect2(origin+Vector2(3,0)*k,Vector2(80,89)*k),false)
	number(g,data.cost,origin+Vector2(43,44)*k,k)
	if data.category==0:
		# Keep the bottom edge fixed, clear the last line on longer cards.
		var scale=k*(.89 if layout.lines.size()>=3 else 1.0)
		var base=origin+Vector2(0,420)*k
		g.draw_texture_rect(SWORD,Rect2(base-Vector2(0,88)*scale,Vector2(86,88)*scale),false)
		g.draw_texture_rect(SHIELD,Rect2(base+Vector2(320*k,0)-Vector2(86,91)*scale,Vector2(86,91)*scale),false)
		number(g,data.attack,base+Vector2(40,-42)*scale,scale)
		number(g,data.health,base+Vector2(320*k,0)-Vector2(43,48)*scale,scale,health_color)
	if data.get("core",false):
		var p=origin+Vector2(271,40)*k
		g.diamond(p,28*k,BLACK,true)
		g.diamond(p,23*k,WHITE,true)
		g.diamond(p,16*k,BLACK,true)
		g.diamond(p,8*k,WHITE,true)
		if copies>0:
			var cap=Rect2(origin+Vector2(232,69)*k,Vector2(77,42)*k)
			g.draw_rect(cap.grow(1),BLACK)
			g.draw_rect(cap,WHITE if copies==1 else Color("ff9087"))
			g.mid("%d/1"%copies,cap.get_center().x,roundf(cap.get_center().y+10*k),maxi(8,roundi(28*k)),BLACK,true)
	elif copies>0:
		var badge=Rect2(origin+Vector2(246,10)*k,Vector2(70,48)*k)
		g.draw_rect(badge.grow(1),BLACK)
		g.draw_rect(badge,WHITE)
		g.mid("×%d"%copies,badge.get_center().x,roundf(badge.get_center().y+11*k),roundi(32*k),BLACK,true)

static var highlight=make_highlight()

static func make_highlight():
	var box=StyleBoxFlat.new()
	box.bg_color=Color("161616")
	box.set_corner_radius_all(16)
	box.set_border_width_all(2)
	box.border_color=WHITE
	return box
