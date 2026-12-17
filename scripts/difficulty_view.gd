extends RefCounted

const PICK=Rect2(904,338,236,72)
const CLOSE=Rect2(1040,126,60,54)
const APPLY=Rect2(752,514,316,58)
const NORMAL=Rect2(214,224,410,59)
const GOLD=Color("ffbf60")
const INK=Color("0d1522")
const WHITE=Color("fafafa")
const MUTED=Color("a3b1c2")
const EDGE=Color("3b4959")
const CANCEL=19
const CONFIRM=20
var pending=0
var visible=false
var hovered=-1

func cell(i):
	if i==0:return NORMAL
	return Rect2(214+(i-1)%6*70,301+floori((i-1)/6.0)*68,60,56)

func open(d):
	visible=true
	hovered=-1
	pending=d.choice

func hit(p):
	if CLOSE.has_point(p) or not Rect2(178,119,924,484).has_point(p):return CANCEL
	if APPLY.has_point(p):return CONFIRM
	for i in 19:
		if cell(i).has_point(p):return i
	return -1

func pick(g,id):
	if id==-1:return
	if id==CONFIRM:
		if pending>g.difficulty.highest:return
		g.difficulty.choice=pending
	elif id!=CANCEL:
		pending=id
		g.sound("step")
		return
	visible=false
	g.terminal.reset_pointer()
	g.sound("step")

func key(g,code,dx,dy):
	hovered=-1
	if code==KEY_ESCAPE:pick(g,CANCEL)
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_SPACE]:pick(g,CONFIRM)
	elif dx or dy:
		var dest=pending+dx+dy*6
		if pending==0 and dy>0:dest=1
		if dy>0 and pending>12:dest=pending
		pending=clampi(dest,0,18)
		g.sound("step")

static func lock(g,p,c):
	g.draw_arc(p+Vector2.UP*2,5,PI,TAU,12,c,2,true)
	g.rect(p.x-6,p.y-2,12,10,c)
	g.rect(p.x-1,p.y+1,2,4,INK)

func button(g,hot):
	var d=g.difficulty
	var p=PICK.position
	var col=GOLD if hot or d.choice>0 else WHITE
	g.plate(PICK,Color("0b1320",0.94),11)
	g.rect(p.x,p.y,215,2,col)
	g.rect(p.x+1,p.y+9,3,45,col)
	var title="普通难度" if d.choice==0 else "难度  %02d"%d.choice
	g.label(title,926,373,22,col,true)
	var sub="通关解锁难度 1" if d.highest==0 else "已解锁  %02d / 18"%d.highest
	g.label(sub,927,396,14,MUTED,true)
	if d.highest==0:lock(g,Vector2(1102,375),col)
	else:
		for j in 3:
			g.rect(1087+j*8,385-6*(j+1),5,6*(j+1),col if d.choice>6*j else EDGE)
	if not g.touch.enabled:g.label("R",1053,379,14,MUTED,true)

func draw(g):
	var d=g.difficulty
	g.draw_rect(g.SCREEN,Color("030812",0.81))
	g.plate(Rect2(178,119,924,484),EDGE,19)
	g.plate(Rect2(180,121,920,480),INK,18)
	g.rect(178,119,227,4,GOLD)
	g.label("选择难度",213,173,31,WHITE,true)
	g.label("ROGUELIKE    /    %02d"%d.highest,416,171,15,MUTED,true)
	g.rect(213,197,851,1,EDGE)
	g.rect(656,219,1,350,EDGE)
	var x=CLOSE.get_center()
	for s in [-1,1]:
		g.draw_line(x-Vector2(8,8*s),x+Vector2(8,8*s),GOLD if hovered==CANCEL else WHITE,2.5,true)
	for i in 19:
		var r=cell(i)
		var active=pending==i
		var locked=i>d.highest
		var color=INK if active else (MUTED if locked else WHITE)
		var fill=GOLD if active else (Color("334357") if hovered==i else Color("192534"))
		g.plate(r,fill,6)
		if i==0:
			g.label("普通难度",233,262,21,color,true)
			g.label("STANDARD",498,259,14,color,true)
		else:
			var p=r.get_center()
			g.mid("%02d"%i,p.x,p.y+7,20,color,true)
			if locked:g.rect(p.x-9,r.end.y-7,18,2,INK if active else EDGE)
			elif i in d.STEPS:g.diamond(r.position+Vector2(9,9),4,color if active else GOLD,true)
		if i==d.choice:
			var q=r.end-Vector2(10,11)
			g.draw_polyline(PackedVector2Array([q+Vector2(-6,0),q+Vector2(-3,3),q+Vector2(3,-4)]),color if active else GOLD,2,true)
	g.label("通关当前最高难度，解锁下一档。" if d.highest<18 else "已解锁全部 18 档难度。",214,536,18,WHITE,true)
	g.label("点击档位查看效果" if g.touch.enabled else "方向键选择     ENTER 确认     ESC 返回",214,568,15,MUTED)
	g.label("普通难度" if pending==0 else "难度  %02d"%pending,690,249,27,GOLD,true)
	if pending>d.highest:
		lock(g,Vector2(966,240),MUTED)
		g.label("未解锁",985,247,17,MUTED,true)
	g.label("敌人生命、防御、法术抗性",690,292,18,WHITE)
	g.label("+%d%%"%(pending*d.BONUS_PER_LEVEL),980,292,20,GOLD,true,83,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(690,310,373,1,EDGE)
	for i in d.STEPS.size():
		var y=342+34*i
		var on=pending>=d.STEPS[i]
		g.label("%02d"%d.STEPS[i],690,y,16,GOLD if on else MUTED,true)
		g.rect(729,y-13,2,14,GOLD if on else EDGE)
		g.label(d.RULES[i],749,y,17,WHITE if on else MUTED,on)
	var ok=pending<=d.highest
	g.plate(APPLY,(GOLD if hovered==CONFIRM else WHITE) if ok else EDGE,9)
	g.mid("确认难度" if ok else ("需先通关普通难度" if pending==1 else "需先通关难度 %02d"%(pending-1)),910,550,19,INK if ok else WHITE,true)
