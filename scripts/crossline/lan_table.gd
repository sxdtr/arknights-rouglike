extends RefCounted
## The host owns the RNG and rule engine. Only the guest's perspective travels
## to the other screen. UIDs are global so moves never need seat conversion.
const Link=preload("res://scripts/crossline/lan_link.gd")
const Book=preload("res://scripts/crossline/decks.gd")
const Samples=Book.Samples
var link=Link.new()
var mode=""
var stage=""
var message=""
var guest=""
var guest_deck=[]
var address=""
var revision=0
var waiting=false
var again=[false,false]
var hello=false
var deadline=0

func stop():
	link.stop()
	stage=""
	mode=""
	message=""
	waiting=false
	guest=""
	guest_deck=[]
	again=[false,false]
	hello=false
	deadline=0

func offer(kind):
	stop()
	mode=kind
	stage="prepare"
	if kind=="join":link.search()

func connect_table():
	message=""
	if mode=="lan":
		link.host()
		stage="listen"
	else:
		link.join_room(address)
		stage="connect"
		deadline=Time.get_ticks_msec()+10000
	if link.error!="":failed(link.error)

func failed(text):
	offer(mode)
	message=text

func tick(g):
	if mode=="" or stage=="lost":return
	var menu=g.terminal.crossline
	var b=menu.battle
	var packets=link.poll()
	if link.error!="" or (deadline>0 and Time.get_ticks_msec()>=deadline):
		var reason=link.error if link.error!="" else "连接超时，请重新加入"
		if stage=="match" and b.duel.winner!=b.Rules.NONE:
			link.stop()
			message="对手已离开"
			stage="lost"
		else:
			if stage=="match":
				b.clear_fx()
				b.reset_input()
				menu.change(g,"setup")
			failed(reason)
		return
	if link.connected and not hello:
		hello=true
		deadline=Time.get_ticks_msec()+10000
		if mode=="join":link.send({"op":"hello"})
	for msg in packets:
		if not receive(g,msg):
			link.error="对局数据不一致，请重新加入"
			break

func receive(g,msg):
	var menu=g.terminal.crossline
	var book=menu.builder.book
	var b=menu.battle
	var d=b.duel
	if mode=="lan":
		if stage=="listen" and msg.op=="hello":
			stage="approve"
			deadline=0
			link.send({"op":"welcome"})
			return true
		if stage=="deck" and msg.op=="deck" and msg.get("leader") in Book.LEADERS and msg.get("cards") is Array and msg.cards.size()==Book.LIMIT and book.storable(msg.cards) and book.valid_cards(msg.cards):
			guest=msg.leader
			guest_deck=msg.cards
			start(g)
			return true
	else:
		if stage=="connect" and msg.op=="welcome":
			stage="waiting"
			deadline=0
			return true
		if stage=="waiting" and msg.op=="request":
			link.send({"op":"deck","cards":loadout(book),"leader":book.leader})
			stage="deck"
			deadline=Time.get_ticks_msec()+10000
			return true
		if msg.op=="open" and (stage=="deck" or (stage=="match" and d.winner!=d.NONE and again[0])):
			if not valid(msg,d) or not msg.opening or msg.sides[0].leader!=book.leader or msg.sides[1].leader!="":return false
			b.prepare_table(g)
			apply_view(d,msg)
			opened(g)
			return true
	if stage!="match":return false
	if msg.op=="again" and d.winner!=d.NONE:
		again[1]=true
		if mode=="lan" and again[0]:start(g)
		return true
	if mode=="lan":
		if msg.op=="swap" and d.opening and msg.get("indices") is Array and msg.indices.size()<=5:
			for n in msg.indices:
				if not n is float or n!=floor(n):return false
			return swap(g,1,Samples.integers(msg.indices))
		if msg.op=="move" and msg.get("seq")==revision and d.turn==1 and not d.opening and d.winner==d.NONE:
			if not msg.get("move") is Dictionary:return false
			var move=msg.move
			for k in move:
				if k=="type":
					if not move[k] is String:return false
				elif not move[k] is float or absf(move[k])>2147483647 or floor(move[k])!=move[k]:return false
			if Samples.integers(move) not in d.moves():return false
			b.commit(g,move,Rect2(),{},true)
			return true
	else:
		if msg.op=="begin" and d.opening and waiting and valid(msg,d) and not msg.opening:
			apply_view(d,msg)
			b.started(g)
			return true
		if msg.op=="update" and not d.opening and d.winner==d.NONE and msg.get("seq")==revision+1 and valid(msg,d) and not msg.opening:
			if not valid_move(d,msg):return false
			b.commit(g,msg.move,Rect2(),msg,true)
			return true
	return false

static func loadout(book):
	return Samples.PRESET if book.play_issue(book.current.cards)!="" else book.current.cards

func approve():
	if stage!="approve":return
	link.send({"op":"request"})
	stage="deck"
	deadline=Time.get_ticks_msec()+10000

func start(g):
	var menu=g.terminal.crossline
	var book=menu.builder.book
	var b=menu.battle
	if not b.duel.start([book.leader,guest],[loadout(book),guest_deck],randi()):
		link.error="卡组不符合出战条件"
		return
	b.prepare_table(g)
	opened(g)
	publish(b.duel,"open")

func opened(g):
	again=[false,false]
	stage="match"
	waiting=false
	deadline=0
	revision=0
	g.terminal.crossline.battle.show_table(g)

func rematch(g):
	if stage!="match" or again[0]:return
	again[0]=true
	link.send({"op":"again"})
	if mode=="lan" and again[1]:start(g)

func swap(g,side,indices):
	var b=g.terminal.crossline.battle
	if side==0:
		if waiting:return false
		waiting=true
		b.swaps=[]
		b.reset_input()
	if mode=="join":
		link.send({"op":"swap","indices":indices})
		return true
	if not b.duel.mulligan(side,indices):return false
	if not b.duel.opening:
		waiting=false
		b.started(g)
		publish(b.duel,"begin")
	return true

func request(move):
	if waiting:return
	waiting=true
	link.send({"op":"move","seq":revision,"move":move})

func publish(d,op,move={},played="",previous=[]):
	if op=="update":revision+=1
	var data=perspective(d,previous)
	data.op=op
	data.seq=revision
	data.move=move
	data.played=played
	link.send(data)

static func perspective(d,previous=[]):
	var seats=[d.sides[1].duplicate(true),d.sides[0].duplicate(true)]
	for s in seats:s.deck.fill("")
	if d.opening:seats[1].leader=""
	seats[1].hand.fill("")
	seats[1].traps.fill("back")
	seats[1].erase("discounts")
	seats[1].erase("temporary")
	var events=d.events.duplicate(true)
	for event in events:
		if event.has("trap_id") and not previous.is_empty():
			event.trap_slot=previous[event.side].find(event.trap_id)
		event.side=1-event.side
	return {"turn":1-d.turn,"first":1-d.first,"opening":d.opening,"sides":seats,"events":events,
		"winner":1-d.winner if d.winner in [0,1] else d.winner}

# JSON gives integral dictionary keys (discount index, aura UID) back as strings.
static func restore(value,depth=0):
	if depth>16:return null
	if value is float:return int(value)
	if value is Dictionary:
		var result={}
		for k in value:result[int(k) if k.is_valid_int() else k]=restore(value[k],depth+1)
		return result
	if value is Array:
		for i in value.size():value[i]=restore(value[i],depth+1)
	return value

static func valid(msg,d):
	if not msg.get("sides") is Array or msg.sides.size()!=2 or not msg.get("events") is Array:return false
	for key in ["sides","move","events","seq","turn","first","winner"]:
		if not msg.has(key):return false
		msg[key]=restore(msg[key])
	if not msg.get("opening") is bool or msg.get("turn") not in [0,1] or msg.get("first") not in [0,1] or msg.get("winner") not in [-1,0,1,2]:return false
	if not msg.seq is int or not msg.move is Dictionary:return false
	if msg.op!="open" and (d.sides.size()!=2 or msg.first!=d.first):return false
	for i in 2:
		var s=msg.sides[i]
		if not s is Dictionary:return false
		if msg.op=="open" and i==1:
			if s.get("leader")!="":return false
		elif s.get("leader") not in Book.LEADERS:return false
		if msg.op!="open" and not (msg.op=="begin" and i==1) and s.leader!=d.sides[i].leader:return false
		for k in ["hp","armor","buff","attacks","cd","turns","mana","cap","fatigue","burn","counter"]:
			if not s.get(k) is int:return false
		for k in ["hand","deck","traps","units","gear"]:
			if not s.get(k) is Array:return false
		if s.gear.size()>2 or s.traps.size()>3 or (msg.opening and s.hand.size()!=5):return false
		if not s.get("field") is Dictionary or not s.get("history") is Dictionary:return false
		for k in ["round","auras","growth"]:
			if not s.history.get(k) is Dictionary:return false
		if not s.history.get("fallen") is Array:return false
		var h=s.history.round
		if not h.get("temp") is Dictionary or not h.get("attacked") is Array or not h.get("fresh") is Array:return false
		if not h.get("plays") is int or not h.get("types") is int:return false
		if not s.field.is_empty() and (not d.cards.has(s.field.get("id")) or d.cards[s.field.id].category!=3 or not s.field.get("left") is int):return false
		for id in s.hand:
			if (i==0 and not d.cards.has(id)) or (i==1 and id!=""):return false
		for id in s.traps:
			if (i==0 and (not d.cards.has(id) or not d.cards[id].get("trap",false))) or (i==1 and id!="back"):return false
		for item in s.gear:
			if not item is Dictionary or not d.cards.has(item.get("id")) or d.cards[item.id].category!=1 or not item.get("left") is int:return false
		for u in s.units:
			if not u is Dictionary or not d.cards.has(u.get("id")) or d.cards[u.id].category!=0:return false
			for k in ["uid","hp","armor","buff","attacks","burn","counter"]:
				if not u.get(k) is int:return false
			for k in ["hidden","stopped","stun","silenced"]:
				if not u.get(k) is bool:return false
	for e in msg.events:
		if not e is Dictionary or e.get("side") not in [0,1] or not e.get("text") is String or not e.get("value") is int or not e.get("uid") is int:return false
		if e.has("trap_slot") and e.trap_slot not in [-1,0,1,2]:return false
		for k in ["card_id","trap_id"]:
			if e.has(k) and not d.cards.has(e[k]):return false
	return true

static func valid_move(d,msg):
	var move=msg.move
	if move.get("type") not in ["skill","attack","end","play"]:return false
	if d.turn==0:return move in d.moves()
	if move.type=="end":return true
	if not move.get("target") is int:return false
	if move.type=="attack":return move.get("source") is int and d.unit(1,move.source)!=null
	if move.type=="play":
		if not move.get("index") is int or move.index<0 or move.index>=d.sides[1].hand.size():return false
		if move.has("replace") and move.replace not in [0,1]:return false
		return msg.get("played")=="" or d.cards.has(msg.get("played"))
	return true

func apply_view(d,msg):
	d.opening=msg.opening
	d.swapped=[not d.opening,not d.opening]
	d.first=msg.first
	d.turn=msg.turn
	d.winner=msg.winner
	d.sides=msg.sides
	d.events=msg.events
	revision=msg.seq
	waiting=false
