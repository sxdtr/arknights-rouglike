extends "res://scripts/crossline/duel.gd"
## A projection of the public table, never a clone of the running match. Unknown
## draws count as resources but do not generate playable cards until revealed.
const WON=100000.0
const MAX_BRANCH=14
# Enter effects resolve in the simulation. Only the future value of repeatable
# and death effects belongs here. Silencing removes that premium.
const ENGINE={
	"kaltsit":2.1,"pub_medic":1.65,"chongyue":1.7,"shu":2.3,"yu":.6,
	"bellone":1.0,"suzuran":2.0,"haruka":2.4,"mizuki":3.0,"hellagur":2.0,
	"viy":.8,"rosa":.65,"thorns":2.4,"mlynar":2.2,"blemishine":1.5,
	"tequila":.6,"gnosis":1.0,"typhon":1.0,"ascalon":1.8,"skadi":1.5,
	"saria":2.6,"ceylon":2.0,"reed":3.2,"swire":1.1,"pub_scout":.45,
	"savage":1.4,"indra":1.4
}
const TRAP_VALUE={"skill_rain":3.85,"skill_thorns":3.45,"skill_shadow":2.35,
	"skill_vendetta":4.0,"skill_curfew":3.2,"skill_warning":2.7}
var us=0
var deep=false
var frontier=[]
var following=[]
var finalists=[]
var initial_moves=[]
var plies=0
var width=0
var limit=MAX_BRANCH
var recommendation={}
var best_reply=-INF
var fallback=PASS

func _init(collection):
	super(collection)

func begin(view,anticipate):
	us=view.side
	turn=us
	first=view.first
	rng.seed=479
	opening=false
	next_uid=view.next_uid
	sides=[]
	for player in view.seats:
		var s=player.duplicate(true)
		s.units=s.units.values()
		s.hand=s.get("hand",[])
		s.traps=s.get("traps",[])
		s.unseen=s.hand_count-s.hand.size()
		s.deck=[]
		s.unknown_traps=s.trap_count-s.traps.size()
		sides.append(s)

	deep=anticipate
	# A resource card is a setup step, not the follow-up it pays for.
	# Look through one supply whenever it is present (including generated ones).
	plies=(4 if deep else 2)+int("reserve" in sides[us].hand)
	width=4 if deep else 3
	var crowd=sides[0].units.size()+sides[1].units.size()
	if crowd>=16:limit=8
	if crowd>=30:
		limit=5
		width=2
	initial_moves=view.moves
	frontier=[{"board":sides,"next":next_uid,"random":rng.state,"first":PASS,"score":value()}]
	finalists=frontier.duplicate()
	return self

func log_event(_side,_text,_uid=NONE,_value=0,_details={}):
	pass

func discard_trap(side):
	if sides[side].unknown_traps>0:
		sides[side].unknown_traps-=1
		trap_removed(side)
	else:super.discard_trap(side)

func trap_count(side):
	return sides[side].unknown_traps+sides[side].traps.size()

func deck_size(side):
	return sides[side].deck_count

func tutor(side,_predicate,reduction=0,_temp=false,set_hidden=false,_top=0):
	var s=sides[side]
	if s.deck_count<=0:return false
	s.deck_count-=1
	if set_hidden:
		s.unknown_traps+=1
		R.deck_loss(self,side,1)
	else:
		s.unseen+=.7+reduction*.2
		drawn(side)
	return true

func mill(side,count):
	R.deck_loss(self,side,mini(count,deck_size(side)))
	sides[side].deck_count=maxi(0,sides[side].deck_count-count)

func draw_category(side,_category):
	# Estimate the conditional tutor without inspecting which cards remain.
	if sides[side].deck_count>0:
		sides[side].deck_count-=1
		sides[side].unseen+=.65
		drawn(side)

func draw(side):
	var s=sides[side]
	if s.deck_count>0:
		s.deck_count-=1
		s.unseen+=1
		drawn(side)
	else:
		super.draw(side)

func restore(node):
	sides=node.board.duplicate(true)
	next_uid=node.next
	rng.state=node.random
	turn=us
	winner=NONE

func worth(side):
	var s=sides[side]
	var life=s.hp+s.armor
	var v=life*1.25-maxf(0,9-life)*1.25-s.burn*1.45
	v+=(s.hand.size()+s.unseen)*1.7+s.unknown_traps*2.7
	# Temporary supply is worth less than an ordinary card. Banking it
	# should not outweigh opening a stronger play on the current turn.
	v-=s.hand.count("reserve")*1.2
	if s.deck_count==0:v-=s.fatigue*1.6
	if s.history.locked and s.cap<MAX_COST:v-=1.15
	# A ready Chen follow-up is a real threat even if the skill itself
	# dealt no damage. Count only unused strikes on the opponent's reply.
	if side==turn and side!=us and s.buff>0:v+=s.attacks*s.buff*.95
	for u in s.units:
		var power=attack_power(side,u.uid)
		var health=u.hp+u.armor
		var material=1.55+power*1.33+minf(health,6)*.79+maxf(health-6,0)*.34
		if not u.silenced:
			if has_trait(u,"block"):material+=1.15 if life>10 else 2.7
			if has_trait(u,"ranged"):material+=1.6
			material+=counter_power(side,u.uid)*.75+ENGINE.get(u.id,.0)
			var rule=cards[u.id].get("rule",{})
			if rule.has("end_turn"):material+=1.85
			if rule.has("on_exit"):material+=1.0
			if rule.has("on_attack") or rule.has("on_kill") or rule.has("on_hurt"):material+=1.3
			if rule.has("bonus_vs_block") or rule.has("bonus_vs_low") or rule.has("burn"):material+=.7
			if u.hidden:material+=.95
		if u.stun or u.stopped:material-=power*.68
		# Temporary attack has little remaining value once used.
		if u.attacks<=0:material-=s.history.round.temp.get(u.uid,0)*1.25
		if u.burn>0:material-=minf(material*.74,u.burn*1.12+(power if u.burn>=health else 0))
		v+=maxf(.25,material)
	for item in s.gear:
		var attack=cards[item.id].attack+R.weapon_power(self,side,item)
		var passive=cards[item.id].get("rule",{})
		if not passive.is_empty():
			v+=minf(3,item.left)*.58+passive.get("counter",0)*.5
			if passive.has("ranged_reload"):v+=s.units.filter(func(u):return has_trait(u,"ranged")).size()*.6
			if passive.has("on_arts_ping_discount") or passive.has("arts_dmg_bonus"):v+=s.hand.filter(func(id):return R.art(cards[id])).size()*.65
			if passive.has("atk_self_loss"):v-=2 if life<10 else .65
			if passive.has("kill_strip_trap"):v+=sides[1-side].unknown_traps*.5
		if item.id=="gear_lance" and s.gear.size()==GEAR:attack+=2
		v+=attack*(.8+.54*item.left)
		match item.id:
			"gear_ring","gear_mask":v+=.8
			"gear_chixiao":v+=2.6
			"gear_tactical_shield":v+=.75 if s.armor>0 else 0.0
			"gear_drill":v+=1.5
	for trap in s.traps:
		var rule=cards[trap].get("rule",{})
		if rule.is_empty():v+=TRAP_VALUE[trap]
		else:
			var weight=2.8+rule.get("value",0)*.35
			if rule.trigger in ["attack","attack_or_arts","deploy_or_attack"] and sides[1-side].units.size()>0:weight+=.75
			if rule.op=="revive_fallen_aoe":weight+=2 if not s.units.is_empty() else .5
			if rule.op=="counter_trap_or_draw":weight+=sides[1-side].unseen*.22
			if rule.op=="force_draw_tax":weight+=2 if sides[1-side].deck_count<=2 else -.5
			if rule.op=="cancel_lethal_heal":weight+=2.0 if life<9 else -1.0
			v+=weight
	v-=s.history.get("debt",0)*.8
	if side==turn and side==us:
		v+=s.attacks*s.buff*.88
		for u in s.units:
			if u.attacks>0 and not u.stopped:v+=minf(5,attack_power(side,u.uid))*u.attacks*.17
	if s.history.get("frozen",false):v-=1.5
	if not s.field.is_empty():
		var weight=1.0
		match s.field.id:
			"field_tower":weight=1.65
			"field_spire":weight=1.85 if not protected_leader(1-side) else .75
			"field_core":weight=1.0 if not protected_leader(1-side) else .4
			"field_city":weight=.8
			"field_underground":weight=.7*minf(4,s.units.size())
			"field_ring":weight=1.15 if s.hp<MAX_HP else .2
			"field_arena":weight=.55
			"field_volsinii":weight=.3+s.traps.size()*.95
			"field_sands":weight=1.4
			"field_obsidian":weight=1.1 if s.hp<MAX_HP and s.hand.size()>1 else .55
		var r=field_rule(side)
		if r.has("charge_on_arts"):v+=mini(r.max_burst,s.field.get("charge",0)*r.charge_on_arts)*.95
		if r.has("both_unit_atk") or r.has("both_end_aoe"):weight=0
		if r.has("first_skill_or_arts_draw"):weight+=1.1
		if r.has("bonus_summon_once") or r.has("on_any_summon_armor"):weight+=.65
		if r.has("end_shield_ping") and s.armor>0:weight+=.5
		if r.has("arts_buff_caster"):weight+=s.hand.filter(func(id):return R.art(cards[id])).size()*.25
		if r.has("end_summon_or_buff") or r.has("end_summon"):weight=2.45
		if r.has("enemy_exit_aoe"):weight=1.1+sides[1-side].units.size()*.4
		if r.has("dual_gear_atk") and s.gear.size()==GEAR:weight=2.0
		if r.has("start_few_buff") and s.units.size() in [1,2]:weight=1.9
		v+=weight*s.field.left
	return v

func value():
	if winner!=NONE:
		if winner==BOTH:return 0.0
		return WON if winner==us else -WON
	return worth(us)-worth(1-us)

# When there are many targets, shortlist different plays, weapons and attackers
# before trying additional targets for the same action. Never truncate the real
# game's legal list, which also drives the player's target highlights.
func options(legal):
	var chosen=[]
	var firsts={}
	var extra=[]
	var diverse=legal.size()>limit+1
	var copies={}
	for m in legal:
		if m.type=="end":continue
		var tag=m.type
		if tag=="play":
			var id=sides[turn].hand[m.index]
			if copies.has(id) and copies[id]!=m.index:continue
			copies[id]=m.index
			tag=id
		elif tag=="attack":tag=m.source
		if not diverse:
			chosen.append(m)
		elif firsts.has(tag):
			if extra.size()<limit:extra.append(m)
		else:firsts[tag]=m
	if not diverse:return chosen
	var plays=[]
	var attacks=[]
	for m in firsts.values():
		if m.type=="skill":chosen.append(m)
		elif m.type=="play":plays.append(m)
		else:attacks.append(m)
	for i in maxi(plays.size(),attacks.size()):
		if i<attacks.size():chosen.append(attacks[i])
		if i<plays.size():chosen.append(plays[i])
		if chosen.size()>=limit:break
	chosen.append_array(extra)
	if chosen.size()>limit:chosen.resize(limit)
	return chosen

# Sorted insertion for the small, bounded set of lines advanced to the next ply.
static func retain(lines,node,limit):
	var pos=0
	while pos<lines.size() and lines[pos].score>=node.score:pos+=1
	if pos>=limit:return
	lines.insert(pos,node)
	if lines.size()>limit:lines.pop_back()

# Each call finishes whole branches. The budget only decides where to yield.
# Both a multi-frame game and a one-shot simulation evaluate the same lines.
func advance(budget_us=0):
	var start=Time.get_ticks_usec()
	while recommendation.is_empty():
		if plies>0:expand()
		elif not deep:recommendation=finalists[0].first
		else:
			var line=finalists.pop_front()
			var rating=reply(line)
			if rating>best_reply:
				best_reply=rating
				fallback=line.first
			if finalists.is_empty():recommendation=fallback
		if budget_us>0 and Time.get_ticks_usec()-start>=budget_us:break
	return recommendation

func expand():
	var root=frontier.pop_front()
	var supply_line=null
	sides=root.board
	turn=us
	winner=NONE
	var legal=initial_moves if not initial_moves.is_empty() else moves()
	initial_moves=[]
	for action in options(legal):
		restore(root)
		_resolve(action)
		var chosen=action if root.first.type=="end" else root.first
		if winner==us:
			recommendation=chosen
			return
		if winner!=NONE:continue
		var line={"board":sides,"next":next_uid,"random":rng.state,"first":chosen,"score":value()}
		retain(finalists,line,width+1)
		retain(following,line,width)
		if root.first.type=="end" and action.type=="play" and (root.board[us].hand[action.index]=="reserve" or cards[root.board[us].hand[action.index]].get("rule",{}).has("gain")):
			supply_line=line
	# A temporary mana gain has no value on its own. Score its follow-ups
	# even when immediate plays filled the beam before it could be used.
	if supply_line!=null and supply_line not in following:following.append(supply_line)
	if frontier.is_empty():
		plies=plies-1 if not following.is_empty() else 0
		frontier=following
		following=[]

# Check likely replies from deployed units, gear and a ready leader skill.
# Only the public board and explicitly returned cards can be used by the foe.
func reply(line):
	restore(line)
	_resolve(PASS)
	if winner!=NONE:return value()
	var base=value()
	for step in 2:
		var board=sides
		var uid=next_uid
		var worst=value()
		var response=null
		var response_uid=uid
		var before=rng.state
		var after=before
		for action in options(moves()):
			sides=board.duplicate(true)
			next_uid=uid
			rng.state=before
			winner=NONE
			_resolve(action)
			var rating=value()
			if rating<=-WON:return -WON+base
			if rating<worst:
				worst=rating
				response=sides
				response_uid=next_uid
				after=rng.state
		if response==null:
			sides=board
			winner=NONE
			break
		sides=response
		next_uid=response_uid
		rng.state=after
		winner=NONE
	return base*.4+value()*.6
