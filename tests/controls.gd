extends SceneTree

var g
var failures=0

func check(ok,what):
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func key(code,down):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func mouse(pos,pressed):
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=pressed
	ev.position=pos
	root.push_input(ev,true)

func click(pos):
	mouse(pos,true)
	mouse(pos,false)

func move_to(pos):
	var event=InputEventMouseMotion.new()
	event.position=pos
	root.push_input(event,true)

func wheel(pos,button):
	var event=InputEventMouseButton.new()
	event.position=pos
	event.button_index=button
	event.pressed=true
	root.push_input(event,true)

func check_return(note):
	check(g.state=="select" and g.music.current=="selection",note+" state and music")
	check(g.focus==0.0 and g.camera_pos==g.HOME and g.camera_goal==0.0 and g.opening==0,note+" camera")
	check(not g.results.visible and not g.results.hover_return and g.results.scroll_y==0,note+" hide and reset")

func result_controls():
	var panel=g.results
	var center=panel.VIEW.get_center()
	var button=panel.RETURN_BUTTON.get_center()
	# Enter a real victory with a partially zoomed camera still saved on the ship.
	g.profile(1)
	g.tick_camera(1.0)
	g.deploy()
	g.start_run(1)
	g.inventory=range(15)
	g.kills=317
	g.run_time=2405.9
	g.depth=g.D.total_floors()+1
	g.next_floor()
	check(g.state=="win" and panel.visible and panel.scroll_y==0,"enter win at top")
	check(panel.clip_contents and panel.sheet.get_parent()==panel and panel.sheet.size.y>panel.size.y,"clipped long content")
	check(panel.counts.size()==15 and g.inventory.size()==15,"15 unique collectibles")
	check(panel.elapsed_text()=="40:05" and g.depth==18,"minutes, seconds and final floor")
	var limit=panel.max_scroll
	check(limit>0 and panel.thumb_rect().position.y==panel.TRACK.position.y,"thumb starts at top")
	wheel(button,MOUSE_BUTTON_WHEEL_DOWN)
	wheel(center,MOUSE_BUTTON_WHEEL_UP)
	check(panel.scroll_y==0,"outside wheel ignored and upper clamp")
	for i in 32:wheel(center,MOUSE_BUTTON_WHEEL_DOWN)
	check(panel.scroll_y==limit and panel.thumb_rect().end.y==panel.TRACK.end.y,"wheel bottom")
	wheel(center,MOUSE_BUTTON_WHEEL_UP)
	check(panel.scroll_y>0 and panel.scroll_y<limit,"wheel up")
	for i in 32:tap(KEY_W)
	check(panel.scroll_y==0,"W clamps at top")
	tap(KEY_S)
	check(panel.scroll_y==panel.ROW,"S down")
	tap(KEY_UP)
	check(panel.scroll_y==0,"arrow up")
	for i in 32:tap(KEY_DOWN)
	check(panel.scroll_y==limit and panel.sheet.position.y==-limit,"arrow bottom")
	tap(KEY_S)
	check(panel.scroll_y==limit,"S bottom clamp")
	var thumb=panel.thumb_rect().get_center()
	mouse(thumb,true)
	move_to(thumb+Vector2.UP*900)
	mouse(thumb+Vector2.UP*900,false)
	check(panel.scroll_y==0,"thumb drag beyond top")
	thumb=panel.thumb_rect().get_center()
	mouse(thumb,true)
	move_to(thumb+Vector2.DOWN*950)
	mouse(thumb+Vector2.DOWN*950,false)
	check(panel.scroll_y==limit,"thumb drag beyond bottom")
	mouse(center,true)
	move_to(center+Vector2.DOWN*106)
	mouse(center+Vector2.DOWN*106,false)
	check(is_equal_approx(panel.scroll_y,limit-106),"drag content down")
	mouse(center,true)
	move_to(center+Vector2.UP*197)
	mouse(button,false)
	check(panel.scroll_y==limit and g.state=="win","drag content up, release over return")
	move_to(button)
	check(panel.hover_return,"button hover")
	move_to(center)
	check(not panel.hover_return,"hover leaves")
	mouse(button,true)
	mouse(center,false)
	check(g.state=="win","cancel click off the button")
	click(button)
	check_return("click after win")
	# Death during play uses the same panel with a fresh run's inventory.
	g.start_run(2)
	g.inventory=[4,8,6,9,14]
	g.hp=0
	g._physics_process(0.016)
	check(g.state=="lost" and panel.visible and panel.scroll_y==0,"death at top")
	check(panel.counts.size()==5 and panel.max_scroll==panel.ROW,"new counts, one row overflow")
	tap(KEY_DOWN)
	check(panel.scroll_y==panel.ROW,"failure scrolls")
	tap(KEY_ENTER)
	check_return("enter after loss")
	g.start_run(0)
	g.hp=0
	g._physics_process(0.016)
	check(panel.counts.is_empty() and panel.thumb_rect().size==Vector2.ZERO,"empty panel has no thumb")
	wheel(center,MOUSE_BUTTON_WHEEL_DOWN)
	tap(KEY_DOWN)
	mouse(center,true)
	move_to(center+Vector2.UP*290)
	mouse(center,false)
	check(panel.scroll_y==0 and panel.max_scroll==0,"empty panel fixed")
	click(button)
	check_return("click after empty loss")
	g.start_run(0)
	g.inventory=[4,11,9,5]
	g.depth=g.D.total_floors()+1
	g.next_floor()
	check(panel.counts.size()==4 and panel.max_scroll==0,"exact fit without scrolling")
	tap(KEY_ENTER)
	check_return("enter after win")
	# The abandon prompt must not receive any result interactions.
	g.start_run(0)
	tap(KEY_TAB)
	tap(KEY_R)
	click(button)
	check(g.state=="abandon" and not panel.visible,"abandon remains a separate confirmation")
	tap(KEY_ESCAPE)
	check(g.state=="pause","cancel abandonment")
	tap(KEY_R)
	tap(KEY_ENTER)
	check_return("confirmed abandonment")
	g.start_run(1)
	g.hp=0
	g._physics_process(0.016)
	tap(KEY_R)
	check(g.state=="play" and not panel.visible and g.depth==1 and g.selected==1,"preserve quick retry")

func hall_controls():
	g.smooth_camera=false
	g.browse()
	var halls=g.Halls
	var left=halls.guide_rect(-1)
	var right=halls.guide_rect(1)
	var a=halls.guide_path(-1)
	var b=halls.guide_path(1)
	var text=halls.text_center(1,1)
	check(g.hall==halls.HOME and g.guides_visible() and g.roster().size()==3,"default hall")
	check(left.size==right.size and left.position.y==right.position.y and left.position.x+right.end.x==1280,"symmetric guide hit boxes")
	for i in a.size():
		check(a[i].x+b[i].x==1280 and a[i].y==b[i].y,"symmetric chevron point %d"%i)
		check(g.hit(a[i])==g.HIT_LEFT and g.hit(b[i])==g.HIT_RIGHT,"full outline clickable")
	for i in 3:
		var l=halls.text_center(-1,i)
		var r=halls.text_center(1,i)
		check(l.x+r.x==1280 and l.y==r.y,"symmetric guide text")
		check(g.hit(l)==g.HIT_LEFT and g.hit(r)==g.HIT_RIGHT,"all text lines clickable")
	for p in g.roster().values():
		var hitbox=Rect2(p+Vector2(-62,-139),Vector2(124,150))
		check(not left.intersects(hitbox) and not right.intersects(hitbox),"clear of operator hit boxes")
	move_to(text)
	check(g.hover==g.HIT_RIGHT,"hover over destination")
	click(a[0])
	check(g.hall==halls.HOME and g.message=="龙门阵营区域筹备中" and g.message_time>0,"reserved hall preview")
	var original=g.selected
	click(text)
	check(g.hall=="penguin" and g.hall_slide==0 and g.roster().keys()==[g.D.TEXAS,g.D.EXUSIAI],"safehouse roster, reduced motion")
	check(g.message_time==0 and g.hover==-1 and g.music.current=="selection","clear stale hint and keep music")
	check(g.hit(b[0])==-1 and g.hit(text)==-1 and g.hit(a[0])==g.HIT_LEFT,"only return guide remains")
	for code in [KEY_D,KEY_W,KEY_S,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_3,KEY_9]:
		tap(code)
	click(g.SPOTS[1]-Vector2(0,64))
	click(text)
	check(g.state=="select" and g.selected==g.D.TEXAS and g.hall=="penguin" and g.focus==0.0,"safehouse has no invisible residents")
	var foot=g.roster()[g.D.TEXAS]
	check(foot==Vector2(294,323) and g.hit(foot-Vector2(0,70))==g.D.TEXAS,"hot spot in front of the sofa")
	click(foot-Vector2(0,70))
	check(g.state=="profile" and g.selected==g.D.TEXAS and g.hit(g.NEXT.get_center())==2,"two resident profiles")
	click(g.NEXT.get_center())
	check(g.selected==g.D.EXUSIAI and g.state=="profile","next resident is Exusiai")
	tap(KEY_ESCAPE)
	var desk=Vector2(915,376)
	check(g.roster()[g.D.EXUSIAI]==desk and g.hit(desk-Vector2(0,70))==g.D.EXUSIAI,"workstation hotspot")
	click(desk-Vector2(0,70))
	check(g.state=="profile" and g.selected==g.D.EXUSIAI,"click Exusiai")
	tap(KEY_ENTER)
	check(g.state=="deck" and g.deck_pos==desk,"deploy from the workbench")
	g.step_deck(Vector2.LEFT,275.0/302)
	g.step_deck(Vector2.UP,0.5)
	tap(KEY_E)
	check(g.state=="play" and g.hero[4]=="exusiai" and g.depth==1,"Exusiai enters the dungeon")
	g.hp=0
	g._physics_process(0.02)
	tap(KEY_ENTER)
	check_return("Exusiai results")
	check(g.hall=="penguin" and g.selected==g.D.EXUSIAI,"Exusiai returns to the workbench")
	tap(KEY_2)
	check(g.state=="profile" and g.selected==g.D.EXUSIAI,"safehouse shortcut 2")
	click(g.PREV.get_center())
	check(g.selected==g.D.TEXAS,"back to Texas")
	click(g.ACCEPT.get_center())
	check(g.state=="deck" and g.deck_pos==foot,"Texas deployed in the safehouse")
	tap(KEY_ESCAPE)
	check(g.state=="select" and g.hall=="penguin" and g.selected==g.D.TEXAS,"reselect in home faction")
	tap(KEY_1)
	tap(KEY_ENTER)
	g.step_deck(Vector2.RIGHT,346.0/302)
	g.step_deck(Vector2.UP,0.3)
	tap(KEY_E)
	check(g.state=="play" and g.hero[4]=="texas" and g.music.current=="theme_1_field","safehouse resident starts a run")
	g.hp=0
	g._physics_process(0.02)
	tap(KEY_ENTER)
	check_return("Texas results")
	check(g.hall=="penguin" and g.selected==g.D.TEXAS,"resident returns to the sofa")
	click(halls.text_center(-1,2))
	check(g.hall==halls.HOME and g.selected==original,"safehouse text returns to ship")
	for i in 3:
		move_to(g.SPOTS[i]-Vector2(0,50))
		tap(KEY_A)
		check(g.hall==halls.HOME and g.selected==i and g.message_time>0,"A previews locked hall without changing selection")
		tap(KEY_D)
		check(g.hall=="penguin" and g.selected==g.D.TEXAS and g.roster().size()==2,"D swaps to Texas")
		tap(KEY_ENTER)
		tap(KEY_D)
		check(g.state=="profile" and g.selected==g.D.EXUSIAI and g.hall=="penguin","D cycles within the safehouse")
		tap(KEY_D)
		check(g.selected==g.D.TEXAS,"wraps to sofa")
		tap(KEY_ESCAPE)
		tap(KEY_A)
		check(g.hall==halls.HOME and g.selected==i and g.roster().size()==3,"A restores last operator on ship")
	g.smooth_camera=true
	click(b[0])
	click(a[0])
	g._process(0.12)
	check(g.hall=="penguin" and g.hall_slide>0 and not g.guides_visible(),"animated transition ignores double click")
	g._process(0.5)
	tap(KEY_ESCAPE)
	g._process(0.5)
	check(g.hall==halls.HOME and g.state=="select","escape from visiting safehouse")
	tap(KEY_3)
	g.tick_camera(1)
	click(text)
	check(g.state=="profile" and g.hall==halls.HOME and not g.guides_visible(),"hide links in profile")
	tap(KEY_D)
	check(g.state=="profile" and g.selected==0 and g.hall==halls.HOME,"profile D cycles operator")
	tap(KEY_A)
	check(g.state=="profile" and g.selected==2 and g.hall==halls.HOME,"profile A cycles back")
	tap(KEY_ENTER)
	check(g.state=="deck" and not g.guides_visible() and g.hit(text)==-1,"hide links until zoomed out")
	g.tick_camera(1)
	g.step_deck(Vector2.RIGHT,0.6)
	check(g.near_passage()==1 and g.deck_pos.x==1115,"approach east passage")
	tap(KEY_E)
	g._process(0.5)
	check(g.hall=="penguin" and g.state=="deck" and g.selected==2 and g.near_passage()==0,"visitor enters opposite side")
	g.step_deck(Vector2.RIGHT,3)
	check(g.deck_pos.x==1115 and g.near_passage()==0,"safehouse outer wall")
	tap(KEY_E)
	check(g.hall=="penguin" and g.state=="deck","no invisible exit")
	g.step_deck(Vector2.LEFT,4)
	check(g.deck_pos.x==165 and g.near_passage()==-1,"approach west passage")
	tap(KEY_E)
	g._process(0.5)
	check(g.hall==halls.HOME and g.selected==2 and g.state=="deck","walk back with same operator")
	g.step_deck(Vector2.LEFT,4)
	tap(KEY_E)
	check(g.message_time>0 and g.hall==halls.HOME and g.state=="deck","reserved passage does not launch run")
	click(right.get_center())
	g._process(0.5)
	check(g.hall=="penguin" and g.selected==2,"click to switch while deployed")
	g.step_deck(Vector2.DOWN,2)
	check(g.deck_pos.y==652,"south wall")
	g.step_deck(Vector2.RIGHT,(640.0-g.deck_pos.x)/302)
	g.step_deck(Vector2.UP,2)
	check(g.near_door() and g.deck_pos.y==247,"walk to safehouse door")
	g.checkpoint.data={"depth":7}
	tap(KEY_E)
	click(left.get_center())
	check(g.replace_prompt and g.hall=="penguin" and not g.guides_visible(),"modal blocks hall links")
	tap(KEY_ESCAPE)
	check(not g.replace_prompt and g.state=="deck" and g.checkpoint.data.depth==7,"cancel replacement")
	g.checkpoint.data={}
	tap(KEY_E)
	check(g.state=="play" and g.selected==2 and g.depth==1 and g.music.current=="theme_1_field","safehouse mission start")
	g.hp=0
	g._physics_process(0.01)
	tap(KEY_ENTER)
	check_return("safehouse run returns to selection")
	check(g.hall==halls.HOME and g.roster().has(g.selected),"results reset to populated hall")

func spirit_controls():
	g.start_run(0)
	g.crates.clear()
	g.enemies.clear()
	g.spawn(g.player+Vector2.RIGHT*300,3)
	tap(KEY_I)
	tap(KEY_J)
	check(g.bullets.size()==1 and g.bullets[0].orb and g.attack_time==0,"tap J blocked on Spirit Burst activation")
	g.tick_status(9.95)
	g.bullets.clear()
	key(KEY_J,true)
	g._physics_process(0.04)
	check(g.bullets.is_empty() and g.attack_time==0,"held J blocked even after the last volley")
	g._physics_process(0.01)
	key(KEY_J,false)
	check(g.bullets.size()==1 and not g.bullets[0].orb and g.attack_time>0,"held J resumes when Spirit Burst ends")

func dash_controls():
	g.start_run(1)
	g.room.cleared=true
	g.enemies.clear()
	g.crates.clear()
	var start=g.player
	check(g.dash_cd==0 and g.dash_time==0,"new run starts with dash ready")
	tap(KEY_SPACE)
	check(g.dash_time==0 and g.dash_cd==0,"Space no longer dashes")
	key(KEY_W,true)
	key(KEY_RIGHT,true)
	tap(KEY_SHIFT)
	key(KEY_W,false)
	key(KEY_RIGHT,false)
	var diagonal=Vector2(1,-1).normalized()
	check(g.dash_dir.is_equal_approx(diagonal),"Shift combines WASD and arrow keys")
	for i in 7:g._physics_process(1.0/60)
	check(g.player.is_equal_approx(start+diagonal*52.0) and g.dash_time==0,"normalized direction locked for 52 pixels")
	tap(KEY_SHIFT)
	check(g.dash_time==0,"Shift respects cooldown")
	for i in 41:g._physics_process(1.0/60)
	key(KEY_S,true)
	g._physics_process(1.0/60)
	key(KEY_S,false)
	g.facing=-1
	start=g.player
	tap(KEY_SHIFT)
	g._physics_process(0.11)
	check(g.player.is_equal_approx(start+Vector2.DOWN*52),"last walk overrides facing")
	g.start_run(0)
	g.crates.clear()
	g.enemies.clear()
	g.room.cleared=true
	g.door_delay=0
	for i in 4:
		var next=g.cell+g.Plan.DIRS[i]
		if next not in g.plan:continue
		g.player=g.DOORS[i]-Vector2(g.Plan.DIRS[i])*90
		var code=[KEY_D,KEY_S,KEY_A,KEY_W][i]
		key(code,true)
		tap(KEY_SHIFT)
		key(code,false)
		for frame in 7:g._physics_process(1.0/60)
		check(g.cell==next and g.dash_time==0 and g.dash_cd>0,"dash through an open door without carrying the displacement")
		break
	for lock in ["freeze_left","player_stun","boss_intro"]:
		g.start_run(0)
		g.set(lock,1.0)
		tap(KEY_SHIFT)
		check(g.dash_time==0 and g.dash_cd==0,"Shift blocked during "+lock)
	g.start_run(0)
	g.choice=0
	g.options=[0,1,2]
	g.state="reward"
	tap(KEY_SPACE)
	check(g.state=="play" and g.inventory==[0] and g.dash_cd==0,"Space confirms reward")
	for p in g.plan:
		if g.plan[p].kind=="shop":
			g.enter_room(p,g.CENTER)
			break
	g.coins=100
	var stock=g.room.stock.duplicate()
	tap(KEY_E)
	check(g.state=="play" and g.room.stock==stock,"merchant does not open a modal or sell from a distance")
	g.player=g.Shop.SLOTS[1]
	tap(KEY_SPACE)
	check(g.room.stock==stock and g.dash_cd==0,"Space cannot buy or dash in shop")
	var price=g.shop_price(1)
	tap(KEY_E)
	check(g.room.stock[1]==-2 and stock[1] in g.inventory and g.state=="play" and price>0,"walk up and buy with E")
	var paid=g.coins
	tap(KEY_E)
	check(g.coins==paid and g.inventory.size()==2,"cannot repeat a sale")
	tap(KEY_SHIFT)
	check(g.dash_time>0,"Shift remains available in the shop")
	g.start_run(0)
	g.state="event"
	g.choice=2
	tap(KEY_SPACE)
	check(g.room.used and g.state=="play" and g.dash_time==0,"Space confirms event")

func _initialize():
	call_deferred("go")

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=422
	await process_frame
	check(g.state=="title","title")
	click(g.title_button(2).get_center())
	check(g.state=="settings","settings")
	click(Vector2(g.Settings.TRACK_LEFT+g.Settings.TRACK_WIDTH*0.5,g.setting_row(g.Settings.MUSIC).get_center().y))
	click(Vector2(g.Settings.TRACK_LEFT+g.Settings.TRACK_WIDTH*0.3,g.setting_row(g.Settings.EFFECTS).get_center().y))
	check(g.music_level==5 and g.effects_level==3,"volume controls")
	click(g.setting_row(g.Settings.MOTION).get_center())
	check(not g.smooth_camera,"reduce motion")
	click(g.CONFIG_BACK.get_center())
	check(g.state=="title","back to title")
	click(g.title_button(0).get_center())
	check(g.state=="select","cabins")
	click(g.SPOTS[1]-Vector2(0,34))
	check(g.state=="profile" and g.selected==1 and g.focus==1,"no-motion focus from sprite")
	click(g.CROSS.get_center())
	check(g.state=="select" and g.focus==0,"close profile")
	g.smooth_camera=true
	for i in 3:
		click(g.SPOTS[i]-Vector2(0,46))
		check(g.state=="profile" and g.selected==i,"click operator")
		g.tick_camera(0.25)
		check(g.focus>0.0 and g.focus<1.0,"smooth focus")
		g.tick_camera(0.4)
		check(g.world(g.SPOTS[i]-Vector2(0,55)).distance_to(g.HOME)<1,"camera centered")
		click(g.NEXT.get_center())
		check(g.selected==(i+1)%3,"next")
		click(g.PREV.get_center())
		check(g.selected==i,"previous")
		g.tick_camera(1.0)
		click(g.ACCEPT.get_center())
		check(g.state=="deck" and g.deck_pos==g.SPOTS[i],"selection")
		g.tick_camera(1.0)
		tap(KEY_E)
		check(g.state=="deck","cannot deploy from far away")
		tap(KEY_ESCAPE)
		g.tick_camera(1.0)
	tap(KEY_ESCAPE)
	check(g.state=="title","return to title")
	tap(KEY_ENTER)
	tap(KEY_1)
	g.tick_camera(1.0)
	tap(KEY_ESCAPE)
	g.tick_camera(1.0)
	tap(KEY_S)
	check(g.selected==1,"S focuses second operator")
	tap(KEY_D)
	tap(KEY_A)
	check(g.hall=="penguin" and g.hall_slide>0 and g.selected==g.D.TEXAS,"D starts slide and ignores second input in transition")
	g._process(0.5)
	tap(KEY_A)
	g._process(0.5)
	check(g.hall==g.Halls.HOME and g.selected==1 and g.state=="select","A returns from safehouse with camera motion")
	tap(KEY_W)
	check(g.selected==0,"W focuses first operator")
	tap(KEY_RIGHT)
	check(g.selected==1 and g.hall==g.Halls.HOME,"right arrow cycles operators")
	tap(KEY_LEFT)
	check(g.selected==0,"left arrow cycles back")
	tap(KEY_ENTER)
	g.tick_camera(1.0)
	tap(KEY_ENTER)
	g.tick_camera(1.0)
	key(KEY_D,true)
	for i in 70:g._physics_process(1.0/60)
	key(KEY_D,false)
	key(KEY_W,true)
	for i in 24:g._physics_process(1.0/60)
	key(KEY_W,false)
	check(g.near_door() and g.hall==g.Halls.HOME,"D and W walk in deck mode")
	tap(KEY_E)
	check(g.state=="play" and g.selected==0 and g.depth==1,"start")
	var p=g.player
	key(KEY_W,true)
	for i in 10: g._physics_process(0.016)
	key(KEY_W,false)
	check(g.player.y<p.y,"W")
	key(KEY_J,true)
	for i in 41: g._physics_process(0.016)
	key(KEY_J,false)
	check(g.attack_time>0 and g.attack_time<0.29,"J held")
	tap(KEY_U)
	tap(KEY_I)
	tap(KEY_O)
	check(g.skill_cd.min()>0,"skills")
	check(g.buffs[1]==10 and g.skill_cd[1]==20,"I activates ten-second Spirit Burst")
	tap(KEY_TAB)
	var t=g.run_time
	g._physics_process(0.016)
	check(g.state=="pause" and g.run_time==t and g.buffs[1]==10 and g.skill_cd[1]==20,"pause freezes Spirit Burst")
	tap(KEY_ESCAPE)
	for i in 500:
		if g.room.cleared: break
		if i==0: key(KEY_J,true)
		g._physics_process(1.0/60)
	key(KEY_J,false)
	check(g.room.cleared,"playable clear")
	for i in 4:
		var next=g.cell+g.Plan.DIRS[i]
		if next in g.plan:
			g.player=g.DOORS[i]-Vector2(g.Plan.DIRS[i])*54
			var code=[KEY_D,KEY_S,KEY_A,KEY_W][i]
			key(code,true)
			for j in 7: g._physics_process(0.016)
			key(code,false)
			check(g.cell==next,"door transition")
			break
	for pos in g.plan:
		if g.plan[pos].exit:
			g.enter_room(pos,g.CENTER)
			break
	tap(KEY_E)
	check(g.depth==2,"E early exit")
	result_controls()
	hall_controls()
	spirit_controls()
	dash_controls()
	print("Input, results, halls and transitions. Failures: ",failures)
	quit(int(failures>0))
