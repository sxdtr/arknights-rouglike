extends RefCounted
## Geometry, interaction and match transitions share a 1280 x 720 coordinate system.
const Rules=preload("res://scripts/crossline/duel.gd")
const CPU=preload("res://scripts/crossline/duel_ai.gd")
const Samples=preload("res://scripts/crossline/sample_cards.gd")
const View=preload("res://scripts/crossline/battle_view.gd")

# A hit contains kind, seat, and row index (or persistent unit ID).
enum { EXIT, MULLIGAN, ACCEPT, END_TURN, SKILL, DECK, HAND, BACKS, UNIT, LEADER,
	GEAR, TRAP, FIELD, LANE, PREVIOUS, NEXT, CANCEL, LEAVE, AGAIN, HOME, USE, LEVEL }
const NONE=Vector3i(-1,0,0)
const EXIT_BOX=Rect2(17,14,94,48)
const START_BOX=Rect2(497,551,286,60)
const BUTTON=Rect2(1049,439,216,57)
const USE_BOX=Rect2(1064,376,186,43)
const DRAW_PILE=Rect2(1097,521,121,174)
const AREA=Rect2(18,80,1012,502)
const OWN_BOARD=Rect2(18,341,1012,241)
const HAND_AREA=Rect2(22,588,1006,132)
const SKILL_BOX=Rect2(160,526,123,42)
const QUIT_NO=Rect2(403,390,218,60)
const QUIT_YES=Rect2(659,390,218,60)
const RESULT_HOME=Rect2(365,390,170,60)
const RESULT_LEVEL=Rect2(555,390,170,60)
const RESULT_AGAIN=Rect2(745,390,170,60)
const HAND_ROW=2
const THINK_FRAME_SHARE=.085
const SNAP_SECONDS=.16
const LEFT=17
const RIGHT=1031
var duel=Rules.new()
var net=preload("res://scripts/crossline/lan_table.gd").new()
var difficulty=CPU.EASY
var selected=NONE
var hover=NONE
var pressed=NONE
var pointer=Vector2.ZERO
var origin=Vector2.ZERO
var dragging=false
var snap={}
var pointer_id=-99
var swaps=[]
var scroll=[0,0,0]
var legal_by_source={}
var pending=[]
var confirm_exit=false
var deck_name=""
var preset=false
var fallback_reason=""
var ai_delay=0.0
var plan=null
var note=""
var note_time=0.0
var aiming=false
var replacing=false
var first_target=-1
var action_text=""
var flight={}
var elapsed=0.0
var clock=0.0
var anim_time=0.0
var floats=[]
var logged=false
var panel=preload("res://scripts/crossline/status_panel.gd").new()
var unit_fx=preload("res://scripts/crossline/unit_fx.gd").new()
var trap_fx=preload("res://scripts/crossline/trap_fx.gd").new()

func clear_fx():
	trap_fx.clear()
	unit_fx.clear()

func prepare_table(g):
	clear_fx()
	var menu=g.terminal.crossline
	var book=menu.book_for(g)
	difficulty=menu.setup.level
	plan=null
	fallback_reason=book.play_issue(book.current.cards)
	preset=fallback_reason!=""
	deck_name="示范卡组" if preset else book.current.name

func open(g,seed_value=-1):
	net.stop()
	prepare_table(g)
	var book=g.terminal.crossline.builder.book
	var deck=Samples.PRESET if preset else book.current.cards
	var seed_id=randi() if seed_value<0 else seed_value
	var enemy=book.LEADERS[(book.LEADERS.find(book.leader)+1+seed_id%(book.LEADERS.size()-1))%book.LEADERS.size()]
	var leader_info=Samples.HEROES[enemy]
	var groups=Samples.PACK.leaders
	var partner=groups[(groups.find_custom(func(row):return row.id==enemy)+10)%groups.size()].faction
	var opponent=book.route_deck(leader_info.faction,partner,int(leader_info.route=="B"))
	if not duel.start([book.leader,enemy],[deck,opponent],seed_id):return
	show_table(g)

func show_table(g):
	var menu=g.terminal.crossline
	swaps=[]
	scroll=[0,0,0]
	confirm_exit=false
	logged=false
	legal_by_source.clear()
	note_time=0
	elapsed=0
	clock=0
	anim_time=0
	flight={}
	action_text=""
	floats.clear()
	reset_input()
	menu.change(g,"duel")

func reset_input():
	panel.reset()
	snap={}
	selected=NONE
	aiming=false
	replacing=false
	first_target=-1
	pending=[]
	hover=NONE
	pressed=NONE
	dragging=false
	pointer_id=-99
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func back(g):
	clear_fx()
	if confirm_exit:confirm_exit=false
	elif duel.opening:
		net.stop()
		g.terminal.crossline.prepare_match(g)
	elif duel.winner!=Rules.NONE:
		net.stop()
		var menu=g.terminal.crossline
		menu.change(g,"home")
		menu.focus=menu.PLAY
	elif selected==NONE:confirm_exit=true
	reset_input()
	note_time=0

func tick(g,dt):
	if confirm_exit:return
	elapsed+=dt
	if g.smooth_camera:clock+=dt
	note_time=maxf(0,note_time-dt)
	if not g.smooth_camera and (trap_fx.active() or unit_fx.active()):clear_fx()
	if not snap.is_empty():
		snap.time-=dt
		if snap.time<=0 or not g.smooth_camera:snap={}
	# Sequence the impact after the last trap, including the remainder of its final frame.
	var remaining=trap_fx.tick(dt) if trap_fx.active() else dt
	if not trap_fx.active():
		anim_time=maxf(0,anim_time-remaining)
		if unit_fx.active():unit_fx.tick(g,remaining)
	if net.mode!="" or duel.opening or duel.winner!=Rules.NONE:return
	if duel.turn==1:
		ai_delay-=dt
		if trap_fx.active() or unit_fx.active():return
		if difficulty>=CPU.DANGER:
			# Work during the existing pause between plays. Never use a future
			# move from this search after a draw, a trigger or a board change.
			if plan==null:plan=CPU.plan(duel.observation(1),duel.cards,difficulty)
			var choice=plan.advance(maxi(1100,roundi(dt*1000000*THINK_FRAME_SHARE)))
			if ai_delay<=0 and not choice.is_empty():commit(g,choice)
		elif ai_delay<=0:commit(g,CPU.pick(duel.observation(1),duel.cards,difficulty))

func tell(message):
	note=message
	note_time=2.1

func begin(g):
	if net.mode!="":
		swaps.sort()
		net.swap(g,0,swaps)
		return
	var view=duel.observation(1)
	duel.mulligan(1,CPU.redraw(view.seats[1].hand,duel.cards,difficulty,view.first!=1))
	swaps.sort()
	duel.mulligan(0,swaps)
	started(g)

func started(g):
	reset_input()
	refresh_moves()
	action_text="我方先手" if duel.first==0 else "对手先手"
	ai_delay=1.05
	elapsed=0
	g.sound("step")

static func opening_box(i):
	return Rect2(146+201*i,217,184,242)

static func lane(side):
	return Rect2(26,344 if side==0 else 188,996,129)

static func leader_box(side):
	return Rect2(43,476,112,102) if side==0 else Rect2(893,84,112,102)

static func slot(kind,side,i=0):
	var x=902
	if kind==GEAR:x=347+87*i
	elif kind==TRAP:x=569+84*i
	if side==1:x=1048-x
	return Rect2(x-34,482 if side==0 else 90,68,90)

static func arrow_box(row,step):
	var y=HAND_AREA.get_center().y if row==HAND_ROW else lane(row).get_center().y
	return Rect2(20 if step<0 else 986,y-27,42,54)

func row_count(row):
	return duel.sides[0].hand.size() if row==HAND_ROW else duel.sides[row].units.size()

# Compress the spacing first. At the minimum readable width, slide a window
# over the row instead of imposing any gameplay limit.
func layout(row,amount=-1):
	var hand=row==HAND_ROW
	var n=row_count(row) if amount<0 else amount
	var width=94.0 if hand else clampf(930.0/maxi(n,1)-6.0,67.0,92.0)
	var gap=clampf((925.0-width)/maxi(1,n-1),52.0,width+8) if hand else width+6
	var count=mini(n,1+floori((925.0-width)/gap))
	var start=clampi(scroll[row],0,n-count)
	var span=width+gap*(count-1)
	var y=HAND_AREA.get_center().y if hand else lane(row).get_center().y
	return {"first":start,"end":start+count,"limit":n-count,"step":gap,
		"box":Rect2(524-span*.5,y-width*.65625,width,width*1.3125)}

static func back_box(count,i):
	var step=clampf(420.0/maxi(1,count-1),13,53)
	return Rect2(640+(i-(mini(count,31)-1)*.5)*step-35,-34,70,100)

static func cell(info,i):
	var r=info.box
	r.position.x+=info.step*(i-info.first)
	return r

func row_box(row,i):
	return cell(layout(row),i)

func row_scroll(row,step):
	panel.reset()
	scroll[row]=clampi(scroll[row]+step,0,layout(row).limit)
	hover=NONE

func reveal(row,index):
	var info=layout(row)
	if index<info.first:scroll[row]=index
	elif index>=info.end:scroll[row]=mini(info.limit,info.first+index-info.end+1)

func unit_box(side,uid):
	if uid==0:return leader_box(side)
	var list=duel.sides[side].units
	for i in list.size():
		if list[i].uid==uid:return row_box(side,i)
	return lane(side)

func element_box(at):
	match at.x:
		HAND:return row_box(HAND_ROW,at.z)
		UNIT,LEADER:return unit_box(at.y,at.z)
		SKILL:return SKILL_BOX
		TRAP,FIELD,GEAR:return slot(at.x,at.y,at.z)
		END_TURN:return BUTTON
		DECK:return DRAW_PILE
		LANE:return lane(at.y)
		USE:return USE_BOX
		MULLIGAN:return opening_box(at.z)
		ACCEPT:return START_BOX
		PREVIOUS,NEXT:return arrow_box(at.y,-1 if at.x==PREVIOUS else 1)
	return Rect2()

func hit(p):
	if confirm_exit:
		if QUIT_NO.has_point(p):return Vector3i(CANCEL,0,0)
		if QUIT_YES.has_point(p):return Vector3i(LEAVE,0,0)
		return NONE
	if duel.winner!=Rules.NONE:
		if RESULT_HOME.has_point(p):return Vector3i(HOME,0,0)
		if RESULT_LEVEL.has_point(p):return Vector3i(LEVEL,0,0)
		if RESULT_AGAIN.has_point(p):return Vector3i(AGAIN,0,0)
		return NONE
	if EXIT_BOX.has_point(p):return Vector3i(EXIT,0,0)
	if duel.opening:
		for i in Rules.HAND:
			if opening_box(i).has_point(p):return Vector3i(MULLIGAN,0,i)
		if START_BOX.has_point(p):return Vector3i(ACCEPT,0,0)
		return NONE
	if SKILL_BOX.has_point(p):return Vector3i(SKILL,0,0)
	if BUTTON.has_point(p):return Vector3i(END_TURN,0,0)
	if DRAW_PILE.has_point(p):return Vector3i(DECK,0,0)
	if USE_BOX.has_point(p) and selected!=NONE:return Vector3i(USE if show_use() else CANCEL,0,0)
	if Rect2(390,0,620,76).has_point(p):return Vector3i(BACKS,1,0)
	for side in 2:
		if leader_box(side).has_point(p):return Vector3i(LEADER,side,0)
		for kind in [GEAR,TRAP,FIELD]:
			for j in (2 if kind==GEAR else 3 if kind==TRAP else 1):
				if slot(kind,side,j).has_point(p):return Vector3i(kind,side,j)
	for row in 3:
		if not (HAND_AREA if row==HAND_ROW else lane(row)).has_point(p):continue
		var info=layout(row)
		# While carrying equipment or a field, even the crowded row's
		# scroll arrows are part of our drop surface.
		if row!=0 or not (dragging and placing()):
			if info.first>0 and arrow_box(row,-1).has_point(p):return Vector3i(PREVIOUS,row,0)
			if info.first<info.limit and arrow_box(row,1).has_point(p):return Vector3i(NEXT,row,0)
		if row==HAND_ROW and selected.x==HAND and info.first<=selected.z and selected.z<info.end:
			if cell(info,selected.z).has_point(p):return selected
		for j in range(info.end-1,info.first-1,-1):
			var bounds=cell(info,j)
			if row==HAND_ROW:
				if bounds.has_point(p) and not unit_fx.in_transit(0,j):return Vector3i(HAND,0,j)
			else:
				var uid=duel.sides[row].units[j].uid
				if unit_fx.box(row,uid,bounds).has_point(p):return Vector3i(UNIT,row,uid)
		if row!=HAND_ROW:return Vector3i(LANE,row,0)
	if dragging and placing() and OWN_BOARD.has_point(p):return Vector3i(LANE,0,0)
	return NONE

func card_at(at):
	if at==NONE or at.y not in [0,1]:return ""
	var s=duel.sides[at.y]
	match at.x:
		HAND,MULLIGAN:
			if at.y==0 and at.z<s.hand.size():return s.hand[at.z]
		UNIT:
			var u=duel.unit(at.y,at.z)
			if u!=null:return u.id
		GEAR:
			if at.z<s.gear.size():return s.gear[at.z].id
		FIELD:return duel.field(at.y)
		TRAP:
			if at.y==0 and at.z<s.traps.size():return s.traps[at.z]
	return ""

# The panel pins a visible fighter or a local hand card for scrolling.
func inspecting():
	if trap_fx.active() or confirm_exit or duel.opening or duel.winner!=Rules.NONE:return false
	return panel.active() or card_at(hover)!=""

# A pointer move redraws every visible card. Group legal moves once after a
# state change instead of rescanning every combination on each frame.
func refresh_moves():
	legal_by_source.clear()
	if duel.turn!=0:return
	for move in duel.moves():
		var from=NONE
		match move.type:
			"play":from=Vector3i(HAND,0,move.index)
			"skill":from=Vector3i(SKILL,0,0)
			"attack":from=Vector3i(LEADER if move.source==0 else UNIT,0,move.source)
			_:continue
		if not legal_by_source.has(from):legal_by_source[from]=[]
		legal_by_source[from].append(move)

func choices(at):
	return legal_by_source.get(at,[])

func direct():
	return pending.size()==1 and pending[0].target==Rules.NONE and not pending[0].has("replace")

func instant_art():
	if selected.x!=HAND or pending.is_empty():return false
	var c=duel.cards[card_at(selected)]
	return c.category==2 and not c.trap

func needs_aim():
	return not aiming and instant_art() and pending[0].target>=0

func placing():
	return selected.x==HAND and not pending.is_empty() and duel.cards[card_at(selected)].category in [1,3]

func show_use():
	if first_target>0:return not pending[0].has("second")
	return (not placing() and (direct() or needs_aim()))

func destination(at,keyboard=false):
	if pending.is_empty():return {}
	# Only a deliberate drop on our half (or a keyboard-confirmed slot) can
	# equip or replace a field. A tap on the hand just previews the card.
	if placing():
		if at.y!=0:return {}
		var gear=duel.cards[card_at(selected)].category==1
		var mount=GEAR if gear else FIELD
		if replacing or keyboard:
			if at.x!=mount:return {}
		elif not dragging or at.x not in [LANE,UNIT,LEADER,GEAR,FIELD,TRAP,SKILL]:return {}
		if direct():return pending[0]
		if at.x==GEAR:
			for move in pending:
				if move.replace==at.z:return move
			return {}
		return {"type":"replace"}
	# An instant art is dropped before targeting, even if dropped on a unit.
	# No mana, trap, or once-per-turn effect is spent until confirmation.
	if not aiming and instant_art() and at.x in [LANE,UNIT,LEADER,USE]:
		return {"type":"aim"} if needs_aim() else pending[0]
	if at.x==USE and first_target>0:return pending[0] if show_use() else {}
	if at.x==USE and direct():return pending[0]
	if at==selected and direct() and not dragging:return pending[0]
	if pending[0].target>=0:
		if at.x in [UNIT,LEADER] and at.y==duel.target_side(0,at.z):
			for move in pending:
				if first_target>0:
					if move.get("second",-1)==at.z:return move
				elif move.target==at.z:
					if move.has("second") or (pending.size()>1 and selected.x==HAND and card_at(selected)=="passenger"):
						return {"type":"pair","target":at.z}
					return move
		if dragging and not aiming and selected.x==HAND and at.x==LANE and at.y==0:
			return {"type":"aim"}
		return {}
	if at.y!=0:return {}
	if selected.x==SKILL:
		if at.x in [LANE,UNIT,LEADER]:return pending[0]
	elif selected.x==HAND:
		var c=duel.cards[card_at(selected)]
		if c.category==0 and at.x in [LANE,UNIT]:return pending[0]
		if c.get("trap",false) and at.x==TRAP and at.z>=duel.sides[0].traps.size():return pending[0]
	return {}

# Only highlight the destination slots that would actually change. Empty
# space between the rows is also a forgiving drop surface for equipment.
func lit(at):
	if placing():
		if not dragging and not replacing:return false
		if duel.cards[card_at(selected)].category==3:return at.y==0 and at.x==FIELD
		return at.y==0 and at.x==GEAR and (not direct() or at.z==duel.sides[0].gear.size())
	return (aiming or not instant_art()) and not destination(at).is_empty()

func prompt():
	if selected==NONE:return ""
	var m=pending[0]
	if placing():
		if replacing:return "选择要替换的装备，取消不扣费"
		if m.has("replace"):
			if dragging and hover.x==GEAR and hover.y==0:return "松开替换「%s」"%duel.cards[card_at(hover)].name
			if dragging and not destination(hover).is_empty():return "松开后选择要替换的装备"
			return "拖到我方场上选替换，或直接拖到装备位"
		if duel.cards[card_at(selected)].category==3:
			var ready=dragging and not destination(hover).is_empty()
			if duel.field(0)!="":return ("松开替换「%s」" if ready else "拖到我方场上，替换「%s」")%duel.cards[duel.field(0)].name
			if ready:return "松开放置场地"
			return "拖到我方场上放置场地"
		if dragging and not destination(hover).is_empty():return "松开装备至主战"
		return "拖到我方场上，装备给主战"
	if m.has("second"):
		if duel.cards[card_at(selected)].get("rule",{}).get("second")=="unit":
			return "再选择一名敌方干员决斗" if first_target>0 else "先选择一名友方干员决斗"
		if first_target>0:return "再选择一名获得强化的友方干员"
		if aiming:return "先选择要牺牲的友方干员"
	if first_target>0:return "可再选一名敌方干员，或点「仅选一名」"
	if needs_aim():return "拖到召唤区，再选择目标"
	if not aiming and instant_art():return "拖到召唤区，立即生效"
	if m.type=="attack":
		if m.target==0:return "选择敌方主战"
		if duel.has_trait(duel.unit(1,m.target),"block"):return "先攻击带阻挡的干员"
		return "先击败敌方干员，才能攻击主战"
	if m.target>=0:
		if duel.target_side(0,m.target)==0:
			return "选择带护盾的友方干员" if card_at(selected)=="skill_convert" else "选择一名友方干员"
		if card_at(selected) in ["texas","angelina"]:return "选择一名低费敌方干员"
		if card_at(selected)=="passenger" and pending.size()>1:return "选择一至两名敌方干员"
		return "选择一名敌方干员" if m.target>0 else "选择敌方主战"
	if m.type=="skill":return "点击使用技能"
	return "选择空陷阱位" if duel.cards[card_at(selected)].get("trap",false) else "选择我方召唤区"

func unavailable(at):
	var s=duel.sides[0]
	if at.x in [UNIT,LEADER] and duel.can_attack(0,at.z):
		return "敌方干员处于潜行中，主战仍受保护"
	if at.x==HAND:
		var c=duel.cards[card_at(at)]
		if duel.cost(0,c,at.z)>s.mana:return "费用不足"
		match c.get("rule",{}).get("op",""):
			"sac_buff_other":return "需要两名不同的友方干员"
			"force_duel":return "需要一名友方和一名可选敌方干员"
			"spend_all_mercenary":return "支付后还须至少剩余 1 费"
			"buff_ranged_extra_atk":return "需要一名远程干员"
			"few_super_buff":return "在场友方干员须有 1 或 2 名"
			"civilight_comeback","comeback_wave":return "主战生命不高于 %d 时可用"%c.rule.hp_cap
			"buff_injured_ally":return "需要一名受伤的友方干员"
			"clone_unit":return "需要一名非核心且非召唤的友方干员"
		if card_at(at)=="skill_ember":return "还没有可复活的己方干员"
		if card_at(at)=="skill_convert":return "没有带护盾的友方干员"
		if not c.get("trap",false):return "当前没有可指定的目标"
		if c.get("trap",false) and card_at(at) in s.traps:return "同名陷阱不能重复布置"
		return "陷阱位已满"
	if at.x==SKILL:
		if s.cd>0:return "技能冷却中"
		return "费用不足" if s.mana<Samples.HEROES[s.leader].cost else "当前没有可指定的目标"
	if at.x==LEADER and duel.attack_power(0,0)==0:return "请先装备武器或提高攻击力"
	if at.x==UNIT:
		var u=duel.unit(0,at.z)
		if u.stopped:return "干员处于停滞状态"
	return "本回合不能再攻击"

func select_source(at):
	aiming=false
	replacing=false
	first_target=-1
	pending=choices(at)
	selected=NONE if pending.is_empty() else at
	note_time=0
	if pending.is_empty():tell(unavailable(at))

func tap(g,at,keyboard=false):
	match at.x:
		EXIT,CANCEL:back(g)
		LEAVE,LEVEL:
			net.stop()
			plan=null
			reset_input()
			g.terminal.crossline.prepare_match(g)
		HOME:
			net.stop()
			var menu=g.terminal.crossline
			menu.change(g,"home")
			menu.focus=menu.PLAY
			reset_input()
		AGAIN:
			if net.mode!="":net.rematch(g)
			else:open(g)
		MULLIGAN:
			if net.waiting:return
			if at.z in swaps:swaps.erase(at.z)
			else:swaps.append(at.z)
			g.sound("step")
		ACCEPT:begin(g)
		PREVIOUS,NEXT:row_scroll(at.y,-1 if at.x==PREVIOUS else 1)
		END_TURN:
			if duel.turn==0:commit(g,Rules.PASS)
		_:
			if duel.turn!=0 or duel.opening or confirm_exit or duel.winner!=Rules.NONE:return
			if selected!=NONE:
				var move=destination(at,keyboard)
				if not move.is_empty():
					commit(g,move)
					return
				if at==NONE or at==selected:
					reset_input()
					note_time=0
					return
				if at.y==1:
					if at.x==LEADER and duel.protected_leader(1):tell("敌方还有干员，主战受保护")
					elif at.x==UNIT and duel.unit(1,at.z).hidden:tell("潜行中的干员无法被指定")
					else:tell(prompt())
					return
			if (aiming or replacing or placing()) and at.x!=HAND:
				tell(prompt())
				return
			if at.y==0 and at.x in [HAND,UNIT,LEADER,SKILL]:select_source(at)
			elif selected!=NONE:tell(prompt())

func commit(g,move,released=Rect2(),update={},received=false):
	if net.waiting and not received:return
	if move.type in ["aim","replace","pair"]:
		replacing=move.type=="replace"
		aiming=not replacing
		if move.type=="pair":
			first_target=move.target
			pending=pending.filter(func(m):return m.target==first_target)
		note_time=0
		g.sound("step")
		return
	if net.mode!="" and not received:
		if duel.turn!=0:return
		if net.mode=="join":
			net.request(move)
			reset_input()
			return
	var side=duel.turn
	var played=""
	var s=duel.sides[side]
	var start=leader_box(side).get_center()
	var finish=lane(side).get_center()
	var glide={}
	var text=""
	var who="我方" if side==0 else "对手"
	var before=duel.sides[0].hand.size()
	var counts=[duel.sides[0].units.size(),duel.sides[1].units.size()]
	match move.type:
		"attack":
			start=unit_box(side,move.source).get_center()
			finish=unit_box(1-side,move.target).get_center()
			var actor=duel.unit(side,move.source)
			text=who+("主战" if move.source==0 else duel.cards[actor.id].name)+"攻击"
		"skill":
			text=who+" · "+Samples.HEROES[s.leader].name
			if move.target>=0:finish=unit_box(duel.target_side(side,move.target),move.target).get_center()
		"play":
			start=row_box(HAND_ROW,move.index).get_center() if side==0 else Vector2(667,34)
			var card=s.hand[move.index]
			if side==1 and not update.is_empty():card=update.played
			var c=duel.cards.get(card,{})
			if not c.is_empty() and not c.get("trap",false):
				played=card
				text=who+" · "+c.name
			if c.is_empty() or c.get("trap",false):
				finish=slot(TRAP,side,s.traps.size()).get_center()
				if side==1:
					text="对手布置了陷阱"
			elif c.category in [1,3]:
				var mount=slot(GEAR,side,move.get("replace",s.gear.size())) if c.category==1 else slot(FIELD,side)
				finish=mount.get_center()
				if side==0 and g.smooth_camera:
					# For a second-step replacement or keyboard confirmation,
					# the selected card is still waiting in the hand.
					var from=released if released.has_area() else row_box(HAND_ROW,move.index)
					if released.has_area() or HAND_AREA.has_point(from.get_center()):
						glide={"card":card,"from":from,"to":mount,"time":SNAP_SECONDS}
			elif move.target>=0:finish=unit_box(duel.target_side(side,move.target),move.target).get_center()
		"end":text="对手回合" if side==0 else "我方回合"
	var viewed=hover
	var board=unit_fx.snapshot(self) if g.smooth_camera else {}
	var previous=[]
	if g.smooth_camera or net.mode=="lan":
		for seat in duel.sides:previous.append(seat.traps.duplicate())
	if not update.is_empty():net.apply_view(duel,update)
	elif not duel.act(side,move):return
	if net.mode=="lan":net.publish(duel,"update",move,played,previous)
	if duel.winner!=Rules.NONE:confirm_exit=false
	clear_fx()
	if g.smooth_camera:trap_fx.play(g,self,previous)
	plan=null
	reset_input()
	refresh_moves()
	note_time=0
	for i in 3:scroll[i]=clampi(scroll[i],0,layout(i).limit)
	for i in 2:
		if counts[i]<duel.sides[i].units.size():
			reveal(i,duel.sides[i].units.size()-1)
			finish=unit_box(i,duel.sides[i].units.back().uid).get_center()
	if duel.sides[0].hand.size()>before:reveal(HAND_ROW,duel.sides[0].hand.size()-1)
	if g.smooth_camera:unit_fx.play(g,self,board)
	if side==1 and viewed!=NONE and hit(pointer)==viewed:
		hover=viewed
		panel.show_target(self,hover)
	floats=[]
	for event in duel.events:
		if event.text.begins_with("触发") or event.text.begins_with("疲劳"):text=event.text
		elif event.text=="主战受干员保护":text=("我方" if event.side==0 else "敌方")+event.text
		if event.value:
			var point=unit_box(event.side,event.uid).get_center() if duel.unit(event.side,event.uid)!=null else finish
			if g.smooth_camera and board.rows[event.side].has(event.uid):
				var r=board.rows[event.side][event.uid].box
				point=r.get_center()-Vector2(0,r.size.y*.36)
			for item in unit_fx.leaving:
				if item.uid==event.uid:point=item.box.get_center()-Vector2(0,item.box.size.y*.36)
			floats.append({"pos":point,"value":event.value})
	action_text=text
	anim_time=.64 if g.smooth_camera else 0.0
	snap=glide
	flight={} if move.type=="end" or not snap.is_empty() else {"from":start,"to":finish,"attack":move.type=="attack"}
	ai_delay=.89 if move.type=="end" else .74
	if duel.winner!=Rules.NONE and not logged:
		logged=true
		var kind="cpu" if net.mode=="" else net.mode
		g.terminal.crossline.records.match_finished(kind,duel.winner==0,duel,difficulty if kind=="cpu" else -1)
	if duel.winner!=Rules.NONE:g.sound("clear" if duel.winner==0 else "over",-13)
	elif move.type=="attack":g.sound("hit",-17)
	elif move.type=="skill":g.sound("cast",-16)
	else:g.sound("step",-13)

# Follow the pointer without frame interpolation. Only the last few pixels
# into the hand or mount animate; a new interaction takes priority immediately.
func drag_box():
	var offset=Vector2(clampf((524-pointer.x)*.18,-58,58),-91)
	var center=(pointer+offset).clamp(Vector2(58,75),Vector2(1222,645))
	return Rect2(center-Vector2(51,67),Vector2(102,134))

func down(at,index):
	if pointer_id!=-99 or panel.finger!=-99:return
	if panel.active() and inspecting() and panel.BOX.has_point(at):
		panel.down(at,index)
		return
	panel.reset()
	if trap_fx.active() or unit_fx.active():
		var before_skip=hit(at)
		clear_fx()
		# Skipping must not hit a hidden result or a different moving unit.
		if duel.winner!=Rules.NONE or (before_skip.x==UNIT and hit(at)!=before_skip):return
	snap={}
	pointer_id=index
	dragging=false
	origin=at
	pointer=at
	pressed=hit(at)
	hover=pressed
	panel.show_target(self,pressed,true)

func motion(at,index):
	if panel.finger!=-99:
		if index==panel.finger:panel.motion(at)
		return
	if pointer_id!=-99 and index!=pointer_id:return
	pointer=at
	if pointer_id==-99 and panel.active() and panel.BOX.has_point(at):
		if index==-1:Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
		return
	hover=hit(at)
	if not panel.pinned or dragging:
		if hover.x in [UNIT,LEADER,SKILL,HAND]:
			if hover!=panel.focus:panel.show_target(self,hover)
		elif hover!=NONE and hover.x!=LANE:panel.reset()
	if index==-1:Input.set_default_cursor_shape(Input.CURSOR_ARROW if hover==NONE else Input.CURSOR_POINTING_HAND)
	if index!=pointer_id or dragging or at.distance_to(origin)<(9 if index<0 else 13):return
	# A finger can drift while confirming a highlighted slot or unit.
	# Keep the pending action instead of starting an attack underneath it.
	if (aiming or replacing) and not destination(pressed).is_empty():return
	dragging=true
	panel.reset()
	if pressed.y==0 and pressed.x in [HAND,UNIT,LEADER,SKILL] and duel.turn==0:
		select_source(pressed)
		hover=hit(at)

func up(g,at,index,cancelled=false):
	if panel.finger!=-99:
		if panel.finger==index:panel.up(at,cancelled)
		return
	if index!=pointer_id:return
	if cancelled:
		reset_input()
		return
	# A short, fast flick can have no intermediate motion event.
	motion(at,index)
	var dest=hover
	var old=pressed
	var moved=dragging
	var drop=destination(dest) if moved and old==selected and old!=NONE else {}
	var released=drag_box() if moved and old==selected and placing() and g.smooth_camera else Rect2()
	pointer_id=-99
	pressed=NONE
	dragging=false
	if not moved:
		if old==dest or ((aiming or replacing) and not destination(old).is_empty() and not destination(dest).is_empty()):
			tap(g,dest)
		return
	var delta=at-origin
	if absf(delta.x)>42 and absf(delta.x)>absf(delta.y)*1.6 and old.x in [HAND,LANE,UNIT]:
		var row=HAND_ROW if old.x==HAND else old.y
		if layout(row).limit>0 and (HAND_AREA if row==HAND_ROW else lane(row)).has_point(at):
			row_scroll(row,roundi(-delta.x/51.0))
			reset_input()
			return
	if old==selected and old!=NONE:
		if not drop.is_empty() and dest!=old:
			commit(g,drop,released)
			return
		if dest.x==HAND or dest==old:note_time=0
		elif placing():tell("已取消，拖到我方场上使用")
		elif dest.y==1 and dest.x==LEADER and duel.protected_leader(1):tell("敌方还有干员，主战受保护")
		elif dest.y==1 and dest.x==UNIT and duel.unit(1,dest.z).hidden:tell("潜行中的干员无法被指定")
		else:tell(prompt())
		reset_input()
		if released.has_area():
			snap={"card":card_at(old),"from":released,"to":row_box(HAND_ROW,old.z),"time":SNAP_SECONDS}

func wheel(at,step):
	if dragging or duel.opening or confirm_exit or duel.winner!=Rules.NONE:return
	if panel.finger!=-99:return
	if panel.active() and inspecting() and (panel.BOX.has_point(at) or hit(at)==panel.focus):
		panel.scroll(step*88)
		return
	if unit_fx.active() and not trap_fx.active():unit_fx.clear()
	for row in 3:
		if (HAND_AREA if row==HAND_ROW else lane(row)).has_point(at):
			row_scroll(row,step)
			return

func stops():
	if confirm_exit:return [Vector3i(CANCEL,0,0),Vector3i(LEAVE,0,0)]
	if duel.winner!=Rules.NONE:return [Vector3i(AGAIN,0,0),Vector3i(LEVEL,0,0),Vector3i(HOME,0,0)]
	if duel.opening:
		var order=[Vector3i(ACCEPT,0,0)]
		for i in Rules.HAND:order.append(Vector3i(MULLIGAN,0,i))
		return order
	var order=[]
	if show_use() and first_target<0:order.append(Vector3i(USE,0,0))
	elif placing():
		if direct():
			var gear=duel.cards[card_at(selected)].category==1
			order.append(Vector3i(GEAR if gear else FIELD,0,duel.sides[0].gear.size() if gear else 0))
		else:
			for m in pending:order.append(Vector3i(GEAR,0,m.replace))
	elif not pending.is_empty():
		for m in pending:
			var uid=m.get("second",-1) if first_target>0 else m.target
			if uid<0:continue
			var loc=Vector3i(LEADER if uid==0 else UNIT,duel.target_side(0,uid),uid)
			if loc not in order:order.append(loc)
		if first_target>0 and show_use():order.append(Vector3i(USE,0,0))
	for i in duel.sides[0].hand.size():order.append(Vector3i(HAND,0,i))
	for u in duel.sides[0].units:
		var loc=Vector3i(UNIT,0,u.uid)
		if loc not in order:order.append(loc)
	order.append_array([Vector3i(LEADER,0,0),Vector3i(SKILL,0,0),Vector3i(END_TURN,0,0)])
	if pending.is_empty():
		for u in duel.sides[1].units:order.append(Vector3i(UNIT,1,u.uid))
		order.append(Vector3i(LEADER,1,0))
	return order

func key(g,code):
	if (pointer_id!=-99 or panel.finger!=-99) and code!=KEY_ESCAPE:return
	if code in [KEY_PAGEUP,KEY_PAGEDOWN] and panel.active() and inspecting():
		panel.scroll(panel.PAGE*(1 if code==KEY_PAGEDOWN else -1))
		return
	if (trap_fx.active() or unit_fx.active()) and code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER,KEY_J,KEY_E,KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S]:
		clear_fx()
		if duel.winner!=Rules.NONE:return
	if code==KEY_ESCAPE:
		back(g)
		return
	if code==KEY_E and not confirm_exit and not duel.opening and duel.winner==Rules.NONE:
		tap(g,Vector3i(END_TURN,0,0))
		return
	var order=stops()
	if code in [KEY_LEFT,KEY_UP,KEY_A,KEY_W,KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S,KEY_TAB]:
		var delta=-1 if code in [KEY_LEFT,KEY_UP,KEY_A,KEY_W] else 1
		hover=order[posmod(order.find(hover)+delta,order.size())] if hover in order else order[0]
		panel.show_target(self,hover)
		if hover.x==HAND:reveal(HAND_ROW,hover.z)
		if hover.x==UNIT:reveal(hover.y,duel.sides[hover.y].units.find(duel.unit(hover.y,hover.z)))
	elif code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_J]:
		var old=selected
		var was_aiming=aiming
		var old_target=first_target
		tap(g,hover if hover in order else order[0],true)
		if selected!=NONE and (selected!=old or aiming!=was_aiming or old_target!=first_target):
			hover=stops()[0]
			panel.show_target(self,hover)
			if hover.x==UNIT:reveal(hover.y,duel.sides[hover.y].units.find(duel.unit(hover.y,hover.z)))

func handle(g,event):
	if event is InputEventKey:
		if event.pressed and not event.echo:key(g,event.keycode)
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:down(event.position,event.index)
		else:up(g,event.position,event.index,event.canceled)
	elif event is InputEventScreenDrag:motion(event.position,event.index)
	elif event is InputEventMouse and event.device!=InputEvent.DEVICE_ID_EMULATION:
		var p=event.position
		if event is InputEventMouseMotion:motion(p,-1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:down(p,-1)
			else:up(g,p,-1,event.canceled)
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:back(g)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			wheel(p,1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)

func match_label():
	if net.mode=="":return CPU.LEVELS[difficulty]
	return "局域网 · 房主" if net.mode=="lan" else "局域网 · 加入"

func draw(g):
	View.draw(g,self)
