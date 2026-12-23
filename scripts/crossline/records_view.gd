extends RefCounted
## The complete log fits on one screen, including the ten most recent results.
const Screen=preload("res://scripts/crossline/screen.gd")
const Impact=preload("res://scripts/crossline/impact.gd")
const Art=preload("res://scripts/joint/art.gd")
const WHITE=Color.WHITE
const DIM=Color("aeaeae")
const LINE=Color("343434")
const RESULT={"win":"胜利","loss":"败北","draw":"平局"}

const PREV=800
const NEXT=801
const LEFT=Rect2(143,482,48,43)
const RIGHT=Rect2(247,482,48,43)

static func ranked(data):
	var ids=data.Book.LEADERS.filter(func(id):return data.leaders[id].games>0)
	ids.sort_custom(func(a,b):
		var x=data.leaders[a]
		var y=data.leaders[b]
		return x.games>y.games if x.games!=y.games else x.wins>y.wins)
	return ids

static func hit(p):
	if LEFT.has_point(p):return PREV
	if RIGHT.has_point(p):return NEXT
	return -1

static func draw(g,menu):
	var data=menu.records
	var pool=menu.builder.book.pool
	g.draw_rect(Screen.viewport(g),Color.BLACK)
	Screen.back_button(g,menu.RETURN,g.terminal.hover==menu.BACK)
	g.label("战绩",211,75,32,WHITE,true)
	g.label("MATCH RECORDS",300,73,15,DIM)
	g.label("人机对战   /   本地记录",886,71,16,DIM,false,352,HORIZONTAL_ALIGNMENT_RIGHT)
	var band=Rect2(38,121,1200,122)
	g.draw_rect(band,Color("101010"))
	Art.corners(g,band,Color("888888"),11,1.4)
	var rate=100.0*data.wins/maxi(1,data.games)
	var values=[str(data.games),str(data.wins),"%.1f%%"%rate,data.highest()]
	for i in 4:
		var x=38+300*i
		if i>0:g.rect(x,147,1,70,LINE)
		g.label(["总对局数","总胜场","胜率","最高攻克难度"][i],x+32,158,16,DIM)
		g.label(values[i],x+30,215,37 if i==3 else 43,WHITE,true)
	g.label("各难度胜场",38,294,21,WHITE,true)
	g.rect(38,310,436,1,LINE)
	var peak=maxi(1,data.level_wins.max())
	for i in data.level_wins.size():
		var y=342+37*i
		g.label(data.CPU.LEVELS[i],38,y,17,DIM)
		g.rect(105,y-10,276,5,LINE)
		if data.level_wins[i]:g.rect(105,y-10,276.0*data.level_wins[i]/peak,5,WHITE)
		g.label(str(data.level_wins[i]),386,y,17,WHITE,true,88,HORIZONTAL_ALIGNMENT_RIGHT)
	g.label("主战角色",38,515,21,WHITE,true)
	var ids=ranked(data)
	if ids.is_empty():g.label("暂无出战主战",38,568,17,DIM)
	if ids.size()>3:
		for box in [LEFT,RIGHT]:
			g.draw_rect(box,LINE)
			g.arrow(box.get_center(),-1 if box==LEFT else 1,WHITE,7)
		g.mid("%d/%d"%[menu.record_page+1,ceili(ids.size()/3.0)],219,510,15,WHITE)
	g.label("出战",270,514,15,DIM,false,72,HORIZONTAL_ALIGNMENT_RIGHT)
	g.label("胜场",402,514,15,DIM,false,72,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(38,531,436,1,LINE)
	var page=ids.slice(menu.record_page*3,menu.record_page*3+3)
	for i in page.size():
		var y=566+i*45
		var id=page[i]
		g.label(pool[id].name,38,y,18,WHITE,true)
		g.label(str(data.leaders[id].games),220,y,18,WHITE,false,122,HORIZONTAL_ALIGNMENT_RIGHT)
		g.label(str(data.leaders[id].wins),352,y,18,WHITE,true,122,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(516,274,1,395,LINE)
	g.label("最近对局",558,294,21,WHITE,true)
	g.label("%02d   /   %02d"%[data.recent.size(),data.RECENT_LIMIT],1098,292,16,DIM,false,140,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(558,310,680,1,LINE)
	for i in 5:
		g.label(["时间","主战","难度","回合数","结果"][i],[558,772,911,1039,1177][i],339,15,DIM)
	if data.recent.is_empty():
		Impact.stamp(g,Vector2(898,457),91.0,Color(WHITE,.21))
		g.mid("暂无对局记录",898,558,22,WHITE,true)
		g.mid("完成一场对战后，战绩会显示在这里",898,596,16,DIM)
	for i in data.recent.size():
		var row=data.recent[i]
		var y=372+32*i
		g.label(row.time,558,y,16,DIM)
		g.label(pool[row.leader].name,772,y,17,WHITE)
		g.label({"lan":"局域网","join":"加入对弈"}.get(row.get("kind",""),data.CPU.LEVELS[row.level]),911,y,17,WHITE)
		g.mid(str(row.rounds),1062,y,17,WHITE)
		if row.result=="win":g.rect(1165,y-20,58,26,WHITE)
		g.mid(RESULT[row.result],1194,y,16,Color.BLACK if row.result=="win" else DIM,true)
	if data.save_failed:g.label("无法读写战绩文件，本次数据仅保留在游戏中",38,697,16,WHITE)
