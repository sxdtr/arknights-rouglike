extends Control

# The shell is drawn by the lobby. This Control is the stationary scissor
# rectangle. Every scrolling primitive, including shop icons, belongs to sheet.
const PANEL=Rect2(486,130,524,564)
const VIEW=Rect2(512,198,452,476)
const TRACK=Rect2(981,198,8,476)
const RETURN_BUTTON=Rect2(1032,610,220,84)
const LIST_Y=184
const ROW=73
const FROST=Color("bdeaff")
const MUTED=Color("a8bbcf")
const LINE=Color("354859")
const PANEL_INK=Color("07121ff5")
enum Drag { NONE, THUMB, CONTENT, BUTTON }

var g
var sheet=Control.new()
var counts={}
var scroll_y=0.0
var max_scroll=0.0
var hover_return=false
var hover_thumb=false
var drag=Drag.NONE
var anchor_y=0.0
var anchor_scroll=0.0

func _ready():
	g=get_parent()
	name="ResultViewport"
	position=VIEW.position
	size=VIEW.size
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.name="ResultContent"
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sheet)
	sheet.draw.connect(draw_content)
	g.state_changed.connect(sync_state)
	visible=false
	sync_state()

func sync_state():
	var active=g.state in ["win","lost"]
	if not active and not visible:return
	visible=active
	drag=Drag.NONE
	hover_return=false
	hover_thumb=false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	counts.clear()
	if active:
		for id in g.inventory:
			counts[id]=counts.get(id,0)+1
		g.position=g.touch.margin
		sheet.queue_redraw()
	sheet.size=Vector2(size.x,maxf(size.y,LIST_Y+ROW*counts.size()))
	max_scroll=sheet.size.y-size.y
	scroll_to(0.0)

func scroll_to(value):
	scroll_y=clampf(value,0.0,max_scroll)
	sheet.position=Vector2(0,-roundf(scroll_y))
	g.queue_redraw()

func thumb_rect() -> Rect2:
	if max_scroll<=0:return Rect2()
	var height=maxf(44.0,roundf(TRACK.size.y*size.y/sheet.size.y))
	var y=TRACK.position.y+(TRACK.size.y-height)*scroll_y/max_scroll
	return Rect2(TRACK.position.x-1,roundf(y),TRACK.size.x+2,height)

func update_pointer(p):
	hover_return=RETURN_BUTTON.has_point(p) and drag in [Drag.NONE,Drag.BUTTON]
	hover_thumb=max_scroll>0 and thumb_rect().grow(7).has_point(p)
	var cursor=Input.CURSOR_ARROW
	if drag==Drag.CONTENT:cursor=Input.CURSOR_DRAG
	elif drag==Drag.THUMB:cursor=Input.CURSOR_VSIZE
	elif hover_return or hover_thumb:cursor=Input.CURSOR_POINTING_HAND
	Input.set_default_cursor_shape(cursor)
	g.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and visible and is_node_ready():
		cancel_pointer()

func cancel_pointer():
	drag=Drag.NONE
	update_pointer(Vector2(-1,-1))

func press(p):
	anchor_y=p.y
	if RETURN_BUTTON.has_point(p):
		drag=Drag.BUTTON
	elif max_scroll>0:
		var thumb=thumb_rect()
		if thumb.grow(7).has_point(p):
			drag=Drag.THUMB
		elif TRACK.grow(8).has_point(p):
			scroll_to((p.y-TRACK.position.y-thumb.size.y/2)*max_scroll/(TRACK.size.y-thumb.size.y))
			drag=Drag.THUMB
		elif VIEW.has_point(p):
			drag=Drag.CONTENT
	anchor_scroll=scroll_y

# Return true only when the player has actually requested the operator screen.
func handle_input(event) -> bool:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ENTER,KEY_KP_ENTER:return not event.echo
			KEY_S,KEY_DOWN:scroll_to(scroll_y+ROW)
			KEY_W,KEY_UP:scroll_to(scroll_y-ROW)
			KEY_HOME:scroll_to(0)
			KEY_END:scroll_to(max_scroll)
	elif event is InputEventMouseMotion:
		var travel=event.position.y-anchor_y
		if drag==Drag.CONTENT:
			scroll_to(anchor_scroll-travel)
		elif drag==Drag.THUMB:
			scroll_to(anchor_scroll+travel*max_scroll/(TRACK.size.y-thumb_rect().size.y))
		update_pointer(event.position)
	elif event is InputEventMouseButton:
		var p=event.position
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				press(p)
			else:
				var activate=drag==Drag.BUTTON and RETURN_BUTTON.has_point(p)
				drag=Drag.NONE
				update_pointer(p)
				return activate
		elif event.pressed and PANEL.has_point(p) and drag==Drag.NONE:
			var step=ROW*(event.factor if event.factor>0 else 1.0)
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:scroll_to(scroll_y-step)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:scroll_to(scroll_y+step)
		update_pointer(p)
	return false

func elapsed_text() -> String:
	var seconds=floori(g.run_time)
	return "%02d:%02d"%[floori(seconds/60.0),seconds%60]

func draw_shell():
	# Leave the ship's bridge visible in the open space above the return key.
	g.draw_texture_rect(g.SKY,Rect2(-2,-202,1952,1098),false,Color("b7bfcb"))
	g.draw_rect(g.SCREEN,Color("071220",0.53))
	g.draw_texture_rect(g.shade,Rect2(0,390,1280,330),false,Color(1,1,1,0.85))
	g.draw_texture_rect(g.shade,Rect2(0,0,1280,-310),false,Color(1,1,1,0.80))
	draw_heading()
	draw_operator_card()
	draw_frame()
	var col=g.PAPER if hover_return else g.tint
	if hover_return and drag==Drag.BUTTON:col=col.darkened(0.19)
	g.plate(Rect2(RETURN_BUTTON.position+Vector2(0,5),RETURN_BUTTON.size),Color(g.BLACK,0.68),15)
	g.plate(RETURN_BUTTON,col,15)
	if g.touch.enabled:
		g.mid("返回选人界面",1142,660,22,g.BLACK,true)
	else:
		g.label("返回选人界面",1048,660,22,g.BLACK,true)
		g.outline(1189,639,51,26,Color(g.BLACK,0.67),1.5)
		g.mid("ENTER",1214,657,13,g.BLACK,true)

func draw_heading():
	var won=g.state=="win"
	var title="任务完成" if won else "任务失败"
	var accent=Color("ffca63") if won else Color("ff575c")
	g.glow(Vector2(640,65),218,Color("8ba7c3"),0.11)
	for side in [-1,1]:
		var from=Vector2(640+side*221,64)
		g.draw_line(from,from+Vector2(side*351,0),Color(g.PAPER,0.4),1)
		g.draw_line(from,from+Vector2(side*85,0),accent,3)
		for i in 3:
			var x=640+side*(171+i*15)
			g.draw_line(Vector2(x+side*12,51),Vector2(x,77),Color(accent,1.0-i*0.25),7,true)
		g.diamond(from+Vector2(side*362,0),4,accent,true)
	g.mid(title,642,89,66,Color("040914"),true)
	g.mid(title,640,85,66,accent if won else Color("eef6ff"),true)
	g.mid("M I S S I O N    C O M P L E T E" if won else "M I S S I O N    F A I L E D",640,111,13,accent,true)
	var d=g.difficulty
	if d.level>0:g.label("难度  %02d"%d.level,80,47,18,g.PAPER,true)
	if won and d.unlocked:
		g.mid("进度保存失败" if d.failed else "已解锁难度  %02d"%d.highest,1018,102,20,accent,true)

func draw_operator_card():
	var card=Rect2(30,130,386,552)
	var col=g.tint
	g.plate(card,Color(col,0.60),25)
	g.plate(card.grow(-1.5),Color("081320"),24)
	g.rect(30,130,330,4,col)
	g.glow(Vector2(223,374),244,col,0.28)
	for i in 12:
		g.rect(46,164+i*38,13 if i%3==0 else 5,2,Color(col,0.6))
		g.rect(393,164+i*38,7,1,Color(col,0.32))
	for i in 3:
		g.draw_line(Vector2(351+i*10,160),Vector2(357+i*10,149),Color(col,0.82),4)
	var id=g.hero[4]
	var src=g.ART[id]
	var size=src.size*minf(486.0/src.size.y,364.0/src.size.x)
	g.draw_texture_rect_region(g.portraits[id],Rect2(Vector2(223,381)-size/2,size),src)
	g.rect(50,626,346,1,Color(col,0.4))
	g.rect(50,626,53,3,col)
	g.label(g.hero[0],57,664,26,g.PAPER,true)
	var name_w=g.bold.get_string_size(g.hero[0],HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	g.label(g.hero[1],70+name_w,662,15,col,true)
	g.label(g.hero[2],305,662,18,g.PAPER,true,86,HORIZONTAL_ALIGNMENT_RIGHT)

func draw_frame():
	var a=PANEL.position
	var b=PANEL.end
	var border=PackedVector2Array([a+Vector2(48,0),Vector2(b.x,a.y),b,Vector2(a.x,b.y),a+Vector2(0,48),a+Vector2(48,0)])
	g.draw_colored_polygon(border,PANEL_INK)
	g.draw_polyline(border,Color("697e90"),1.5,true)
	g.draw_polyline(PackedVector2Array([a+Vector2(0,65),a+Vector2(0,48),a+Vector2(48,0),a+Vector2(163,0)]),g.tint,3,true)
	g.label("行动记录",543,172,24,g.PAPER,true)
	g.rect(512,185,476,1,LINE)
	g.rect(980,130,30,3,Color(g.tint,0.8))
	g.rect(1008,130,2,28,Color(g.tint,0.8))
	g.rect(486,692,26,2,Color(g.tint,0.8))
	if max_scroll<=0:return
	g.label("上下滑动查看" if g.touch.enabled else "滚轮    /    W  S    /    ↑  ↓   滚动",703,170,15,MUTED,false,285,HORIZONTAL_ALIGNMENT_RIGHT)
	g.draw_rect(TRACK,Color("293b4f"))
	var thumb=thumb_rect()
	g.draw_rect(thumb,g.PAPER if hover_thumb or drag==Drag.THUMB else g.tint)
	for dy in [-4,0,4]:
		g.rect(982,thumb.get_center().y+dy,6,1,Color(g.BLACK,0.70))

func text_line(text,x,y,px,color,strong=false,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	sheet.draw_string(g.bold if strong else g.font,Vector2(x,y),str(text),align,width,px,color)

func metric_icon(i,p,col):
	match i:
		0:
			sheet.draw_arc(p,7,0,TAU,24,col,1.8,true)
			for arm in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
				sheet.draw_line(p+arm*5,p+arm*10,col,1.8,true)
			sheet.draw_circle(p,1.5,col)
		1:
			sheet.draw_arc(p,8,0,TAU,24,col,1.8,true)
			sheet.draw_polyline(PackedVector2Array([p+Vector2(0,-5),p,p+Vector2(4,2)]),col,1.8,true)
		2:
			sheet.draw_polyline(PackedVector2Array([p+Vector2(-9,-3),p+Vector2(-5,-7),p+Vector2(5,-7),p+Vector2(9,-3),p+Vector2(0,8),p+Vector2(-9,-3),p+Vector2(9,-3)]),col,1.8,true)
			sheet.draw_line(p+Vector2(-3,-3),p+Vector2(0,6),col,1.5,true)
		3:
			sheet.draw_arc(p,8,0,TAU,24,col,1.8,true)
			sheet.draw_rect(Rect2(p-Vector2(2.5,2.5),Vector2(5,5)),col)

func draw_content():
	if not visible:return
	var width=VIEW.size.x
	sheet.draw_rect(Rect2(0,0,width,48),Color("182b3e"))
	sheet.draw_rect(Rect2(0,0,4,48),g.tint)
	text_line("第 %02d 层"%g.depth,19,31,20,g.tint,true)
	sheet.draw_line(Vector2(110,12),Vector2(110,36),LINE,2)
	text_line(g.D.THEMES[g.D.theme_index(g.depth)][0],130,31,20,g.PAPER,true)
	for j in 3:
		var x=width-44+j*10
		sheet.draw_line(Vector2(x,31),Vector2(x+7,17),Color(g.tint,0.21+0.23*j),4,true)
	var values=[g.kills,elapsed_text(),g.inventory.size(),g.coins]
	var labels=["击败敌人","行动用时","收藏品","持有金币"]
	var col_w=width/4.0
	for i in 4:
		var x=i*col_w
		var ink=g.GOLD if i==3 else g.PAPER
		metric_icon(i,Vector2(x+(29 if i==2 else 21),80),g.GOLD if i==3 else g.tint)
		text_line(labels[i],x+(46 if i==2 else 38),86,16,MUTED)
		text_line(values[i],x,123,28,ink,true,col_w,HORIZONTAL_ALIGNMENT_CENTER)
		if i:sheet.draw_line(Vector2(x,70),Vector2(x,124),LINE,1)
	sheet.draw_rect(Rect2(0,150,4,19),g.tint)
	text_line("本局收藏品",14,167,20,g.PAPER,true)
	sheet.draw_line(Vector2(129,160),Vector2(width-75,160),LINE,1)
	text_line("共 %d 种"%counts.size(),width-90,166,15,MUTED,false,90,HORIZONTAL_ALIGNMENT_RIGHT)
	if counts.is_empty():
		draw_empty()
		return
	var y=LIST_Y
	for id in counts:
		draw_item(id,y)
		y+=ROW

func draw_item(id,y):
	var item=g.D.ITEMS[id]
	var tier=g.D.item_tier(id)
	var color=g.D.TIER_COLORS[tier]
	var tier_label=g.D.TIER_NAMES[tier]
	var size_px=VIEW.size.x
	sheet.draw_rect(Rect2(0,y+2,size_px,ROW-5),Color(color,0.062))
	sheet.draw_rect(Rect2(0,y+2,3,ROW-5),Color(color,0.75))
	sheet.draw_rect(Rect2(12,y+10,52,52),Color(g.BLACK,0.84))
	g.shop_icon(id,Vector2(38,y+36),48,sheet)
	var name_px=19
	while name_px>13 and g.bold.get_string_size(str(item[0]),HORIZONTAL_ALIGNMENT_LEFT,-1,name_px).x>265:
		name_px-=1
	text_line(item[0],79,y+30,name_px,color,true)
	if counts[id]>1:
		var name_w=g.bold.get_string_size(str(item[0]),HORIZONTAL_ALIGNMENT_LEFT,-1,name_px).x
		text_line("×%d"%counts[id],88+name_w,y+30,16,g.PAPER,true)
	var desc_px=15
	while desc_px>11 and g.font.get_string_size(str(item[1]),HORIZONTAL_ALIGNMENT_LEFT,-1,desc_px).x>356:
		desc_px-=1
	text_line(item[1],79,y+55,desc_px,Color("cad8e8"))
	sheet.draw_rect(Rect2(size_px-62,y+14,50,23),Color(color,0.13))
	text_line(tier_label,size_px-62,y+31,14,color,true,50,HORIZONTAL_ALIGNMENT_CENTER)

func draw_empty():
	var p=Vector2(VIEW.size.x/2,302)
	var col=Color("668096")
	var edges=PackedVector2Array([Vector2(-30,-15),Vector2(0,-30),Vector2(30,-15),Vector2(30,16),Vector2(0,31),Vector2(-30,16),Vector2(-30,-15),Vector2(0,0),Vector2(30,-15)])
	for i in edges.size():edges[i]+=p
	sheet.draw_polyline(edges,col,2.5,true)
	sheet.draw_line(p,p+Vector2(0,31),col,2.5)
	sheet.draw_line(p+Vector2(-14,-23),p+Vector2(15,-8),col,2.5,true)
	text_line("本局未获得收藏品",0,381,20,MUTED,false,VIEW.size.x,HORIZONTAL_ALIGNMENT_CENTER)
