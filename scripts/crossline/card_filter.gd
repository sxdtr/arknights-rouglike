extends RefCounted
## Temporary choices. Only the apply button changes the library behind this panel.
const Book=preload("res://scripts/crossline/decks.gd")
const Art=preload("res://scripts/joint/art.gd")
const Gem=preload("res://art/crossline/cost.svg")
const FEE=400
const GROUP=420
const RESET=460
const COLS=7
const WHITE=Color("fafafa")
const DIM=Color("b5b5b5")
const INK=Color("101010")
const LINE=Color("454545")
const WIDTH=1056
const LEFT=112

var status=0
var costs=[]
var factions=[]
var catalog=false
var counts=[]
var rows=[]
var boxes={}

func open(b,read_only=false):
	catalog=read_only
	status=b.filter
	costs=b.costs.duplicate()
	factions=b.factions.duplicate()
	rows.clear()
	boxes.clear()
	var offset=(60 if catalog else 0)
	add_row(range(FEE,FEE+Book.MAX_COST+2),152+offset)
	# Keep all 28 factions on four rows and the reset alongside the heading.
	rows.append([GROUP])
	boxes[GROUP]=Rect2(236,206+offset,90,36)
	for i in range(0,Book.FACTIONS.size(),COLS):
		var first=GROUP+1+i
		add_row(range(first,first+mini(COLS,Book.FACTIONS.size()-i)),250+offset+54*floori(float(i)/COLS))
	if not catalog:add_row(range(b.OPTION,b.OPTION+Book.FILTERS.size()),510-offset)
	rows.append([RESET,b.CANCEL,b.CONFIRM])
	boxes[RESET]=Rect2(LEFT,605-offset,172,55)
	boxes[b.CANCEL]=Rect2(740,605-offset,177,55)
	boxes[b.CONFIRM]=Rect2(931,605-offset,237,55)
	recount(b)

func add_row(ids,y):
	rows.append(ids)
	var step=float(WIDTH+8)/ids.size()
	for i in ids.size():
		var x=roundi(i*step)
		boxes[ids[i]]=Rect2(LEFT+x,y,roundi((i+1)*step)-x-8,46)

func recount(b):
	counts.clear()
	if catalog:
		counts.append(b.lookup(b.category,costs,factions).size())
		return
	for i in Book.FILTERS.size():
		counts.append(b.book.available(b.category,i,costs,factions,b.query).size())

func hit(point):
	for id in boxes:
		if boxes[id].has_point(point):return id
	return -1

static func toggle(list,item):
	if item in list:list.erase(item)
	else:list.append(item)

func activate(g,b,id):
	if id not in boxes:return
	b.option=id
	if id==b.CONFIRM:
		b.filter=status
		b.costs=costs.duplicate()
		b.factions=factions.duplicate()
		b.top=0
		b.show_dialog(g,"")
		b.refresh()
		return
	if id==RESET:
		costs.clear()
		factions.clear()
		status=0
	elif id==GROUP:factions.clear()
	elif id>GROUP:toggle(factions,Book.FACTIONS[id-GROUP-1])
	elif id==FEE:costs.clear()
	elif id>FEE:
		toggle(costs,id-FEE-1)
		costs.sort()
	else:status=id-b.OPTION
	recount(b)

func navigate(id,code,dx,dy):
	if code==KEY_PAGEUP:return rows.front().front()
	if code==KEY_PAGEDOWN:return rows.back().back()
	for i in rows.size():
		var row=rows[i]
		var col=row.find(id)
		if col<0:continue
		var next=rows[(i+1)%rows.size()]
		if code==KEY_TAB:return row[col+1] if col+1<row.size() else next.front()
		if dx:return row[posmod(col+dx,row.size())]
		if dy:
			next=rows[posmod(i+dy,rows.size())]
			var nearest=next.front()
			var x=boxes[id].get_center().x
			for other in next:
				if absf(boxes[other].get_center().x-x)<absf(boxes[nearest].get_center().x-x):nearest=other
			return nearest
	return id

static func section(g,title,y,multi=false):
	g.label(title,LEFT,y,19,WHITE,true)
	if multi:g.label("可多选",LEFT+54,y-1,15,DIM)

func chip(g,id,title,selected,hot,size=18):
	var r=boxes[id]
	var p=r.get_center()
	var ink=INK if selected else WHITE
	g.draw_rect(r,WHITE if selected else (Color("383838") if hot==id else Color("222222")))
	if hot==id:g.draw_rect(r.grow(2),WHITE,false,1)
	elif not selected:g.draw_rect(r,Color("353535"),false,1)
	g.mid(title,p.x,p.y+6,size,ink,selected)
	if selected:
		var q=r.end
		g.draw_colored_polygon(PackedVector2Array([q-Vector2(11,2),q-Vector2(2,11),q-Vector2(2,2)]),INK)

func draw(g,b,hot):
	var offset=(60 if catalog else 0)
	var panel=Rect2(74,32+offset,1132,656-2*offset)
	g.draw_rect(panel,INK)
	g.draw_rect(panel,LINE,false,1)
	Art.corners(g,panel,WHITE,17,2)
	g.label("筛选牌库",LEFT,83+offset,27,WHITE,true)
	if not b.query.is_empty():
		b.View.text(g,b,("关键词  /  " if catalog else "牌名  /  ")+b.query,Vector2(267,81+offset),469,17,DIM)
	var name=b.category_name(b.category) if catalog else Book.CATEGORIES[b.category]
	g.label(name+"    /    %02d 张"%counts[status],750,81+offset,19,WHITE,true,418,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(LEFT,104+offset,WIDTH,1,LINE)
	g.draw_texture_rect(Gem,Rect2(LEFT,116+offset,21,24),false)
	g.label("费用",LEFT+29,136+offset,19,WHITE,true)
	g.label("可多选",LEFT+83,135+offset,15,DIM)
	for i in Book.MAX_COST+2:
		var value=i-1
		var title="不限" if i==0 else str(value)+("+" if value==Book.MAX_COST else "")
		chip(g,FEE+i,title,costs.is_empty() if i==0 else value in costs,hot)
	section(g,"阵营",234+offset,true)
	chip(g,GROUP,"不限",factions.is_empty(),hot,16)
	for i in Book.FACTIONS.size():
		var faction=Book.FACTIONS[i]
		chip(g,GROUP+1+i,faction,faction in factions,hot,17 if faction.length()>5 else 18)
	if not catalog:
		section(g,"装备状态",494-offset)
		for i in Book.FILTERS.size():
			chip(g,b.OPTION+i,Book.FILTERS[i]+"    /    %02d"%counts[i],status==i,hot)
	g.rect(LEFT,583-offset,WIDTH,1,LINE)
	for id in rows.back():
		var r=boxes[id]
		var accent=id==b.CONFIRM
		var title="重置筛选" if id==RESET else ("取消" if id==b.CANCEL else "应用筛选")
		g.draw_rect(r,WHITE if accent else (Color("383838") if id==hot else Color("1b1b1b")))
		if not accent:g.draw_rect(r,LINE,false,1)
		if id==hot:g.draw_rect(r.grow(3),WHITE,false,1)
		g.mid(title,r.get_center().x,r.get_center().y+7,20,INK if accent else WHITE,true)
