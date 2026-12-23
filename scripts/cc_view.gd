extends RefCounted

const JointArt=preload("res://scripts/joint/art.gd")

const Mark=preload("res://scripts/cc_marks.gd")
const FURNACE=preload("res://art/menu/cc_furnace.png")
const WHITE=Color("ffffff")
const INK=Color("232429")
const GRAY=Color("5a5b61")
const RED=Color("c81834")
const ORANGE=Color("ff572d")
const LIGHT=Color("d4d6db")
const BLACK=Color("111319")
const SHADOW=Color("16131b",0.14)

static func box(g,r,color,radius=8,border=Color.TRANSPARENT,w=0):
	var style=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	style.anti_aliasing=true
	style.border_color=border
	style.set_border_width_all(w)
	g.draw_style_box(style,r)

static func outline(g,r,color,width=2):
	g.draw_rect(r,color,false,width)

static func crosshair(g,p,c):
	g.draw_line(p-Vector2(5,0),p+Vector2(5,0),c,1.4)
	g.draw_line(p-Vector2(0,5),p+Vector2(0,5),c,1.4)

static func frame(g,r,c):
	for sx in [-1,1]:
		for sy in [-1,1]:
			var p=r.get_center()+r.size*Vector2(sx,sy)*0.5
			g.draw_polyline(PackedVector2Array([p-Vector2(sx*19,0),p,p-Vector2(0,sy*19)]),c,3)

static func cover(g,tex,r,tint=WHITE):
	var size=Vector2(tex.get_size())
	var crop=r.size/maxf(r.size.x/size.x,r.size.y/size.y)
	g.draw_texture_rect_region(tex,r,Rect2((size-crop)/2,crop),tint)

static func navigation(g,u,dark):
	var c=WHITE if dark else INK
	for id in [u.BACK,u.HOME]:
		var r=u.RETURN if id==u.BACK else u.HOUSE
		box(g,r,RED if u.hover==id else Color(BLACK,0.88),4,Color(WHITE,0.24),1)
	g.arrow(u.RETURN.get_center(),-1,WHITE,11)
	Mark.glyph(g,"home",Vector2(145,48),WHITE,0.71)
	g.label("返回主界面",167,55,17,WHITE,true)
	g.rect(293,35,2,26,Color(c,0.34))
	var title="模式选择" if g.state=="terminal" else ("指标选择" if g.state=="cc_tree" else "危机合约")
	g.label(title,312,57,23,c,true)
	if g.state=="terminal":
		g.rect(442,38,2,20,Color(c,0.35))
		var detail="出战干员    /    "+g.D.HEROES[g.selected][0]
		if u.MODES[u.mode]==u.JOINT:detail="房间内选择干员"
		if u.MODES[u.mode]==u.CROSSLINE:detail="卡牌对战"
		g.label(detail,466,55,18,c,true)
	if g.state=="cc_tree":
		g.label("测试示例" if g.cc.preview else "同组可多选    /    效果与分数累加",447,55,16,GRAY,true)
		g.label("历史最高",976,55,18,GRAY,true)
		g.label("%03d"%g.cc.best,1070,62,38,INK,true)
		Mark.mark(g,Vector2(1206,47),21,RED)
	else:
		if g.state=="terminal" and u.mode==2:JointArt.emblem(g,Vector2(1206,48),22,c)
		elif dark:Mark.triangle(g,Vector2(1206,48),22,c)
		else:Mark.mark(g,Vector2(1206,48),22,c)
		g.label("RHODES ISLAND    /    TERMINAL",892,54,15,c,true,274,HORIZONTAL_ALIGNMENT_RIGHT)

static func tabs(g,u):
	g.rect(0,586,1280,134,Color("17191f",0.97))
	g.rect(0,586,1280,1,Color(WHITE,0.38))
	g.label("MODE    /    0%d"%(u.mode+1),55,657,17,LIGHT,true)
	g.label("轻触切换" if g.touch.enabled else "A  /  D     切换模式",965,657,17,LIGHT,true,254,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in u.MODES.size():
		var r=u.TABS[i]
		var p=r.get_center()
		var selected=i==u.mode
		var hot=u.hover==u.MODES[i]
		var c=INK if selected else WHITE
		if selected:
			g.draw_rect(r,WHITE)
			g.draw_colored_polygon(PackedVector2Array([Vector2(p.x,594),Vector2(p.x-8,603),Vector2(p.x+8,603)]),WHITE)
		elif hot:g.draw_rect(r,Color(WHITE,0.14))
		var pt=p-Vector2(0,14)
		if u.MODES[i]==u.NORMAL:Mark.triangle(g,pt,26,c)
		elif u.MODES[i]==u.CONTRACT:Mark.mark(g,pt,23,c)
		elif u.MODES[i]==u.JOINT:JointArt.emblem(g,pt,24,c)
		elif u.MODES[i]==u.CROSSLINE:u.crossline.art.cards(g,pt,47,c)
		else:g.training.reticle(g,pt,23,c)
		g.mid(u.MODE_NAMES[i],p.x,p.y+33,17,c,true)

static func regular(g,u):
	var practice=u.MODES[u.mode]==u.PRACTICE
	if practice:g.draw_texture_rect_region(g.DISTRICTS,g.SCREEN,Rect2(2,2,720,358))
	else:cover(g,g.SKY,g.SCREEN,Color("646b7b"))
	g.draw_rect(g.SCREEN,Color("0b101b",0.55))
	var r=u.MAIN
	var hot=u.hover==u.PANEL
	if practice:
		g.draw_texture_rect_region(g.DISTRICTS,r,Rect2(2,2,720,358))
		g.draw_rect(r,Color("071423",0.41))
	else:cover(g,g.SKY,r)
	g.draw_texture_rect(g.shade,r,false,Color(1,1,1,0.83))
	for i in 160:
		g.rect(r.position.x+i*5,r.position.y,5,r.size.y,Color("060b14",0.86*(1.0-i/160.0)))
	for i in 45:
		var t=u.motion_time
		var x=140+fposmod(i*43.7+t*13,989)
		var y=502-fposmod(i*77+t*(4+i%20),342)
		g.rect(x,y,1+i%3,1+i%3,Color("ffb457",0.32+0.2*sin(i+t)))
	g.rect(154,209,44,5,g.GOLD)
	if practice:
		g.training.preview(g)
		g.label("TRAINING     /     %02d"%(u.mode+1),154,253,18,g.GOLD,true)
		g.label("训练场",148,346,74,WHITE,true)
		g.label("切尔诺伯格     /     3 个固定目标",155,398,22,WHITE,true)
		g.label("目标生命无限，不会攻击。训练不影响行动存档。",156,440,17,LIGHT)
	else:
		g.label("ROGUELIKE     /     01",154,253,18,g.GOLD,true)
		g.label("陷阵协议",148,346,74,WHITE,true)
		g.label("随机地牢     /     6 个区域     /     18 层",155,398,22,WHITE,true)
		g.label("收集藏品，突破六场首领战。",156,440,17,LIGHT)
		u.levels.button(g,u.hover==u.DIFFICULTY)
	g.plate(u.DEPLOY,g.GOLD if hot else WHITE)
	g.label("开始行动",932,470,25,INK,true)
	g.arrow(Vector2(1100,460),1,INK,10)
	outline(g,r,Color(WHITE,0.35))
	frame(g,r.grow(3),WHITE)
	tabs(g,u)

static func landing(g,u):
	var cc=g.cc
	var r=u.CARD
	var hot=cc.opened and u.hover==u.PANEL
	g.label("CONTINGENCY",111,153,34,INK,true)
	g.label("CONTRACT",111,194,34,INK,true)
	g.rect(405,119,3,79,INK)
	g.label("危机合约",435,185,58,INK,true)
	Mark.mark(g,Vector2(1102,160),61,Color(INK,0.14))
	box(g,r.grow(7),Color(WHITE,0.60),18)
	box(g,r,Color("d1d0ce") if not cc.opened else WHITE,12)
	var bar=RED if cc.opened else GRAY
	box(g,Rect2(113,241,1054,50),bar,10)
	g.rect(113,269,1054,22,bar)
	Mark.mark(g,Vector2(145,266),18,WHITE)
	g.label("进行中" if cc.opened else "未开启",179,275,22,WHITE,true)
	g.label("CONTINGENCY CONTRACT    /    01",790,273,15,WHITE,true,346,HORIZONTAL_ALIGNMENT_RIGHT)
	if not cc.opened:
		Mark.mark(g,Vector2(640,402),86,Color(WHITE,0.47))
		return
	Mark.mark(g,Vector2(622,401),104,Color(INK,0.055))
	g.label("OPERATION    /    01",161,353,17,RED,true)
	g.label(cc.TITLE,156,423,55,INK,true)
	g.label("核心城      /      首领战",163,467,19,GRAY)
	box(g,Rect2(783,327,261,151),Color("33363e") if hot else INK,12)
	g.mid("历史最高分数",913,368,18,LIGHT,true)
	g.mid("%03d"%cc.best,913,446,62,WHITE,true)
	g.arrow(Vector2(1104,403),1,RED,17)
	if hot:box(g,r,Color.TRANSPARENT,12,RED,3)

static func badges(g,u):
	var cc=g.cc
	box(g,Rect2(50,128,294,500),Color(WHITE,0.64),8,Color(WHITE,0.9),2)
	g.label("显示成就",76,173,24,INK,true)
	g.label("%02d / %02d"%[cc.medals.size(),cc.MEDALS.size()],240,171,17,GRAY,true)
	var detail=u.hover if u.hover>=0 else u.focus
	for i in u.BADGES.size():
		var p=u.BADGES[i]
		var lit=i in cc.medals
		var points=PackedVector2Array()
		for k in 6:points.append(p+Vector2.from_angle(k*TAU/6)*48)
		if lit:g.glow(p,72,ORANGE,0.66)
		g.draw_colored_polygon(points,Color("ffede2") if lit else Color(WHITE,0.42))
		points.append(points[0])
		g.draw_polyline(points,RED if detail==i else (ORANGE if lit else GRAY),4.0 if detail==i else 1.5,true)
		Mark.glyph(g,cc.MEDALS[i][2],p,RED if lit or detail==i else Color("858589"),1.1)
	g.rect(74,523,244,1,Color(INK,0.25))
	if detail<0:
		g.label("赛季蚀刻章",74,561,20,INK,true)
		g.label("点选徽章查看解锁条件",74,596,16,GRAY)
	else:
		g.label(cc.MEDALS[detail][0],74,561,20,INK,true)
		g.label("已解锁" if detail in cc.medals else "未解锁",249,560,15,RED if detail in cc.medals else GRAY)
		g.label(cc.MEDALS[detail][1],74,596,16,GRAY)

static func theme(g,u):
	badges(g,u)
	var r=u.FEATURE
	var hot=u.hover==u.PANEL
	var pulse=0.5+0.5*sin(u.motion_time*4)
	g.draw_rect(r.grow(7),Color(WHITE,0.66))
	cover(g,FURNACE,r)
	g.draw_texture_rect(g.shade,Rect2(384,308,845,188),false)
	g.rect(384,128,178,43,INK)
	g.label("核心城    /    01",404,157,17,WHITE,true)
	g.label("历史最高",422,393,19,WHITE,true)
	g.label("%03d"%g.cc.best,416,466,66,WHITE,true)
	g.plate(Rect2(980,406,219,62),RED if hot else INK)
	g.label("选择指标",1009,446,22,WHITE,true)
	g.arrow(Vector2(1160,437),1,WHITE)
	if hot:
		g.draw_rect(r,Color(WHITE,0.035+0.055*pulse))
		outline(g,r.grow(2),ORANGE,3)
	frame(g,r.grow(5),ORANGE if hot else INK)
	g.label("OPERATION    /    FURNACE",384,543,18,RED,true)
	g.label(g.cc.TITLE,382,608,52,INK,true)
	g.label("击败爱国者及两名护卫",644,600,19,GRAY)
	Mark.triangle(g,Vector2(1163,562),62,INK)
	if not g.touch.enabled:g.label("W / S    查看成就         D    选择战场         ENTER    确认",54,684,16,GRAY,true)

static func node(g,u,i):
	var p=u.position_of(g,i)
	var cc=g.cc
	var term=cc.terms[i]
	var row=cc.group_of[i]
	var rank=i-cc.starts[row]
	var checked=cc.selected.has(i)
	var hot=(u.hover==i or (u.hover==u.NONE and u.focus==i))
	var c=WHITE if checked else INK
	var r=Rect2(p-u.NODE_SIZE/2,u.NODE_SIZE)
	box(g,Rect2(r.position+Vector2(0,2),r.size),SHADOW,7)
	box(g,r,RED if checked else WHITE,7)
	if hot:box(g,r.grow(3),Color.TRANSPARENT,9,INK if checked else RED,2)
	Mark.glyph(g,term[3],p-Vector2(35,0),c,0.76)
	var value=cc.display_value(row,rank)
	var title=cc.RANKS[rank] if cc.group_end(row)-cc.starts[row]>1 else ""
	g.mid(title+" "+value if value!="" else title,p.x+13,p.y-5,14,c,true)
	box(g,Rect2(p.x-7,p.y+1,40,19),INK,4)
	g.mid(str(term[1]),p.x+13,p.y+16,14,WHITE,true)
	if checked:
		var tick=p+Vector2(53,-20)
		g.draw_circle(tick,8,WHITE)
		g.draw_polyline(PackedVector2Array([tick+Vector2(-4,0),tick+Vector2(-1,3),tick+Vector2(4,-3)]),RED,2.5,true)

static func tree(g,u):
	var cc=g.cc
	if cc.terms.is_empty():
		var r=Rect2(52,104,746,471)
		box(g,r,Color(WHITE,0.46),9,Color(WHITE,0.85),2)
		for sx in [-1,1]:
			for sy in [-1,1]:crosshair(g,r.get_center()+Vector2(sx*346,sy*206),GRAY)
		Mark.mark(g,Vector2(425,304),92,Color(GRAY,0.12))
		g.mid("暂无合约指标",425,453,22,GRAY,true)
		return
	if u.pan_limit(g)>0:
		var h=u.TREE.size.y*u.TREE.size.y/(u.TREE.size.y+u.pan_limit(g))
		box(g,Rect2(815,u.TREE.position.y,4,u.TREE.size.y),SHADOW,2)
		box(g,Rect2(815,u.TREE.position.y+u.pan*(u.TREE.size.y-h)/u.pan_limit(g),4,h),GRAY,2)
	var inspect=u.hover if u.hover>=0 else u.node
	var term=cc.terms[inspect]
	g.label(term[0],55,565,20,INK,true)
	g.label(term[2],252,564,17,GRAY)
	var row=cc.group_of[inspect]
	if cc.preview:
		var req=cc.prerequisite(inspect)
		if req>=0:g.label("前置    "+cc.terms[req][0],606,564,16,RED,true)
	elif cc.score(row)>0:
		g.label("本组累计  "+cc.display_value(row),589,564,17,RED,true,205,HORIZONTAL_ALIGNMENT_RIGHT)

static func nodes(g,u):
	var cc=g.cc
	for row in cc.groups.size():
		var first=cc.starts[row]
		var y=u.position_of(g,first).y
		if y+30<u.TREE.position.y or y-30>u.TREE.end.y:continue
		var pts=cc.score(row)
		var band=Rect2(45,y-28,762,56)
		box(g,band,Color(WHITE,0.55 if pts else 0.31),8)
		box(g,Rect2(45,y-16,4,32),RED if pts else Color("a4a5a9"),2)
		g.label(cc.groups[row],62,y+6,18,INK,true)
		g.label("%d / %d"%[pts,cc.score(row,true)],718,y+6,16,RED if pts else GRAY,true,74,HORIZONTAL_ALIGNMENT_RIGHT)
		for i in range(first+1,cc.group_end(row)):
			var p=u.position_of(g,i-1)
			var q=u.position_of(g,i)
			var c=RED if cc.selected.has(i) and cc.selected.has(i-1) else Color("93949b")
			g.draw_line(p,q,c,3,true)
			if cc.prerequisite(i)>=0:g.arrow((p+q)*0.5,1,c,6)
			else:g.draw_circle((p+q)*0.5,3.5,c)
		for i in range(first,cc.group_end(row)):node(g,u,i)

static func summary(g,u):
	var cc=g.cc
	box(g,Rect2(848,97,384,488),Color("1c1e24",0.97),16)
	g.label("当前评分",873,138,19,LIGHT,true)
	g.label(str(cc.score()),971,147,40,WHITE,true)
	g.label("已选  %d / %d  项      满分 %d"%[cc.selected.size(),cc.terms.size(),cc.score(-1,true)],874,177,16,LIGHT)
	box(g,u.CLEAR_BOX,Color("363840"),5,RED if u.CLEAR in [u.hover,u.focus] else GRAY,1)
	g.mid("清空",1169,138,17,WHITE if cc.selected.size()>0 else Color("858790"),true)
	g.rect(869,189,344,1,GRAY)
	if cc.selected.is_empty():
		Mark.mark(g,Vector2(1034,338),58,Color(WHITE,0.11))
		g.mid("未选择指标",1035,455,19,LIGHT)
	if u.limit(g)>0:
		box(g,u.TRACK,Color("44464c"),4)
		box(g,u.thumb(g),WHITE if u.LIST in [u.hover,u.focus] else Color("a9a9af"),4)
	if u.focus==u.LIST:box(g,u.SUMMARY.grow(-6),Color.TRANSPARENT,9,WHITE,1)

static func rows(g,u):
	var cc=g.cc
	var y=u.ITEMS.position.y-u.scroll
	for i in cc.terms.size():
		if not cc.selected.has(i):continue
		if y>u.ITEMS.end.y:break
		var h=u.row_height(g.game,i)
		if y+h>u.ITEMS.position.y:
			var term=cc.terms[i]
			box(g,Rect2(872,y+5,49,26),RED,4)
			g.mid("+%d"%term[1],896,y+24,15,WHITE,true)
			g.label(term[0],936,y+26,18,WHITE,true)
			if cc.preview:g.label(cc.groups[cc.group_of[i]],1090,y+25,14,LIGHT,false,104,HORIZONTAL_ALIGNMENT_RIGHT)
			else:Mark.glyph(g,term[3],Vector2(1175,y+18),Color("a2a5af"),0.59)
			g.draw_multiline_string(g.game.font,Vector2(874,y+58),term[2],HORIZONTAL_ALIGNMENT_LEFT,320,15,-1,LIGHT)
			g.draw_rect(Rect2(873,y+h-13,319,1),GRAY)
		y+=h

static func choose(g,u):
	tree(g,u)
	summary(g,u)
	g.rect(50,593,749,1,Color(GRAY,0.4))
	box(g,Rect2(50,617,370,65),Color(WHITE,0.8),7,RED if u.focus==u.PICK else Color("bec0c3"),2)
	for side in [-1,1]:
		var r=u.PREVIOUS if side<0 else u.FOLLOWING
		g.arrow(r.get_center(),side,RED if u.hover==(u.PREV if side<0 else u.NEXT) else INK,10)
	g.mid(g.D.HEROES[g.selected][0],235,658,23,INK,true)
	g.label("出战干员    /    "+g.D.HEROES[g.selected][2],452,642,18,INK,true)
	g.label("轻触箭头更换干员" if g.touch.enabled else "Q / E   换人      TAB   切换焦点",452,673,16,GRAY)
	var hot=u.START in [u.hover,u.focus]
	box(g,u.ACTION,Color("ec2340") if hot else RED,9)
	g.label("开始行动",876,659,30,WHITE,true)
	g.rect(1064,626,1,42,Color(WHITE,0.4))
	g.label("%03d"%g.cc.score(),1077,661,36,WHITE,true,88,HORIZONTAL_ALIGNMENT_RIGHT)
	g.arrow(Vector2(1197,647),1,WHITE,11)

static func result(g,u):
	var cc=g.cc
	cover(g,FURNACE,Rect2(210,133,860,352))
	g.rect(210,133,860,352,Color("101217",0.73))
	g.rect(210,133,8,352,ORANGE if cc.won else GRAY)
	g.mid(cc.TITLE+"    /    "+("行动完成" if cc.won else "行动失败"),640,211,36,WHITE,true)
	g.mid("本次评分" if cc.won else "未通关，本次不计分",640,261,19,LIGHT)
	g.mid("%03d"%cc.final_score if cc.won else "—",640,359,86,WHITE,true)
	g.mid("历史最高   %03d"%cc.best+("     新纪录" if cc.won and cc.best>cc.previous else ""),640,404,21,g.GOLD,true)
	var names=PackedStringArray()
	for i in cc.earned:names.append(cc.MEDALS[i][0])
	var report="获得蚀刻章    "+"  /  ".join(names) if names.size() else "%s    /    %.1f 秒"%[g.hero[0],g.run_time]
	g.mid("记录写入失败，请检查存储空间" if cc.save_failed else report,640,450,17,WHITE)
	for id in [u.PANEL,u.RETRY]:
		var r=u.REVIEW if id==u.PANEL else u.AGAIN
		var hot=id==(u.focus if u.hover==u.NONE else u.hover)
		box(g,r,RED if hot else INK,6)
		g.mid("返回指标选择" if id==u.PANEL else "再次行动",r.get_center().x,586,22,WHITE,true)

static func draw(g,u):
	var dark=g.state=="terminal" and u.mode not in [1,2]
	if g.state=="terminal" and u.MODES[u.mode]==u.CROSSLINE:
		u.crossline.art.cover(g,u,frame)
		tabs(g,u)
	elif g.state=="terminal" and u.mode==2:
		JointArt.portal(g,u)
		tabs(g,u)
	elif dark:regular(g,u)
	else:
		u.sky.draw(g,u.motion_time)
		match g.state:
			"terminal":
				landing(g,u)
				tabs(g,u)
			"cc_theme":theme(g,u)
			"cc_tree":choose(g,u)
			"cc_result":result(g,u)
	navigation(g,u,dark)
	if g.smooth_camera and u.age<0.16:g.draw_rect(g.SCREEN,Color(INK,0.16-u.age))
