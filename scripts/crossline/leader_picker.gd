extends RefCounted
const Book=preload("res://scripts/crossline/decks.gd")
const Face=preload("res://scripts/crossline/card_face.gd")
const Art=preload("res://scripts/joint/art.gd")
const Chips=preload("res://scripts/crossline/card_filter.gd")
const GROUP=500
const CARD=310
const CANCEL=300
const CLOSE=Rect2(1062,53,108,42)
const WHITE=Color("fafafa")
const DIM=Color("bcbcbc")
const INK=Color("101010")
var chips=Chips.new()
var groups=[]
var pair=[]
var selected=0

func _init():
	for row in Book.Samples.PACK.leaders:
		if row.faction not in groups:groups.append(row.faction)
	for j in groups.size():chips.boxes[GROUP+j]=Rect2(109+j%7*153,111+j/7*50,144,42)

func open(id):
	select_group(groups.find(Book.Samples.HEROES[id].faction))
	return CARD+Book.LEADERS.find(id)

func select_group(index):
	selected=posmod(index,groups.size())
	pair.clear()
	for row in Book.Samples.PACK.leaders:
		if row.faction==groups[selected]:pair.append(Book.LEADERS.find(row.id))

func box(index):
	var j=pair.find(index)
	return Rect2(109+j*539,332,522,307) if j>=0 else Rect2()

func hit(p):
	if CLOSE.has_point(p):return CANCEL
	for index in pair:
		if box(index).has_point(p):return CARD+index
	return chips.hit(p)

func navigate(cur,code,dx,dy):
	if code in [KEY_PAGEUP,KEY_PAGEDOWN]:
		select_group(selected+(-1 if code==KEY_PAGEUP else 1))
		return CARD+pair[0]
	if code==KEY_TAB:
		var order=[GROUP+selected,CARD+pair[0],CARD+pair[1],CANCEL]
		return order[(order.find(cur)+1)%order.size()]
	if cur==CANCEL:return GROUP+selected
	if cur>=GROUP:
		var j=cur-GROUP
		if dy>0 and j+7>=groups.size():return CARD+pair[int(j%7>3)]
		if dy<0 and j<7:return CANCEL
		return GROUP+posmod(j+dx+7*dy,groups.size())
	if dy:return GROUP+selected if dy<0 else CANCEL
	if dx:return CARD+pair[int(cur==CARD+pair[0])]
	return cur

static func portrait(g,pool,id,rect):
	var row=Book.Samples.HEROES[id]
	if row.portrait_source=="main":
		Art.face(g,pool[id].art,rect)
		return
	var tex=Face.card_portrait(id)
	if tex!=null:
		var src=tex.get_size()
		var w=minf(src.x,src.y*rect.size.aspect())
		g.draw_texture_rect_region(tex,rect,Rect2((src.x-w)*.5,0,w,w/rect.size.aspect()))

func draw(g,book,hot):
	var panel=Rect2(74,31,1132,658)
	g.draw_rect(panel,INK)
	g.draw_rect(panel,Color("454545"),false,1)
	Art.corners(g,panel,WHITE,17,2)
	g.label("选择主战干员",109,84,27,WHITE,true)
	g.label("27 阵营    /    54 位主战",329,82,16,DIM)
	chips.boxes[CANCEL]=CLOSE
	chips.chip(g,CANCEL,"取消",false,hot,17)
	for j in groups.size():chips.chip(g,GROUP+j,groups[j],j==selected,hot,17)
	g.rect(109,314,1061,1,Color("444444"))
	for index in pair:
		var id=Book.LEADERS[index]
		var row=Book.Samples.HEROES[id]
		var current=book.leader==id
		var r=box(index)
		var x=r.position.x
		var over=hot==CARD+index
		g.draw_rect(r,Color("292929") if over else Color("191919"))
		g.draw_rect(r,WHITE if over or current else Color("454545"),false,2 if over else 1)
		Art.corners(g,r,WHITE if current else DIM,11,2)
		g.rect(x+16,349,206,206,Color("333333"))
		portrait(g,book.pool,id,Rect2(x+16,349,206,206))
		g.rect(x+16,349,69,28,WHITE)
		g.label("流派 "+row.route,x+24,369,15,INK,true)
		g.label(row.faction+"   /   "+row.stream,x+242,373,17,DIM,true)
		g.label(row.title,x+242,417,Face.fit_text(g.bold,row.title,259,30),WHITE,true)
		g.rect(x+242,433,259,1,Color("555555"))
		g.label(row.name,x+242,466,Face.fit_text(g.bold,row.name,259,22),WHITE,true)
		g.label("%d 费    ·    冷却 %d 回合"%[row.cost,row.cd],x+242,499,17,WHITE)
		var target={"none":"无需指定","unit":"敌方干员","ally":"友方干员","enemy":"敌方目标"}
		g.label("目标    "+target[row.mode],x+242,532,16,DIM)
		var text=row.effect.replace("\n","")
		var line=""
		var y=587
		for c in text:
			if g.font.get_string_size(line+c,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>482:
				g.label(line,x+19,y,18,WHITE)
				line=""
				y+=27
			line+=c
		g.label(line,x+19,y,18,WHITE)
		if current:
			g.rect(x+16,524,85,31,Color("090909"))
			g.label("当前主战",x+26,546,16,WHITE,true)
	g.label("选中主战后切换到其独立卡组",109,671,16,DIM)
	g.label("点击选择" if g.touch.enabled else "方向键移动    /    回车选择    /    Esc 返回",677,671,16,DIM,false,493,HORIZONTAL_ALIGNMENT_RIGHT)
