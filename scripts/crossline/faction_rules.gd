extends RefCounted
## Stateful modifiers shared by live matches and the public-board projection.
static func once(h,key,limit=1):
	var n=h.get(key,0)
	if n>=limit:return false
	h[key]=n+1
	return true

static func living(d,i):
	return d.Effects.living(d.sides[i])

static func pick(d,list):
	return null if list.is_empty() else list[d.rng.randi_range(0,list.size()-1)]

static func random_unit(d,i):
	return d.Effects.random_unit(d,d.sides[i])

static func ranked(d,i,reverse=false):
	var a=living(d,i)
	a.sort_custom(func(x,y):return d.attack_power(i,x.uid)>d.attack_power(i,y.uid))
	if reverse:a.reverse()
	return a

static func strongest(d,i):
	var a=ranked(d,i)
	return a.front() if not a.is_empty() else null

static func tribe(d,i,name):
	return living(d,i).filter(func(u):return d.cards[u.id].get("faction")==name)

static func tribe_active(d,u,a):
	return d.cards[u.id].get("faction")==a[0] and tribe(d,0,a[0]).size()+tribe(d,1,a[0]).size()>=a[1]

static func frozen(u):
	return u!=null and (u.stun or u.stopped)

static func count_types(h):
	var n=0
	for i in 4:n+=int(bool(h.types & (1<<i)))
	return n

static func art(c):
	return c.category==2 and not c.trap

# Wiretap targets draw effects. Searching a deck or forcing the opponent to
# draw is distinct from drawing one's own cards, regardless of display text.
const DRAW_OPS=[
	"silence_draw","reveal_draw","break_gear_draw","sac_draw_mana","pierce_leader",
	"both_draw_mill","overheal_shield_or_strike","extend_field_mana_draw",
	"tutor_gear_or_rush_ally","draw_big_discount","tutor_arts_add_note",
	"mass_silence_verdict","scry_highest_stasis","howl_snipe","encore_combo",
	"tutor_missing_type","decapitate","vault_or_tutor_big","double_shield_draw"]
static func draws(id,c):
	return id in ["skill_chant","skill_sweep","skill_oath"] or c.get("rule",{}).get("op","") in DRAW_OPS

static func gear(d,i,key):
	for item in d.sides[i].gear:
		if d.cards[item.id].get("rule",{}).has(key):return true
	return false

static func repair(d,i,item,n=1):
	item.left=mini(d.durability(i,item.id),item.left+n)

static func mend(d,i,n=1):
	for item in d.sides[i].gear:repair(d,i,item,n)

static func ping(d,i,n,leader=false):
	var u=random_unit(d,i)
	if u!=null:d.damage(i,u.uid,n)
	elif leader:d.damage(i,0,n)

static func charge(d,i,n):
	var f=d.sides[i].field
	var r=d.field_rule(i)
	if r.has("charge_on_arts"):
		f.charge=mini(r.max_burst/r.charge_on_arts,f.get("charge",0)+n)

static func heal_or_shield(d,i,n):
	var s=d.sides[i]
	if living(d,i).any(func(u):return u.hp<d.max_health(i,u)):d.heal_weakest(i,n,false)
	else:s.armor+=n

static func cost(d,i,c,index):
	var s=d.sides[i]
	var h=s.history.round
	var r=d.field_rule(i)
	var pay=c.cost
	if c.get("trap",false):pay=maxi(1,pay-r.get("trap_discount",0))
	if c.cost>=4 and not h.get("big",false):
		var a=r.get("big_hand_discount",[999,0])
		pay-=a[1] if s.hand.size()>=a[0] else r.get("first_big_discount",0)
	if c.category==1:pay-=h.get("gear_discount",0)
	if art(c):pay-=h.get("art_discount",0)
	var op=c.get("rule",{}).get("op","")
	if op=="symphony_finale":pay-=s.history.get("arts",0)/2
	if op=="tutor_2_gear_discount":pay-=h.get("reserves",0)
	pay-=h.get("discount",0)+s.get("discounts",{}).get(index,0)+s.get("temporary",{}).get(index,0)
	return maxi(2 if op=="symphony_finale" else 0,pay)+h.get("tax",0)

static func discount(s,index,n=1,temp=false):
	if index==null or index<0:return
	var key="temporary" if temp else "discounts"
	if not s.has(key):s[key]={}
	s[key][index]=s[key].get(index,0)+n

static func pop(s,index):
	for key in ["discounts","temporary"]:
		if not s.has(key):continue
		var next={}
		for j in s[key]:
			if j!=index:next[j-int(j>index)]=s[key][j]
		s[key]=next
	return s.hand.pop_at(index)

static func hand_unit(d,i,highest=false):
	var s=d.sides[i]
	var a=range(s.hand.size()).filter(func(j):return d.cards[s.hand[j]].category==0)
	if not highest or a.is_empty():return pick(d,a)
	a.sort_custom(func(x,y):return d.cards[s.hand[x]].cost>d.cards[s.hand[y]].cost)
	return a.front()

static func mana(d,i,n):
	var s=d.sides[i]
	if n<=0 or s.get("skip_mana",false):return
	s.mana+=n
	var r=d.field_rule(i)
	if r.has("first_mana_buff_atk") and once(s.history.round,"mana_buff"):
		d.grow(i,random_unit(d,i),r.first_mana_buff_atk)

static func start(d,i):
	var s=d.sides[i]
	var r=d.field_rule(i)
	if r.has("start_few_heal") and s.units.size()<=r.start_few_heal[0]:
		for u in s.units:d.heal(i,u.uid,r.start_few_heal[1])
	if r.has("start_gear_armor") and not s.gear.is_empty():
		s.armor+=r.start_gear_armor
		d.shield(i,random_unit(d,i),r.start_gear_armor)
	for item in s.gear:
		var g=d.cards[item.id].get("rule",{})
		if g.has("start_rand_armor"):d.shield(i,random_unit(d,i),g.start_rand_armor)
		if g.has("solo_unit_guard_armor") and s.units.size()==1:s.units[0].armor=maxi(s.units[0].armor,g.solo_unit_guard_armor)
		if not s.field.is_empty():mana(d,i,g.get("with_field_mana",0))

static func finish(d,i):
	var s=d.sides[i]
	var h=s.history.round
	var r=d.field_rule(i)
	var e=1-i
	var alive=living(d,i)
	if r.has("end_summon_or_buff"):
		var a=r.end_summon_or_buff
		if alive.size()<a[1]:d.summon(i,a[0])
		else:
			for u in alive:d.grow(i,u,a[2])
	if r.has("mix2_heal_armor") and count_types(h)>=2:
		d.heal(i,0,r.mix2_heal_armor[0])
		d.shield(i,random_unit(d,i),r.mix2_heal_armor[1])
		if count_types(h)>=3:
			d.Extra.draw_many(d,i,r.mix3_draw_ping[0])
			d.damage(e,0,r.mix3_draw_ping[1],r)
	if r.has("end_swarm_armor") and alive.size()>=r.end_swarm_armor[0]:s.armor+=r.end_swarm_armor[1]
	if r.has("end_no_loss_heal_armor") and not h.get("lost",false):
		d.heal(i,0,r.end_no_loss_heal_armor[0])
		d.shield(i,random_unit(d,i),r.end_no_loss_heal_armor[1])
	if r.has("end_if_stasis_heal_armor") and living(d,e).any(frozen):
		for u in alive:d.heal(i,u.uid,r.end_if_stasis_heal_armor[0])
		s.armor+=r.end_if_stasis_heal_armor[1]
	if r.has("end_shield_ping") and s.armor>0:ping(d,e,r.end_shield_ping)
	if r.has("end_unspent_reserve_armor") and s.mana>0:
		for n in r.end_unspent_reserve_armor[0]:s.hand.append("reserve")
		s.armor+=r.end_unspent_reserve_armor[1]
	if r.has("end_shield_heal_or_draw"):
		var n=mini(r.end_shield_heal_or_draw,alive.filter(func(u):return u.armor>0).size())
		if n==r.end_shield_heal_or_draw and s.hp==d.MAX_HP and alive.all(func(u):return u.hp==d.max_health(i,u)):d.draw(i)
		else:
			for k in n:d.heal_weakest(i,1)

static func late(d,i):
	var r=d.field_rule(1-i)
	var alive=living(d,i)
	if r.has("sands_burn") and not alive.is_empty():
		alive.sort_custom(func(x,y):return x.hp>y.hp)
		d.mark_burn(i,alive[0].uid,r.sands_burn)
		if alive.filter(func(u):return u.burn>0).size()>=r.sands_leader_burn[0]:d.mark_burn(i,0,r.sands_leader_burn[1],r)
	if r.has("end_block_burn") and living(d,1-i).any(func(u):return d.has_trait(u,"block")):
		var u=pick(d,alive)
		if u!=null:d.mark_burn(i,u.uid,r.end_block_burn)

static func enter(d,i,u):
	var r=d.field_rule(i)
	var c=d.cards[u.id]
	var armor=r.get("on_any_summon_armor",0)
	if c.detail=="术师":armor+=r.get("caster_enter_armor",0)
	if d.has_trait(u,"block"):armor+=r.get("block_enter_armor",0)
	d.shield(i,u,armor)
	if r.has("enter_dmg_reduce"):d.sides[i].history.round.get_or_add("guard",{})[u.uid]=true
	if d.token(u) and r.has("bonus_summon_once") and once(d.sides[i].history.round,"bonus_summon"):
		d.summon(i,r.bonus_summon_once)

static func play(d,i,id):
	var s=d.sides[i]
	var c=d.cards[id]
	var h=s.history.round
	var r=d.field_rule(i)
	h.erase("discount")
	h.erase("tax")
	if c.category==1:h.erase("gear_discount")
	if c.category==3 or c.detail in ["辅助","医疗"]:h.support=true
	if h.plays==2:mana(d,i,r.get("second_play_mana",0))
	if h.plays==3 and r.has("third_play_ping_armor"):
		ping(d,1-i,r.third_play_ping_armor[0])
		s.armor+=r.third_play_ping_armor[1]
	if id=="reserve":
		h.reserves=h.get("reserves",0)+1
		if r.has("on_reserve_heal") and once(h,"reserve_heal",r.on_reserve_heal[1]):d.heal(i,0,r.on_reserve_heal[0])
	if art(c):
		h.erase("art_discount")
		s.history.arts=s.history.get("arts",0)+1
		h.arts=true
		charge(d,i,1)
		use_skill(d,i)
		if r.has("arts_buff_caster"):
			d.grow(i,pick(d,living(d,i).filter(func(u):return d.cards[u.id].detail=="术师")),r.arts_buff_caster)
		if r.has("first_arts_sami_boon") and once(h,"boon"):
			if not living(d,i).is_empty() and (living(d,1-i).is_empty() or d.rng.randi()%2==0):d.grow(i,random_unit(d,i),1,1)
			else:d.stasis(1-i,random_unit(d,1-i))
		for item in s.gear:
			var g=d.cards[item.id].get("rule",{})
			if g.has("on_arts_ping_discount"):
				ping(d,1-i,g.on_arts_ping_discount[0])
				if once(h,"staff"):h.art_discount=g.on_arts_ping_discount[1]

static func use_skill(d,i):
	var r=d.field_rule(i)
	var s=d.sides[i]
	if r.has("first_skill_or_arts_draw") and once(s.history.round,"use_skill"):
		s.cd=maxi(0,s.cd-r.reduce_cd_once)
		d.Extra.draw_many(d,i,r.first_skill_or_arts_draw)

static func deck_loss(d,i,n):
	var r=d.field_rule(1-i)
	if not r.has("on_enemy_deck_loss_armor"):return
	var s=d.sides[1-i]
	var a=r.on_enemy_deck_loss_armor
	for j in n:
		if once(s.history.round,"deck_armor",a[1]):s.armor+=a[0]

static func self_loss(d,i,n):
	d.damage(i,0,n,{"true_loss":true,"bypass":true})

static func hurt(d,i):
	if i!=d.turn:return
	var r=d.field_rule(i)
	if r.has("on_self_hurt_buff"):
		var a=r.on_self_hurt_buff
		d.grow(i,random_unit(d,i),a[0],a[1])
	if r.has("first_self_hurt_mana_draw") and once(d.sides[i].history.round,"self_loss"):
		mana(d,i,r.first_self_hurt_mana_draw[0])
		d.Extra.draw_many(d,i,r.first_self_hurt_mana_draw[1])

static func convert(d,i,u):
	if u.armor<=0:return
	u.armor=0
	var r=d.field_rule(i)
	if r.has("on_armor_convert_heal") and once(d.sides[i].history.round,"convert",r.on_armor_convert_heal[1]):
		d.heal(i,0,r.on_armor_convert_heal[0])

static func debuff(d,i,u,n,temp=false):
	if u==null or u.hp<=0 or d.field_rule(i).get("ally_immune_debuff",false):return
	n=mini(n,d.attack_power(i,u.uid))
	if n<=0:return
	if temp:d.boost(i,u,-n)
	else:u.buff-=n
	var r=d.field_rule(1-i)
	if r.has("on_enemy_debuff_burn"):d.mark_burn(i,u.uid,r.on_enemy_debuff_burn)

static func unmask(d,i,attack):
	var r=d.field_rule(i)
	var h=d.sides[i].history.round
	if attack and r.has("first_unstealth_draw") and once(h,"reveal_draw"):d.draw(i)
	if r.has("unstealth_or_trap_stasis") and once(h,"ambush"):d.stasis(1-i,random_unit(d,1-i))

static func revive(d,i,hp=-1,armor=0,fast=false):
	var s=d.sides[i]
	if s.history.fallen.is_empty():return null
	var u=d.summon(i,s.history.fallen.pop_back(),hp)
	d.shield(i,u,armor)
	if fast:rush(d,i,u)
	var r=d.field_rule(i)
	if r.has("on_revive_buff"):
		var a=r.on_revive_buff
		d.grow(i,u,a[0],a[1])
		d.shield(i,u,a[2])
	torch(d,i)
	return u

static func rush(d,i,u):
	if u==null:return
	var h=d.sides[i].history.round
	h.get_or_add("fast",{})[u.uid]=true
	if u.uid not in h.attacked:u.attacks=maxi(1,u.attacks)

static func torch(d,i):
	for item in d.sides[i].gear:
		var r=d.cards[item.id].get("rule",{})
		if r.has("on_revive_or_kill_charge"):
			item.charge=mini(r.on_revive_or_kill_charge,item.get("charge",0)+1)
			d.heal(i,0,1)

static func exit_effect(d,i,u):
	var r=d.field_rule(i)
	if r.has("on_ally_exit_ping") and not u.silenced and (u.id in ["swire","pub_scout","savage","indra"] or d.cards[u.id].get("rule",{}).has("on_exit")):
		ping(d,1-i,r.on_ally_exit_ping)

static func fallen(d,i,u):
	var s=d.sides[i]
	var e=1-i
	var r=d.field_rule(i)
	var h=s.history.round
	for seat in 2:
		var a=d.field_rule(seat).get("on_any_exit_buff_strongest",[])
		if not a.is_empty():
			var v=strongest(d,seat)
			d.grow(seat,v,a[0],a[1])
			if v!=null:d.heal(seat,v.uid,a[2])
	if r.has("ally_exit_ping_burn") and not d.token(u):
		var v=random_unit(d,e)
		if v!=null:
			d.damage(e,v.uid,r.ally_exit_ping_burn[0])
			d.mark_burn(e,v.uid,r.ally_exit_ping_burn[1])
	if r.has("own_turn_exit_temp_atk") and d.turn==i:d.boost(i,random_unit(d,i),r.own_turn_exit_temp_atk)
	if h.get("baton",{}).has(u.uid):
		var v=random_unit(d,i)
		d.grow(i,v,mini(h.baton[u.uid],u.last_power))
		rush(d,i,v)
	if h.get("death_draw",{}).has(u.uid):d.draw(i)
	for item in s.gear:
		var a=d.cards[item.id].get("rule",{}).get("on_ally_exit_dur_armor",[])
		if not a.is_empty():
			repair(d,i,item,a[0])
			d.shield(i,strongest(d,i),a[1])
	torch(d,e)
	if not d.token(u):d.traps(i,"ally_killed",{"fallen":u,"source":-1})

static func equipment(d,i,item,broken):
	var r=d.cards[item.id].get("rule",{})
	var f=d.field_rule(i)
	var s=d.sides[i]
	var e=1-i
	if r.has("equip_and_break_stasis_draw"):
		d.stasis(e,random_unit(d,e))
		d.Extra.draw_many(d,i,r.equip_and_break_stasis_draw)
	if broken:
		d.Extra.draw_many(d,i,f.get("on_gear_break_draw",0))
		if r.has("on_break_ping_discount"):
			ping(d,e,r.on_break_ping_discount[0])
			discount(s,hand_unit(d,i),r.on_break_ping_discount[1])
		return
	if f.has("on_equip_temp_atk"):d.boost(i,random_unit(d,i),f.on_equip_temp_atk)
	s.armor+=r.get("on_equip_armor",0)
	if r.has("on_equip_all_armor"):
		for u in s.units:d.shield(i,u,r.on_equip_all_armor)
	if r.has("on_equip_sweep_or_atk"):
		if d.trap_count(e)>0:
			d.discard_trap(e)
			d.Extra.reveal(d.sides[e])
		else:item.bonus=r.on_equip_sweep_or_atk
	extra_attack(d,i)

static func extra_attack(d,i):
	var s=d.sides[i]
	var h=s.history.round
	for item in s.gear:
		var r=d.cards[item.id].get("rule",{})
		if h.get("deployed",0)>=r.get("big_deploy_extra_atk",999) and once(h,"extra_deploy"):s.attacks+=1

static func weapon_power(d,i,item):
	var r=d.cards[item.id].get("rule",{})
	if r.is_empty():return 0
	var s=d.sides[i]
	var h=s.history.round
	var n=item.get("bonus",0)+item.get("charge",0)
	if not s.field.is_empty():n+=r.get("with_field_atk",0)
	if r.has("few_atk") and s.units.size()<=r.few_atk[0]:n+=r.few_atk[1]
	if r.has("per_trap_atk"):n+=d.trap_count(i)*r.per_trap_atk
	if r.has("per_2_units_atk"):n+=mini(r.per_2_units_atk,s.units.size()/2)
	if r.has("per_2_armor_atk"):n+=mini(r.per_2_armor_atk,s.armor/2)
	if r.has("per_type_atk"):n+=mini(r.per_type_atk,count_types(h))
	if r.has("per_tribe_atk"):n+=mini(r.per_tribe_atk[1],tribe(d,i,r.per_tribe_atk[0]).size())
	if h.plays>=2:n+=r.get("two_plays_atk",0)
	if h.get("lost",false) or not h.attacked.is_empty():n+=r.get("round_fight_atk",0)
	if r.has("enemy_drawn_atk") and d.sides[1-i].history.round.get("draws",0)>=r.enemy_drawn_atk[0]:n+=r.enemy_drawn_atk[1]
	if r.has("atk_half_max_shield"):n+=mini(r.atk_half_max_shield,max_shield(d,i)/2)
	for a in r.get("low_hp_tiers",[]):
		if s.hp<=a[0]:n+=a[1]
	return n

static func max_shield(d,i):
	var n=0
	for u in living(d,i):n=maxi(n,u.armor)
	return n

static func before(d,i,v,ctx):
	var s=d.sides[i]
	for item in s.gear:
		var r=d.cards[item.id].get("rule",{})
		item.erase("charge")
		if r.has("atk_self_loss"):self_loss(d,i,r.atk_self_loss)
		if ctx.target==0:continue
		if r.has("silence_before_atk"):
			if v.silenced:ctx.power+=r.vs_silenced_bonus
			else:d.silence(1-i,v)
		if r.has("hand_arts_bonus") and s.hand.any(func(id):return art(d.cards[id])):ctx.power+=r.hand_arts_bonus
		if r.has("vs_big_or_stasis") and (ctx.frozen or d.cards[v.id].cost>=5):ctx.power+=r.vs_big_or_stasis
		if r.has("execute_stealth_or_hp") and (v.hidden or v.hp<=r.execute_stealth_or_hp):ctx.execute=true

static func free_hit(d,i,r,ctx):
	if ctx.cancel:return false
	if ctx.frozen and (r.has("vs_stasis_free_dur") or d.field_rule(i).has("vs_stasis_free_dur")):return true
	if r.has("few_kill_free") and ctx.kill and d.sides[i].units.size()<=r.few_kill_free:return true
	return r.has("any_stasis_free_dur") and ctx.any_frozen and once(d.sides[i].history.round,"free_stasis")

static func unit_attack(d,i,u,ranged,killed):
	var s=d.sides[i]
	var f=d.field_rule(i)
	var h=s.history.round
	if ranged and killed and f.has("ranged_kill_ping"):ping(d,1-i,f.ranged_kill_ping,true)
	for item in s.gear:
		var r=d.cards[item.id].get("rule",{})
		if ranged and r.has("ranged_reload"):
			var a=r.ranged_reload
			item.shots=item.get("shots",0)+1
			if item.shots>=a[0]:
				item.shots=0
				repair(d,i,item,a[1])
				ping(d,1-i,a[2])
		if r.has("faction_atk_armor"):
			var a=r.faction_atk_armor
			if d.cards[u.id].get("faction")==a[0] and once(h,"knights",a[2]):d.shield(i,u,a[1])
	if u.hp<=0 or d.unit(i,u.uid)==null:return
	if f.has("on_survive_atk_grow_heal"):
		d.grow(i,u,f.on_survive_atk_grow_heal[0])
		d.heal(i,u.uid,f.on_survive_atk_grow_heal[1])
	if h.get("undying",{}).has(u.uid):d.heal(i,u.uid,h.undying[u.uid])

static func hit(d,i,v,ctx,r):
	var e=1-i
	var s=d.sides[i]
	if r.has("on_hit_stasis"):
		d.stasis(e,v)
		if s.units.any(func(u):return u.hidden):d.damage(e,v.uid,r.stealth_bonus_dmg)
	if r.has("cleave_dmg_stasis") or r.has("on_hit_dual_burn"):
		var other=pick(d,living(d,e).filter(func(u):return u.uid!=v.uid))
		if r.has("cleave_dmg_stasis") and other!=null:
			d.damage(e,other.uid,r.cleave_dmg_stasis[0])
			d.stasis(e,other)
		if r.has("on_hit_dual_burn"):
			d.mark_burn(e,v.uid,r.on_hit_dual_burn)
			if other!=null:d.mark_burn(e,other.uid,r.on_hit_dual_burn)
	if r.has("stasis_or_shatter"):
		if ctx.frozen:
			d.damage(e,v.uid,r.stasis_or_shatter[0])
			d.heal(i,0,r.stasis_or_shatter[1])
		else:d.stasis(e,v)
	if r.has("on_hit_debuff_burn"):
		debuff(d,e,v,r.on_hit_debuff_burn[0])
		d.mark_burn(e,v.uid,r.on_hit_debuff_burn[1])
	if r.has("on_hit_burn_or_detonate"):
		if v.burn>0:d.damage(e,v.uid,v.burn)
		d.mark_burn(e,v.uid,r.on_hit_burn_or_detonate)

static func after(d,i,ctx,r):
	var s=d.sides[i]
	var h=s.history.round
	var e=1-i
	if ctx.kill:
		if r.has("dual_trample") and s.gear.size()==d.GEAR:d.damage(e,0,mini(r.dual_trample,ctx.overkill),r)
		if r.has("kill_buff_ranged"):
			var u=pick(d,living(d,i).filter(func(x):return d.has_trait(x,"ranged")))
			d.boost(i,u,r.kill_buff_ranged[0])
			d.shield(i,u,r.kill_buff_ranged[1])
		if r.has("on_kill_heal_leader"):d.heal(i,0,r.on_kill_heal_leader)
		if r.has("on_kill_spread_burn"):
			var u=random_unit(d,e)
			if u!=null:d.mark_burn(e,u.uid,r.on_kill_spread_burn)
		if r.has("kill_strip_trap"):d.discard_trap(e)
		if r.has("on_kill_buff_ally"):d.grow(i,random_unit(d,i),r.on_kill_buff_ally)
	if r.has("on_atk_summon"):d.summon(i,r.on_atk_summon)
	if r.has("on_atk_buff_weakest"):
		var a=r.on_atk_buff_weakest
		for u in ranked(d,i,true).slice(0,a[0]):d.grow(i,u,a[1],a[2])
	if r.has("on_atk_hand_scale"):
		if s.hand.size()<r.on_atk_hand_scale:d.draw(i)
		else:discount(s,hand_unit(d,i))
	if r.has("on_atk_token_pings"):
		for n in mini(r.on_atk_token_pings,living(d,i).filter(d.token).size()):ping(d,e,1)
	if r.has("on_atk_tribe_heal"):
		for u in tribe(d,i,r.on_atk_tribe_heal[0]):d.heal(i,u.uid,r.on_atk_tribe_heal[1])
	if r.has("on_atk_if_exit_reserve") and h.get("lost",false):s.hand.append("reserve")
	if r.has("on_atk_mill_draw"):
		d.draw(e)
		if d.deck_size(i)<=r.on_atk_mill_draw:d.mill(e,1)
		else:d.draw(i)
	if r.has("on_atk_siesta_heal") and h.get("support",false):d.heal(i,0,r.on_atk_siesta_heal)
	for a in r.get("low_hp_tiers",[]):
		if s.hp<=a[0]:d.heal(i,0,a[2])
	if r.has("on_atk_share_armor") and s.units.any(func(u):return u.armor>0):
		d.shield(i,pick(d,living(d,i).filter(func(u):return u.armor==0)),r.on_atk_share_armor)
	if r.has("on_atk_reserve_or_draw"):
		if s.cap>=d.MAX_COST:d.draw(i)
		else:s.hand.append("reserve")
	if r.has("used_reserve_aoe_reveal") and h.get("reserves",0)>0:
		d.Extra.reveal(d.sides[e])
		d.Extra.area(d,e,r.used_reserve_aoe_reveal)
	if r.has("on_atk_heal_or_armor"):heal_or_shield(d,i,r.on_atk_heal_or_armor)
