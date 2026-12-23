extends RefCounted

const View=preload("res://scripts/cc_view.gd")
const Smoke=preload("res://scripts/cc_sky.gd")
const Clip=preload("res://scripts/cc_clip.gd")
const NONE=-1
const BACK=-2
const HOME=-3
const PANEL=-4
const PREV=-5
const NEXT=-6
const CLEAR=-7
const START=-8
const LIST=-9
const NORMAL=-10
const CONTRACT=-11
const RETRY=-12
const PICK=-13
const DIFFICULTY=-14
const PRACTICE=-15
const JOINT=-16
const MEDALS=-17
const CROSSLINE=-18
const TROPHY_BOX=Rect2(156,432,224,58)
const MODES=[NORMAL,CONTRACT,JOINT,CROSSLINE,PRACTICE]
const MODE_NAMES=["陷阵协议","危机合约","联合行动","纵横策略","训练场"]
var crossline=preload("res://scripts/crossline/menu.gd").new()
var levels=preload("res://scripts/difficulty_view.gd").new()
const RETURN=Rect2(38,24,78,48)
const HOUSE=Rect2(118,24,156,48)
const MAIN=Rect2(94,116,1092,418)
const DEPLOY=Rect2(904,425,236,70)
const CARD=Rect2(113,241,1054,274)
const FEATURE=Rect2(384,128,845,368)
const REGULAR=Rect2(237,606,146,92)
const SEASON=Rect2(402,606,146,92)
const JOINT_TAB=Rect2(567,606,146,92)
const CROSSLINE_TAB=Rect2(732,606,146,92)
const RANGE_TAB=Rect2(897,606,146,92)
const TABS=[REGULAR,SEASON,JOINT_TAB,CROSSLINE_TAB,RANGE_TAB]
const CLEAR_BOX=Rect2(1124,112,91,39)
const SUMMARY=Rect2(848,190,384,394)
const ITEMS=Rect2(866,204,340,363)
const TREE=Rect2(40,110,774,420)
const TRACK=Rect2(1210,204,8,363)
const ACTION=Rect2(848,604,384,86)
const PREVIOUS=Rect2(50,617,58,65)
const FOLLOWING=Rect2(362,617,58,65)
const AGAIN=Rect2(654,544,278,67)
const REVIEW=Rect2(347,544,278,67)
const ROW=91
const BADGES=[Vector2(150,232),Vector2(229,278),Vector2(150,324),Vector2(229,370),Vector2(150,416),Vector2(229,462)]
var sky=Smoke.new()
var mode=0
var hover=NONE
var focus=PANEL
var node=0
var scroll=0.0
var pan=0.0
var nodes=Clip.new()
var rows=Clip.new()
var motion_time=0.0
var age=0.0
var drag_id=-99
var pressed=NONE
var origin=Vector2.ZERO
var base=0.0
var dragging_bar=false
var dragging_tree=false
var moved=false

func attach(g):
	nodes.attach(g,TREE,View.nodes)
	rows.attach(g,ITEMS,View.rows)

func handles(state):
	return state in ["terminal","cc_theme","cc_tree","cc_result","crossline"]

func building(g):
	return g.state=="crossline" and (crossline.page=="deck_editor" or (crossline.page=="codex" and crossline.codex.gallery))

func changed(g):
	if g.state!="cc_tree":
		nodes.hide()
		rows.hide()
	if g.state!="cc_result":return
	reset_pointer()
	focus=PANEL
	age=0.0 if g.smooth_camera else 1.0

func reset_pointer():
	if crossline.page=="duel":crossline.battle.reset_input()
	hover=NONE
	drag_id=-99
	pressed=NONE
	dragging_bar=false
	dragging_tree=false
	moved=false

func open(g):
	mode=0
	scroll=0
	pan=0
	node=0
	show_page(g,"terminal")

func tick(g,dt):
	if g.state=="crossline":
		crossline.tick(g,dt)
		return
	if g.smooth_camera:
		motion_time+=dt
		age+=dt
	else:age=1.0

func show_page(g,page):
	levels.visible=false
	if page in ["cc_theme","cc_tree"] and not g.cc.opened:page="terminal"
	age=0.0 if g.smooth_camera else 1.0
	g.transition(page)
	focus=PANEL
	if page=="cc_tree":
		node=clampi(node,0,maxi(0,g.cc.terms.size()-1))
		focus=node if not g.cc.terms.is_empty() else START
		scroll=clampf(scroll,0,limit(g))
		pan=clampf(pan,0,pan_limit(g))
		if focus>=0:reveal(g)
	elif page=="cc_result":focus=PANEL
	elif page=="title":g.menu_item=0

func back(g):
	if g.state=="crossline":
		crossline.back(g)
		return
	if levels.visible:
		levels.pick(g,levels.CANCEL)
		return
	g.sound("step")
	if g.replace_prompt:
		g.replace_prompt=false
		reset_pointer()
		return
	match g.state:
		"terminal":
			g.motion.reset()
			g.touch.reset()
			g.transition("deck")
		"cc_theme":show_page(g,"terminal")
		"cc_tree":show_page(g,"cc_theme")
		"cc_result":show_page(g,"cc_tree")

const ROW_STEP=60
const NODE_SIZE=Vector2(110,46)

func position_of(g,i):
	var row=g.cc.group_of[i]
	var col=i-g.cc.starts[row]
	return Vector2(269+129*col,TREE.position.y+ROW_STEP*(row+0.5)-pan)

func pan_limit(g):
	return maxf(0,g.cc.groups.size()*ROW_STEP-TREE.size.y)

func reveal(g):
	var y=position_of(g,node).y
	var half=ROW_STEP*0.5
	pan=clampf(pan+y-clampf(y,TREE.position.y+half,TREE.end.y-half),0,pan_limit(g))

func row_height(g,i):
	var h=g.font.get_multiline_string_size(g.cc.terms[i][2],HORIZONTAL_ALIGNMENT_LEFT,320,15).y
	return maxf(ROW,h+65)

func limit(g):
	var height=0
	for i in g.cc.selected:height+=row_height(g,i)
	return maxf(0,height-ITEMS.size.y)

func thumb(g):
	var h=maxf(40,TRACK.size.y*ITEMS.size.y/(ITEMS.size.y+limit(g)))
	return Rect2(TRACK.position+Vector2.DOWN*scroll*(TRACK.size.y-h)/maxf(1,limit(g)),Vector2(8,h))

func hit(g,p):
	if g.state=="crossline":return crossline.hit(p)
	if levels.visible:return levels.hit(p)
	if g.replace_prompt:
		if g.Touch.CANCEL.has_point(p):return BACK
		if g.Touch.CONFIRM.has_point(p):return START
		return NONE
	if RETURN.has_point(p):return BACK
	if HOUSE.has_point(p):return HOME
	match g.state:
		"terminal":
			if mode==0 and levels.PICK.has_point(p):return DIFFICULTY
			for i in TABS.size():
				if TABS[i].has_point(p):return MODES[i]
			if mode==2 and TROPHY_BOX.has_point(p):return MEDALS
			if MODES[mode] in [JOINT,CROSSLINE] and MAIN.has_point(p):return PANEL
			if mode!=1 and DEPLOY.has_point(p) and Geometry2D.is_point_in_polygon(p,g.plate_points(DEPLOY)):return PANEL
			if mode==1 and g.cc.opened and CARD.has_point(p):return PANEL
		"cc_theme":
			if FEATURE.has_point(p):return PANEL
			for i in BADGES.size():
				var v=(p-BADGES[i]).abs()
				if v.x<=47 and v.y<42 and v.x*0.866+v.y*0.5<=42:return i
		"cc_tree":
			if PREVIOUS.has_point(p):return PREV
			if FOLLOWING.has_point(p):return NEXT
			if CLEAR_BOX.has_point(p) and not g.cc.selected.is_empty():return CLEAR
			if ACTION.has_point(p):return START
			if SUMMARY.has_point(p):return LIST
			if not TREE.has_point(p):return NONE
			for i in g.cc.terms.size():
				if Rect2(position_of(g,i)-NODE_SIZE/2,NODE_SIZE).grow(3).has_point(p):return i
		"cc_result":
			if REVIEW.has_point(p):return PANEL
			if AGAIN.has_point(p):return RETRY
	return NONE

func activate(g,id):
	if g.state=="crossline":
		crossline.activate(g,id)
		return
	if levels.visible:
		levels.pick(g,id)
		return
	if id==NONE or id==LIST:return
	if id==BACK:
		back(g)
		return
	g.sound("step")
	if g.replace_prompt:
		if id==START:g.begin_deployment()
		return
	if id==HOME:
		show_page(g,"title")
		return
	match g.state:
		"terminal":
			if id==DIFFICULTY and mode==0:
				reset_pointer()
				levels.open(g.difficulty)
			elif id in MODES:
				if id==CROSSLINE and MODES[mode]==CROSSLINE:
					crossline.enter(g)
					return
				mode=MODES.find(id)
				show_page(g,"terminal")
			elif id==MEDALS and mode==2:g.joint.enter(true)
			elif id==PANEL:
				match MODES[mode]:
					NORMAL:g.request_deployment()
					JOINT:g.joint.enter()
					CROSSLINE:crossline.enter(g)
					PRACTICE:
						g.transition("play")
						g.start_run(g.selected,false,true)
					CONTRACT:
						if g.cc.opened:show_page(g,"cc_theme")
		"cc_theme":
			if id==PANEL:show_page(g,"cc_tree")
			elif id>=0:focus=id
		"cc_tree":
			if id>=0:
				node=id
				focus=id
				g.cc.toggle(id)
				scroll=minf(scroll,limit(g))
			elif id==CLEAR:
				g.cc.selected.clear()
				scroll=0
				focus=node if not g.cc.terms.is_empty() else START
				if focus>=0:reveal(g)
			elif id in [PREV,NEXT]:
				g.selected=posmod(g.selected+(1 if id==NEXT else -1),g.D.HEROES.size())
				focus=PICK
			elif id==START and g.cc.opened:
				g.transition("play")
				g.start_run(g.selected,true)
		"cc_result":
			if id==RETRY and g.cc.opened:
				g.transition("play")
				g.start_run(g.selected,true)
			else:show_page(g,"cc_tree")

func move_node(cc,dx,dy):
	var row=cc.group_of[node]
	var first=cc.starts[row]
	if dy>0 and row==cc.groups.size()-1:
		focus=PICK
		return
	if dx>0 and node==cc.group_end(row)-1:
		focus=LIST
		return
	if (dx<0 and node==first) or (dy<0 and row==0):return
	var col=node-first+dx
	node=mini(cc.starts[row+dy]+col,cc.group_end(row+dy)-1)
	focus=node

func keyboard(g,key):
	if g.state=="crossline" and crossline.page=="codex" and key==KEY_V:
		var catalog=crossline.codex
		if catalog.modal=="" and hover>=catalog.ADD:catalog.focus=hover
	hover=NONE
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	var dx=int(key in [KEY_D,KEY_RIGHT])-int(key in [KEY_A,KEY_LEFT])
	var dy=int(key in [KEY_S,KEY_DOWN])-int(key in [KEY_W,KEY_UP])
	if g.state=="crossline":
		crossline.key(g,key,dx,dy)
		return
	if levels.visible:
		levels.key(g,key,dx,dy)
		return
	if key==KEY_ESCAPE:
		back(g)
		return
	if g.replace_prompt:
		if key in [KEY_ENTER,KEY_KP_ENTER]:activate(g,START)
		return
	if key==KEY_HOME:
		show_page(g,"title")
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_SPACE]:
		activate(g,START if focus==PICK else focus)
		return
	match g.state:
		"terminal":
			if mode==0 and key==KEY_R:activate(g,DIFFICULTY)
			elif dx or dy:activate(g,MODES[posmod(mode+dx+dy,MODES.size())])
		"cc_theme":
			if dx:focus=PANEL if dx>0 else 0
			elif dy:focus=posmod((focus if focus>=0 else (-1 if dy>0 else 0))+dy,BADGES.size())
		"cc_result":
			if dx or dy:focus=PANEL if focus==RETRY else RETRY
		"cc_tree":
			if key in [KEY_Q,KEY_E]:
				activate(g,PREV if key==KEY_Q else NEXT)
				return
			if key in [KEY_PAGEUP,KEY_PAGEDOWN]:
				scroll=clampf(scroll+(1 if key==KEY_PAGEDOWN else -1)*ROW*3,0,limit(g))
				return
			if key==KEY_TAB:
				var order=[node,LIST,CLEAR,PICK,START] if not g.cc.terms.is_empty() else [PICK,START]
				focus=order[(order.find(focus)+1)%order.size()]
				if focus>=0:reveal(g)
				return
			if not (dx or dy):return
			if dx and g.cc.terms.is_empty():
				activate(g,PREV if dx<0 else NEXT)
			elif focus==PICK:
				if dx:activate(g,PREV if dx<0 else NEXT)
				elif dy:focus=node if dy<0 and not g.cc.terms.is_empty() else START
			elif focus==START:
				focus=PICK if dx or g.cc.terms.is_empty() else (LIST if dy<0 else node)
			elif focus==LIST:
				if dx:focus=node if dx<0 else START
				elif dy<0 and scroll<=0:focus=CLEAR
				elif dy>0 and scroll>=limit(g):focus=START
				else:scroll=clampf(scroll+dy*ROW,0,limit(g))
			elif focus==CLEAR:
				focus=node if dx<0 else LIST
			else:move_node(g.cc,dx,dy)
			if focus>=0:reveal(g)

func down(g,p,index):
	if drag_id!=-99:return
	if building(g):
		var builder=crossline.library()
		if index>=0 and builder.focus_field(p):return
		if index<0 and builder.searching() and builder.hit(p)!=builder.SEARCH:
			builder.search.release_focus()
	drag_id=index
	origin=p
	pressed=hit(g,p)
	moved=false
	if g.state=="crossline" and crossline.settings.visible:
		crossline.settings.begin_drag(g,p)
		return
	if building(g):
		crossline.library().begin_drag(p)
		return
	dragging_tree=g.state=="cc_tree" and TREE.has_point(p) and pan_limit(g)>0
	dragging_bar=pressed==LIST and TRACK.grow(10).has_point(p) and limit(g)>0
	if dragging_bar and not thumb(g).grow(6).has_point(p):
		var span=TRACK.size.y-thumb(g).size.y
		scroll=clampf((p.y-TRACK.position.y-thumb(g).size.y*0.5)*limit(g)/span,0,limit(g))
	base=pan if dragging_tree else scroll

func motion(g,p,index):
	hover=NONE if g.state=="crossline" and index>=0 else hit(g,p)
	if levels.visible:levels.hovered=hover
	if index==-1:Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover!=NONE else Input.CURSOR_ARROW)
	if index!=drag_id:return
	moved=moved or p.distance_to(origin)>10
	if g.state=="crossline" and crossline.settings.visible:
		crossline.settings.slide(g,p)
		return
	if building(g):
		if moved:
			crossline.library().drag_by(p-origin)
			hover=NONE
		return
	if dragging_tree and moved:
		pan=clampf(base+origin.y-p.y,0,pan_limit(g))
		hover=NONE
	elif pressed==LIST:
		var factor=limit(g)/maxf(1,TRACK.size.y-thumb(g).size.y) if dragging_bar else -1.0
		scroll=clampf(base+(p.y-origin.y)*factor,0,limit(g))

func up(g,p,index,cancelled):
	if index!=drag_id:return
	var id=pressed
	drag_id=-99
	pressed=NONE
	if g.state=="crossline" and crossline.settings.visible and g.dragging>=0:
		if not cancelled:crossline.settings.slide(g,p)
		g.finish_drag()
		return
	if not cancelled and not moved and id==hit(g,p):activate(g,id)

func handle(g,event):
	if g.state=="crossline" and (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		crossline.keyboard_focus=false
		if event is InputEventScreenTouch or event is InputEventScreenDrag:hover=NONE
	if g.state=="crossline" and crossline.page=="setup" and event is InputEventKey and crossline.setup.typing():
		if event.keycode==KEY_ESCAPE and event.pressed:
			g.get_viewport().set_input_as_handled()
			crossline.setup.address.release_focus()
		return
	if g.state=="crossline" and crossline.page=="duel":
		crossline.battle.handle(g,event)
		return
	if building(g):
		var builder=crossline.library()
		if event is InputEventKey and builder.typing():
			# Native LineEdit receives normal keystrokes, IME commits and Enter.
			if event.keycode==KEY_ESCAPE and event.pressed and not event.echo:
				g.get_viewport().set_input_as_handled()
				back(g)
			return
		# Do not let the Enter that selects a slot also submit its newly focused editor.
		if event is InputEventKey:g.get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
			if builder.modal=="name" and builder.FIELD.has_point(event.position):return
			if builder.modal=="" and builder.search_area.has_point(event.position):return
		if event is InputEventKey and event.ctrl_pressed and event.keycode==KEY_F and builder.modal=="":
			if event.pressed and not event.echo:builder.focus_search()
			return
		if event is InputEventKey and event.ctrl_pressed and event.keycode==KEY_S and builder.modal=="":
			if crossline.page=="deck_editor" and event.pressed and not event.echo:builder.activate(g,builder.SAVE)
			return
	if event is InputEventKey:
		if event.pressed and not event.echo:keyboard(g,event.keycode)
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:down(g,event.position,event.index)
		else:up(g,event.position,event.index,event.canceled)
	elif event is InputEventScreenDrag:motion(g,event.position,event.index)
	elif event is InputEventMouse and event.device!=InputEvent.DEVICE_ID_EMULATION:
		var p=event.position
		if event is InputEventMouseMotion:motion(g,p,-1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:down(g,p,-1)
			else:up(g,p,-1,event.canceled)
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:back(g)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if building(g):
				crossline.library().wheel(p,step)
				hover=hit(g,p)
			elif levels.visible:levels.key(g,0,step,0)
			elif g.state=="cc_tree" and SUMMARY.has_point(p):scroll=clampf(scroll+step*ROW*0.75,0,limit(g))
			elif g.state=="cc_tree" and TREE.has_point(p):
				pan=clampf(pan+step*ROW_STEP,0,pan_limit(g))
				hover=hit(g,p)
			elif g.state in ["terminal","cc_theme","crossline"]:keyboard(g,KEY_DOWN if step>0 else KEY_UP)

func draw(g):
	if g.state=="crossline":
		crossline.draw(g)
		return
	if g.state=="cc_tree":
		nodes.visible=not g.cc.terms.is_empty()
		rows.visible=not g.cc.selected.is_empty()
		if nodes.visible:nodes.queue_redraw()
		if rows.visible:rows.queue_redraw()
	View.draw(g,self)
	if levels.visible:levels.draw(g)
