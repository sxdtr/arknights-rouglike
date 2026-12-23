extends "res://scripts/crossline/builder.gd"
## A separate browser reuses the builder's search, scrolling, filters and
## previews. It never opens a player book or forwards commands to the editor.
const Screen=preload("res://scripts/crossline/screen.gd")
const Manual=preload("res://scripts/crossline/manual.gd")
const Guide=preload("res://scripts/crossline/faction_guide.gd")
const RULES=10
const GALLERY=11
const CHAPTER=20
const TOP=[Rect2(211,34,184,56),Rect2(403,34,184,56)]
const FILTER_BOX=Rect2(38,126,137,48)
const RESET_FILTERS=Rect2(737,128,112,44)
const GENERATED=4
const TAGS={"rush":"速战","block":"阻挡","stealth":"潜行","ranged":"远程","bounce":"回手"}
var gallery=false
var return_box:Rect2
var chapter=0
var faction_index=0
var index_text={}

func prepare_index():
	grid=Rect2(199,190,1032,505)
	track=Rect2(1249,190,7,505)
	search_area=Rect2(865,128,366,44)
	# Token cards are viewable only here. Do not modify the shared definitions.
	for id in Book.Samples.GENERATED:
		var token=Book.Samples.GENERATED[id].duplicate()
		token.core=false
		token.generated=true
		book.pool[id]=token
	for id in book.pool:
		var card=book.pool[id]
		var terms=[card.name,card.detail,card.get("subprofession",""),card.get("faction",""),card.effect.replace("\n","")]
		for keyword in card.get("traits",[]):terms.append(TAGS.get(keyword,""))
		if card.detail=="先锋":terms.append("先锋速战")
		if card.core:terms.append("核心")
		if card.get("counter",0)>0:terms.append("反击")
		if card.get("burn",0)>0:terms.append("持续伤害")
		if card.get("bypass",false):terms.append("越过干员")
		if card.get("generated",false):terms.append("衍生卡")
		for entry in Manual.Status.keywords(card):terms.append(entry[0])
		index_text[id]=Book.search_key("|".join(terms))

func open(g):
	if index_text.is_empty():prepare_index()
	return_box=g.terminal.crossline.RETURN
	if search==null:
		prepare_name_font(g)
		setup_search(g,"CrosslineCodexSearch","搜索牌名或关键词")
	reset_view()
	chapter=0
	faction_index=0
	select_tab(g,RULES)

func select_tab(g,id):
	gallery=id==GALLERY
	focus=id
	if gallery:search.show()
	else:close_search()
	g.terminal.reset_pointer()

func back(g):
	if searching():
		search.release_focus()
	elif modal!="":
		show_dialog(g,"")
		# The builder normally restores its search field after a preview.
		if not gallery:close_search()
	else:
		close_search()
		var menu=g.terminal.crossline
		menu.change(g,"home")
		menu.focus=menu.CODEX

static func category_name(i):
	return "衍生卡" if i==GENERATED else Book.CATEGORIES[i]

static func chapter_box(i):
	return Rect2(38,141+i*79,247,65)

static func group_box(i):
	return Rect2(38,192+i*63+(19 if i==GENERATED else 0),137,55)

func lookup(group,fees,groups):
	var list=[]
	var term=Book.search_key(query)
	for id in book.pool:
		var card=book.pool[id]
		var kind=GENERATED if card.get("generated",false) else card.category
		if kind!=group:continue
		if group!=GENERATED and not groups.is_empty() and card.faction not in groups:continue
		if not fees.is_empty() and mini(card.cost,Book.MAX_COST) not in fees:continue
		if term!="" and not index_text[id].contains(term):continue
		list.append(id)
	return list

func refresh(find_name=false):
	matches_by_tab.clear()
	for i in GENERATED+1:matches_by_tab.append(lookup(i,costs,factions))
	if find_name and matches_by_tab[category].is_empty():
		for i in matches_by_tab.size():
			if not matches_by_tab[i].is_empty():
				category=i
				break
	available=matches_by_tab[category]
	top=clampf(top,0,max_top())
	if focus>=ADD+available.size():focus=TAB+category

func hit(p):
	if modal!="":return dialog_hit(p)
	if return_box.has_point(p):return BACK
	for i in 2:
		if TOP[i].has_point(p):return RULES+i
	if not gallery:
		for i in Manual.TITLES.size():
			if chapter_box(i).has_point(p):return CHAPTER+i
		return Guide.hit(p) if chapter==Manual.FACTIONS else -1
	if FILTER_BOX.has_point(p):return FILTER
	if search_area.has_point(p):
		return CLEAR_SEARCH if query!="" and p.x>=search_area.end.x-44 else SEARCH
	if has_filters() and RESET_FILTERS.has_point(p):return CLEAR_FILTERS
	for i in GENERATED+1:
		if group_box(i).has_point(p):return TAB+i
	if grid.has_point(p):
		for i in visible_cards():
			if card_box(i).has_point(p):return ADD+i
	return -1

func activate(g,id):
	if id<0:return
	if modal!="":
		if id==CANCEL:back(g)
		else:dialog_action(g,id)
	elif id==BACK:back(g)
	elif id in [RULES,GALLERY]:select_tab(g,id)
	elif not gallery:
		if id>=CHAPTER and id<CHAPTER+Manual.TITLES.size():
			chapter=id-CHAPTER
			focus=id
		elif chapter==Manual.FACTIONS and id>=Guide.FIRST and id<Guide.FIRST+Guide.ENTRIES.size():
			faction_index=id-Guide.FIRST
			focus=id
		elif chapter==Manual.FACTIONS and id in [Guide.EXAMPLE,Guide.EXAMPLE+1]:
			focus=id
			preview_example(g,id-Guide.EXAMPLE)
		else:return
	elif id==FILTER:
		focus=FILTER
		panel.open(self,true)
		show_dialog(g,"filter",CONFIRM)
	elif id==SEARCH:focus_search()
	elif id==CLEAR_SEARCH:clear_search(g)
	elif id==CLEAR_FILTERS:
		focus=FILTER
		clear_filters()
	elif id>=TAB and id<=TAB+GENERATED:
		category=id-TAB
		focus=id
		top=0
		refresh()
	elif id>=ADD and id<ADD+available.size():
		choose_card(id-ADD)
		preview(g,id)
	else:return
	g.sound("step")

func wheel(_p,step):
	if modal=="preview":turn_preview(step)
	elif modal=="":top=clampf(top+step*STEP*.68,0,max_top())

func preview_example(g,index):
	previews=Guide.ENTRIES[faction_index].cards
	preview_index=index
	show_dialog(g,"preview",CANCEL)

# Keep the manual's selection separate from the gallery's filters and scroll.
func guide_key(g,code,dx,dy):
	var first=Guide.FIRST
	var example=Guide.EXAMPLE
	var chapter_id=CHAPTER+Manual.FACTIONS
	var on_card=focus in [example,example+1]
	var on_faction=focus>=first and focus<first+Guide.ENTRIES.size()
	var confirm=code in [KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_SPACE]
	if code==KEY_V or (on_faction and confirm):
		preview_example(g,focus-example if on_card else 0)
	elif focus==chapter_id and (dx>0 or confirm):
		focus=first+faction_index
	elif on_faction and (dx or dy):
		var next=faction_index+dx+dy*Guide.COLS
		if dx<0 and faction_index%Guide.COLS==0:focus=chapter_id
		elif next<0:focus=RULES
		elif next>=Guide.ENTRIES.size():focus=example
		else:activate(g,first+next)
	elif on_card and (dx or dy):
		if dy:focus=first+faction_index
		elif dx<0 and focus==example:focus=chapter_id
		else:focus=example+posmod(focus-example+dx,2)
	else:return false
	return true

func key(g,code,dx,dy):
	if code==KEY_ESCAPE:
		back(g)
		return
	if typing():return
	if not gallery and chapter==Manual.FACTIONS and modal=="" and guide_key(g,code,dx,dy):return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_SPACE]:
		activate(g,focus if modal=="" else option)
		return
	if modal!="":
		if code==KEY_V and modal=="preview":back(g)
		else:dialog_key(g,code,dx,dy)
		return
	if code==KEY_TAB:
		var stops=[BACK,RULES,GALLERY]
		if gallery:
			stops.append_array([FILTER,TAB+category])
			if has_filters():stops.append(CLEAR_FILTERS)
			if not available.is_empty():stops.append(ADD)
		else:
			stops.append(CHAPTER+chapter)
			if chapter==Manual.FACTIONS:stops.append_array([Guide.FIRST+faction_index,Guide.EXAMPLE,Guide.EXAMPLE+1])
		focus=stops[(stops.find(ADD if focus>=ADD else focus)+1)%stops.size()]
		if focus==ADD:choose_card(floori(top/STEP)*COLUMNS)
		return
	if gallery:
		match code:
			KEY_F:activate(g,FILTER)
			KEY_SLASH:focus_search()
			KEY_Q,KEY_E:activate(g,TAB+posmod(category+(-1 if code==KEY_Q else 1),GENERATED+1))
			KEY_PAGEUP,KEY_PAGEDOWN:choose_card(maxi(0,focus-ADD)+(-1 if code==KEY_PAGEUP else 1)*COLUMNS*2)
			KEY_V:
				if focus<ADD or not card_box(focus-ADD).intersects(grid):choose_card(floori(top/STEP)*COLUMNS)
				if focus>=ADD:preview(g,focus)
	if not (dx or dy):return
	if focus in [RULES,GALLERY,BACK]:
		if dx<0:focus=RULES if focus==GALLERY else BACK
		elif dx>0:focus=RULES if focus==BACK else GALLERY
		elif dy:focus=TAB+category if gallery else CHAPTER+chapter
	elif not gallery:
		if dx or (dy<0 and chapter==0):focus=RULES if dx<=0 else GALLERY
		else:activate(g,CHAPTER+posmod(chapter+dy,Manual.TITLES.size()))
	elif focus>=ADD:
		var i=focus-ADD
		if dy<0 and i<COLUMNS:focus=GALLERY
		elif dx<0 and i%COLUMNS==0:focus=TAB+category
		else:choose_card(i+dx+COLUMNS*dy)
	elif focus in [FILTER,CLEAR_FILTERS]:
		if dx>0 and focus==FILTER and has_filters():focus=CLEAR_FILTERS
		elif dx<0:focus=FILTER
		else:focus=GALLERY if dy<0 else TAB+category
	elif dx>0:choose_card(0)
	elif dx<0 or (dy<0 and category==0):focus=FILTER
	else:activate(g,TAB+posmod(category+dy,GENERATED+1))

func draw(g):
	var hot=g.terminal.crossline.highlight(g,focus) if modal=="" else -1
	var area=Screen.viewport(g)
	g.draw_rect(area,Color.BLACK)
	if gallery:draw_gallery(g,area,hot)
	else:
		for i in Manual.TITLES.size():
			var r=chapter_box(i)
			var active=chapter==i
			var lit=hot==CHAPTER+i
			g.draw_rect(r,Color.WHITE if active else View.PANEL)
			if lit:g.draw_rect(r.grow(3),Color.WHITE,false,1)
			var y=r.get_center().y+7
			g.label("%02d"%(i+1),57,y-1,16,View.LINE if active else View.MUTED,true)
			g.label(Manual.TITLES[i],102,y,20,Color.BLACK if active else Color.WHITE,true)
			if active:g.arrow(Vector2(258,y-7),1,Color.BLACK,6)
		Screen.cards(g,Vector2(161,656),78,Color(Color.WHITE,.13))
		Manual.draw(g,chapter)
		if chapter==Manual.FACTIONS:Guide.draw(g,self,hot)
	Screen.back_button(g,return_box,hot==BACK)
	for i in 2:
		var active=gallery==(i==1)
		var r=TOP[i]
		g.draw_rect(r,Color.WHITE if active else View.PANEL)
		if hot==RULES+i:g.draw_rect(r.grow(3),Color.WHITE,false,1)
		g.mid(["规则手册","牌库图鉴"][i],r.get_center().x,69,20,Color.BLACK if active else Color.WHITE,true)
	var title="CARD INDEX" if gallery else "FIELD MANUAL"
	g.label("// CROSSLINE    /    "+title,864,69,14,View.MUTED,false,374,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(38,108,1200,1,View.LINE)
	if modal!="":View.dialog(g,self)

func draw_gallery(g,area,hot):
	for i in visible_cards():
		var r=card_box(i)
		if grid.intersects(r):View.Face.draw(g,book.pool[available[i]],r,0,hot==ADD+i)
	# Clip at the grid edges, including the expanded margins on touch devices.
	g.draw_rect(Rect2(area.position,Vector2(area.size.x,grid.position.y-area.position.y)),Color.BLACK)
	g.draw_rect(Rect2(area.position.x,grid.end.y,area.size.x,area.end.y-grid.end.y),Color.BLACK)
	View.bar(g,self,false)
	View.button(g,FILTER_BOX,"筛选",hot==FILTER)
	for i in GENERATED+1:
		var r=group_box(i)
		var active=category==i
		var ink=Color.BLACK if active else Color.WHITE
		g.draw_rect(r,Color.WHITE if active else View.PANEL)
		if hot==TAB+i:g.draw_rect(r.grow(2),Color.WHITE,false,1)
		g.label(category_name(i),r.position.x+13,r.position.y+34,18,ink,true)
		g.label("%02d"%matches_by_tab[i].size(),r.end.x-45,r.position.y+33,15,ink if active else View.DIM,false,31,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(38,453,137,1,View.LINE)
	g.label(category_name(category),207,157,20,Color.WHITE,true)
	g.label("%02d 张"%available.size(),285,157,16,View.DIM)
	if has_filters():
		View.text(g,self,View.filter_summary(self),Vector2(357,157),367,16,Color.WHITE)
		View.button(g,RESET_FILTERS,"清空筛选",hot==CLEAR_FILTERS)
	else:
		var hint="对局中生成，不可加入卡组" if category==GENERATED else ("点击或长按查看卡牌" if g.touch.enabled else "点击、长按或按 V 查看卡牌")
		g.label(hint,369,156,16,View.DIM)
	View.search_field(g,self,hot)
	if available.is_empty():
		Screen.cards(g,grid.get_center()-Vector2(0,24),55,View.MUTED)
		g.mid("没有找到卡牌，请更换关键词或筛选条件",grid.get_center().x,grid.get_center().y+46,18,View.DIM)
	if not g.touch.enabled:
		g.label("Q / E   切换类别",39,583,15,View.DIM)
		g.label("F          筛选",39,612,15,View.DIM)
		g.label("V          查看大图",39,641,15,View.DIM)
