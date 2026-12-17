extends SceneTree

const Record=preload("res://scripts/cc_data.gd")
const Fixture=preload("res://tests/cc_sample.gd")
var g
var checks=0
var failures=0

func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func key(code):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=code
	g._input(ev)

func mouse(p,pressed,button=MOUSE_BUTTON_LEFT):
	var ev=InputEventMouseButton.new()
	ev.position=p
	ev.button_index=button
	ev.pressed=pressed
	g._input(ev)

func click(p):
	mouse(p,true)
	mouse(p,false)

func finger(p,pressed):
	var ev=InputEventScreenTouch.new()
	ev.index=0
	ev.position=p
	ev.pressed=pressed
	g._input(ev)

func tap(p):
	finger(p,true)
	finger(p,false)

func to_gate(slot):
	check(g.state=="select" and g.hall==g.Halls.HOME,"title opens cabin before modes")
	for i in 2:
		key(KEY_D)
		g._process(0.5)
	key(slot)
	key(KEY_ENTER)
	check(g.state=="deck" and g.hall=="siracusa","operator chosen before contract")
	g.deck_pos=Vector2(640,265)
	key(KEY_E)
	check(g.state=="terminal" and not g.replace_prompt,"gate before save warning")

func move(p):
	var ev=InputEventMouseMotion.new()
	ev.position=p
	g._input(ev)

func live_contract():
	var cc=g.cc
	var u=g.terminal
	var prices=[10,15,20,25,10,15,20,25,10,20,30,15,30,5,10,15,20,30,20,5,10,15,5,10,15,5,10,15]
	var effects=[0.35,0.60,0.85,1.10,0.25,0.5,0.75,1.0,0.05,0.10,0.15,2,1,0.05,0.10,0.15,0.20,1,2,0.10,0.15,0.20,0.05,0.10,0.15,0.05,0.10,0.15]
	var keys=["life","def_pct","atk","armor","res","last","damage","cooldown","rate","spd"]
	check(cc.starts==[0,4,8,11,13,17,18,19,22,25] and cc.score(-1,true)==435,"ten variable-length lines")
	for i in prices.size():
		var row=cc.group_of[i]
		u.node=i
		u.reveal(g)
		var p=u.position_of(g,i)
		check(u.TREE.has_point(p) and u.hit(g,p)==i,"all ranks clickable "+str(i))
		click(p)
		check(cc.selected.size()==1 and cc.score()==prices[i] and cc.score(row)==prices[i],"standalone points "+str(i))
		var modifier="armor_lock" if i==12 else keys[row]
		check(is_equal_approx(cc.terms[i][4].get(modifier,-1),effects[i]),"individual modifier "+str(i))
		tap(p)
		check(cc.selected.is_empty(),"independent cancellation "+str(i))
	u.pan=0
	tap(u.position_of(g,0))
	key(KEY_D)
	key(KEY_D)
	key(KEY_ENTER)
	check(cc.score()==30 and cc.selected.has(0) and not cc.selected.has(1) and cc.selected.has(2),"skip tier II")
	click(u.position_of(g,0))
	check(cc.score()==20 and cc.selected.has(2),"no cascade")
	tap(u.position_of(g,0))
	tap(u.position_of(g,17))
	click(u.ACTION.get_center())
	check(g.hp==1 and g.max_hp==1 and g.armor==g.D.ARMOR[g.selected],"one HP preserves armor")
	check(g.enemies[0].max==7040 and g.enemies[1].max==407 and cc.final_score==60,"additive 120 percent")
	cc.toggle(1)
	check(cc.score()==60,"selection frozen during battle")
	g.start_run(g.selected,true)
	check(g.enemies[0].max==7040 and g.max_hp==1,"retry recalculates from base")
	cc.finish(false)
	u.show_page(g,"cc_tree")
	cc.selected.clear()
	click(u.position_of(g,7))
	key(KEY_DOWN)
	check(u.node==10,"tier IV clamps to III")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_DOWN)
	check(u.node==17,"vertical navigation through single rank")
	key(KEY_DOWN)
	check(u.node==18,"single damage term")
	for j in 3:key(KEY_DOWN)
	check(u.node==25 and u.pan==u.pan_limit(g),"reach last penalty")
	for i in prices.size():
		u.node=i
		u.reveal(g)
		if not cc.selected.has(i):tap(u.position_of(g,i))
	check(cc.score()==435 and cc.selected.size()==28 and u.limit(g)>0,"live total")
	check(cc.display_value(0)=="+290%" and cc.display_value(7)=="+45%" and cc.display_value(3)=="-2 / 不恢复","combined penalties")
	for i in keys.size():check(cc.score(i)==[70,70,60,45,50,30,20,30,30,30][i],"line total "+str(i))
	click(u.ACTION.get_center())
	var boss=g.enemies[0]
	check(cc.final_score==435 and boss.max==12480 and g.enemies[1].max==722,"all life tiers")
	check(g.hp==1 and g.armor==g.D.ARMOR[g.selected]-2 and g.max_armor==g.armor,"one HP and armor -2")
	check(not g.can_restore_armor(),"both armor terms active")
	check(is_equal_approx(g.attack_power(),g.hero[7]*0.70) and is_equal_approx(g.skill_power(),g.hero[7]*0.70),"attack -30 percent")
	check(is_equal_approx(g.attack_rate(),0.7) and is_equal_approx(g.speed_scale(),0.7),"attack speed and movement")
	check(is_equal_approx(1.0/g.haste_scale(),1.45),"cooldown duration +45 percent")
	check(boss.defense==17.5 and g.enemies[2].defense==7.0,"physical defense multipliers")
	check(is_equal_approx(boss.resistance,1.64) and is_equal_approx(g.damage_to(g.enemies[1],156,g.Damage.ARTS),100),"Arts resistance points")
	g.strike(boss,boss.max*0.55,g.Damage.TRUE)
	check(boss.second and is_equal_approx(boss.defense,17.5*0.42) and is_equal_approx(boss.resistance,g.enemy_resistance(1.09)+0.5),"phase transition keeps modifiers once")
	var record=cc.path
	cc.path=record+".all"
	for e in g.enemies:g.strike(e,999999)
	g._physics_process(0.016)
	var fresh=Record.new()
	fresh.read(cc.path)
	check(fresh.best==435 and fresh.medals.size()==6,"live season score and medals")
	DirAccess.remove_absolute(cc.path)
	cc.read(record)
	u.back(g)
	click(u.CLEAR_BOX.get_center())
	u.pan=0
	tap(u.position_of(g,18))
	click(u.ACTION.get_center())
	g.hurt_time=0
	g.hurt(1)
	check(g.armor+g.hp==g.max_armor+g.max_hp-3,"base hit plus two")
	cc.finish(false)
	cc.selected.clear()
	cc.toggle(12)
	check(cc.score()==30 and cc.display_value(3)=="不恢复","armor lock alone")
	var original=g.selected
	for id in [g.D.HOSHIGUMA,g.D.PENANCE,g.D.SUZURAN]:
		g.start_run(id,true)
		check(g.armor==g.D.ARMOR[id] and g.armor_regen_scale()==0.0,"start with full armor, no regeneration")
		g.take_points(2)
		var left=g.armor
		g.tick_status(10.0)
		check(g.armor==left,"timed recovery disabled")
		if id==g.D.HOSHIGUMA:
			g.cast(0)
			check(g.buffs[0]>0,"non-armor buff preserved")
		elif id==g.D.PENANCE:
			g.cast(2)
			check(g.shield,"shield preserved")
		else:
			g.hp-=1
			g.sui.pulse(g,2,10)
			check(g.hp==g.max_hp,"healing preserved")
		check(g.armor==left,"skill recovery disabled "+str(id))
		g.armor=0
		g.trigger_revive()
		check(g.armor==0 and g.hp>0,"revival does not repair armor")
	cc.finish(false)
	cc.toggle(12)
	cc.toggle(11)
	g.start_run(original,true)
	g.armor-=1
	g.tick_status(0.1)
	check(g.can_restore_armor() and g.armor==g.D.ARMOR[original]-2,"tier I permits recovery")
	cc.finish(false)
	u.node=0
	u.show_page(g,"cc_tree")
	click(u.CLEAR_BOX.get_center())

func _initialize():
	call_deferred("run")

func run():
	root.size=Vector2i(1280,720)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	var u=g.terminal
	var cc=g.cc
	var path="user://contract_test_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	cc.read(path+".cfg")
	g.checkpoint.open(path+".save")
	g.start_run(15)
	var saved=FileAccess.get_sha256(path+".save")
	check(not saved.is_empty() and g.checkpoint.data.selected==15,"seed checkpoint")
	g.transition("title")
	g.smooth_camera=false
	click(g.title_button(0).get_center())
	to_gate(KEY_1)
	check(g.selected==g.D.LAPPLAND,"terminal retains Lappland")
	var launch=u.DEPLOY.get_center()
	for p in [u.MAIN.get_center(),Vector2(336,321),Vector2(1022,418),Vector2(1138,426),Vector2(905,493)]:
		move(p)
		click(p)
		check(u.hover==u.NONE and not g.replace_prompt and g.state=="terminal","inert artwork and cut corners "+str(p))
	move(launch)
	check(u.hover==u.PANEL,"deploy hover")
	mouse(launch,true)
	mouse(u.MAIN.get_center(),false)
	check(not g.replace_prompt,"release on artwork cancels")
	click(launch)
	key(KEY_D)
	check(g.replace_prompt and u.mode==0 and g.state=="terminal","replacement blocks underlying input")
	click(g.Touch.CANCEL.get_center())
	check(not g.replace_prompt and FileAccess.get_sha256(path+".save")==saved,"cancel before selecting contract")
	check(g.state=="terminal" and u.mode==0,"normal selected")
	key(KEY_RIGHT)
	check(u.mode==1 and g.state=="terminal","switch right")
	key(KEY_A)
	check(u.mode==0,"switch left")
	click(u.SEASON.get_center())
	var before=u.motion_time
	u.tick(g,2.0)
	check(u.motion_time==before,"static background")
	g.smooth_camera=true
	u.tick(g,0.5)
	check(u.motion_time>before,"motion enabled")
	g.smooth_camera=false
	cc.opened=false
	click(u.CARD.get_center())
	key(KEY_ENTER)
	check(g.state=="terminal" and u.mode==1,"closed season inert")
	cc.opened=true
	click(u.CARD.get_center())
	check(g.state=="cc_theme","theme")
	move(u.BADGES[2])
	check(u.hover==2,"medal hover")
	key(KEY_S)
	check(u.focus==0,"keyboard medals")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(g.state=="cc_tree" and cc.terms.size()==28 and cc.selected.is_empty() and cc.score()==0,"live season starts unselected")
	key(KEY_E)
	check(g.selected==16 and u.focus==u.PICK,"character switch")
	key(KEY_Q)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(g.state=="terminal" and u.mode==1,"back chain")
	key(KEY_ENTER)
	click(u.HOUSE.get_center())
	check(g.state=="title","home")
	g.title_action(0)
	to_gate(KEY_2)
	key(KEY_D)
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.selected==16 and g.state=="cc_tree","contract inherits chosen operator")
	click(u.ACTION.get_center())
	check(g.state=="play" and cc.active and cc.final_score==0 and g.enemies.size()==3,"zero score deployment")
	check(g.enemies[0].boss==5 and g.enemies[0].hp==3200 and g.hp==5,"base stats")
	for e in g.enemies:g.strike(e,99999)
	g._physics_process(0.02)
	check(g.state=="cc_result" and cc.won and cc.medals==[0] and not cc.save_failed,"first clear only")
	key(KEY_ESCAPE)
	live_contract()
	Fixture.install(cc)
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	key(KEY_D)
	key(KEY_ENTER)
	check(cc.score()==25 and cc.selected.has(0),"unlock parent")
	click(u.position_of(g,0))
	check(cc.selected.is_empty(),"cascade removal")
	# Two more rows than fit the viewport. Only the tree moves.
	Fixture.install(cc,4)
	mouse(u.TREE.get_center(),true,MOUSE_BUTTON_WHEEL_DOWN)
	check(u.pan==u.ROW_STEP and u.scroll==0,"independent tree wheel")
	var start=u.position_of(g,12)
	mouse(start,true)
	move(start-Vector2(0,400))
	mouse(start-Vector2(0,400),false)
	check(u.pan==2*u.ROW_STEP and cc.selected.is_empty(),"tree drag without selection")
	click(u.position_of(g,35))
	check(cc.selected.has(35),"hit last scrolled item")
	for j in 7:key(KEY_UP)
	check(u.node==7 and u.TREE.has_point(u.position_of(g,7)),"arrow follows tree")
	click(u.CLEAR_BOX.get_center())
	Fixture.install(cc)
	u.show_page(g,"cc_tree")
	check(u.pan==0 and cc.selected.is_empty(),"clamp on shorter season")
	for i in [3,7,11,12,13,14,15,16,17,18,19]:click(u.position_of(g,i))
	check(cc.selected.size()==20 and cc.score()==385 and cc.score(3)==80,"full score")
	check(u.limit(g)>0,"overflow")
	mouse(Vector2(230,370),true,MOUSE_BUTTON_WHEEL_DOWN)
	check(u.scroll==0,"independent panel")
	mouse(u.ITEMS.get_center(),true,MOUSE_BUTTON_WHEEL_DOWN)
	check(u.scroll>0,"wheel")
	var thumb=u.thumb(g).get_center()
	mouse(thumb,true)
	move(thumb+Vector2(0,500))
	mouse(thumb+Vector2(0,500),false)
	check(is_equal_approx(u.scroll,u.limit(g)),"drag clamps to end")
	key(KEY_PAGEUP)
	check(u.scroll<u.limit(g),"keyboard scroll")
	finger(u.ITEMS.get_center(),true)
	var drag=InputEventScreenDrag.new()
	drag.position=u.ITEMS.get_center()-Vector2(0,128)
	drag.index=0
	var old=u.scroll
	g._input(drag)
	finger(drag.position,false)
	check(u.scroll==old+128,"touch list")
	tap(u.CLEAR_BOX.get_center())
	check(cc.selected.is_empty() and u.scroll==0,"clear")
	tap(u.PREVIOUS.get_center())
	tap(u.position_of(g,3))
	tap(u.position_of(g,7))
	tap(u.position_of(g,11))
	for i in range(12,20):tap(u.position_of(g,i))
	tap(u.ACTION.get_center())
	if g.state!="play":
		printerr("FAIL touch deployment ",g.state," ",g.touch.margin," ",u.drag_id)
		quit(1)
		return
	check(cc.active and g.selected==15 and g.enemies[0].max==6400 and g.enemies[1].max==296,"apply life")
	check(g.max_hp==g.hero[6]-1 and g.max_armor==g.D.ARMOR[15]-2 and g.enemies[0].defense==10 and is_equal_approx(g.enemies[0].resistance,1.54),"defense")
	check(is_equal_approx(g.attack_rate(),0.8) and is_equal_approx(g.haste_scale(),0.7) and is_equal_approx(g.speed_scale(),0.85),"operator terms")
	check(g.dash_scale()==0.6 and g.armor_relic_scale()==0.5,"recovery")
	g.hurt_time=0
	g.hurt(1)
	check(g.armor==g.max_armor-2,"enemy attack")
	g.projectile(g.CENTER,Vector2.RIGHT,100,5,false,g.RED)
	check(g.bullets.back().v.x==125,"bullet speed")
	var enemy=g.enemies[0]
	enemy.cd=1.0
	g.foes_tick(0.1)
	check(is_equal_approx(enemy.cd,0.875),"attack frequency")
	g.hp=0
	g._physics_process(0.016)
	check(g.state=="cc_result" and not cc.won and cc.best==0 and cc.medals==[0],"loss awards nothing")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(g.state=="play" and cc.final_score==385 and g.max_hp==g.hero[6]-1,"retry without stacking")
	for e in g.enemies:g.strike(e,99999)
	g._physics_process(0.016)
	var fresh=Record.new()
	fresh.read(path+".cfg")
	check(g.state=="cc_result" and fresh.best==385 and fresh.medals.size()==6 and cc.earned.size()==5,"record persisted")
	key(KEY_ENTER)
	check(g.state=="cc_tree","result return")
	click(u.CLEAR_BOX.get_center())
	click(u.ACTION.get_center())
	for e in g.enemies:g.strike(e,99999)
	g._physics_process(0.016)
	fresh.read(path+".cfg")
	check(fresh.best==385 and fresh.medals.size()==6 and cc.earned.is_empty(),"no downgrade or duplicates")
	click(u.AGAIN.get_center())
	key(KEY_ESCAPE)
	key(KEY_R)
	key(KEY_ENTER)
	check(g.state=="cc_tree" and not cc.active,"abandon contract only")
	click(u.ACTION.get_center())
	key(KEY_ESCAPE)
	key(KEY_Q)
	check(g.state=="title" and not cc.active and FileAccess.get_sha256(path+".save")==saved,"original floor untouched")
	g.title_action(1)
	check(g.state=="play" and g.depth==1 and g.zone==0 and g.selected==15 and g.plan.size()>1 and g.max_hp==g.D.HEROES[15][6] and g.attack_rate()==1.0,"direct resume")
	g.checkpoint.clear()
	DirAccess.remove_absolute(path+".cfg")
	print("Contract checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
