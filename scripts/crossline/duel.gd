extends RefCounted
## All rules, draws and the coin flip are independent of the frame rate and UI.
## Seat 0 is the player. Target 0 is the opposing leader. Positive IDs are
## unique across both rows (including friendly targets). -1 means no target.
const Samples=preload("res://scripts/crossline/sample_cards.gd")
const Book=preload("res://scripts/crossline/decks.gd")
const Effects=preload("res://scripts/crossline/effects.gd")
const Extra=preload("res://scripts/crossline/expansion.gd")
const R=preload("res://scripts/crossline/faction_rules.gd")
const Skills=preload("res://scripts/crossline/leader_skills.gd")
var art_source=-1
const MAX_HP=30
const MAX_COST=10
const HAND=5
const GEAR=2
const TRAPS=3
const BOTH=2
const NONE=-1
const PASS={"type":"end"}
var rng=RandomNumberGenerator.new()
var cards={}
var sides=[]
var turn=0
var first=0
var winner=NONE
var next_uid=1
var events=[]
var opening=true
var swapped=[false,false]

func _init(collection=null):
	if collection!=null:
		cards=collection
		return
	cards=Samples.build()
	cards.merge(Samples.GENERATED)

func start(leaders,decks,match_seed):
	var book=Book.new()
	if leaders.size()!=2 or decks.size()!=2:return false
	for i in 2:
		if leaders[i] not in Book.LEADERS or decks[i].size()!=Book.LIMIT or not book.valid_cards(decks[i]):return false
	rng.seed=match_seed
	first=rng.randi_range(0,1)
	turn=first
	opening=true
	winner=NONE
	next_uid=1
	events.clear()
	swapped=[false,false]
	sides=[]
	for i in 2:
		var deck=decks[i].duplicate()
		shuffle(deck)
		sides.append({"leader":leaders[i],"hp":MAX_HP,"armor":0,"buff":0,"attacks":1,"cd":0,
			"turns":0,"mana":3,"cap":3,"fatigue":0,"hand":[],"deck":deck,
			"units":[],"gear":[],"field":{},"traps":[],"burn":0,"counter":0,
			"history":new_history()})
		for n in HAND:draw(i)
	return true

func shuffle(list):
	for i in range(list.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=list[j]
		list[j]=list[i]
		list[i]=tmp

# Replacement cards come from the remaining deck before returning the discards.
func mulligan(side,indices):
	if not opening or side not in [0,1] or swapped[side]:return false
	var s=sides[side]
	var seen=[]
	for i in indices:
		if not (i is int) or i<0 or i>=HAND or i in seen:return false
		seen.append(i)
	var discards=[]
	for i in indices:
		discards.append(s.hand[i])
		s.hand[i]=s.deck.pop_back()
	if not discards.is_empty():
		s.deck.append_array(discards)
		shuffle(s.deck)
	swapped[side]=true
	if swapped[0] and swapped[1]:
		opening=false
		begin_turn()
	return true

func log_event(side,text,uid=NONE,value=0,details={}):
	var entry={"side":side,"text":text,"uid":uid,"value":value}
	if not details.is_empty():entry.merge(details)
	events.append(entry)

# Public game bookkeeping is separate from unit keywords. Nothing here stores
# cards in a hand, hidden traps or the order of the draw pile.
static func new_history():
	return {"fallen":[],"growth":{},"auras":{},"locked":false,"round":new_round()}

static func new_round():
	return {"plays":0,"types":0,"extra":false,"rush":false,"temp":{},"fresh":[],"attacked":[]}

func draw(side):
	var s=sides[side]
	if not s.deck.is_empty():
		s.hand.append(s.deck.pop_back())
		drawn(side)
		return
	s.fatigue+=1
	s.hp=maxi(0,s.hp-s.fatigue)
	log_event(side,"疲劳 −%d"%s.fatigue,0,-s.fatigue)

func deck_size(side):
	return sides[side].deck.size()

func trap_count(side):
	return sides[side].traps.size()

func tutor(side,predicate,reduction=0,temp=false,set_hidden=false,top=0):
	var s=sides[side]
	var index=-1
	var start=maxi(0,s.deck.size()-top) if top>0 else 0
	for j in range(s.deck.size()-1,start-1,-1):
		if not predicate.call(s.deck[j]):continue
		if index<0 or cards[s.deck[j]].cost>cards[s.deck[index]].cost:index=j
		if top==0:break
	if index<0:return false
	var id=s.deck.pop_at(index)
	if set_hidden:
		s.traps.append(id)
		R.deck_loss(self,side,1)
	else:
		s.hand.append(id)
		if reduction>0:R.discount(s,s.hand.size()-1,reduction,temp)
		drawn(side)
	return true

func mill(side,count):
	var deck=sides[side].deck
	R.deck_loss(self,side,mini(count,deck.size()))
	for i in mini(count,deck.size()):deck.pop_back()

func draw_gear(side):
	draw_category(side,1)

func draw_category(side,category):
	var s=sides[side]
	for i in range(s.deck.size()-1,-1,-1):
		if cards[s.deck[i]].category==category:
			s.hand.append(s.deck.pop_at(i))
			drawn(side)
			return

func drawn(side):
	if opening:return
	var other=sides[1-side]
	var temp=other.history.round.temp
	for u in other.units:
		if active(u,"tequila"):temp[u.uid]=mini(4,temp.get(u.uid,0)+2)

	var round_state=sides[side].history.round
	round_state.draws=round_state.get("draws",0)+1
	R.deck_loss(self,side,1)
	var r=field_rule(1-side)
	if round_state.draws>1 and r.has("on_enemy_extra_draw_atk"):
		var a=r.on_enemy_extra_draw_atk
		if R.once(other.history.round,"extra_draw",a[1]):grow(1-side,Effects.random_unit(self,other),a[0])
	traps(1-side,"enemy_draw",{"count":round_state.draws})

func field_rule(side):
	var id=field(side)
	return cards[id].get("rule",{}) if id!="" else {}

func durability(side,id):
	return cards[id].durability+field_rule(side).get("gear_durability_bonus",0)

func clear_field(side,expired=false):
	var s=sides[side]
	if s.field.is_empty():return
	var r=field_rule(side)
	if expired and r.has("charge_on_arts"):
		damage(1-side,0,mini(r.max_burst,s.field.get("charge",0)*r.charge_on_arts),r)
	s.cap-=s.field.get("bonus",0)
	s.history.round.erase("guard")
	s.field={}
	if r.has("gear_durability_bonus"):
		for item in s.gear:item.left=mini(item.left,cards[item.id].durability)
	sync_auras()

func cost(side,c,index=-1):
	return R.cost(self,side,c,index)

func hand_card(side,id,index=-1):
	var c=cards[id]
	var pay=cost(side,c,index)
	if c.cost==pay:return c
	var display=c.duplicate()
	display.cost=pay
	return display

func shield(side,u,value):
	if u!=null and u.hp>0 and value>0:u.armor+=value+field_rule(side).get("armor_bonus",0)

static func token(u):
	return u.id in Samples.GENERATED or u.get("mirror",false)

func field(side):
	return sides[side].field.get("id","")

func unit(side,uid):
	if uid==0:return sides[side]
	for u in sides[side].units:
		if u.uid==uid:return u
	return null

static func active(u,id):
	return u.id==id and u.hp>0 and not u.silenced

func has_trait(u,keyword):
	if u.silenced:return false
	if keyword in cards[u.id].traits:return true
	if keyword=="block":
		if u.get("block",false):return true
		for i in 2:
			if sides[i].units.size()==1 and sides[i].units[0].uid==u.uid:return R.gear(self,i,"solo_unit_guard_armor")
	return false

func max_health(side,u):
	var h=sides[side].history
	return cards[u.id].health+h.growth.get(u.uid,0)+h.auras.get(u.uid,0)

func grow(side,u,attack,health=0,permanent_bonus=true):
	if u==null or u.hp<=0:return
	u.buff+=attack
	var a=field_rule(side).get("on_perm_atk_bonus",[])
	if permanent_bonus and attack>0 and not a.is_empty() and R.once(sides[side].history.round,"growth_bonus",a[2]):
		health+=a[0]
		shield(side,u,a[1])
	if health!=0:
		var gains=sides[side].history.growth
		gains[u.uid]=gains.get(u.uid,0)+health
		u.hp+=health

func boost(side,u,value):
	if u==null or u.hp<=0:return
	var temp=sides[side].history.round.temp
	temp[u.uid]=temp.get(u.uid,0)+value

# Reconcile only the delta when an aura starts or stops. Repeated queries
# (including UI repaints and forecasts) never grant health a second time.
func sync_auras():
	for side in 2:
		var s=sides[side]
		var r=field_rule(side)
		var arena=r.has("solo_unit_buff") and s.units.size()==1
		for u in s.units:
			if u.hp<=0:continue
			var bonus=r.solo_unit_buff[1] if arena else r.get("ally_hp_aura",0)
			if active(u,"skadi"):
				for team in sides:
					for other in team.units:
						if other.uid!=u.uid and other.hp>0 and cards[other.id].get("faction","")=="深海猎人":bonus+=2
			var old=s.history.auras.get(u.uid,0)
			if old==bonus:continue
			u.hp=maxi(1,u.hp+bonus-old)
			if bonus==0:s.history.auras.erase(u.uid)
			else:s.history.auras[u.uid]=bonus

func counter_power(side,uid):
	var u=unit(side,uid)
	if u==null:return 0
	if uid==0:
		# Keep inherent counter separate from the contribution of equipment.
		# Replacing a mask or replaying a public state must never add it twice.
		var points=u.counter
		for item in sides[side].gear:points+=cards[item.id].get("counter",cards[item.id].get("rule",{}).get("counter",0))
		return points
	if u.silenced:return 0
	var extra=field_rule(side).get("block_counter",0) if has_trait(u,"block") else 0
	return u.counter+extra+(field_rule(side).get("solo_unit_buff",[0,0,0])[2] if sides[side].units.size()==1 else 0)

func attack_power(side,uid):
	var s=sides[side]
	if uid==0:
		var power=s.buff+s.history.round.get("hurt_attack",0)+int(field(side)=="field_tower")*2
		for item in s.gear:
			power+=cards[item.id].attack+R.weapon_power(self,side,item)
			if item.id=="gear_lance" and s.gear.size()==GEAR:power+=2
		if s.gear.size()==GEAR:power+=field_rule(side).get("dual_gear_atk",0)
		for i in 2:power+=field_rule(i).get("both_leader_atk",0)
		return power
	var u=unit(side,uid)
	if u==null:return 0
	var total=cards[u.id].attack+u.buff+s.history.auras.get(uid,0)+s.history.round.temp.get(uid,0)
	if field(side)=="field_city":total+=1
	if active(u,"fartooth") and not s.gear.is_empty():total+=1
	if active(u,"jessica"):total+=floori(u.armor*.5)
	var r=field_rule(side)
	total+=r.get("both_unit_atk",0)+field_rule(1-side).get("both_unit_atk",0)
	total-=r.get("ally_hp_aura",0)
	if r.has("tribe_bonus") and R.tribe_active(self,u,r.tribe_bonus):total+=r.tribe_bonus[2]
	if u.armor>0:total+=r.get("shielded_unit_atk",0)
	if r.has("fast_atk") and (has_trait(u,"rush") or cards[u.id].detail=="先锋" or uid in s.history.round.get("fast",{}) or cards[u.id].cost<=r.get("cheap_rush",-1)):total+=r.fast_atk
	if u.hidden:total+=r.get("stealth_atk",0)
	if r.has("ranged_atk") and has_trait(u,"ranged"):total+=r.ranged_atk
	if r.has("low_hp_atk") and s.hp<=r.low_hp_atk[0]:total+=r.low_hp_atk[1]
	return maxi(0,total)

func can_attack(side,uid):
	if side!=turn or winner!=NONE or opening:return false
	var actor=unit(side,uid)
	if actor==null or actor.attacks<=0 or actor.hp<=0 or attack_power(side,uid)<=0:return false
	return not actor.history.get("stopped",false) if uid==0 else not actor.stopped

# A bypass belongs to one printed effect, not to all attacks by its owner.
# Hidden units and summons protect the leader even if they cannot be selected.
func protected_leader(side,effect={}):
	if effect.get("bypass",false):return false
	for u in sides[side].units:
		if u.hp>0:return true
	return false

func targets(side,blocking=false,effect={}):
	var result=[] if protected_leader(1-side,effect) else [0]
	var guards=[]
	var see_hidden=effect.has("execute_stealth_or_hp")
	for u in sides[1-side].units:
		if u.hp<=0 or (u.hidden and not see_hidden):continue
		result.append(u.uid)
		if has_trait(u,"block"):guards.append(u.uid)
	return guards if blocking and not guards.is_empty() else result

func bounce_targets(side,ceiling=3):
	var found=[]
	for u in sides[1-side].units:
		if u.hp>0 and not u.hidden and not token(u) and cards[u.id].cost<=ceiling:found.append(u.uid)
	return found

func play_targets(side,id):
	var c=cards[id]
	var mode=c.get("target","")
	if mode=="enemy":return targets(side,false,c)
	var choices=[]
	var s=sides[side]
	var t=sides[1-side]
	if id=="skill_ember" and s.history.fallen.is_empty():return []
	if mode=="bounce":
		choices=bounce_targets(side,c.ceiling)
		if choices.is_empty() and id=="angelina":mode="ally"
	if mode in ["unit","pair","purge","any_unit"]:
		for u in t.units:
			if u.hp>0 and (mode=="any_unit" or not u.hidden):choices.append(u.uid)
		if mode=="purge" and choices.is_empty() and (not t.gear.is_empty() or not t.field.is_empty()):return [NONE]
	elif mode in ["ally","shield"]:
		for u in s.units:
			if u.hp>0 and (mode!="shield" or u.armor>0):choices.append(u.uid)
	var op=c.get("rule",{}).get("op","")
	match op:
		"overheal_shield_or_strike":
			if s.hp<MAX_HP or s.units.any(func(u):return u.hp<max_health(side,u)) or choices.is_empty():return [NONE]
		"tutor_gear_or_rush_ally":
			if s.gear.is_empty():return [NONE]
		"buff_ranged_extra_atk":choices=choices.filter(func(uid):return has_trait(unit(side,uid),"ranged"))
		"few_super_buff":
			if s.units.size()>c.rule.max_units or s.units.is_empty():return []
		"blood_execute":
			if choices.is_empty():return [NONE]
		"civilight_comeback":
			if s.hp>c.rule.hp_cap:return []
		"recall_ally","bounce_any":
			var seat=side if mode=="ally" else 1-side
			choices=choices.filter(func(uid):return not token(unit(seat,uid)))
		"clone_unit":
			choices=choices.filter(func(uid):
				var u=unit(side,uid)
				return not token(u) and not cards[u.id].core)
		"buff_injured_ally":
			choices=choices.filter(func(uid):return unit(side,uid).hp<max_health(side,unit(side,uid)))
		"sac_buff_other":
			if choices.size()<2:return []
		"comeback_wave":
			if s.hp>c.rule.hp_cap:return []
	# An operator may be deployed onto an empty board. Single-target arts
	# cannot be paid without a valid target.
	if choices.is_empty() and (mode=="" or c.category==0):return [NONE]
	return choices

func target_side(side,uid):
	return side if uid>0 and unit(side,uid)!=null else 1-side

func moves():
	var result=[]
	if opening or winner!=NONE:return result
	var s=sides[turn]
	var defended=targets(turn,true)
	for i in s.hand.size():
		var id=s.hand[i]
		var c=cards[id]
		var pay=cost(turn,c,i)
		if pay>s.mana or (c.get("rule",{}).get("op")=="spend_all_mercenary" and pay==s.mana):continue
		if c.get("trap",false) and (s.traps.size()>=TRAPS or id in s.traps):continue
		if c.category==1 and s.gear.size()==GEAR:
			for slot in GEAR:result.append({"type":"play","index":i,"target":NONE,"replace":slot})
		else:
			var options=play_targets(turn,id)
			if c.get("rule",{}).get("second")=="unit":
				for ally in options:
					for foe in sides[1-turn].units:
						if foe.hp>0 and not foe.hidden:result.append({"type":"play","index":i,"target":ally,"second":foe.uid})
				continue
			var sacrifice=c.get("rule",{}).get("op","")=="sac_buff_other"
			for t in options:
				if not sacrifice:result.append({"type":"play","index":i,"target":t})
				if sacrifice or c.get("target","")=="pair":
					for second in options:
						if second!=t:result.append({"type":"play","index":i,"target":t,"second":second})
	var skill=Samples.HEROES[s.leader]
	if s.cd==0 and s.mana>=skill.cost:
		for t in Skills.targets(self,turn,skill):result.append({"type":"skill","target":t})
	var actors=[0]
	for u in s.units:actors.append(u.uid)
	for source in actors:
		if can_attack(turn,source):
			var victims=defended
			if source==0 and R.gear(self,turn,"execute_stealth_or_hp"):victims=targets(turn,true,{"execute_stealth_or_hp":true})
			for t in victims:result.append({"type":"attack","source":source,"target":t})
	result.append(PASS)
	return result

func act(side,move):
	if side!=turn or move not in moves():return false
	_resolve(move)
	return true

# Both live play and the CPU's private projection use this resolution order.
# Only moves from the legal list for this exact state may reach this method.
func _resolve(move):
	events.clear()
	match move.type:
		"play":play_card(move)
		"attack":strike(move.source,move.target)
		"skill":ability(move.target)
		"end":end_turn()
	settle()

func begin_turn():
	var s=sides[turn]
	s.turns+=1
	# Track natural growth separately so the temporary cap can expire at 10.
	s.cap-=s.field.get("bonus",0)
	if s.turns>1 and not s.history.locked:s.cap=mini(MAX_COST,s.cap+1)
	if s.field.has("bonus"):
		s.field.bonus=mini(MAX_COST-s.cap,field_rule(turn).cap_bonus)
		s.cap+=s.field.bonus
	s.history.locked=false
	s.cd=maxi(0,s.cd-1)
	s.attacks=1
	s.buff=0
	if not s.field.is_empty():
		s.field.left-=1
		if s.field.left==0:
			log_event(turn,cards[s.field.id].name+"到期")
			clear_field(turn,true)
	s.mana=maxi(0,s.cap-s.history.get("debt",0))
	s.history.erase("debt")
	s.history.stopped=s.history.get("frozen",false)
	s.history.erase("frozen")
	Extra.field_start(self,turn)
	R.start(self,turn)
	if sides[1-turn].hp<=0:
		settle()
		return
	for u in s.units:
		u.attacks=1
		u.stopped=u.stun
		u.stun=false
	log_event(turn,"第 %d 回合"%s.turns)
	draw(turn)
	if turn!=first and s.turns==1:s.hand.append("reserve")
	settle()

func end_turn():
	var s=sides[turn]
	Effects.end_phase(self,turn)
	Extra.field_end(self,turn)
	R.finish(self,turn)
	for u in s.units:
		if u.burn>0:
			damage(turn,u.uid,u.burn)
			u.burn-=1
		u.stopped=false
	if s.burn>0:
		# Protection only applies when a leader is first marked.
		damage(turn,0,s.burn,{"bypass":true})
		s.burn-=1
	settle()
	if winner!=NONE:return
	# A new mark applied at the very end first ticks on the next owner end.
	R.late(self,turn)
	for seat in sides:
		seat.history.round=new_round()
		seat.erase("temporary")
	s.buff=0
	s.mana=0
	turn=1-turn
	begin_turn()

func heal_weakest(side,amount=2,include_leader=true):
	var s=sides[side]
	var best=0 if include_leader else NONE
	var missing=MAX_HP-s.hp if include_leader else 0
	for u in s.units:
		if u.hp<=0:continue
		var lack=max_health(side,u)-u.hp
		if lack>missing:
			best=u.uid
			missing=lack
	if best!=NONE:heal(side,best,amount)

func heal(side,uid,value):
	var target=unit(side,uid)
	if target==null or target.hp<=0:return
	var ceiling=MAX_HP if uid==0 else max_health(side,target)
	var amount=mini(value,ceiling-target.hp)
	if amount>0:
		target.hp+=amount
		if uid!=0:
			var s=sides[side]
			for item in s.gear:
				var a=cards[item.id].get("rule",{}).get("on_ally_heal_armor",[])
				if not a.is_empty() and R.once(s.history.round,"radio",a[1]):s.armor+=a[0]
		log_event(side,"回复 +%d"%amount,uid,amount)

func silence(side,u):
	if u==null or u.hp<=0 or u.silenced:return
	var power=attack_power(side,u.uid)
	# The side's conditional field modifiers are not permanent body growth.
	if u.armor>0:power-=field_rule(side).get("shielded_unit_atk",0)
	if u.hidden:power-=field_rule(side).get("stealth_atk",0)
	if has_trait(u,"ranged"):power-=field_rule(side).get("ranged_atk",0)
	var r=field_rule(side)
	if has_trait(u,"rush") and cards[u.id].detail!="先锋" and u.uid not in sides[side].history.round.get("fast",{}) and cards[u.id].cost>r.get("cheap_rush",-1):
		power-=r.get("fast_atk",0)
	power=maxi(0,power)
	var life=u.hp
	u.silenced=true
	u.hidden=false
	u.counter=0
	u.armor=0
	u.stun=false
	u.stopped=false
	u.burn=0
	if u.uid in sides[side].history.round.fresh:u.attacks=0
	sync_auras()
	# Keep the printed body's current stats even when its own aura vanished.
	grow(side,u,power-attack_power(side,u.uid),life-u.hp,false)
	log_event(side,"沉默",u.uid)
	var n=field_rule(1-side).get("on_silence_dmg",0)
	if n>0:damage(side,u.uid,n,{"indirect":true})

func stasis(side,u):
	if u==null or u.hp<=0:return
	if side==turn and u.attacks>0:u.stopped=true
	else:u.stun=true
	log_event(side,"停滞",u.uid)
	var n=field_rule(1-side).get("first_stasis_leader_armor",0)
	if n>0 and R.once(sides[1-side].history.round,"stasis_shield"):sides[1-side].armor+=n

func mark_burn(side,uid,value,effect={}):
	if value<=0 or (uid==0 and protected_leader(side,effect)):return
	if uid>0 and field_rule(side).has("ally_immune_debuff"):return
	var target=unit(side,uid)
	if target==null or target.hp<=0:return
	target.burn=maxi(target.burn,value+field_rule(1-side).get("burn_bonus",0))
	log_event(side,"持续伤害 %d"%target.burn,uid)

# All directed damage, even from automatic triggers, goes through this gate.
# Fatigue is loss of life. Oath explicitly bypasses both protection and armor.
func damage(side,uid,value,effect={}):
	if uid==0 and protected_leader(side,effect):
		log_event(side,"主战受干员保护",0)
		return 0
	var target=unit(side,uid)
	if target==null or target.hp<=0 or value<=0:return 0
	if uid!=0 and (target.stun or target.stopped):
		value+=field_rule(1-side).get("stasis_vuln",0)
		for u in sides[1-side].units:
			if active(u,"gnosis"):value+=2
	if art_source==1-side and not effect.get("indirect",false):
		for item in sides[art_source].gear:value+=cards[item.id].get("rule",{}).get("arts_dmg_bonus",0)
	var h=sides[side].history.round
	if uid>0 and field_rule(side).has("enter_dmg_reduce") and h.get("guard",{}).erase(uid):
		value=maxi(0,value-field_rule(side).enter_dmg_reduce)
	var absorbed=0 if effect.get("true_loss",false) else mini(target.armor,value)
	target.armor-=absorbed
	var floor_hp=1 if effect.get("nonlethal",false) or uid in h.get("undying",{}) else 0
	var lost=mini(target.hp-floor_hp,value-absorbed)
	target.hp-=lost
	if lost>0:
		log_event(side,"受到 %d 点伤害"%lost,uid,-lost)
		if uid==0 and effect.get("true_loss",false):R.hurt(self,side)
		if uid!=0:
			for item in sides[side].gear:
				var cap=cards[item.id].get("rule",{}).get("on_ally_hurt_leader_atk",0)
				if cap and R.once(h,"saber",cap):h.hurt_attack=h.get("hurt_attack",0)+1
			grow(side,target,field_rule(side).get("on_ally_hurt_atk",0))
			Extra.trigger(self,side,target,"on_hurt")
			if active(target,"hellagur"):target.buff+=2
			for ally in sides[side].units:
				if ally.uid!=uid and active(ally,"viy"):boost(side,ally,1)
	elif absorbed>0:log_event(side,"护盾抵消 %d"%absorbed,uid,0,{"blocked":true})
	return lost

func remove_unit(side,u):
	var s=sides[side]
	s.units.erase(u)
	s.history.growth.erase(u.uid)
	s.history.auras.erase(u.uid)
	s.history.round.temp.erase(u.uid)

func bounce(side,u):
	if u==null or u.hp<=0 or token(u):return false
	remove_unit(side,u)
	sides[side].hand.append(u.id)
	for item in sides[1-side].gear:
		var r=cards[item.id].get("rule",{})
		if r.has("on_bounce_summon") and R.once(sides[1-side].history.round,"wolf"):summon(1-side,r.on_bounce_summon)
	sync_auras()
	log_event(side,cards[u.id].name+"返回手牌",u.uid,0,{"depart":"return","health":u.hp,"card_id":u.id,"hand_index":sides[side].hand.size()-1})
	return true

func settle():
	while resolve_fallen():pass
	if sides[0].hp<=0:winner=BOTH if sides[1].hp<=0 else 1
	elif sides[1].hp<=0:winner=0

func resolve_fallen():
	# Remove simultaneous casualties together. A dead listener must not buff
	# itself back to life. Resolve the queue in deployment order.
	var fallen=[]
	for side in 2:
		for u in sides[side].units.duplicate():
			if u.hp>0:continue
			if u.uid in sides[side].history.round.get("undying",{}):
				u.hp=1
				continue
			u.last_power=attack_power(side,u.uid)
			remove_unit(side,u)
			fallen.append([side,u])
	if not fallen.is_empty():
		sync_auras()
		fallen.sort_custom(func(a,b):return a[1].uid<b[1].uid)
		for pair in fallen:
			var side=pair[0]
			var u=pair[1]
			if not token(u):sides[side].history.fallen.append(u.id)
			log_event(side,cards[u.id].name+"退场",u.uid,0,{"depart":"defeat","card_id":u.id})
			Effects.on_exit(self,side,u)
			Extra.field_exit(self,side)
			R.fallen(self,side,u)
	return not fallen.is_empty()

func summon(side,id,life=-1,mirror=false):
	var c=cards[id]
	var ready=c.detail=="先锋" or "rush" in c.traits
	var u={"uid":next_uid,"id":id,"hp":c.health if life<0 else life,"armor":0,"buff":0,"attacks":int(ready),
		"hidden":"stealth" in c.traits,"stopped":false,"stun":false,
		"counter":c.get("counter",0),"silenced":false,"burn":0}
	var r=field_rule(side)
	if mirror:u.mirror=true
	if c.cost<=r.get("cheap_rush",-1):u.attacks=1
	if "ranged" in c.traits:shield(side,u,r.get("ranged_enter_armor",0))
	next_uid+=1
	sides[side].units.append(u)
	sides[side].history.round.fresh.append(u.uid)
	sync_auras()
	log_event(side,c.name+"登场",u.uid)
	R.enter(self,side,u)
	return u

# Snapshot in placement order. Consume a responding trap before its callback.
# A canceled attack or an absent target cannot consume a second trap.
func traps(side,event,context):
	var s=sides[side]
	for id in s.traps.duplicate():
		if id not in s.traps:continue
		var trigger=cards[id].trigger
		var matches=trigger==event or (trigger=="attack_or_arts" and (event=="attack" or context.get("active_art",false))) or (trigger=="deploy_or_attack" and event in ["deploy","attack"])
		if not matches or not Effects.responds(self,id,context,side):continue
		s.traps.erase(id)
		log_event(side,"触发陷阱 · "+cards[id].name,NONE,0,{"trap_id":id})
		Effects.respond(self,side,id,context)
		var r=field_rule(side)
		if r.has("trap_ping"):damage(1-side,0,r.trap_ping,r)
		if r.has("first_trap_draw") and R.once(s.history.round,"trap_draw"):draw(side)
		R.unmask(self,side,false)
		if event=="attack" and context.source>0:
			var attacker=unit(1-side,context.source)
			if attacker==null or attacker.hp<=0:context.cancel=true

func deploy(id,target=NONE,second=NONE,free=false):
	var s=sides[turn]
	var u=summon(turn,id)
	shield(turn,u,field_rule(turn).get("on_deploy_armor",0))
	if field_rule(1-turn).get("no_enemy_stealth",false):u.hidden=false
	if s.history.round.rush:
		u.attacks=1
		s.history.round.rush=false
	s.history.round.deployed=maxi(s.history.round.get("deployed",0),cards[id].cost)
	R.extra_attack(self,turn)
	if free:s.skip_mana=true
	R.mana(self,turn,cards[id].get("mana",0))
	Effects.enter(self,turn,u,target,second)
	s.erase("skip_mana")
	if field(turn)=="field_core":damage(1-turn,0,1,cards.field_core)
	traps(1-turn,"deploy",{"unit":u})
	return u

func discard_trap(side):
	var hidden=sides[side].traps
	if not hidden.is_empty():
		hidden.remove_at(rng.randi_range(0,hidden.size()-1))
		trap_removed(side)

func trap_removed(side):
	var r=field_rule(1-side)
	if r.has("on_trap_removed_atk"):grow(1-side,R.random_unit(self,1-side),r.on_trap_removed_atk)

func destroy_gear(side,slot):
	var s=sides[side]
	var item=s.gear.pop_at(slot)
	log_event(side,cards[item.id].name+"损毁")
	R.equipment(self,side,item,true)
	if item.id=="gear_drill":
		draw(side)
		s.hand.append("reserve")

func play_card(move):
	var s=sides[turn]
	var id=s.hand[move.index]
	var c=cards[id]
	s.mana-=cost(turn,c,move.index)
	R.pop(s,move.index)
	if c.cost>=4:s.history.round.big=true
	s.history.round.plays+=1
	s.history.round.types|=1<<c.category
	var r=field_rule(turn)
	if s.history.round.plays==2 and r.has("second_play_heal"):heal(turn,0,r.second_play_heal)
	var active_art=c.category==2 and not c.trap
	R.play(self,turn,id)
	var context={"category":c.category,"active_art":active_art,"draw_art":active_art and R.draws(id,c),"cancel":false}
	traps(1-turn,"play",context)
	if context.cancel:
		log_event(turn,"卡牌被反制")
		return
	if not c.get("trap",false):log_event(turn,"使用 "+c.name)
	match c.category:
		0:deploy(id,move.target,move.get("second",NONE))
		1:
			var equipment={"id":id,"left":durability(turn,id)}
			if move.has("replace"):s.gear[move.replace]=equipment
			else:s.gear.append(equipment)
			R.equipment(self,turn,equipment,false)
			if id=="gear_map":draw(turn)
			if id=="gear_tactical_shield":s.armor+=3
		2:
			if c.trap:
				s.traps.append(id)
				log_event(turn,"布置一张陷阱")
			else:
				art_source=turn
				Effects.cast(self,turn,id,move.target,move.get("second",NONE))
				art_source=-1
		3:
			clear_field(turn)
			s.field={"id":id,"left":c.duration}
			var incoming=field_rule(turn)
			if incoming.has("on_enter_summon"):summon(turn,incoming.on_enter_summon)
			if incoming.has("init_charge"):R.charge(self,turn,incoming.init_charge)
			if incoming.has("cap_bonus"):
				s.field.bonus=mini(MAX_COST-s.cap,incoming.cap_bonus)
				s.cap+=s.field.bonus
			if incoming.get("deploy_reveal",false):Extra.reveal(sides[1-turn])
			sync_auras()

func ability(target):
	var s=sides[turn]
	var skill=Samples.HEROES[s.leader]
	s.mana-=skill.cost
	s.cd=skill.cd
	log_event(turn,"主战技艺 · "+skill.name)
	match s.leader:
		"amiya":
			damage(1-turn,target,2,skill)
			if sides[1-turn].hp>0:draw(turn)
		"chen":
			s.buff+=3
			s.attacks+=1
		"kaltsit":summon(turn,"mon3tr")
		_:Skills.use(self,turn,skill.rule,target)
	R.use_skill(self,turn)

func strike(source,target):
	var side=turn
	var enemy=1-side
	var s=sides[side]
	var a=unit(side,source)
	var victim=unit(enemy,target)
	var power=attack_power(side,source)
	var ranged=source!=0 and has_trait(a,"ranged")
	# Snapshot both attacks before either unit is hurt or an aura is lost.
	var reply=0
	if source!=0 and not ranged:
		reply=counter_power(enemy,target)
		if target!=0:reply+=attack_power(enemy,target)
	if source!=0:
		if a.hidden:R.unmask(self,side,true)
		var armor=field_rule(side).get("first_unit_atk_armor",0)
		if armor and s.history.round.attacked.is_empty():shield(side,a,armor)
		s.history.round.attacked.append(source)
		a.hidden=false
		if target>0:
			if not a.silenced:
				var r=cards[a.id].get("rule",{})
				if has_trait(victim,"block"):power+=r.get("bonus_vs_block",0)
				if victim.hp<max_health(enemy,victim):power+=r.get("bonus_vs_low",0)
			if active(a,"rosa") and has_trait(victim,"block"):power+=2
			if active(a,"typhon") and (victim.stopped or victim.stun or cards[victim.id].cost>=5):power+=2
	var shielded=s.armor>0
	a.attacks-=1
	var context={"target":target,"source":source,"power":power,"cancel":false}
	traps(enemy,"attack",context)
	if not context.cancel:
		if context.target!=target:
			target=context.target
			victim=unit(enemy,target)
			if source!=0 and not ranged:reply=counter_power(enemy,target)+attack_power(enemy,target)
		context.frozen=target!=0 and R.frozen(victim)
		context.any_frozen=sides[enemy].units.any(R.frozen)
		if context.frozen:context.power+=field_rule(side).get("vs_stasis_bonus",0)
		if source==0:R.before(self,side,victim,context)
		context.overkill=maxi(0,context.power-victim.hp-victim.armor)
		if context.get("execute",false):victim.hp=0
		var ignite=target!=0 and active(victim,"yu")
		var burn=cards[a.id].get("burn",0) if source!=0 and not a.silenced else 0
		var lost=damage(enemy,target,context.power)
		if burn>0:mark_burn(enemy,target,burn)
		if reply>0:
			damage(side,source,reply)
			var counter_bonus=field_rule(enemy).get("on_counter_kill_grow",[])
			if target>0 and a.hp==0 and not counter_bonus.is_empty():grow(enemy,victim,counter_bonus[0],counter_bonus[1])
		if source==0 and target!=0:
			for item in s.gear:R.hit(self,side,victim,context,cards[item.id].get("rule",{}))
		context.kill=target!=0 and victim.hp==0
		if ignite:mark_burn(side,source,1)
		if source!=0 and target!=0 and victim.hp==0:
			Extra.trigger(self,side,a,"on_kill")
			traps(enemy,"ally_killed",{"source":source})
		if source!=0:R.unit_attack(self,side,a,ranged,context.kill)
		if source==0:
			mill(enemy,field_rule(side).get("leader_atk_mill",0))
			for item in s.gear:
				R.after(self,side,context,cards[item.id].get("rule",{}))
				if item.id=="gear_ring" and lost>0:heal(side,0,2)
				if item.id=="gear_chixiao" and target!=0 and victim.hp==0 and not s.history.round.extra:
					s.history.round.extra=true
					s.attacks+=1
		else:after_attack(side,a,context.kill)
	if source==0:
		for i in range(s.gear.size()-1,-1,-1):
			var item=s.gear[i]
			if R.free_hit(self,side,cards[item.id].get("rule",{}),context):continue
			if shielded and cards[item.id].get("shielded",false):continue
			item.left-=1
			if item.left<=0:destroy_gear(side,i)

func after_attack(side,a,killed):
	if a.hp<=0 or a.silenced or unit(side,a.uid)==null:return
	Extra.trigger(self,side,a,"on_attack")
	match a.id:
		"chongyue":grow(side,a,1)
		"bellone":
			if killed:a.hidden=true
		"hellagur":heal(side,a.uid,2)
		"blemishine":heal_weakest(side)

# Supply the CPU only the legal choices, its own hand and the visible table.
# Neither deck order nor an untriggered opposing trap/card ID belongs here.
func observation(side):
	var view={"turn":turn,"first":first,"next_uid":next_uid,"side":side,"moves":moves() if turn==side else [],"seats":[]}
	for i in 2:
		var s=sides[i]
		var public_state={"leader":s.leader,"hp":s.hp,"armor":s.armor,"atk":attack_power(i,0),"protected":protected_leader(i),
			"attacks":s.attacks,"buff":s.buff,"burn":s.burn,"counter":s.counter,"counter_total":counter_power(i,0),
			"history":s.history.duplicate(true),
			"mana":s.mana,"cap":s.cap,"cd":s.cd,"turns":s.turns,"fatigue":s.fatigue,
			"hand_count":s.hand.size(),"deck_count":s.deck.size(),"trap_count":s.traps.size(),
			"gear":s.gear.duplicate(true),"field":s.field.duplicate(),"units":{}}
		for u in s.units:
			var row=u.duplicate()
			row.atk=attack_power(i,u.uid)
			row.counter_total=counter_power(i,u.uid)
			public_state.units[u.uid]=row
		if side==i:
			public_state.hand=s.hand.duplicate()
			public_state.costs=[]
			for index in s.hand.size():public_state.costs.append(cost(i,cards[s.hand[index]],index))
			for key in ["temporary","discounts"]:
				if s.has(key):public_state[key]=s[key].duplicate()
			public_state.traps=s.traps.duplicate()
		view.seats.append(public_state)
	return view
