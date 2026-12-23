extends RefCounted
## Same live mixer and preference file as the lobby, without a state transition.
const Settings=preload("res://scripts/settings_view.gd")
const Screen=preload("res://scripts/crossline/screen.gd")
const Art=preload("res://scripts/joint/art.gd")
const PANEL=Rect2(323,139,634,442)
const X_BOX=Rect2(878,155,56,50)
const SLIDER=70
const MOTION=73
const CLOSE=74
const OUTSIDE=75
const FIRST=549
const LENGTH=290
const WHITE=Color.WHITE
const DIM=Color("b5b5b5")
var visible=false
var focus=SLIDER

static func row(i):
	return Rect2(350,231+68*i,580,58)

func open(g):
	visible=true
	focus=SLIDER
	g.terminal.reset_pointer()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func close(g):
	g.finish_drag()
	visible=false
	g.terminal.reset_pointer()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func hit(p):
	if not PANEL.has_point(p):return OUTSIDE
	if X_BOX.has_point(p):return CLOSE
	for i in 4:
		if row(i).has_point(p):return SLIDER+i
	return -1

func begin_drag(g,p):
	var id=hit(p)
	if id<SLIDER or id>=MOTION or p.x<FIRST-20 or p.x>FIRST+LENGTH+20:return
	focus=id
	g.dragging=Settings.VOLUMES[id-SLIDER]
	slide(g,p)

func slide(g,p):
	if g.dragging not in Settings.VOLUMES:return
	var value=roundf(clampf((p.x-FIRST)/LENGTH,0,1)*100.0)/10.0
	if g.volume(g.dragging)!=value:g.adjust(g.dragging,0,value)

func activate(g,id):
	if id in [CLOSE,OUTSIDE]:
		close(g)
	elif id==MOTION:
		focus=id
		g.adjust(Settings.MOTION)
	elif id>=SLIDER and id<MOTION:focus=id

func key(g,code,dx,dy):
	if code==KEY_ESCAPE:
		close(g)
		return
	if g.dragging>=0:return
	if code==KEY_TAB or dy:
		focus=SLIDER+posmod(focus-SLIDER+(dy if dy else 1),5)
		g.sound("step")
	elif dx and focus<MOTION:g.adjust(Settings.VOLUMES[focus-SLIDER],dx*.5)
	elif dx and focus==MOTION:
		if g.smooth_camera!=(dx>0):g.adjust(Settings.MOTION)
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_J]:
		if focus<MOTION:focus+=1
		else:activate(g,focus)

func draw(g):
	g.draw_rect(Screen.viewport(g),Color(Color.BLACK,.79))
	g.draw_rect(PANEL,Color("101010"))
	g.draw_rect(PANEL,Color("515151"),false,1)
	Art.corners(g,PANEL,WHITE,16,2)
	var hot=g.terminal.hover
	if g.terminal.crossline.keyboard_focus or g.dragging>=0:hot=focus
	g.label("设置",361,193,27,WHITE,true)
	g.label("SETTINGS",441,191,14,DIM)
	g.rect(358,216,564,1,Color("424242"))
	if hot==CLOSE:g.draw_rect(X_BOX,WHITE)
	var cross=X_BOX.get_center()
	for side in [-1,1]:
		var d=Vector2(9,side*9)
		g.draw_line(cross-d,cross+d,Color.BLACK if hot==CLOSE else WHITE,2,true)
	for i in 4:
		var box=row(i)
		var y=box.get_center().y
		var lit=hot==SLIDER+i
		if lit:
			g.draw_rect(box,Color("242424"))
			g.rect(box.position.x,y-13,3,26,WHITE)
		var kind=Settings.VOLUMES[i] if i<3 else Settings.MOTION
		Settings.icon(g,kind,Vector2(384,y),WHITE if lit else DIM)
		g.label(["主音量","音乐音量","音效音量","动态画面"][i],414,y+7,19,WHITE,true)
		if i==3:
			var on=g.smooth_camera
			var toggle=Rect2(779,y-12,60,24)
			g.draw_rect(toggle,WHITE if on else DIM,false,1.4)
			g.rect(812 if on else 782,y-9,24,18,WHITE if on else DIM)
			g.label("开启" if on else "关闭",852,y+6,17,WHITE,true,60,HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		var fraction=g.volume(kind)/10.0
		var end=FIRST+LENGTH*fraction
		g.rect(FIRST,y-2,LENGTH,4,Color("545454"))
		g.rect(FIRST,y-2,LENGTH*fraction,4,WHITE)
		for j in 11:g.rect(FIRST+LENGTH*.1*j,y-4,1,8,Color(WHITE,.44))
		g.rect(end-4,y-11,8,22,WHITE)
		if lit:g.draw_rect(Rect2(end-8,y-15,16,30),Color(WHITE,.6),false,1)
		g.label("%d%%"%roundi(fraction*100),848,y+6,17,WHITE,true,64,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(358,514,564,1,Color("424242"))
	var hint="点按空白处关闭" if g.touch.enabled else "↑ ↓ 选择     ← → 调节     Esc 关闭"
	if g.pref_error:hint="偏好设置未能保存"
	elif g.silent_web:hint="当前浏览器未启用音频"
	elif g.muted:hint="全局静音已打开" if g.touch.enabled else "全局静音已打开    M 取消静音"
	g.label(hint,362,555,16,DIM)
