extends "res://tests/crossline_duel.gd"
## Crossline expansion regression. Fixtures contain only in-match public IDs.
## Resolve plays through Duel.act so illegal actions cannot touch the board.

func pass_turn(d):
	check(d.act(d.turn,Duel.PASS),"turn can end")

func counters():
	var d=table()
	var guard=d.summon(1,"penance")
	var ally=d.summon(0,"hoshiguma")
	ally.attacks=1
	check(attack(d,ally.uid,guard.uid) and guard.hp==4 and ally.hp==5,"attack + 2 counter, both snapshots")
	var sniper=d.summon(0,"exusiai")
	sniper.attacks=1
	check(attack(d,sniper.uid,guard.uid) and guard.hp==1 and sniper.hp==2,"ranged skips both counter and retaliation")
	play(d,"gear_mask")
	check(attack(d,0,guard.uid) and d.sides[0].hp==30,"leader ignores melee reply and counter")
	var f=d.sides[1]
	f.gear=[{"id":"gear_mask","left":2},{"id":"gear_scepter","left":1}]
	ally.attacks=1
	sniper.attacks=1
	check(attack(d,ally.uid,0) and ally.hp==4 and f.hp==27,"only explicit mask counter, no passive leader retaliation")
	check(attack(d,sniper.uid,0) and sniper.hp==2 and f.hp==24,"ranged ignores mask")
	check(f.gear[0].left==2 and f.gear[1].left==1,"defender gear does not wear")
	f.counter=2
	ally.attacks=1
	var view=d.observation(0)
	check(view.seats[1].counter_total==3 and CPU.plan(view,d.cards,CPU.DANGER).counter_power(1,0)==3,"base + mask counter counted once by forecast")
	check(attack(d,ally.uid,0) and ally.hp==1,"native leader counter stacks with mask")
	d.destroy_gear(1,0)
	check(d.counter_power(1,0)==2,"mask loss preserves native counter")
	d=table()
	var yu=d.summon(1,"yu")
	var thorns=d.summon(0,"thorns")
	thorns.attacks=1
	check(attack(d,thorns.uid,yu.uid) and thorns.hp==5 and thorns.burn==1 and yu.burn==2,"hit effects remain on a ranged attack")
	pass_turn(d)
	check(thorns.hp==4 and thorns.burn==0 and yu.burn==2,"burn ticks on its owner only")
	pass_turn(d)
	check(d.unit(1,yu.uid)==null,"lethal burn settles on end")
	d=table()
	var veteran=d.summon(0,"hellagur")
	var blocker=d.summon(1,"hoshiguma")
	veteran.attacks=1
	check(attack(d,veteran.uid,blocker.uid) and blocker.hp==6,"damage snapshot before attack growth")
	check(veteran.hp==6 and d.attack_power(0,veteran.uid)==6,"wounded growth and post-strike heal")
	d.silence(0,veteran)
	d.damage(0,veteran.uid,1)
	check(d.attack_power(0,veteran.uid)==6 and veteran.hp==5,"silence preserves body but removes damage trigger")

func protection_and_burn():
	var d=table()
	var f=d.sides[1]
	var veil=d.summon(1,"lin")
	var ink=d.summon(1,"ink")
	var hunter=d.summon(0,"reed")
	check(d.protected_leader(1) and not d.protected_leader(1,d.cards.reed),"printed bypass only")
	check(d.play_targets(0,"skill_overload")==[ink.uid] and d.play_targets(0,"skill_arc")==[ink.uid],"direct art cannot skip hidden units")
	d.sides[0].hand=["skill_overload"]
	var before=d.sides.duplicate(true)
	check(not d.act(0,{"type":"play","index":0,"target":0}) and not skill(d,0) and d.sides==before,"invalid aim never spends mana or cooldown")
	check(d.damage(1,0,6)==0 and f.hp==30,"automatic damage also respects protection")
	d.mark_burn(1,0,2)
	check(f.burn==0,"burn cannot initially mark protected leader")
	d.damage(1,ink.uid,2)
	d.settle()
	check(f.hp==28 and d.protected_leader(1) and d.targets(0).is_empty(),"Reed hits through remaining stealth, no general permission")
	play(d,"field_core")
	play(d,"amiya")
	check(f.hp==28,"field core and deploy damage cannot bypass")
	d.silence(0,hunter)
	d.damage(1,veil.uid,3)
	d.settle()
	check(f.hp==28 and d.play_targets(0,"skill_arc").is_empty(),"silenced exit listener and unit-only art")
	d.mark_burn(1,0,2)
	d.mark_burn(1,0,1)
	d.summon(1,"ink")
	pass_turn(d)
	pass_turn(d)
	check(f.hp==26 and f.burn==1,"existing leader burn bypasses new defender, weaker application does not erase it")
	pass_turn(d)
	pass_turn(d)
	check(f.hp==25 and f.burn==0,"burn decays to zero")
	var s=d.sides[0]
	s.armor=8
	var hand=s.hand.size()
	var mana=s.mana
	play(d,"skill_oath")
	check(s.hp==27 and s.armor==8 and s.hand.size()==hand+1 and s.mana==mana,"oath ignores own protection and armor, refunds 2 and draws")
	d=table()
	d.summon(0,"pub_guard")
	d.sides[1].traps=["skill_thorns"]
	play(d,"gear_scope")
	check(attack(d,0,0) and d.sides[0].hp==30 and d.sides[1].hp==30,"thorns cannot bypass the attacking leader's guard")
	d=table()
	var too=d.summon(1,"hoshiguma")
	play(d,"eyjafjalla")
	check(too.hp==2 and d.sides[1].hp==30,"all four hits respect a surviving unit")
	d=table()
	d.summon(1,"ink")
	play(d,"eyjafjalla")
	check(d.sides[1].hp==24,"subsequent hits retarget after last defender dies")

func equipment():
	var d=table()
	var s=d.sides[0]
	play(d,"gear_tactical_shield")
	play(d,"gear_drill")
	check(s.armor==3 and d.attack_power(0,0)==3,"equipping tactical shield grants armor")
	check(attack(d,0,0) and s.gear[0].left==4 and s.gear[1].left==1,"only shield skips durability")
	pass_turn(d)
	pass_turn(d)
	d.damage(0,0,3)
	var before=s.hand.size()
	check(attack(d,0,0) and s.gear.size()==1 and s.gear[0].left==3,"without armor shield wears, drill breaks")
	check(s.hand.size()==before+2 and s.hand.back()=="reserve","broken drill draws then adds supply")
	play(d,"gear_mask")
	check(d.counter_power(0,0)==1,"mask grants counter")
	play(d,"gear_lance",-1,1)
	check(d.counter_power(0,0)==0 and d.attack_power(0,0)==5 and s.gear[0].left==3,"slot replacement removes old counter and activates lance")
	s.mana=10
	play(d,"gear_tactical_shield",-1,0)
	check(s.armor==3 and s.gear[0].left==4,"replacement runs equipment entry once")
	d=table()
	s=d.sides[0]
	play(d,"gear_chixiao")
	var a=d.summon(1,"amiya")
	var b=d.summon(1,"swire")
	check(attack(d,0,a.uid) and s.attacks==1,"Chixiao unlocks second strike")
	check(attack(d,0,b.uid) and not attack(d,0,0) and s.gear[0].left==1,"no third attack")
	pass_turn(d)
	pass_turn(d)
	a=d.summon(1,"amiya")
	check(attack(d,0,a.uid) and s.attacks==1 and s.gear.is_empty(),"extra strike refreshes next turn and survives breakage")
	d=table()
	var f=d.sides[1]
	f.gear=[{"id":"gear_drill","left":2}]
	var penance=d.summon(1,"penance")
	play(d,"skill_purify",penance.uid)
	check(f.gear.is_empty() and f.hand.size()==2 and penance.silenced,"purify breaks drill and silences operator")
	f.field={"id":"field_tower","left":2}
	d.damage(1,penance.uid,7)
	d.settle()
	play(d,"skill_purify")
	check(f.field.is_empty() and d.attack_power(1,0)==0,"purify can remove a lone field")

func trap_queue():
	var d=table()
	var s=d.sides[0]
	var f=d.sides[1]
	f.field={"id":"field_volsinii","left":3}
	f.traps=["skill_shadow","skill_curfew","skill_warning"]
	s.cap=5
	s.mana=5
	play(d,"pub_scout")
	play(d,"skill_swarm")
	check(s.units.size()==1 and s.mana==1 and f.traps==["skill_warning"],"second play is paid, countered and counted for curfew")
	check(s.hp==26 and f.hand.size()==2 and s.history.locked,"two independent trap pulses hit through a scout")
	pass_turn(d)
	pass_turn(d)
	check(s.cap==5 and s.mana==5 and not s.history.locked,"curfew blocks exactly the next cap increment")
	pass_turn(d)
	pass_turn(d)
	check(s.cap==6,"mana growth resumes")
	d=table()
	s=d.sides[0]
	f=d.sides[1]
	f.traps=["skill_rain","skill_vendetta"]
	play(d,"zima")
	check(s.units.is_empty() and s.hand==["zima"] and f.traps.is_empty(),"rain then vendetta returns a living body")
	check(s.mana==7 and d.cards[s.hand[0]].cost==4 and s.history.fallen.is_empty(),"return keeps printed cost and does not count as death")
	f.traps=["skill_vendetta","skill_rain"]
	play(d,"zima")
	check(s.units.is_empty() and f.traps==["skill_rain"],"no second hit after bounce")
	f.traps=["skill_rain","skill_vendetta"]
	play(d,"pub_scout")
	check(s.units.is_empty() and s.hand.back()=="reserve" and f.traps==["skill_vendetta"],"lethal first trap prevents a dead target from returning")
	s.mana=10
	play(d,"skill_swarm")
	check(s.units.size()==2 and f.traps==["skill_vendetta"] and not d.bounce(0,s.units[0]),"summons neither activate deployment traps nor return")
	play(d,"penance")
	check(f.traps==["skill_vendetta"] and s.units.back().armor==2,"vendetta respects cost ceiling")
	d=table()
	f=d.sides[1]
	f.traps=["skill_warning","skill_thorns"]
	var chen=d.summon(0,"chen")
	check(attack(d,chen.uid,0) and f.hp==30 and f.hand.size()==1 and f.traps.is_empty(),"warning draws before thorns prevents damage")
	check(chen.hp==1 and chen.attacks==0,"thorns damages and spends the attack")
	f.traps=["skill_thorns","skill_warning"]
	chen=d.summon(0,"chen")
	check(attack(d,chen.uid,0) and f.traps==["skill_warning"] and f.hand.size()==1,"canceled attack cannot spend later warning")
	chen=d.summon(0,"chen")
	check(attack(d,chen.uid,0) and f.hp==27 and f.hand.size()==2,"warning rounds odd damage up")
	f.traps=["skill_warning"]
	var blocker=d.summon(1,"pub_guard")
	chen=d.summon(0,"chen")
	check(attack(d,chen.uid,blocker.uid) and f.traps==["skill_warning"],"warning only applies to leader attacks")
	var hidden=d.summon(1,"lin")
	f.field={"id":"field_volsinii","left":2}
	play(d,"skill_sweep")
	check(not hidden.hidden and f.traps.is_empty() and d.sides[0].hp==30 and d.sides[0].hand.size()==1,"sweep discards face down without a pulse")

func resurrection():
	var d=table()
	var s=d.sides[0]
	s.hand=["skill_ember"]
	var action={"type":"play","index":0,"target":-1}
	check(not d.act(0,action) and s.mana==10 and s.hand.size()==1,"no corpse, no payment")
	var a=d.summon(0,"swire")
	var b=d.summon(0,"nian")
	var ink=d.summon(0,"ink")
	var watcher=d.summon(1,"mizuki")
	d.silence(0,a)
	for u in [ink,b,a]:d.damage(0,u.uid,20)
	d.settle()
	check(s.history.fallen==["swire","nian"] and s.hand.size()==1,"simultaneous exits follow deployment order, no token or silenced draw")
	check(watcher.hp==8 and d.attack_power(1,watcher.uid)==6,"Mizuki sees exits on either side including summons")
	d.sides[1].traps=["skill_rain"]
	check(d.act(0,action) and s.units.size()==1,"revive latest non-summon")
	var restored=s.units[0]
	check(restored.id=="nian" and restored.uid!=b.uid and restored.hp==2 and restored.armor==0 and restored.attacks==0,"fresh uid, 2 HP and no battlecry")
	check(d.sides[1].traps==["skill_rain"] and s.history.fallen==["swire"] and d.has_trait(restored,"block"),"revival is no deploy and retains native traits")
	play(d,"skill_ember")
	check(s.units.back().id=="swire" and not s.units.back().silenced and d.play_targets(0,"skill_ember").is_empty(),"each record consumed only once, silence does not survive")
	s.deck=["gear_mask","amiya","gear_map","lin"]
	var sav=d.summon(0,"savage")
	d.damage(0,sav.uid,3)
	d.settle()
	check(s.hand==["reserve","gear_map"] and s.deck==["gear_mask","amiya","lin"],"tutor gets nearest gear while retaining other order")
	s.deck=[]
	var last=d.summon(0,"savage")
	d.damage(0,last.uid,3)
	d.settle()
	check(s.fatigue==0 and s.hand.back()=="reserve","failed tutor never fatigues")

func passives():
	var d=table()
	var s=d.sides[0]
	var f=d.sides[1]
	var alone=d.summon(0,"yu")
	play(d,"field_arena")
	check(d.counter_power(0,alone.uid)==3 and d.attack_power(0,alone.uid)==4 and alone.hp==8,"arena stacks with intrinsic counter")
	d.damage(0,alone.uid,1)
	d.sync_auras()
	var other=d.summon(0,"pub_guard")
	check(alone.hp==5 and d.counter_power(0,alone.uid)==1,"second body removes aura without healing")
	d.damage(0,other.uid,10)
	d.settle()
	d.sync_auras()
	check(alone.hp==7 and d.max_health(0,alone)==8,"arena reapplies only once")
	d.silence(0,alone)
	check(alone.hp==7 and d.counter_power(0,alone.uid)==0 and not d.has_trait(alone,"block"),"silence removes arena counter, preserves stats")
	play(d,"field_obsidian")
	s.hp=24
	play(d,"gear_scope")
	pass_turn(d)
	check(s.hp==26 and alone.armor==1,"obsidian counts different categories once after replacement")
	d=table()
	var observer=d.summon(1,"tequila")
	for i in 3:d.draw(0)
	check(d.attack_power(1,observer.uid)==5,"draw trigger limited to two")
	pass_turn(d)
	check(d.attack_power(1,observer.uid)==1,"temporary growth clears on turn change")
	d=table()
	var aura=d.summon(0,"gnosis")
	var frozen=d.summon(1,"hoshiguma")
	play(d,"skill_blizzard")
	check(frozen.stun and frozen.hp==7,"stasis applied before blizzard damage, includes Gnosis aura")
	d.silence(0,aura)
	check(d.damage(1,frozen.uid,1)==1,"silence disables auras")
	pass_turn(d)
	check(frozen.stopped and not d.can_attack(1,frozen.uid),"stasis prevents next action")
	d.mark_burn(1,frozen.uid,2)
	play(d,"lumen",frozen.uid)
	check(d.can_attack(1,frozen.uid) and not frozen.stun and frozen.burn==0 and frozen.hp==9,"Lumen clears stasis, burn and heals")
	d=table()
	s=d.sides[0]
	play(d,"field_sands")
	var big=d.summon(1,"hoshiguma")
	var small=d.summon(1,"pub_guard")
	pass_turn(d)
	pass_turn(d)
	check(big.burn==2 and small.burn==0 and big.hp==10,"sands marks highest remaining health, not an instant extra tick")
	pass_turn(d)
	pass_turn(d)
	check(big.hp==8 and big.burn==2,"sands ticks then refreshes")
	d=table()
	play(d,"saga")
	check(d.sides[0].mana==7,"Saga supplies two")
	play(d,"skill_swarm")
	play(d,"dusk")
	var units=d.sides[0].units
	check(units.size()==5 and units[0].attacks==1 and units[1].attacks==0 and units[3].attacks==1 and units[4].attacks==0,"next deployed operator gains rush, tokens ignored")
	d.silence(0,units[3])
	check(not d.can_attack(0,units[3].uid),"silencing a fresh rush removes immediate attack")
	d=table()
	var knight=d.summon(0,"mlynar")
	pass_turn(d)
	check(d.attack_power(0,knight.uid)==5,"Mlynar charges on idle turn")
	pass_turn(d)
	check(attack(d,knight.uid,0),"Mlynar attacks")
	pass_turn(d)
	check(d.attack_power(0,knight.uid)==5,"no charge after attacking")

func chosen_targets():
	var d=table()
	var a=d.summon(1,"swire")
	var b=d.summon(1,"pub_guard")
	var veil=d.summon(1,"lin")
	d.sides[0].hand=["passenger"]
	var pair={"type":"play","index":0,"target":a.uid,"second":a.uid}
	check(not d.act(0,pair),"cannot burn one target twice")
	pair.second=veil.uid
	check(not d.act(0,pair) and d.sides[0].mana==10,"stealth cannot be chosen as a second target")
	pair.second=b.uid
	check(d.act(0,pair) and a.burn==2 and b.burn==2 and veil.burn==0,"two independent chosen targets")
	play(d,"passenger",b.uid)
	check(b.burn==2 and d.sides[0].mana==0,"optional second target, no unlimited stacking")
	d=table()
	var s=d.sides[0]
	a=d.summon(0,"pub_guard")
	d.summon(1,"ink")
	d.summon(1,"amiya")
	check(d.play_targets(0,"angelina")==[a.uid],"no eligible bounce means an allied target")
	play(d,"angelina",a.uid)
	check(a.hp==5 and d.attack_power(0,a.uid)==2,"ally fallback +1/+1")
	b=d.summon(1,"swire")
	check(d.play_targets(0,"angelina")==[b.uid],"bounce takes priority when available")
	play(d,"angelina",b.uid)
	check(d.sides[1].hand==["swire"] and d.sides[1].history.fallen.is_empty(),"return is not an exit trigger")
	play(d,"pallas",a.uid)
	check(a.hp==6 and a.armor==2 and d.attack_power(0,a.uid)==4,"other friendly unit gains stats and shield")
	s.mana=10
	play(d,"skill_convert",a.uid)
	check(a.armor==0 and d.attack_power(0,a.uid)==6 and d.play_targets(0,"skill_convert").is_empty(),"armor converts once")
	pass_turn(d)
	check(d.attack_power(0,a.uid)==4,"temporary boost expires")
	d=table()
	s=d.sides[0]
	s.hand=["chen","talulah","gear_scepter"]
	play(d,"muelsyse")
	var clone=s.units.back()
	check(clone.id=="flow" and d.attack_power(0,clone.uid)==4 and clone.hp==4 and not d.bounce(0,clone),"copy the strongest body only and cap at 4/4")
	d=table()
	s=d.sides[0]
	s.hp=15
	var defender=d.summon(0,"pub_guard")
	play(d,"theresia")
	check(s.hp==20 and s.units.back().hp==9 and defender.hp==6 and d.attack_power(0,defender.uid)==3,"emergency threshold includes 15 and affects the whole side")
	d=table()
	var enemy_hidden=d.summon(1,"ascalon")
	var victim=d.summon(1,"pub_guard")
	play(d,"silverash")
	check(not enemy_hidden.hidden and enemy_hidden.hp==1 and victim.hp==1 and d.can_attack(0,d.sides[0].units.back().uid),"reveal, area damage, then rush")
	d=table()
	var ally=d.summon(0,"viy")
	var injured=d.summon(0,"toska")
	injured.armor=1
	d.damage(0,injured.uid,1)
	check(d.attack_power(0,ally.uid)==3,"no wound on fully absorbed hit")
	d.damage(0,injured.uid,1)
	play(d,"zima")
	check(d.attack_power(0,ally.uid)==5 and d.attack_power(0,injured.uid)==3,"Ursus permanent boost stacks with temporary damage trigger")
	pass_turn(d)
	check(d.attack_power(0,ally.uid)==4,"only the temporary part expires")
	d=table()
	var skadi=d.summon(0,"skadi")
	var other=d.summon(1,"skadi")
	check(skadi.hp==8 and d.attack_power(0,skadi.uid)==7 and other.hp==8,"Abyssal Hunters count each other across sides")
	d.silence(0,skadi)
	d.damage(1,other.uid,20)
	d.settle()
	check(skadi.hp==8 and d.attack_power(0,skadi.uid)==7,"silence freezes own aura at current stats")
	d=table()
	play(d,"jessica")
	var unit=d.sides[0].units.front()
	check(d.attack_power(0,unit.uid)==3 and unit.armor==3,"Jessica counts half of current armor")
	d.damage(0,unit.uid,2)
	check(d.attack_power(0,unit.uid)==2 and unit.armor==1,"armor scaling updates immediately")

func projections():
	# Every card can be used with an actual legal target. Let the real
	# projection see it as the only hand card; it must not mutate the match.
	var book=Book.new()
	for id in book.pool:
		var d=table()
		var s=d.sides[0]
		var f=d.sides[1]
		var ally=d.summon(0,"pub_guard")
		if id=="art_laterano_sweet":d.summon(0,"exusiai")
		if id=="skill_titan_infusion":d.summon(0,"pub_scout")
		ally.armor=2
		ally.hp=1
		s.hp=14
		s.history.fallen=["chen"]
		s.hand=[id]
		d.summon(1,"swire")
		d.summon(1,"penance")
		f.gear=[{"id":"gear_mask","left":2}]
		f.field={"id":"field_arena","left":2}
		f.traps=["skill_rain","skill_warning"]
		f.hand=["gear_scepter","skill_purify"]
		var view=d.observation(0)
		var moves=[]
		for m in view.moves:
			if m.type=="play":moves.append(m)
		check(not moves.is_empty(),"target fixture "+id)
		var saved=d.sides.duplicate(true)
		var projected=CPU.plan(view,d.cards,CPU.DESPERATE)
		check(projected.moves()==view.moves,"forecast move parity "+id)
		check(not view.seats[1].has("hand") and not view.seats[1].has("traps") and not view.seats[0].has("deck") and not view.seats[1].has("deck"),"no secret keys "+id)
		for m in moves:
			projected.restore(projected.frontier[0])
			projected._resolve(m)
			check(is_finite(projected.value()),"forecast has a finite value for "+id)
		for difficulty in 4:
			var choice=CPU.pick(view,d.cards,difficulty)
			check(choice in view.moves,"tier %d legal with %s"%[difficulty,id])
		check(d.sides==saved and d.observation(0)==view,"planning is isolated "+id)
		f.traps=["skill_thorns","skill_vendetta"]
		f.hand=["saria","wang"]
		f.deck.reverse()
		s.deck.reverse()
		check(d.observation(0)==view,"hidden changes cannot affect planning "+id)

func opening_response():
	var d=table()
	d.first=1
	var s=d.sides[0]
	s.turns=1
	s.mana=3
	s.cap=3
	s.hand=["pub_scout","reserve","irene"]
	var target=d.summon(1,"exusiai")
	for leader in Cards.ORIGINAL_HEROES:
		s.leader=leader
		var view=d.observation(0)
		var choices=[]
		for tier in 4:
			var choice=CPU.pick(view,d.cards,tier)
			choices.append(choice)
			check(choice in view.moves and choice.type=="skill","second player uses ready response for "+leader)
			if leader=="amiya":check(choice.get("target")==target.uid,"opening removal has a legal target")
		audit_supply(d,view,choices)
		check(view==d.observation(0),"opening response leaves the live board and view unchanged")
		s.cd=1
		check(CPU.opening_reply(d.observation(0)).is_empty(),"opening response respects cooldown")
		s.cd=0
	s.leader="amiya"
	target.armor=1
	check(CPU.opening_reply(d.observation(0)).is_empty(),"count armor before attempting an opening removal")
	target.armor=0
	d.first=0
	check(CPU.opening_reply(d.observation(0)).is_empty(),"normal opening as first player")
	d.first=1
	s.turns=2
	check(CPU.opening_reply(d.observation(0)).is_empty(),"normal decisions resume after first turn")

func supply_and_privacy():
	var d=table()
	var starting=["talulah","irene","gear_chixiao","flametail","field_ring"]
	for tier in [CPU.HARD,CPU.DANGER,CPU.DESPERATE]:
		check(CPU.redraw(starting,d.cards,tier,true)==[0,4],"second player prepares four-cost response")
	check(CPU.redraw(starting,d.cards,CPU.EASY,true).is_empty(),"beginner does not mulligan")
	var s=d.sides[0]
	s.mana=1
	s.cd=2
	s.hand=["skill_arc","reserve"]
	var die=d.rng.state
	check(CPU.pick(d.observation(0),d.cards,CPU.HARD)==Duel.PASS,"keep supply when there is no legal target")
	var u=d.summon(1,"amiya")
	var action=CPU.pick(d.observation(0),d.cards,CPU.HARD)
	check(action.type=="play" and action.index==1 and s.mana==1 and d.rng.state==die,"reserve unlocks a targeted removal without touching live state")
	check(d.act(0,action) and s.mana==2,"only real play earns the extra mana")
	action=CPU.pick(d.observation(0),d.cards,CPU.HARD)
	check(action.target==u.uid and d.act(0,action) and d.sides[1].units.is_empty(),"uses the newly affordable art")
	s.hand=["skill_rain","reserve"]
	s.traps=["skill_warning","skill_shadow","skill_curfew"]
	s.mana=1
	check(CPU.pick(d.observation(0),d.cards,CPU.HARD)==Duel.PASS,"full trap row does not waste reserve")
	s.traps=["skill_rain"]
	check(CPU.pick(d.observation(0),d.cards,CPU.HARD)==Duel.PASS,"same trap already set")
	s.hand=["gear_drill","reserve"]
	s.gear=[{"id":"gear_scepter","left":2},{"id":"gear_chixiao","left":3}]
	s.attacks=0
	check(CPU.pick(d.observation(0),d.cards,CPU.HARD)==Duel.PASS,"no supply for a poor equipment replacement")
	s.gear=[]
	s.hand=["skill_blizzard","skill_oath"]
	s.hp=3
	s.mana=4
	check(CPU.pick(d.observation(0),d.cards,CPU.EASY)==Duel.PASS,"avoid empty global spell or lethal self-payment")
	d=table()
	s=d.sides[0]
	s.hand=["reserve","irene","gear_lance","skill_blizzard"]
	s.mana=3
	d.summon(1,"yu")
	var f=d.sides[1]
	f.traps=["skill_shadow","skill_curfew"]
	var snapshot=d.observation(0)
	var choices=[]
	for level in 4:choices.append(CPU.pick(snapshot,d.cards,level))
	f.traps=["skill_vendetta","skill_thorns"]
	s.deck.reverse()
	f.deck.reverse()
	check(d.observation(0)==snapshot,"no private identity leaked by reserve or reaction options")
	for level in 4:
		check(choices[level]==CPU.pick(d.observation(0),d.cards,level),"supply choice depends only on public information %d"%level)
	audit_supply(d,snapshot,choices)
	# Four attractive deployments would otherwise crowd a supply out of
	# the first search step. The extra mana pays for an immediate lethal.
	d=table()
	d.sides[0].cd=2
	d.sides[0].mana=3
	d.sides[0].hand=["pub_guard","pub_agent","exusiai","lin","chen","reserve"]
	d.sides[1].hp=5
	for level in [CPU.DANGER,CPU.DESPERATE]:
		var best=CPU.pick(d.observation(0),d.cards,level)
		check(best.type=="play" and best.index==5,"recognize lethal behind supply despite alternatives")
	for i in 3:
		check(d.act(0,CPU.pick(d.observation(0),d.cards,CPU.DANGER)),"follow legal supply line")
	check(d.winner==0,"convert reserve, deploy Chen and attack for lethal")

func audit_supply(d,view,choices):
	for level in [CPU.DANGER,CPU.DESPERATE]:
		var plan=CPU.plan(view,d.cards,level)
		var partial={}
		var steps=0
		while partial.is_empty() and steps<100:
			partial=plan.advance(1)
			steps+=1
		check(partial==choices[level],"frame-sliced planning matches batch play for tier %d"%level)

func expansion_operators():
	var d=table()
	var s=d.sides[0]
	var f=d.sides[1]
	s.hp=15
	var a=d.summon(0,"pub_guard")
	var z=d.summon(1,"op_bubble")
	d.grow(1,z,1,30)
	var hidden=d.summon(1,"lin")
	d.deploy("op_ines")
	check(not hidden.hidden and s.mana==11,"reveal and mana once")
	hidden.hidden=true
	d.deploy("op_lunacu")
	check(not hidden.hidden,"reveal all")
	d.deploy("op_wanqin")
	check(s.hp==17 and s.mana==12,"leader recovery and temporary mana")
	d.deploy("op_nothin")
	check(s.hand.size()==1,"operator draw")
	d.deploy("op_cast3")
	check(s.units.back().armor==1,"operator shield")
	d.deploy("op_monstr")
	check(s.armor==1 and a.armor==1,"group armor")
	d.deploy("op_closur")
	check(s.units.back().id=="tactical_point","summon on deploy")
	d.deploy("op_svash2")
	check(a.buff==1,"team attack")
	d.deploy("op_pedro",a.uid)
	check(a.hp==6 and a.buff==2,"friendly growth")
	a.stun=true
	a.burn=2
	a.hp=1
	d.deploy("op_harold",a.uid)
	check(not a.stun and a.burn==0 and a.hp==4,"cleanse heal")
	d.deploy("op_gallus",z.uid)
	check(z.hp==34,"single hit")
	d.deploy("op_slbell",z.uid)
	check(z.buff==0 and z.silenced,"debuff then silence")
	d.deploy("op_christ",z.uid)
	check(z.burn==2,"targeted burn")
	d.deploy("op_ethan",z.uid)
	check(z.stun,"targeted stasis")
	z.stun=false
	d.deploy("op_pudd")
	check(z.hp==33 and (z.stun or hidden.stun),"area then random stasis")
	d.deploy("op_necras",z.uid)
	check(s.units.back().id=="lament_servant","additional summons")
	var low=d.summon(1,"pub_guard")
	d.deploy("op_slchan",low.uid)
	check(low not in f.units and f.hand==["pub_guard"],"bounce on entry")
	d=table()
	s=d.sides[0]
	s.hp=15
	var veteran=d.summon(0,"op_utage")
	var sniper=d.summon(0,"op_cammou")
	var support=d.summon(0,"op_kalts2")
	var attacker=d.summon(0,"op_fang2")
	var victim=d.summon(1,"pub_guard")
	victim.hp=1
	check(attack(d,attacker.uid,victim.uid) and s.hand==["reserve"],"kill trigger")
	for u in [veteran,sniper,support]:
		u.attacks=1
		d.damage(0,u.uid,1)
		check(attack(d,u.uid,0),"on attack fixture")
	check(veteran.buff==1 and veteran.hp==4 and sniper.buff==1 and s.hp==17,"hurt, attack, heal and growth")
	var substitute=d.summon(0,"op_bena")
	substitute.hp=0
	d.summon(0,"op_fang").hp=0
	d.settle()
	check(s.units.back().id=="bena_double" and s.hand.count("reserve")==2,"exit summon and supply")
	d.silence(0,veteran)
	d.damage(0,veteran.uid,1)
	check(veteran.buff==1,"silence blocks growth")
	d=table()
	var wall=d.summon(1,"op_bubble")
	d.grow(1,wall,0,20)
	for id in ["op_erato","op_lunacu"]:
		var x=d.summon(0,id)
		x.attacks=1
		var health=wall.hp
		check(attack(d,x.uid,wall.uid) and wall.hp==health-d.cards[id].attack-2,"attack modifier "+id)
	d=table()
	s=d.sides[0]
	var idle=d.summon(0,"op_leizi2")
	var medic=d.summon(0,"op_medic2")
	var mage=d.summon(0,"op_billro")
	var enemy=d.summon(1,"op_bubble")
	s.hp=20
	d.summon(0,"op_ulika")
	d.summon(0,"op_halo2")
	d.Effects.end_phase(d,0)
	check(idle.buff==2 and d.counter_power(0,idle.uid)==1 and enemy.stun and enemy.hp==4 and s.hp==23,"idle, counter, stasis strongest, area and healing")
	s.history.round.attacked.append(idle.uid)
	var doctor=d.summon(0,"op_branch")
	d.grow(0,doctor,0,8)
	doctor.hp=1
	d.silence(0,medic)
	d.silence(0,mage)
	d.summon(0,"op_cgbird")
	d.Effects.end_phase(d,0)
	check(idle.buff==2 and doctor.hp==5 and enemy.hp==4,"attacked prevents idle, self and group heal")

func expansion_traps():
	for trap in ["trap_snare_wire","trap_ambush_shot","trap_silence_snare","trap_flame_mine","trap_iron_cage"]:
		var d=table()
		var s=d.sides[0]
		var f=d.sides[1]
		f.traps=[trap]
		var scout=d.summon(0,"pub_scout")
		if trap=="trap_iron_cage":
			play(d,"pub_scout")
			check(f.traps.size()==1,"cheap deployment cannot trip cage")
		play(d,"op_horn")
		var x=s.units.back()
		check(f.traps.is_empty(),"consumed "+trap)
		match trap:
			"trap_snare_wire":check(x.stun and f.hand==["reserve"],trap)
			"trap_ambush_shot":check(x.hp==3,trap)
			"trap_silence_snare":check(x.silenced and f.hand.size()==1,trap)
			"trap_flame_mine":check(x.burn==1 and scout.burn==1,trap)
			"trap_iron_cage":check(x.hp==3 and d.attack_power(0,x.uid)==1,trap)
	for trap in ["trap_mirror_guard","trap_frost_wall","trap_counter_slash","trap_smoke_bomb","trap_emergency_shield","trap_last_resort"]:
		var d=table()
		var s=d.sides[0]
		var f=d.sides[1]
		var a=d.summon(0,"op_fang2")
		f.traps=[trap]
		if trap=="trap_smoke_bomb":
			var target=d.summon(1,"pub_guard")
			check(attack(d,a.uid,target.uid) and target.hidden and target.hp==4,trap)
		else:
			if trap=="trap_last_resort":
				f.hp=2
				f.armor=1
				check(attack(d,a.uid,0) and f.hp==1 and f.traps.size()==1,"armor prevents false lethal")
				a.attacks=1
			check(attack(d,a.uid,0),"attack "+trap)
			match trap:
				"trap_mirror_guard":check(f.hp==30 and f.units.is_empty() and a.hp==1,"redirect and retaliation")
				"trap_frost_wall":check(a.stun and f.hp==30,trap)
				"trap_counter_slash":check(a not in s.units and f.hp==30,"lethal interrupt")
				"trap_emergency_shield":check(f.armor==3 and f.hp==30,trap)
				"trap_last_resort":check(f.hp==5,trap)
		check(f.traps.is_empty(),"attack trap consumed "+trap)
	var d=table()
	var s=d.sides[0]
	var f=d.sides[1]
	var protector=d.summon(0,"op_fang")
	f.traps=["trap_counter_slash"]
	s.buff=2
	check(attack(d,0,0) and s.hp==30,"attacking leader still protected")
	f.traps=["trap_backfire"]
	play(d,"trap_mirror_guard")
	check(f.traps.size()==1,"face down art not active")
	play(d,"skill_war_drums")
	check(s.hp==27 and f.traps.is_empty(),"printed bypass on active art")
	f.traps=["trap_tax_toll"]
	play(d,"gear_pistol")
	check(s.gear.is_empty() and f.hand.size()==1,"counter equipment and draw")
	f.traps=["trap_tax_toll"]
	s.mana=10
	play(d,"field_yan_street")
	check(s.field.is_empty() and f.hand.size()==2,"counter field")
	f.traps=["trap_blood_debt"]
	var target=d.summon(1,"pub_scout")
	target.hp=1
	check(attack(d,protector.uid,target.uid) and s.units.is_empty() and s.hand.is_empty() and s.history.fallen.is_empty(),"killer removed without exit")
	d=table()
	s=d.sides[0]
	f=d.sides[1]
	s.history.round=d.new_round()
	f.traps=["trap_supply_intercept"]
	d.draw(0)
	check(f.hand.is_empty(),"first draw is safe")
	d.draw(0)
	d.draw(0)
	check(f.hand.size()==2 and f.traps.is_empty(),"second draw triggers once")

func expansion_arts():
	var total=0
	for c in Cards.build().values():
		if c.category!=2 or c.trap or not c.has("rule") or c.id not in Cards.extra:continue
		total+=1
		var d=table()
		var s=d.sides[0]
		var f=d.sides[1]
		var ally=d.summon(0,"op_utage")
		var friend=d.summon(0,"op_bubble")
		var foe=d.summon(1,"op_bubble")
		var other=d.summon(1,"pub_guard")
		s.gear=[{"id":"gear_ring","left":1}]
		s.deck=["gear_ring","op_fang","pub_agent"]
		f.gear=[{"id":"gear_ring","left":1}]
		f.field={"id":"field_yan_street","left":2,"bonus":1}
		ally.hp=2
		foe.hp=4
		foe.burn=2
		f.burn=1
		other.hidden=true
		s.hp=12
		var op=c.rule.op
		if op=="freeze_shatter":foe.stun=true
		if op=="sac_buff_other":
			s.hand=[c.id]
			check(not d.act(0,{"type":"play","index":0,"target":ally.uid}),"cannot sacrifice without recipient")
			check(d.act(0,{"type":"play","index":0,"target":ally.uid,"second":friend.uid}),"sacrifice and empower")
		else:play(d,c.id,ally.uid if c.get("target","")=="ally" else (foe.uid if c.has("target") else -1))
		match op:
			"aoe_units":check(foe.hp==2 and other.hp==2,op)
			"dmg_damaged":check(foe.hp==0,op)
			"silence_draw":check(foe.silenced and s.hand.size()==1,op)
			"heal_armor_ally":check(ally.hp==4 and ally.armor==2,op)
			"armor_all":check(s.armor==2 and ally.armor==2 and friend.armor==2,op)
			"buff_rush_ally":check(ally.attacks==1 and ally.buff==2,op)
			"temp_buff_allies":check(d.attack_power(0,friend.uid)==4 and friend.buff==0,op)
			"dmg_stasis":check(foe.hp==2 and foe.stun,op)
			"freeze_shatter":check(foe.hp==0 and other.stun and other.hp==4,op)
			"recall_ally":check(s.hand==["op_utage"] and ally not in s.units and s.hp==14,op)
			"bounce_any":check(f.hand==["op_bubble"] and foe not in f.units,op)
			"stealth_buff_ally":check(ally.hidden and ally.buff==2,op)
			"reveal_draw":check(not other.hidden and s.hand.size()==1,op)
			"break_gear_draw":check(f.gear.is_empty() and s.hand.size()==1,op)
			"break_field_aoe":check(f.field.is_empty() and f.cap==9 and foe.hp==3 and other.hp==3,op)
			"repair_gear":check(s.gear[0].left==2 and s.armor==2,op)
			"tutor_unit_gear":check(s.hand==["pub_agent","gear_ring"],op)
			"mint_reserve":check(s.hand==["reserve"] and s.hp==13,op)
			"overclock":
				check(s.mana==12-c.cost,op)
				pass_turn(d)
				pass_turn(d)
				check(s.mana==9 and s.cap==10,"temporary debt")
			"aoe_burn":check(foe.hp==1 and other.burn==2,op)
			"all_burn":check(other.burn==2 and other.hp==4,op)
			"trigger_burn":check(foe.hp==0 and foe.burn==2 and f.hp==30,op)
			"sac_draw_mana":check(s.hand.size()==2 and ally not in s.units and s.mana==12-c.cost,op)
			"sac_buff_other":check(ally not in s.units and friend.armor==2 and friend.hp==8 and friend.buff==3,op)
			"grant_duel":check(d.has_trait(ally,"block") and ally.counter==2 and ally.armor==2,op)
			"random_pings":check(foe.hp==0 and f.hp==30,op)
			"pierce_leader":check(f.hp==27 and s.hand.size()==1,op)
			"heal_all":check(s.hp==15 and ally.hp==4,op)
			"summon_pair":check(s.units.size()==4 and s.units[-2].id=="recruit" and s.units[-1].id=="wolf_shadow",op)
			"clone_unit":
				var clone=s.units.back()
				check(d.token(clone) and clone.hp==1 and d.attack_power(0,clone.uid)==1,op)
				check(not d.bounce(0,clone) and clone.uid not in d.play_targets(0,c.id),"no mirror recursion")
				clone.hp=0
				d.settle()
				check(s.history.fallen.is_empty(),"mirror cannot resurrect")
			"buff_injured_ally":check(d.has_trait(ally,"block") and ally.buff==3 and ally.hp==4,op)
			"temp_debuff_all":check(d.attack_power(1,other.uid)==0 and other.buff==0,op)
			"both_draw_mill":check(s.hand.size()==2 and f.hand.size()==2 and f.deck.size()==32,op)
			"blast_unit":check(foe.hp==0 and other.hp==3 and ally.hp==1,op)
			"comeback_wave":check(s.hp==18 and foe.hp==1,op)
			_:check(false,"unverified art "+op)
	check(total==35,"all active arts")
	var d=table()
	d.summon(0,"recruit")
	d.summon(1,"wolf_shadow")
	check(d.play_targets(0,"skill_tactical_retreat").is_empty() and d.play_targets(0,"skill_forced_evict").is_empty(),"tokens never bounce")
	check(d.play_targets(0,"skill_titan_infusion").is_empty(),"two units required")
	check(d.play_targets(0,"skill_final_stand").is_empty(),"no high health comeback")
	d.summon(0,"op_horn")
	check(d.play_targets(0,"skill_soul_echo").is_empty(),"neither tokens nor cores clone")

func expansion_fields():
	var total=0
	for card in Cards.build().values():
		if card.category!=3 or not card.has("rule") or card.get("id","") not in Cards.extra:continue
		total+=1
		var d=table()
		var s=d.sides[0]
		var f=d.sides[1]
		s.cap=5
		s.hp=18
		var a=d.summon(0,"op_horn")
		var b=d.summon(1,"lin")
		play(d,card.id)
		s.mana=10
		var id=card.id
		match id:
			"field_rhodes_deck":
				d.deploy("pub_scout")
				d.begin_turn()
				check(s.hp==19 and s.units.back().armor==1,id)
			"field_yan_street":
				check(s.cap==6,id)
				s.field.left=1
				d.begin_turn()
				check(s.cap==6 and s.mana==6,"natural growth on expiry")
			"field_yan_fairyland":
				var recruit=d.summon(0,"recruit")
				pass_turn(d)
				check(recruit.buff==1 and recruit.hp==3 and a.buff==0,id)
			"field_ursus_warship":
				d.damage(0,a.uid,1)
				check(a.buff==1,id)
			"field_siracusa_pier":
				var trap=d.cards.trap_smoke_bomb
				a.hidden=true
				check(d.cost(0,trap)==maxi(1,trap.cost-1) and d.attack_power(0,a.uid)==4,id)
			"field_higashi_garden":
				d.begin_turn()
				check(a.buff==1 and a.hp==7,id)
			"field_kazimierz_arena":
				play(d,"gear_ring")
				play(d,"gear_pistol")
				check(d.attack_power(0,0)==5,id)
			"field_victoria_port":
				pass_turn(d)
				check(s.units.back().id=="recruit",id)
			"field_columbia_trimount":
				var c=d.cards.op_horn
				check(d.cost(0,c)==4,id)
				play(d,c.id)
				check(d.cost(0,c)==5 and s.mana==6,"only one discount")
			"field_laterano_cathedral":
				d.deploy("op_horn")
				check(d.attack_power(0,a.uid)==4 and s.units.back().armor==1,id)
				d.silence(0,a)
				check(d.attack_power(0,a.uid)==3,"aura cannot stick after silence")
			"field_leithanien_hall":
				for i in 5:play(d,"reserve")
				check(s.field.charge==5 and f.hp==30,id)
				s.field.left=1
				d.begin_turn()
				check(f.hp==20 and s.field.is_empty(),"expiration bypass capped")
			"field_kjerag_station":
				b.stun=true
				check(d.damage(1,b.uid,1)==2,id)
			"field_aegir_arena":
				b.hp=0
				d.settle()
				check(a.hp==7 and a.buff==1,id)
			"field_seaborn_nest":
				a.hp=2
				pass_turn(d)
				check(a.hp==3,id)
			"field_iberia_lighthouse":
				d.begin_turn()
				d.turn=1
				d.deploy("lin")
				check(s.armor==1 and b.hidden and not f.units.back().hidden,id)
			"field_minos_temple":check(d.counter_power(0,a.uid)==1,id)
			"field_rim_mine":
				a.hp=0
				d.summon(0,"op_horn").hp=0
				d.settle()
				check(s.hand==["reserve"],id)
			"field_bolivar_dossoles":
				b.hidden=false
				s.buff=1
				var before=f.deck.size()
				check(attack(d,0,b.uid) and f.deck.size()==before-1,id)
			"field_sami_forest":
				d.Extra.field_end(d,0)
				check(b.stun,id)
			"field_sargon_oasis":
				d.mark_burn(1,b.uid,2)
				check(b.burn==3,id)
			"field_siesta_street":
				play(d,"reserve")
				play(d,"reserve")
				check(s.hp==20,id)
			"field_tara_marsh":
				var weak=d.summon(1,"recruit",1)
				var guard=d.summon(1,"pub_guard")
				b.hp=0
				d.settle()
				check(weak not in f.units and guard.hp==2,id)
			"field_sweep_interrogate":
				a.hidden=true
				check(not b.hidden and d.attack_power(0,a.uid)==5,id)
			"field_babel_top":check(d.attack_power(0,a.uid)==5,id)
			"field_blacksteel_armory":
				play(d,"gear_pistol")
				check(s.gear[0].left==3,id)
				d.clear_field(0)
				check(s.gear[0].left==2,"durability capped after removal")
			"field_glasgow_gym":check(d.summon(0,"pub_guard").attacks==1,id)
			"field_karlan_hq":
				d.begin_turn()
				check("reserve" in s.hand,id)
			"field_rhine_lab":
				d.deploy("pub_guard")
				check(s.units.back().armor==2,id)
			"field_origin_battle":
				check(d.attack_power(0,a.uid)==5 and d.attack_power(1,0)==1,id)
				play(d,"field_ring")
				check(d.attack_power(0,a.uid)==3 and d.attack_power(1,0)==0,"bilateral aura replaced")
			"field_sarkaz_furnace":
				var life=b.hp
				pass_turn(d)
				check(a.hp==5 and b.hp==life-1,id)
			_:check(false,"unverified field "+id)
	check(total==30,"all fields")
	var d=table()
	play(d,"field_leithanien_hall")
	play(d,"reserve")
	play(d,"field_ring")
	check(d.sides[1].hp==30,"replacement is not expiration")

func signature_summons():
	# Operator, summon ID, display name, printed stats, keywords and number spawned.
	var cases=[
		["wang","chess_piece","棋子",2,2,["block"],1],
		["kaltsit","mon3tr","Mon3tr",3,4,["block"],1],
		["dusk","ink","小自在",1,2,[],1],
		["vigil","wolf_shadow","狼影",2,1,["rush"],1],
		["muelsyse","flow","流形",1,1,[],1],
		["op_closur","tactical_point","战术点",2,1,["rush"],1],
		["op_blkngt","slumber_beast","眠兽",1,2,["block"],1],
		["op_otter","robot_otter","机械水獭",1,2,[],1],
		["op_deepcl","tentacle","触手",1,2,[],1],
		["op_radian","santra","桑特拉",2,2,["block"],2],
		["op_folivo","mobile_camera","移动摄影仪",1,2,[],1],
		["op_morphs","carlton","卡尔顿",1,2,[],1],
		["op_necras","lament_servant","悲叹的奴仆",1,2,[],1],
		["op_bstalk","crab_guard","磐蟹护卫队",1,2,["block"],1],
		["op_mgllan","dragon_l","龙腾L",2,2,["block"],2],
		["op_kazema","paper_doll","纸偶",1,2,["block"],1],
		["op_vrdant","verdant_double","替身",1,2,["block"],1],
		["op_buddy","fang_hound","牙猎犬",1,2,["block"],1],
		["op_mitm","cherry_3","樱桃三号",1,2,["block"],1],
		["op_tecno","puppet_dancer","木偶舞者",1,2,[],1],
		["op_lasher","clockwork_bird","发条羽兽",1,2,[],1],
		["op_bena","bena_double","替身",1,2,["block"],1],
		["saileach","battle_flag","军旗",1,2,["block"],1],
		["op_ghost2","specter_double","替身",1,2,["block"],1]
	]
	for row in cases:
		var d=table()
		var s=d.sides[0]
		var owner=row[0]
		var id=row[1]
		var face=d.cards[id]
		var exits=owner in ["op_kazema","op_vrdant","op_bena","op_ghost2"]
		var source=Cards.HEROES.kaltsit if owner=="kaltsit" else d.cards[owner]
		check(row[2] in source.effect and face.name==row[2],"printed summon "+owner)
		check(face.attack==row[3] and face.health==row[4] and face.traits==row[5],"summon stats "+id)
		check(face.summon_art==id and d.cards[owner].name in face.effect.replace("\n",""),"art and origin "+id)
		if owner=="kaltsit":
			s.leader=owner
			check(skill(d),"Mon3tr from leader skill")
		else:
			if owner=="muelsyse":s.hand=["chen"]
			var target=-1
			if source.get("target","")=="unit":target=d.summon(1,"pub_guard").uid
			play(d,owner,target)
			if exits:
				check(s.units.size()==1,"only on exit "+owner)
				d.damage(0,s.units[0].uid,99)
				d.settle()
			if owner=="saileach":check(s.mana==8,"flag keeps Saileach mana")
		var summons=s.units.filter(func(u):return d.token(u))
		check(summons.size()==row[6],"number of summons "+owner)
		for u in summons:
			check(u.id==id and not d.bounce(0,u),"token identity and no recall "+id)
			check(d.has_trait(u,"block")==("block" in row[5]) and d.can_attack(0,u.uid)==("rush" in row[5]),"block and rush "+id)
			u.hp=0
		d.settle()
		check(id not in s.history.fallen,"no resurrection "+id)
	var d=table()
	play(d,"skill_swarm")
	check(d.sides[0].units.size()==2 and d.sides[0].units.all(func(u):return u.id=="recruit"),"generic recruits stay independent")
	check(d.cards.trap_mirror_guard.rule.token=="ink_stone","mirror trap keeps original blocker")

func dual_table():
	var d=table()
	var s=d.sides[0]
	s.hp=12
	s.mana=12
	s.attacks=1
	s.history.fallen=["amiya","chen"]
	s.deck=["op_horn","gear_pistol","skill_rain","skill_thorns","skill_chant","gear_map"]
	s.hand=["pub_scout","op_horn","reserve","gear_map","skill_arc","skill_rain"]
	s.gear=[{"id":"gear_pistol","left":1}]
	var a=d.summon(0,"exusiai")
	a.armor=2
	a.hp=1
	d.summon(0,"pub_scout")
	var v=d.summon(1,"hoshiguma")
	v.burn=1
	d.summon(1,"pub_guard")
	return d

func dual_leaders():
	for id in Book.LEADERS:
		var d=dual_table()
		var s=d.sides[0]
		var f=d.sides[1]
		s.leader=id
		var info=Cards.HEROES[id]
		var legal=d.moves().filter(func(m):return m.type=="skill")
		check(not legal.is_empty(),"skill ready "+id)
		if legal.is_empty():continue
		var move=legal.front()
		match info.mode:
			"ally":check(d.unit(0,move.target)!=null and move.target>0,"ally "+id)
			"unit","enemy":check(d.unit(1,move.target)!=null and move.target>0,"enemy "+id)
			_:check(move.target==Duel.NONE,"no aim "+id)
		var before=d.sides.duplicate(true)
		check(not skill(d,9999) and before==d.sides,"invalid skill aim preserves cost "+id)
		var view=d.observation(0)
		var plan=CPU.plan(view,d.cards,CPU.DANGER)
		plan.restore(plan.frontier[0])
		plan._resolve(move)
		check(before==d.sides and plan.sides[0].cd==info.cd,"independent skill projection "+id)
		check(d.act(0,move) and s.cd==info.cd and not skill(d,move.target),"skill and cooldown "+id)
		check(s.mana==plan.sides[0].mana and s.hp==plan.sides[0].hp and f.hp==plan.sides[1].hp,"leader projection resources "+id)
		var changed=false
		for i in 2:
			for key in ["units","hand","gear","armor","hp","buff","deck","history","attacks"]:
				if before[i][key]!=d.sides[i][key]:changed=true
		check(changed or s.mana!=12-info.cost,"skill must resolve a non-cost effect "+id)

func dual_equipment_and_fields():
	for row in Cards.PACK.new_gear+Cards.PACK.new_arts+Cards.PACK.new_fields:
		var d=dual_table()
		var s=d.sides[0]
		var f=d.sides[1]
		s.hand.push_front(row.id)
		var options=d.moves().filter(func(m):return m.type=="play" and m.index==0)
		check(not options.is_empty() and d.act(0,options.front()),"legal resolution "+row.id)
		if options.is_empty():continue
		match d.cards[row.id].category:
			1:
				check(s.gear.size()==2 and s.gear.back().id==row.id,"second gear "+row.id)
				d.damage(0,s.units[1].uid,1)
				d.heal(0,s.units[1].uid,1)
				play(d,"music_note",f.units[0].uid)
				check(attack(d,0,f.units[0].uid),"weapon strike "+row.id)
				if s.gear.size()>0:d.destroy_gear(0,s.gear.size()-1)
				d.settle()
			2:
				if row.get("trap",false):check(row.id in s.traps,"place "+row.id)
			3:
				check(d.field(0)==row.id and d.field_rule(0)==row.rule,"apply "+row.id)
				d.summon(0,"seaborn_larva")
				d.damage(0,s.units[1].uid,2)
				d.settle()
				pass_turn(d)
				pass_turn(d)
				d.clear_field(0)
				check(d.field_rule(0).is_empty(),"remove "+row.id)

func dual_boundaries():
	var d=table()
	var s=d.sides[0]
	var a=d.summon(0,"pub_guard")
	var hp=a.hp
	var power=d.attack_power(0,a.uid)
	play(d,"field_victoria_tower")
	var later=d.summon(0,"pub_scout")
	d.sync_auras()
	check(a.hp==hp+1 and d.attack_power(0,a.uid)==power and later.hp==3,"HP aura once, attack unchanged")
	play(d,"field_ring")
	check(a.hp==hp and d.max_health(0,later)==2,"HP aura replaced")
	s.cap=6
	s.mana=10
	play(d,"field_yan_street")
	check(s.cap==7,"temporary mana cap")
	s.field.left=1
	pass_turn(d)
	pass_turn(d)
	check(s.field.is_empty() and s.cap==7 and s.mana==7,"expiry and natural mana growth")
	s.mana=10
	play(d,"field_ursus_warship")
	var defender=d.summon(0,"hoshiguma")
	check(d.counter_power(0,defender.uid)==1,"field grants block counter")
	d.clear_field(0)
	check(d.counter_power(0,defender.uid)==0,"block counter expires")
	play(d,"field_sweep_safehouse")
	var guest=d.summon(0,"pub_scout")
	d.clear_field(0)
	s.mana=10
	play(d,"field_sweep_safehouse")
	d.damage(0,guest.uid,1)
	check(guest.hp==1,"a replacement safehouse cannot reactivate spent protection")
	d=table()
	s=d.sides[0]
	var f=d.sides[1]
	var v=d.summon(1,"hoshiguma")
	play(d,"field_leithanien_hall")
	play(d,"gear_leithanien_staff")
	var n=s.deck.size()
	hp=v.hp
	play(d,"music_note",v.uid)
	check(v.hp==hp-2 and s.field.charge==2 and s.hand.is_empty() and s.deck.size()==n,"note, staff and charge, token consumed")
	check(d.cost(0,d.cards.skill_chant)==1,"staff next active discount")
	play(d,"skill_chant")
	check(d.cost(0,d.cards.skill_chant)==2,"discount consumed once")
	d.clear_field(0,true)
	check(f.hp==24,"charge burst bypasses units only at expiry")
	d=table()
	s=d.sides[0]
	s.attacks=1
	play(d,"gear_kazimierz_lance")
	play(d,"gear_pistol")
	var victim=d.summon(1,"seaborn_larva")
	var block=d.summon(1,"pub_guard")
	check(not attack(d,0,victim.uid),"trample does not ignore block targeting")
	d.silence(1,block)
	check(attack(d,0,victim.uid) and d.sides[1].hp==26,"dual overkill is capped and bypasses")
	d=table()
	s=d.sides[0]
	v=d.summon(1,"hoshiguma")
	var stealth=d.summon(1,"lin")
	a=d.summon(0,"pub_scout")
	s.hand=["art_minos_duel","art_sweep_decap"]
	var pairs=d.moves().filter(func(m):return m.has("second"))
	check(pairs==[{"type":"play","index":0,"target":a.uid,"second":v.uid}],"duel requires exactly one ally and one visible foe")
	check(stealth.uid in d.play_targets(0,"art_sweep_decap") and stealth.uid not in d.play_targets(0,"music_note"),"any_unit can reach stealth")
	var attacks=a.attacks
	hp=v.hp
	check(d.act(0,pairs.front()) and v.hp==hp-1 and a.attacks==attacks,"forced duel does not use action")
	d=table()
	s=d.sides[0]
	s.armor=4
	s.attacks=1
	a=d.summon(0,"pub_guard")
	v=d.summon(1,"hoshiguma")
	play(d,"field_babel_top")
	play(d,"gear_babel_civ")
	check(attack(d,0,v.uid) and s.hp==28 and s.armor==4 and a.buff==1,"weapon self-loss triggers Babel")
	s.mana=10
	play(d,"art_babel_forge",v.uid)
	check(s.hp==24 and s.armor==4 and a.buff==2 and d.unit(1,v.uid)==null,"forge self-loss triggers Babel")
	d=table()
	s=d.sides[0]
	s.hand=["reserve","op_horn","op_horn"]
	d.R.discount(s,2,2)
	d.R.pop(s,0)
	check(d.cost(0,d.cards.op_horn,0)-d.cost(0,d.cards.op_horn,1)==2,"identical cards retain individual reductions")
	s.hand=[]
	s.discounts={}
	play(d,"art_karlan_hire")
	var merc=s.units.front()
	check(merc.id=="snow_merc" and s.mana==0 and d.attack_power(0,merc.uid)==5 and merc.hp==5 and d.has_trait(merc,"block") and not d.bounce(0,merc),"spend all, mercenary cap, no token recall")
	d=table()
	a=d.summon(0,"pub_guard")
	play(d,"art_hunter_undying",a.uid)
	d.damage(0,a.uid,99)
	check(a.hp==1 and a.attacks==1,"temporary death prevention")
	pass_turn(d)
	d.damage(0,a.uid,1)
	d.settle()
	check(d.unit(0,a.uid)==null,"death prevention expires with turn")

func dual_traps():
	var d=table()
	var a=d.summon(0,"pub_scout")
	var v=d.summon(1,"pub_guard")
	d.sides[1].traps=["trap_higashi_cicada","skill_thorns"]
	check(attack(d,a.uid,v.uid) and v.hidden and a.stun and d.sides[1].traps==["skill_thorns"],"cicada cancels the entire attack chain")
	d=table()
	var f=d.sides[1]
	f.traps=["trap_siracusa_pack","skill_thorns"]
	a=d.summon(0,"pub_scout")
	check(attack(d,a.uid,0) and f.units.front().id=="wolf_shadow" and f.traps==["skill_thorns"] and f.hp==30,"wolf kills attacker before combat")
	d=table()
	f=d.sides[1]
	f.traps=["trap_siracusa_pack"]
	a=d.summon(0,"hoshiguma")
	play(d,"skill_chant")
	check(f.traps.is_empty() and a.stun and f.units.front().id=="wolf_shadow","wolf triggers on active art")
	d=table()
	f=d.sides[1]
	f.traps=["trap_kjerag_mist"]
	a=d.summon(0,"chen")
	var second=d.summon(0,"exusiai")
	var weak=d.summon(0,"pub_scout")
	check(attack(d,weak.uid,0) and a.stopped and second.stun and f.armor==1,"mist selects two strongest and shields before incoming hit")
	d=table()
	f=d.sides[1]
	f.traps=["trap_bolivar_escort"]
	d.draw(0)
	check(d.sides[0].hand.size()==3 and d.cost(0,d.cards.skill_chant)==3 and f.traps.is_empty(),"escort adds two draws and taxes first play")
	play(d,"skill_chant")
	check(d.cost(0,d.cards.skill_chant)==2,"tax consumed")
	d=table()
	f=d.sides[1]
	f.traps=["trap_sargon_venom"]
	a=d.summon(0,"hoshiguma")
	a.burn=1
	var hp=a.hp
	play(d,"pub_guard")
	check(a.hp==hp-2 and a.burn==2 and d.sides[0].units.back().burn==2 and f.traps.is_empty(),"venom on deployment")
	d=table()
	f=d.sides[1]
	f.traps=["trap_sargon_venom"]
	a=d.summon(0,"pub_scout")
	check(attack(d,a.uid,0) and a.burn==2 and f.traps.is_empty(),"venom on attack")
	d=table()
	f=d.sides[1]
	f.traps=["trap_tara_undying"]
	a=d.summon(0,"pub_scout")
	v=d.summon(1,"seaborn_larva")
	d.damage(1,v.uid,1)
	d.settle()
	check(f.units.is_empty() and f.traps.size()==1,"no token revival")
	v=d.summon(1,"chen")
	d.damage(1,v.uid,20)
	d.settle()
	d.settle()
	check(f.units.size()==1 and f.units[0].uid!=v.uid and f.units[0].hp==2 and f.units[0].armor==2 and f.history.fallen.is_empty() and a.hp==1,"single-use revival and area damage")
	for id in ["skill_rain","skill_chant"]:
		d=table()
		f=d.sides[1]
		v=d.summon(1,"pub_guard")
		f.traps=["trap_sweep_wiretap"]
		play(d,id)
		check(f.traps.is_empty() and v.hidden and f.hand.size()==2 and d.sides[0].hand.is_empty() and d.sides[0].traps.is_empty(),"wiretap cancels "+id)


func _initialize():
	dual_leaders()
	dual_equipment_and_fields()
	dual_boundaries()
	dual_traps()
	signature_summons()
	expansion_operators()
	expansion_traps()
	expansion_arts()
	expansion_fields()
	counters()
	protection_and_burn()
	equipment()
	trap_queue()
	resurrection()
	passives()
	chosen_targets()
	projections()
	opening_response()
	supply_and_privacy()
	print("Crossline mechanics: %d checks, %d failed"%[checks,failures])
	quit(int(failures>0))
