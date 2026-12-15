extends RefCounted

const Layout=preload("res://scripts/touch_layout.gd")
const HUD=preload("res://scripts/touch_hud.gd")
const Settings=preload("res://scripts/settings_view.gd")
const NONE=-1
const MOUSE=-2
const SIZE=0
const ALPHA=1
const DRAG=11
const MINUS=3
const PLUS=4
const DIM=5
const BRIGHT=6
const FLIP=7
const RESET=8
const CANCEL=9
const SAVE=10
const TRACKS=[Rect2(235,10,154,72),Rect2(532,10,154,72)]
const BUTTONS={
	MINUS:Rect2(177,16,52,60),PLUS:Rect2(395,16,52,60),
	DIM:Rect2(474,16,52,60),BRIGHT:Rect2(692,16,52,60),
	FLIP:Rect2(769,16,123,60),RESET:Rect2(903,16,123,60),
	CANCEL:Rect2(1037,16,95,60),SAVE:Rect2(1143,16,116,60)
}
const TITLES=["左右互换","恢复默认","取消","保存"]
var draft=Layout.new()
var selected:=0
var pointer:=NONE
var action:=NONE
var hover:=NONE
var origin:=Vector2.ZERO
var offset:=Vector2.ZERO
var before:Dictionary={}
var hint:=""

func begin(controls):
	draft.set_targets(controls.reserved)
	draft.margin=controls.margin
	draft.pad=controls.pad
	draft.bounds=controls.bounds
	draft.restore(controls.snapshot())
	selected=0
	pointer=NONE
	action=NONE
	hover=NONE
	hint=""

func cancel_drag():
	if pointer!=NONE and not before.is_empty():draft.restore(before)
	pointer=NONE
	action=NONE
	before.clear()

func resize(view:Vector2):
	cancel_drag()
	draft.layout(view)

func hit(p:Vector2) -> int:
	for i in BUTTONS:
		if BUTTONS[i].has_point(p):return i
	for i in TRACKS.size():
		if TRACKS[i].has_point(p):return i
	for i in Layout.COUNT:
		if p.distance_to(draft.center_at(i))<=draft.hit_radius(i):return DRAG+i
	return NONE

func press(id:int,p:Vector2):
	if pointer!=NONE:return
	var slot=hit(p)
	if slot==NONE:return
	hint=""
	pointer=id
	origin=p
	before=draft.snapshot()
	action=slot
	if slot>=DRAG:
		action=DRAG
		selected=slot-DRAG
		offset=draft.center_at(selected)-p
	elif action in [SIZE,ALPHA]:drag(id,p)

func change(channel:int,value:int):
	if channel==ALPHA:
		draft.opacity[selected]=clampi(value,Layout.MIN_OPACITY,100)
		return
	var scale=clampi(value,Layout.MIN_SIZE,Layout.MAX_SIZE)
	if scale==draft.sizes[selected]:return
	draft.sizes[selected]=scale
	draft.reflow()

func drag(id:int,p:Vector2):
	if pointer!=id:return
	if action==DRAG:
		draft.points[selected]=draft.bounded(selected,p+offset)
	elif action in [SIZE,ALPHA]:
		var f=clampf((p.x-TRACKS[action].position.x-9)/(TRACKS[action].size.x-18),0,1)
		var low=Layout.MIN_SIZE if action==SIZE else Layout.MIN_OPACITY
		var high=Layout.MAX_SIZE if action==SIZE else 100
		change(action,5*roundi(lerpf(low,high,f)/5))

func release(g,id:int,p:Vector2,canceled=false):
	if pointer!=id:return
	if canceled:
		cancel_drag()
		return
	var kind=action
	drag(id,p)
	pointer=NONE
	action=NONE
	before.clear()
	if kind==DRAG:
		if origin.distance_to(p)>1:
			if draft.place(selected,p+offset):hint="已避开其他按键和互动区域"
		else:draft.reflow()
	elif kind>=MINUS and hit(p)==kind:
		trigger(g,kind)

func trigger(g,kind:int):
	match kind:
		MINUS,PLUS:change(SIZE,draft.sizes[selected]+(5 if kind==PLUS else -5))
		DIM,BRIGHT:change(ALPHA,draft.opacity[selected]+(5 if kind==BRIGHT else -5))
		FLIP:
			draft.mirror()
			hint="已左右互换，保存后生效"
		RESET:
			draft.restore({})
			hint="已恢复默认布局，保存后生效"
		CANCEL,SAVE:
			g.close_editor(kind==SAVE)
			return
	g.sound("step")

func handle(g,event:InputEvent):
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:press(event.index,event.position)
		else:release(g,event.index,event.position,event.canceled)
	elif event is InputEventScreenDrag:drag(event.index,event.position)
	elif event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return
	elif event is InputEventMouseMotion:
		if pointer==MOUSE:drag(MOUSE,event.position)
		hover=hit(event.position)
		Input.set_default_cursor_shape(Input.CURSOR_MOVE if action==DRAG else (Input.CURSOR_POINTING_HAND if hover!=NONE else Input.CURSOR_ARROW))
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:press(MOUSE,event.position)
			else:release(g,MOUSE,event.position)
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:g.close_editor(false)
	elif event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE:g.close_editor(false)
		elif pointer==NONE and not event.echo:
			match event.keycode:
				KEY_ENTER,KEY_KP_ENTER:trigger(g,SAVE)
				KEY_TAB:selected=posmod(selected+(-1 if event.shift_pressed else 1),Layout.COUNT)
				KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:trigger(g,PLUS)
				KEY_MINUS,KEY_KP_SUBTRACT:trigger(g,MINUS)
				KEY_R:trigger(g,RESET)
		if pointer==NONE and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var d=Vector2(int(event.keycode==KEY_RIGHT)-int(event.keycode==KEY_LEFT),int(event.keycode==KEY_DOWN)-int(event.keycode==KEY_UP))
			draft.place(selected,draft.center_at(selected)+d*(10 if event.shift_pressed else 2))

func toolbar(g):
	g.draw_rect(Rect2(-draft.margin.x,-draft.margin.y,1280+draft.margin.x*2,Layout.TOP+draft.margin.y),Color("0e1927"))
	g.rect(0,Layout.TOP-2,1280,2,Color("304859"))
	g.rect(0,Layout.TOP-2,162,2,g.ORANGE)
	g.label("触控布局",24,38,25,g.PAPER,true)
	var name="移动摇杆" if selected==Layout.MOVE else HUD.ACTION_LABELS[selected]
	g.diamond(Vector2(32,64),6,g.ORANGE,true)
	g.label(name,49,71,18,g.ORANGE,true)
	for i in 2:
		var box=TRACKS[i]
		var n=draft.sizes[selected] if i==SIZE else draft.opacity[selected]
		var t=inverse_lerp(Layout.MIN_SIZE,Layout.MAX_SIZE,n) if i==SIZE else inverse_lerp(Layout.MIN_OPACITY,100,n)
		var c=g.ORANGE if i==SIZE else g.CYAN
		g.label("大小" if i==SIZE else "不透明度",box.position.x+6,36,17,HUD.EDGE,true)
		g.label("%d%%"%n,box.end.x-68,36,18,c,true,62,HORIZONTAL_ALIGNMENT_RIGHT)
		Settings.slider(g,box.position.x+9,61,box.size.x-18,t,c,action==i)
	for i in BUTTONS:
		var box=BUTTONS[i]
		var active=action==i or hover==i
		g.plate(box,g.CYAN if i==SAVE else Color("395269" if active else "213448"),9)
		var p=box.get_center()
		if i<FLIP:
			g.rect(p.x-9,p.y-1,18,3,g.WHITE)
			if i in [PLUS,BRIGHT]:g.rect(p.x-1,p.y-9,3,18,g.WHITE)
		else:g.mid(TITLES[i-FLIP],p.x,p.y+7,20,g.BLACK if i==SAVE else g.PAPER,true)

func draw(g):
	var field=draft.bounds
	g.draw_rect(field,Color("09121d"))
	var theme=g.zone if g.settings_return=="pause" else 0
	g.draw_texture_rect_region(g.DISTRICTS,Rect2(44,70,1192,580),Rect2(724*(theme%2)+2,362*floori(theme/2.0)+2,720,358))
	g.draw_rect(field,Color("0c1929",0.66))
	for x in range(-floori(draft.margin.x/48)*48,1281+floori(draft.margin.x),48):
		g.rect(x,field.position.y,1,field.size.y,Color(g.CYAN,0.065))
	for y in range(96,ceili(field.end.y),48):
		g.rect(field.position.x,y,field.size.x,1,Color(g.CYAN,0.065))
	if action==DRAG:
		for target in draft.reserved:
			g.draw_circle(target,24,Color(g.ORANGE,0.16),true,-1,true)
			g.draw_circle(target,24,Color(g.ORANGE,0.5),false,1.5,true)
			g.diamond(target,5,g.ORANGE,false)
		var pt=draft.center_at(selected)
		g.rect(field.position.x,pt.y,field.size.x,1,Color(g.CYAN,0.42))
		g.rect(pt.x,field.position.y,1,field.size.y,Color(g.CYAN,0.42))
	else:
		var text=hint if hint!="" else "拖动按键或摇杆调整位置，点选后可调节大小和透明度"
		var box=Rect2(355,128,570,51)
		var clear=true
		for i in Layout.COUNT:
			if box.grow(draft.radius_at(i)+10).has_point(draft.center_at(i)):clear=false
		if clear:
			g.plate(box,Color(g.BLACK,0.91),9)
			g.mid(text,640,160,19,g.MINT if hint!="" else g.PAPER,true)
	for i in Layout.COUNT:
		if i!=selected:preview(g,i)
	preview(g,selected)
	var center=draft.center_at(selected)
	var r=draft.radius_at(selected)+10
	for side in 4:
		var a=side*PI/2
		g.draw_arc(center,r,a-0.46,a+0.46,16,g.ORANGE,3,true)
		g.diamond(center+Vector2.from_angle(a)*r,5,g.ORANGE,true)
	toolbar(g)

func preview(g,i:int):
	if i==Layout.MOVE:HUD.stick(g,draft)
	else:HUD.action(g,i,draft)
