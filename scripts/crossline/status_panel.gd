extends RefCounted
## Scroll the preview and effects together. Only public fighters and the
## local hand may be inspected. Revalidate the identity before drawing.
const Status=preload("res://scripts/crossline/card_status.gd")
const BOX=Rect2(1049,15,216,353)
const TRACK=Rect2(1251,62,5,254)
const PAGE=262.0
const WHITE=Color.WHITE
const DIM=Color("d3d4d6")
const LINE=Color("424348")
const BG=Color("111215")
const ICE=Color("87d9ff")
const NONE=Vector3i(-1,-1,-1)
var focus=NONE
var pinned=false
var keyword_id=""
var top=0.0
var rows=[]
var limit=0.0
var finger=-99
var start_y=0.0
var initial=0.0
var scrubbing=false
var footer=false

func reset():
	focus=NONE
	keyword_id=""
	pinned=false
	finger=-99
	top=0.0
	limit=0.0
	rows=[]

func show_target(b,at,lock=false):
	var id=""
	if at.x==b.HAND and at.y==0:id=b.card_at(at)
	if id=="" and at.x not in [b.UNIT,b.LEADER,b.SKILL]:
		reset()
		return
	if at!=focus or id!=keyword_id:top=0.0
	keyword_id=id
	focus=at
	pinned=lock
	refresh(b.duel)

func refresh(d):
	if keyword_id!="":
		var hand=d.sides[0].hand
		if focus.z>=hand.size() or hand[focus.z]!=keyword_id:
			reset()
			return
		rows=Status.keywords(d.cards[keyword_id])
		if rows.is_empty():
			reset()
			return
	else:
		if d.unit(focus.y,focus.z)==null:
			reset()
			return
		rows=Status.rows(d,focus.y,focus.z)
	limit=32.0
	for row in rows:limit+=row_height(row)
	limit=maxf(PAGE,limit)
	top=clampf(top,0,limit)

static func row_height(row):
	return 36+(row.size()-1)*20

func active():
	return focus!=NONE

func thumb():
	var height=TRACK.size.y*PAGE/(limit+PAGE)
	return Rect2(TRACK.position+Vector2.DOWN*(TRACK.size.y-height)*top/limit,Vector2(5,height))

func scroll(amount):
	top=clampf(top+amount,0,limit)
	pinned=true

func down(at,index):
	finger=index
	pinned=true
	start_y=at.y
	scrubbing=at.x>=TRACK.position.x-16 and at.y<325
	footer=at.y>=325
	if scrubbing:
		var handle=thumb()
		if at.y<handle.position.y or at.y>handle.end.y:
			top=clampf((at.y-TRACK.position.y-handle.size.y*.5)/(TRACK.size.y-handle.size.y),0,1)*limit
	initial=top

func motion(at):
	var dy=at.y-start_y
	var ratio=limit/(TRACK.size.y-thumb().size.y) if scrubbing else -1.0
	top=clampf(initial+ratio*dy,0,limit)

func up(at,cancelled):
	if cancelled:top=initial
	elif footer and absf(at.y-start_y)<9:top=0.0 if top>0 else PAGE
	else:motion(at)
	finger=-99

func draw(g,b):
	var d=b.duel
	# Label data is recomputed after an action or focus change, not every frame.
	if not active():return
	var side=focus.y
	var held=keyword_id!=""
	var uid=focus.z
	var u=null if held else d.unit(side,uid)
	if (held and b.card_at(focus)!=keyword_id) or (not held and u==null):
		reset()
		return
	var id=keyword_id if held else (u.leader if uid==0 else u.id)
	var face=d.hand_card(0,id,focus.z) if held else d.cards[id]
	var stat="%d 费"%face.cost
	var hp_color=ICE
	if not held:
		stat="%d / %d"%[u.hp,d.MAX_HP if uid==0 else d.max_health(side,u)]
		hp_color=b.unit_fx.hp_color(side,uid)
	var section="卡面关键词" if held else "当前效果"
	var offset=roundf(top)
	g.draw_rect(BOX,BG)
	if offset<PAGE:
		if not held and uid==0:
			var skill=b.Samples.HEROES[id]
			var center=Vector2(1150,121-offset)
			b.View.portrait(g,d,side,center,51)
			b.View.stats(g,center,d.attack_power(side,0),u.hp,1.16,hp_color)
			g.mid("己方主战" if side==0 else "敌方主战",1150,209-offset,16,DIM,true)
			g.label(skill.name,1063,240-offset,b.View.Face.fit_text(g.bold,skill.name,87,17),WHITE,true)
			g.label("%d 费  CD %d"%[skill.cost,skill.cd],1152,240-offset,14,ICE,true,86,HORIZONTAL_ALIGNMENT_RIGHT)
			b.View.description(g,skill.effect,Rect2(1063,250-offset,180,72),15)
		else:
			var card=face if held else b.View.unit_data(d,side,u)
			b.View.Face.draw(g,card,Rect2(1059,63-offset,184,242),0,false,-1,WHITE if held else hp_color)
	var y=PAGE+82-offset
	if y>=66 and y<=318:
		g.label(section+"  /  %02d"%rows.size(),1063,y,15,ICE,true)
	if rows.is_empty() and y+47<=318:
		g.mid("暂无附加效果",1151,y+47,16,DIM)
	y+=34
	for row in rows:
		if y>319:break
		if y>=66:
			g.rect(1062,y-21,177,1,LINE)
			g.diamond(Vector2(1067,y-6),4,ICE,true)
			g.label(row[0],1079,y,16,WHITE,true)
		for i in range(1,row.size()):
			var baseline=y+3+20*i
			if baseline>=66 and baseline<=319:
				g.label(row[i],1063,baseline,b.View.Face.fit_text(g.font,row[i],179,14),DIM)
		y+=row_height(row)
	# Mask the portion of the preview that scrolls behind the fixed header.
	if offset>0:g.rect(1049,-g.touch.margin.y,216,15+g.touch.margin.y,Color("07080a"))
	g.rect(1049,15,216,41,BG)
	g.rect(1062,55,181,1,LINE)
	g.label(face.name,1062,43,b.View.Face.fit_text(g.bold,face.name,116,17),WHITE,true)
	g.label(stat,1174,42,15,hp_color,true,69,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(1050,325,214,42,Color("1a2229"))
	var footer_label=section+"  %02d"%rows.size() if top==0 else "返回卡面"
	if top==0 and not held and uid!=0:
		var ready="待命" if side!=d.turn else ("可攻击" if d.can_attack(side,uid) else "休整")
		if u.stun or u.stopped:ready="停滞"
		g.label(ready,1169,351,13,DIM,true,48,HORIZONTAL_ALIGNMENT_RIGHT)
	g.label(footer_label,1065,352,16,ICE,true)
	var a=Vector2(1236,346)
	var sign_y=1 if top==0 else -1
	g.draw_polyline(PackedVector2Array([a+Vector2(-6,-3*sign_y),a+Vector2(0,3*sign_y),a+Vector2(6,-3*sign_y)]),ICE,2,true)
	g.draw_rect(TRACK,LINE)
	g.draw_rect(thumb(),ICE if finger!=-99 else DIM)
	g.draw_rect(BOX,LINE,false,1)
	b.View.Art.corners(g,BOX,Color("96989c"),12,1.5)
