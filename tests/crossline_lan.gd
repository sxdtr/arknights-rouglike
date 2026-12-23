extends SceneTree
## Two independent game controllers over loopback UDP and WebSocket. No player saves.
var games=[]
var battles=[]
var menus=[]
var checks=0
var failures=0
func _initialize():call_deferred("run")

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func pump():
	for i in 2:menus[i].tick(games[i],.016)
	OS.delay_msec(1)

func until(test,label):
	var limit=Time.get_ticks_msec()+4000
	while not test.call() and Time.get_ticks_msec()<limit:
		pump()
		if failures>0:break
	check(test.call(),label)
	if failures:
		for b in battles:print(b.net.stage," ",b.net.message," ",b.net.link.error," ",b.net.revision)
	return failures==0

func run():
	var port=32000+OS.get_process_id()%9000
	for i in 2:
		var g=load("res://scenes/main.tscn").instantiate()
		g.music.playback_enabled=false
		root.add_child(g)
		g.set_process(false)
		g.set_physics_process(false)
		g.set_process_input(false)
		g.pref_enabled=false
		g.muted=true
		g.smooth_camera=true
		var m=g.terminal.crossline
		m.records.read("")
		m.builder.book.read("",["chen","kaltsit"][i])
		m.enter(g)
		m.prepare_match(g)
		var b=m.battle
		b.net.link.bind_ip="127.0.0.1"
		b.net.link.port=port
		b.net.link.discovery_port=port+1
		games.append(g)
		menus.append(m)
		battles.append(b)
	match_test()
	for i in 2:
		battles[i].net.stop()
		menus[i].setup.close_address()
		games[i].queue_free()
	await process_frame
	print("Crossline LAN ",checks," checks, ",failures," failures")
	quit(int(failures!=0))

func match_test():
	var a=battles[0]
	var b=battles[1]
	var h=menus[0].setup
	var j=menus[1].setup
	h.activate(games[0],h.HOST)
	h.activate(games[0],h.START)
	j.activate(games[1],j.JOIN)
	check(h.net.stage=="listen" and j.net.stage=="prepare","listen and scan")
	if not until(func():return not j.rooms.is_empty(),"discover over UDP"):return
	j.activate(games[1],j.ROOM)
	check(j.address.text=="127.0.0.1","autofill")
	j.activate(games[1],j.START)
	if not until(func():return h.net.stage=="approve" and j.net.stage=="waiting","join and await consent"):return
	check(h.net.guest=="" and j.net.guest=="" and h.net.guest_deck.is_empty(),"lobby hides both leaders and decks")
	h.activate(games[0],h.START)
	if not until(func():return j.net.stage=="match","host start"):return
	var d=a.duel
	check(b.duel.sides[1].leader=="","mulligan hides opposing leader")
	check(d.first!=b.duel.first and b.duel.sides[0].hand==d.sides[1].hand,"opening perspective")
	check(b.duel.sides[1].hand==["","","","",""] and not b.duel.sides[0].deck.any(func(id):return id!=""),"hidden hands and order")
	b.swaps=[1,4]
	b.begin(games[1])
	if not until(func():return d.swapped[1],"guest swap"):return
	check(d.opening and b.net.waiting,"simultaneous choice")
	a.swaps=[0]
	a.begin(games[0])
	if not until(func():return not b.duel.opening,"mulligan complete"):return
	check(b.duel.sides[1].leader=="chen" and d.sides[1].leader=="kaltsit","leaders revealed on table")
	var played=0
	var attacks=0
	for step in 300:
		if d.winner!=d.NONE:break
		var i=d.turn
		var actor=battles[i]
		var move=actor.CPU.pick(actor.duel.observation(0),actor.duel.cards,actor.CPU.HARD)
		check(move in d.moves(),"same legal moves")
		if move.type=="play":played+=1
		if move.type=="attack":attacks+=1
		actor.commit(games[i],move)
		if not until(func():return b.net.revision==step+1,"acknowledged "+str(step)):return
		var view=a.net.perspective(d)
		check(view.sides==b.duel.sides and view.turn==b.duel.turn and view.winner==b.duel.winner,"same state after "+str(move))
		check(b.duel.sides[1].traps.all(func(id):return id=="back"),"covered traps")
		if failures:return
	print("WebSocket match: ",a.net.revision," actions, ",played," plays, ",attacks," attacks")
	check(d.winner!=d.NONE and played>0,"completed")
	for i in 2:
		check(menus[i].records.games==1 and menus[i].records.unlocked(3+i),"record and medal")
		check(menus[i].records.valid_record(menus[i].records.recent[0]),"valid record")
	a.net.rematch(games[0])
	if not until(func():return b.net.again[1],"rematch request"):return
	b.net.rematch(games[1])
	if not until(func():return b.duel.opening and d.opening,"rematch accepted"):return
	a.begin(games[0])
	b.begin(games[1])
	if not until(func():return not b.duel.opening,"second game"):return
	var old=d.turn
	var bad={"op":"move","seq":-1,"move":{"type":"end"}}
	check(not a.net.receive(games[0],bad) and d.turn==old,"reject replay")
	bad.seq=0
	bad.move={"type":"play","index":-8.0,"target":0.0}
	check(not a.net.receive(games[0],bad),"reject illegal move")
	a.net.stop()
	if not until(func():return menus[1].page=="setup","disconnect returns to lobby"):return
	check(menus[1].records.games==1 and j.net.message!="","no false win")
	menus[0].prepare_match(games[0])
	h.activate(games[0],h.HOST)
	h.activate(games[0],h.START)
	j.address.text="127.0.0.1"
	j.activate(games[1],j.START)
	if not until(func():return h.net.stage=="approve","manual address reconnect"):return
	h.activate(games[0],h.BACK)
	check(a.net.mode=="" and not a.net.link.server,"back stops listening")
	check(not a.net.valid({"op":"open","sides":[{},{}],"events":[]},d),"malformed snapshots refused")
