extends RefCounted

const MUSIC=0
const EFFECTS=1
const MASTER=2
const FULL=3
const MOTION=4
const MUTE=5
const EDIT=6
const BACK=7
const VOLUMES=[MASTER,MUSIC,EFFECTS]
const ORDER=[MASTER,MUSIC,EFFECTS,FULL,MOTION,MUTE,EDIT,BACK]
const NAMES=["音乐音量","音效音量","总音量","全屏显示","镜头动效"]
const TRACK_LEFT=343.0
const TRACK_WIDTH=280.0
const BACK_BOX=Rect2(760,568,366,64)
const EDIT_BOX=Rect2(782,449,322,64)
const MUTE_BOX=Rect2(946,81,180,58)
const CARD=Rect2(760,172,366,362)
const INK=Color("0c1623")
const MUTED=Color("a4b6c9")

static func row(i:int) -> Rect2:
	return Rect2(154,[245,318,172,403,476][i],566,62)

static func hit(p:Vector2) -> int:
	if BACK_BOX.has_point(p):return BACK
	if CARD.has_point(p):return EDIT
	if MUTE_BOX.has_point(p):return MUTE
	for i in NAMES.size():
		if row(i).has_point(p) and (i not in VOLUMES or p.x>=TRACK_LEFT-23):return i
	return -1

static func volume_at(x:float) -> float:
	return roundi(clampf((x-TRACK_LEFT)/TRACK_WIDTH,0,1)*100.0)/10.0

static func icon(g,i:int,p:Vector2,c:Color):
	g.draw_set_transform(p,0)
	match i:
		MASTER,MUTE:
			g.draw_colored_polygon(PackedVector2Array([Vector2(-14,-5),Vector2(-8,-5),Vector2(-1,-11),Vector2(-1,11),Vector2(-8,5),Vector2(-14,5)]),c)
			if i==MUTE and g.muted:
				g.draw_line(Vector2(4,-5),Vector2(14,5),c,2.5,true)
				g.draw_line(Vector2(4,5),Vector2(14,-5),c,2.5,true)
			else:
				for r in [7,12]:g.draw_arc(Vector2.ZERO,r,-0.83,0.83,16,c,2.5,true)
		MUSIC:
			g.draw_polyline(PackedVector2Array([Vector2(-6,7),Vector2(-6,-8),Vector2(10,-12),Vector2(10,4)]),c,2.8,true)
			g.draw_line(Vector2(-6,-4),Vector2(10,-8),c,2,true)
			for center in [Vector2(-9,7),Vector2(7,4)]:g.draw_circle(center,4.6,c,true,-1,true)
		EFFECTS:
			for n in 5:
				var h=[4,9,14,7,3][n]
				g.rect(-13+6*n,-h,3,h*2,c)
		FULL:
			for x in [-1,1]:
				for y in [-1,1]:
					var a=Vector2(x*12,y*10)
					g.draw_polyline(PackedVector2Array([a-Vector2(x*8,0),a,a-Vector2(0,y*7)]),c,2.6)
		MOTION:
			g.draw_rect(Rect2(-13,-8,17,16),c,false,2.2)
			g.draw_polyline(PackedVector2Array([Vector2(4,-3),Vector2(13,-8),Vector2(13,8),Vector2(4,3)]),c,2.2,true)
	g.draw_set_transform(Vector2.ZERO)

static func slider(g,x:float,y:float,width:float,progress:float,c:Color,held=false):
	var end=x+progress*width
	g.rect(x,y-3,width,6,Color("405269"))
	g.rect(x,y-3,width*progress,6,c)
	for j in 11:
		g.rect(x+j*width/10-1,y-5,2,10,Color(g.WHITE,0.34))
	g.draw_circle(Vector2(end,y),17 if held else 13,Color(c,0.20),true,-1,true)
	g.draw_circle(Vector2(end,y),9,c,true,-1,true)
	g.draw_circle(Vector2(end,y),4,INK,true,-1,true)

static func miniature(g):
	var box=Rect2(787,279,312,143)
	var layout=g.touch
	g.plate(box,Color("0b1521"),10)
	for n in range(1,12):g.rect(box.position.x+n*26,box.position.y,1,143,Color(g.CYAN,0.06))
	for n in range(1,6):g.rect(box.position.x,box.position.y+n*24,312,1,Color(g.CYAN,0.06))
	for side in [-1,1]:
		var p=box.get_center()+Vector2(145*side,0)
		g.rect(p.x-2,p.y-12,4,24,Color(g.CYAN,0.48))
	for i in layout.COUNT:
		var uv=(layout.center_at(i)-layout.bounds.position)/layout.bounds.size
		var center=box.position+Vector2(12,9)+uv*Vector2(288,125)
		var r=layout.radius_at(i)*0.19
		var c=g.ORANGE if i==3 else (g.MINT if i==4 else g.CYAN)
		c.a=layout.opacity[i]/100.0
		g.draw_circle(center,r,Color(c,c.a*0.15),true,-1,true)
		g.draw_circle(center,r,c,false,1.6,true)
		if i==layout.MOVE:g.draw_circle(center,r*0.43,c,true,-1,true)
	g.diamond(box.get_center(),5,Color(g.CYAN,0.55),false)

static func draw(g):
	g.draw_texture_rect(g.SKY,g.SCREEN,false)
	g.draw_rect(g.SCREEN,Color(g.BLACK,0.74))
	g.plate(Rect2(112,54,1056,612),Color("24374b"),24)
	g.plate(Rect2(114,56,1052,608),Color("101b29"),23)
	g.rect(112,54,332,4,g.ORANGE)
	g.rect(154,153,972,1,Color(g.WHITE,0.16))
	g.menu_icon(2,Vector2(172,109),g.ORANGE)
	g.label("游戏设置",208,121,34,g.PAPER,true)
	g.label("S E T T I N G S",386,118,15,g.ORANGE,true)
	var mute_text="无音频输出" if g.silent_web else ("解除静音" if g.muted else "静音")
	var tone=g.GRAY if g.silent_web else (g.ORANGE if g.muted or g.option==MUTE else g.CYAN)
	g.plate(MUTE_BOX,Color(tone,0.18 if g.option==MUTE else 0.09),9)
	icon(g,MUTE,Vector2(985,110),tone)
	g.mid(mute_text,1062,117,18,tone,true)
	for i in NAMES.size():
		var box=row(i)
		var y=box.get_center().y
		var focus=g.option==i
		var c=g.ORANGE if focus else g.PAPER
		g.draw_rect(box,Color(c,0.105 if focus else 0.048))
		if focus:g.rect(box.position.x,box.position.y,4,box.size.y,c)
		icon(g,i,Vector2(184,y),c if focus else MUTED)
		g.label(NAMES[i],216,y+7,20,c,true)
		if i in VOLUMES:
			var value=g.volume(i)
			slider(g,TRACK_LEFT,y,TRACK_WIDTH,value/10.0,g.ORANGE if focus else g.CYAN,g.dragging==i)
			g.label("%d%%"%roundi(value*10),638,y+7,19,c,true,63,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			var on=g.fullscreen() if i==FULL else g.smooth_camera
			if i==FULL and OS.has_feature("mobile") and not OS.has_feature("web"):
				g.label("跟随系统",598,y+7,18,MUTED)
				continue
			g.label("开启" if on else "关闭",564,y+7,18,c,true)
			g.plate(Rect2(627,y-15,70,30),g.CYAN if on else Color("56667a"),5)
			g.rect(668 if on else 631,y-11,25,22,INK)
	g.plate(CARD,Color("1a3041") if g.option==EDIT else Color("162b3b"),14)
	g.rect(760,172,98,3,g.CYAN)
	g.label("触控布局",785,219,26,g.PAPER,true)
	g.label("调整摇杆和按键的位置、大小与透明度",785,254,17,MUTED)
	miniature(g)
	g.plate(EDIT_BOX,g.ORANGE if g.option==EDIT else g.CYAN,9)
	g.mid("自定义按键",934,489,22,INK,true)
	g.arrow(Vector2(1070,481),1,INK,9)
	var back=g.option==BACK
	g.plate(BACK_BOX,g.ORANGE if back else Color("30455a"),10)
	g.mid("返回暂停菜单" if g.settings_return=="pause" else "返回主菜单",943,608,21,INK if back else g.PAPER,true)
	var note="音量与显示设置自动保存"
	if g.pref_error:note="设置保存失败，请检查存储空间"
	elif g.settings_note!="":note=g.settings_note
	g.label(note,155,594,18,g.RED if g.pref_error else g.MINT,true)
	g.label("拖动滑块调节音量" if g.touch.enabled else "↑ ↓  选择      ← →  调整      ENTER  确认      ESC  返回",155,625,16,MUTED)
