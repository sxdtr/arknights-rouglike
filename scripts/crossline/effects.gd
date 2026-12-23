extends RefCounted
## Card triggers shared by real play and observation-only projections.
## Only Duel owns the deck, random stream, combat stats and legal targets.

static func living(s):
	var result=[]
	for u in s.units:
		if u.hp>0:result.append(u)
	return result

static func random_unit(d,seat):
	var list=living(seat)
	return null if list.is_empty() else list[d.rng.randi_range(0,list.size()-1)]

static func enter(d,side,u,target,second):
	var enemy=1-side
	var s=d.sides[side]
	var t=d.sides[enemy]
	var ally=d.unit(side,target)
	var foe=d.unit(enemy,target)
	if d.cards[u.id].has("rule"):
		if d.cards[u.id].get("target","")=="bounce":d.bounce(enemy,foe)
		d.Extra.trigger(d,side,u,"on_enter",target)
		d.Extra.trigger(d,side,u,"on_enter_extra",target)
		return
	match u.id:
		"amiya":d.damage(enemy,0,2,d.cards.amiya)
		"nian","penance":d.shield(side,u,2)
		"dusk":d.summon(side,"ink")
		"ling":
			s.armor+=1
			for friend in s.units:d.shield(side,friend,1)
		"wang":
			for v in t.units:d.damage(enemy,v.uid,2)
			d.summon(side,"chess_piece")
		"texas":d.bounce(enemy,foe)
		"lappland":
			d.silence(enemy,foe)
			d.summon(side,"wolf_spirit")
		"vigil":d.summon(side,"wolf_shadow")
		"angelina":
			if foe!=null:d.bounce(enemy,foe)
			else:d.grow(side,ally,1,1)
		"saga":s.history.round.rush=true
		"talulah":
			for v in t.units:
				d.damage(enemy,v.uid,2)
				d.mark_burn(enemy,v.uid,2)
		"toska":
			d.stasis(enemy,foe)
			s.armor+=2
		"dominion":
			for v in t.units:d.stasis(enemy,v)
		"zima":
			for friend in s.units:
				if friend.uid!=u.uid and d.cards[friend.id].get("faction","")=="乌萨斯":d.grow(side,friend,1)
		"lodestar":
			if foe!=null:d.R.debuff(d,enemy,foe,2)
			d.heal_weakest(side)
		"irene":
			if foe!=null:
				d.silence(enemy,foe)
				d.damage(enemy,target,2)
		"lumen":
			if ally!=null:
				ally.stun=false
				ally.stopped=false
				ally.burn=0
				d.heal(side,target,3)
		"nearl":
			d.shield(side,u,3)
			d.stasis(enemy,foe)
		"pub_guard":d.shield(side,u,1)
		"pub_agent":d.stasis(enemy,foe)
		"muelsyse":
			var best=null
			for id in s.hand:
				var c=d.cards[id]
				if c.category==0 and (best==null or c.attack>best.attack):best=c
			if best!=null:
				var clone=d.summon(side,"flow")
				d.grow(side,clone,mini(4,best.attack)-1,mini(4,best.health)-1)
		"eyjafjalla":
			for i in 4:
				var chosen=random_unit(d,t)
				d.damage(enemy,chosen.uid if chosen!=null else 0,2)
				if t.hp<=0:break
		"pallas":
			if ally!=null:
				d.grow(side,ally,2,1)
				d.shield(side,ally,2)
		"passenger":
			for uid in [target,second]:
				if uid>0:d.mark_burn(enemy,uid,d.cards.passenger.burn)
		"saileach":d.summon(side,"battle_flag")
		"theresia":
			if s.hp<=15:
				for friend in s.units:d.grow(side,friend,2,2)
				d.heal(side,0,5)
		"jessica":d.shield(side,u,3)
		"silverash":
			for v in t.units:
				v.hidden=false
				d.damage(enemy,v.uid,3)
		"saria":
			for friend in s.units:d.shield(side,friend,2)

static func exit_ability(d,side,u):
	d.R.exit_effect(d,side,u)
	var s=d.sides[side]
	d.Extra.trigger(d,side,u,"on_exit")
	if not u.silenced:
		match u.id:
			"swire":d.draw(side)
			"pub_scout":s.hand.append("reserve")
			"savage":
				s.hand.append("reserve")
				d.draw_gear(side)
			"indra":d.grow(side,random_unit(d,s),2)

static func on_exit(d,side,u):
	exit_ability(d,side,u)
	for team in 2:
		for watcher in d.sides[team].units:
			if d.active(watcher,"mizuki"):d.grow(team,watcher,1,1)
			if team!=side and d.active(watcher,"reed"):d.damage(side,0,2,d.cards.reed)

static func cast(d,side,id,target,second=-1):
	if d.cards[id].has("rule"):
		d.Extra.cast(d,side,d.cards[id].rule,target,second)
		return
	var s=d.sides[side]
	var enemy=1-side
	var t=d.sides[enemy]
	var card=d.cards[id]
	match id:
		"reserve":d.R.mana(d,side,1)
		"skill_chant":
			d.draw(side)
			if s.hp>0:d.draw(side)
		"skill_fortify":
			d.heal(side,0,3)
			s.armor+=2
		"skill_overload","skill_arc":d.damage(enemy,target,card.damage,card)
		"skill_purify":
			var count=t.gear.size()+int(not t.field.is_empty())
			if count>0:
				var i=d.rng.randi_range(0,count-1)
				if i<t.gear.size():d.destroy_gear(enemy,i)
				else:
					d.clear_field(enemy)
			d.silence(enemy,d.unit(enemy,target))
		"skill_blizzard":
			for v in t.units:
				d.stasis(enemy,v)
				d.damage(enemy,v.uid,1)
		"skill_swarm":
			for i in 2:d.summon(side,"recruit")
		"skill_sweep":
			# Discard face down. No trigger and no identity in the public log.
			d.discard_trap(enemy)
			for v in t.units:v.hidden=false
			d.draw(side)
		"skill_ember":
			# Return is not a deployment: no repeated battlecry or deploy trap.
			d.R.revive(d,side,2)
		"skill_oath":
			d.damage(side,0,3,card)
			d.R.mana(d,side,2)
			if s.hp>0:d.draw(side)
		"skill_convert":
			var ally=d.unit(side,target)
			d.boost(side,ally,ally.armor)
			d.R.convert(d,side,ally)

static func responds(d,id,event,side=-1):
	if d.cards[id].has("rule"):return d.Extra.responds(d,side,d.cards[id].rule,event)
	match id:
		"skill_curfew":return d.sides[d.turn].history.round.plays==2
		"skill_shadow":return event.category==2
		"skill_warning":return not event.cancel and event.target==0
		"skill_thorns":return not event.cancel
		"skill_rain","skill_vendetta":
			var u=event.unit
			if u.hp<=0 or d.unit(d.turn,u.uid)==null:return false
			return id=="skill_rain" or (u.id not in d.Samples.GENERATED and d.cards[u.id].cost<=4)
	return false

static func respond(d,side,id,event):
	if d.cards[id].has("rule"):
		d.Extra.respond(d,side,d.cards[id].rule,event)
		return
	var enemy=1-side
	match id:
		"skill_shadow":event.cancel=true
		"skill_curfew":
			d.sides[enemy].history.locked=true
			d.draw(side)
		"skill_rain":
			d.damage(enemy,event.unit.uid,2)
			d.stasis(enemy,event.unit)
		"skill_vendetta":
			d.damage(enemy,event.unit.uid,2)
			d.bounce(enemy,event.unit)
		"skill_thorns":
			event.cancel=true
			d.damage(enemy,event.source,2,d.cards.skill_thorns)
		"skill_warning":
			event.power=ceili(event.power*.5)
			d.draw(side)

static func end_phase(d,side):
	var s=d.sides[side]
	var ground=d.field(side)
	var enemy=1-side
	for u in s.units:
		if u.silenced or u.hp<=0:continue
		d.Extra.trigger(d,side,u,"end_turn")
		match u.id:
			"kaltsit","pub_medic":d.heal_weakest(side)
			"shu":
				var amount=1 if ground=="" else 2
				d.heal(side,0,amount)
				for friend in s.units:d.heal(side,friend.uid,amount)
			"suzuran":
				var strongest=null
				for v in d.sides[enemy].units:
					if strongest==null or d.attack_power(enemy,v.uid)>d.attack_power(enemy,strongest.uid):strongest=v
				d.stasis(enemy,strongest)
			"haruka":
				if s.units.size()<=2:
					d.shield(side,u,2)
					s.armor+=2
			"mlynar":
				if u.uid not in s.history.round.attacked:d.grow(side,u,2)
			"skadi":d.heal(side,u.uid,2)
			"saria","ceylon":
				if u.id=="ceylon" and ground=="":d.heal_weakest(side,2,false)
				else:
					for friend in s.units:d.heal(side,friend.uid,2)
	match ground:
		"field_ring":d.heal(side,0,2)
		"field_underground":
			for u in s.units:d.shield(side,u,1)
		"field_spire":d.damage(enemy,0,2,d.cards.field_spire)
