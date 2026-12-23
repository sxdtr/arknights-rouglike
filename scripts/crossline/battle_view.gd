extends RefCounted
const Screen=preload("res://scripts/crossline/screen.gd")
const Face=preload("res://scripts/crossline/card_face.gd")
const Deck=preload("res://scripts/crossline/deck_view.gd")
const Art=preload("res://scripts/joint/art.gd")
const Sample=preload("res://scripts/crossline/sample_cards.gd")
const WHITE=Color("fafafa")
const INK=Color("090a0c")
const PALE=Color("d3d4d6")
const MUTED=Color("96989e")
const LINE=Color("4f5056")
const ICE=Color("87d9ff")
const GOLD=Color("ffcc66")
const RED=Color("ff7166")
const INFO_BOX=preload("res://scripts/crossline/status_panel.gd").BOX
static var plates={}

static func plate(g,r,fill,line=Color.TRANSPARENT,w=0,radius=6):
	# The palette and corner radii are fixed. Share the same styles between
	# all slots instead of allocating a new resource per slot and frame.
	var key=[fill,line,w,radius]
	if not plates.has(key):
		var box=StyleBoxFlat.new()
		box.bg_color=fill
		box.set_corner_radius_all(radius)
		if w>0:
			box.set_border_width_all(w)
			box.border_color=line
		plates[key]=box
	g.draw_style_box(plates[key],r)

static func btn(g,r,text,over=false,light=false,size=18,enabled=true):
	var bright=enabled and light
	var bg=WHITE if bright else Color("141519")
	if enabled and over:bg=ICE if light else Color("34373b")
	g.draw_rect(r,bg)
	g.draw_rect(r,WHITE if over and enabled else (WHITE if bright else LINE),false,1)
	if over and enabled:Art.corners(g,r.grow(3),WHITE,9,1.3)
	g.mid(text,r.get_center().x,r.get_center().y+size*.35,size,(INK if bright else WHITE) if enabled else MUTED,true)

static func description(g,content,r,size=15,col=PALE):
	g.draw_multiline_string(g.font,r.position+Vector2(0,size),content,HORIZONTAL_ALIGNMENT_LEFT,r.size.x,size,
		floori(r.size.y/(size*1.24)),col)

static func clipped(g,value,r,size,col):
	var label=value
	while label.length()>0 and g.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>r.size.x:label=label.left(-1)
	if label!=value:label=label.left(-1)+"…"
	g.mid(label,r.get_center().x,r.get_center().y+size*.35,size,col,true)

static func backdrop(g,b):
	var view=Screen.viewport(g)
	g.draw_rect(view,Color("07080a"))
	g.draw_texture_rect(Screen.PCB,Rect2(0,0,314,720),false,Color(WHITE,.12))
	g.draw_set_transform(Vector2(1280,720),PI)
	g.draw_texture_rect(Screen.PCB,Rect2(0,0,267,720),false,Color(WHITE,.09))
	g.draw_set_transform(Vector2.ZERO)
	plate(g,b.AREA,Color("16171a"),Color("87898f"),2,61)
	plate(g,b.AREA.grow(-6),Color("101114"),Color("393b40"),1,55)
	if b.dragging and b.placing():
		var over=not b.destination(b.hover).is_empty()
		var rail=ICE if over else Color("7495a7")
		var zone=b.OWN_BOARD.grow(-2)
		plate(g,zone,Color(rail,.095),rail,2,32)
	for side in 2:
		var area=b.lane(side)
		var active=side==b.duel.turn
		var lit=not b.placing() and not b.destination(Vector3i(b.LANE,side,0)).is_empty()
		var rim=ICE if lit else (Color("66686c") if active else Color("424348"))
		if b.dragging and b.placing() and side==0:rim=Color("527588")
		plate(g,area,Color("162129") if lit else Color("202125" if active else "191a1d"),rim,2 if lit else 1,31)
		var center=area.get_center()
		for sign_x in [-1,1]:
			for sign_y in [-1,1]:
				var point=center+Vector2(sign_x*456,sign_y*55)
				g.draw_line(point,point-Vector2(sign_x*44,0),Color(rim,.64),1)
				g.draw_circle(point,2.5,rim,false,1,true)
		if b.duel.sides[side].units.is_empty() and not b.unit_fx.row_busy(side):
			var tint=ICE if lit else Color("73767d")
			g.mid("我方召唤区" if side==0 else "敌方召唤区",524,center.y+6,17,tint,true)
			for sign_x in [-1,1]:
				g.diamond(center+Vector2(68*sign_x,0),3,tint,true)
				g.draw_line(center+Vector2(78*sign_x,0),center+Vector2(139*sign_x,0),Color(tint,.56),1)
		for sx in [0,1]:
			var x=302 if sx==0 else 795
			var y=527 if side==0 else 135
			var px=x if side==0 else 1048-x
			g.rect(px,y-29,1,58,LINE)
			g.diamond(Vector2(px,y),3,PALE,true)
	# Flat center rail keeps messages clear of deployed cards.
	g.rect(18,321,1012,19,Color("0b0c0e"))
	for i in 2:
		var x=27 if i==0 else 744
		g.rect(x,330,277,1,Color("696b6e"))
		g.diamond(Vector2(x+int(i==0)*277,330),3,WHITE,true)
	var text=b.action_text
	if b.trap_fx.active():text=b.trap_fx.queue.front().text if b.trap_fx.age>.27 else ""
	var color=PALE
	if b.selected!=b.NONE:
		text=b.prompt()
		color=ICE
	if b.note_time>0:
		text=b.note
		color=GOLD
	var label_x=524
	if b.dragging and b.selected.x==b.HAND and absf(b.pointer.x-524)<276 and absf(b.pointer.y-421)<85:
		label_x=212 if b.pointer.x>=524 else 836
		g.rect(label_x-198,321,396,19,Color("0b0c0e"))
	g.mid(text,label_x,336,15,color,true)

static func header(g,b):
	var d=b.duel
	btn(g,b.EXIT_BOX,"退出",b.hover.x==b.EXIT,false,18)
	g.rect(128,20,1,34,LINE)
	g.label(("人机 · " if b.net.mode=="" else "")+b.match_label(),147,32,17,WHITE,true)
	g.label("第 %02d 回合"%d.sides[d.turn].turns,147,57,15,MUTED)
	var team="我方回合" if d.turn==0 else "对手回合"
	var c=ICE if d.turn==0 else WHITE
	g.diamond(Vector2(263,38),5,c,true)
	g.label(team,279,44,19,c,true)
	var foe=d.sides[1]
	var n=foe.hand.size()
	for i in mini(n,31):
		if b.unit_fx.in_transit(1,i):continue
		var r=b.back_box(n,i)
		g.draw_rect(r.grow(1),INK)
		g.draw_texture_rect(Screen.ONYX,r,false)
	g.label("敌方手牌",925,34,15,MUTED,true)
	g.label("%02d"%n,925,59,20,WHITE,true)
	g.label("余 %02d"%foe.deck.size(),962,58,14,MUTED)

static func stats(g,center,attack,health,k=1.0,health_color=Color.WHITE):
	for a in 2:
		var pt=center+Vector2((-42 if a==0 else 42)*k,35*k)
		var size=Vector2(40,43)*k
		g.draw_texture_rect(Face.SWORD if a==0 else Face.SHIELD,Rect2(pt-size*.5,size),false)
		Face.number(g,attack if a==0 else health,pt+Vector2(-1 if a==0 else 0,0),.45*k,Color.WHITE if a==0 else health_color)

static func portrait(g,d,side,center,radius):
	var id=d.sides[side].leader
	var data=d.cards[id]
	var image
	var src=Vector2(.5,.46)
	var extent=Vector2(.40,.45)
	if Sample.HEROES[id].portrait_source=="main":
		image=g.portraits[id]
		var metrics=Art.FACES[data.art]
		src=Vector2(metrics[0],metrics[1])/160.0
		extent=Vector2.ONE*metrics[2]/320.0
	else:
		image=Face.card_portrait(id)
		extent.x=extent.y*image.get_height()/image.get_width()
	var pts=PackedVector2Array()
	var uvs=PackedVector2Array()
	g.draw_circle(center,radius,Color("38393d"),true,-1,true)
	for i in 56:
		var ray=Vector2.from_angle(TAU*i/56)
		pts.append(center+ray*radius)
		uvs.append(src+ray*extent)
	g.draw_colored_polygon(pts,WHITE,uvs,image)
	g.draw_circle(center,radius,WHITE,false,2,true)

static func leader(g,b,side):
	var d=b.duel
	var s=d.sides[side]
	var loc=Vector3i(b.LEADER,side,0)
	var p=b.leader_box(side).get_center()+b.unit_fx.offset(side,0)
	b.unit_fx.impact(g,side,0,p,Vector2(98,98))
	var target=b.lit(loc)
	var ready=side==0 and not b.choices(loc).is_empty()
	var tint=ICE if target or b.selected==loc or ready else Color("5b5c62")
	g.draw_circle(p,48,tint,false,3 if target or b.selected==loc else 1,true)
	if b.hover==loc:g.draw_circle(p,46,WHITE,false,1.5,true)
	portrait(g,d,side,p,42)
	stats(g,p,d.attack_power(side,0),s.hp,1.0,b.unit_fx.hp_color(side,0))
	if s.armor>0:
		var pos=p+Vector2(42 if side==1 else -42,-36)
		plate(g,Rect2(pos-Vector2(17,10),Vector2(34,20)),Color("1e3643"),ICE,1,4)
		g.mid("+%d"%s.armor,pos.x,pos.y+5,13,ICE,true)
	if s.burn>0:
		var ember=p+Vector2(-42 if side==1 else 42,-36)
		plate(g,Rect2(ember-Vector2(18,10),Vector2(36,20)),Color("3e2224"),RED,1,4)
		g.mid("灼%d"%s.burn,ember.x,ember.y+5,13,RED,true)
	var x=160 if side==0 else 771
	var y=504 if side==0 else 116
	g.label(d.cards[s.leader].name,x,y,Face.fit_text(g.bold,d.cards[s.leader].name,66,18),WHITE,true)
	g.draw_texture_rect(Face.GEM,Rect2(x+68,y-17,18,20),false)
	g.label("%d/%d"%[s.mana,s.cap],x+89,y,14,ICE,true)
	var skill=Sample.HEROES[s.leader]
	if side==0:
		var key=Vector3i(b.SKILL,0,0)
		var word="冷却 %d"%s.cd if s.cd>0 else skill.name+"  "+str(skill.cost)
		btn(g,b.SKILL_BOX,word,b.hover==key,b.selected==key,Face.fit_text(g.bold,word,b.SKILL_BOX.size.x-10,16),not b.choices(key).is_empty())
		g.rect(x,y+9,123,3,Color("414347"))
		if s.mana:g.rect(x,y+9,123*minf(1,float(s.mana)/s.cap),3,ICE)
	else:
		g.label(skill.name,x,y+29,15,PALE)
		g.label("冷却 %d"%s.cd if s.cd else "就绪",x,y+52,14,MUTED)

static func card(g,data,r,amount=-1):
	Face.draw(g,data,r,0,false,amount)

static func mount(g,b,kind,side,i):
	var r=b.slot(kind,side,i)
	var loc=Vector3i(kind,side,i)
	var target=b.lit(loc)
	var data=b.duel.sides[side]
	var hot=loc==b.hover
	var replacing=target and hot and b.placing() and not b.direct()
	var c=GOLD if replacing else (ICE if target else (PALE if hot else Color("575a60")))
	if target or hot:plate(g,r.grow(4),Color(c,.16),c,3 if replacing else 1,8)
	var id=b.card_at(loc)
	if kind==b.TRAP:
		if b.trap_fx.active():
			# Untriggered cards stay in their original slots until the chain ends.
			var row=b.trap_fx.slots[side]
			id=row[i] if i<row.size() else ""
		elif side==1 and i<data.traps.size():id="back"
		if id=="back":
			g.draw_texture_rect(Screen.ONYX,r,false)
			return
	# The moving card owns the image until arrival. Never render a second
	# copy at its final position on the same frame.
	if not b.snap.is_empty() and b.snap.to==r:
		plate(g,r,Color("162832"),ICE,1,9)
		return
	if id!="":
		var left=-1
		if kind==b.GEAR:left=data.gear[i].left
		if kind==b.FIELD:left=data.field.left
		var face=b.duel.cards[id]
		if kind==b.GEAR:
			face=face.duplicate()
			face.durability=b.duel.durability(side,id)
		card(g,face,r,left)
		return
	plate(g,r,Color("191a1d") if not target else Color("162832"),c,1,9)
	var icon=1 if kind==b.GEAR else (3 if kind==b.FIELD else 2)
	var word=["","装备 "+str(i+1),"陷阱","场地"][icon]
	var p=r.get_center()
	Deck.suit(g,icon,p+Vector2(0,-11),c,.92)
	g.mid(word,p.x,p.y+19,14,ICE if target else MUTED)
	for a in [-1,1]:g.rect(p.x-7,p.y+42*a,14,1,c)

static func arrows(g,b,row,info):
	for step in [-1,1]:
		if (step<0 and info.first<=0) or (step>0 and info.first>=info.limit):continue
		var r=b.arrow_box(row,step)
		var hot=b.hover==Vector3i(b.PREVIOUS if step<0 else b.NEXT,row,0)
		plate(g,r,Color("121315"),WHITE if hot else LINE,1,4)
		g.arrow(r.get_center(),step,WHITE,10)

static func unit_data(d,side,u):
	var face=d.cards[u.id].duplicate()
	face.attack=d.attack_power(side,u.uid)
	face.health=u.hp
	if u.silenced:face.effect="已沉默。\n原有词条与效果失效。"
	return face

static func fighters(g,b,side):
	var d=b.duel
	var info=b.layout(side)
	var s=d.sides[side]
	for i in range(info.first,info.end):
		var u=s.units[i]
		var r=b.unit_fx.box(side,u.uid,b.cell(info,i))
		if not r.has_area():continue
		r.position+=b.unit_fx.offset(side,u.uid)
		b.unit_fx.impact(g,side,u.uid,r.get_center(),r.size)
		var loc=Vector3i(b.UNIT,side,u.uid)
		var active=loc==b.selected
		var target=b.lit(loc)
		var hot=b.hover==loc or (b.panel.pinned and b.panel.focus==loc)
		var able=side==0 and not b.choices(loc).is_empty()
		var picked=b.first_target==u.uid
		if hot or target or active or picked:
			var c=GOLD if picked else (ICE if active or target else WHITE)
			plate(g,r.grow(2),Color(c,.18),c,2,9)
		Face.draw(g,unit_data(d,side,u),r,0,false,-1,b.unit_fx.hp_color(side,u.uid))
		if able:g.rect(r.position.x+9,r.end.y-1,r.size.x-18,2,ICE)
		if u.armor>0:
			var p=Vector2(r.get_center().x,r.end.y-13)
			plate(g,Rect2(p-Vector2(14,8),Vector2(28,17)),Color("19252c"),ICE,1,5)
			g.mid("+%d"%u.armor,p.x,p.y+4,12,ICE,true)
		var badge=""
		if u.burn>0:badge="灼%d"%u.burn
		elif u.stopped or u.stun:badge="停滞"
		elif u.silenced:badge="沉默"
		elif u.hidden:badge="潜行"
		elif d.counter_power(side,u.uid)>u.counter:badge="反%d"%d.counter_power(side,u.uid)
		if picked:badge="已选"
		if badge!="":
			var tag=Vector2(r.end.x-18,r.position.y+(r.size.y*.23 if d.cards[u.id].get("core",false) else 11))
			var color=GOLD if picked else (RED if u.burn else PALE)
			plate(g,Rect2(tag-Vector2(15,8),Vector2(30,16)),INK,color,1,3)
			g.mid(badge,tag.x,tag.y+4,11,color,true)
	arrows(g,b,side,info)

static func hand(g,b):
	var info=b.layout(b.HAND_ROW)
	var s=b.duel.sides[0]
	if s.hand.is_empty():g.mid("我方手牌为空",524,661,17,MUTED)
	var order=range(info.first,info.end)
	if b.selected.x==b.HAND and b.selected.z in order:
		order.erase(b.selected.z)
		order.append(b.selected.z)
	for i in order:
		if b.unit_fx.in_transit(0,i):continue
		var r=b.cell(info,i)
		var loc=Vector3i(b.HAND,0,i)
		var hot=b.hover==loc
		var active=b.selected==loc
		var c=b.duel.hand_card(0,s.hand[i],i)
		if not b.snap.is_empty() and b.snap.to==r:
			plate(g,r,Color("101114"),LINE,1,7)
			continue
		if active or hot:
			var line=ICE if active else WHITE
			plate(g,r.grow(2),Color(line,.12),line,2,7)
		if info.step<r.size.x:g.draw_rect(r,INK)
		card(g,c,r)
		if active and b.dragging:g.draw_rect(r,Color(Color.BLACK,.64))
		elif b.duel.turn==0 and c.cost>s.mana:g.draw_rect(r,Color(Color.BLACK,.37))
	arrows(g,b,b.HAND_ROW,info)

static func pile(g,b):
	var s=b.duel.sides[0]
	var n=s.deck.size()
	var r=b.DRAW_PILE
	for i in range(mini(4,n),0,-1):
		var shadow=Rect2(r.position+Vector2(i*2,-i*2),r.size)
		plate(g,shadow,INK,Color("828489"),1,7)
	if n>0:g.draw_texture_rect(Screen.IVORY,r,false)
	else:plate(g,r,INK,LINE,1,7)
	if b.hover.x==b.DECK:g.draw_rect(r.grow(4),WHITE,false,1)
	g.rect(r.position.x,r.end.y-44,r.size.x,29,Color("080808",.96))
	g.mid("牌库  %02d"%n if n else "疲劳  −%d"%(s.fatigue+1),r.get_center().x,r.end.y-24,16,WHITE if n else RED,true)
	g.mid("手牌  %02d"%s.hand.size(),r.get_center().x,714,14,MUTED)

static func inspect_card(g,b):
	var d=b.duel
	var at=b.hover
	plate(g,INFO_BOX,Color("111215"),LINE,1,5)
	Art.corners(g,INFO_BOX,Color("96989c"),12,1.5)
	var id=b.card_at(at)
	if id!="":
		var c=d.hand_card(0,id,at.z) if at.x==b.HAND else d.cards[id]
		if at.x==b.GEAR:
			c=c.duplicate()
			c.durability=d.durability(at.y,id)
		var more=""
		var heading=["干员卡","装备卡","技艺卡","场地卡"][c.category]
		if c.get("trap",false):heading="陷阱"
		if id in Sample.GENERATED:heading=c.detail
		elif c.get("core",false):heading+=" · 核心"
		if c.category!=0 and c.has("faction"):heading=c.faction+" · "+c.detail
		g.label(heading,1065,45,Face.fit_text(g.bold,heading,135,17),WHITE,true)
		g.label("%d 费"%c.cost,1184,45,16,ICE,true,65,HORIZONTAL_ALIGNMENT_RIGHT)
		var left=-1
		if at.x==b.GEAR:left=d.sides[at.y].gear[at.z].left
		elif at.x==b.FIELD:left=d.sides[at.y].field.left
		card(g,c,Rect2(1056,56,202,265),left)
		if c.category==0:more="攻击 %d    生命 %d"%[c.attack,c.health]
		elif c.category==1:
			if left<0:more="拖到我方场上装备"
			else:more="有护盾时不消耗耐久" if c.get("shielded",false) else "主战攻击消耗 1 耐久"
		elif c.category==3:
			more="拖到我方场上放置" if left<0 else "己方回合开始时计时"
			if left>=0 and c.get("rule",{}).has("charge_on_arts"):more="当前蓄能 %d · 剩余 %d 回合"%[d.sides[at.y].field.get("charge",0),left]
		elif c.category==2:
			if c.trap:more="盖放后自动触发"
			elif c.has("target"):more="拖入场上再选目标"
			else:more="拖到召唤区立即使用"
		g.mid(more,1157,351,Face.fit_text(g.bold,more,204,16),PALE,true)

static func descriptor(g,b):
	if b.inspecting():
		if b.panel.active():b.panel.draw(g,b)
		else:inspect_card(g,b)
	if b.show_use():
		var label="使用技能" if b.selected.x==b.SKILL else "打出卡牌"
		if b.first_target>0:label="仅选一名"
		btn(g,b.USE_BOX,label,b.hover.x==b.USE,true,16)
	elif b.selected!=b.NONE:
		btn(g,b.USE_BOX,"取消选择",b.hover.x==b.CANCEL,false,16)
	var mine=b.duel.turn==0
	btn(g,b.BUTTON,"结束回合" if mine else "对手行动中",b.hover.x==b.END_TURN,mine,21,mine)

static func opening(g,b):
	var d=b.duel
	var s=d.sides[0]
	Screen.background(g,b.clock,.28)
	btn(g,b.EXIT_BOX,"退出",b.hover.x==b.EXIT)
	g.mid(("人机对战    /    " if b.net.mode=="" else "")+b.match_label(),640,50,19,PALE,true)
	var t=clampf(b.elapsed/.66,0,1) if g.smooth_camera else 1.0
	var center=Vector2(491,106-38*sin(t*PI))
	var k=maxf(.055,absf(cos(t*PI*4)))
	g.draw_set_transform(center,0,Vector2(k,1))
	g.draw_circle(Vector2.ZERO,29,Color("d5d5d5"),true,-1,true)
	g.draw_circle(Vector2.ZERO,26,INK,false,1.5,true)
	Screen.Impact.stamp(g,Vector2.ZERO,33,INK)
	g.draw_set_transform(Vector2.ZERO)
	g.label("投币",538,116,23,MUTED,true)
	g.label("我方先手" if d.first==0 else "我方后手",620,119,35,WHITE,true)
	if d.first==1:g.mid("你的首回合将额外获得 1 张零费应急补给",640,164,17,ICE)
	else:g.mid("双方首回合各有 3 费，每回合开始抽 1 张",640,164,17,PALE)
	g.rect(146,192,988,1,LINE)
	for i in 5:
		var r=b.opening_box(i)
		var focus=b.hover==Vector3i(b.MULLIGAN,0,i)
		var flagged=i in b.swaps
		if flagged or focus:plate(g,r.grow(5),Color(ICE,.1),ICE if flagged else WHITE,2,10)
		card(g,d.cards[s.hand[i]],r)
		if flagged:
			g.draw_rect(r,Color(Color.BLACK,.48))
			g.draw_rect(Rect2(r.position.x,r.get_center().y-21,r.size.x,42),WHITE)
			g.mid("更换",r.get_center().x,r.get_center().y+7,21,INK,true)
	var tip="点选要更换的手牌，可换一次。保留所有牌也可以直接开始。"
	if b.hover.x==b.MULLIGAN:
		var c=d.cards[s.hand[b.hover.z]]
		tip=c.name+"    /    "+c.effect.replace("\n","")
	g.mid(tip,640,510,17,WHITE)
	btn(g,b.START_BOX,"等待对方确认" if b.net.waiting else "确认起手" if b.swaps.is_empty() else "更换 %d 张并开始"%b.swaps.size(),b.hover.x==b.ACCEPT,true,21)
	var your=d.cards[s.leader].name
	var line="主战   "+your
	if b.net.mode=="":line+="       /       对手   "+d.cards[d.sides[1].leader].name
	g.mid(line,640,650,17,PALE,true)
	var word=b.fallback_reason+"，本局使用示范卡组" if b.preset else "出战卡组    %s    /    %d 张"%[b.deck_name,d.Book.LIMIT]
	clipped(g,word,Rect2(300,663,680,34),16,MUTED)

static func overlay(g,b):
	g.draw_rect(Screen.viewport(g),Color(Color.BLACK,.8))
	var box=Rect2(337,218,606,281)
	Deck.panel(g,box,"退出对局？" if b.confirm_exit else "对局结束   /   "+b.match_label())
	var win=b.duel.winner
	var status="本局进度不会保留，已保存的卡组不受影响。"
	if not b.confirm_exit:
		var word="胜利" if win==0 else ("平局" if win==2 else "战败")
		g.mid(word,640,322,37,WHITE,true)
		var s=b.duel.sides
		status="我方生命 %d    /    敌方生命 %d     ·     第 %d 回合"%[s[0].hp,s[1].hp,maxi(s[0].turns,s[1].turns)]
	if b.net.mode!="":
		if b.confirm_exit:status="退出将结束双方对局，本局不计战绩。"
		elif b.net.stage=="lost":status="对手已离开，本局战绩已保存。"
		elif b.net.again[0]:status="已发出再战邀请，等待对手确认"
		elif b.net.again[1]:status="对手邀请你再战，点击「再来一局」同意"
	g.mid(status,640,355 if not b.confirm_exit else 331,17,PALE)
	if b.confirm_exit:
		btn(g,b.QUIT_NO,"继续对局",b.hover.x==b.CANCEL)
		btn(g,b.QUIT_YES,"确认退出",b.hover.x==b.LEAVE,true)
	else:
		btn(g,b.RESULT_HOME,"返回主页",b.hover.x==b.HOME)
		btn(g,b.RESULT_LEVEL,"对弈准备" if b.net.mode!="" else "更换难度",b.hover.x==b.LEVEL)
		btn(g,b.RESULT_AGAIN,"再来一局",b.hover.x==b.AGAIN,true,18,b.net.stage!="lost" and not b.net.again[0])

static func effects(g,b):
	if not b.snap.is_empty():
		var from=b.snap.from
		var to=b.snap.to
		var t=1.0-pow(b.snap.time/b.SNAP_SECONDS,3.0)
		var r=Rect2(from.position.lerp(to.position,t),from.size.lerp(to.size,t))
		plate(g,r.grow(3),INK,Color(ICE,1.0-t),2,8)
		card(g,b.duel.cards[b.snap.card],r)
	if b.dragging and b.selected==b.pressed and b.selected.x==b.HAND:
		var card_rect=b.drag_box()
		var col=ICE if not b.destination(b.hover).is_empty() else PALE
		plate(g,card_rect.grow(3),Color("08090b",.93),col,2,10)
		card(g,b.duel.hand_card(0,b.card_at(b.selected),b.selected.z),card_rect)
		g.draw_circle(b.pointer,10,INK,true,-1,true)
		g.draw_circle(b.pointer,9,col,false,2,true)
		Art.cross(g,b.pointer,col,5,1.5)
	elif b.dragging and b.selected==b.pressed and b.selected!=b.NONE:
		var start=b.element_box(b.selected).get_center()
		var vector=b.pointer-start
		var c=ICE if not b.destination(b.hover).is_empty() else WHITE
		g.draw_line(start,b.pointer,Color(INK,.85),5,true)
		g.draw_line(start,b.pointer,c,2,true)
		g.draw_circle(b.pointer,9,c,false,2,true)
		if vector.length()>18:
			for angle in [-.5,.5]:g.draw_line(b.pointer,b.pointer-vector.normalized().rotated(angle)*16,c,2,true)
	if b.anim_time<=0 or b.trap_fx.active():return
	var t=1-b.anim_time/.64
	if not b.flight.is_empty() and t<.57:
		var a=b.flight.from
		var z=b.flight.to
		var col=WHITE if b.flight.attack else ICE
		var p=a.lerp(z,ease(minf(t*3,1),.6))
		g.draw_line(a.lerp(z,t*1.75),p,Color(col,.83),2,true)
		g.diamond(p,5,col,true)
		if t>=.32:g.draw_circle(z,(t-.32)*163,Color(col,(.57-t)*3.8),false,2,true)
	for item in b.floats:
		var c=Color(ICE if item.value>0 else RED,clampf((1-t)*3,0,1))
		var p=item.pos-Vector2(46,14+t*42)
		var word="%+d"%item.value
		g.draw_string_outline(g.bold,p,word,HORIZONTAL_ALIGNMENT_CENTER,92,27,7,Color(INK,c.a))
		g.draw_string(g.bold,p,word,HORIZONTAL_ALIGNMENT_CENTER,92,27,c)

static func draw(g,b):
	if b.duel.opening:
		opening(g,b)
		return
	backdrop(g,b)
	header(g,b)
	for side in 2:
		leader(g,b,side)
		for i in 2:mount(g,b,b.GEAR,side,i)
		for i in 3:mount(g,b,b.TRAP,side,i)
		mount(g,b,b.FIELD,side,0)
		fighters(g,b,side)
	hand(g,b)
	descriptor(g,b)
	pile(g,b)
	b.unit_fx.draw(g)
	effects(g,b)
	if b.trap_fx.active():b.trap_fx.draw(g)
	elif b.confirm_exit or (b.duel.winner!=b.Rules.NONE and not b.unit_fx.active()):overlay(g,b)
