extends SceneTree
## godot --headless --path . --script res://tests/crossline_balance.gd
## -- --blocks=6 --seed=48001 (192 games/block, six ordered leader pairs)
const Duel=preload("res://scripts/crossline/duel.gd")
const CPU=preload("res://scripts/crossline/duel_ai.gd")
const Cards=preload("res://scripts/crossline/sample_cards.gd")
const Book=preload("res://scripts/crossline/decks.gd")
# As in Battle.open, the two main characters are always different.
const LEADER_PAIRS=[[0,1],[1,2],[2,0],[1,0],[2,1],[0,2]]
const PAIRS=[[0,1],[0,2],[0,3],[1,2],[1,3],[2,3]]
var tally={"games":0,"leader_pairs":[0,0,0,0,0,0],"rounds":0,"turns":0,"actions":0,"fatigue":0,"first":0,"ties":0,
	"started":[0,0,0,0],"started_wins":[0,0,0,0],"theme_first":[0,0,0,0],"theme_first_wins":[0,0,0,0],
	"wins":[0,0,0,0],"played":[0,0,0,0],"theme_wins":[0,0,0,0],"theme_games":[0,0,0,0],
	"versus":[[0,0,0,0],[0,0,0,0],[0,0,0,0],[0,0,0,0]],"cards":{}}
var pool=Cards.build()
var labels=Cards.THEMES.keys()
var themes=Cards.THEMES.values()

func match_one(random_seed,leaders,lists,levels):
	var d=Duel.new(pool)
	if not d.start(leaders,[themes[lists[0]],themes[lists[1]]],random_seed):return false
	for side in [1,0]:
		var view=d.observation(side)
		if not d.mulligan(side,CPU.redraw(view.seats[side].hand,pool,levels[side],view.first!=side)):return false
	var actions=0
	while d.winner==Duel.NONE and actions<1200:
		var seat=d.turn
		var view=d.observation(seat)
		var move=CPU.pick(view,pool,levels[seat])
		if move.type=="play":
			var id=view.seats[seat].hand[move.index]
			tally.cards[id]=tally.cards.get(id,0)+1
		if not d.act(seat,move):
			printerr("Illegal action ",move," at ",actions)
			return false
		actions+=1
	if d.winner==Duel.NONE:return false
	tally.games+=1
	tally.rounds+=maxi(d.sides[0].turns,d.sides[1].turns)
	tally.turns+=d.sides[0].turns+d.sides[1].turns
	tally.actions+=actions
	tally.fatigue+=int(d.sides[0].fatigue+d.sides[1].fatigue>0)
	tally.first+=int(d.winner==d.first)
	tally.started[levels[d.first]]+=1
	tally.started_wins[levels[d.first]]+=int(d.winner==d.first)
	tally.theme_first[lists[d.first]]+=1
	tally.theme_first_wins[lists[d.first]]+=int(d.winner==d.first)
	for i in 2:
		tally.played[levels[i]]+=1
		tally.theme_games[lists[i]]+=1
	if d.winner==Duel.BOTH:tally.ties+=1
	else:
		var winner=levels[d.winner]
		tally.wins[winner]+=1
		tally.theme_wins[lists[d.winner]]+=1
		tally.versus[winner][levels[1-d.winner]]+=1
	return true

# Two interchangeable 40-card lists per faction. Include both signature
# packages, bias copies toward the route being tested, then fill the curve.
func route_matches(options):
	var serial=0
	var roster=Cards.PACK.leaders
	var book=Book.new()
	for group in 27:
		var a=roster[2*group]
		var b=roster[2*group+1]
		var partner=roster[(2*group+10)%54].faction
		themes=[book.route_deck(a.faction,partner,0),book.route_deck(a.faction,partner,1)]
		for pair in PAIRS:
			serial+=1
			if (serial-1)%options.shards!=options.shard:continue
			for levels in [pair,[pair[1],pair[0]]]:
				if not match_one(options.seed+serial,[a.id,b.id],[0,1],levels):
					printerr("FAIL: ",a.faction," ",pair)
					quit(1)
					return
		print("Route ",a.faction," games ",tally.games)
	report(options)

func _initialize():
	pool.merge(Cards.GENERATED)
	var options={"dual":0,"expansion":0,"blocks":6,"seed":48001,"shards":1,"shard":0}
	for arg in OS.get_cmdline_user_args():
		var parts=arg.trim_prefix("--").split("=")
		if parts.size()==2 and options.has(parts[0]):options[parts[0]]=int(parts[1])
	if options.expansion:
		themes=Cards.EXPANDED_THEMES.values()
		labels=Cards.EXPANDED_THEMES.keys()
	if options.blocks<=0 or options.shards<=0 or options.shard<0 or options.shard>=options.shards:
		printerr("FAIL: invalid blocks or shards")
		quit(1)
		return
	if options.dual:
		route_matches(options)
		return
	var serial=0
	var start=Time.get_ticks_msec()
	for block in options.blocks:
		for a in 4:
			for b in 4:
				for pair in PAIRS:
					var random_seed=options.seed+serial
					serial+=1
					if (serial-1)%options.shards!=options.shard:continue
					# Same seats, coin, leaders and deck order. Swap only the two
					# policies so that each gets to play both sides of this deal.
					var matchup=(a+b+block)%LEADER_PAIRS.size()
					var lead=LEADER_PAIRS[matchup]
					var leaders=[Book.LEADERS[lead[0]],Book.LEADERS[lead[1]]]
					tally.leader_pairs[matchup]+=2
					for levels in [pair,[pair[1],pair[0]]]:
						if not match_one(random_seed,leaders,[a,b],levels):
							printerr("FAIL: seed ",random_seed," decks ",[a,b]," levels ",levels)
							quit(1)
							return
			print("Played ",tally.games," games in ",roundi((Time.get_ticks_msec()-start)*.001)," s")
	report(options)

func report(options):
	var games=float(tally.games)
	if games<1:
		quit(1)
		return
	print("Games %d | mean rounds %.3f | turns %.3f | fatigue %.2f%% | first %.2f%% | ties %d"%[
		tally.games,tally.rounds/games,tally.turns/games,tally.fatigue*100/games,tally.first*100/games,tally.ties])
	for i in 4:print("%s : %d / %d = %.2f%%"%[CPU.LEVELS[i],tally.wins[i],tally.played[i],100.0*tally.wins[i]/maxi(tally.played[i],1)])
	if options.shards==1:
		var gradient=true
		for i in range(1,4):
			if tally.wins[i]<=tally.wins[i-1]:gradient=false
		var in_range=tally.rounds>=8*tally.games and tally.rounds<=13*tally.games
		var coin_ok=tally.first*100>=46*tally.games and tally.first*100<=55*tally.games
		print("Targets | mean rounds 8-13: ",in_range," | fatigue <=20%: ",tally.fatigue*5<=tally.games,
			" | first 46-55%: ",coin_ok," | difficulty wins increase: ",gradient)
		if options.dual:labels=["A","B"]
		for i in labels.size():
			print("%s : %d / %d = %.2f%%"%[labels[i],tally.theme_wins[i],tally.theme_games[i],100.0*tally.theme_wins[i]/tally.theme_games[i]])
	print("RESULT ",JSON.stringify(tally))
	quit(0)
