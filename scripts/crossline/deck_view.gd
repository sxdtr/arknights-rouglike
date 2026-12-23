extends RefCounted
const Screen=preload("res://scripts/crossline/screen.gd")
const Mark=preload("res://scripts/cc_marks.gd")
const Art=preload("res://scripts/joint/art.gd")
const Face=preload("res://scripts/crossline/card_face.gd")
const WHITE=Color("fafafa")
const BG=Color("070707")
const PANEL=Color("141414")
const LINE=Color("505050")
const DIM=Color("bbbbbb")
const MUTED=Color("909090")
const INK=Color("0b0b0b")

static func text(g,b,value,p,width,size,c):
	# Clip by rendered width, keeping full text in the editable field.
	var font=b.name_font
	var label=value
	while label.length()>0 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		label=label.left(label.length()-1)
	if label!=value:label=label.left(maxi(0,label.length()-1))+"…"
	g.draw_string(font,p,label,HORIZONTAL_ALIGNMENT_LEFT,width,size,c)

static func draw(g,b):
	var hot=g.terminal.hover if b.modal=="" else -1
	var focus=g.terminal.crossline.highlight(g,b.focus) if b.modal=="" else -1
	var r=Screen.viewport(g)
	g.draw_rect(r,BG)
	# Mask only the card area so scrolling does not require a second viewport.
	for i in b.visible_cards():
		var box=b.card_box(i)
		if box.intersects(b.GRID):
			card(g,b,b.available[i],box,focus==b.ADD+i)
	g.draw_rect(Rect2(b.GRID.position.x-4,r.position.y,b.GRID.size.x+8,b.GRID.position.y-r.position.y),BG)
	g.draw_rect(Rect2(b.GRID.position.x-4,b.GRID.end.y,b.GRID.size.x+8,r.end.y-b.GRID.end.y),BG)
	sidebar(g,b,focus)
	for i in b.Book.CATEGORIES.size():
		var box=b.tab_box(i)
		var active=i==b.category
		var over=focus==b.TAB+i
		g.draw_rect(box,WHITE if active else (Color("333333") if over else PANEL))
		var p=box.get_center()
		var c=INK if active else WHITE
		suit(g,i,p+Vector2(-51,0),c,1.0)
		g.mid(b.Book.CATEGORIES[i],p.x+15,p.y+7,21,c,true)
		if not b.matches_by_tab.is_empty():
			g.mid("%02d"%b.matches_by_tab[i].size(),box.end.x-28,p.y+6,16,c,true)
		if over and not active:g.draw_rect(box,WHITE,false,1.3)
	equipped(g,b,focus)
	library_header(g,b,hot)
	if b.available.is_empty():
		var empty="卡组已满，请先移除卡牌" if b.filter==1 and b.book.draft.size()>=b.Book.LIMIT else "当前筛选条件下没有卡牌"
		if not b.matches_by_tab.is_empty():empty="未找到匹配的卡牌，请更换牌名或筛选条件"
		Screen.cards(g,b.GRID.get_center()+Vector2.UP*24,54,MUTED)
		g.mid(empty,b.GRID.get_center().x,b.GRID.get_center().y+43,19,DIM)
	bar(g,b,false)
	if b.restriction!="":
		var groups=b.book.external_factions(b.book.draft)
		g.mid("外部阵营  %d / %d"%[groups.size(),b.Book.MAX_EXTRA_FACTIONS],97,323,15,WHITE,true)
		text(g,b," + ".join(groups),Vector2(23,347),148,14,DIM)
		g.mid("草稿 · 暂不可出战",97,373,15,WHITE)
	elif b.book.read_failed:
		g.mid("存档异常",97,353,16,WHITE,true)
	elif b.book.dirty:
		g.mid("尚未保存",97,353,16,DIM)
	if not b.modal.is_empty():dialog(g,b)
	if b.duration>0:
		if b.modal=="name":g.mid(b.message,640,406,16,WHITE,true)
		else:Screen.toast(g,b.message,657 if b.modal!="" else 674)

static func filter_summary(b):
	var parts=PackedStringArray()
	if not b.factions.is_empty():
		parts.append("、".join(b.factions) if b.factions.size()<=3 else "%d 个阵营"%b.factions.size())
	if not b.costs.is_empty():
		var numbers=PackedStringArray()
		for value in b.costs:
			numbers.append(str(value)+("+" if value==b.Book.MAX_COST else ""))
		parts.append("、".join(numbers)+" 费" if numbers.size()<=4 else "已选 %d 档费用"%numbers.size())
	if b.filter!=0:parts.append(b.Book.FILTERS[b.filter])
	var summary="  /  ".join(parts)
	if b.factions.size()>1 and b.name_font.get_string_size(summary,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>380:
		parts[0]="%d 个阵营"%b.factions.size()
		summary="  /  ".join(parts)
	return summary

static func library_header(g,b,hot):
	g.label("牌库",199,301,21,WHITE,true)
	g.label("%02d 张"%b.available.size(),260,300,16,DIM,true)
	g.rect(330,284,1,19,LINE)
	if b.has_filters():
		text(g,b,filter_summary(b),Vector2(347,300),380,16,WHITE)
		var hover=hot==b.CLEAR_FILTERS
		g.draw_rect(b.RESET_BOX,Color("313131") if hover else PANEL)
		g.draw_rect(b.RESET_BOX,WHITE if hover else LINE,false,1)
		g.mid("清空筛选",b.RESET_BOX.get_center().x,299,16,WHITE)
	else:
		var hint="长按查看大图" if g.touch.enabled else "长按或按 V 查看大图"
		g.label(hint+"   ·   点击加入   ·   普通限 3 张，核心限 1 张",347,299,15,DIM)
	search_field(g,b,hot)

static func search_field(g,b,hot):
	var r=b.search_area
	var active=b.searching() or hot in [b.SEARCH,b.CLEAR_SEARCH]
	g.draw_rect(r,PANEL)
	g.draw_rect(r,WHITE if active else LINE,false,1)
	var p=r.position+Vector2(20,20)
	g.draw_circle(p,7,WHITE,false,2,true)
	g.draw_line(p+Vector2(5,5),p+Vector2(11,11),WHITE,2,true)
	if not b.query.is_empty():
		var x=Vector2(r.end.x-22,r.get_center().y)
		for side in [-1,1]:
			var d=Vector2(6,6*side)
			g.draw_line(x-d,x+d,WHITE if hot==b.CLEAR_SEARCH else DIM,2,true)
	elif not g.touch.enabled and not b.searching():
		g.mid("Ctrl+F",r.end.x-39,r.position.y+28,14,MUTED)

static func suit(g,category,p,c,k):
	match category:
		0:
			g.draw_circle(p+Vector2.UP*5*k,4.7*k,c)
			g.draw_polyline(PackedVector2Array([p+Vector2(-8,9)*k,p+Vector2(-8,5)*k,p+Vector2(-3,2)*k,p+Vector2(3,2)*k,p+Vector2(8,5)*k,p+Vector2(8,9)*k]),c,2.3*k,true)
		1:Mark.glyph(g,"blade",p,c,.61*k)
		2:Mark.glyph(g,"crystal",p,c,.61*k)
		3:
			for i in 2:
				var y=p.y+i*6
				g.draw_polyline(PackedVector2Array([Vector2(p.x-10*k,y),Vector2(p.x,y+5*k),Vector2(p.x+10*k,y)]),c,1.9*k,true)
			g.draw_polyline(PackedVector2Array([p+Vector2(-10,0)*k,p+Vector2(0,-6)*k,p+Vector2(10,0)*k]),c,2*k,true)

static func sidebar(g,b,focus):
	var r=Screen.viewport(g)
	g.draw_rect(Rect2(r.position,Vector2(186-r.position.x,r.size.y)),Color.BLACK)
	g.draw_texture_rect(Screen.PCB,Rect2(0,0,185,720),false,Color(WHITE,.145))
	g.rect(185,0,1,720,Color("383838"))
	Screen.back_button(g,b.RETURN,focus==b.BACK)
	var hot=focus==b.FILTER or b.has_filters()
	Screen.button(g,b.FUNNEL,hot)
	var c=INK if hot else WHITE
	var p=b.FUNNEL.get_center()
	g.draw_set_transform(p-Vector2(34,1),0)
	Mark.path(g,[-12,-9,12,-9,3,1,3,10,-3,7,-3,1,-12,-9],c,2.2)
	g.draw_set_transform(Vector2.ZERO)
	g.label("筛选",96,p.y+7,20,c,true)
	if b.has_filters():g.draw_circle(Vector2(155,122),3.2,INK)
	g.draw_rect(b.CHOOSER,Color("252525") if focus==b.SWITCH else PANEL)
	g.draw_rect(b.CHOOSER,WHITE if focus==b.SWITCH else LINE,false,1)
	g.label("当前卡组",35,244,15,DIM,true)
	g.draw_polyline(PackedVector2Array([Vector2(139,237),Vector2(146,244),Vector2(153,237)]),WHITE,2.2,true)
	text(g,b,b.book.current.name,Vector2(35,280),124,21,WHITE)
	g.draw_rect(b.SAVE_BOX,WHITE)
	if focus==b.SAVE:g.draw_rect(b.SAVE_BOX.grow(4),WHITE,false,1.5)
	g.mid("保存卡组",97,437,22,INK,true)
	var leader=b.book.pool[b.book.leader]
	g.draw_rect(b.PORTRAIT,PANEL)
	b.Picker.portrait(g,b.book.pool,b.book.leader,Rect2(23,496,148,148))
	g.rect(23,610,148,34,Color(Color.BLACK,.8))
	g.mid("主战  "+leader.name,97,633,Face.fit_text(g.bold,"主战  "+leader.name,144,16),WHITE,true)
	g.rect(22,644,150,53,WHITE if focus==b.LEADER else PANEL)
	g.mid("点击更换",97,677,18,INK if focus==b.LEADER else WHITE,true)
	g.draw_rect(b.PORTRAIT,WHITE if focus==b.LEADER else LINE,false,1.3)

static func equipped(g,b,focus):
	var count=b.book.draft.size()
	g.draw_rect(b.EQUIPPED,Color("101010"))
	for i in maxi(3,b.displayed()):
		var r=b.stack_box(i)
		if i<b.displayed():
			card(g,b,b.ids[b.page*b.STACKS+i],r,focus==b.REMOVE+i)
		else:
			g.draw_rect(r,Color("151515"))
			g.draw_rect(r,Color("393939"),false,1)
			Art.corners(g,r,Color("6b6b6b"),9,1.4)
			Screen.cards(g,r.get_center(),33,Color("555555"))
	g.rect(927,115,1,127,Color("404040"))
	g.label("已装备卡牌",949,143,20,WHITE,true)
	g.label("%d / %d"%[count,b.Book.LIMIT],1058,143,22,WHITE,true,151,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(949,161,260,4,Color("414141"))
	if count>0:g.rect(949,161,260.0*count/b.Book.LIMIT,4,WHITE)
	var status=b.roster if b.restriction=="" else b.restriction
	var size=16
	while size>12 and b.name_font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>260:size-=1
	text(g,b,status,Vector2(949,188),260,size,DIM if b.restriction=="" else WHITE)
	if b.last_page()>0:
		for id in [b.LEFT,b.RIGHT]:
			var r=b.PREVIOUS if id==b.LEFT else b.NEXT
			var enabled=b.page>0 if id==b.LEFT else b.page<b.last_page()
			g.draw_rect(r,Color("383838") if enabled and focus==id else Color("1e1e1e"))
			g.arrow(r.get_center(),-1 if id==b.LEFT else 1,WHITE if enabled else LINE,8)
		g.mid("%d  /  %d"%[b.page+1,b.last_page()+1],1080,226,17,WHITE,true)
	else:
		g.label("点击移除一张" if count else "从下方牌库选择卡牌",949,215,16,DIM)
		g.label("完整卡组" if b.book.complete else ("请调整卡组" if b.restriction!="" else "还需 %d 张"%(b.Book.LIMIT-count)),949,240,15,DIM)

static func bar(g,b,slots):
	var r=b.SLOT_TRACK if slots else b.track
	g.draw_rect(r,Color("2d2d2d"))
	var enabled=b.slots_limit()>0 if slots else b.max_top()>0
	g.draw_rect(b.thumb(slots),WHITE if enabled else LINE)

static func card(g,b,id,r,hot):
	Face.draw(g,b.book.pool[id],r,b.stacks.get(id,0),hot)

static func panel(g,r,title):
	g.draw_rect(r,Color("101010"))
	g.draw_rect(r,LINE,false,1)
	Art.corners(g,r,WHITE,18,2)
	g.label(title,r.position.x+34,r.position.y+53,26,WHITE,true)

static func button(g,r,label,active):
	Screen.button(g,r,active)
	g.mid(label,r.get_center().x,r.get_center().y+7,19,INK if active else WHITE,true)

static func dialog(g,b):
	var hot=g.terminal.crossline.highlight(g,b.option)
	g.draw_rect(Screen.viewport(g),Color(Color.BLACK,.78))
	match b.modal:
		"preview":
			var data=b.book.pool[b.previews[b.preview_index]]
			Face.draw(g,data,b.PREVIEW)
			if b.previews.size()>1:
				for id in [b.LEFT,b.RIGHT]:
					var r=b.PREVIEW_LEFT if id==b.LEFT else b.PREVIEW_RIGHT
					Screen.button(g,r,hot==id)
					g.arrow(r.get_center(),-1 if id==b.LEFT else 1,INK if hot==id else WHITE,14)
			g.rect(350,661,580,43,Color("090909"))
			var faction=data.faction+" · "+data.detail+"     /     " if data.has("faction") else ""
			if data.has("subprofession"):faction+=data.subprofession+"     ·     "
			if data.get("generated",false):faction="衍生卡     ·     "
			var rarity="核心 · 限 1 张     ·     " if data.core else ""
			var caption=faction+rarity+"%02d / %02d     ·     点击卡牌或空白处返回"%[b.preview_index+1,b.previews.size()]
			g.mid(caption,640,689,Face.fit_text(g.font,caption,570,18),WHITE)
		"switch","save":slot_selector(g,b,hot)
		"name":name_popup(g,b,hot)
		"leader":b.picker.draw(g,b.book,hot)
		"filter":b.panel.draw(g,b,hot)
		"leave":
			panel(g,b.GUARD,"保存对卡组的修改？")
			g.label(b.book.pool[b.book.leader].name+"     /     %d 张"%b.book.draft.size(),316,307,17,DIM)
			text(g,b,b.book.current.name,Vector2(316,353),638,25,WHITE)
			button(g,b.STAY,"取消",hot==b.CANCEL)
			button(g,b.DROP,"放弃修改",hot==b.DISCARD)
			button(g,b.KEEP,"先保存",hot==b.CONFIRM)

static func slot_selector(g,b,hot):
	var saving=b.modal=="save"
	panel(g,b.SLOT_DIALOG,"保存到哪个卡组？" if saving else "切换卡组")
	var who=b.book.pool[b.book.leader].name
	g.label(who+"    /    %d 张"%b.book.draft.size(),650,133,17,DIM,true,256,HORIZONTAL_ALIGNMENT_RIGHT)
	var caption="选择保存位置，下一步可以修改名称" if saving else "点击卡组切换，点击铅笔改名"
	g.label(caption,366,170,16,DIM)
	for row in b.visible_slots():
		var i=b.first+row
		var slot=b.book.slots[i]
		var count=slot.cards.size()
		var r=b.slot_box(row)
		var y=r.get_center().y
		var over=hot==b.SLOT+row
		var c=INK if over else WHITE
		g.draw_rect(r,WHITE if over else Color("212121"))
		g.label("%02d"%(i+1),379,y+6,16,c,true)
		g.rect(417,y-10,1,20,LINE)
		text(g,b,slot.name,Vector2(435,y+7),234,19,c)
		if i==b.book.active:g.label("当前",676,y+6,15,c,true)
		var status="空" if count==0 else "%d / %d"%[count,b.Book.LIMIT]
		if not b.book.valid_cards(slot.cards):status="需调整"
		g.label(status,743,y+6,16,c,true,83,HORIZONTAL_ALIGNMENT_RIGHT)
		if saving:
			g.arrow(Vector2(875,y),1,c,8)
		else:
			var pen=b.pencil(row)
			if hot==b.RENAME+row:g.draw_rect(pen,WHITE)
			else:g.rect(pen.position.x,y-11,1,22,LINE)
			var ink=INK if hot==b.RENAME+row else c
			g.draw_set_transform(pen.get_center(),0)
			Mark.path(g,[-10,10,-9,4,4,-9,9,-4,-4,9],ink)
			Mark.path(g,[6,-11,8,-13,13,-8,11,-6],ink)
			g.draw_set_transform(Vector2.ZERO)
	if b.slots_limit():bar(g,b,true)
	button(g,b.CREATE_BOX,"+   新建卡组",hot==b.NEW_SLOT)
	button(g,b.SLOT_CANCEL,"取消",hot==b.CANCEL)

static func name_popup(g,b,hot):
	var exists=b.target<b.book.slots.size()
	var title="新建卡组" if not exists else ("修改卡组名称" if b.action=="rename" else "保存卡组")
	panel(g,b.NAME_DIALOG,title)
	var count=b.book.draft.size()
	if b.action=="empty":count=0
	elif b.action=="rename":count=b.book.slots[b.target].cards.size()
	g.label(b.book.pool[b.book.leader].name+"    /    %02d    /    %d 张"%[b.target+1,count],562,196,17,DIM,true,355,HORIZONTAL_ALIGNMENT_RIGHT)
	g.label("卡组名称",363,260,16,DIM,true)
	g.label("%d  /  %d"%[b.edit.text.length(),b.Book.NAME_LIMIT],754,259,15,DIM,false,163,HORIZONTAL_ALIGNMENT_RIGHT)
	g.draw_rect(b.FIELD,Color("252525"))
	g.draw_rect(b.FIELD,WHITE if b.typing() else LINE,false,1.3)
	var hint=""
	var submit="确认保存"
	if b.action=="rename":
		hint="只修改名称，保留已保存的卡牌"
		submit="确认改名"
	elif b.action=="empty":
		hint="新建后将切换到空卡组"
		submit="确认新建"
	elif b.restriction!="":
		hint=b.restriction+"，仅能保存草稿"
		if b.overwrite():hint+="，将覆盖第 %02d 个卡组"%(b.target+1)
		submit="确认覆盖" if b.overwrite() else "保存草稿"
	elif b.overwrite():
		hint="将覆盖第 %02d 个卡组中的 %d 张牌，原卡组不变"%[b.target+1,b.book.slots[b.target].cards.size()]
		submit="确认覆盖"
	elif not b.book.complete:
		hint="还差 %d 张，当前可保存为草稿"%(b.Book.LIMIT-count)
		submit="保存草稿"
	else:hint="卡组已满 %d 张"%b.Book.LIMIT
	g.label(hint,363,374,16,WHITE if b.overwrite() else DIM)
	button(g,b.EDIT_CANCEL,"返回",hot==b.CANCEL)
	button(g,b.SUBMIT_BOX,submit,hot==b.CONFIRM)
