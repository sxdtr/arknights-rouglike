extends RefCounted
## Four playing cards share the border engraving; only the selected one is ivory.
const Screen=preload("res://scripts/crossline/screen.gd")
const Deck=preload("res://scripts/crossline/deck_view.gd")
const RANKS=preload("res://art/crossline/ranks.svg")
const ENGRAVING=preload("res://art/crossline/rank_frame.svg")
const WHITE=Color("fafafa")
const INK=Color("0c0c0c")
const GREY=Color("b6b6b6")
const DARK=Color("131313")
const MODES=["人机对战","局域网","加入对弈"]
const LATIN=["EASY","HARD","PERIL","DESPAIR"]
const NOTES=[
	"对手按手牌顺序出牌，适合熟悉对战规则。",
	"对手会优先处理威胁较大的干员，寻找击败主战的机会。",
	"对手会推演连续两步的出牌与攻击，寻找有利的交换。",
	"对手会规划多步连招，并预判你下一回合的反击。"
]

static func draw(g,menu,u):
	var hot=g.terminal.crossline.highlight(g,u.focus)
	Screen.background(g,menu.clock)
	menu.art.drift(g,menu.clock)
	g.draw_rect(Screen.viewport(g),Color(Color.BLACK,.26))
	Screen.back_button(g,u.RETURN,hot==u.BACK)
	g.label("对弈准备",378,77,35,WHITE,true)
	g.label("MATCH SETUP",536,76,16,GREY,true)
	Screen.Impact.word(g,Vector2(1074,62),232)
	Screen.Impact.stamp(g,Vector2(1222,61),39)
	for i in 3:mode_button(g,u.mode_box(i),i,hot==u.MODES[i],u.net.mode==["","lan","join"][i])
	if u.net.mode!="":
		table(g,menu,u,hot)
		return
	g.label("选择难度",378,139,20,WHITE,true)
	var end=1237 if g.touch.enabled else 1096
	g.rect(482,131,end-482,1,Color("535353"))
	g.diamond(Vector2(end,131),4,WHITE,true)
	if not g.touch.enabled:
		g.label("A  /  D    切换难度",1108,137,15,GREY,true,134,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in u.AI.LEVELS.size():
		rank_card(g,u,i,hot==u.RANK+i,menu.clock)
	var text=NOTES[u.level]
	g.diamond(Vector2(386,514),5,WHITE,true)
	g.label(text,405,521,18,Color("dddddd"))
	loadout(g,menu,u,hot)
	start(g,u.START_BOX,hot==u.START,u.AI.LEVELS[u.level])

static func loadout(g,menu,u,hot):
	deck(g,u.DECK_BOX,menu.builder,hot==u.EDIT)
	var book=menu.builder.book
	u.Picker.portrait(g,book.pool,book.leader,Rect2(385,574,80,80))
	g.rect(385,632,80,22,Color(Color.BLACK,.84))
	g.mid("切换主战",425,649,14,WHITE,true)
	if hot==u.CHANGE:g.draw_rect(u.AVATAR,WHITE,false,2)

static func table(g,menu,u,hot):
	var net=u.net
	var host=net.mode=="lan"
	var preparing=net.stage=="prepare"
	var box=Rect2(378,130,864,355)
	g.draw_rect(box,Color("111214",.98))
	g.draw_rect(box,Color("616265"),false,1)
	Screen.Art.corners(g,box,WHITE,15,2)
	g.label("创建局域网对局" if host else "加入对弈",405,188,28,WHITE,true)
	if preparing:
		g.label("PRIVATE TABLE    /    1 V 1",954,184,15,GREY,true,255,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		Screen.button(g,u.CANCEL_BOX,hot==u.CANCEL)
		g.mid("取消连接",1124,187,18,INK if hot==u.CANCEL else WHITE,true)
	if host and preparing:
		for i in 3:
			var y=253+63*i
			g.label("0"+str(i+1),406,y,16,GREY,true)
			g.rect(447,y-19,2,23,WHITE)
			g.label(["选择主战和卡组，点击「创建房间」。","同一网络下，请对手选择「加入对弈」，点选房间或填写地址。","看到「对方已加入」后，点击「确认开局」。"][i],471,y,20,WHITE,i==0)
	elif not host and preparing:
		g.draw_rect(u.INPUT_BOX,Color("202124"))
		g.draw_rect(u.INPUT_BOX,WHITE if hot==u.ADDRESS or u.typing() else GREY,false,1.5)
		g.label("默认端口   "+str(net.link.port),952,275,17,GREY)
		g.label("附近房间",405,342,18,WHITE,true)
		g.rect(506,335,705,1,Color("595959"))
		if u.rooms.is_empty():
			g.label("浏览器请直接填写房主 IP 地址" if OS.has_feature("web") else "正在搜索同一网络的房间，也可手动填写地址",405,399,18,GREY)
		for i in u.rooms.size():
			var r=u.room_box(i)
			var over=hot==u.ROOM+i
			Screen.button(g,r,over)
			g.mid(u.rooms[i],r.get_center().x,400,20,INK if over else WHITE,true)
	elif net.stage in ["approve","waiting","deck"]:
		var center=Vector2(810,312)
		for side in [-1,1]:
			g.rect(center.x+(106 if side==1 else -310),center.y,204,1,Color("585858"))
			g.diamond(center+Vector2(side*106,0),4,WHITE,true)
		g.mid("对方已加入",center.x,center.y+11,30,WHITE,true)
	else:
		var label="等待对手加入" if host else "正在连接房主"
		g.label(label+"  "+".".repeat(1+int(menu.clock*2)%3),406,259,21,WHITE,true)
		var ip="   /   ".join(net.link.addresses.slice(0,3)) if host else net.address
		g.label(ip,405,322,25,WHITE,true)
		g.label("请对手在「加入对弈」中选择房间或输入上方地址。" if host else "请保持当前网络连接。",406,385,18,GREY)
	var note="仅限可信局域网   /   房主负责洗牌和结算，连接中断时本局结束。"
	if OS.has_feature("web"):note="浏览器仅支持加入，安全页面可能阻止连接，请使用本地 HTTP 版。"
	g.label(net.message if net.message!="" else note,380,525,17,Color("ffb792") if net.message!="" else GREY)
	loadout(g,menu,u,hot if preparing else -1)
	var active=preparing or net.stage=="approve"
	var lit=active and hot==u.START
	var label="创建房间" if host else "加入房间"
	if not preparing:
		label="确认开局" if net.stage=="approve" else "等待连接" if net.stage in ["connect","listen"] else "等待开局"
	g.draw_rect(u.START_BOX,WHITE if lit else Color("222326"))
	g.draw_rect(u.START_BOX,WHITE if active else Color("545557"),false,1.5)
	g.mid(label,1077,625,26,INK if lit else WHITE if active else GREY,true)
	if active:g.arrow(Vector2(1202,614),1,INK if lit else WHITE,9)

static func mode_button(g,r,i,hot,selected):
	var active=hot
	var shade=INK if active else WHITE
	var p=Vector2(r.position.x+52,r.get_center().y)
	g.draw_rect(r,WHITE if active else Color("0d0d0d",.97))
	if not active:g.draw_rect(r,Color("555555"),false,1.25)
	var x=r.position.x+94
	g.label(MODES[i],x,p.y-1,23,shade,true)
	if selected:g.rect(r.position.x,r.position.y,5,r.size.y,INK if active else WHITE)
	g.label(["VS. CPU","HOST GAME","JOIN GAME"][i],x+1,p.y+24,14,Color("4b4b4b") if active else Color("959595"))
	if i==0:
		# Chip pins and a single illuminated visor.
		g.draw_rect(Rect2(p-Vector2(16,16),Vector2(32,32)),shade,false,2.5)
		for n in [-9,-3,3,9]:
			for side in [-1,1]:
				g.draw_line(p+Vector2(n,16*side),p+Vector2(n,21*side),shade,2,true)
				g.draw_line(p+Vector2(16*side,n),p+Vector2(21*side,n),shade,2,true)
		g.draw_rect(Rect2(p-Vector2(11,9),Vector2(22,18)),shade)
		for sign_x in [-1,1]:
			g.draw_rect(Rect2(p+Vector2(5*sign_x-1.5,-3),Vector2(3,6)),WHITE if hot else INK)
		g.arrow(Vector2(r.end.x-(21 if hot else 25),p.y),1,shade,7)
	else:
		if i==1:Screen.emblem(g,3,p,45,shade)
		else:
			g.draw_set_transform(p)
			Screen.Mark.path(g,[-7,-10,-7,-16,16,-16,16,16,-7,16,-7,10],shade,2.6)
			Screen.Mark.path(g,[-20,0,5,0],shade,2.6)
			Screen.Mark.path(g,[-3,-8,5,0,-3,8],shade,2.6)
			g.draw_set_transform(Vector2.ZERO)
		if selected:g.diamond(Vector2(r.end.x-28,p.y),5,shade,true)

static func rank_card(g,u,i,hot,t):
	var selected=i==u.level
	var r=u.rank_box(i)
	r.position.y-=roundf(u.lifts[i]*14)
	var bg=WHITE if selected else (Color("252525") if hot else DARK)
	var ink=INK if selected else WHITE
	var edge=WHITE if selected or hot else Color("818181")
	var sub=Color("494949") if selected else GREY
	if selected:
		g.glow(r.get_center(),189,WHITE,.16)
		var a=Vector2(r.get_center().x,r.end.y+13)
		g.draw_colored_polygon(PackedVector2Array([a+Vector2(-7,0),a+Vector2(7,0),a+Vector2(0,7)]),WHITE)
	g.draw_set_transform(r.position)
	var contour=PackedVector2Array([Vector2(11,0),Vector2(187,0),Vector2(198,11),Vector2(198,267),Vector2(187,278),
		Vector2(11,278),Vector2(0,267),Vector2(0,11),Vector2(11,0)])
	g.draw_colored_polygon(contour,bg)
	g.draw_polyline(contour,edge,1.35 if selected or hot else 1,true)
	g.draw_texture_rect(ENGRAVING,Rect2(0,0,198,278),false,Color(ink,.78 if selected or hot else .64))
	for corner in [29,169]:
		for n in i+1:
			var dx=corner+(n-i*.5)*5.5
			g.draw_line(Vector2(dx-1,30),Vector2(dx+1,21),ink,2.3,true)
	var side=RANKS.get_height()
	var src=Rect2(side*i,0,side,side)
	g.draw_texture_rect_region(RANKS,Rect2(39,54,120,120),src,ink)
	if selected:
		for half in 2:
			var phase=t*.39+PI*half
			g.draw_arc(Vector2(99,114),62,phase,phase+.51,18,ink,1.65,true)
			g.diamond(Vector2(99,114)+Vector2.from_angle(phase+.51)*62,2.7,ink,true)
	g.mid(u.AI.LEVELS[i],99,230,26,ink,true)
	g.mid(LATIN[i],99,254,13,sub,true)
	g.draw_set_transform(Vector2.ZERO)

static func deck(g,r,b,hot):
	var book=b.book
	var reason=book.play_issue(book.current.cards)
	var color=INK if hot else WHITE
	Screen.button(g,r,hot)
	var p=r.position
	g.label("主战   "+book.pool[book.leader].name,p.x+98,p.y+39,21,color,true)
	var text="示范卡组 · "+reason if reason!="" else "%s  ·  %d 张"%[book.current.name,book.LIMIT]
	Deck.text(g,b,text,p+Vector2(98,69),280,16,Color("444444") if hot else GREY)
	g.rect(p.x+388,p.y+28,1,38,Color(color,.28))
	g.label("构筑",p.x+413,p.y+54,17,color,true)
	g.arrow(p+Vector2(473,47),1,color,6)

static func start(g,r,hot,level):
	var p=r.position
	g.draw_rect(r,Color.WHITE if hot else Color("e6e6e6"))
	g.label("开始对弈",p.x+31,p.y+44,26,INK,true)
	g.label("人机对战   /   "+level,p.x+32,p.y+69,15,Color("414141"))
	var arrow=Vector2(r.end.x-(36 if hot else 41),r.get_center().y)
	g.arrow(arrow,1,INK,11)
	g.draw_line(arrow-Vector2(24,0),arrow+Vector2(5,0),INK,3,true)
