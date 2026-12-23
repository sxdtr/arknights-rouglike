extends RefCounted
## Declarative effects. All targets and costs are decided in Duel, including
## during AI forecasts. Never read a deck or a hidden hand in this dispatcher.

const Actions=preload("res://scripts/crossline/faction_actions.gd")

static func reveal(s):
	for u in s.units:u.hidden=false

static func area(d,side,value):
	for u in d.sides[side].units:d.damage(side,u.uid,value)

static func shields(d,side,value):
	var s=d.sides[side]
	s.armor+=value
	for u in s.units:d.shield(side,u,value)

static func draw_many(d,side,n):
	for i in n:
		if d.sides[side].hp<=0:break
		d.draw(side)

static func trigger(d,side,u,event,target=-1):
	if u.silenced:return
	var rule=d.cards[u.id].get("rule",{})
	if not rule.has(event):return
	var r=rule[event]
	var enemy=1-side
	var s=d.sides[side]
	var t=d.sides[enemy]
	var v=r.get("value",0)
	var friend=d.unit(side,target)
	var foe=d.unit(enemy,target)
	match r.op:
		"heal_leader":d.heal(side,0,v)
		"summon":
			for i in r.count:d.summon(side,r.token)
		"reveal_and_mana":
			reveal(t)
			d.R.mana(d,side,v)
		"buff_allies":
			for a in s.units:d.grow(side,a,r.atk,r.hp)
		"self_armor":d.shield(side,u,v)
		"dmg_unit":d.damage(enemy,target,v)
		"buff_ally":d.grow(side,friend,r.atk,r.hp)
		"silence_unit":d.silence(enemy,foe)
		"aoe_units":area(d,enemy,v)
		"reveal_all":reveal(t)
		"stasis_unit":d.stasis(enemy,foe)
		"stasis_random":d.stasis(enemy,d.Effects.random_unit(d,t))
		"burn_unit":d.mark_burn(enemy,target,v)
		"cleanse_heal":
			if friend!=null:
				friend.stopped=false
				friend.stun=false
				friend.burn=0
				d.heal(side,target,v)
		"armor_allies":shields(d,side,v)
		"debuff_unit":
			if foe!=null:d.R.debuff(d,enemy,foe,r.atk)
		"draw":draw_many(d,side,v)
		"add_reserve":
			for i in v:s.hand.append("reserve")
		"grow_self":d.grow(side,u,r.atk,r.hp)
		"heal_self":d.heal(side,u.uid,v)
		"heal_weakest":d.heal_weakest(side,v)
		"idle_grow":
			if u.uid not in s.history.round.attacked:d.grow(side,u,r.atk,r.hp)
		"heal_allies":
			for a in s.units:d.heal(side,a.uid,v)
		"stasis_strongest":
			var best=null
			for a in d.Effects.living(t):
				if best==null or d.attack_power(enemy,a.uid)>d.attack_power(enemy,best.uid):best=a
			d.stasis(enemy,best)
		_:push_error("Unknown operator effect "+r.op)

static func field_start(d,side):
	var r=d.field_rule(side)
	var s=d.sides[side]
	if r.has("start_heal_leader"):d.heal(side,0,r.start_heal_leader)
	if r.has("start_leader_armor"):s.armor+=r.start_leader_armor
	if r.has("start_reserve"):s.hand.append("reserve")
	if r.has("start_few_buff"):
		var a=r.start_few_buff
		if s.units.size()<=a[0]:
			for u in s.units:d.grow(side,u,a[1],a[2])

static func field_end(d,side):
	var r=d.field_rule(side)
	var s=d.sides[side]
	if r.has("end_buff_tokens"):
		var a=r.end_buff_tokens
		for u in s.units:
			if d.token(u):d.grow(side,u,a[0],a[1])
	if r.has("end_heal_allies"):
		for u in s.units:
			var enhanced=r.has("tribe_bonus") and d.R.tribe_active(d,u,r.tribe_bonus)
			d.heal(side,u.uid,r.tribe_bonus[3] if enhanced else r.end_heal_allies)
	if r.has("end_summon"):d.summon(side,r.end_summon)
	if r.has("end_stasis_random"):d.stasis(1-side,d.Effects.random_unit(d,d.sides[1-side]))
	var total=r.get("both_end_aoe",0)+d.field_rule(1-side).get("both_end_aoe",0)
	if total>0:
		for seat in 2:area(d,seat,total)

static func field_exit(d,side):
	var h=d.sides[side].history.round
	if not h.get("lost",false) and d.field_rule(side).has("first_exit_reserve"):
		d.sides[side].hand.append("reserve")
	h.lost=true
	for seat in 2:
		var r=d.field_rule(seat)
		if r.has("on_any_exit_buff"):
			var a=r.on_any_exit_buff
			d.grow(seat,d.Effects.random_unit(d,d.sides[seat]),a[0],a[1])
		if side!=seat and r.has("enemy_exit_aoe"):area(d,side,r.enemy_exit_aoe)

static func cast(d,side,r,target,second):
	var s=d.sides[side]
	var enemy=1-side
	var t=d.sides[enemy]
	var friend=d.unit(side,target)
	var foe=d.unit(enemy,target)
	match r.op:
		"aoe_units":area(d,enemy,r.value)
		"dmg_damaged":d.damage(enemy,target,r.injured if foe.hp<d.max_health(enemy,foe) else r.full)
		"silence_draw":
			d.silence(enemy,foe)
			d.draw(side)
		"heal_armor_ally":
			d.heal(side,target,r.heal)
			d.shield(side,friend,r.armor)
		"armor_all":shields(d,side,r.value)
		"buff_rush_ally":
			d.grow(side,friend,r.atk)
			if target not in s.history.round.attacked:friend.attacks=maxi(friend.attacks,1)
		"temp_buff_allies":
			for u in s.units:d.boost(side,u,r.atk)
		"dmg_stasis":
			d.damage(enemy,target,r.value)
			d.stasis(enemy,foe)
		"freeze_shatter":
			for u in t.units:
				if u.stopped or u.stun:d.damage(enemy,u.uid,r.value)
				d.stasis(enemy,u)
		"recall_ally":
			if d.bounce(side,friend):d.heal(side,0,r.heal)
		"bounce_any":d.bounce(enemy,foe)
		"stealth_buff_ally":
			friend.hidden=true
			d.grow(side,friend,r.atk)
		"reveal_draw":
			reveal(t)
			d.draw(side)
		"break_gear_draw":
			if not t.gear.is_empty():d.destroy_gear(enemy,d.rng.randi_range(0,t.gear.size()-1))
			d.draw(side)
		"break_field_aoe":
			d.clear_field(enemy)
			area(d,enemy,r.value)
		"repair_gear":
			for item in s.gear:item.left=mini(d.durability(side,item.id),item.left+r.dur)
			s.armor+=r.armor
		"tutor_unit_gear":
			d.draw_category(side,0)
			d.draw_gear(side)
		"mint_reserve":
			s.hand.append("reserve")
			d.heal(side,0,r.heal)
		"overclock":
			d.R.mana(d,side,r.gain)
			s.history.debt=s.history.get("debt",0)+1
		"aoe_burn","all_burn":
			for u in t.units:
				if r.has("dmg"):d.damage(enemy,u.uid,r.dmg)
				d.mark_burn(enemy,u.uid,r.burn)
		"trigger_burn":
			for i in r.times:
				if t.burn>0:d.damage(enemy,0,t.burn)
				for u in t.units:
					if u.burn>0:d.damage(enemy,u.uid,u.burn)
		"sac_draw_mana":
			friend.hp=0
			draw_many(d,side,r.draw)
			d.R.mana(d,side,r.mana)
		"sac_buff_other":
			friend.hp=0
			var recipient=d.unit(side,second)
			d.grow(side,recipient,r.atk,r.hp)
			d.shield(side,recipient,r.armor)
		"grant_duel":
			friend.block=true
			friend.counter+=r.counter
			d.shield(side,friend,r.armor)
		"random_pings":
			for i in r.hits:
				var ids=d.targets(side)
				if ids.is_empty() or t.hp<=0:break
				d.damage(enemy,ids[d.rng.randi_range(0,ids.size()-1)],r.dmg)
		"pierce_leader":
			d.damage(enemy,0,r.dmg,r)
			draw_many(d,side,r.draw)
		"heal_all":
			d.heal(side,0,r.value)
			for u in s.units:d.heal(side,u.uid,r.value)
		"summon_pair":
			for token in r.tokens:d.summon(side,token)
		"clone_unit":
			var clone=d.summon(side,friend.id,-1,true)
			var card=d.cards[friend.id]
			d.grow(side,clone,1-card.attack,1-card.health)
		"buff_injured_ally":
			d.grow(side,friend,r.atk,r.hp)
			friend.block=true
		"temp_debuff_all":
			for u in t.units:d.R.debuff(d,enemy,u,r.atk,true)
		"both_draw_mill":
			draw_many(d,side,r.draw)
			draw_many(d,enemy,r.draw)
			d.mill(enemy,r.mill)
		"blast_unit":
			for seat in 2:
				for u in d.sides[seat].units:d.damage(seat,u.uid,r.main if u.uid==target else r.splash)
		"comeback_wave":
			if s.hp<=r.hp_cap:
				d.heal(side,0,r.heal)
				area(d,enemy,r.dmg)
		_:Actions.cast(d,side,r,target,second)

static func responds(d,side,r,e):
	if e.get("cancel",false):return false
	var s=d.sides[side]
	match r.op:
		"cancel_stealth_stasis":return e.target>0
		"summon_wolf_stasis_top","venom_trap":return not e.has("unit") or (e.unit.hp>0 and d.unit(1-side,e.unit.uid)!=null)
		"force_draw_tax":return d.turn!=side
		"revive_fallen_aoe":return e.has("fallen")
		"counter_trap_or_draw":return e.category==2 and (not e.active_art or e.get("draw_art",false))
	match r.trigger:
		"deploy":
			var u=e.unit
			return u.hp>0 and d.unit(1-side,u.uid)!=null and d.cards[u.id].cost>=r.get("min_cost",0)
		"play":return e.category in [1,3] if r.op=="cancel_gear_or_field_draw" else e.active_art
		"attack":
			match r.op:
				"cancel_stealth_defender":return e.target>0
				"leader_armor_before":return e.target==0
				"cancel_lethal_heal":return e.target==0 and e.power>=s.armor+s.hp
			return true
		"ally_killed":return e.source>0 and d.unit(1-side,e.source)!=null
		"enemy_draw":return e.count==2
	return false

static func respond(d,side,r,e):
	var enemy=1-side
	var s=d.sides[side]
	var t=d.sides[enemy]
	match r.op:
		"stasis_and_reserve":
			d.stasis(enemy,e.unit)
			s.hand.append("reserve")
		"dmg_deployed":d.damage(enemy,e.unit.uid,r.value)
		"silence_deployed_draw":
			d.silence(enemy,e.unit)
			d.draw(side)
		"burn_all_enemies":
			for u in t.units:d.mark_burn(enemy,u.uid,r.value)
		"summon_blocker":e.target=d.summon(side,r.token).uid
		"cancel_stasis":
			e.cancel=true
			if e.source==0:
				t.history.frozen=true
				t.attacks=0
			else:d.stasis(enemy,d.unit(enemy,e.source))
		"dmg_attacker":
			d.damage(enemy,e.source,r.value,r)
			if d.unit(enemy,e.source).hp<=0:e.cancel=true
		"cancel_stealth_defender":
			e.cancel=true
			d.unit(side,e.target).hidden=true
		"burn_caster_leader":d.damage(enemy,0,r.value,r)
		"cancel_gear_or_field_draw":
			e.cancel=true
			d.draw(side)
		"leader_armor_before":s.armor+=r.value
		"execute_killer":
			var killer=d.unit(enemy,e.source)
			d.remove_unit(enemy,killer)
			d.sync_auras()
			# Direct removal has a visual defeat but no on_exit or fallen history.
			d.log_event(enemy,d.cards[killer.id].name+"被消灭",killer.uid,0,{"depart":"defeat","card_id":killer.id})
		"counter_draw":draw_many(d,side,r.value)
		"punish_big":
			d.damage(enemy,e.unit.uid,r.dmg)
			d.R.debuff(d,enemy,e.unit,r.debuff)
		"cancel_lethal_heal":
			e.cancel=true
			d.heal(side,0,r.value)
		"cancel_stealth_stasis":
			e.cancel=true
			d.unit(side,e.target).hidden=true
			if e.source==0:
				t.history.frozen=true
				t.attacks=0
			else:d.stasis(enemy,d.unit(enemy,e.source))
		"summon_wolf_stasis_top":
			d.summon(side,"wolf_shadow")
			var u=d.R.strongest(d,enemy)
			if u!=null:
				d.damage(enemy,u.uid,2)
				d.stasis(enemy,u)
		"stasis_top2_armor":
			for u in d.R.ranked(d,enemy).slice(0,2):d.stasis(enemy,u)
			s.armor+=r.armor
		"force_draw_tax":
			if t.history.round.plays==0:t.history.round.tax=r.tax
			draw_many(d,enemy,r.draw)
		"venom_trap":
			for u in t.units:
				if u.burn>0:d.damage(enemy,u.uid,r.extra)
				d.mark_burn(enemy,u.uid,r.burn)
		"revive_fallen_aoe":
			d.R.revive(d,side,r.hp,r.armor)
			area(d,enemy,r.aoe)
		"counter_trap_or_draw":
			e.cancel=true
			draw_many(d,side,2)
			var u=d.R.random_unit(d,side)
			if u!=null:u.hidden=true
		_:push_error("Unknown trap "+r.op)
