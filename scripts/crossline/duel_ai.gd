extends RefCounted
## Deterministic, single-action CPU. Its input is Duel.observation, not Duel.
const Cards=preload("res://scripts/crossline/sample_cards.gd")
const Forecast=preload("res://scripts/crossline/duel_forecast.gd")
enum { EASY, HARD, DANGER, DESPERATE }
const LEVELS=["简单","困难","险境","绝境"]

static func redraw(hand,cards,level=HARD,as_second=false):
	var replace=[]
	if level==EASY:return replace
	# The second player already has a supply coming. Look for a way to
	# reclaim the board at four mana, or a vanguard that funds a second play.
	if as_second:
		for i in hand.size():
			var id=hand[i]
			var c=cards[id]
			if c.has("rule") and c.category==0 and c.cost<=3:continue
			if c.category==0 and c.cost<=4 and c.detail=="先锋" and (c.get("mana",0)>0 or id=="vigil"):continue
			if id in ["chen","irene","gear_chixiao","gear_lance","dusk","viy","zima","blemishine","yu","pallas","ascalon"]:continue
			replace.append(i)
		return replace
	if level>=DANGER:
		# Prefer an opening play, then keep one useful follow-up.
		var early=false
		var follow=false
		for id in hand:
			if cards[id].category==0 and cards[id].cost<=3:early=true
		for i in hand.size():
			var id=hand[i]
			var c=cards[id]
			if c.category==0 and c.cost<=3:continue
			if id in ["gear_pistol","gear_map","gear_drill"]:continue
			if early and not follow and id in ["chen","texas","skill_rain","field_city","skill_overload","skill_arc","gear_lance"]:
				follow=true
				continue
			replace.append(i)
		return replace
	var kept_unit=false
	for i in hand.size():
		var card=cards[hand[i]]
		if card.category==0 and card.cost<=3:kept_unit=true
		if card.cost>4 or (card.category==3 and not kept_unit):replace.append(i)
	return replace

# On the draw, use the leader to contest the first deployment without
# spending a hand card. Only consider skills that are legal right now.
static func opening_reply(view):
	var me=view.seats[view.side]
	if view.first==view.side or me.turns!=1 or me.cd>0:return {}
	var enemies=view.seats[1-view.side].units
	for m in view.moves:
		if m.type!="skill":continue
		match me.leader:
			"kaltsit":return m
			"chen":
				if not enemies.is_empty():return m
			"amiya":
				if m.target>0 and enemies[m.target].hp+enemies[m.target].armor<=2:return m
	return {}

static func plan(view,cards,level):
	var search=Forecast.new(cards).begin(view,level==DESPERATE)
	search.recommendation=opening_reply(view)
	return search

static func pick(view,cards,level=HARD):
	if view.moves.is_empty():return {"type":"end"}
	if level>=DANGER:return plan(view,cards,level).advance()
	var reply=opening_reply(view)
	if not reply.is_empty():return reply
	if level==EASY:return simple(view,cards)
	var me=view.seats[view.side]
	var foe=view.seats[1-view.side]
	var chosen={"type":"end"}
	var best=0.0
	var projection=Forecast.new(cards).begin(view,false)
	var reserve=null
	for move in view.moves:
		if move.type=="play" and me.hand[move.index]=="reserve":
			reserve=move
			continue
		var value=estimate(move,me,foe,cards,projection)
		if value>best:
			chosen=move
			best=value
	if reserve!=null:
		# Do not waste a supply just because the hand contains a costlier
		# card. Check the unlocked targets, trap slots and equipment first.
		var future=Forecast.new(cards).begin(view,false)
		future.sides[view.side].mana+=1
		for action in future.moves():
			if action.type=="play":
				if future.cost(view.side,cards[me.hand[action.index]],action.index)!=me.mana+1:continue
			elif action.type!="skill" or Cards.HEROES[me.leader].cost!=me.mana+1:continue
			if estimate(action,me,foe,cards,projection)>best:return reserve
	return chosen

# A beginner takes the first affordable play, attacks the first legal target,
# and has no knowledge of trades, combinations or the next draw.
static func simple(view,cards):
	var seat=view.seats[view.side]
	# Use a supply if the very next card or leader action needs one more mana.
	if "reserve" in seat.hand:
		var pay=seat.mana+1
		if seat.costs[0]==pay or (seat.cd==0 and Cards.HEROES[seat.leader].cost==pay):
			for option in view.moves:
				if option.type=="play" and seat.hand[option.index]=="reserve":return option
	for m in view.moves:
		if m.type=="play":
			var id=seat.hand[m.index]
			if m.has("replace") or (cards[id].category==3 and not seat.field.is_empty()):continue
			if id=="reserve":
				var useful=false
				for cost in seat.costs:
					if cost==seat.mana+1:useful=true
				if not useful and (seat.cd>0 or Cards.HEROES[seat.leader].cost!=seat.mana+1):continue
			if id=="skill_fortify" and seat.hp>=30:continue
			if id=="skill_blizzard" and view.seats[1-view.side].units.is_empty():continue
			if id=="skill_oath" and seat.hp<=3:continue
		# Easy still chooses the first playable card. Compare only its targets,
		# without searching other cards or any future moves.
		if (m.type=="skill" and seat.leader not in Cards.ORIGINAL_HEROES) or (m.type=="play" and cards[seat.hand[m.index]].has("rule")):
			var projection=Forecast.new(cards).begin(view,false)
			var choice=m
			var best=-INF
			for candidate in view.moves:
				if candidate.type!=m.type or candidate.get("index")!=m.get("index"):continue
				var gain=estimate(candidate,seat,view.seats[1-view.side],cards,projection)
				if gain>best:
					best=gain
					choice=candidate
			return choice
		return m
	return {"type":"end"}

# Score new effects once, with the same public projection as deeper tiers.
static func estimate(move,me,foe,cards,projection):
	if (move.type=="skill" and me.leader not in Cards.ORIGINAL_HEROES) or (move.type=="attack" and me.gear.any(func(item):return cards[item.id].has("rule"))):
		var root=projection.frontier[0]
		projection.restore(root)
		projection._resolve(move)
		return (projection.value()-root.score)*1.7
	if move.type=="play" and cards[me.hand[move.index]].has("rule"):
		var root=projection.frontier[0]
		projection.restore(root)
		projection._resolve(move)
		var change=projection.value()-root.score
		var c=cards[me.hand[move.index]]
		if c.rule.get("op","")=="overclock":
			for id in me.hand:
				if cards[id].cost>me.mana and cards[id].cost<=me.mana+2-c.cost:return 6
		return change*1.65+float(c.category==0)*3
	return score(move,me,foe,cards)

static func score(move,me,foe,cards):
	if move.type=="end":return 0
	var target=move.target
	var friendly=target>0 and me.units.has(target)
	var victim=foe if target<=0 else (me.units[target] if friendly else foe.units[target])
	var life=victim.hp+victim.armor
	var risk=0.0
	if target>0:
		risk=victim.atk*1.25+minf(life,4)
		if not victim.silenced:
			if "block" in cards[victim.id].traits or victim.get("block",false):risk+=6
			risk+=Forecast.ENGINE.get(victim.id,0.0)+victim.counter_total
		risk-=victim.burn*.55
	if move.type=="attack":
		var actor=me if move.source==0 else me.units[move.source]
		if target==0:
			if actor.atk>=life:return 2000
			return 8+actor.atk+(12 if life<=7 else 0)
		var exchange=0.0
		if move.source!=0 and (actor.silenced or "ranged" not in cards[actor.id].traits):
			if victim.atk+victim.counter_total>=actor.hp+actor.armor:exchange=5.0+actor.atk
		return 6.0+risk+minf(actor.atk,life)+(8 if actor.atk>=life else 0)-exchange
	if move.type=="skill":
		match me.leader:
			"chen":return 120 if foe.hp+foe.armor<=(me.atk+3) else 22
			"kaltsit":return 21 if me.hp<14 else 16
			"amiya":
				if target==0 and life<=2:return 1900
				if me.deck_count==0:return -1
				return 11.0+(risk+6 if target!=0 and life<=2 else 0)
	var id=me.hand[move.index]
	var c=cards[id]
	match c.category:
		0:
			var v=10+c.attack+c.health*.5
			if c.detail=="先锋":return 27
			if id=="amiya" and not foe.protected and foe.hp+foe.armor<=2:return 1900
			if "block" in c.traits and me.hp<14:v+=11
			if "rush" in c.traits:v+=4
			if c.core:v+=3
			if friendly:
				if id=="lumen":v+=victim.burn+int(victim.stopped or victim.stun)*victim.atk
				else:v+=victim.atk*.5+int(victim.attacks>0)
			elif target>0:
				v+=risk*.65
				if move.has("second"):v+=4+foe.units[move.second].atk
			if id in ["wang","talulah","dominion","silverash","eyjafjalla"]:v+=3*foe.units.size()
			return v
		1:
			if move.has("replace"):
				var old=me.gear[move.replace]
				if cards[old.id].attack*old.left>=c.attack*c.durability:return -1
				return 2.0-old.left*.45
			if id=="gear_map" and me.deck_count==0:return -1
			return 12+c.attack*3+int(c.core)*2+int(id=="gear_lance" and not me.gear.is_empty())*4
		2:
			match id:
				"skill_chant":return (12 if me.hand_count<4 else 3) if me.deck_count>=2 else -1
				"skill_overload","skill_arc":
					if target==0:return 1900 if life<=c.damage else (13 if life<10 else 2)
					return risk+(17 if life<=c.damage else 5)
				"skill_ember":return 12+cards[me.history.fallen.back()].attack
				"skill_oath":return 9 if me.hp>6 and me.hand.size()>1 and me.deck_count>0 else -1
				"skill_convert":return 10+victim.armor if victim.attacks>0 and not victim.stopped else -1
				"skill_sweep":return 8+5*foe.trap_count if me.deck_count>0 else -1
				"skill_purify":return 4+risk+5*foe.gear.size()+int(not foe.field.is_empty())*4
				"skill_blizzard":return foe.units.size()*6
				"skill_swarm":return 13
				"skill_warning","skill_curfew","skill_vendetta":return 10
				"skill_fortify":return 25 if me.hp<=9 else (8 if me.hp<28 else 1)
				"skill_thorns":return 14 if foe.units.size()>0 else 6
				"skill_rain":return 10
				"skill_shadow":return 8
		3:
			if not me.field.is_empty() and me.field.left>1:return -1
			if id=="field_arena" and me.units.size()==1:return 19
			if id=="field_volsinii" and me.traps.is_empty():return 1
			if id=="field_city":return 24 if me.units.size()>=2 else 5
			if id=="field_ring" and me.hp>=28:return -1
			if id=="field_underground" and me.units.is_empty():return 1
			return 10 if me.field.is_empty() else 1
	return 1
