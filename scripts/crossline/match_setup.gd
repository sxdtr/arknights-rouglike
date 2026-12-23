extends RefCounted
## Crossline's match lobby. No match, shuffled hand or coin exists until START.
const AI=preload("res://scripts/crossline/duel_ai.gd")
const Art=preload("res://scripts/crossline/setup_view.gd")
const BACK=0
const SOLO=1
const EDIT=2
const START=3
const HOST=5
const JOIN=6
const ADDRESS=7
const CANCEL=8
const ROOM=21
const MODES=[SOLO,HOST,JOIN]
const INPUT_BOX=Rect2(405,235,512,64)
const CANCEL_BOX=Rect2(1035,156,178,48)
var net
var address:LineEdit
var rooms=[]
const RANK=10
const CHANGE=4
const AVATAR=Rect2(378,567,92,94)
const Picker=preload("res://scripts/crossline/leader_picker.gd")
var picker=Picker.new()
var choosing=false
var option=-1
const RETURN=Rect2(38,34,137,56)
const DECK_BOX=Rect2(378,567,511,94)
const START_BOX=Rect2(912,567,330,94)
var level=AI.EASY
var focus=START
var lifts=[0.0,0.0,0.0,0.0]

func open(session):
	net=session
	choosing=false
	focus=START
	for i in lifts.size():lifts[i]=float(i==level)

static func mode_box(i):
	return Rect2(38,181+122*i,268,102)

static func rank_box(i):
	return Rect2(378+222*i,187,198,278)

static func room_box(i):
	return Rect2(405+i*273,362,259,60)

func close_address():
	if is_instance_valid(address):
		address.hide()
		address.queue_free()
		address=null

func typing():
	return is_instance_valid(address) and address.has_focus()

func input_box(g):
	if address!=null:return
	var b=g.terminal.crossline.builder
	address=b.line_edit(g,"TableAddress",INPUT_BOX.grow(-8),"输入房主 IPv4 地址",23,15)
	address.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	address.text=net.address
	address.text_submitted.connect(func(_text):activate(g,START))
	address.show()

func switch_mode(g,mode):
	close_address()
	net.stop()
	rooms.clear()
	if mode!="":net.offer(mode)
	if mode=="join":input_box(g)
	focus=START
	g.terminal.reset_pointer()

func hit(p):
	if choosing:return picker.hit(p)
	if RETURN.has_point(p):return BACK
	for i in 3:
		if mode_box(i).has_point(p):return MODES[i]
	if net.mode!="":
		if net.stage!="prepare":
			if CANCEL_BOX.has_point(p):return CANCEL
			if net.stage=="approve" and START_BOX.has_point(p):return START
			return -1
		if net.mode=="join":
			if INPUT_BOX.has_point(p):return ADDRESS
			for i in rooms.size():
				if room_box(i).has_point(p):return ROOM+i
	if AVATAR.has_point(p):return CHANGE
	if DECK_BOX.has_point(p):return EDIT
	if START_BOX.has_point(p):return START
	if net.mode!="":return -1
	for i in AI.LEVELS.size():
		if rank_box(i).grow_individual(0,15,0,0).has_point(p):return RANK+i
	return -1

func tick(g,dt):
	if net.mode=="join" and net.stage=="prepare" and not choosing:
		input_box(g)
		rooms=net.link.rooms.keys().slice(0,3)
	elif address!=null:close_address()
	for i in lifts.size():
		var target=1.0 if i==level else (.4 if g.terminal.hover==RANK+i else 0.0)
		lifts[i]=move_toward(lifts[i],target,dt*7.0) if g.smooth_camera else float(i==level)

func select_level(g,i):
	level=posmod(i,AI.LEVELS.size())
	focus=RANK+level
	if not g.smooth_camera:tick(g,0)
	g.sound("step")

func activate(g,id):
	var menu=g.terminal.crossline
	var book=menu.builder.book
	if choosing:
		if id==Picker.CANCEL:choosing=false
		elif id>=Picker.GROUP:
			picker.select_group(id-Picker.GROUP)
			option=Picker.CARD+picker.pair[0]
		elif id-Picker.CARD in picker.pair:
			var hero=book.LEADERS[id-Picker.CARD]
			if book.leader==hero or book.switch_to(hero,book.sets[hero].active if book.sets.has(hero) else 0):
				choosing=false
		g.terminal.reset_pointer()
		return
	if id==BACK:
		menu.back(g)
		return
	if id in MODES:
		if id==SOLO:
			switch_mode(g,"")
			select_level(g,level)
		else:switch_mode(g,"lan" if id==HOST else "join")
		return
	if id==CANCEL:
		switch_mode(g,net.mode)
		return
	if net.mode!="":
		if net.stage!="prepare":
			if id==START:net.approve()
			return
		if id==START:
			if address:net.address=address.text.strip_edges()
			close_address()
			net.connect_table()
			g.terminal.reset_pointer()
			return
		if id==ADDRESS and address:
			address.grab_focus()
			return
		if id>=ROOM and id-ROOM<rooms.size():
			net.address=rooms[id-ROOM]
			address.text=net.address
			address.release_focus()
			focus=START
			return
		if address:net.address=address.text
	match id:
		CHANGE:
			close_address()
			choosing=true
			option=picker.open(book.leader)
			g.terminal.reset_pointer()
		EDIT:
			g.sound("step")
			menu.edit_deck(g)
		START:
			g.sound("step")
			menu.battle.open(g)
		_:
			if id>=RANK and id<RANK+AI.LEVELS.size():select_level(g,id-RANK)

func key(g,code,dx,dy):
	if choosing:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_SPACE]:activate(g,option)
		else:option=picker.navigate(option,code,dx,dy)
		return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_SPACE]:
		activate(g,START if focus>=RANK else focus)
		return
	if net.mode!="" and code!=KEY_TAB and not dy and not dx:return
	if net.mode=="" and code>=KEY_1 and code<=KEY_4:
		select_level(g,code-KEY_1)
		return
	if dx and net.mode=="":
		select_level(g,level+dx)
		return
	if code!=KEY_TAB and not dy and not dx:return
	var order=[BACK,SOLO,HOST,JOIN,RANK+level,CHANGE,EDIT,START]
	if net.mode!="":
		order=[BACK,SOLO,HOST,JOIN]
		if net.stage=="prepare":
			if net.mode=="join":order.append(ADDRESS)
			order.append_array([CHANGE,EDIT,START])
		else:
			order.append(CANCEL)
			if net.stage=="approve":order.append(START)
	var step=1 if code==KEY_TAB else (dy if dy else dx)
	focus=order[posmod(order.find(focus)+step,order.size())]
	g.sound("step")

func draw(g,menu):
	Art.draw(g,menu,self)
	if choosing:
		g.rect(0,0,1280,720,Color(Color.BLACK,.82))
		picker.draw(g,menu.builder.book,menu.highlight(g,option))
		if menu.builder.book.error!="":g.mid(menu.builder.book.error,640,710,16,Color.WHITE)
