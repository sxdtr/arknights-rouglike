extends SceneTree
## godot --headless --path . --script res://tests/crossline_duel.gd
const Duel=preload("res://scripts/crossline/duel.gd")
const CPU=preload("res://scripts/crossline/duel_ai.gd")
const Cards=preload("res://scripts/crossline/sample_cards.gd")
const Book=preload("res://scripts/crossline/decks.gd")
var checks=0
var failures=0

func check(ok,why):
	checks+=1
	if not ok:
		failures+=1
		if failures<=20:printerr("FAIL: ",why)

func prepared(seed_value=43,a="amiya",b="chen"):
	var d=Duel.new()
	check(d.start([a,b],[Cards.PRESET,Cards.PRESET],seed_value),"set up a legal match")
	return d

func table():
	var d=prepared()
	d.mulligan(0,[])
	d.mulligan(1,[])
	d.turn=0
	for s in d.sides:
		s.mana=10
		s.cap=10
		s.turns=8
		s.hand=[]
	return d

func play(d,id,target=-1,replace=-1):
	var side=d.turn
	d.sides[side].hand.append(id)
	var move={"type":"play","index":d.sides[side].hand.size()-1,"target":target}
	if replace>=0:move.replace=replace
	var ok=d.act(side,move)
	check(ok,"play "+id)
	return ok

func attack(d,source,target):
	return d.act(d.turn,{"type":"attack","source":source,"target":target})

func skill(d,target=-1):
	return d.act(d.turn,{"type":"skill","target":target})

func opening():
	var d=prepared()
	var x=prepared()
	check(d.sides==x.sides and d.first==x.first,"seeded shuffle and coin")
	var s=d.sides[d.first]
	var t=d.sides[1-d.first]
	check(s.hand.size()==5 and t.hand.size()==5 and t.deck.size()==35 and s.deck.size()==35 and s.cap==3 and s.mana==3,"opening values")
	check(not d.act(d.turn,Duel.PASS) and not d.mulligan(0,[0,0]) and not d.mulligan(1,[5]),"bad opening moves")
	var before=s.hand.duplicate()
	var top=s.deck.back()
	check(d.mulligan(d.first,[1]) and s.hand[1]==top and s.hand[0]==before[0] and s.deck.size()==35,"mulligan replacement")
	check(not d.mulligan(d.first,[0]) and d.mulligan(1-d.first,[]),"one mulligan")
	check(s.turns==1 and s.mana==3 and s.hand.size()==6 and s.deck.size()==34 and t.hand.size()==5,"first draw")
	check(not d.act(1-d.turn,Duel.PASS) and d.act(d.turn,Duel.PASS),"turn ownership")
	check(t.hand.size()==7 and t.deck.size()==34 and t.hand.back()=="reserve" and t.mana==3,"one bonus card, not another draw")
	check(d.act(d.turn,{"type":"play","index":6,"target":-1}) and t.mana==4,"temporary mana")
	check(d.act(d.turn,Duel.PASS) and s.mana==4 and s.turns==2,"second turn gains first mana")
	d.act(d.turn,Duel.PASS)
	check(t.mana==4 and t.hand.count("reserve")==0,"second player gets one boost only")
	for i in 16:d.act(d.turn,Duel.PASS)
	check(s.cap==10 and t.cap==10,"cost cap")
	var bad=Cards.PRESET.duplicate()
	bad[1]="reserve"
	check(not d.start(["amiya","chen"],[bad,Cards.PRESET],1),"noncollectible cards forbidden")
	check(not d.start(["amiya","chen"],[Cards.PRESET.slice(1),Cards.PRESET],1),"draft cannot go into battle")
	check(not d.start(["amiya","chen"],[Cards.PRESET,Cards.PRESET+["field_tower"]],1),"41 cards rejected")
	check(not d.start(["amiya","chen"],[Cards.PRESET.slice(0,30),Cards.PRESET],1),"30-card slots must be completed")
	var exhausted=prepared(91)
	for seat in 2:
		var side=exhausted.sides[seat]
		for n in 35:exhausted.draw(seat)
		check(side.deck.is_empty() and side.hand.size()==40 and side.fatigue==0 and side.hp==30,"all forty draws are safe")
		exhausted.draw(seat)
		check(side.hp==29 and side.fatigue==1 and side.hand.size()==40,"fatigue starts on draw 41")

func combat():
	var d=table()
	var s=d.sides[0]
	var t=d.sides[1]
	play(d,"amiya")
	var mage=s.units[0]
	check(t.hp==28 and not attack(d,mage.uid,0),"entry damage and rest")
	play(d,"flametail")
	var runner=s.units[1]
	check(s.mana==6 and d.can_attack(0,runner.uid),"vanguard immediately ready")
	var wall=d.summon(1,"hoshiguma")
	var other=d.summon(1,"swire")
	check(not attack(d,runner.uid,0) and not attack(d,runner.uid,other.uid),"guard covers leader and others")
	check(attack(d,runner.uid,wall.uid) and wall.hp==8 and s.units.size()==1,"simultaneous counter")
	var sniper=d.summon(0,"exusiai")
	sniper.attacks=1
	check(attack(d,sniper.uid,wall.uid) and wall.hp==5 and sniper.hp==2 and not attack(d,sniper.uid,wall.uid),"ranged avoids counter, once")
	play(d,"gear_pistol")
	play(d,"gear_scepter")
	check(d.attack_power(0,0)==5 and not attack(d,0,0),"two weapons still respect guard")
	check(attack(d,0,wall.uid) and s.hp==30 and s.gear[0].left==1 and s.gear[1].left==1,"hero no retaliation, all weapons wear")
	s.mana=10
	play(d,"gear_ring",-1,0)
	check(s.gear.size()==2 and s.gear[1].id=="gear_scepter" and s.gear[0].id=="gear_ring","choose which weapon to replace")
	s.attacks=1
	s.hp=20
	check(not attack(d,0,0),"even an ordinary defender protects the leader")
	t.units.erase(other)
	check(attack(d,0,0) and s.hp==22 and t.hp==24 and s.gear.size()==1,"lifesteal and weapon break")
	other=d.summon(1,"swire")
	var hidden=d.summon(1,"lin")
	check(hidden.uid not in d.targets(0) and t.units.size()==2,"stealth")
	t.hand=[]
	play(d,"texas",other.uid)
	check(t.units.size()==1 and t.hand==["swire"] and d.cards[t.hand[0]].cost==2,"return without death draw, cost unchanged")
	var archer=d.summon(0,"chen")
	t.gear=[{"id":"gear_scepter","left":2}]
	check(not attack(d,archer.uid,0) and d.targets(0,true).is_empty(),"hidden defender still protects, without becoming targetable")
	t.units.erase(hidden)
	check(attack(d,archer.uid,0) and archer.hp==3,"armed hero does not normally retaliate")
	var enemy=d.summon(1,"swire")
	check(attack(d,s.units.back().uid,enemy.uid)==false,"no duplicate attack")
	var striker=d.summon(0,"chen")
	check(attack(d,striker.uid,enemy.uid) and t.hand.size()==2 and striker.hp==1,"exit draw after simultaneous damage")

func techniques():
	var d=table()
	var s=d.sides[0]
	var t=d.sides[1]
	play(d,"skill_shadow")
	check(d.events.back().text=="布置一张陷阱","hidden placement")
	s.hand.append("skill_shadow")
	check(not d.act(0,{"type":"play","index":0,"target":-1}),"duplicate trap forbidden")
	play(d,"skill_rain")
	play(d,"skill_thorns")
	check(s.traps.size()==3 and s.mana==4,"three traps paid immediately")
	s.hand=["amiya"]
	d.turn=1
	var seen=d.observation(1)
	check(not seen.seats[0].has("hand") and not seen.seats[0].has("traps") and not seen.seats[0].has("deck") and not seen.seats[1].has("deck"),"no hidden opponent IDs or draw order in CPU input")
	var old_orders=s.traps.duplicate()
	s.traps.reverse()
	s.hand=["flametail"]
	s.deck.reverse()
	check(d.observation(1)==seen,"same public state for different hidden cards")
	s.traps=old_orders
	play(d,"skill_overload",0)
	check(s.hp==30 and t.mana==7 and s.traps.size()==2,"counter consumes trap and negated spell")
	play(d,"kaltsit")
	var u=t.units[0]
	check(u.hp==3 and u.stun and s.traps.size()==1,"deployment trap wounds and delays")
	var attacker=d.summon(1,"chen")
	check(attack(d,attacker.uid,0) and attacker.hp==1 and s.traps.is_empty() and s.hp==30 and attacker.attacks==0,"intercept prevents damage")
	d.act(1,Duel.PASS)
	d.act(0,Duel.PASS)
	check(not d.can_attack(1,u.uid) and u.stopped,"skip next available turn, not just summoning rest")
	d.act(1,Duel.PASS)
	d.act(0,Duel.PASS)
	check(d.can_attack(1,u.uid),"stasis ends")
	check(skill(d) and t.cd==3 and t.attacks==2 and d.attack_power(1,0)==3,"Chen double attack")
	check(attack(d,0,0) and attack(d,0,0) and s.hp==24 and not skill(d),"hero ability attacks twice and cools down")
	d.act(1,Duel.PASS)
	check(d.attack_power(1,0)==0,"temporary attack clears")
	var hand=s.hand.size()
	var hp=u.hp
	check(not skill(d,0) and s.cd==0,"cannot use targeted skill through defenders")
	check(skill(d,u.uid) and u.hp==hp-2 and t.hp==30 and s.hand.size()==hand+1 and s.cd==2,"Amiya on a legal target, draw and cooldown")
	d.act(0,Duel.PASS)
	d.act(1,Duel.PASS)
	check(s.cd==1 and not skill(d,0),"skill unavailable on cooldown")
	d.act(0,Duel.PASS)
	d.act(1,Duel.PASS)
	s.leader="kaltsit"
	check(skill(d) and s.units.back().id=="mon3tr" and d.targets(1,true)==[s.units.back().uid],"Kal'tsit summon guards")
	play(d,"dusk")
	check(s.units.back().id=="ink" and s.units.size()==3,"no deployment slot cap")
	for i in 27:d.summon(0,"ink")
	check(s.units.size()==30,"many summons")

func fields_and_draws():
	var d=table()
	var s=d.sides[0]
	var t=d.sides[1]
	play(d,"field_tower")
	check(d.attack_power(0,0)==2,"field active")
	play(d,"field_city")
	check(d.attack_power(0,0)==0 and s.field.id=="field_city","replace old field")
	var runner=d.summon(0,"flametail")
	check(d.attack_power(0,runner.uid)==3,"dynamic unit aura")
	d.act(0,Duel.PASS)
	play(d,"field_spire")
	check(s.field.left==3 and t.field.left==3,"independent fields")
	d.act(1,Duel.PASS)
	check(s.hp==30 and s.field.left==2 and t.field.left==3,"defender prevents tower damage, own countdown")
	s.units.erase(runner)
	for n in 4:d.act(d.turn,Duel.PASS)
	check(s.hp==26 and s.field.is_empty() and t.field.left==1,"two unprotected tower ticks, independent expiry")
	check(d.attack_power(0,d.summon(0,"flametail").uid)==2,"expired field no longer grants attack")
	s.units.clear()
	s.hp=29
	play(d,"skill_fortify")
	check(s.hp==30 and s.armor==2,"no overhealing")
	d.damage(0,0,3)
	check(s.hp==29 and s.armor==0,"shield absorbs exactly N")
	for i in 40:s.hand.append("chen")
	var before=s.hand.size()
	d.draw(0)
	check(s.hand.size()==before+1,"no hand limit")
	s.deck.clear()
	s.hp=6
	s.armor=20
	d.draw(0)
	check(s.hp==5 and s.fatigue==1,"first empty draw")
	d.draw(0)
	check(s.hp==3 and s.fatigue==2,"increasing fatigue bypasses armor")
	d.act(0,Duel.PASS)
	d.act(1,Duel.PASS)
	check(d.winner==1 and s.hp==0 and d.moves().is_empty(),"fatal fatigue at turn start")
	var last=table()
	last.sides[1].hp=2
	play(last,"amiya")
	check(last.winner==0,"entry damage can finish a game")

func protection():
	for side in 2:
		var d=table()
		d.turn=side
		var foe=1-side
		var me=d.sides[side]
		var target=d.sides[foe]
		me.leader="amiya"
		me.gear=[{"id":"gear_scepter","left":2}]
		var runner=d.summon(side,"chen")
		var plain=d.summon(foe,"swire")
		var guard=d.summon(foe,"mon3tr")
		check(d.targets(side,true)==[guard.uid],"blocker takes attack priority")
		check(not attack(d,runner.uid,plain.uid) and not attack(d,0,0),"no bypass through block")
		check(attack(d,runner.uid,guard.uid) and d.targets(side,true)==[plain.uid],"ordinary unit still protects after blocker leaves")
		me.hand=["skill_overload"]
		var direct={"type":"play","index":0,"target":0}
		check(not d.act(side,direct) and not skill(d,0) and me.mana==10 and me.cd==0,"neither targeted arts nor leader skills bypass")
		check(not attack(d,0,0) and me.gear[0].left==2 and me.attacks==1,"no wear, charge or attack lost on invalid move")
		play(d,"amiya")
		check(target.hp==30,"entry damage respects defenders")
		play(d,"field_core")
		play(d,"swire")
		check(target.hp==30,"field deployment damage also respects defenders")
		# An exception is local to one explicitly marked test effect.
		var spell=d.cards.skill_overload
		spell.bypass=true
		spell.effect="越过干员，对敌方主战造成 4 点伤害。"
		check(d.act(side,direct) and target.hp==26,"explicit bypass for the named effect only")
		check(not attack(d,0,0) and not skill(d,0),"other effects have no inherited exception")
		check(attack(d,0,plain.uid) and d.targets(side,true)==[0],"last defender gone, protection drops immediately")
		me.mana=3
		check(skill(d,0) and target.hp==24,"exposed leader can be designated again")
		var hidden=d.summon(foe,"lin")
		check(d.targets(side).is_empty() and d.targets(side,true).is_empty(),"stealth cannot create a path to the leader")
		hidden.hidden=false
		check(d.targets(side)==[hidden.uid],"revealed defender becomes legal")

func collection():
	var book=Book.new()
	for id in book.pool:
		var d=table()
		var c=d.cards[id]
		if c.has("rule"):continue # Covered by crossline_mechanics with valid targets.
		var hand=d.sides[0]
		check(c.effect!="" and c.effect.split("\n").size()<=4,"card text fits "+id)
		check(not c.get("bypass",false) or "越过干员" in c.effect,"exception printed "+id)
		var target=-1
		match id:
			"skill_overload":target=0
			"skill_arc":target=d.summon(1,"amiya").uid
			"skill_purify":d.sides[1].field={"id":"field_ring","left":2}
			"skill_ember":hand.history.fallen=["chen"]
			"skill_convert":
				var guard=d.summon(0,"nian")
				guard.armor=3
				target=guard.uid
		play(d,id,target)
		check(hand.mana==10-c.cost+c.get("mana",0)+2*int(id=="skill_oath"),"correct price "+id)
		match c.category:
			0:check(hand.units[0].id==id and hand.units[0].hp==c.health,"summon "+id)
			1:check(hand.gear[0].left==c.durability and d.attack_power(0,0)==c.attack,"equip "+id)
			2:check((id in hand.traps)==c.trap and not c.has("attack") and not c.has("health"),"art without combat numbers "+id)
			3:check(d.field(0)==id and hand.field.left==c.duration and not c.has("attack") and not c.has("health"),"field duration "+id)

func levels():
	check(CPU.LEVELS==["简单","困难","险境","绝境"],"four named CPU levels")
	var d=table()
	var me=d.sides[0]
	var foe=d.sides[1]
	me.cd=3
	foe.cd=3
	me.mana=3
	me.hand=["skill_chant","skill_overload"]
	foe.hp=4
	var view=d.observation(0)
	check(CPU.pick(view,d.cards,CPU.EASY).index==0,"easy plays in order")
	check(CPU.pick(view,d.cards,CPU.HARD).index==1,"hard spots lethal damage")
	var opening=["hoshiguma","swire","dusk","skill_fortify","gear_scepter"]
	check(CPU.redraw(opening,d.cards,CPU.EASY).is_empty(),"easy keeps the opening")
	check(CPU.redraw(opening,d.cards,CPU.HARD)==[0],"hard redraws expensive cards")
	check(CPU.redraw(opening,d.cards,CPU.DANGER)==[0,2,3,4],"danger looks for early plays")
	foe.hp=5
	me.hand=["flametail","skill_overload"]
	var attacker=d.summon(0,"chen")
	var defender=d.summon(1,"exusiai")
	view=d.observation(0)
	var snapshot=d.sides.duplicate(true)
	var original=view.duplicate(true)
	var next=d.next_uid
	var die=d.rng.state
	for i in 4:
		var pick=CPU.pick(view,d.cards,i)
		check(pick in view.moves and pick.target!=0,"all levels respect a protected leader")
		if i>=CPU.DANGER:
			check(pick.type=="play" and pick.index==1 and pick.target==defender.uid,"clear defender before a lethal attack")
		else:check(pick.type=="play" and pick.index==0,"single-step play misses the combination")
	check(original==view and d.sides==snapshot and d.rng.state==die and d.next_uid==next,"thinking never mutates the match, its randomness or the view")
	foe.hand=["kaltsit"]
	foe.traps=["skill_thorns"]
	var first=d.observation(0)
	foe.hand=["chen"]
	foe.traps=["skill_shadow"]
	foe.deck.reverse()
	me.deck.reverse()
	for i in 4:
		check(CPU.pick(first,d.cards,i)==CPU.pick(d.observation(0),d.cards,i),"no hidden information at tier "+str(i))
	foe.traps=[]
	check(d.act(0,CPU.pick(d.observation(0),d.cards,CPU.DANGER)) and foe.units.is_empty(),"first move defeats the defender")
	check(attack(d,attacker.uid,0) and d.winner==0,"second move wins")

	d=table()
	me=d.sides[0]
	foe=d.sides[1]
	me.hp=3
	me.cd=3
	me.mana=2
	me.hand=["gear_pistol","skill_thorns"]
	foe.cd=3
	foe.gear=[{"id":"gear_scepter","left":2}]
	view=d.observation(0)
	check(CPU.pick(view,d.cards,CPU.DANGER).index==0,"danger chooses immediate damage")
	check(CPU.pick(view,d.cards,CPU.DESPERATE).index==1,"desperate anticipates a lethal counter and sets a trap")
	me.hp=30
	me.mana=3
	me.leader="chen"
	me.cd=0
	me.hand=["flametail","gear_pistol","skill_overload"]
	foe.hp=6
	var move=CPU.pick(d.observation(0),d.cards,CPU.DESPERATE)
	check(move.type=="skill" and d.act(0,move),"three-step finisher starts with the extra strike")
	for n in 2:check(d.act(0,CPU.pick(d.observation(0),d.cards,CPU.DESPERATE)),"finish combo "+str(n))
	check(d.winner==0,"extra strike lethal confirmed")

	d=table()
	for seat in 2:
		d.sides[seat].hand=["skill_overload","texas","gear_pistol","flametail","skill_fortify"]
		for i in 20:d.summon(seat,"chen")
	view=d.observation(0)
	for tier in [CPU.DANGER,CPU.DESPERATE]:
		var worker=CPU.plan(view,d.cards,tier)
		var pick={}
		for i in 64:
			pick=worker.advance(1)
			if not pick.is_empty():break
		check(pick in view.moves and pick==CPU.pick(view,d.cards,tier) and worker.advance()==pick,"sliced search matches synchronous play on a crowded table")

func trials(rounds):
	var wins=[0,0,0]
	var first_wins=0
	var longest=0
	var used={}
	for trial in rounds:
		var d=prepared(275+trial,Book.LEADERS[trial%3],Book.LEADERS[(trial/3)%3])
		for seat in 2:d.mulligan(seat,CPU.redraw(d.sides[seat].hand,d.cards))
		var count=0
		while d.winner==-1 and count<600:
			var side=d.turn
			var order=CPU.pick(d.observation(side),d.cards)
			if order.type=="play":used[d.sides[side].hand[order.index]]=true
			if not d.act(side,order):
				check(false,"CPU submitted illegal move "+str(order))
				break
			count+=1
		longest=maxi(longest,count)
		check(d.winner in [0,1,2] and count<600,"CPU game resolves")
		if d.winner<0:continue
		wins[d.winner]+=1
		if d.winner==d.first:first_wins+=1
		check(not d.act(d.turn,Duel.PASS),"no action after victory")
	print("CPU matches ",rounds,", results ",wins,", coin winner wins ",first_wins,", max actions ",longest,", distinct cards played ",used.size())

func _initialize():
	opening()
	combat()
	techniques()
	fields_and_draws()
	protection()
	collection()
	levels()
	trials(90)
	print("Duel assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
