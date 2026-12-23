extends RefCounted
const R=preload("res://scripts/crossline/faction_rules.gd")

static func cleanse(u):
	u.stopped=false
	u.stun=false
	u.burn=0

static func grow_all(d,i,x,y,armor=0,tokens=false):
	for u in R.living(d,i):
		if tokens and not d.token(u):continue
		d.grow(i,u,x,y)
		d.shield(i,u,armor)

static func detonate(d,i):
	var n=0
	for u in R.living(d,i):
		if u.burn>0:
			d.damage(i,u.uid,u.burn,{"indirect":true})
			n+=1
	if d.sides[i].burn>0 and not d.protected_leader(i):
		d.damage(i,0,d.sides[i].burn,{"indirect":true})
		n+=1
	return n

static func mutual(d,i,u,v,armor):
	if u==null or v==null:return
	d.shield(i,u,armor)
	var own=d.attack_power(i,u.uid)
	var other=d.attack_power(1-i,v.uid)
	for pair in [[i,u,1-i,v,own],[1-i,v,i,u,other]]:
		var actor=pair[1]
		var victim=pair[3]
		d.damage(pair[2],victim.uid,pair[4],{"indirect":true})
		if not actor.silenced:d.mark_burn(pair[2],victim.uid,d.cards[actor.id].get("burn",0))
		if victim.hp==0:d.Extra.trigger(d,pair[0],actor,"on_kill")
	for pair in [[i,u,v],[1-i,v,u]]:
		if pair[1].hp>0:
			d.after_attack(pair[0],pair[1],pair[2].hp==0)
			R.unit_attack(d,pair[0],pair[1],d.has_trait(pair[1],"ranged"),pair[2].hp==0)

static func cast(d,i,r,target,second):
	var e=1-i
	var t=d.sides[e]
	var s=d.sides[i]
	var h=s.history.round
	var a=d.unit(i,target)
	var v=d.unit(e,target)
	match r.op:
		"dmg_unit":d.damage(e,target,r.value,r)
		"summon_mon3tr_buff":
			d.summon(i,"mon3tr")
			grow_all(d,i,1,2,0,true)
			for u in s.units:
				if d.token(u):d.heal(i,u.uid,2)
		"overheal_shield_or_strike":
			var full=true
			for u in s.units+[s]:
				var uid=u.get("uid",0)
				var missing=(d.max_health(i,u) if uid else d.MAX_HP)-u.hp
				if missing>0:full=false
				d.heal(i,uid,r.value)
				if missing<r.value:
					if uid:d.shield(i,u,mini(3,r.value-missing))
					else:s.armor+=mini(3,r.value-missing)
			if full:
				d.draw(i)
				d.damage(e,target,r.value)
		"summon_ink_stones_field":
			for j in 2:d.summon(i,"ink_stone")
			if not s.field.is_empty():grow_all(d,i,1,1,1,true)
		"extend_field_mana_draw":
			if not s.field.is_empty():s.field.left=mini(5,s.field.left+r.turns)
			R.mana(d,i,r.mana)
			d.draw(i)
		"few_super_buff":
			if s.units.size()<=r.max_units:
				grow_all(d,i,r.atk,r.hp,r.armor)
				for u in s.units:cleanse(u)
		"self_ping_enrage":
			for u in s.units:d.damage(i,u.uid,1,{"nonlethal":true})
			grow_all(d,i,r.atk,r.hp,r.armor)
		"half_atk_aoe_block_armor":
			var u=R.strongest(d,i)
			if u!=null:d.Extra.area(d,e,mini(r.cap,ceili(d.attack_power(i,u.uid)*.5)))
			for x in s.units:
				if d.has_trait(x,"block"):d.shield(i,x,r.armor)
		"tutor_set_traps":
			for j in r.count:
				if d.trap_count(i)>=d.TRAPS:break
				d.tutor(i,func(id):return d.cards[id].get("trap",false) and id not in s.traps,0,false,true)
		"leader_extra_atk_repair":
			s.attacks+=1
			if s.gear.size()==d.GEAR:R.mend(d,i)
		"tutor_gear_or_rush_ally":
			if s.gear.is_empty():d.tutor(i,func(id):return d.cards[id].category==1,1)
			else:
				R.rush(d,i,a)
				d.shield(i,a,r.armor)
		"swarm_banner":
			for j in r.count:d.summon(i,"recruit")
			if s.units.size()>=r.threshold:grow_all(d,i,1,1,1)
		"victoria_charge":
			for u in s.units:
				d.boost(i,u,r.atk)
				if d.token(u) or d.cards[u.id].get("faction")=="维多利亚":R.rush(d,i,u)
		"hand_copy_discount":
			var options=s.hand.filter(func(id):return d.cards[id].category==0 and not d.cards[id].get("core",false))
			options.sort_custom(func(x,y):return d.cards[x].attack>d.cards[y].attack)
			if not options.is_empty():
				var id=options[0]
				var u=d.summon(i,id,-1,true)
				d.grow(i,u,3-d.cards[id].attack,3-d.cards[id].health)
			h.discount=1
		"draw_big_discount":
			if d.deck_size(i)<=5:s.hand.append_array(["reserve","reserve"])
			else:
				d.Extra.draw_many(d,i,2)
				for j in s.hand.size():
					if d.cards[s.hand[j]].cost>=5:R.discount(s,j,1,true)
		"ranged_barrage":
			for j in maxi(r.min_hits,s.units.filter(func(u):return d.has_trait(u,"ranged")).size()*2):R.ping(d,e,1,true)
		"buff_ranged_extra_atk":
			for u in s.units:
				if d.has_trait(u,"ranged"):
					d.boost(i,u,1)
					d.shield(i,u,1)
			a.attacks+=1
		"symphony_finale":
			d.Extra.area(d,e,r.dmg)
			R.charge(d,i,r.charge)
		"tutor_arts_add_note":
			d.tutor(i,func(id):return R.art(d.cards[id]))
			s.hand.append("music_note")
		"avalanche_shatter":
			for u in t.units:
				if R.frozen(u):d.damage(e,u.uid,r.dmg)
				else:d.stasis(e,u)
		"assimilate_all":
			var x=0
			var y=0
			for u in s.units:
				if u.uid==target:continue
				x+=d.attack_power(i,u.uid)
				y+=u.hp
				u.hp=0
			d.grow(i,a,x/2,y/2)
			d.shield(i,a,r.armor)
		"spawn_larvae":
			var count=2 if R.tribe(d,i,"阿戈尔").is_empty() else 3
			for j in count:d.summon(i,"seaborn_larva")
		"tribe_buff_or_tutor":
			var list=R.tribe(d,i,r.tribe)
			if list.size()<=1:d.tutor(i,func(id):return d.cards[id].category==0 and d.cards[id].faction==r.tribe,1)
			else:
				for u in list:d.grow(i,u,2,2)
		"grant_undying_rush":
			R.rush(d,i,a)
			h.get_or_add("undying",{})[target]=r.heal
		"mass_silence_verdict":
			var n=0
			for u in t.units:
				if not u.silenced:n+=1
				d.silence(e,u)
				R.debuff(d,e,u,1)
			if n>=2:
				d.draw(i)
				d.discard_trap(e)
		"cleanse_all_debuff_one":
			for u in s.units:
				cleanse(u)
				d.heal(i,u.uid,r.heal)
			R.debuff(d,e,v,r.debuff)
		"hero_trial_buff":
			d.grow(i,a,3,3)
			a.block=true
			a.counter+=2
			if s.units.size()==1:d.shield(i,a,4)
		"force_duel":mutual(d,i,a,d.unit(e,second),r.armor)
		"tutor_2_gear_discount":
			for n in 2:d.draw_gear(i)
			h.gear_discount=2
		"trigger_ally_exit":
			d.Effects.exit_ability(d,i,a)
			R.ping(d,e,r.ping)
		"mill_or_force_draw":
			if d.deck_size(e)<=10:
				d.Extra.draw_many(d,e,r.draw)
				s.armor+=r.armor
			else:d.mill(e,r.mill)
		"scry_highest_stasis":
			d.tutor(i,func(_id):return true,1,false,false,3)
			d.stasis(e,R.random_unit(d,e))
		"howl_snipe":
			if d.cards[v.id].cost>=5 or R.frozen(v):
				d.damage(e,target,r.heavy)
				d.draw(i)
			else:
				d.damage(e,target,r.base)
				d.stasis(e,v)
		"burn_all_detonate_heal":
			for u in t.units:d.mark_burn(e,u.uid,r.burn)
			d.heal(i,0,detonate(d,e))
		"encore_combo":
			var n=R.count_types(h)
			if n>=1:d.heal(i,0,2)
			if n>=2:d.Extra.shields(d,i,1)
			if n>=3:
				d.Extra.draw_many(d,i,2)
				R.mana(d,i,1)
		"tutor_missing_type":d.tutor(i,func(id):return (h.types & (1<<d.cards[id].category))==0)
		"revive_two_rush_aoe":
			for j in 2:R.revive(d,i,2,0,true)
			for seat in 2:d.Extra.area(d,seat,1)
		"decapitate":
			d.damage(e,target,r.dmg)
			if v.hp==0:
				var u=R.random_unit(d,i)
				if u!=null:u.hidden=true
				d.draw(i)
		"civilight_comeback":
			if s.hp<=r.hp_cap:
				d.heal(i,0,r.heal)
				d.Extra.shields(d,i,r.armor)
				for u in s.units:R.rush(d,i,u)
				R.revive(d,i)
		"blood_execute":
			R.self_loss(d,i,r.loss)
			if v!=null:v.hp=0
			else:grow_all(d,i,2,2)
		"shield_bash":
			d.damage(e,target,mini(r.cap,s.armor+R.max_shield(d,i)))
			d.stasis(e,v)
		"full_armor_repair":
			s.armor+=r.leader
			for u in s.units:d.shield(i,u,r.unit)
			R.mend(d,i,r.dur)
		"cheat_cheap_rush":
			for j in r.count:
				var list=range(s.hand.size()).filter(func(k):return d.cards[s.hand[k]].category==0 and d.cards[s.hand[k]].cost<=r.max_cost)
				if list.is_empty():break
				var id=R.pop(s,R.pick(d,list))
				var options=d.play_targets(i,id)
				var u=d.deploy(id,options[0] if not options.is_empty() else -1,-1,true)
				R.rush(d,i,u)
		"baton_pass":h.get_or_add("baton",{})[target]=r.cap
		"vault_or_tutor_big":
			if s.hand.count("reserve")>=2:
				for j in 2:d.tutor(i,func(id):return d.cards[id].category==0 and d.cards[id].cost>=5)
			else:s.hand.append_array(["reserve","reserve"])
		"spend_all_mercenary":
			if s.mana>0:
				var n=mini(s.mana,r.cap)
				s.armor+=s.mana
				s.mana=0
				d.grow(i,d.summon(i,"snow_merc"),n-1,n-1)
		"overload_all_shields":
			var n=0
			for u in s.units+[s]:
				n+=u.armor
				R.convert(d,i,u)
			for u in s.units:d.boost(i,u,mini(n,r.cap))
			R.rush(d,i,a)
		"double_shield_draw":
			d.shield(i,a,mini(r.cap,a.armor if a.armor>0 else 2))
			d.draw(i)
		_:push_error("Unknown art "+r.op)
