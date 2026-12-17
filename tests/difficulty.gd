extends SceneTree

var g
var checks=0
var failures=0

func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _initialize():
	call_deferred("run")

func tap(p):
	for pressed in [true,false]:
		var event=InputEventScreenTouch.new()
		event.index=0
		event.position=p
		event.pressed=pressed
		g._input(event)

func win():
	g.depth=g.D.total_floors()+1
	g.next_floor()
	check(g.state=="win","normal victory")

func sample(level):
	g.difficulty.choice=level
	g.start_run(0)
	var samples=[]
	for kind in ["fight","elite","boss"]:
		g.room.kind=kind
		g.spawn(g.CENTER,1,5 if kind=="boss" else -1)
		var e=g.enemies.back()
		var values=[e.max,e.defense,e.resistance-1.0]
		if kind=="boss":
			e.hp=e.max*0.4
			g.Leaders.change_phase(g,e)
			values.append(e.resistance-1.0)
		samples.append(values)
	g.room.stock=[g.Shop.MEDKIT,0]
	g.cast(0)
	return {"units":samples,"prices":[g.shop_price(0),g.shop_price(1)],"cd":g.skill_cd[0]}

func test_levels(path):
	var d=g.difficulty
	d.read(path)
	var u=g.terminal
	var panel=u.levels
	u.open(g)
	tap(panel.PICK.get_center())
	tap(panel.cell(18).get_center())
	tap(panel.APPLY.get_center())
	check(panel.visible and panel.pending==18 and d.choice==0,"locked preview blocks launch")
	u.keyboard(g,KEY_ESCAPE)
	check(not panel.visible and g.state=="terminal","close only picker")
	d.choice=18
	g.start_run(0)
	check(d.level==0,"locked challenge cannot start")
	g.hp=0
	g._physics_process(0.016)
	check(g.state=="lost" and d.highest==0,"defeat does not unlock")
	g.start_run(0,true)
	g.finish_room()
	check(g.state=="cc_result" and d.highest==0,"contract has no regular progress")
	g.start_run(0)
	win()
	check(d.highest==1 and d.unlocked,"first win")
	g.start_run(0)
	win()
	check(d.highest==1 and not d.unlocked,"repeat lower level")
	u.open(g)
	u.keyboard(g,KEY_R)
	u.keyboard(g,KEY_RIGHT)
	u.keyboard(g,KEY_ENTER)
	check(d.choice==1 and not panel.visible and g.state=="terminal","keyboard difficulty")
	u.keyboard(g,KEY_ENTER)
	check(g.state=="play" and d.level==1,"regular launch")
	for i in range(1,19):
		d.choice=i
		g.start_run(0)
		win()
		check(d.highest==mini(18,i+1) and d.unlocked==(i<18),"unlock one level "+str(i))
	var restored=d.get_script().new()
	restored.read(path)
	check(restored.highest==18 and not restored.failed,"persistent highest")
	u.open(g)
	tap(panel.PICK.get_center())
	tap(panel.cell(8).get_center())
	tap(panel.APPLY.get_center())
	check(d.choice==8 and not panel.visible,"touch difficulty")
	var regular=sample(0)
	for i in range(1,19):
		var s=sample(i)
		var factor=1.0+i*0.10
		for kind in 3:
			var stats=s.units[kind]
			for j in stats.size():
				var additional=1.25 if kind!=0 and j==0 and i>=8 else 1.0
				check(is_equal_approx(stats[j],regular.units[kind][j]*factor*additional),"enemy %d/%d/%d"%[i,kind,j])
		for slot in 2:check(s.prices[slot]==regular.prices[slot]+(3 if i>=5 else 0),"shop %d"%i)
		check(g.refresh_price()==3,"merchant cost %d"%i)
		g.buffs[0]=0
		check(is_equal_approx(g.attack_power(),g.hero[7]*(0.9 if i>=12 else 1.0)),"power %d"%i)
		check(is_equal_approx(s.cd,regular.cd*(1.15 if i>=15 else 1.0)),"cooldown %d"%i)
		check(g.max_hp==g.hero[6]-int(i==18) and g.max_armor==g.D.ARMOR[0]-int(i==18),"caps %d"%i)
	g.checkpoint.open(path+".floor")
	g.start_run(0)
	var base=g.enemies[0].max
	var saved=g.checkpoint.data.duplicate(true)
	saved.difficulty=19
	check(not g.checkpoint.valid(saved),"reject invalid level")
	saved.erase("difficulty")
	check(g.checkpoint.valid(saved),"old checkpoint")
	g.start_run(0,true)
	check(g.difficulty.level==0 and g.max_hp==g.hero[6] and is_equal_approx(g.haste_scale(),1.0),"independent contract")
	g.checkpoint.open(path+".floor")
	g.continue_run()
	g.rebuild_relics()
	check(d.level==18 and g.max_hp==g.hero[6]-1 and g.max_armor==g.D.ARMOR[0]-1 and g.enemies[0].max==base,"resume without stacking")
	g.checkpoint.data=saved
	g.continue_run()
	check(d.level==0 and g.max_hp==g.hero[6],"legacy normal")
	g.checkpoint.clear()
	g.checkpoint.path=""
	DirAccess.remove_absolute(path)

func test_medals():
	for threshold in [50,150,250]:
		for score in [threshold-1,threshold]:
			var cc=g.cc.get_script().new()
			cc.begin()
			cc.final_score=score
			cc.finish(true)
			check(cc.medals.has([50,150,250].find(threshold)+1)==(score==threshold),"medal threshold "+str(score))

func test_wolves():
	for corner in [false,true]:
		g.start_run(g.D.LAPPLAND)
		g.enemies.clear()
		g.spawn(g.FIELD.position+Vector2(19,19) if corner else g.CENTER+Vector2(125,0),1)
		var e=g.enemies[0]
		e.hp=1e7
		g.cast(0)
		g.cast(2)
		var previous={}
		var jitter=0.0
		var gap=INF
		var flips=[0,0,0,0]
		for n in 530:
			g.run_time+=1.0/60
			g.tick_status(1.0/60)
			if n<100:continue
			for w in g.sui.wolves:
				if w.mode!=2:continue
				if previous.has(w.slot):
					var prior=previous[w.slot]
					jitter=maxf(jitter,w.p.distance_to(prior[0]))
					flips[w.slot]+=int(w.face!=prior[1])
				previous[w.slot]=[w.p,w.face]
				for other in g.sui.wolves:
					if other.mode==2 and w.slot!=other.slot:gap=minf(gap,other.p.distance_to(w.p))
		print("Wolf formation corner=",corner," step=",jitter," gap=",gap," flips=",flips)
		check(previous.size()==4 and jitter<1.0 and gap>42 and flips.max()<=2,"continuous orbit")
		check(g.sui.wolves.all(func(w):return w.caught and w.mode==2),"contact maintained after first skill expires")

func run():
	root.size=Vector2i(1280,720)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=false
	g.muted=true
	g.checkpoint.path=""
	g.cc.read("")
	test_levels("user://difficulty_test_%s.cfg"%Time.get_ticks_usec())
	test_medals()
	test_wolves()
	print("Difficulty and orbit checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
