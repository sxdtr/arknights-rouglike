extends "res://scripts/game.gd"

const INFO = [
	"普攻造成法术伤害，奇美拉无视防御。",
	"普攻可清除前方敌弹，鞘击可远距眩晕。",
	"Mon3tr 继承攻击，150 生命，指令可叠加。",
	"双剑普攻可清除前方敌弹，擅长范围控制。",
	"高速物理射击，擅长集中火力打击单个目标。",
	"普攻抵挡前方敌弹，荆棘可反击攻击者。",
	"每击败一名敌人得 1 枚代币，上限 10 枚。",
	"普攻群伤。碎璧造成法伤并眩晕 1 秒。",
	"每层初始有三重护盾，普攻挥刃清弹。",
	"墨弹溅射，首击唤出小自在。击杀叠化境。",
	"召唤物自动追敌，受召唤强度加成。",
	"普攻有概率标记止戈，提升对其伤害。",
	"直刺 1 身位挡弹。治疗播种，田中回甲。",
	"直刺 1 身位挡弹。灼燃爆发真伤减法抗。",
	"自动布棋。连子增伤并忽视部分法抗。",
	"法弹连击同一目标每击增伤 6%，上限 30%。",
	"细剑清除前方敌弹。坠刃追击受控目标。",
	"落锤砸地清弹，前方 1 身位，直径 1 身位。",
	"左轮高速射击。狼影可追敌、挡弹。",
	"指虎后置拳刃连斩清弹。破甲最多 3 层。",
	"冰蓝法弹减速，狐火光域使敌人易伤。",
	"法球减速。微粒与反重力交替使用。",
	"薙刀横扫清弹。振奋可刷新，不叠加。",
	"法术泡弹。技能期间治疗并获得浮泡庇护。",
	"伞击对周围 2.3 身位内全体造成物伤。",
	"炎刃清弹。灼燃爆发削弱法抗，留下火迹。",
	"手动布印，下箭群伤并虚弱。触发时自疗。",
	"刀击清弹、回血。血越少攻速越快。",
	"领域群攻。敌人攻速降低，持续受法伤。",
	"刻印持续 5 秒。无新目标蓄能，三合一。",
	"重锤溅射。击中敌人或木箱会引发震波。",
	"优先攻击重敌，重量 ≥3 时无视 60% 防御。",
	"银滴索敌。邻近同伴时炼金延长 3 秒。",
	"普攻二连击。对浮空敌人无视一半防御。",
	"水弹索敌，兼顾治疗。受控时应急救治。",
	"腐蚀对远敌加倍。停攻 2 秒后自愈。",
	"开剑式释放蓄力。40 秒蓄满，最高 +200%。",
	"攻击无视 20% 防御，入场时震晕近敌。",
	"优先攻击沉睡敌人，对其伤害提升至 140%。",
	"闪避后连斩。每点储备抵扣 0.05 秒冲刺冷却。",
	"优先狙击低防敌人。10 秒未受伤，攻击 +15%。"
]

const TouchHUD=preload("res://scripts/touch_hud.gd")
const PauseView=preload("res://scripts/pause_view.gd")
const EncounterFX=preload("res://scripts/encounter_fx.gd")
const VFX=preload("res://scripts/pixel_fx.gd")
const Equipment=preload("res://scripts/equipment.gd")
const ExusiaiFX=preload("res://scripts/exusiai_fx.gd")
const TexasFX=preload("res://scripts/texas_fx.gd")
const LungmenFX=preload("res://scripts/lungmen_fx.gd")
const SuiFX=preload("res://scripts/sui_fx.gd")
const KazimierzFX=preload("res://scripts/kazimierz/fx.gd")
const IberiaFX=preload("res://scripts/iberia/fx.gd")
const StudentFX=preload("res://scripts/students/fx.gd")
const UrsusFX=preload("res://scripts/ursus/fx.gd")
const EastFX=preload("res://scripts/higashi/fx.gd")
const SirFX=preload("res://scripts/siracusa/fx.gd")
const PATRIOT=preload("res://art/pixel/enemies/patriot.png")

var halo = GradientTexture2D.new()
var shade = GradientTexture2D.new()
func _ready():
	super()
	halo.gradient=Gradient.new()
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.36),Color(1,1,1,0)])
	halo.gradient.offsets=PackedFloat32Array([0,0.37,1])
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(0.5,0.5)
	halo.fill_to=Vector2(1,0.5)
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color(INK,0),INK])
	shade.fill_from=Vector2(0,0)
	shade.fill_to=Vector2(0,1)
	shade.height=160

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func outline(x,y,w,h,c,thick=2):
	draw_rect(Rect2(x,y,w,h),c,false,thick)

func label(s,x,y,size=18,c=WHITE,strong=false,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(bold if strong else font,Vector2(x,y),str(s),align,width,size,c)

func mid(s,x,y,size=18,c=WHITE,strong=false):
	label(s,x-450,y,size,c,strong,900,HORIZONTAL_ALIGNMENT_CENTER)

func glow(p,r,c,amount):
	draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,amount))

func icon(key,pos,scale_factor=3.0,face=1,mod=Color.WHITE):
	draw_set_transform(pos.round(),0,Vector2(face,1))
	var length = 24*scale_factor
	draw_texture_rect(pics[key],Rect2(-length/2,-length/2,length,length),false,mod)
	draw_set_transform(Vector2.ZERO)

func diamond(p,r,color,fill=false):
	if r<0.25 or color.a<=0.0:return
	var pts=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r])
	if fill: draw_colored_polygon(pts,color)
	else:
		pts.append(pts[0])
		draw_polyline(pts,color,2,true)

func _draw():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	arena()
	actors()
	if state=="play" and room.kind=="shop":Shop.draw_hint(self)
	hud()
	if state!="play":
		overlay()
	if message_time>0 and state in ["play","event"]:
		var width = maxf(250,message.length()*18+56)
		var y = 152 if state=="play" else 578
		if state=="play" and room.kind=="shop":y=102
		rect(640-width/2,y-25,width,37,Color(INK,0.92))
		mid(message,640,y,17,GOLD,true)

const DISTRICTS=preload("res://art/arenas/districts.png")
const LEADERS_A=preload("res://art/pixel/enemies/leaders_a.png")
const LEADERS_B=preload("res://art/pixel/enemies/leaders_b.png")

func arena():
	var t=D.THEMES[zone]
	var edge=Color(t[3])
	var light=Color(t[4])
	draw_rect(SCREEN,INK)
	var source=Rect2(724*(zone%2)+2,362*floori(zone/2.0)+2,720,358)
	draw_texture_rect_region(DISTRICTS,Rect2(44,70,1192,580),source)
	# Keep the playable boundary legible on bright and dark tiles.
	outline(80,120,1120,504,Color(INK,0.55),3)
	outline(81,121,1118,502,Color(light,0.27),1)
	for x in [81,1184]:
		for y in [121,621]:rect(x,y,16,3,light)
	for j in 24:
		var px=85+fposmod(j*307+room.layout*253+sin(clock+j)*14,1106)
		var py=124+fposmod(j*181+clock*(36+j%8)*(1 if zone in [1,3] else -1),495)
		if zone==1:draw_line(Vector2(px,py),Vector2(px-3,py+12),Color("4490dfff"),2)
		elif zone==3:rect(px,py,3,3,Color(WHITE,0.55))
		elif zone in [0,4,5]:rect(px,py,3,4,Color(light,0.3+0.2*sin(clock+j)))
	for i in 4:
		var neighbor=cell+Plan.DIRS[i]
		if neighbor not in plan: continue
		var p=DOORS[i]
		var c=room_color(plan[neighbor].kind) if room.cleared else RED
		draw_set_transform(p,i*PI/2.0)
		rect(-9,-54,40,108,INK)
		rect(-5,-49,34,98,c.darkened(0.64))
		for yy in [-51,44]:
			rect(-13,yy,44,8,edge)
			rect(-13,yy,19,5,c)
		if room.cleared:
			for j in 2:
				var xx=-24+j*13+sin(clock*5)*3
				draw_polyline(PackedVector2Array([Vector2(xx-7,-12),Vector2(xx+4,0),Vector2(xx-7,12)]),c,4)
		else:
			for a in 5: rect(-4,-41+a*18,28,6,edge)
			rect(-8,-6,32,12,c)
		draw_set_transform(Vector2.ZERO)
		glow(p,76,c,0.26)
		if room.cleared:
			var anchor=p-Vector2(Plan.DIRS[i])*56
			rect(anchor.x-24,anchor.y-13,48,25,Color(INK,0.86))
			mid(D.ROOMS[plan[neighbor].kind],anchor.x,anchor.y+6,15,c,true)
	for b in crates:
		shadow(b+Vector2(0,18),29)
		icon("crate",b-Vector2(0,16),3.2)
	if room.kind=="shop":
		Shop.draw_room(self)
	elif can_interact():
		var col=room_color(room.kind)
		glow(CENTER,130,col,0.34)
		if room.exit:
			col=MINT
			for n in 3:
				draw_arc(CENTER,48+n*8,clock+n*2,clock+n*2+4.7,40,col,3,true)
			diamond(CENTER,29+sin(clock*4)*5,col)
			diamond(CENTER,13,col,true)
		else:
			icon({"treasure":"chest","event":"stone"}[room.kind],CENTER+Vector2(0,-24+sin(clock*3)*3),5)
		var prompt = ("结束行动" if depth==D.total_floors() else "进入下一层") if room.exit else {"treasure":"开启宝箱","event":"调查遗迹"}[room.kind]
		rect(542,443,196,36,INK)
		var verb=("轻触" if nearby() else "靠近后轻触") if touch.enabled else ("E    " if nearby() else "靠近后按 E    ")
		mid(verb+prompt,640,468,17,col,true)
	for i in 34:
		var p=Vector2(90+fmod(i*317+clock*10,1100),132+fposmod(i*179+clock*(-19 if zone!=3 else 23),479))
		rect(p.x,p.y,3,3,Color(light,0.48+sin(clock*2+i)*0.28))

func shadow(p,r):
	draw_set_transform(p,0,Vector2(1,0.32))
	draw_circle(Vector2.ZERO,r,Color("77080a11"))
	draw_set_transform(Vector2.ZERO)

func room_color(kind):
	return {"fight":WHITE,"elite":Color("d7a2ff"),"exit":MINT,"boss":RED,"shop":Color("6fbaff"),"event":Color("ed98f2"),"treasure":GOLD}[kind]

const WALK_SHEETS = [
	preload("res://art/pixel/animations/amiya.png"),
	preload("res://art/pixel/animations/chen.png"),
	preload("res://art/pixel/animations/kaltsit.png"),
	preload("res://art/pixel/animations/texas.png"),
	preload("res://art/pixel/animations/exusiai.png"),
	preload("res://art/pixel/animations/hoshiguma.png"),
	preload("res://art/pixel/animations/swire.png"),
	preload("res://art/pixel/animations/lin.png"),
	preload("res://art/pixel/animations/nian.png"),
	preload("res://art/pixel/animations/dusk.png"),
	preload("res://art/pixel/animations/ling.png"),
	preload("res://art/pixel/animations/chongyue.png"),
	preload("res://art/pixel/animations/shu.png"),
	preload("res://art/pixel/animations/yu.png"),
	preload("res://art/pixel/animations/wang.png"),
	preload("res://art/pixel/animations/lappland.png"),
	preload("res://art/pixel/animations/vulpisfoglia.png"),
	preload("res://art/pixel/animations/penance.png"),
	preload("res://art/pixel/animations/vigil.png"),
	preload("res://art/pixel/animations/bellone.png"),
	preload("res://art/pixel/animations/suzuran.png"),
	preload("res://art/pixel/animations/angelina.png"),
	preload("res://art/pixel/animations/saga.png"),
	preload("res://art/pixel/animations/haruka.png"),
	preload("res://art/pixel/animations/mizuki.png"),
	preload("res://art/pixel/animations/talulah.png"),
	preload("res://art/pixel/animations/toska.png"),
	preload("res://art/pixel/animations/hellagur.png"),
	preload("res://art/pixel/animations/dominion.png"),
	preload("res://art/pixel/animations/viy.png"),
	preload("res://art/pixel/animations/zima.png"),
	preload("res://art/pixel/animations/rosa.png"),
	preload("res://art/pixel/animations/lodestar.png"),
	preload("res://art/pixel/animations/irene.png"),
	preload("res://art/pixel/animations/lumen.png"),
	preload("res://art/pixel/animations/thorns.png"),
	preload("res://art/pixel/animations/mlynar.png"),
	preload("res://art/pixel/animations/nearl.png"),
	preload("res://art/pixel/animations/blemishine.png"),
	preload("res://art/pixel/animations/flametail.png"),
	preload("res://art/pixel/animations/fartooth.png")
]
# Source coordinates of the ground under the torso. Hair and tails are asymmetric.
const PIVOTS = [
	[Vector2(230,435),Vector2(677,435),Vector2(1120,435),Vector2(1565,435),
	Vector2(226,872),Vector2(656,872),Vector2(1088,872),Vector2(1512,872)],
	[Vector2(251,416),Vector2(697,416),Vector2(1141,416),Vector2(1584,416),
	Vector2(247,865),Vector2(690,865),Vector2(1112,865),Vector2(1555,865)],
	[Vector2(226,414),Vector2(671,414),Vector2(1113,414),Vector2(1559,414),
	Vector2(226,860),Vector2(655,860),Vector2(1088,860),Vector2(1525,860)],
	[Vector2(248,419),Vector2(694,418),Vector2(1139,419),Vector2(1582,418),
	Vector2(247,867),Vector2(689,864),Vector2(1106,865),Vector2(1553,865)],
	[Vector2(222,416),Vector2(667,421),Vector2(1109,421),Vector2(1554,421),
	Vector2(232,872),Vector2(664,872),Vector2(1087,872),Vector2(1531,872)],
	[Vector2(246,419),Vector2(686,419),Vector2(1134,419),Vector2(1579,419),
	Vector2(244,862),Vector2(686,862),Vector2(1117,863),Vector2(1557,862)],
	[Vector2(248,401),Vector2(693,402),Vector2(1136,402),Vector2(1581,402),
	Vector2(238,852),Vector2(682,852),Vector2(1118,852),Vector2(1562,852)],
	[Vector2(242,417),Vector2(682,417),Vector2(1129,417),Vector2(1571,417),
	Vector2(237,868),Vector2(675,868),Vector2(1100,868),Vector2(1547,868)],
	[Vector2(249,417),Vector2(699,417),Vector2(1140,417),Vector2(1583,417),
	Vector2(247,864),Vector2(691,864),Vector2(1114,864),Vector2(1556,864)],
	[Vector2(249,416),Vector2(698,416),Vector2(1140,416),Vector2(1583,416),
	Vector2(242,861),Vector2(685,861),Vector2(1110,861),Vector2(1554,861)],
	[Vector2(247,411),Vector2(690,411),Vector2(1137,411),Vector2(1580,411),
	Vector2(244,859),Vector2(688,859),Vector2(1115,859),Vector2(1556,859)],
	[Vector2(249,414),Vector2(691,414),Vector2(1137,414),Vector2(1581,414),
	Vector2(237,865),Vector2(684,865),Vector2(1109,865),Vector2(1555,865)],
	[Vector2(248,419),Vector2(684,419),Vector2(1137,419),Vector2(1578,419),
	Vector2(245,865),Vector2(688,865),Vector2(1114,865),Vector2(1554,865)],
	[Vector2(246,415),Vector2(687,415),Vector2(1133,415),Vector2(1577,415),
	Vector2(244,865),Vector2(688,865),Vector2(1104,865),Vector2(1560,865)],
	[Vector2(247,418),Vector2(690,418),Vector2(1135,418),Vector2(1581,418),
	Vector2(245,861),Vector2(683,861),Vector2(1110,861),Vector2(1552,861)],
	[Vector2(241,426),Vector2(681,431),Vector2(1139,426),Vector2(1582,431),Vector2(249,871),Vector2(683,871),Vector2(1129,871),Vector2(1561,871)],
	[Vector2(245,423),Vector2(676,426),Vector2(1128,420),Vector2(1570,426),Vector2(243,872),Vector2(679,872),Vector2(1109,872),Vector2(1575,872)],
	[Vector2(245,426),Vector2(677,427),Vector2(1134,421),Vector2(1576,426),Vector2(239,872),Vector2(686,872),Vector2(1115,872),Vector2(1569,872)],
	[Vector2(223,425),Vector2(680,425),Vector2(1113,425),Vector2(1570,426),Vector2(238,873),Vector2(665,873),Vector2(1111,873),Vector2(1547,873)],
	[Vector2(226,417),Vector2(666,414),Vector2(1114,417),Vector2(1562,414),Vector2(231,860),Vector2(659,860),Vector2(1103,860),Vector2(1543,860)],
	[Vector2(234,418),Vector2(674,418),Vector2(1121,418),Vector2(1563,418),Vector2(238,869),Vector2(666,869),Vector2(1103,869),Vector2(1556,869)],
	[Vector2(237,422),Vector2(680,422),Vector2(1129,422),Vector2(1569,422),Vector2(239,871),Vector2(678,871),Vector2(1108,871),Vector2(1549,871)],
	[Vector2(231,424),Vector2(669,430),Vector2(1117,424),Vector2(1568,430),Vector2(232,876),Vector2(664,875),Vector2(1104,873),Vector2(1553,873)],
	[Vector2(236,416),Vector2(667,420),Vector2(1125,412),Vector2(1566,420),Vector2(231,863),Vector2(666,863),Vector2(1100,863),Vector2(1554,863)],
	[Vector2(230,415),Vector2(658,416),Vector2(1114,415),Vector2(1555,416),Vector2(221,871),Vector2(650,871),Vector2(1090,871),Vector2(1531,871)],
	[Vector2(234,426),Vector2(675,426),Vector2(1122,426),Vector2(1568,426),Vector2(233,874),Vector2(660,874),Vector2(1103,874),Vector2(1549,874)],
	[Vector2(226,422),Vector2(667,422),Vector2(1116,422),Vector2(1556,421),Vector2(226,874),Vector2(658,872),Vector2(1094,873),Vector2(1539,873)],
	[Vector2(232,429),Vector2(677,430),Vector2(1124,429),Vector2(1563,430),Vector2(235,874),Vector2(656,874),Vector2(1108,874),Vector2(1537,874)],
	[Vector2(221,416),Vector2(658,418),Vector2(1106,416),Vector2(1556,418),Vector2(215,863),Vector2(655,863),Vector2(1096,863),Vector2(1541,863)],
	[Vector2(232,430),Vector2(670,430),Vector2(1119,429),Vector2(1560,430),Vector2(223,875),Vector2(656,875),Vector2(1097,875),Vector2(1568,875)],
	[Vector2(227,422),Vector2(668,420),Vector2(1114,422),Vector2(1552,419),Vector2(225,874),Vector2(658,874),Vector2(1092,873),Vector2(1560,873)],
	[Vector2(231,418),Vector2(679,430),Vector2(1119,423),Vector2(1565,424),Vector2(228,872),Vector2(643,872),Vector2(1090,872),Vector2(1536,872)],
	[Vector2(226,420),Vector2(665,432),Vector2(1119,420),Vector2(1552,432),Vector2(225,873),Vector2(661,873),Vector2(1092,874),Vector2(1542,874)],
	[Vector2(238,422),Vector2(675,426),Vector2(1117,424),Vector2(1562,424),Vector2(242,875),Vector2(678,874),Vector2(1111,875),Vector2(1571,875)],
	[Vector2(220,420),Vector2(657,423),Vector2(1111,420),Vector2(1545,423),Vector2(222,875),Vector2(651,875),Vector2(1098,874),Vector2(1545,874)],
	[Vector2(219,425),Vector2(653,431),Vector2(1109,425),Vector2(1540,431),Vector2(222,873),Vector2(664,873),Vector2(1088,873),Vector2(1551,873)],
	[Vector2(240,417),Vector2(681,425),Vector2(1128,422),Vector2(1566,422),Vector2(232,871),Vector2(674,870),Vector2(1090,870),Vector2(1540,871)],
	[Vector2(232,422),Vector2(666,426),Vector2(1125,422),Vector2(1561,426),Vector2(232,876),Vector2(660,876),Vector2(1090,876),Vector2(1566,876)],
	[Vector2(241,427),Vector2(678,428),Vector2(1128,428),Vector2(1569,428),Vector2(244,872),Vector2(675,872),Vector2(1107,872),Vector2(1561,872)],
	[Vector2(242,432),Vector2(681,432),Vector2(1129,431),Vector2(1560,432),Vector2(239,876),Vector2(677,876),Vector2(1113,876),Vector2(1560,875)],
	[Vector2(221,431),Vector2(670,431),Vector2(1114,432),Vector2(1563,431),Vector2(229,875),Vector2(660,875),Vector2(1104,875),Vector2(1520,875)]
]
const HEIGHTS = [432.0,410.0,405.0,398.0,416.0,396.0,384.0,405.0,
	409.0,405.0,401.0,409.0,406.0,408.0,406.0,
	413.0,420.0,413.0,420.0,406.0,403.0,421.0,412.0,408.0,408.0,
	421.0,419.0,425.0,387.0,419.0,412.0,418.0,422.0,418.0,426.0,417.0,
	417.0,430.0,414.0,428.0,429.0]

func operator_region(i,frame):
	if i>=D.HOSHIGUMA:
		var size=WALK_SHEETS[i].get_size()/Vector2(4,2)
		var corner=Vector2(frame%4,floori(frame/4.0))*size
		# Allow room for left-trailing hair and tails on the second row.
		if i>=D.LAPPLAND and frame>=motion.WINDUP:corner.x-=16.0
		return Rect2(corner,size)
	var pivot=PIVOTS[i][frame]
	var extent=Vector2(384,435 if i==0 else 414)
	if i==D.EXUSIAI:extent=Vector2(384,minf(420,pivot.y))
	return Rect2(pivot-Vector2(extent.x/2,extent.y),extent)

func draw_operator(i,feet,height,face,mod,idle_lift,channeling=false):
	var frame=motion.RELEASE if channeling else motion.frame()
	if i==D.HOSHIGUMA and state!="deck" and buffs[2]>0 and attack_time>0:frame=motion.RELEASE
	if i==D.NIAN:
		var back_feet=feet-Vector2(0,idle_lift if frame==motion.IDLE else 0.0)
		Equipment.SuiGear.NianFX.behind(self,back_feet,face,height,state!="deck")
	var scale_px=height/HEIGHTS[i]
	var pivot=PIVOTS[i][frame]
	var source=operator_region(i,frame)
	var lift=idle_lift if frame==motion.IDLE else 0.0
	draw_set_transform((feet-Vector2(0,lift)).round(),0,Vector2(face,1))
	draw_texture_rect_region(WALK_SHEETS[i],Rect2((source.position-pivot)*scale_px,source.size*scale_px),source,mod)
	draw_set_transform(Vector2.ZERO)

const MON_SHEET = preload("res://art/pixel/mon3tr.png")
const MON_FRAMES = [Rect2(25,65,674,588),Rect2(734,48,696,515),Rect2(1450,112,722,602)]

const MON_EYES=[Vector2(494,382),Vector2(1188,337),Vector2(1916,419)]

func mon_pose():
	var p=mon.p
	var age=CLAW_PERIOD-mon.cd
	var raising=mon.raise>0.0
	var striking=age<0.15 and not mon.swipe.is_zero_approx()
	var frame=1 if raising else (2 if striking else 0)
	var dive=(1.0-smoothstep(0.04,0.26,age)) if not mon.swipe.is_zero_approx() else 0.0
	var drift=sin(clock*4.4)
	var direction=mon.swipe
	var face=mon.face
	if striking and absf(direction.x)>0.025:face=signf(direction.x)
	var center=p+Vector2(0,-49+drift*5)-Vector2(5*face,10)*mon.raise/CLAW_RAISE
	# Swing the leading hook toward the target, including above and below.
	var swing=Vector2(12*direction.x-25*face*(1-absf(direction.x)),11+direction.y*21)
	swing-=direction*clampf(63-mon.span,0,36)
	center+=swing*dive
	var angle=(0.045*sin(clock*4.4+0.7)+dive*direction.y*0.95)*face
	var eye=(MON_EYES[frame]-MON_FRAMES[frame].get_center())*0.178
	eye.x*=face
	return {"frame":frame,"center":center,"eye":center+eye.rotated(angle),"angle":angle,"face":face,"radius":32+drift*2+dive*7}

func _physics_process(dt):
	super(dt)
	if state=="play" and not mon.is_empty() and buffs[2]>0:
		eye_history.push_front(mon_pose().eye)
		if eye_history.size()>11:eye_history.pop_back()

func draw_mon():
	var p=mon.p
	var pose=mon_pose()
	var center=pose.center
	var face=pose.face
	var angle=pose.angle
	var source=MON_FRAMES[pose.frame]
	var size=source.size*0.178
	var strong=buffs[2]>0
	var col=VFX.RUBY if strong else VFX.SUN
	shadow(p+Vector2(0,27),pose.radius)
	glow(center,94,col,0.29)
	if strong:VFX.mist(self,center,face)
	if buffs[1]>0:VFX.aura(self,center,false)
	draw_set_transform(center.round(),angle,Vector2(face,1))
	draw_texture_rect_region(MON_SHEET,Rect2(-size/2,size),source,Color(2,1.4,1.4) if mon.immune>0.34 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if buffs[1]>0:VFX.aura(self,center,true)
	if strong:VFX.eye(self,pose.eye,face)
	var label_y=clampf(p.y+43,140,614)
	rect(p.x-36,label_y,72,7,INK)
	rect(p.x-35,label_y+1,70.0*mon.hp/D.MON_HP,5,col)

# Source rectangles follow silhouette boundaries, not mathematical cell centres.
const SQUADS=[
	[Rect2(69,87,318,302),Rect2(459,55,330,334),Rect2(885,61,298,328),Rect2(47,444,357,349),Rect2(442,519,354,255),Rect2(850,451,371,342),Rect2(32,915,370,270),Rect2(440,858,380,327),Rect2(852,857,368,328)],
	[Rect2(57,65,330,322),Rect2(450,54,331,333),Rect2(868,65,344,322),Rect2(36,459,331,317),Rect2(427,532,370,235),Rect2(880,459,353,317),Rect2(25,914,354,267),Rect2(436,858,382,323),Rect2(855,870,314,311)],
	[Rect2(40,43,340,341),Rect2(463,44,345,340),Rect2(872,40,317,344),Rect2(45,436,360,340),Rect2(445,421,328,355),Rect2(868,436,334,340),Rect2(32,828,408,352),Rect2(446,828,383,352),Rect2(844,828,400,352)],
	[Rect2(55,96,436,365),Rect2(582,64,415,397),Rect2(1110,59,337,402),Rect2(65,562,434,393),Rect2(559,638,423,303),Rect2(1062,563,444,392)],
	[Rect2(38,74,371,298),Rect2(486,53,341,319),Rect2(885,39,336,333),Rect2(41,447,369,339),Rect2(452,452,369,334),Rect2(909,452,309,334),Rect2(35,849,368,358),Rect2(434,865,395,342),Rect2(852,852,382,355)],
	[Rect2(70,91,430,348),Rect2(575,64,423,375),Rect2(1117,67,323,378),Rect2(67,543,374,419),Rect2(562,539,445,423),Rect2(1104,545,360,417)]
]
const BOSS_RECTS=[
	[Rect2(15,6,312,350),Rect2(365,6,325,350),Rect2(703,6,383,350)],
	[Rect2(53,370,259,344),Rect2(373,370,285,344),Rect2(691,370,395,344)],
	[Rect2(35,723,252,345),Rect2(365,723,295,345),Rect2(674,723,412,345)],
	[Rect2(39,1081,253,353),Rect2(360,1081,290,353),Rect2(685,1081,401,353)],
	[Rect2(40,0,301,403),Rect2(449,0,309,403),Rect2(836,0,418,403)],
	[Rect2(74,24,528,651),Rect2(702,24,571,651),Rect2(1380,24,729,651)],
	[Rect2(23,840,313,375),Rect2(407,840,334,375),Rect2(802,840,452,375)]
]
const BOSS_X=[[178,532,838],[174,505,827],[158,505,802],[167,497,818],[192,607,1000],[355,988,1710],[196,586,1017]]

func enemy_sprite(e,foot,bob,mod):
	var boss=e.boss>=0
	var striking=e.pose>0
	var frame=0
	var direction=e.face
	var dest
	var source
	var sheet
	if boss:
		frame=2 if striking else (1 if e.cd<0.29 or (e.walk and bob>0.1) else 0)
		if e.boss==5:
			for w in warnings:
				if w.get("type","")=="直投":
					frame=1 if w.time>0.12 else 2
					direction=1 if w.dir.x>0 else -1
		if e.stun>0:frame=0
		source=BOSS_RECTS[e.boss][frame]
		sheet=PATRIOT if e.boss==5 else (LEADERS_A if e.boss<4 else LEADERS_B)
		var ratio=[106,106,104,100,118,132,114][e.boss]/source.size.y
		dest=Rect2(Vector2(source.position.x-BOSS_X[e.boss][frame],-source.size.y)*ratio,source.size*ratio)
	else:
		sheet=pics["squad"+str(zone)]
		source=SQUADS[zone][e.skin]
		var height=78 if room.kind=="elite" else 64
		var ratio=height/maxf(source.size.y,source.size.x*0.74)
		var size=source.size*ratio
		dest=Rect2(Vector2(-size.x/2,-size.y),size)
	var wind=clampf((0.23-e.cd)/0.23,0,1)
	var lunge=sin(PI*e.pose/(0.33 if boss else 0.21))
	var tilt=0.0 if boss else 0.055*bob-wind*0.1+lunge*0.18
	var pivot=foot+Vector2(direction*(lunge*9-wind*4),-absf(bob)*(4 if e.walk else 1.5))
	if e.flash>0 and not training.active:pivot.x+=sin(e.flash*55)*4
	draw_set_transform(pivot.round(),tilt*direction,Vector2(direction,1))
	draw_texture_rect_region(sheet,dest,source,mod)
	draw_set_transform(Vector2.ZERO)
	if e.boss==5:
		var throwing=warnings.any(func(w):return w.get("type","")=="投枪")
		var flying=bullets.any(func(b):return b.style=="javelin")
		var embedded=fx.any(func(f):return f.kind=="spear")
		if not throwing and not flying and not embedded:
			var grip=[Vector2(38,-48),Vector2(47,-76),Vector2(68,-61)][frame]
			var a=[-1.49,-1.09,-0.12][frame]
			var base=pivot+Vector2(grip.x*direction,grip.y)
			var axis=Vector2(cos(a)*direction,sin(a))
			VFX.black_spear(self,base+axis*92,axis.angle())


func actors():
	draw_ground_effects()
	draw_danger()
	draw_fighter()
	draw_popups()
	draw_foe_status()

func draw_ground_effects():
	if selected==D.TEXAS:TexasFX.field(self)
	if selected in [D.HOSHIGUMA,D.SWIRE,D.LIN]:LungmenFX.field(self)
	if Sui.KAZIMIERZ.has(selected):KazimierzFX.field(self)
	elif Sui.IBERIA.has(selected):IberiaFX.field(self)
	elif Sui.STUDENTS.has(selected):StudentFX.field(self)
	elif Sui.URSUS.has(selected):UrsusFX.field(self)
	elif Sui.HIGASHI.has(selected):EastFX.field(self)
	elif Sui.SIRACUSA.has(selected):SirFX.field(self)
	elif sui!=null:SuiFX.field(self)
	for effect in fx:
		if effect.kind=="sir_judgment":SirFX.Judgment.wave(self,effect)
		if effect.kind in ["ink","ink_bloom","whirlpool","tide","feast"]:SuiFX.effect(self,effect,effect.time/effect.life)
		if effect.kind=="storm":TexasFX.storm(self,effect)
		if effect.kind=="sword_rain":TexasFX.rain(self,effect)
		if effect.kind=="drizzle":TexasFX.drizzle(self,effect)
		if effect.kind=="frost":
			var alpha=minf(effect.time,1.0)
			draw_circle(effect.p,effect.size,Color(Leaders.ICE,0.23*alpha))
			for j in 6:
				var radial=Vector2.from_angle(j*TAU/6)
				draw_line(effect.p,effect.p+radial*effect.size,Color(Leaders.ICE,0.6*alpha),3)
				diamond(effect.p+radial*effect.size*0.74,6,Color(WHITE,0.65*alpha))

func draw_danger():
	if not rain.is_empty():EncounterFX.fire_lane(self)
	for w in warnings:
		var kind=w.get("type","")
		if kind in [Leaders.Patriot.RING,Leaders.Patriot.CROSS]:
			EncounterFX.formation_warning(self,w)
			continue
		if kind=="虫爆":
			EncounterFX.slug_warning(self,w)
			continue
		if kind=="直投" or (kind=="投枪" and w.life-w.time<0.36):continue
		var col=Leaders.ICE if w.ice else (Leaders.VIOLET if kind=="紫箭" else RED)
		if kind=="紫箭":
			draw_line(w.source,w.p,Color(col,0.52),4,true)
			diamond(w.p,w.r*0.54,col)
		draw_circle(w.p,w.r,Color(col,0.16))
		draw_arc(w.p,w.r,0,TAU,42,col,3)
		var fraction=(w.life-w.time-0.36)/(w.life-0.36) if kind=="投枪" else 1.0-w.time/w.life
		draw_circle(w.p,w.r*clampf(fraction,0,1),Color(col,0.31))
		if kind!="" and kind!="ice":
			var caption=("C4   %.1f"%maxf(w.time,0.0)) if kind=="C4" else kind
			var top=w.p.y-103 if w.p.y>219 else w.p.y+38
			rect(w.p.x-33,top,66,23,Color(INK,0.9))
			mid(caption,w.p.x,top+17,15,GOLD if kind=="C4" and w.time>1.05 else WHITE,true)
	for e in enemies:
		var boss=e.boss>=0
		var elite=room.kind=="elite"
		var r=e.r
		var bob=0.0 if training.active else sin(clock*(12 if e.walk else 4)+e.phase)
		var base=e.p+Vector2(0,r*0.9)
		shadow(base,r*1.32)
		var lift=0.0 if training.active else sin(PI*e.get("air",0.0)/0.45)*38
		if selected==D.HARUKA and e.get("float_left",0)>0 and not training.active:
			lift=EastFX.lift(e)
		if e.get("loft",0)>0:lift=maxf(lift,IberiaFX.Verdict.lift(e))
		base.y-=lift
		if boss or elite:
			glow(e.p,r*2.45,RED if boss else Color.VIOLET,0.37)
		var modulate_foe = Color(2.4,1.8,1.8) if e.flash>0 else Color.WHITE
		if e.cd>0 and e.cd<0.28:
			modulate_foe=Color(1.8,1.15,0.85)
		enemy_sprite(e,base,bob,modulate_foe)
		IberiaFX.mark(self,e,lift)
		KazimierzFX.mark(self,e,lift)
		if Sui.STUDENTS.has(selected):StudentFX.mark(self,e)
		elif Sui.URSUS.has(selected):UrsusFX.mark(self,e)
		elif Sui.HIGASHI.has(selected):EastFX.mark(self,e,lift)
		elif Sui.SIRACUSA.has(selected):SirFX.marks(self,e)
		elif sui!=null and not Sui.IBERIA.has(selected) and not Sui.KAZIMIERZ.has(selected):SuiFX.marks(self,e,lift)
		if not boss:
			var y=e.p.y-47-(13 if elite else 0)-lift
			rect(e.p.x-r-2,y-2,r*2+4,8,INK)
			rect(e.p.x-r,y,r*2*e.hp/e.max,4,RED if not elite else Color.VIOLET)
		if elite:
			var x=e.p.x
			var y=e.p.y-77-lift
			rect(x-11,y,22,8,GOLD)
			for dx in [-11,-2,7]: rect(x+dx,y-5,5,6,GOLD)
		if e.stun<=0 and e.cd<0.32 and e.cd>0:
			diamond(e.p+Vector2(0,-62 if not boss else -92),7,RED,true)
	if not enemies.is_empty():
		var target_e=nearest(player)
		if selected==D.BLEMISHINE:target_e=sui.priority(self)
		if selected==D.FARTOOTH:target_e=sui.priority(self) if sui.stance(self)==0 else null
		if target_e!=null:
			var p=target_e.p
			for j in 4:
				var a=j*PI/2
				draw_arc(p,target_e.r+11,a+0.36,a+1.2,8,Color(WHITE,0.72),2,true)
	for w in warnings:
		if w.get("type","") in ["投枪","直投"]:VFX.telegraph(self,w)

func draw_fighter():
	if not mon.is_empty():draw_mon()
	if selected in [D.LING,D.DUSK]:SuiFX.companions(self)
	if Sui.SIRACUSA.has(selected):SirFX.Familiars.draw(self)
	shadow(player+Vector2(0,19),30)
	for effect in fx:
		if effect.kind=="dash_dust":VFX.dash_dust(self,effect)
		elif effect.kind=="sir_slam":SirFX.slam(self,effect.p,effect.size,1.0-effect.time/effect.life)
	# Particle mode fires more rapidly than a full arm swing. Hold the release
	# pose through overlapping pulses and aim both hand and staff at the latest hit.
	var beam=null
	if selected==D.ANGELINA:
		for i in range(fx.size()-1,-1,-1):
			if fx[i].kind=="sir_beam":
				beam=fx[i].p
				break
	var wobble=sin(clock*4)*1.6 if beam==null and motion.frame()==motion.IDLE and freeze_left<=0 else 0.0
	var direction=motion.direction if motion.phase<1.0 else aim
	if beam!=null:direction=player.direction_to(beam)
	var face=signf(direction.x) if absf(direction.x)>0.025 else facing
	var offset=player-Vector2(0,22+wobble)
	var mod=Color(1,1,1,0.48) if boss_intro<=0 and freeze_left<=0 and hurt_time>0 and int(clock*14)%2==1 else Color.WHITE
	glow(player,64,tint,0.18)
	var arts=selected==0 and (buffs[0]>0 or buffs[1]>0 or buffs[2]>0 or amiya_cast>0)
	if arts:VFX.sigil(self,offset)
	if selected==D.EXUSIAI:ExusiaiFX.glory(self)
	if freeze_left>0:EncounterFX.crystal(self,false)
	var float_up=11+3*sin(run_time*7) if selected==D.ANGELINA and buffs[1]>0 else 0.0
	var parasol=selected==D.MIZUKI and buffs[2]>0
	if Sui.KAZIMIERZ.has(selected):
		Equipment.KazimierzGear.held(self,selected,player+Vector2(0,19-wobble),motion.frame(),face,84.0,true,true)
	if selected==D.LODESTAR:
		Equipment.IberiaGear.held(self,selected,player+Vector2(0,19-wobble),motion.frame(),face,84.0,true,true)
	if Sui.STUDENTS.has(selected):
		var tip=Equipment.StudentGear.held(self,selected,player+Vector2(0,19-wobble),motion.frame(),face,84.0,true,true)
		if selected==D.ROSA:StudentFX.Rosa.lines(self,tip)
	elif Sui.URSUS.has(selected):
		Equipment.UrsusGear.held(self,selected,player+Vector2(0,19-wobble),motion.frame(),face,84.0,true,true)
	if parasol:Equipment.EastGear.parasol(self,player+Vector2(0,19-wobble),face)
	elif selected in [D.SAGA,D.HARUKA,D.MIZUKI] and motion.phase<1:
		Equipment.EastGear.held(self,selected,player+Vector2(0,19-wobble),motion.frame(),face,84.0,true,true)
	draw_operator(selected,player+Vector2(0,19-float_up),84.0,face,mod,wobble,beam!=null)
	if player_stun<=0 and chill_left<=0 and freeze_left<=0 and burn_left<=0:
		diamond(player-Vector2(0,(106 if parasol else 78)+wobble),6,tint,true)
	if shield:
		draw_circle(offset,50,Color(WHITE,0.09))
		draw_arc(offset,50,0,TAU,64,Color.WHITE,3,true)
		draw_arc(offset,54,clock*2,clock*2+2.2,30,Color.WHITE,2,true)
	if arts:VFX.lightning(self,offset)
	var staff_tip=Equipment.in_battle(self,direction,face,wobble+float_up,beam)
	if Sui.KAZIMIERZ.has(selected):KazimierzFX.overlay(self,staff_tip)
	elif Sui.IBERIA.has(selected):IberiaFX.overlay(self,staff_tip)
	elif Sui.STUDENTS.has(selected):StudentFX.overlay(self,staff_tip)
	elif Sui.URSUS.has(selected):UrsusFX.overlay(self)
	elif Sui.HIGASHI.has(selected):EastFX.overlay(self)
	elif Sui.SIRACUSA.has(selected):SirFX.overlay(self)
	elif sui!=null:SuiFX.operator(self)
	for effect in fx:
		if effect.kind=="sheath":Equipment.sheath_slash(self,effect,effect.time/effect.life)
		if effect.kind in ["fist","uplift","landing","master_strike"]:
			SuiFX.effect(self,effect,effect.time/effect.life)
		if effect.kind=="twin_slash":TexasFX.swipe(self,effect,effect.time/effect.life)
		if effect.kind=="dash_wind":VFX.dash_wind(self,effect)
	if freeze_left>0:EncounterFX.crystal(self,true)
	var bubble_batch=null
	for b in bullets:
		if b.style==Leaders.Patriot.SHARD:
			EncounterFX.shard(self,b)
			continue
		if b.style in ["harpoon","iberia","quill"]:continue # Drawn in the operator pass.
		if b.style=="ursus":
			UrsusFX.projectile(self,b)
			continue
		if b.style=="siracusa":
			if selected==D.HARUKA:
				if bubble_batch==null:bubble_batch=EastFX.Batch.new()
				EastFX.bubble_b(bubble_batch,b.p,9,run_time*5,1.0)
			else:SirFX.projectile(self,b,staff_tip)
			continue
		if b.style in ["ink_drop","go_stone","lantern"]:
			SuiFX.projectile(self,b)
			continue
		if b.style=="token":
			LungmenFX.token(self,b)
			continue
		if b.style=="tracer":
			ExusiaiFX.tracer(self,b)
			continue
		if b.get("chimera",false):
			VFX.chimera_orb(self,b)
			continue
		if b.style!="":
			VFX.projectile(self,b)
			continue
		var p=b.p
		var c=b.color
		var r=b.r
		glow(p,r*3.1,c,0.58)
		draw_line(p,p-b.v.normalized()*r*2.7,Color(c,0.62),r)
		draw_circle(p,r+2,INK if b.ally else Color("920f33"))
		draw_circle(p,r,c)
		if b.orb:
			draw_circle(p,r-2,Color("200817"))
			draw_arc(p,r*0.62,clock*8,clock*8+4.2,16,Color("e9003e"),2)
			draw_circle(p,2,RED)
		else:draw_circle(p,r*0.47,WHITE)
	if bubble_batch!=null:bubble_batch.flush(self,false)
	var east_batch=null
	for effect in fx:
		var k=effect.time/effect.life
		var p=effect.p
		var c=Color(effect.color,minf(1,k*1.7))
		var r=effect.size
		var a=effect.angle
		if effect.kind in ["sir_slam","sir_judgment","east_tide","east_cross","east_rally"]:continue
		if effect.kind.begins_with("ib_") or effect.kind.begins_with("kz_"):continue
		if effect.kind.begins_with("st_"):
			StudentFX.effect(self,effect,1.0-k)
			continue
		if effect.kind.begins_with("us_"):
			UrsusFX.effect(self,effect,1.0-k)
			continue
		if effect.kind=="east_foam" or effect.kind=="east_koi":
			if east_batch==null:east_batch=EastFX.Batch.new()
			EastFX.effect_b(east_batch,effect,1.0-k)
			continue
		if east_batch!=null:
			east_batch.flush(self)
			east_batch=null
		if effect.kind.begins_with("east_"):
			EastFX.effect(self,effect,1.0-k)
			continue
		if effect.kind.begins_with("sir_"):
			SirFX.effect(self,effect,k,staff_tip)
			continue
		match effect.kind:
			"azure_cast","azure_stroke","azure_bloom","go_gate","go_impact","go_hit":
				SuiFX.effect(self,effect,k)
			"sui_link","sui_sweep","sui_hit","thrust_guard","seal","sow","rice_heal","blaze","ember","ink_arc","ink_cut","toast_gold","dragon_arc":
				SuiFX.effect(self,effect,k)
			"guard_up","bash","saw","thorn","dividend","delivery","champagne","coin_stream","glass_up","glass_break","prism":
				LungmenFX.effect(self,effect)
			"ex_hit":ExusiaiFX.hit(self,effect)
			"ex_open":draw_arc(player+Vector2.UP*18,r*(1.0-k*k),0,TAU,64,Color(c,k),3)
			"heal":
				draw_line(effect.source,p,c,k*8,true)
				draw_arc(p,r,0,TAU,36,c,3,true)
				for j in 3:
					var point=p+Vector2((j-1)*27,-64*(1-k)-15)
					rect(point.x-7,point.y-2,14,4,c)
					rect(point.x-2,point.y-7,4,14,c)
			"spear","impact","quake":VFX.strike_ground(self,effect,k)
			"shatter","inferno":VFX.eruption(self,effect,k)
			"thaw":EncounterFX.thaw(self,effect,k)
			"detonate":EncounterFX.detonate(self,effect,k)
			"ice_blast":EncounterFX.ice_blast(self,effect,k)
			"medkit":shop_icon(-1,p-Vector2(0,(1-k)*44),r)
			"sweep":Equipment.white_slash(self,effect,k)
			"ballista":
				draw_circle(p,r,INK)
				diamond(p,r,c)
				draw_arc(p,14,-1.4,1.4,12,c,3,true)
			"claw":
				# Three tapered scratches travel across the enemy, mirrored for a left swipe.
				var side=1 if cos(a)>=0 else -1
				draw_set_transform(p+Vector2.UP*12,a,Vector2(1,side))
				for j in [-1,0,1]:
					var x=j*11
					var end=lerpf(7,38,smoothstep(0,0.52,1-k))
					var edge=PackedVector2Array([Vector2(x-12,-r*k),Vector2(x+4,-16*k),
						Vector2(x+10,3),Vector2(x+15,end),Vector2(x+2,6),Vector2(x-2,-10*k)])
					draw_colored_polygon(edge,c)
					draw_line(Vector2(x-5,-r*k*0.68),Vector2(x+12,end*0.86),Color(WHITE,k),3*k,true)
				draw_set_transform(Vector2.ZERO)
			"ring":
				draw_arc(p,r*(1-k*k),0,TAU,48,c,6*k,true)
			"lane","cut","finisher":VFX.blade(self,effect,k)
			"beam":
				draw_line(p,p+Vector2.UP*500,c,r*k)
				draw_line(p,p+Vector2.UP*500,Color(WHITE,k),r*k*0.48)
			"burst":
				for i in 9:
					var pt=p+Vector2.from_angle(i*TAU/9)*(1-k)*r
					rect(pt.x,pt.y,7*k,7*k,c)
	if east_batch!=null:east_batch.flush(self)

func draw_popups():
	# A later strike can cover the previous one in the same frame.
	# Keep floating text above every swing, including summoned allies.
	for effect in fx:
		if effect.kind!="num" and effect.kind!="skill":continue
		var k=effect.time/effect.life
		var p=effect.p+Vector2.UP*42*(1-k)
		var c=Color(effect.color,minf(1,k*1.7))
		mid(effect.text,p.x+1,p.y+2,effect.size,Color(INK,c.a),true)
		mid(effect.text,p.x,p.y,effect.size,c,true)
	if flash>0: draw_rect(SCREEN,Color(RED,flash))

func draw_foe_status():
	# Keep the stun stars and timer legible above the slash.
	for e in enemies:
		if e.silence>0 or e.arts_down>0:
			TexasFX.status(self,e,e.p-Vector2(0,e.r+26+(13 if room.kind=="elite" else 0)))
		if e.stun<=0:continue
		var height=([106,106,104,100,118,132,114][e.boss]-e.r+25) if e.boss>=0 else (99 if room.kind=="elite" else 70)
		EncounterFX.stars(self,e.p-Vector2(0,height),e.stun)
	EncounterFX.badge(self)

func mini_map(origin,unit):
	var low=Vector2i.ZERO
	var high=Vector2i.ZERO
	for p in plan:
		low=low.min(p)
		high=high.max(p)
	var center=(Vector2(high)+Vector2(low))*0.5
	for p in plan:
		var loc=origin+(Vector2(p)-center)*unit
		for d in [Vector2i.DOWN,Vector2i.RIGHT]:
			if p+d in plan:
				draw_line(loc,loc+Vector2(d)*unit,Color("5c6879"),unit*0.19)
	for p in plan:
		var loc=origin+(Vector2(p)-center)*unit
		var c=room_color(plan[p].kind)
		if plan[p].cleared and plan[p].exit: c=MINT
		var visited=plan[p].seen and plan[p].cleared
		var size=unit*0.73
		if unit<20:
			rect(loc.x-size/2,loc.y-size/2,size,size,c.darkened(0.56) if visited else c)
			if p==cell: outline(loc.x-size/2-1,loc.y-size/2-1,size+2,size+2,GOLD,2)
		else:
			rect(loc.x-size/2,loc.y-size/2,size,size,Color("222937") if not visited else INK)
			outline(loc.x-size/2,loc.y-size/2,size,size,GOLD if p==cell else Color(c,0.55),3 if p==cell else 1)
			mid(D.ROOMS[plan[p].kind],loc.x,loc.y+5,14,c,true)
			if p==cell: diamond(loc-Vector2(0,size/2),5,GOLD,true)

func hud():
	rect(0,0,1280,70,INK)
	rect(0,650,1280,70,INK)
	icon(hero[4],Vector2(55,31),2.55)
	label(hero[0],92,26,18,tint,true)
	label("生命 %d/%d"%[hp,max_hp],91,54,15,RED,true)
	label("护甲 %d/%d"%[armor,max_armor],183,54,15,Color.SKY_BLUE,true)
	if shield:label("护盾",293,54,15,WHITE,true)
	var bar_start=maxi(166,104+ceili(bold.get_string_size(hero[0],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x))
	# Reserve the coin column even when a heavy defender stacks cap relics.
	var spacing=minf(1.0,(360.0-bar_start-7)/(14*max_hp+12*max_armor))
	for i in max_hp:
		rect(bar_start+i*14*spacing,14,11*spacing,13,RED if i<hp else Color("502d3c"))
	var ax=bar_start+7+14*max_hp*spacing
	for i in max_armor:
		rect(ax+i*12*spacing,14,9*spacing,13,Color.SKY_BLUE if i<armor else Color("32435e"))
	if armor<max_armor and can_restore_armor():
		var advance=clampf(1-armor_wait/(ARMOR_STEP/armor_relic_scale()),0,1)
		rect(ax+armor*12*spacing,27-13*advance,9*spacing,13*advance,MINT)
	diamond(Vector2(375,35),10,GOLD,true)
	label(coins,397,42,21,GOLD,true)
	if training.active:
		mid("训练场    /    无限生命",630,31,18,WHITE,true)
		fit_mid("命中 %d    ·    总伤害 %d"%[training.hits,roundi(training.damage)],630,56,15,12,238,GOLD)
	elif cc.active:
		mid("危机合约   /   "+cc.TITLE,630,31,18,WHITE,true)
		mid("目标评分  %d    ·    击败全部敌人"%cc.final_score,630,56,15,GOLD)
	else:
		mid("%02d    /    %s    ·    %d / %d"%[zone+1,D.THEMES[zone][0],D.floor_in_theme(depth),D.FLOORS_PER_THEME],613,31,18,WHITE,true)
		fit_mid("第 %02d 层   ·   %s房   ·   探索 %d / %d"%[depth,D.ROOMS[room.kind],plan.values().filter(func(r):return r.seen).size(),plan.size()],613,56,15,12,270,GRAY)
	if not mon.is_empty():
		mid("Mon3tr",826,29,15,MON_GREEN,true)
		mid("%d / %d"%[mon.hp,mon_max_hp()],826,54,16,WHITE,true)
	elif sui!=null:
		var reading=sui.label(self)
		fit_mid(reading[0],826,29,15,12,120,tint,true)
		fit_mid(reading[1],826,54,16,12,120,WHITE,true)
	else:LungmenFX.hud(self)
	if training.active:TouchHUD.button(self,training.RESET,"重置训练" if touch.enabled else "E  重置训练",TouchHUD.BLUE)
	else:label("藏品  %02d"%inventory.size(),894,30,17,GOLD,true)
	if touch.enabled:
		if not training.active:label("地图 / 暂停",894,54,15,GRAY)
		TouchHUD.combat(self)
	else:
		desktop_actions()
	if room.kind=="boss" and not room.cleared:
		EncounterFX.boss_bar(self)

func desktop_actions():
	if training.active:label("TAB  暂停",1070,43,17,GRAY)
	else:
		label("TAB  地图 / 暂停",894,54,15,GRAY)
		mini_map(Vector2(1140,35),9)
	label("WASD 移动",13,675,14,WHITE,true)
	label("E 重置" if training.active else "E 互动",98,675,14,WHITE,true)
	var dash_color=WHITE if dash_cd<=0 else GRAY
	label("SHIFT  冲刺",13,700,14,dash_color,true)
	label("就绪" if dash_cd<=0 else "%.1fs"%(ceilf(dash_cd*10-0.00001)/10.0),99,700,13,MINT if dash_cd<=0 else GRAY,true,38,HORIZONTAL_ALIGNMENT_RIGHT)
	var dash_span=DASH_COOLDOWN/dash_scale()
	rect(13,706,124,3,Color("374052"))
	rect(13,706,124*clampf(1.0-dash_cd/dash_span,0,1),3,MINT)
	for i in 4:
		var x=151+i*276
		var col=tint if i<3 else GOLD
		var cd=skill_cd[i-1] if i>0 else attack_time
		var total=hero[9][i-1][1]/haste_scale() if i>0 else hero[8]/attack_rate()
		var active=i>0 and buffs[i-1]>0
		var blocked=i==0 and attack_blocked()
		var ready=cd<=0 and not active and not blocked
		var progress=clampf(1-cd/total,0,1)
		var status="按住" if i==0 else ("%.1f 秒"%cd if cd>0 else "就绪")
		if sui!=null and i>0 and not active:
			if sui.available(i-1):
				ready=true
				status="%d / %d"%[sui.charges[i-1],sui.capacity[i-1]]
			if sui.automatic(i-1):
				status="自动" if ready else status
			elif ready:
				var why=sui.reason(self,i-1)
				if why!="":
					ready=false
					status=why
		if selected==D.SWIRE and ready and i in [1,2]:
			var reason=swire.reason(self,i-1)
			if reason!="":
				ready=false
				status=reason
		if active or blocked:
			status="禁用" if blocked else "生效中"
			if selected==D.SWIRE and i==3:status="再按投掷"
			if selected==D.LIN and i==1:status="再按关闭"
			if active and sui!=null and sui.cancellable(i-1):status="再按收回"
			progress=0.0
		rect(x,661,262,48,Color("202633"))
		rect(x,661,42,44,col if ready else Color("414957"))
		mid("JUIO"[i],x+21,691,21,INK if ready else WHITE,true)
		var caption=hero[3] if i==0 else hero[9][i-1][0]
		label(caption,x+52,690,15 if caption.length()>7 else 17,WHITE,true)
		label(status,x+182,689,15,col if ready or active else GRAY,true,68,HORIZONTAL_ALIGNMENT_RIGHT)
		rect(x,705,262*progress,4,col)
		if active:
			rect(x+25,625,212,25,Color(INK,0.92))
			var active_text="剩余  %.1f 秒"%buffs[i-1]
			if selected==D.ZIMA and i==3:active_text="重砸  %d / 5     %.1f 秒"%[sui.blows,buffs[2]]
			if selected==D.LUMEN and i==3:active_text="灯火  %d / 8"%int(buffs[2])
			if selected==D.VIY and i==3:active_text="弹药  %d / 27"%int(buffs[2])
			if selected==2 and (i==1 or mon.is_empty()):
				active_text="攻速提升  %.1f 秒"%buffs[i-1] if i<=2 else "Mon3tr 已退场"
			mid(active_text,x+131,643,15,col,true)
const CATALOG=preload("res://art/items/catalog.png")
const RELICS_ATLAS=preload("res://art/items/relics_atlas.png")
const ATLAS_COLS=30
const ATLAS_CELL=82
const ATLAS_PAD=2
const ATLAS_INNER=78

func shop_icon(id,pos,width=78.0,canvas:CanvasItem=null,show_tier=true):
	if canvas==null:canvas=self
	var box=Rect2((pos-Vector2.ONE*width/2).round(),Vector2.ONE*width)
	if id==-2:
		canvas.draw_line(pos-Vector2(13,0),pos+Vector2(-3,11),GRAY,4)
		canvas.draw_line(pos+Vector2(-3,11),pos+Vector2(17,-12),GRAY,4)
	elif item_icons.has(id):
		canvas.draw_texture_rect(item_icons[id],box,false)
	elif id>=0 and id<D.ITEMS.size():
		var col=id%ATLAS_COLS
		var row=floori(id/float(ATLAS_COLS))
		var source=Rect2(col*ATLAS_CELL+ATLAS_PAD,row*ATLAS_CELL+ATLAS_PAD,ATLAS_INNER,ATLAS_INNER)
		canvas.draw_texture_rect_region(RELICS_ATLAS,box,source)
	else:
		var cols=[4,322,616,935,1249]
		var rows=[9,319,621,908,1213]
		var source=Rect2(cols[3],rows[3],cols[4]-cols[3],rows[4]-rows[3])
		canvas.draw_texture_rect_region(CATALOG,box,source)
	if show_tier and id>=0 and id<D.ITEMS.size():
		var tier=D.item_tier(id)
		if tier>=1:
			var tc=D.TIER_COLORS[tier]
			canvas.draw_rect(box.grow(2),Color(tc,0.22+0.12*tier),false,1.5)

func percent_text(val:float) -> String:
	return "%d%%"%roundi(val*100)

func signed_pct(val:float) -> String:
	return ("+" if val>=0 else "")+percent_text(val)

func fit_mid(text_val:String,cx:float,cy:float,max_px:int,min_px:int,max_w:float,col:Color,strong=false):
	var f=bold if strong else font
	var px=max_px
	while px>min_px and f.get_string_size(text_val,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>max_w:
		px-=1
	mid(text_val,cx,cy,px,col,strong)

func draw_pause_controls():
	if training.active:mid("训练场    /    结束训练不会影响常规行动存档",640,620,17,GOLD)
	elif cc.active:mid("退出将结束本次合约，保留常规行动存档",640,620,17,GOLD)
	else:mid("继续游戏将还原到本层入口，放弃将删除存档" if not checkpoint.failed else "存档写入失败，关闭游戏后可能丢失进度",640,620,17,GOLD)
	PauseView.draw(self)
	if touch.enabled:TouchHUD.pause(self)
	else:
		var hints="TAB / ESC    继续行动        Q    返回标题（保留入层存档）        M    声音"+("关" if muted else "开")+"          F11    全屏          R    放弃本局"
		if cc.active:hints="TAB / ESC    继续行动        Q    返回标题        M    声音        F11    全屏        R    放弃合约"
		if training.active:hints="TAB / ESC    继续训练        Q    返回标题        M    声音        F11    全屏        R    返回选人"
		label(hints,60,663,18,GRAY,false,1160,HORIZONTAL_ALIGNMENT_CENTER)

func overlay():
	draw_rect(Rect2(-touch.margin,SCREEN.size+touch.margin*2),Color(INK,0.86))
	if state=="pause":
		label("行动暂停",93,103,33,WHITE,true)
		TouchHUD.button(self,Touch.PAUSE_SETTINGS,"设置" if touch.enabled else "P   设置",TouchHUD.BLUE)
		var stage="第 %02d 层    /    %s"%[depth,D.THEMES[zone][0]]
		if difficulty.level>0:stage+="    /    难度 %02d"%difficulty.level
		label(cc.TITLE+"    /    %d 分"%cc.final_score if cc.active else stage,95,146,19,GOLD,true)
		mini_map(Vector2(329,366),60)
		draw_pause_controls()
	elif state=="abandon":
		mid("确定放弃本次合约？" if cc.active else "确定放弃本局？",640,297,46,WHITE,true)
		if cc.active:
			mid("返回指标选择，常规行动存档不变",640,368,21,WHITE)
			if touch.enabled:TouchHUD.confirmation(self,"确认放弃")
			else:mid("ENTER    返回指标选择           ESC    取消",640,468,19,tint,true)
			return
		mid("%s     /     第 %02d 层     /     击败 %d     /     藏品 %d     /     %02d:%02d"%[hero[0],depth,kills,inventory.size(),floori(run_time/60),int(run_time)%60],640,368,21,WHITE)
		if touch.enabled:TouchHUD.confirmation(self,"确认放弃")
		else:mid("ENTER    放弃并返回选角           ESC    取消",640,468,19,tint,true)
	else:
		var title="首领藏品"
		var subtitle="选择一件高阶藏品，随后前往出口"
		if state=="event":
			title=D.EVENTS[room.event][0]
			subtitle=D.EVENTS[room.event][1]
		elif room.kind=="treasure":
			title="宝箱藏品"
			subtitle="选择一件藏品带走"
		elif room.kind=="elite":
			title="精英藏品"
			subtitle="精英房已肃清，选择一件藏品"
		mid(title,640,171,36,WHITE,true)
		mid(subtitle,640,215,19,GRAY)
		for i in 3:
			var x=129+i*348
			var c=GOLD if choice==i else GRAY
			var bottom_col=c
			var info
			var bottom=""
			if state=="event":
				info=D.EVENTS[room.event][i+2]
				bottom="选择 0%d"%(i+1)
			else:
				var rid=options[i]
				info=D.ITEMS[rid]
				bottom=D.TIER_NAMES[D.item_tier(rid)]
				bottom_col=D.item_color(rid)
				if choice!=i:c=Color(bottom_col,0.65)
			draw_rect(Touch.card(i),Color("282932") if choice==i else Color("171d28"))
			draw_rect(Touch.card(i),c,false,3 if choice==i else 1.4)
			if state=="event":
				diamond(Vector2(x+163,311),22,c)
				diamond(Vector2(x+163,311),9,c,true)
			else:
				var icon_id=options[i]
				var glow_c=D.item_color(icon_id) if icon_id>=0 else c
				if icon_id!=-2:glow(Vector2(x+163,311),71,glow_c,0.27 if choice==i else 0.18)
				shop_icon(icon_id,Vector2(x+163,311))
			fit_mid(str(info[0]),x+163,375,23,15,296,WHITE,true)
			draw_multiline_string(font,Vector2(x+12,407),str(info[1]),HORIZONTAL_ALIGNMENT_CENTER,302,15,3,WHITE)
			mid(bottom,x+163,473,17,bottom_col,true)
		if touch.enabled:TouchHUD.choices(self)
		else:mid("A / D    切换          E / ENTER    确认"+("          ESC    返回" if state!="reward" else ""),640,640,18,WHITE)
