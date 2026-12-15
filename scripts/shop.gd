extends RefCounted

const MERCHANT=preload("res://art/pixel/cannot.png")
const MEDKIT=-1
const SOLD=-2
const REACH=74.0
const COUNTER=Vector2(640,320)
# World anchors shared by the floor display, proximity hint and purchase.
const SLOTS=[
	Vector2(410,325),Vector2(875,325),
	Vector2(410,476),Vector2(565,476),Vector2(720,476),Vector2(875,476)
]

static func nearest_slot(g) -> int:
	if g.room.kind!="shop":return -1
	var best=-1
	var distance=REACH*REACH
	for i in g.room.stock.size():
		var d=g.player.distance_squared_to(SLOTS[i])
		if d<=distance:
			best=i
			distance=d
	return best

static func draw_room(g):
	var focus=nearest_slot(g)
	var time=g.clock if g.smooth_camera else 0.0
	var foot=COUNTER+Vector2.DOWN*48
	g.glow(COUNTER,109,g.GOLD,0.19)
	g.shadow(foot,54)
	var h=136+roundf(1.4*sin(time*2.3))
	var size=Vector2(roundf(h*MERCHANT.get_width()/MERCHANT.get_height()),h)
	g.draw_texture_rect(MERCHANT,Rect2((foot-Vector2(size.x/2,h-5)).round(),size),false)
	g.plate(Rect2(592,370,96,25),Color("091323ed"),5)
	g.mid("坎诺特",640,388,15,g.WHITE,true)
	for dx in [-37,37]:g.diamond(Vector2(640+dx,382),3,g.GOLD,true)
	for slot in g.room.stock.size():
		draw_lot(g,slot,slot==focus,time)

static func draw_lot(g,slot,active,time):
	var id=g.room.stock[slot]
	var p=SLOTS[slot]
	var color=g.GRAY if id==SOLD else (g.MINT if id==MEDKIT else g.D.item_color(id))
	var x=p.x
	var y=p.y+18
	var strength=1.0 if active else 0.70
	g.shadow(Vector2(x,y+12),58)
	# Low metal plinth with coloured edge lighting and a recessed price plaque.
	g.plate(Rect2(x-49,y-8,98,28),Color("080e19"),7)
	g.plate(Rect2(x-48,y-13,96,23),Color("415367"),6)
	g.plate(Rect2(x-46,y-11,92,18),Color("152238"),5)
	g.rect(x-42,y+8,84,3,Color(color,strength))
	g.rect(x-39,y+12,78,2,Color(color,0.24))
	g.plate(Rect2(x-32,y+4,64,26),Color("091020"),5)
	if id==SOLD:
		g.mid("已售出",x,y+22,14,g.GRAY,true)
		return
	var price=g.shop_price(slot)
	var coin_color=g.GOLD if g.coins>=price else Color("ff9384")
	g.diamond(Vector2(x-15,y+17),6,g.GOLD,true)
	g.mid(str(price),x+7,y+23,17,coin_color,true)
	var at=p+Vector2.UP*(22+roundf(sin(time*2.7+slot*1.4)*2.0))
	g.glow(at,72 if active else 57,color,0.56 if active else 0.26)
	g.plate(Rect2(at.x-34,at.y-34,68,68),Color("0a1421d9"),6)
	g.shop_icon(id,at,64)
	for side in [-1,1]:
		for down in [-1,1]:
			var a=at+Vector2(side,down)*(40 if active else 35)
			var c=g.WHITE if active else Color(color,strength)
			g.draw_polyline(PackedVector2Array([a-Vector2(0,down*10),a,a-Vector2(side*10,0)]),c,3 if active else 2)
	if active:
		var tip=at+Vector2.UP*(50+roundf(sin(time*5)*2))
		g.draw_polyline(PackedVector2Array([tip+Vector2(-7,-6),tip,tip+Vector2(7,-6)]),g.WHITE,3)

static func draw_hint(g):
	var slot=nearest_slot(g)
	if slot<0:
		if g.player.distance_to(COUNTER)<102:
			g.plate(Rect2(481,184,318,38),Color("08121ff2"),8)
			g.mid("走近后轻触商品购买" if g.touch.enabled else "走近商品查看详情，按 E 购买",640,209,17,g.WHITE,true)
		return
	var id=g.room.stock[slot]
	if id==SOLD:return
	var med=id==MEDKIT
	var price=g.shop_price(slot)
	var color=g.MINT if med else g.D.item_color(id)
	var title="急救包" if med else g.D.ITEMS[id][0]
	var desc="恢复 2 点生命，不超过生命上限" if med else g.D.ITEMS[id][1]
	var tier="补给" if med else g.D.TIER_NAMES[g.D.item_tier(id)]
	var y=130
	var panel=Rect2(303,y,674,76)
	g.plate(panel.grow(1),Color(color,0.80),11)
	g.plate(panel,Color("08121ff7"),10)
	g.rect(304,y+1,5,61,color)
	g.shop_icon(id,Vector2(350,y+38),52)
	g.rect(394,y+11,50,23,Color(color,0.17))
	g.mid(tier,419,y+28,15,color,true)
	g.label(title,455,y+30,20,g.WHITE,true,367)
	g.fit_mid(desc,609,y+60,16,12,433,Color("d8e2ed"),false)
	g.rect(834,y+10,1,56,Color("465468"))
	var full=med and g.hp>=g.max_hp
	var ok=not full and g.coins>=price
	g.diamond(Vector2(877,y+24),7,g.GOLD,true)
	g.mid("%d 金币"%price,918,y+30,17,g.GOLD,true)
	var buy="轻触商品" if g.touch.enabled else "E   购买"
	var action=buy if ok else ("生命已满" if full else "金币不足")
	g.plate(Rect2(849,y+39,113,27),color if ok else Color("392431"),5)
	g.mid(action,905,y+59,16,g.INK if ok else Color("ffaaa2"),true)
