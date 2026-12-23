extends RefCounted
## All pointer targets are shared by the painter, keyboard focus and touch input.
const Book=preload("res://scripts/crossline/decks.gd")
const View=preload("res://scripts/crossline/deck_view.gd")
const FilterPanel=preload("res://scripts/crossline/card_filter.gd")
const BACK=100
const FILTER=101
const SWITCH=102
const SAVE=103
const LEADER=104
const LEFT=105
const RIGHT=106
const SEARCH=107
const CLEAR_SEARCH=108
const CLEAR_FILTERS=109
const TAB=110
const REMOVE=120
const ADD=1000
const CANCEL=300
const NEW_SLOT=301
const CONFIRM=302
const DISCARD=303
const OPTION=310
const SLOT=320
const RENAME=330
const RETURN=Rect2(22,21,150,56)
const FUNNEL=Rect2(22,109,150,58)
const CHOOSER=Rect2(22,217,150,83)
const SAVE_BOX=Rect2(22,398,150,64)
const PORTRAIT=Rect2(22,495,150,202)
const TABS=Rect2(199,21,1032,56)
const EQUIPPED=Rect2(199,94,1032,169)
const PREVIOUS=Rect2(947,197,56,48)
const NEXT=Rect2(1158,197,56,48)
const GRID=Rect2(199,323,1032,374)
const TRACK=Rect2(1249,323,7,374)
const HOLD_TIME=.42
const PREVIEW=Rect2(400,21,480,630)
const PREVIEW_LEFT=Rect2(287,297,84,94)
const PREVIEW_RIGHT=Rect2(909,297,84,94)
const COLUMNS=6
const STACKS=6
const GAP=15
const CARD_W=(GRID.size.x-(COLUMNS-1)*GAP)/COLUMNS
const CARD_H=205
const STEP=CARD_H+GAP
const SLOT_ROWS=5
const SLOT_DIALOG=Rect2(332,82,616,556)
const SLOT_TRACK=Rect2(924,198,5,313)
const SLOT_LIST=Rect2(362,198,546,313)
const CREATE_BOX=Rect2(362,544,329,61)
const SLOT_CANCEL=Rect2(706,544,202,61)
const Picker=preload("res://scripts/crossline/leader_picker.gd")
var picker=Picker.new()
const SEARCH_BOX=Rect2(865,271,366,44)
const SEARCH_CLEAR=Rect2(1187,271,44,44)
const RESET_BOX=Rect2(740,271,112,44)
const NAME_DIALOG=Rect2(317,145,646,382)
const FIELD=Rect2(363,277,554,62)
const SUBMIT_BOX=Rect2(624,428,293,60)
const EDIT_CANCEL=Rect2(363,428,243,60)
const GUARD=Rect2(278,194,724,330)
const STAY=Rect2(315,414,186,61)
const DROP=Rect2(514,414,201,61)
const KEEP=Rect2(728,414,237,61)

# The gallery uses a taller version of the same browse surface.
var grid=GRID
var track=TRACK
var search_area=SEARCH_BOX
var book=Book.new()
var edit:LineEdit
var name_font:Font
var category=0
var filter=0
var search:LineEdit
var costs=[]
var factions=[]
var query=""
var matches_by_tab=[]
var panel=FilterPanel.new()
var stacks={}
var roster=""
var restriction=""
var ids=[]
var available=[]
var page=0
var top=0.0
var focus=TAB
var modal=""
var option=0
var saved_focus=TAB
var first=0
var target=0
var action="save"
var pending={}
var message=""
var duration=0.0
var drag=""
var start=0.0
var held=0.0
var previews=[]
var preview_index=0

static func tab_box(i):
	return Rect2(TABS.position+Vector2(259*i,0),Vector2(255,56))

static func stack_box(i):
	return Rect2(211+119*i,106,107,145)

func visible_cards():
	var start_row=floori(roundf(top)/STEP)
	var end_row=ceili((roundf(top)+grid.size.y)/STEP)
	return range(start_row*COLUMNS,mini(available.size(),end_row*COLUMNS))

func card_box(i):
	return Rect2(grid.position+Vector2((i%COLUMNS)*(CARD_W+GAP),floori(float(i)/COLUMNS)*STEP-roundf(top)),Vector2(CARD_W,CARD_H))

func leader_box(i):
	return picker.box(i)

static func slot_box(row):
	return Rect2(SLOT_LIST.position+Vector2(0,row*64),Vector2(SLOT_LIST.size.x,57))

static func pencil(row):
	var r=slot_box(row)
	return Rect2(r.end.x-63,r.position.y,63,r.size.y)

func hit(p):
	if modal!="":return dialog_hit(p)
	if RETURN.has_point(p):return BACK
	if FUNNEL.has_point(p):return FILTER
	if SEARCH_BOX.has_point(p):
		return CLEAR_SEARCH if not query.is_empty() and SEARCH_CLEAR.has_point(p) else SEARCH
	if has_filters() and RESET_BOX.has_point(p):return CLEAR_FILTERS
	if CHOOSER.has_point(p):return SWITCH
	if SAVE_BOX.has_point(p):return SAVE
	if PORTRAIT.has_point(p):return LEADER
	if page>0 and PREVIOUS.has_point(p):return LEFT
	if page<last_page() and NEXT.has_point(p):return RIGHT
	for i in Book.CATEGORIES.size():
		if tab_box(i).has_point(p):return TAB+i
	for i in displayed():
		if stack_box(i).has_point(p):return REMOVE+i
	if GRID.has_point(p):
		for i in visible_cards():
			if card_box(i).has_point(p):return ADD+i
	return -1

func dialog_hit(p):
	match modal:
		"preview":
			if previews.size()>1:
				if PREVIEW_LEFT.has_point(p):return LEFT
				if PREVIEW_RIGHT.has_point(p):return RIGHT
			return CANCEL
		"leave":
			if DROP.has_point(p):return DISCARD
			if KEEP.has_point(p):return CONFIRM
			if STAY.has_point(p):return CANCEL
		"save","switch":
			if CREATE_BOX.has_point(p):return NEW_SLOT
			if SLOT_CANCEL.has_point(p):return CANCEL
			for i in visible_slots():
				if modal=="switch" and pencil(i).has_point(p):return RENAME+i
				if slot_box(i).has_point(p):return SLOT+i
		"name":
			if EDIT_CANCEL.has_point(p):return CANCEL
			if SUBMIT_BOX.has_point(p):return CONFIRM
		"filter":return panel.hit(p)
		"leader":return picker.hit(p)
	return -1

func last_page():
	return maxi(0,ceili(float(ids.size())/STACKS)-1)

func displayed():
	return mini(STACKS,ids.size()-page*STACKS)

func visible_slots():
	return mini(SLOT_ROWS,book.slots.size()-first)

func max_top():
	return maxf(0,ceili(float(available.size())/COLUMNS)*STEP-GAP-grid.size.y)

func thumb(slots=false):
	var rail=SLOT_TRACK if slots else track
	var extent=float(slots_limit() if slots else max_top())
	var view=float(SLOT_ROWS if slots else grid.size.y)
	var h=maxf(36,rail.size.y*view/(view+extent))
	var t=float(first if slots else top)/maxf(1,extent)
	return Rect2(rail.position+Vector2.DOWN*(rail.size.y-h)*t,Vector2(rail.size.x,h))

func slots_limit():
	return maxi(book.slots.size()-SLOT_ROWS,0)

func has_filters():
	return filter!=0 or not costs.is_empty() or not factions.is_empty()

func clear_filters():
	filter=0
	costs.clear()
	factions.clear()
	top=0
	refresh()

func refresh(find_name=false):
	var groups=book.external_factions(book.draft)
	var names=" + ".join(groups) if not groups.is_empty() else "通用"
	var count="  (%d/%d)"%[groups.size(),Book.MAX_EXTRA_FACTIONS] if Book.LIMIT_FACTIONS else ""
	roster="阵营  "+names+count
	restriction=book.rule_issue(book.draft)
	stacks=book.stacks()
	ids=stacks.keys()
	matches_by_tab.clear()
	if Book.search_key(query).is_empty():
		available=book.available(category,filter,costs,factions)
	else:
		for i in Book.CATEGORIES.size():
			matches_by_tab.append(book.available(i,filter,costs,factions,query))
		# Jump only as the player types, so explicit tab choices are respected.
		if find_name and matches_by_tab[category].is_empty():
			for i in matches_by_tab.size():
				if not matches_by_tab[i].is_empty():
					category=i
					break
		available=matches_by_tab[category]
	top=clampf(top,0,max_top())
	page=mini(page,last_page())
	if focus>=ADD and focus>=ADD+available.size():focus=TAB+category
	if focus>=REMOVE and focus<ADD and focus>=REMOVE+displayed():
		focus=REMOVE+displayed()-1 if displayed()>0 else TAB+category

func open(g):
	if not book.ready:book.read(Book.FILE if g.pref_enabled else "",g.D.HEROES[g.selected][4])
	if edit==null:setup_edit(g)
	reset_view()
	if book.read_failed:notice(book.error)

func reset_view():
	category=0
	filter=0
	costs.clear()
	factions.clear()
	query=""
	search.clear()
	search.show()
	page=0
	top=0
	focus=TAB
	pending={}
	modal=""
	duration=0
	refresh()

func prepare_name_font(g):
	if name_font!=null:return
	name_font=g.font
	if OS.has_feature("web") or OS.has_feature("mobile") or g.touch.enabled:
		# Player names are not limited to the shipped UI font subset.
		name_font=load("res://art/crossline/NotoSansSC-Names.ttf")

func line_edit(g,id,box,placeholder,size,limit):
	var field=LineEdit.new()
	field.name=id
	field.add_theme_font_override("font",name_font)
	field.add_theme_font_size_override("font_size",size)
	field.add_theme_color_override("font_color",Color.WHITE)
	field.add_theme_color_override("font_placeholder_color",Color("ababab"))
	field.add_theme_color_override("selection_color",Color("585858"))
	field.add_theme_color_override("caret_color",Color.WHITE)
	field.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	field.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	field.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_DEFAULT
	field.placeholder_text=placeholder
	field.max_length=limit
	field.position=box.position
	field.size=box.size
	field.hide()
	g.add_child(field)
	return field

func setup_edit(g):
	prepare_name_font(g)
	edit=line_edit(g,"CrosslineDeckName",FIELD.grow_individual(-14,-4,-14,-4),"输入卡组名称",23,Book.NAME_LIMIT)
	edit.text_submitted.connect(submitted.bind(g))
	setup_search(g,"CrosslineCardSearch","搜索牌名")

func setup_search(g,id,hint):
	search=line_edit(g,id,search_area.grow_individual(-45,-2,-45,-2),hint,18,40)
	search.text_changed.connect(search_changed.bind(g))
	search.text_submitted.connect(search_submitted.bind(g))

func search_changed(value,g):
	if value==query:return
	query=value
	top=0
	duration=0
	g.terminal.reset_pointer()
	refresh(true)
	focus=TAB+category

func search_submitted(value,g):
	# LineEdit can defer text_changed until after Enter in the same frame.
	search_changed(value,g)
	search.release_focus()
	if not available.is_empty():choose_card(0)

func focus_search():
	search.grab_focus()
	search.edit()
	search.caret_column=search.text.length()

func clear_search(g):
	search.clear()
	search_changed("",g)

func close_search():
	search.release_focus()
	search.hide()

func searching():
	return search!=null and search.visible and search.has_focus()

func submitted(_value,g):
	if modal=="name":submit(g)

func typing():
	return (modal=="name" and edit!=null and edit.has_focus()) or searching()

func focus_field(p):
	if modal=="":
		if hit(p)==SEARCH:
			focus_search()
			return true
		search.release_focus()
		return false
	if modal!="name":return false
	if not FIELD.has_point(p):
		edit.release_focus()
		return false
	# Touch-to-mouse emulation is disabled for the game's dual-stick controls.
	edit.grab_focus()
	edit.edit()
	edit.caret_column=edit.text.length()
	return true

func notice(text):
	message=text
	duration=2.15

func show_dialog(g,next,select=-1):
	if next=="":search.show()
	else:close_search()
	if modal=="":saved_focus=focus
	if modal=="name":
		edit.release_focus()
		edit.hide()
	modal=next
	option=select
	duration=0
	held=0
	drag=""
	g.terminal.reset_pointer()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if next=="":focus=saved_focus
	if next in ["switch","save"]:
		first=clampi(book.active-2,0,slots_limit())
		option=SLOT+book.active-first

# Keep the selection independent of the editable draft. Resetting the pointer
# on opening also consumes the release, so a long press never adds/removes.
func preview(g,id):
	if modal!="":return
	if id>=ADD and id<ADD+available.size():
		previews=available
		preview_index=id-ADD
	elif id>=REMOVE and id<REMOVE+displayed():
		var card=ids[page*STACKS+id-REMOVE]
		previews=ids.filter(func(item):return book.pool[item].category==book.pool[card].category)
		preview_index=previews.find(card)
	else:return
	show_dialog(g,"preview",CANCEL)

func turn_preview(step):
	preview_index=posmod(preview_index+step,previews.size())

func name_slot(g,index,kind):
	target=index
	action=kind
	show_dialog(g,"name",CONFIRM)
	edit.text=book.slots[target].name if target<book.slots.size() else Book.default_name(target)
	edit.show()
	edit.grab_focus()
	edit.edit()
	edit.caret_column=edit.text.length()
	edit.select_all()

func overwrite():
	return action=="save" and target<book.slots.size() and target!=book.active and not book.slots[target].cards.is_empty()

func submit(g):
	if modal!="name":return
	if not book.write_slot(target,edit.text,action):
		notice(book.error)
		edit.grab_focus()
		return
	if action=="save" and book.complete:g.terminal.crossline.records.award(["deck"])
	if action=="rename":
		show_dialog(g,"switch")
		reveal_slot(target)
		notice("名称已更新")
		return
	show_dialog(g,"")
	refresh()
	if not pending.is_empty():
		follow(g)
		return
	if action=="empty":reset_view()
	if action=="empty":notice("已新建空卡组")
	elif book.complete:notice("卡组已保存")
	elif restriction!="":notice("草稿已保存，"+restriction)
	else:notice("草稿已保存，还差 %d 张"%(Book.LIMIT-book.draft.size()))

func request(g,kind,value=-1):
	pending={"kind":kind,"value":value}
	if book.dirty:show_dialog(g,"leave",CANCEL)
	else:follow(g)

func follow(g):
	var task=pending
	pending={}
	if task.is_empty():return
	show_dialog(g,"")
	match task.kind:
		"home":
			close_search()
			g.terminal.crossline.close_deck(g)
		"title":
			close_search()
			g.terminal.show_page(g,"title")
		"leader":
			if book.switch_to(task.value,book.sets[task.value].active if book.sets.has(task.value) else 0):reset_view()
			else:notice(book.error)
		"slot":
			if book.switch_to(book.leader,task.value):reset_view()
			else:notice(book.error)
		"new":name_slot(g,book.slots.size(),"empty")

func back(g):
	if searching():
		search.release_focus()
		return
	match modal:
		"":request(g,"home")
		"name":
			var prior="save" if action=="save" else "switch"
			show_dialog(g,prior)
			if target<book.slots.size():reveal_slot(target)
			else:option=NEW_SLOT
		"save":
			if not pending.is_empty():show_dialog(g,"leave",CANCEL)
			else:show_dialog(g,"")
		_:
			pending={}
			show_dialog(g,"")

func activate(g,id):
	if id==-1:return
	if modal!="":
		if id==CANCEL:back(g)
		else:dialog_action(g,id)
		g.sound("step")
		return
	duration=0.0
	focus=id
	match id:
		BACK:back(g)
		FILTER:
			panel.open(self)
			show_dialog(g,"filter",CONFIRM)
		SEARCH:
			if not searching():focus_search()
		CLEAR_SEARCH:clear_search(g)
		CLEAR_FILTERS:
			focus=FILTER
			clear_filters()
		LEADER:show_dialog(g,"leader",picker.open(book.leader))
		SAVE:show_dialog(g,"save")
		SWITCH:show_dialog(g,"switch")
		LEFT,RIGHT:change_page(1 if id==RIGHT else -1)
		_:
			if id>=TAB and id<TAB+Book.CATEGORIES.size():
				category=id-TAB
				top=0
				refresh()
			elif id>=REMOVE and id<REMOVE+displayed():
				book.remove(ids[page*STACKS+id-REMOVE])
				refresh()
			elif id>=ADD and id<ADD+available.size():
				var card=available[id-ADD]
				if book.add(card):
					refresh()
					page=floori(float(ids.find(card))/STACKS)
				else:notice(book.error)
	g.sound("step")

func dialog_action(g,id):
	if modal=="preview" and id in [LEFT,RIGHT]:
		turn_preview(1 if id==RIGHT else -1)
	elif modal=="name" and id==CONFIRM:
		submit(g)
	elif modal=="leave":
		if id==DISCARD:
			book.discard()
			refresh()
			follow(g)
		elif id==CONFIRM:show_dialog(g,"save")
	elif modal in ["save","switch"]:
		if id==NEW_SLOT:
			if modal=="save":name_slot(g,book.slots.size(),"save")
			else:request(g,"new")
		elif id>=RENAME and id<RENAME+visible_slots() and modal=="switch":
			name_slot(g,first+id-RENAME,"rename")
		elif id>=SLOT and id<SLOT+visible_slots():
			var index=first+id-SLOT
			if modal=="save":name_slot(g,index,"save")
			elif index==book.active:show_dialog(g,"")
			else:request(g,"slot",index)
	elif modal=="filter":panel.activate(g,self,id)
	elif modal=="leader" and id>=Picker.GROUP:
		picker.select_group(id-Picker.GROUP)
		option=OPTION+picker.pair[0]
	elif modal=="leader" and id>=OPTION and id<OPTION+Book.LEADERS.size():
		var hero=Book.LEADERS[id-OPTION]
		if hero==book.leader:show_dialog(g,"")
		else:request(g,"leader",hero)

func change_page(step):
	page=clampi(page+step,0,last_page())
	if displayed()>0:focus=REMOVE

func reveal_slot(index):
	first=clampi(first,maxi(0,index-SLOT_ROWS+1),mini(index,slots_limit()))
	option=SLOT+index-first

func jump_bar(y,slots):
	var bar=thumb(slots)
	var rail=SLOT_TRACK if slots else track
	var fraction=clampf((y-rail.position.y-bar.size.y*.5)/maxf(1,rail.size.y-bar.size.y),0,1)
	if slots:first=roundi(fraction*slots_limit())
	else:top=fraction*max_top()

func begin_drag(p):
	drag=""
	held=0.0
	if modal in ["save","switch"] and slots_limit()>0:
		if SLOT_TRACK.grow(13).has_point(p):
			drag="slot_bar"
			if not thumb(true).grow(10).has_point(p):jump_bar(p.y,true)
		elif SLOT_LIST.has_point(p):drag="slot_list"
		start=first
	elif modal=="":
		if track.grow(15).has_point(p) and max_top()>0:
			drag="bar"
			if not thumb().grow(12).has_point(p):jump_bar(p.y,false)
		elif grid.has_point(p):drag="grid"
		elif EQUIPPED.has_point(p) and last_page()>0:drag="strip"
		start=page if drag=="strip" else top

func drag_by(delta):
	match drag:
		"bar":top=clampf(start+delta.y*max_top()/maxf(1,track.size.y-thumb().size.y),0,max_top())
		"grid":top=clampf(start-delta.y,0,max_top())
		"slot_bar":first=clampi(roundi(start+delta.y*slots_limit()/maxf(1,SLOT_TRACK.size.y-thumb(true).size.y)),0,slots_limit())
		"slot_list":first=clampi(roundi(start-delta.y/64.0),0,slots_limit())
		"strip":
			page=clampi(start-roundi(delta.x/160.0),0,last_page())
			if focus>=REMOVE and focus<ADD:focus=REMOVE

func wheel(p,step):
	if modal=="preview":turn_preview(step)
	elif modal in ["save","switch"]:first=clampi(first+step,0,slots_limit())
	elif modal=="":
		if EQUIPPED.has_point(p):change_page(step)
		else:top=clampf(top+step*STEP*.68,0,max_top())

func choose_card(index):
	if available.is_empty():return
	index=clampi(index,0,available.size()-1)
	focus=ADD+index
	var r=card_box(index)
	top=clampf(top+r.position.y-clampf(r.position.y,grid.position.y,grid.end.y-CARD_H),0,max_top())

func key(g,code,dx,dy):
	if code==KEY_ESCAPE:
		back(g)
		g.sound("step")
		return
	if typing():return
	if code==KEY_V:
		if modal=="preview":back(g)
		elif modal=="":preview(g,focus if focus>=REMOVE else ADD)
		return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_J]:
		activate(g,focus if modal=="" else option)
		return
	if modal!="":
		dialog_key(g,code,dx,dy)
		return
	match code:
		KEY_HOME:request(g,"title")
		KEY_SLASH:focus_search()
		KEY_F:activate(g,FILTER)
		KEY_Q,KEY_E:activate(g,TAB+posmod(category+(-1 if code==KEY_Q else 1),Book.CATEGORIES.size()))
		KEY_PAGEUP,KEY_PAGEDOWN:
			var start_index=focus-ADD if focus>=ADD else 0
			choose_card(start_index+(-1 if code==KEY_PAGEUP else 1)*COLUMNS)
		KEY_TAB:
			var stops=[TAB+category]
			if displayed()>0:stops.append(REMOVE)
			if available.size()>0:stops.append(ADD)
			stops.append_array([FILTER,SWITCH,SAVE,LEADER,BACK])
			var old=focus
			if focus>=ADD:old=ADD
			elif focus>=REMOVE:old=REMOVE
			focus=stops[(stops.find(old)+1)%stops.size()]
			if focus==ADD:choose_card(0)
		_:
			if dx or dy:navigate(g,dx,dy)

func navigate(g,dx,dy):
	if focus>=ADD:
		var i=focus-ADD
		if dy<0 and i<COLUMNS:focus=REMOVE+mini(i,displayed()-1) if displayed()>0 else TAB+category
		elif dx<0 and i%COLUMNS==0:focus=SAVE
		elif dx>0 and i%COLUMNS==COLUMNS-1:focus=LEADER
		else:choose_card(i+dx+COLUMNS*dy)
	elif focus>=REMOVE:
		var i=focus-REMOVE
		if dy<0:focus=TAB+category
		elif dy>0:
			if available.is_empty():focus=FILTER
			else:choose_card(i)
		elif i+dx<0:
			if page==0:focus=FILTER
			else:
				change_page(-1)
				focus=REMOVE+displayed()-1
		elif i+dx>=displayed():change_page(1)
		else:focus+=dx
	elif focus>=TAB:
		if dx:activate(g,TAB+posmod(category+dx,Book.CATEGORIES.size()))
		elif dy<0:focus=BACK
		elif displayed()>0:focus=REMOVE
		elif not available.is_empty():choose_card(0)
		else:focus=FILTER
	elif dx>0:
		if focus==BACK:focus=TAB+category
		elif focus==FILTER and displayed()>0:focus=REMOVE
		elif not available.is_empty():choose_card(0)
		else:focus=TAB+category
	else:focus=BACK+posmod(focus-BACK+dy,5)

func dialog_key(g,code,dx,dy):
	if modal=="filter":
		option=panel.navigate(option,code,dx,dy)
		return
	if modal=="preview":
		if dx or dy:turn_preview(dx if dx else dy)
		return
	if modal=="name":
		if code==KEY_TAB:edit.grab_focus()
		elif dx:option=CANCEL if dx<0 else CONFIRM
		return
	if not (dx or dy or code in [KEY_TAB,KEY_PAGEUP,KEY_PAGEDOWN]):return
	var step=dx if dx else (dy if dy else 1)
	var order=[]
	match modal:
		"leave":order=[CANCEL,DISCARD,CONFIRM]
		"leader":
			option=picker.navigate(option,code,dx,dy)
			return
		"save","switch":
			if code in [KEY_PAGEUP,KEY_PAGEDOWN]:
				reveal_slot(clampi(first+SLOT_ROWS*(-1 if code==KEY_PAGEUP else 1),0,book.slots.size()-1))
				return
			if option>=SLOT:
				var is_pencil=option>=RENAME
				var i=option-(RENAME if is_pencil else SLOT)
				if dx and modal=="switch":
					option=(SLOT if is_pencil else RENAME)+i
					return
				if first+i+step>=0 and first+i+step<book.slots.size():
					reveal_slot(first+i+step)
					if is_pencil:option+=RENAME-SLOT
					return
				option=CANCEL if step<0 else NEW_SLOT
				return
			if (option==NEW_SLOT and step<0) or (option==CANCEL and step>0):
				reveal_slot(book.slots.size()-1 if step<0 else 0)
				return
			order=[NEW_SLOT,CANCEL]
	if not order.is_empty():option=order[posmod(order.find(option)+step,order.size())]

func tick(g,dt):
	duration=maxf(0,duration-dt)
	var u=g.terminal
	if modal=="" and not u.moved and u.pressed>=REMOVE and held<HOLD_TIME:
		held+=dt
		if held>=HOLD_TIME:preview(g,u.pressed)

func draw(g):
	View.draw(g,self)
