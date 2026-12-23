extends RefCounted
const R=preload("res://scripts/crossline/faction_rules.gd")
const Actions=preload("res://scripts/crossline/faction_actions.gd")

static func targets(d,i,skill):
	var s=d.sides[i]
	var r=skill.rule
	match skill.mode:
		"enemy":return d.targets(i,false,skill)
		"unit":
			var ids=[]
			for u in R.living(d,1-i):
				if not u.hidden or r.op=="ascalon_strike":ids.append(u.uid)
			if ids.is_empty() and r.op=="tutor_gear_or_dmg" and d.deck_size(i)>0:ids.append(d.NONE)
			return ids
		"ally":
			var ids=[]
			for u in R.living(d,i):
				if r.op=="cheap_ally_rush_atk" and d.cards[u.id].cost>r.max_cost:continue
				if r.op=="sac_buff_strongest" and s.units.size()<2:continue
				ids.append(u.uid)
			return ids
	return [d.NONE]

static func use(d,i,r,target):
	var e=1-i
	var t=d.sides[e]
	var s=d.sides[i]
	var h=s.history.round
	var a=d.unit(i,target)
	var v=d.unit(e,target)
	match r.op:
		"ling_skill":
			if s.field.is_empty():d.summon(i,"ink_stone")
			else:Actions.grow_all(d,i,1,1,1,true)
		"haruka_skill":
			if s.units.size()<=2:
				Actions.grow_all(d,i,1,1)
				s.armor+=2
			else:d.heal_weakest(i,2)
		"stasis_and_mana":
			d.stasis(e,v)
			R.mana(d,i,r.mana)
		"enrage_ally":
			d.damage(i,target,1,{"nonlethal":true})
			d.grow(i,a,r.atk)
			d.heal(i,target,r.heal)
		"aoe_burn":
			for u in t.units:
				d.damage(e,u.uid,r.dmg)
				d.mark_burn(e,u.uid,r.burn)
		"tutor_trap_discount":d.tutor(i,func(id):return d.cards[id].get("trap",false),r.discount,true)
		"stealth_temp_atk":
			a.hidden=true
			d.boost(i,a,r.atk)
		"repair_and_leader_atk":
			R.mend(d,i,r.dur)
			s.buff+=r.atk
		"rush_and_armor":
			R.rush(d,i,a)
			d.shield(i,a,r.armor)
		"summon_and_mana":
			d.summon(i,r.token)
			R.mana(d,i,r.mana)
		"allies_atk_armor":
			for u in s.units:
				d.boost(i,u,r.atk)
				d.shield(i,u,r.armor)
		"draw_and_big_hand_discount":
			d.draw(i)
			if s.hand.size()>=6:R.discount(s,R.hand_unit(d,i,true))
		"combo_strike_armor":
			d.damage(e,target,3 if h.plays>=2 else 2)
			if h.plays>=2:s.armor+=2
		"random_pings":
			for n in r.hits:R.ping(d,e,r.dmg,true)
		"buff_ranged_or_armor":
			if d.has_trait(a,"ranged"):d.grow(i,a,1)
			d.shield(i,a,2)
		"add_note_and_charge":
			s.hand.append("music_note")
			R.charge(d,i,1)
		"dmg_and_arts_silence":
			d.damage(e,target,r.dmg)
			if h.get("arts",false):d.silence(e,v)
		"stasis_or_dmg":
			if R.frozen(v):d.damage(e,target,r.dmg)
			else:d.stasis(e,v)
		"leader_armor_debuff_top":
			s.armor+=r.armor
			R.debuff(d,e,R.strongest(d,e),r.debuff,true)
		"sac_buff_strongest":
			a.hp=0
			d.grow(i,R.strongest(d,i),r.atk,r.hp)
		"summon_larvae_heal":
			for n in r.count:d.summon(i,"seaborn_larva")
			d.heal(i,0,r.heal)
		"tribe_grow_heal":
			if d.cards[a.id].get("faction")==r.tribe:d.grow(i,a,1,1)
			d.heal(i,target,2)
		"ally_armor_temp_atk":
			d.shield(i,a,r.armor)
			d.boost(i,a,r.atk)
		"silence_and_dmg":
			d.silence(e,v)
			d.damage(e,target,r.dmg)
		"cleanse_heal":
			Actions.cleanse(a)
			d.heal(i,target,r.value)
		"pallas_skill":
			d.grow(i,a,1,1)
			d.shield(i,a,2)
			if s.units.size()==1:a.counter+=1
		"grant_block_armors":
			a.block=true
			d.shield(i,a,r.unit_armor)
			s.armor+=r.leader_armor
		"tutor_gear_or_dmg":
			if not d.tutor(i,func(id):return d.cards[id].category==1):d.damage(e,target,r.dmg)
		"trigger_exit_and_reserve":
			d.Effects.exit_ability(d,i,a)
			s.hand.append("reserve")
		"mill_and_heal":
			d.mill(e,r.mill)
			d.heal(i,0,r.heal)
		"foe_draw_buff_ally":
			d.draw(e)
			d.boost(i,R.random_unit(d,i),r.atk)
		"typhon_snipe":d.damage(e,target,r.heavy if R.frozen(v) or d.cards[v.id].cost>=5 else r.base)
		"rand_stasis_ally_armor":
			d.stasis(e,R.random_unit(d,e))
			d.shield(i,R.random_unit(d,i),r.armor)
		"dmg_and_burn":
			d.damage(e,target,r.dmg)
			d.mark_burn(e,target,r.burn)
		"detonate_and_heal":
			Actions.detonate(d,e)
			d.heal(i,0,r.heal)
		"types_scaled_dmg":d.damage(e,target,mini(r.cap,R.count_types(h)+1))
		"heal_and_field_armor":
			d.heal_weakest(i,r.heal)
			if not s.field.is_empty():s.armor+=r.armor
		"dmg_kill_burn_leader":
			d.damage(e,target,r.dmg)
			if v.hp==0:d.damage(e,0,r.ping,r)
		"revive_with_armor":R.revive(d,i,r.hp,r.armor)
		"ascalon_strike":
			var weak=v.hidden or v.hp<d.max_health(e,v)
			d.damage(e,target,3 if weak else 2)
			if weak:d.mark_burn(e,target,1)
		"sweep_or_draw":
			d.Extra.reveal(t)
			if d.trap_count(e)>0:d.discard_trap(e)
			else:d.draw(i)
		"theresia_skill":
			if s.hp<=15:
				d.heal(i,0,4)
				Actions.grow_all(d,i,1,1)
			else:d.heal(i,0,2)
		"blood_mana_strike":
			R.self_loss(d,i,r.loss)
			R.mana(d,i,r.mana)
			d.damage(e,target,r.dmg)
		"dual_armor":
			s.armor+=r.armor
			d.shield(i,a,r.armor)
		"armor_counter_mana":
			d.shield(i,a,r.armor)
			a.counter+=r.counter
			R.mana(d,i,r.mana)
		"cheap_ally_rush_atk":
			R.rush(d,i,a)
			d.boost(i,a,r.atk)
		"perm_atk_death_draw":
			d.grow(i,a,r.atk)
			h.get_or_add("death_draw",{})[target]=true
		"reveal_and_reserve":
			d.Extra.reveal(t)
			s.hand.append("reserve")
		"summon_merc_and_armor":
			d.grow(i,d.summon(i,"snow_merc"),1,2)
			if h.get("reserves",0)>0:s.armor+=2
		"all_units_armor_heal":
			for u in s.units:d.shield(i,u,r.armor)
			d.heal_weakest(i,r.heal)
		_:push_error("Unknown leader ability "+r.op)
