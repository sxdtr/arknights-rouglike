extends SceneTree
var g
var failures=0
func _initialize():
	call_deferred("go")
func snap(id):
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	if img.save_png(OS.get_environment("SHOTS")+"/"+id+".png")!=OK:
		failures+=1
		printerr("FAIL: could not save ",id)
	return img

func same_region(a,b,rect):
	return a.get_region(rect).get_data()==b.get_region(rect).get_data()

func check_hover(base,hot,side):
	var area=Rect2i(g.Halls.guide_rect(side))
	var gain=Vector3.ZERO
	for y in range(area.position.y,area.end.y,2):
		for x in range(area.position.x,area.end.x,2):
			var d=hot.get_pixel(x,y)-base.get_pixel(x,y)
			gain+=Vector3(d.r,d.g,d.b)
	if gain[gain.min_axis_index()]<12 or not same_region(base,hot,Rect2i(g.Halls.guide_rect(-side))):
		printerr("FAIL: expected brighter white guide only on side ",side)
		failures+=1

func tap_key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func capture_halls():
	# Freeze the ambient animation for exact before/after hover comparisons.
	g.set_process(false)
	var left=g.Halls.guide_rect(-1).get_center()
	var right=g.Halls.guide_rect(1).get_center()
	var base=await snap("select")
	g.mouse_over(right)
	var hover=await snap("select_hover")
	check_hover(base,hover,1)
	g.mouse_over(left)
	hover=await snap("select_left_hover")
	check_hover(base,hover,-1)
	g.click(left)
	await snap("lungmen_notice")
	tap_key(KEY_S)
	var last_choice=g.selected
	tap_key(KEY_D)
	g._process(0.5)
	if g.hall!="penguin" or g.selected!=g.D.TEXAS or not g.roster().has(g.D.TEXAS):
		printerr("FAIL: D did not select the safehouse operator")
		failures+=1
	var penguin=await snap("penguin")
	g.mouse_over(left)
	g._process(0.6)
	var returning=await snap("penguin_return")
	for lights in [Rect2i(185,42,237,53),Rect2i(950,133,129,57),Rect2i(816,140,50,55),Rect2i(538,110,35,74)]:
		if same_region(penguin,returning,lights):
			printerr("FAIL: missing ambient light in ",lights)
			failures+=1
	g.click(Vector2(915,310))
	g.tick_camera(1.0)
	if g.state!="profile" or g.selected!=g.D.EXUSIAI:
		printerr("FAIL: workstation resident")
		failures+=1
	await snap("operator4")
	g.set_physics_process(false)
	g.deploy()
	g.tick_camera(1.0)
	for i in 21:g.step_deck(Vector2.LEFT,1.0/60)
	await snap("exusiai_walk")
	g.back()
	g.tick_camera(1.0)
	g.click(Vector2(294,258))
	g.tick_camera(1.0)
	await snap("operator3")
	g.deploy()
	g.tick_camera(1.0)
	g.set_physics_process(false)
	for i in 34:g.step_deck(Vector2.RIGHT,1.0/60)
	await snap("texas_walk")
	g.back()
	g.tick_camera(1.0)
	g.set_physics_process(true)
	tap_key(KEY_A)
	g._process(0.5)
	await snap("select_return")
	g.set_process(true)
	if g.hall!=g.Halls.HOME or g.state!="select" or g.selected!=last_choice:
		printerr("FAIL: hall return before portraits")
		failures+=1

func capture_visit():
	g.set_physics_process(false)
	g.deck_pos=Vector2(1034,409)
	await snap("deck_passage")
	tap_key(KEY_E)
	g._process(0.5)
	for i in 42:g.step_deck(Vector2.RIGHT,1.0/60)
	await snap("penguin_walk")
	var dest=Vector2(640,265)
	for i in 90:
		if g.deck_pos.distance_to(dest)<=5:break
		g.step_deck(g.deck_pos.direction_to(dest),1.0/60)
	g.step_deck(Vector2.ZERO,0)
	await snap("penguin_door")
	if g.hall!="penguin" or not g.near_door() or g.state!="deck":
		printerr("FAIL: safehouse visit")
		failures+=1
	tap_key(KEY_E)
	if g.state!="play" or g.depth!=1:
		printerr("FAIL: safehouse departure")
		failures+=1
	print("Hall render checks: ",failures," failures")

func texas_room():
	g.start_run(g.D.TEXAS)
	g.message_time=0
	g.hurt_time=0
	g.crates=g.crates.filter(func(c):return c.distance_to(g.player)>275)
	g.enemies.clear()
	for p in [Vector2(91,14),Vector2(-134,-58),Vector2(-65,149),Vector2(112,-142),Vector2(205,76)]:
		g.spawn(g.player+p,3)
		var e=g.enemies.back()
		e.hp=680
		e.max=680
		e.cd=9
	g.target()

func advance(frames):
	for i in frames:g._physics_process(1.0/60)

func storm_pixels(img,area,red):
	var n=0
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var c=img.get_pixel(x,y)
			var diff=c.r-c.b if red else c.b-c.r
			if diff>0.38 and maxf(c.r,c.b)>0.53:n+=1
	return n

func capture_texas():
	g.set_process(false)
	g.set_physics_process(false)
	texas_room()
	await snap("texas_idle")
	tap_key(KEY_J)
	advance(6)
	await snap("texas_basic")
	texas_room()
	tap_key(KEY_U)
	advance(19)
	tap_key(KEY_J)
	advance(6)
	await snap("texas_silence")
	texas_room()
	tap_key(KEY_I)
	advance(6)
	var down=await snap("texas_storm_down")
	advance(11)
	var first=await snap("texas_storm_red")
	advance(7)
	var up=await snap("texas_storm_up")
	advance(7)
	var both=await snap("texas_storm")
	# Show both tapered ends without any foreground actors covering the arcs.
	var actors=g.enemies
	g.enemies=[]
	await snap("texas_storm_clear")
	g.enemies=actors
	var right=Rect2i(715,330,87,84)
	var left=Rect2i(479,330,91,84)
	var red_width=storm_pixels(first,right,true)
	var blue_width=storm_pixels(both,left,false)
	var red_top=Rect2i(620,216,75,78)
	var blue_bottom=Rect2i(614,459,94,78)
	var down_ok=storm_pixels(down,red_top,true)>620 and storm_pixels(down,blue_bottom,true)<200
	var up_ok=storm_pixels(up,blue_bottom,false)>620 and storm_pixels(up,left,false)<200
	print("Storm, red / blue pixels: ",red_width," / ",blue_width,". Down / up: ",down_ok," / ",up_ok)
	if red_width<1400 or blue_width<1400 or not down_ok or not up_ok or storm_pixels(first,left,false)>200:
		printerr("FAIL: expected wide, staggered red downstroke and blue upstroke")
		failures+=1
	advance(12)
	var fading=await snap("texas_storm_fade")
	advance(18)
	var tail=await snap("texas_storm_tail")
	var red_first=storm_pixels(fading,red_top,true)
	var red_last=storm_pixels(fading,blue_bottom,true)
	var blue_first=storm_pixels(tail,blue_bottom,false)
	var blue_last=storm_pixels(tail,Rect2i(494,250,96,112),false)
	print("Fading, red start / tip and blue start / tip: ",red_first," / ",red_last," and ",blue_first," / ",blue_last)
	if red_first>=red_last or blue_first>=blue_last or red_last<112 or blue_last<112:
		printerr("FAIL: both cuts should fade from the start of each sweep")
		failures+=1
	advance(29)
	if g.fx.any(func(effect):return effect.kind=="storm"):
		printerr("FAIL: storm blades should have disappeared at 1.5 seconds")
		failures+=1
	texas_room()
	tap_key(KEY_I)
	advance(39)
	tap_key(KEY_J)
	advance(4)
	await snap("texas_red")
	advance(8)
	await snap("texas_blue")
	texas_room()
	tap_key(KEY_O)
	advance(19)
	await snap("texas_rain")
	advance(23)
	await snap("texas_fade")
	advance(17)
	g.player+=Vector2(106,0)
	advance(17)
	await snap("texas_follow")
	g.hp=0
	g._physics_process(0.016)
	await snap("texas_results")
	g.set_process(true)

func white_gain(image,base,rect):
	var count=0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var c=image.get_pixel(x,y)
			var d=c-base.get_pixel(x,y)
			if minf(c.r,minf(c.g,c.b))>0.49 and minf(d.r,minf(d.g,d.b))>0.23:count+=1
	return count

func capture_exusiai():
	g.set_process(false)
	g.set_physics_process(false)
	g.start_run(g.D.EXUSIAI)
	g.depth=4
	g.next_floor()
	g.crates.clear()
	g.enemies.clear()
	g.player=Vector2(366,373)
	g.message_time=0
	g.hurt_time=0
	g.spawn(Vector2(955,373),3)
	var target=g.enemies.back()
	target.hp=3000.0
	target.max=target.hp
	target.cd=20.0
	g.target()
	await snap("exusiai_idle")
	tap_key(KEY_U)
	advance(9)
	if g.bullets.size()!=3:
		printerr("FAIL: missing golden volley")
		failures+=1
	var volley=await snap("exusiai_burst")
	for bullet in g.bullets:
		var head=Vector2i(bullet.p.round())+Vector2i(0,-22)
		var lit=0
		for y in range(head.y-6,head.y+7):
			for x in range(head.x-26,head.x+3):
				var c=volley.get_pixel(x,y)
				if c.r>0.85 and c.g>0.6 and c.b<0.78:lit+=1
		if lit<20 or lit>58:
			printerr("FAIL: unexpected tracer area ",lit)
			failures+=1
	advance(14)
	if not g.fx.any(func(e):return e.kind=="ex_hit"):
		printerr("FAIL: missing impact")
		failures+=1
	await snap("exusiai_hit")
	advance(36)
	tap_key(KEY_I)
	advance(25)
	tap_key(KEY_J)
	advance(11)
	await snap("exusiai_barrage")
	advance(34)
	tap_key(KEY_O)
	advance(26)
	tap_key(KEY_J)
	advance(12)
	await snap("exusiai_overload")
	advance(11)
	await snap("exusiai_overload_hit")
	g.state="lost"
	await snap("exusiai_results")
	g.set_process(true)

func capture_dash():
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=false
	g.start_run(g.D.TEXAS)
	g.message_time=0
	g.hurt_time=0
	g.enemies.clear()
	g.crates=[Vector2(285,187),Vector2(343,187),Vector2(1005,547),Vector2(463,550)]
	for offset in [Vector2(313,0),Vector2(246,-128),Vector2(267,123)]:
		g.spawn(g.player+offset,1)
		g.enemies.back().cd=4.0
	g.target()
	var from=g.player
	g.Leaders.mark(g,from+Vector2(-185,96),156,2.0,12,"虫爆")
	g.warnings.back().time=1.13
	for row in [-1,0,1]:
		for j in range(-2,3):
			var pos=from+Vector2(69+96*j+abs(row)*32,row*79+5)
			g.projectile(pos,Vector2.LEFT,540,12,false,g.RED,7)
			if row<0:g.bullets.back().style="ice"
			if row>0:g.bullets.back().style="fire"
	var original=g.bullets.duplicate(true)
	await snap("dash_ready")
	tap_key(KEY_SHIFT)
	advance(4)
	var dash=await snap("dash")
	var crossing=g.bullets.any(func(b):return b.p.distance_to(g.player)<14)
	var effects=g.fx
	g.fx=[]
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var base=root.get_texture().get_image()
	g.fx=effects
	var dust=white_gain(dash,base,Rect2i(595,368,49,42))
	var wind=white_gain(dash,base,Rect2i(579,312,105,55))
	if not crossing or dust<22 or wind<32:
		printerr("FAIL: insufficient dash feedback or no bullet crossing")
		failures+=1
	advance(4)
	await snap("dash_after")
	var intact=g.bullets.size()==original.size() and g.armor==g.max_armor and g.hurt_time==0
	for i in g.bullets.size():
		intact=intact and g.bullets[i].p.is_equal_approx(original[i].p+original[i].v*(8.0/60))
	if not intact or not is_equal_approx(g.player.distance_to(from),52):
		printerr("FAIL: dash altered incoming trajectories or distance")
		failures+=1
	print("Dash pixels, dust / wind: ",dust," / ",wind,". Intact shots: ",g.bullets.size())
	# A real swept projectile crosses the guarded operator inside a boss room.
	g.start_run(2)
	g.depth=15
	g.next_floor()
	for cell in g.plan:
		if g.plan[cell].kind=="boss":
			g.enter_room(cell,Vector2(520,378))
			break
	g.message_time=0
	g.hurt_time=0
	tap_key(KEY_U)
	advance(42)
	g.enemies[0].cd=10
	g.bullets.clear()
	g.warnings.clear()
	g.projectile(g.player+Vector2.RIGHT*68,Vector2.LEFT,670,18,false,g.GOLD,13)
	g.bullets.back().style="javelin"
	tap_key(KEY_SHIFT)
	advance(4)
	await snap("dash_guard")
	advance(4)
	if not g.shield or g.player_stun>0 or g.bullets.size()!=1 or g.bullets[0].p.x>=g.player.x:
		printerr("FAIL: guarded javelin crossing")
		failures+=1
	g.smooth_camera=true
	g.start_run(0)
	g.crates.clear()
	g.enemies.clear()
	g.hurt_time=0
	g.message_time=0
	g.player=Vector2(394,391)
	g.spawn(Vector2(944,334),3)
	tap_key(KEY_O)
	advance(27)
	tap_key(KEY_J)
	advance(13)
	await snap("chimera_basic")
	tap_key(KEY_I)
	advance(21)
	advance(14)
	await snap("chimera")
	g.start_run(0)
	g.crates.clear()
	g.enemies.clear()
	g.message_time=0
	g.player=Vector2(305,395)
	g.spawn(Vector2(1070,304),3)
	g.enemies[0].cd=20.0
	g.enemies[0].hp=2000.0
	g.enemies[0].max=2000.0
	tap_key(KEY_I)
	advance(109)
	if g.bullets.filter(func(b):return b.orb).size()!=8 or g.skill_cd[1]!=20:
		printerr("FAIL: expected all eight orbs in the second volley")
		failures+=1
	await snap("spirit_burst")
	g.start_run(2)
	g.enemies.clear()
	g.hurt_time=0
	g.message_time=0
	g.spawn(g.player+Vector2(353,0),3)
	tap_key(KEY_I)
	tap_key(KEY_O)
	advance(21)
	tap_key(KEY_U)
	advance(4)
	await snap("synergy")
	g.set_process(true)

func capture_sheath():
	for side in [1,-1]:
		g.start_run(1)
		g.message_time=0
		g.hurt_time=0
		g.enemies.clear()
		g.crates=g.crates.filter(func(box):return box.distance_to(g.player)>248)
		g.spawn(g.player+Vector2(132*side,0),3)
		g.enemies[0].hp=200
		g.enemies[0].max=200
		g.target()
		if side==1:await snap("sheath_ready")
		tap_key(KEY_U)
		if side==1:await snap("sheath_cast")
		for i in 8:g._physics_process(1.0/60)
		var img=await snap("sheath_right" if side==1 else "sheath_left")
		var yellow=0
		for dx in range(57,202,2):
			for dy in range(-162,153,2):
				var color=img.get_pixel(int(g.player.x)+side*dx,int(g.player.y)+dy)
				if color.r>0.90 and color.g>0.78 and color.b<0.32:yellow+=1
		if yellow<180:
			printerr("FAIL: missing yellow sheath trail on side ",side)
			failures+=1
		print("Yellow sheath samples on side ",side,": ",yellow)

func capture_results():
	g.start_run(0)
	g.depth=g.D.total_floors()
	g.zone=g.D.theme_index(g.depth)
	g.kills=286
	g.run_time=2557.8
	g.coins=139
	g.inventory=[
		g.D.find_item("湖中神盾"),
		g.D.find_item("不灭的火炬"),
		g.D.find_item("古旧的蒸汽甲胄"),
		g.D.find_item("《世间的美与丑》"),
		g.D.find_item("白垩色治疗针"),
		g.D.find_item("凯旋号角"),
		g.D.find_item("发泡胶"),
		g.D.find_item("战壕沙袋"),
		g.D.find_item("王命凡形"),
		g.D.find_item("金酒之杯"),
		g.D.find_item("折戟-破釜沉舟"),
		g.D.find_item("战术背心"),
		g.D.find_item("老蒲扇"),
		g.D.find_item("*一点*加班费"),
		g.D.find_item("解约协议")
	]
	g.depth+=1
	g.next_floor()
	var top=await snap("win")
	g.results.scroll_to(366)
	var mid_scroll=await snap("win_scroll")
	g.results.scroll_to(g.results.max_scroll)
	var bottom=await snap("win_bottom")
	g.state="lost"
	var failed=await snap("lost")
	# Compare actual rendered pixels. Only the title is allowed to change.
	if not same_region(top,failed,Rect2i(0,130,1280,590)):
		printerr("FAIL: result layout changed between outcomes")
		failures+=1
	# Test a partially visible row at each edge, not just aligned rows.
	for other in [mid_scroll,bottom]:
		for rect in [Rect2i(0,0,1280,198),Rect2i(0,674,1280,46),Rect2i(0,198,512,476),Rect2i(964,198,16,476),Rect2i(991,198,289,476)]:
			if not same_region(top,other,rect):
				printerr("FAIL: overflow outside scroll panel ",rect)
				failures+=1
		if same_region(top,other,Rect2i(g.results.VIEW)):
			printerr("FAIL: scroll did not move rendered content")
			failures+=1
	g.start_run(1)
	g.depth=2
	g.kills=13
	g.run_time=129.4
	g.coins=19
	g.hp=0
	g._physics_process(0.01)
	await snap("lost_empty")
	g.start_run(2)
	g.depth=12
	g.kills=154
	g.run_time=1802.0
	g.coins=31
	g.inventory=[6,2,10,14]
	g.hp=0
	g._physics_process(0.01)
	g.results.update_pointer(g.results.RETURN_BUTTON.get_center())
	await snap("lost_hover")
	print("Results render checks: ",failures," failures")

func capture_shop():
	g.set_physics_process(false)
	g.set_process(false)
	g.start_run(g.D.TEXAS)
	g.depth=7
	g.next_floor()
	for cell in g.plan:
		if g.plan[cell].kind!="shop":continue
		g.enter_room(cell,Vector2(1110,586))
		g.hurt_time=0
		g.coins=50
		g.room.stock=[-1,g.D.find_item("金酒之杯"),g.D.find_item("发泡胶"),g.D.find_item("不灭的火炬"),g.D.find_item("战壕沙袋"),g.D.find_item("未知仪器")]
		await snap("shop")
		g.player=g.Shop.SLOTS[2]+Vector2(45,48)
		await snap("shop_detail")
		tap_key(KEY_E)
		if g.state!="play" or g.room.stock[2]!=g.Shop.SOLD or g.inventory.size()!=1:
			printerr("FAIL: walk-up purchase")
			failures+=1
		await snap("shop_sold")
		g.message_time=0
		g.player=g.Shop.SLOTS[0]+Vector2(-58,36)
		g.hp-=2
		await snap("shop_medkit")
		g.player=g.Shop.SLOTS[1]+Vector2(61,-30)
		g.coins=1
		tap_key(KEY_E)
		await snap("shop_poor")
		break
	# Exercise both outcomes through the same interaction as a normal run.
	var saved_rng=g.rng.state
	var captured={}
	for seed_id in 24:
		g.rng.seed=21945+seed_id
		g.start_run(g.D.TEXAS)
		for cell in g.plan:
			if g.plan[cell].kind=="treasure":
				g.enter_room(cell,g.CENTER+Vector2(86,40))
				break
		g.hurt_time=0
		tap_key(KEY_E)
		var shot="chest_coins" if g.inventory.is_empty() else "chest_relic"
		if not captured.has(shot) and g.room.used:
			advance(6)
			await snap(shot)
			captured[shot]=true
		if captured.size()==2:break
	if captured.size()!=2:
		printerr("FAIL: chest rewards")
		failures+=1
	g.rng.state=saved_rng
	g.set_process(true)

func capture_mobile():
	g=load("res://scenes/main.tscn").instantiate()
	g.touch.enabled=true
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.rng.seed=731
	await snap("mobile_title")
	g.title_action(2)
	g.adjust(g.Settings.MASTER,0,7.5)
	g.adjust(g.Settings.MUSIC,0,4.5)
	g.adjust(g.Settings.EFFECTS,0,8.0)
	g.muted=false
	await snap("mobile_settings")
	g.muted=true
	g.back()
	g.title_action(3)
	await snap("mobile_help")
	g.back()
	g.title_action(0)
	g.opening=0
	await snap("mobile_select")
	g.profile(0)
	g.tick_camera(1)
	await snap("mobile_profile")
	g.deploy()
	g.tick_camera(1)
	g.deck_pos=Vector2(617,296)
	await snap("mobile_deck")
	g.checkpoint.data={"depth":2}
	g.request_deployment()
	await snap("mobile_replace")
	g.checkpoint.data={}
	g.begin_deployment()
	g.message_time=0
	g.hurt_time=0
	g.player=Vector2(545,381)
	g.enemies.clear()
	g.crates.clear()
	for pos in [Vector2(810,345),Vector2(388,228),Vector2(930,238),Vector2(313,411)]:
		g.spawn(pos,1)
		g.enemies.back().hp=1500
		g.enemies.back().max=1500
		g.enemies.back().cd=12.0
	g.target()
	var ready=await snap("mobile_play")
	g.touch.press(g,2,g.Touch.STICK+Vector2(53,-28))
	g.touch.press(g,3,g.Touch.CENTERS[0])
	g.touch.press(g,4,g.Touch.CENTERS[1])
	g.touch.release(g,4,g.Touch.CENTERS[1],false)
	for n in 10:g._physics_process(1.0/60)
	g.touch.press(g,4,g.Touch.CENTERS[4])
	g.touch.release(g,4,g.Touch.CENTERS[4],false)
	for n in 4:g._physics_process(1.0/60)
	g.skill_cd[1]=12.3
	g.skill_cd[2]=23.7
	var held=await snap("mobile_cooldown")
	for p in g.Touch.CENTERS+[g.Touch.STICK]:
		if same_region(ready,held,Rect2i(Vector2i(p)-Vector2i(32,32),Vector2i(64,64))):
			failures+=1
			printerr("FAIL: touch feedback missing at ",p)
	g.touch.reset()
	g.inventory=range(28)
	g.state="pause"
	await snap("mobile_pause")
	g.open_settings()
	g.setting_action(g.Settings.EDIT)
	var editor=g.editor
	await snap("mobile_layout_default")
	editor.press(2,editor.draft.center_at(1))
	editor.drag(2,Vector2(864,390))
	await snap("mobile_layout_drag")
	editor.release(g,2,Vector2(864,390))
	editor.change(editor.SIZE,130)
	editor.change(editor.ALPHA,80)
	await snap("mobile_layout")
	editor.trigger(g,editor.FLIP)
	await snap("mobile_layout_left")
	editor.trigger(g,editor.SAVE)
	await snap("mobile_settings_saved")
	g.back()
	g.route_action(KEY_ENTER)
	var custom=await snap("mobile_custom")
	if same_region(held,custom,Rect2i(998,515,180,170)) or g.touch.button_at(Vector2(416,390))!=1:
		failures+=1
		printerr("FAIL: saved touch layout not applied")
	g.touch.restore({})
	g.state="abandon"
	await snap("mobile_abandon")
	g.state="reward"
	g.options=[14,24,91]
	g.choice=1
	await snap("mobile_reward")
	g.state="play"
	for cell in g.plan:
		if g.plan[cell].kind=="shop":
			g.enter_room(cell,g.Shop.SLOTS[5]+Vector2(61,25))
			break
	g.coins=56
	await snap("mobile_shop")
	g.state="lost"
	await snap("mobile_results")
	g.start_run(4)
	g.player=Vector2(1082,600)
	g.message_time=0
	g.hurt_time=0
	await snap("mobile_edge")
	g.music.stop()

func go():
	root.size=Vector2i(1280,720)
	if OS.get_cmdline_user_args().has("--mobile-only"):
		await capture_mobile()
		await create_timer(0.25).timeout
		quit(int(failures>0))
		return
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.muted=true
	g.rng.seed=7334
	await snap("title")
	g.checkpoint.data={"depth":15}
	g.menu_item=1
	await snap("resume")
	g.checkpoint.data={}
	g.title_action(2)
	await snap("settings")
	g.back()
	g.title_action(0)
	g.opening=0
	await capture_halls()
	for i in 3:
		g.profile(i)
		g.tick_camera(1.0)
		await snap("operator%d"%i)
		g.back()
		g.tick_camera(1.0)
	g.profile(0)
	g.tick_camera(1)
	g.deploy()
	g.tick_camera(1)
	await snap("deck")
	g.deck_pos=Vector2(640,265)
	await snap("door")
	await capture_visit()
	g.message_time=0
	g.hurt_time=0
	for i in 28: g._physics_process(0.016)
	g.cast(0)
	g.cast(2)
	g.cast(1)
	for i in 17:g._physics_process(1.0/60)
	g.attack()
	await snap("play")
	g.state="pause"
	await snap("pause")
	g.start_run(1)
	g.hurt_time=0
	g.message_time=0
	g.player=Vector2(472,365)
	g.enemies[0].p=Vector2(567,327)
	g.enemies[1].p=Vector2(644,303)
	g.enemies[0].hp=190
	g.enemies[0].max=190
	tap_key(KEY_U)
	g.cast(1)
	for i in 5:g._physics_process(1.0/60)
	await snap("chen")
	g.start_run(1)
	g.enemies.clear()
	g.crates.clear()
	g.message_time=0
	g.player=Vector2(472,365)
	g.spawn(Vector2(753,365),3)
	var target=g.enemies[0]
	target.hp=600.0
	target.max=target.hp
	target.cd=10.0
	tap_key(KEY_O)
	advance(58)
	if target.stun<2.8 or target.stun>3.0:
		printerr("FAIL: expected stun on the tenth cut")
		failures+=1
	await snap("chen_finisher")
	g.start_run(2)
	g.depth=9
	g.next_floor()
	for p in g.plan:
		if g.plan[p].exit: g.enter_room(p,Vector2(360,372))
	await snap("double_intro")
	g._physics_process(g.BOSS_INTRO_TIME)
	g.hurt_time=0
	g.cast(0)
	g.cast(1)
	g.cast(2)
	for e in g.enemies:g.boss_attack(e)
	for i in 45:g._physics_process(0.016)
	await snap("boss")
	g.state="reward"
	g.options=[g.D.find_item("湖中神盾"),g.D.find_item("王命凡形"),g.D.find_item("折戟-破釜沉舟")]
	await snap("reward")
	await capture_shop()
	for z in 6:
		g.start_run(z%3)
		g.depth=(z+1)*g.D.FLOORS_PER_THEME
		g.next_floor()
		for p in g.plan:
			if g.plan[p].exit:g.enter_room(p,Vector2(384,393))
		if z==3:
			await snap("intro")
			g._physics_process(1.11)
			await snap("slide")
		g._physics_process(g.BOSS_INTRO_TIME)
		g.hurt_time=0
		g.message_time=0
		g.aim=Vector2.RIGHT
		g.facing=1
		for e in g.enemies:
			e.p.x=848
			if z==2 and e.boss==2:e.hp*=0.74
			if z>=3:
				g.strike(e,e.max*0.53,g.Damage.TRUE)
				e.stun=0
				e.flash=0
				g.fx.clear()
			if z==4:await snap("patriot")
			g.boss_attack(e)
		for j in 38:
			g._physics_process(1.0/60)
			g._process(1.0/60)
		await snap("leader%d"%z)
		if z==3:
			g.hurt(11,true)
			await snap("chill")
			g.hurt_time=0
			g.hurt(11,true)
			await snap("freeze")
		if z==5:
			g.player.y=511
			g.boss_attack(g.enemies[0])
			for j in 35:g._physics_process(1.0/60)
			await snap("channel")
			g.player.y=g.rain.y
			for j in 155:g._physics_process(1.0/60)
			await snap("rain")
			for j in 160:g._physics_process(1.0/60)
			g.projectile(g.player+Vector2.RIGHT*64,Vector2.LEFT,256,12,false,g.Leaders.FLAME,9)
			g.bullets.back().style="fire"
			for j in 33:g._physics_process(1.0/60)
			await snap("burn")
		if z==4:
			g.player.y+=132
			for j in 66:
				g._physics_process(1.0/60)
				g._process(1.0/60)
			await snap("spear")
			g.player.y-=132
			for j in 85:
				g._physics_process(1.0/60)
				g._process(1.0/60)
			await snap("straight")
	g.start_run(1)
	g.depth=4
	g.next_floor()
	g.enemies.clear()
	g.message_time=0
	g.hurt_time=0
	g.player=Vector2(378,418)
	g.spawn(Vector2(530,373),3,-1,3)
	g.spawn(Vector2(842,360),4,-1,4)
	g.cast(0)
	g.strike(g.enemies.back(),500,g.Damage.TRUE)
	for j in 64:g._physics_process(1.0/60)
	await snap("slug")
	for j in 70:g._physics_process(1.0/60)
	await snap("detonation")
	g.start_run(0)
	g.depth=10
	g.next_floor()
	g.enemies.clear()
	g.message_time=0
	g.hurt_time=0
	g.player=Vector2(615,378)
	g.crates=g.crates.filter(func(c):return c.distance_to(g.player)>270)
	for offset in [Vector2(-132,31),Vector2(73,-21)]:
		g.spawn(g.player+offset,4,-1,4)
		g.enemies.back().cd=8.0
	g.strike(g.enemies[0],g.enemies[0].hp,g.Damage.TRUE)
	for j in 61:g._physics_process(1.0/60)
	g.strike(g.enemies[0],g.enemies[0].hp,g.Damage.TRUE)
	for j in 32:g._physics_process(1.0/60)
	await snap("ice_fuses")
	for j in 39:g._physics_process(1.0/60)
	await snap("ice_impact")
	for j in 71:g._physics_process(1.0/60)
	await snap("ice_freeze")
	for i in 3:
		g.start_run(i)
		g.hurt_time=0
		g.message_time=0
		g.enemies[0].p=g.player+Vector2(180,20)
		g.target()
		await snap("weapon%d"%i)
		if i==1:
			g.enemies[0].p=g.player+Vector2(87,0)
			g.attack()
			for j in 7:g._physics_process(1.0/60)
			await snap("slash")
			for j in 10:g._physics_process(1.0/60)
			g.enemies[0].p=g.player-Vector2(93,12)
			g.attack()
			for j in 6:g._physics_process(1.0/60)
			await snap("slash_left")
	await capture_sheath()
	await capture_texas()
	await capture_exusiai()
	await capture_dash()
	await capture_results()
	g.music.stop()
	g.queue_free()
	await process_frame
	await capture_mobile()
	await create_timer(0.25).timeout
	quit(int(failures>0))
