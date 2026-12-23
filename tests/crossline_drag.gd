extends "res://tests/crossline.gd"
## Exercise the actual terminal routing. Each fixture uses an in-memory deck.
var t
var d
var me
var foe

func fixture(cards):
	t.open(g,87)
	click(t.START_BOX)
	d=t.duel
	d.turn=0
	me=d.sides[0]
	foe=d.sides[1]
	me.hand=cards.duplicate()
	me.mana=10
	me.cap=10
	t.reset_input()
	t.refresh_moves()

func hand(i=0):
	return t.row_box(t.HAND_ROW,i)

func drag_mouse(from,to):
	mouse(from,true)
	point(to)
	mouse(to,false)

func placement():
	for id in ["gear_pistol","field_ring"]:
		fixture([id])
		var card=hand()
		var target=t.slot(t.GEAR if id=="gear_pistol" else t.FIELD,0)
		var copy=d.sides.duplicate(true)
		click(card)
		check(t.placing() and not t.show_use(),"drop required "+id)
		click(target)
		check(copy==d.sides,"a click on the slot cannot play "+id)
		key(KEY_ESCAPE)
		click(card)
		click(card)
		check(copy==d.sides,"double click cannot play "+id)
		mouse(card.get_center(),true)
		point(card.get_center()+Vector2(3,-3))
		check(not t.dragging,"micro-motion stays a click")
		mouse(card.get_center(),false)
		if t.selected!=t.NONE:key(KEY_ESCAPE)
		for invalid in [card.get_center()+Vector2(-20,-10),t.USE_BOX.get_center(),t.lane(1).get_center(),t.leader_box(1).get_center(),Vector2(8,703),Vector2(575,332),t.BUTTON.get_center()]:
			drag_mouse(card.get_center(),invalid)
			check(d.sides==copy and t.selected==t.NONE and d.turn==0,"no payment outside our half "+str(invalid))
		touch(card.get_center(),true)
		touch(target.get_center(),false,1,true)
		check(d.sides==copy and t.pointer_id==-99,"touch canceled")
		mouse(card.get_center(),true)
		point(t.lane(0).get_center())
		check(t.dragging and t.lit(Vector3i(t.GEAR if id=="gear_pistol" else t.FIELD,0,0)),"drop highlights the destination")
		terminal.reset_pointer()
		mouse(target.get_center(),false)
		check(copy==d.sides and t.pointer_id==-99,"focus loss or stale release")
		# Fast release with no motion event. Ignore the second finger.
		touch(card.get_center(),true,3)
		touch(t.lane(0).get_center(),true,4)
		touch(t.lane(0).get_center(),false,4)
		check(d.sides==copy and t.pointer_id==3,"second finger does not release")
		touch(t.lane(0).get_center(),false,3)
		check(me.hand.is_empty() and me.mana==10-d.cards[id].cost and me.history.round.plays==1,"one payment on lane drop")
		check((me.gear.size()==1 and me.gear[0].id==id) if id=="gear_pistol" else d.field(0)==id,"correct automatic slot")
		fixture([id])
		key(KEY_ENTER)
		check(me.mana==10 and t.hover.x in [t.GEAR,t.FIELD],"keyboard moves focus to slot")
		key(KEY_ENTER)
		check(me.hand.is_empty() and me.history.round.plays==1,"keyboard explicit confirmation")
	fixture(["field_city","field_ring","gear_pistol"])
	var ally=d.summon(0,"pub_guard")
	t.refresh_moves()
	drag_mouse(hand().get_center(),t.unit_box(0,ally.uid).get_center())
	check(d.field(0)=="field_city" and d.attack_power(0,ally.uid)==2,"drop over own fighter")
	swipe(hand().get_center(),Vector2(492,522))
	check(d.field(0)=="field_ring" and d.attack_power(0,ally.uid)==1 and me.field.left==3,"new field replaces old in board gap")
	drag_mouse(hand().get_center(),t.leader_box(0).get_center())
	check(me.gear[0].id=="gear_pistol" and me.mana==4,"equip leader from hand")
	fixture(["gear_scepter"])
	me.mana=3
	t.refresh_moves()
	swipe(hand().get_center(),t.lane(0).get_center())
	check(me.mana==3 and me.hand.size()==1 and me.gear.is_empty() and "费用不足" in t.note,"insufficient mana")
	fixture(["gear_drill","field_ring"])
	for i in 22:me.hand.append("gear_pistol")
	t.refresh_moves()
	swipe(hand(4).get_center(),hand(1).get_center())
	check(t.scroll[t.HAND_ROW]>0 and me.hand.size()==24 and me.mana==10,"horizontal scrolling is not a drop")

func feedback():
	fixture(["field_city","gear_mask","gear_pistol"])
	g.smooth_camera=true
	var from=hand().get_center()
	mouse(from,true)
	point(t.lane(0).get_center())
	var preview=t.drag_box()
	check(t.placing() and "松开" in t.prompt(),"valid drop prompt")
	mouse(t.lane(0).get_center(),false)
	check(t.snap.from==preview and t.snap.to==t.slot(t.FIELD,0) and t.flight.is_empty(),"field lands from release position not hand")
	t.tick(g,.04)
	check(t.snap.time>0 and t.snap.time<t.SNAP_SECONDS,"glide advances")
	from=hand().get_center()
	mouse(from,true)
	check(t.snap.is_empty(),"new press interrupts previous animation")
	point(t.lane(1).get_center())
	mouse(t.lane(1).get_center(),false)
	check(t.snap.to==hand() and t.snap.card=="gear_mask" and me.gear.is_empty(),"bad drop springs back")
	t.tick(g,t.SNAP_SECONDS)
	check(t.snap.is_empty(),"return animation finishes")
	swipe(from,t.SKILL_BOX.get_center())
	check(t.snap.to==t.slot(t.GEAR,0,0) and me.gear[0].id=="gear_mask" and me.cd==0,"drop on friendly control equips without activating skill")
	g.smooth_camera=false
	swipe(hand().get_center(),t.lane(0).get_center())
	check(t.snap.is_empty() and me.gear[1].id=="gear_pistol","reduced motion changes no game rules")
	g.smooth_camera=true
	fixture(["gear_scope"])
	me.gear=[{"id":"gear_mask","left":1},{"id":"gear_drill","left":2}]
	t.refresh_moves()
	var waiting=hand()
	swipe(waiting.get_center(),t.lane(0).get_center())
	check(t.replacing and t.snap.is_empty(),"wait for slot before animating a replacement")
	swipe(t.slot(t.GEAR,0,0).get_center(),t.slot(t.GEAR,0,1).get_center())
	check(t.snap.from==waiting and t.snap.to==t.slot(t.GEAR,0,1) and t.flight.is_empty(),"confirmed gear glides to the chosen slot")
	check(me.gear[1].id=="gear_scope" and me.gear[0].id=="gear_mask" and me.mana==8,"confirm at released replacement despite drift")
	fixture(["gear_pistol","field_ring"])
	for i in 24:d.summon(0,"ink")
	t.refresh_moves()
	for step in [1,-1]:
		var arrow=t.arrow_box(0,step).get_center()
		var old_scroll=t.scroll[0]
		var before=me.mana
		check(t.hit(arrow).x in [t.NEXT,t.PREVIOUS],"crowded row arrows work normally")
		swipe(hand().get_center(),arrow)
		check(t.scroll[0]==old_scroll and me.mana==before-2,"over an arrow, drop without paging")
		if step==1:t.row_scroll(0,1)
	check(me.gear[0].id=="gear_pistol" and d.field(0)=="field_ring","arrows accept both types")
	fixture(["skill_convert"])
	var a=d.summon(0,"nian")
	a.armor=3
	t.refresh_moves()
	swipe(hand().get_center(),t.lane(0).get_center())
	var aim=t.unit_box(0,a.uid).get_center()
	swipe(aim,aim+Vector2(16,12))
	check(me.hand.is_empty() and a.armor==0 and d.attack_power(0,a.uid)==6,"finger drift while confirming ally does not start attack")

func replacements():
	for slot in 2:
		fixture(["gear_tactical_shield"])
		me.gear=[{"id":"gear_drill","left":1},{"id":"gear_pistol","left":2}]
		t.refresh_moves()
		var saved=d.sides.duplicate(true)
		var target=t.slot(t.GEAR,0,slot)
		swipe(hand().get_center(),t.lane(0).get_center())
		check(t.replacing and not t.show_use() and saved==d.sides,"full gear waits for a slot")
		tap(t.USE_BOX)
		check(not t.replacing and saved==d.sides,"no charge on cancellation")
		if slot==0:
			drag_mouse(hand().get_center(),t.lane(0).get_center())
			click(target)
		else:
			mouse(hand().get_center(),true)
			point(target.get_center())
			check("“手铳”" in t.prompt(),"hover names the replacement")
			mouse(target.get_center(),false)
		check(me.gear[slot].id=="gear_tactical_shield" and me.gear[1-slot]==saved[0].gear[1-slot],"only requested gear changes")
		check(me.mana==7 and me.armor==3 and me.hand.is_empty() and me.deck==saved[0].deck,"replacement is not destruction")
	fixture(["gear_pistol"])
	me.gear=[{"id":"gear_mask","left":1},{"id":"gear_map","left":1}]
	t.refresh_moves()
	key(KEY_ENTER)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(me.gear[1].id=="gear_pistol" and me.gear[0].id=="gear_mask","keyboard replaces second slot")

func targeting():
	fixture(["lumen","skill_convert","pallas"])
	var ally=d.summon(0,"chen")
	ally.hp=1
	ally.burn=2
	ally.stopped=true
	ally.armor=2
	var enemy=d.summon(1,"swire")
	t.refresh_moves()
	swipe(hand().get_center(),Vector2(102,405))
	check(t.aiming and me.mana==10,"drop targeted unit in empty space to aim")
	click(t.unit_box(1,enemy.uid))
	check(t.aiming and me.hand.size()==3,"no healing enemy")
	click(t.unit_box(0,ally.uid))
	check(ally.hp==3 and not ally.stopped and ally.burn==0,"healing uses own unit ID")
	swipe(hand().get_center(),t.lane(0).get_center())
	check(t.aiming and me.mana==7 and t.stops()[0].y==0,"convert requires friendly selection")
	tap(t.unit_box(0,ally.uid))
	check(ally.armor==0 and d.attack_power(0,ally.uid)==7,"shield converts on confirmation")
	drag_mouse(hand().get_center(),t.unit_box(0,ally.uid).get_center())
	check(ally.hp==4 and ally.armor==2 and me.mana==1 and me.hand.is_empty(),"buff by direct friendly drop")
	for count in [1,2]:
		fixture(["passenger"])
		var a=d.summon(1,"amiya")
		var z=d.summon(1,"nian")
		var hidden=d.summon(1,"lin")
		t.refresh_moves()
		click(hand())
		click(t.unit_box(1,a.uid))
		check(t.first_target==a.uid and me.mana==10 and a.burn==0,"first mark unpaid")
		click(t.unit_box(1,a.uid))
		check(t.first_target==a.uid and me.mana==10,"cannot choose same unit twice")
		click(t.unit_box(1,hidden.uid))
		check(t.first_target==a.uid and me.mana==10,"second mark also respects stealth")
		key(KEY_ESCAPE)
		check(me.hand==["passenger"] and me.mana==10 and a.burn==0,"cancel pair without cost")
		if count==1:
			swipe(hand().get_center(),t.unit_box(1,a.uid).get_center())
			tap(t.USE_BOX)
		else:
			for i in 3:key(KEY_ENTER)
		check(a.burn==2 and z.burn==2*(count-1) and hidden.burn==0 and me.mana==5 and me.hand.is_empty(),"apply distinct marks once "+str(count))

	fixture(["skill_titan_infusion"])
	var sacrifice=d.summon(0,"op_utage")
	var receiver=d.summon(0,"op_horn")
	t.refresh_moves()
	swipe(hand().get_center(),t.lane(0).get_center())
	tap(t.unit_box(0,sacrifice.uid))
	check(t.first_target==sacrifice.uid and not t.show_use() and me.mana==10,"sacrifice requires second confirmation")
	tap(t.USE_BOX)
	check(me.units.size()==2 and t.selected==t.NONE and me.mana==10,"cancel pair without payment")
	swipe(hand().get_center(),t.lane(0).get_center())
	tap(t.unit_box(0,sacrifice.uid))
	tap(t.unit_box(0,receiver.uid))
	check(me.units.size()==1 and receiver.hp==9 and receiver.armor==2 and me.hand.is_empty(),"two targets committed atomically")

func deck_ui():
	b.book.read("")
	menu.edit_deck(g)
	for id in ["wang","texas","amiya","pub_scout"]:
		var index=b.available.find(id)
		b.choose_card(index)
		click(b.card_box(index))
	check(b.book.draft==["wang","texas","amiya","pub_scout"] and "炎 + 叙拉古" in b.roster and "2/2" in b.roster,"visible faction tally ignores two universal groups")
	for id in ["wang","exusiai"]:
		var index=b.available.find(id)
		b.choose_card(index)
		click(b.card_box(index))
		check(b.book.draft.size()==4 and ("核心" if id=="wang" else "阵营") in b.message,"constructive rejection "+id)
	b.filter=1
	b.refresh()
	check("wang" not in b.available and "exusiai" not in b.available and "amiya" in b.available,"available filter agrees with limits")
	b.book.discard()
	b.back(g)
	for invalid in ["wang","texas"]:
		var original=t.Samples.PRESET.duplicate()
		original[0]=invalid
		b.book.draft=original.duplicate()
		check(b.book.write_slot(0,"老卡组"),"can keep non-compliant draft")
		menu.edit_deck(g)
		check(("核心" if invalid=="wang" else "阵营") in b.restriction and b.book.draft==original,"editor names problem without clearing draft")
		b.back(g)
		menu.prepare_match(g)
		t.open(g,59)
		check(t.preset and t.fallback_reason==b.book.play_issue(original) and t.deck_name=="示范卡组","battle carries warning for old slot")
		var actual=t.duel.sides[0].deck+t.duel.sides[0].hand
		var expected=t.Samples.PRESET.duplicate()
		actual.sort()
		expected.sort()
		check(actual==expected and b.book.current.cards==original and b.book.draft==original and b.book.current.name=="老卡组","one-match fallback never replaces unsaved or stored cards")
	b.book.read("")

func trap_animation():
	var fx=t.trap_fx
	var play={"type":"play","index":0,"target":-1}
	fixture(["skill_thorns","skill_sweep"])
	t.commit(g,play)
	check(me.traps==["skill_thorns"] and not fx.active(),"placement never reveals")
	foe.traps=["skill_rain"]
	t.commit(g,play)
	check(foe.traps.is_empty() and not fx.active() and not d.events.any(func(e):return e.has("trap_id")),"discard never reveals")

	fixture(["hoshiguma"])
	foe.traps=["skill_thorns","trap_flame_mine","trap_ambush_shot"]
	t.commit(g,play)
	check(fx.queue.size()==2 and foe.traps==["skill_thorns"],"one effect per actual response")
	check(fx.queue[0].card==d.cards.trap_flame_mine and fx.queue[0].box==t.slot(t.TRAP,1,1),"first reveal lifts from original slot")
	check(fx.slots[1]==["back","","back"] and not d.observation(0).seats[1].has("traps"),"pending enemy traps stay concealed")
	var snapshot=d.sides.duplicate(true)
	t.tick(g,fx.DURATION+.01)
	check(fx.queue.size()==1 and fx.queue[0].card==d.cards.trap_ambush_shot and fx.queue[0].box==t.slot(t.TRAP,1,2),"second reveal survives compaction")
	check(fx.slots[1]==["back","",""] and fx.age<.02,"only untouched slots remain")
	t.tick(g,fx.DURATION)
	check(d.sides==snapshot and not fx.active() and fx.sprite==null,"animation does not repeat gameplay or retain the surface")

	fixture(["skill_sweep"])
	me.traps=["skill_rain","trap_ambush_shot"]
	d.turn=1
	foe.hand=["pub_scout"]
	foe.mana=10
	t.commit(g,play)
	check(fx.queue.size()==1 and fx.queue[0].box==t.slot(t.TRAP,0,0) and me.traps==["trap_ambush_shot"],"own reveal and no phantom response to a defeated target")
	snapshot=d.sides.duplicate(true)
	t.tick(g,fx.IGNITION+.01)
	check(snapshot==d.sides and d.turn==1 and fx.active(),"AI waits for the burn before acting")
	t.back(g)
	check(not fx.active() and t.confirm_exit,"exit dialog clears pending animation")
	t.back(g)

	fixture(["skill_chant"])
	foe.traps=["skill_shadow"]
	g.smooth_camera=false
	t.commit(g,play)
	check(foe.traps.is_empty() and me.hand.is_empty() and not fx.active(),"reduced motion still resolves the counter")
	g.smooth_camera=true
	fixture(["skill_chant"])
	foe.traps=["skill_shadow"]
	t.commit(g,play)
	check(fx.active(),"original trap joins same queue")
	t.tick(g,.1)
	g.smooth_camera=false
	t.tick(g,.02)
	check(not fx.active(),"turning off motion ends ongoing reveal")
	g.smooth_camera=true

	fixture(["skill_chant"])
	me.hp=2
	foe.field={"id":"field_volsinii","left":3}
	foe.traps=["skill_shadow"]
	t.commit(g,play)
	check(d.winner==1 and fx.active() and t.logged,"winning trap still plays after result is recorded")
	t.tick(g,.27)
	check(fx.age>.26,"winning animation continues to advance")
	click(t.RESULT_AGAIN)
	check(not fx.active() and not d.opening and d.winner==1,"skip does not accidentally activate hidden rematch")
	t.open(g,87)
	check(d.opening and not fx.active(),"rematch starts clean")

func combat_feedback():
	var fx=t.unit_fx
	var play={"type":"play","index":0,"target":-1}
	fixture(["op_rope"])
	var target=d.summon(1,"amiya")
	var guard=d.summon(1,"hoshiguma")
	var start=t.unit_box(1,target.uid)
	var old_guard=t.unit_box(1,guard.uid)
	var slot=foe.hand.size()
	t.commit(g,{"type":"play","index":0,"target":target.uid})
	check(foe.hand.back()=="amiya" and foe.history.fallen.is_empty() and fx.leaving.size()==1,"specialist returns one card without killing it")
	var item=fx.leaving.front()
	check(item.uid==target.uid and item.hand==slot and item.box==start and item.to==t.back_box(slot+1,slot),"knockback uses original seat and correct opposing hand slot")
	check(fx.hits.is_empty() and fx.in_transit(1,slot) and not fx.in_transit(0,slot),"no damage or duplicate hand card during flight")
	t.tick(g,.32)
	check(fx.box(1,guard.uid,t.unit_box(1,guard.uid))==old_guard,"survivor holds lane until return clears it")
	t.tick(g,.3)
	check(not fx.in_transit(1,slot),"face-down card lands")
	t.tick(g,.15)
	check(not fx.active() and not fx.row_busy(1),"return releases its sprite and lane")

	fixture(["wang"])
	var dead=[d.summon(1,"exusiai"),d.summon(1,"ink"),d.summon(1,"ink")]
	guard=d.summon(1,"hoshiguma")
	var boxes={}
	for u in dead:boxes[u.uid]=t.unit_box(1,u.uid)
	old_guard=t.unit_box(1,guard.uid)
	t.commit(g,play)
	check(fx.leaving.size()==3 and foe.units==[guard] and guard.hp==8,"one operator and two identical summons burn simultaneously")
	for gone in fx.leaving:
		check(gone.hand<0 and gone.box==boxes[gone.uid] and gone.card.health==0,"each casualty keeps the original rectangle and shows zero HP")
		boxes.erase(gone.uid)
	var resolved=d.sides.duplicate(true)
	t.tick(g,.02)
	check(fx.offset(1,guard.uid)!=Vector2.ZERO and fx.hp_color(1,guard.uid)==fx.RED and fx.offset(0,guard.uid)==Vector2.ZERO,"hit recoils and only the damaged seat is red")
	t.tick(g,.34)
	check(fx.offset(1,guard.uid)==Vector2.ZERO and fx.hp_color(1,guard.uid).g>fx.RED.g and fx.hp_color(1,guard.uid).g<1,"shake settles before HP fades through pink")
	check(fx.box(1,guard.uid,t.unit_box(1,guard.uid))==old_guard and t.hit(old_guard.get_center()).z==guard.uid,"survivor visible and inspectable in its original slot while neighbors burn")
	t.tick(g,.19)
	check(fx.hp_color(1,guard.uid)==Color.WHITE,"surviving health is white before cleanup")
	t.tick(g,.22)
	check(not fx.active() and d.sides==resolved and d.cards.ink.health==2,"cleanup does not replay effects or alter the catalog")

	fixture(["skill_arc"])
	guard=d.summon(1,"hoshiguma")
	guard.armor=5
	t.commit(g,{"type":"play","index":0,"target":guard.uid})
	t.tick(g,.02)
	check(guard.armor==2 and guard.hp==10 and fx.hp_color(1,guard.uid)==Color.WHITE and fx.offset(1,guard.uid)!=Vector2.ZERO,"armor absorbs an impact without a false HP flash")
	key(KEY_TAB)
	check(not fx.active(),"keyboard can dismiss impact immediately")
	fixture(["skill_overload"])
	t.commit(g,{"type":"play","index":0,"target":0})
	check(foe.hp==26 and fx.hp_color(1,0)==fx.RED and fx.hp_color(0,0)==Color.WHITE,"leader HP feedback is per side")
	t.tick(g,.55)
	check(fx.hp_color(1,0)==Color.WHITE and fx.offset(1,0)==Vector2.ZERO,"leader recovers")
	fixture(["pub_scout"])
	foe.traps=["skill_rain"]
	t.commit(g,play)
	check(t.trap_fx.active() and fx.waiting and fx.row_busy(0) and fx.leaving[0].card.health>0,"a deployment casualty waits at its printed HP until the trap resolves")
	t.tick(g,t.trap_fx.DURATION+.04)
	check(not t.trap_fx.active() and not fx.waiting and fx.leaving[0].card.health==0 and is_equal_approx(fx.age,.04),"trap time carries into the hit and burn")
	t.back(g)
	check(not fx.active() and t.confirm_exit,"exit discards death sprites")
	t.back(g)

	fixture(["zima"])
	foe.traps=["skill_rain","skill_vendetta"]
	t.commit(g,play)
	check(fx.waiting and fx.in_transit(0,0) and me.hand==["zima"],"damaged deployment bounces only once")
	t.tick(g,t.trap_fx.DURATION*2+.05)
	check(not fx.waiting and fx.leaving[0].to==hand() and fx.leaving[0].card.health==d.cards.zima.health-4,"two traps then a damaged return into the player's hand")
	t.tick(g,.8)
	check(not fx.active() and me.history.fallen.is_empty(),"no phantom death on return")

	fixture([])
	var attacker=d.summon(0,"chen")
	target=d.summon(1,"chen")
	t.commit(g,{"type":"attack","source":attacker.uid,"target":target.uid})
	check(fx.leaving.size()==2 and fx.row_busy(0) and fx.row_busy(1) and me.units.is_empty() and foe.units.is_empty(),"mutual defeat burns in both lanes")
	fixture([])
	attacker=d.summon(0,"chen")
	target=d.summon(1,"ink")
	foe.traps=["trap_blood_debt"]
	t.commit(g,{"type":"attack","source":attacker.uid,"target":target.uid})
	check(fx.waiting and fx.leaving.size()==2 and me.history.fallen.is_empty(),"execution burns without invoking on-exit triggers")
	g.smooth_camera=false
	t.tick(g,.01)
	check(not fx.active() and not t.trap_fx.active(),"disabling motion clears both stages")
	fixture(["wang"])
	d.summon(1,"ink")
	t.commit(g,play)
	check(foe.units.is_empty() and not fx.active() and t.anim_time==0,"reduced motion resolves lethal damage immediately")
	g.smooth_camera=true

func status_details():
	fixture(["skill_blizzard","skill_overload"])
	var panel=t.panel
	var guard=d.summon(1,"hoshiguma")
	d.silence(1,guard)
	d.mark_burn(1,guard.uid,3)
	d.stasis(1,guard)
	d.shield(1,guard,4)
	d.grow(1,guard,2,1)
	d.boost(1,guard,-1)
	var token=d.summon(0,"ink")
	token.stopped=true
	t.refresh_moves()
	var snapshot=d.sides.duplicate(true)
	var enemy=t.unit_box(1,guard.uid)
	tap(enemy)
	check(t.inspecting() and panel.pinned and panel.focus.z==guard.uid and panel.top==0,"tap pins a public fighter UID at the top")
	var info=str(panel.rows)
	check("沉默" in info and "下个己方回合" in info and "灼烧  3" in info and "护盾  4" in info,"show simultaneous statuses with correct values and duration")
	check("阻挡" not in info and "临时攻击  -1" in info and "属性变化" in info,"silenced traits stay absent while new modifiers remain visible")
	point(Vector2(1017,192))
	point(panel.BOX.get_center())
	mouse(panel.BOX.get_center(),true,MOUSE_BUTTON_WHEEL_DOWN)
	check(panel.top>0 and panel.focus.z==guard.uid and t.scroll==[0,0,0],"scroll the detail without moving a lane")
	key(KEY_PAGEUP)
	check(panel.top==0,"page up clamps")
	key(KEY_PAGEDOWN)
	check(panel.top==panel.PAGE,"page down skips the face")
	var thumb=panel.thumb()
	drag_mouse(thumb.get_center(),thumb.get_center()+Vector2(0,240))
	check(panel.top==panel.limit and panel.finger==-99 and not t.dragging,"scroll thumb reaches last effect without dragging a card")
	var button=Rect2(1061,329,182,35)
	tap(button)
	check(panel.top==0,"footer returns to artwork")
	swipe(Vector2(1090,270),Vector2(1090,80))
	check(panel.top==190 and d.sides==snapshot and t.selected==t.NONE,"touch scroll never spends a card or commits an attack")
	touch(Vector2(1140,232),true)
	touch(t.BUTTON.get_center(),true,2)
	touch(t.BUTTON.get_center(),false,2)
	touch(Vector2(1140,190),false,1,true)
	check(panel.top==190 and panel.finger==-99 and d.turn==0,"cancelled scroll and multi-touch cannot end the turn")
	tap(t.unit_box(0,token.uid))
	check(panel.top==0 and "召唤物" in str(panel.rows) and "本回合" in str(panel.rows),"target change resets scroll and shows current-turn stasis on a summon")
	tap(t.leader_box(1))
	foe.history.frozen=true
	foe.burn=2
	panel.refresh(d)
	check(panel.focus.z==0 and "下个己方回合" in str(panel.rows) and "灼烧  2" in str(panel.rows) and "主战保护" in str(panel.rows),"leader uses actual frozen, burn and protection flags")
	foe.history.erase("frozen")
	foe.burn=0
	panel.refresh(d)
	check("冻结" not in str(panel.rows) and "灼烧" not in str(panel.rows),"expired effects disappear from the same panel")
	tap(hand())
	tap(button)
	check(panel.keyword_id=="skill_blizzard" and "冻结" in str(panel.rows) and panel.top>0 and me.mana==10 and t.selected.x==t.HAND,"inspect printed skill keywords without playing the card")
	key(KEY_ESCAPE)
	check(not panel.active() and not t.inspecting(),"cancel clears pinned focus")
	tap(t.slot(t.TRAP,1))
	check(not panel.active() and not t.inspecting(),"private trap slot cannot be inspected")
	tap(enemy)
	t.commit(g,{"type":"play","index":1,"target":guard.uid})
	check(not panel.active() and not t.inspecting(),"an action clears a pinned panel")

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.pref_enabled=false
	g.muted=true
	terminal=g.terminal
	menu=terminal.crossline
	t=menu.battle
	b=menu.builder
	b.book.read("")
	menu.records.read("")
	menu.enter(g)
	deck_ui()
	for mobile in [false,true]:
		g.touch.enabled=mobile
		g.touch.margin=Vector2(118,29) if mobile else Vector2.ZERO
		placement()
		feedback()
		replacements()
		targeting()
		trap_animation()
		combat_feedback()
		status_details()
	print("Crossline drag assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
