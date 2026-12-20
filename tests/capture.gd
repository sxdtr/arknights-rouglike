extends SceneTree
var g
var failures=0
func _initialize():
	call_deferred("go")
func snap(id=""):
	g.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	if id!="" and img.save_png(OS.get_environment("SHOTS")+"/"+id+".png")!=OK:
		failures+=1
		printerr("FAIL: could not save ",id)
	return img

func same_region(a,b,rect):
	return a.get_region(rect).get_data()==b.get_region(rect).get_data()

func check_hover(base,hot,side):
	var area=Rect2i(g.Halls.guide_rect(side,g.hall))
	var gain=Vector3.ZERO
	for y in range(area.position.y,area.end.y,2):
		for x in range(area.position.x,area.end.x,2):
			var d=hot.get_pixel(x,y)-base.get_pixel(x,y)
			gain+=Vector3(d.r,d.g,d.b)
	if gain[gain.min_axis_index()]<12 or not same_region(base,hot,Rect2i(g.Halls.guide_rect(-side,g.hall))):
		printerr("FAIL: expected brighter white guide only on side ",side)
		failures+=1

func tap_key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func bright_pixels(frame:Image,area:Rect2i) -> int:
	var count=0
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var c=frame.get_pixel(x,y)
			if minf(c.r,minf(c.g,c.b))>0.55:count+=1
	return count

func check_guide(frame,side):
	var box=Rect2i(g.Halls.guide_rect(side,g.hall))
	var arrow=bright_pixels(frame,Rect2i(box.position+Vector2i(5 if side<0 else 73,1),Vector2i(72,box.size.y-2)))
	var words=bright_pixels(frame,Rect2i(box.position+Vector2i(76 if side<0 else 6,box.size.y/2-51),Vector2i(66,101)))
	print(g.hall," side ",side," pixels, arrow / label: ",arrow," / ",words)
	if arrow<380 or words<250:
		printerr("FAIL: illegible hall guide ",g.hall," side ",side)
		failures+=1

func check_hall_lights(base,lamps):
	g.mouse_over(Vector2.ZERO)
	g._process(0.70)
	var pulse=await snap(g.hall+"_lights")
	for lamp in lamps:
		if same_region(base,pulse,lamps[lamp]):
			printerr("FAIL: missing ",g.hall," light pulse on ",lamp)
			failures+=1
	# The Sui residents now stand along the top and bottom of the emblem.
	var floor_region=Rect2i(520,370,235,80) if g.hall=="yan" else Rect2i(490,334,300,265)
	if g.hall=="siracusa":floor_region=Rect2i(584,361,159,203)
	if not same_region(base,pulse,floor_region):
		printerr("FAIL: the floor insignia should remain unlit")
		failures+=1
	g.smooth_camera=false
	var still=await snap()
	g._process(0.7)
	if not same_region(still,await snap(),Rect2i(g.SCREEN)):
		printerr("FAIL: motion setting must freeze ",g.hall," ambient effects")
		failures+=1
	g.smooth_camera=true

func capture_yan():
	var resident=g.selected
	g.click(g.Halls.guide_rect(-1,"lungmen").get_center())
	g._process(g.Halls.SLIDE_TIME/2)
	await snap("yan_transition")
	g._process(g.Halls.SLIDE_TIME)
	g.clock=0.0
	var hall=await snap("yan")
	if g.hall!="yan" or not g.roster().has(g.selected) or g.roster().size()!=7 or not g.guides_visible():
		printerr("FAIL: Yan visit")
		failures+=1
	check_guide(hall,1)
	check_guide(hall,-1)
	var right=g.Halls.guide_rect(1,"yan").get_center()
	g.mouse_over(right)
	check_hover(hall,await snap("yan_return"),1)
	await check_hall_lights(hall,{
		"paper":Rect2i(144,91,58,52), "flame":Rect2i(442,191,25,20),
		"west jade":Rect2i(551,115,21,45), "east jade":Rect2i(709,115,21,45),
		"palace":Rect2i(992,80,48,49), "hotpot":Rect2i(941,174,37,21)
	})
	for id in g.roster():
		g.click(g.roster()[id]-Vector2(0,56))
		g.tick_camera(1.0)
		if g.state!="profile" or g.selected!=id:
			printerr("FAIL: Sui profile ",id)
			failures+=1
		var profile=await snap("operator"+str(id))
		if id==g.D.WANG and bright_pixels(profile,Rect2i(882,427,10,96))>0:
			failures+=1
			printerr("FAIL: Wang profile needs a clear margin before the skill panel")
		tap_key(KEY_ESCAPE)
		g.tick_camera(1.0)
	g.click(right)
	g._process(0.5)
	if g.hall!="lungmen" or g.selected!=resident:
		printerr("FAIL: Yan exit should restore the active station operator")
		failures+=1

func capture_lungmen(left):
	var previous=g.selected
	g.click(left)
	g._process(g.Halls.SLIDE_TIME/2)
	await snap("lungmen_transition")
	g._process(g.Halls.SLIDE_TIME)
	g.clock=0.0
	var station=await snap("lungmen")
	if g.hall!="lungmen" or g.selected!=g.D.CHEN or g.roster().size()!=4 or g.hall_slide>0 or not g.guides_visible():
		printerr("FAIL: Lungmen arrival")
		failures+=1
	check_guide(station,-1)
	check_guide(station,1)
	g.mouse_over(g.Halls.guide_rect(-1,"lungmen").get_center())
	check_hover(station,await snap("lungmen_yan_hover"),-1)
	var right=g.Halls.guide_rect(1,"lungmen").get_center()
	g.mouse_over(right)
	check_hover(station,await snap("lungmen_return"),1)
	# Fixed screen regions correspond to the visible fixtures on the actual plate.
	await check_hall_lights(station,{
		"ceiling":Rect2i(171,71,77,20), "cabinet":Rect2i(193,117,59,70),
		"door":Rect2i(552,97,22,54), "track":Rect2i(830,98,35,31),
		"lattice":Rect2i(1015,175,75,19)
	})
	await capture_yan()
	g.mouse_over(g.roster()[g.D.LIN]-Vector2(0,60))
	await snap("lungmen_lin")
	for id in g.roster():
		g.profile(id)
		g.tick_camera(1)
		await snap("operator%d"%id)
		g.back()
		g.tick_camera(1)
	g.click(right)
	g._process(0.5)
	if g.hall!=g.Halls.HOME or g.selected!=previous:
		printerr("FAIL: right guide should restore the active Rhodes operator")
		failures+=1

func capture_siracusa(penguin):
	var staff_profiles=[]
	var resident=g.selected
	var east=g.passage_sign(1).get_center()
	check_guide(penguin,-1)
	check_guide(penguin,1)
	g.mouse_over(east)
	check_hover(penguin,await snap("penguin_siracusa_hover"),1)
	g.click(east)
	g._process(g.Halls.SLIDE_TIME/2)
	await snap("siracusa_transition")
	g._process(g.Halls.SLIDE_TIME)
	g.clock=0.0
	var hall=await snap("siracusa")
	if g.hall!="siracusa" or g.roster().keys()!=range(15,22) or not g.roster().has(g.selected) or not g.guides_visible():
		printerr("FAIL: Siracusa visit")
		failures+=1
	check_guide(hall,-1)
	check_guide(hall,1)
	var west=g.passage_sign(-1).get_center()
	g.mouse_over(west)
	check_hover(hall,await snap("siracusa_return"),-1)
	await check_hall_lights(hall,{
		"shade":Rect2i(267,102,88,16), "left pendant":Rect2i(183,96,16,22),
		"right pendant":Rect2i(418,96,16,22), "fitting room":Rect2i(233,124,15,19),
		"door":Rect2i(520,120,16,25), "jackets":Rect2i(833,99,22,23),
		"window":Rect2i(1089,105,32,50), "tea lamp":Rect2i(1124,183,17,19)
	})
	for id in g.roster():
		g.click(g.roster()[id]-Vector2(0,56))
		g.tick_camera(1.0)
		if g.state!="profile" or g.selected!=id:
			failures+=1
			printerr("FAIL: Siracusa profile ",id)
		var profile=await snap("operator"+str(id))
		if id in [g.D.SUZURAN,g.D.ANGELINA]:
			staff_profiles.append(profile.get_region(Rect2i(404,35,472,544)))
		tap_key(KEY_ESCAPE)
		g.tick_camera(1.0)
	if staff_profiles.size()==2:save_gallery(staff_profiles,2,"staff_profiles")
	g.click(west)
	g._process(0.5)
	if g.hall!="penguin" or g.selected!=resident:
		printerr("FAIL: Siracusa exit should restore the active Penguin operator")
		failures+=1

func capture_ring():
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=true
	g.title_action(0)
	g.opening=0
	var visited={}
	for step in g.Halls.ROOMS.size():
		var id=g.hall
		if visited.has(id) or not g.guides_visible():
			printerr("FAIL: repeated or unreachable hall ",id)
			failures+=1
			break
		visited[id]=true
		var current=await snap("ring_"+id)
		check_guide(current,-1)
		check_guide(current,1)
		g.click(g.passage_sign(1).get_center())
		if id in ["blacksteel","siracusa"]:
			g._process(g.Halls.SLIDE_TIME*0.5)
			await snap("slide_"+id)
		g._process(0.5)
	if g.hall!=g.Halls.HOME or visited.size()!=27:failures+=1
	g.profile(0)
	g.deploy()
	g.tick_camera(1)
	for i in 3:
		g.switch_hall(-1)
		g._process(0.5)
	g.deck_pos=Vector2(640,265)
	await snap("ring_door")
	if g.hall!="blacksteel" or not g.near_door():failures+=1
	g.touch.enabled=true
	g.deck_pos=Vector2(690,480)
	g.switch_hall(1)
	g._process(0.5)
	await snap("ring_touch")
	if g.hall!="yan" or g.selected!=0:failures+=1
	print("Ring captures: ",visited.size(),"  Failures: ",failures)

func capture_halls():
	# Only the scripted pointer and key events may change hover or selection
	# between the two screenshots, even if the desktop cursor is moving.
	g.set_process_input(false)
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
	await capture_lungmen(left)
	tap_key(KEY_S)
	var last_choice=g.selected
	tap_key(KEY_D)
	g._process(0.5)
	if g.hall!="penguin" or g.selected!=g.D.TEXAS or not g.roster().has(g.D.TEXAS):
		printerr("FAIL: D did not select the safehouse operator")
		failures+=1
	var penguin=await snap("penguin")
	await capture_siracusa(penguin)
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

func capture_passage(name,side):
	# Compare the same highlighted guide with the visitor away and at the edge.
	# The operator can cover the floor marking, but it must not jump inward.
	var running=g.is_processing()
	g.set_process(false)
	var foot=g.deck_pos
	var box=g.Halls.guide_rect(side,g.hall)
	g.deck_pos=Vector2(640,520)
	g.mouse_over(box.get_center())
	var before=await snap(name+"_before" if name=="yan_passage" else "")
	g.mouse_over(Vector2.ZERO)
	g.deck_pos=foot
	var at_edge=await snap(name)
	var inner=Rect2i(848 if side>0 else 336,int(box.position.y),96,int(box.size.y))
	if g.near_passage()!=side or g.passage_sign(side)!=box or not same_region(before,at_edge,inner):
		printerr("FAIL: displaced guide in ",name)
		failures+=1
	if bright_pixels(at_edge,Rect2i(box))<400:
		printerr("FAIL: missing fixed guide in ",name)
		failures+=1
	g.set_process(running)

func capture_yan_visit():
	g.step_deck(Vector2.DOWN,(425.0-g.deck_pos.y)/302.0)
	g.step_deck(Vector2.LEFT,445.0/302.0)
	g.step_deck(Vector2.ZERO,0)
	await capture_passage("lungmen_yan_passage",-1)
	tap_key(KEY_E)
	g._process(0.5)
	for i in 42:g.step_deck(Vector2.LEFT,1.0/60)
	await snap("yan_walk")
	g.step_deck(Vector2.LEFT,(g.deck_pos.x-640.0)/302.0)
	g.step_deck(Vector2.UP,1.0)
	g.step_deck(Vector2.ZERO,0)
	await snap("yan_door")
	if g.hall!="yan" or not g.near_door() or g.state!="deck" or g.selected!=0:
		printerr("FAIL: visiting operator at Yan door")
		failures+=1
	g.step_deck(Vector2.DOWN,(520.0-g.deck_pos.y)/302.0)
	g.step_deck(Vector2.RIGHT,440.0/302.0)
	g.step_deck(Vector2.ZERO,0)
	await capture_passage("yan_passage",1)
	tap_key(KEY_E)
	g._process(0.5)
	g.step_deck(Vector2.RIGHT,(640.0-g.deck_pos.x)/302.0)

func capture_siracusa_visit():
	g.deck_pos=Vector2(1090,506)
	await capture_passage("penguin_siracusa_passage",1)
	tap_key(KEY_E)
	g._process(0.5)
	for i in 42:g.step_deck(Vector2.RIGHT,1.0/60)
	await snap("siracusa_walk")
	g.step_deck(Vector2.RIGHT,(640.0-g.deck_pos.x)/302.0)
	g.step_deck(Vector2.UP,1.0)
	g.step_deck(Vector2.ZERO,0)
	await snap("siracusa_door")
	if g.hall!="siracusa" or not g.near_door() or g.state!="deck" or g.selected!=0:
		printerr("FAIL: visiting operator at Siracusa door")
		failures+=1
	g.step_deck(Vector2.DOWN,(506.0-g.deck_pos.y)/302.0)
	g.step_deck(Vector2.LEFT,450.0/302.0)
	g.step_deck(Vector2.ZERO,0)
	await capture_passage("siracusa_passage",-1)
	tap_key(KEY_E)
	g._process(0.5)
	if g.hall!="penguin" or g.selected!=0:
		printerr("FAIL: visitor should return to the safehouse")
		failures+=1

func capture_visit():
	g.set_physics_process(false)
	g.deck_pos=Vector2(198,465)
	tap_key(KEY_E)
	g._process(0.5)
	for i in 45:g.step_deck(Vector2.LEFT,1.0/60)
	await snap("lungmen_walk")
	g.step_deck(Vector2.LEFT,(g.deck_pos.x-640.0)/302.0)
	g.step_deck(Vector2.UP,1.0)
	g.step_deck(Vector2.ZERO,0)
	await snap("lungmen_door")
	if g.hall!="lungmen" or not g.near_door() or g.state!="deck" or g.selected!=0:
		printerr("FAIL: visiting operator at Lungmen door")
		failures+=1
	await capture_yan_visit()
	g.step_deck(Vector2.DOWN,(520.0-g.deck_pos.y)/302.0)
	g.step_deck(Vector2.RIGHT,440.0/302.0)
	g.step_deck(Vector2.ZERO,0)
	await capture_passage("lungmen_passage",1)
	tap_key(KEY_E)
	g._process(0.5)
	g.deck_pos=Vector2(1034,409)
	await capture_passage("deck_passage",1)
	tap_key(KEY_E)
	g._process(0.5)
	for i in 42:g.step_deck(Vector2.RIGHT,1.0/60)
	await snap("penguin_walk")
	await capture_siracusa_visit()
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
	if g.state!="terminal" or g.selected!=0:failures+=1
	tap_key(KEY_ENTER)
	if g.state!="play" or g.depth!=1:
		printerr("FAIL: safehouse departure")
		failures+=1
	print("Hall render checks: ",failures," failures")

func squad_room(id):
	g.start_run(id)
	g.message_time=0
	g.hurt_time=0
	g.crates.clear()
	g.enemies.clear()
	for offset in [Vector2(113,25),Vector2(113,-90),Vector2(-158,-38),Vector2(8,168),Vector2(251,49)]:
		g.spawn(g.player+offset,3)
		var enemy=g.enemies.back()
		if id==g.D.SWIRE:enemy.p=g.player+offset*1.72
		enemy.hp=860
		enemy.max=860
		enemy.cd=9
	g.target()

func sui_room(id):
	g.rng.seed=7129
	g.clock=0.4
	squad_room(id)
	var positions=[Vector2(182,-2),Vector2(159,-168),Vector2(-222,-84),Vector2(-123,163),Vector2(261,114)]
	for i in positions.size():
		g.enemies[i].p=g.player+positions[i]
	g.target()

func save_gallery(images,columns,name):
	var cell=images[0].get_size()
	var size=cell*Vector2i(columns,ceili(float(images.size())/columns))
	var sheet=Image.create_empty(size.x,size.y,false,images[0].get_format())
	for i in images.size():
		sheet.blit_rect(images[i],Rect2i(Vector2i.ZERO,cell),cell*Vector2i(i%columns,floori(float(i)/columns)))
	sheet.resize(size.x*2,size.y*2,Image.INTERPOLATE_NEAREST)
	if sheet.save_png(OS.get_environment("SHOTS")+"/"+name+".png")!=OK:failures+=1

func capture_weapons():
	g.set_process(false)
	g.set_physics_process(false)
	g.opening=0
	for id in [2,g.D.DUSK,g.D.PENANCE]:
		g.hall=g.Halls.residence(id)
		g.profile(id)
		g.tick_camera(1)
		var frame=await snap("operator"+str(id))
		if g.hit(g.CROSS.get_center())!=-1 or bright_pixels(frame,Rect2i(43,41,26,26))>70:
			printerr("FAIL: unexpected close button on profile ",id)
			failures+=1
	var sword=[]
	for side in [-1,1]:
		sui_room(g.D.DUSK)
		g.enemies.resize(1)
		g.enemies[0].p=g.player+Vector2(250*side,0)
		g.enemies[0].stun=2
		g.target()
		for ticks in [0,3,5,10]:
			if ticks==3:g.attack()
			advance(ticks)
			var frame=await snap()
			sword.append(frame.get_region(Rect2i(Vector2i(g.player)-Vector2i(90,96),Vector2i(180,151))))
	save_gallery(sword,4,"dusk_sword")
	var gear=[]
	var strikes=[]
	for id in [g.D.ANGELINA,g.D.PENANCE,g.D.VULPISFOGLIA,g.D.VIGIL,g.D.SUZURAN,g.D.LAPPLAND,g.D.BELLONE,g.D.HOSHIGUMA]:
		sui_room(id)
		var img=await snap()
		gear.append(img.get_region(Rect2i(Vector2i(g.player)-Vector2i(62,98),Vector2i(190,152))))
	save_gallery(gear,4,"weapons")
	var staves=[]
	for id in [g.D.SUZURAN,g.D.ANGELINA]:
		for action in [-1,0,1,2]:
			sui_room(id)
			if action==-1:
				g.aim=Vector2.LEFT
			else:
				if action>0:
					g.cast(action)
					advance(23)
				g.attack()
				advance(6 if action==2 else 3)
			g.message_time=0
			var shot=await snap()
			staves.append(shot.get_region(Rect2i(Vector2i(g.player)-Vector2i(82,101),Vector2i(196,162))))
	save_gallery(staves,4,"staff_actions")
	for pair in [[g.D.BELLONE,4],[g.D.VULPISFOGLIA,6],[g.D.HOSHIGUMA,9],[g.D.PENANCE,10]]:
		sui_room(pair[0])
		g.enemies[0].p=g.player+Vector2(195,0)
		for enemy in g.enemies:enemy.stun=2
		g.attack()
		advance(pair[1])
		var img=await snap(g.hero[4]+"_swing")
		strikes.append(img.get_region(Rect2i(Vector2i(g.player)-Vector2i(80,123),Vector2i(227,227))))
	save_gallery(strikes,2,"melee")

func capture_tailors():
	g.set_process(false)
	g.set_physics_process(false)
	for id in range(15,22):
		for key in 4:
			sui_room(id)
			var melee=id in [g.D.PENANCE,g.D.VULPISFOGLIA,g.D.BELLONE]
			if (melee and not (id==g.D.PENANCE and key==2)) or id==g.D.SUZURAN:
				for e in g.enemies:e.p=g.player+(e.p-g.player)*(0.49 if melee else 0.76)
			if id==g.D.PENANCE and key==0:g.enemies[0].p=g.player+Vector2(64,0)
			g.target()
			var base=await snap()
			if key>0:g.cast(key-1)
			var instant=(key==1 and melee) or (key==2 and id in [g.D.VIGIL,g.D.VULPISFOGLIA,g.D.PENANCE])
			if not instant:
				advance(23 if key>0 else 1)
				g.attack()
			var wait_frames=5
			if id==g.D.PENANCE and key in [0,1]:wait_frames=11
			if id==g.D.PENANCE and key==3:wait_frames=19
			if id==g.D.PENANCE and key==2:wait_frames=69
			if id==g.D.LAPPLAND and key==1:wait_frames=8
			if id==g.D.LAPPLAND and key==2:wait_frames=10
			if id==g.D.ANGELINA and key==2:wait_frames=2
			if id==g.D.BELLONE:wait_frames=4
			advance(wait_frames)
			var tag=g.hero[4]+"_"+"juio"[key]
			var shot=await snap(tag)
			if same_region(base,shot,Rect2i(385,196,520,350)) or g.state!="play" or (key>0 and g.skill_cd[key-1]<=0):
				printerr("FAIL: no combat change ",tag)
				failures+=1
		g.state="lost"
		await snap(g.hero[4]+"_results")
	sui_room(g.D.LAPPLAND)
	g.enemies.resize(1)
	g.enemies[0].hp=5000
	g.enemies[0].max=5000
	g.enemies[0].stun=3
	g.cast(2)
	advance(85)
	await snap("lappland_pack")
	var wind=[]
	sui_room(g.D.ANGELINA)
	g.cast(2)
	for i in 6:
		advance(12)
		var still=await snap()
		wind.append(still.get_region(Rect2i(Vector2i(g.player)-Vector2i(99,101),Vector2i(198,156))))
	save_gallery(wind,3,"angelina_wind")

func capture_population():
	var previous_failures=failures
	# A naturally rolled floor with the maximum regular wave and an elite
	# room. Keep both spawn origins equal for a side-by-side comparison.
	g.set_process(false)
	g.set_physics_process(false)
	g.start_run(g.D.LING)
	g.depth=18
	g.rng.seed=51625
	g.next_floor()
	g.clock=1.0
	g.message_time=0
	g.hurt_time=0
	g.target()
	var base_hp={}
	for e in g.enemies:base_hp[e.kind]=e.max
	if g.room.kind!="fight" or g.enemies.size()!=12:
		printerr("FAIL: expected twelve enemies in the regular wave")
		failures+=1
	await snap("fight_wave")
	var matched=0
	for c in g.plan:
		if g.plan[c].kind!="elite":continue
		g.enter_room(c,g.CENTER)
		g.hurt_time=0
		g.target()
		for e in g.enemies:
			if not base_hp.has(e.kind):continue
			matched+=1
			if not is_equal_approx(e.max,base_hp[e.kind]*1.65*1.30):
				printerr("FAIL: elite life scaling on floor 18")
				failures+=1
		await snap("elite_wave")
		break
	if matched==0 or g.enemies.size()!=7:
		printerr("FAIL: expected seven enemies and matching archetypes in the elite wave")
		failures+=1
	print("Population render checks: ",matched," elite HP comparisons, ",failures-previous_failures," failures")

func patriot_arena(step):
	g.set_process(false)
	g.set_physics_process(false)
	g.rng.seed=4482
	g.clock=1.4
	g.start_run(g.D.DUSK)
	g.depth=15
	g.next_floor()
	for c in g.plan:
		if g.plan[c].kind=="boss":
			g.enter_room(c,Vector2(438,372) if step==2 else Vector2(502,372))
			break
	g.hurt_time=0
	g.message_time=0
	g.boss_intro=0
	var e=g.enemies[0]
	e.p=Vector2(766 if step==2 else 981,372)
	g.strike(e,e.max*0.54,g.Damage.TRUE)
	e.step=step
	e.stun=0.0
	e.flash=0.0
	g.fx.clear()
	g.boss_attack(e)

func capture_patriot():
	var previous_failures=failures
	patriot_arena(2)
	advance(36)
	var lead=await snap("patriot_lanes")
	advance(86)
	var shots=await snap("patriot_shield")
	if g.bullets.size()!=66 or not g.warnings.is_empty() or same_region(lead,shots,Rect2i(535,150,464,426)):
		failures+=1
		printerr("FAIL: missing third shield salvo")
	patriot_arena(6)
	advance(24)
	g.touch.move=Vector2.UP
	advance(20)
	var cross=await snap("patriot_cross")
	advance(12)
	g.touch.move=Vector2.ZERO
	advance(56)
	var burst=await snap("patriot_burst")
	if g.armor!=g.max_armor or g.bullets.size()!=40 or same_region(cross,burst,Rect2i(269,183,420,420)):
		failures+=1
		printerr("FAIL: phase two cross and open corridor")
	print("Patriot render checks: ",failures-previous_failures," failures")

const Xianjing=preload("res://scripts/xianjing.gd")

func xianjing_duel(side):
	sui_room(g.D.LING)
	g.enemies.clear()
	g.spawn(g.player+Vector2(side*208,4),1)
	var enemy=g.enemies[0]
	enemy.cd=30.0
	# Hold a clear side view without the visual rings of the bind status.
	enemy.phase=-g.clock
	enemy.hp=860
	enemy.max=860
	g.target()
	g.cast(2)
	return enemy

func capture_xianjing():
	var camera=root.canvas_transform
	var motion=g.smooth_camera
	for side in [1,-1]:
		g.smooth_camera=side==1
		var enemy=xianjing_duel(side)
		var focus=g.player+Vector2(side*110,-29)
		root.canvas_transform=Transform2D(0.0,Vector2.ONE*3.15,0.0,Vector2(640,360)-focus*3.15)
		# A real second swing, after the merging flash has cleared.
		for step in [[96,"rest",0],[9,"lift",1],[8,"cut",2],[7,"return",3]]:
			advance(step[0])
			var id="xianjing_"+step[1]+("_left" if side<0 else "")
			var img=await snap(id)
			if g.sui.spirits.size()!=1:
				failures+=1
				printerr("FAIL: missing fused dragon in ",id)
				break
			var s=g.sui.spirits[0]
			var pose=Xianjing.stance(s,enemy)
			var grip=Xianjing.grip_transform(Xianjing.flight_origin(s,pose),pose)
			var steel=root.canvas_transform*(grip*Vector2(28,-1.5))
			var bright=0
			for i in range(-3,4):
				for j in range(-3,4):
					var c=img.get_pixelv(Vector2i(steel)+Vector2i(i,j))
					if c.r>0.67 and c.g>0.84 and c.b>0.87:bright+=1
			if pose.frame!=step[2] or pose.face!=side or bright<3:
				failures+=1
				printerr("FAIL: ",id," pose ",pose," blade pixels ",bright)
	root.canvas_transform=camera
	g.smooth_camera=motion

# Sample the actual equipment outside the body. A change in the actor's
# pose alone would also pass a whole-frame comparison if the prop vanished.
func check_sui_detail(img,side,detail,cast):
	var offset=detail[int(cast)]*Vector2(side,1)
	var center=Vector2i(root.canvas_transform*(g.player+Vector2.DOWN*19+offset))
	var count=0
	for y in range(-8,9):
		for x in range(-8,9):
			var d=img.get_pixelv(center+Vector2i(x,y))-detail[2]
			if maxf(absf(d.r),maxf(absf(d.g),absf(d.b)))<0.13:count+=1
	if count<5:
		failures+=1
		printerr("FAIL: missing equipment accent ",g.hero[4]," facing ",side," cast ",cast," pixels ",count)

func capture_sui_gear():
	var camera=root.canvas_transform
	var motion=g.smooth_camera
	var focus=g.CENTER+Vector2.UP*24
	root.canvas_transform=Transform2D(0.0,Vector2.ONE*4.0,0.0,Vector2(640,360)-focus*4.0)
	# Idle and release coordinates in the 84 px sprite, then accent colour.
	var details={
		g.D.WANG:[Vector2(-58,-6),Vector2(-56,-4),Color("fff6dc")],
		g.D.YU:[Vector2(-34,-36),Vector2(50,-35),Color("f32e45")],
		g.D.SHU:[Vector2(-43,-7),Vector2(60,-34),Color("f7fff0")],
		g.D.NIAN:[Vector2(-43,-29),Vector2(56,-31.5),Color("789c9e")]
	}
	for id in details:
		g.rng.seed=7908
		g.start_run(id)
		g.message_time=0
		g.hurt_time=0
		g.enemies.clear()
		g.crates.clear()
		g.clock=0
		var key="gear_"+g.hero[4]
		for side in [1,-1]:
			g.aim=Vector2(side,0)
			g.motion.reset()
			g.smooth_camera=side>0
			var rest=await snap(key if side>0 else key+"_left")
			g.attack()
			g.motion.tick(g.motion.duration*0.33)
			var cast=await snap(key+"_cast" if side>0 else "")
			check_sui_detail(rest,side,details[id],false)
			var release=details[id]
			if id==g.D.NIAN:release=[Vector2.ZERO,Vector2(62,-53),Color("d2dfdd")]
			check_sui_detail(cast,side,release,true)
			g.fx.clear()
			g.bullets.clear()
			if same_region(rest,cast,Rect2i(350,340,580,134)):
				failures+=1
				printerr("FAIL: gear pose did not change ",key," facing ",side)
	root.canvas_transform=camera
	g.smooth_camera=motion

# Check a region away from the HUD. Use hue ranges and a generous minimum
# instead of exact colours so different GPUs can blend the glow differently.
func effect_pixels(img:Image,box:Rect2i,hue:float,minimum:int,label:String):
	var count=0
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var c=img.get_pixel(x,y)
			if c.v>0.43 and c.s>0.30 and absf(wrapf(c.h-hue,-0.5,0.5))<0.067:
				count+=1
	if count<minimum:
		failures+=1
		printerr("FAIL: ",label," has ",count," accent pixels, expected at least ",minimum)

func capture_ink_fists():
	for slot in 3:
		sui_room(g.D.DUSK)
		if slot!=0:g.enemies.clear()
		var before=await snap()
		g.cast(slot)
		advance([9,10,13][slot])
		var img=await snap(["dusk_dot","dusk_flood","dusk_wash"][slot])
		if same_region(before,img,Rect2i(553,310,48,90)):
			printerr("FAIL: no ink splash for ",slot)
			failures+=1
		effect_pixels(img,Rect2i(503,254,274,201),0.48,75,"ink splash "+str(slot))
	for pose in 6:
		sui_room(g.D.CHONGYUE)
		var foe=g.enemies[0]
		foe.p=g.player+Vector2(106,0)
		match pose:
			0:g.attack()
			1,2:
				if pose==1:g.sui.charges[0]=2
				g.cast(0)
			3:
				foe.truce=1.0
				g.enemies[1].p=g.player+Vector2(-98,-40)
				g.cast(1)
			4:g.cast(2)
			5:
				g.sui.progress=4
				g.cast(2)
				advance(40)
				await snap("chongyue_aura")
				foe.p=g.player-Vector2(121,0)
				g.skill_cd[2]=0
				advance(1)
		advance([4,5,15,10,10,14][pose])
		var name=["basic","single","triple","lift","strike","auto"][pose]
		var img=await snap("chongyue_"+name)
		var left=458 if pose==5 else 688
		effect_pixels(img,Rect2i(left,301,132,138),0.11,20,name)
		if pose==3:
			advance(21)
			await snap("chongyue_land")

func capture_combat_fx():
	var before=failures
	g.set_process(false)
	g.set_physics_process(false)
	var smooth=g.smooth_camera
	g.smooth_camera=true
	await capture_ink_fists()
	sui_room(g.D.HOSHIGUMA)
	g.cast(1)
	advance(35)
	var ring=await snap("hoshi_ring")
	effect_pixels(ring,Rect2i(580,395,118,28),0.97,130,"thorn ring below player")
	g.cast(2)
	advance(46)
	g.attack()
	advance(2)
	var hannya=await snap("hoshi_hannya")
	effect_pixels(hannya,Rect2i(549,244,157,64),0.44,640,"right-facing Hannya")
	for e in g.enemies:e.p.x=2*g.player.x-e.p.x
	advance(6)
	g.attack()
	advance(2)
	var left=await snap("hoshi_left")
	effect_pixels(left,Rect2i(574,244,157,64),0.44,640,"left-facing Hannya")
	if same_region(left,hannya,Rect2i(582,262,105,36)):
		failures+=1
		printerr("FAIL: Hannya did not turn with the operator")
	sui_room(g.D.HOSHIGUMA)
	# Hold the test targets still until the second block has worn off.
	for e in g.enemies:e.stun=2.1
	g.cast(1)
	for i in 2:
		g.projectile(g.player,Vector2.RIGHT,100,5,false,g.RED)
		g.bullets.back().attacker=g.enemies[i]
		advance(66)
	var source=g.enemies[2]
	var before_hit=source.hp
	g.projectile(g.player,Vector2.RIGHT,100,5,false,g.RED)
	g.bullets.back().attacker=source
	advance(5)
	if g.hoshi.guards!=0 or g.armor!=g.max_armor-1 or source.hp>=before_hit:
		failures+=1
		printerr("FAIL: third hit should cost armor and still reflect")
	var active=await snap("hoshi_thorns_after_guards")
	effect_pixels(active,Rect2i(580,395,118,28),0.97,130,"thorn ring after last guard")
	sui_room(g.D.NIAN)
	g.cast(0)
	advance(24)
	g.attack()
	advance(9)
	var blue=await snap("nian_blue")
	effect_pixels(blue,Rect2i(673,287,76,156),0.60,420,"blue flame slash")
	sui_room(g.D.NIAN)
	g.cast(1)
	advance(38)
	var guard=await snap("nian_guard")
	effect_pixels(guard,Rect2i(661,328,55,72),0.12,180,"golden forward shield")
	sui_room(g.D.NIAN)
	g.cast(2)
	advance(53)
	var iron=await snap("nian_iron")
	for i in [-1,0,1]:
		effect_pixels(iron,Rect2i(634+14*i,349+8*abs(i),12,20),0.13,18,"hex "+str(i+2))
	for j in 8:
		var pos=Vector2i((g.player+Vector2.from_angle(j*TAU/8)*208).round())
		effect_pixels(iron,Rect2i(pos-Vector2i(10,34),Vector2i(20,48)),0.12,28,"iron tablet "+str(j))
	g.attack()
	advance(8)
	await snap("nian_iron_slash")
	for id in [g.D.SHU,g.D.YU]:
		sui_room(id)
		g.projectile(g.player+Vector2(79,0),Vector2.LEFT,480,2,false,g.RED)
		g.attack()
		advance(5)
		if not g.bullets.is_empty():
			printerr("FAIL: crossing shot was not deflected by ",g.hero[4])
			failures+=1
		await snap(g.hero[4]+"_thrust")
	sui_room(g.D.SHU)
	g.hp=2
	g.cast(0)
	advance(14)
	await snap("shu_heal")
	g.cast(1)
	advance(47)
	await snap("shu_rice")
	sui_room(g.D.SHU)
	g.cast(2)
	advance(39)
	var field=await snap("shu_green")
	effect_pixels(field,Rect2i(545,556,190,33),0.34,125,"four-body green field rim")
	sui_room(g.D.SHU)
	g.player=g.FIELD.position+Vector2(34,42)
	g.cast(2)
	advance(33)
	var corner=await snap("shu_corner")
	effect_pixels(corner,Rect2i(129,347,72,29),0.34,42,"field clipped at the corner")
	sui_room(g.D.SHU)
	g.player.x-=112
	g.cast(2)
	g.player.x+=224
	g.hp=2
	g.cast(1)
	advance(32)
	var overlap=await snap("shu_overlap")
	effect_pixels(overlap,Rect2i(469,568,118,20),0.34,80,"harvest rim during second skill")
	effect_pixels(overlap,Rect2i(817,331,23,78),0.34,30,"second skill rim inside harvest duration")
	sui_room(g.D.YU)
	g.cast(0)
	advance(46)
	await snap("yu_guard")
	sui_room(g.D.YU)
	g.cast(1)
	advance(9)
	await snap("yu_pull")
	sui_room(g.D.YU)
	g.cast(2)
	advance(55)
	var fire=await snap("yu_fire")
	effect_pixels(fire,Rect2i(646,238,58,78),0.03,110,"fire wall")
	sui_room(g.D.LING)
	g.cast(1)
	advance(7)
	await snap("ling_blue")
	advance(8)
	var ink=await snap("ling_ink")
	effect_pixels(ink,Rect2i(763,300,104,120),0.53,260,"blue ink around bound target")
	advance(30)
	await snap("ling_bind")
	sui_room(g.D.WANG)
	g.attack()
	advance(7)
	await snap("wang_throw")
	advance(6)
	await snap("wang_strike")
	sui_room(g.D.WANG)
	g.cast(0)
	advance(10)
	await snap("wang_pair")
	advance(10)
	await snap("wang_contact")
	advance(10)
	await snap("wang_drain")
	sui_room(g.D.WANG)
	g.cast(1)
	advance(19)
	await snap("wang_line")
	sui_room(g.D.WANG)
	var base=await snap()
	g.cast(2)
	advance(4)
	await snap("wang_drop")
	advance(6)
	await snap("wang_splash")
	advance(5)
	var flood=await snap("wang_ink")
	advance(14)
	var board=await snap("wang_board")
	if same_region(flood,base,Rect2i(516,396,96,32)) or same_region(board,base,Rect2i(160,212,128,96)) or not g.sui.stones.is_empty():
		printerr("FAIL: expected ink and luminous board before the first wave")
		failures+=1
	advance(11)
	await snap("wang_stones")
	advance(5)
	await snap("wang_burst")
	advance(6)
	await snap("wang_play")
	advance(163)
	if g.sui.fade_left>0 or g.sui.ammo!=0:
		printerr("FAIL: board did not finish")
		failures+=1
	await snap("wang_clear")
	sui_room(g.D.WANG)
	g.smooth_camera=false
	g.cast(2)
	advance(30)
	await snap("wang_calm")
	g.smooth_camera=smooth
	print("Combat effect captures: ",failures-before," failures")

func capture_sui():
	var previous_failures=failures
	g.set_process(false)
	g.set_physics_process(false)
	await capture_sui_gear()
	sui_room(g.D.NIAN)
	g.cast(1)
	advance(11)
	g.hurt(1,false,false,false,g.enemies[0])
	await snap("nian_seal")
	sui_room(g.D.DUSK)
	g.attack()
	advance(8)
	await snap("dusk_ink")
	advance(34)
	await snap("dusk_freeling")
	g.cast(0)
	advance(8)
	await snap("dusk_brush")
	sui_room(g.D.DUSK)
	g.cast(1)
	advance(34)
	g.attack()
	advance(4)
	await snap("dusk_flash")
	advance(5)
	await snap("dusk_flood")
	sui_room(g.D.DUSK)
	g.cast(2)
	advance(42)
	g.attack()
	advance(17)
	await snap("dusk_scroll")
	advance(19)
	if g.sui.spirits.size()!=1 or g.sui.spirits[0].kind!="freeling":
		printerr("FAIL: Dusk's summoned dragon")
		failures+=1
	await snap("dusk_dragon")
	sui_room(g.D.DUSK)
	g.cast(1)
	g.cast(2)
	for n in 3:
		g.attack()
		advance(35)
	if g.sui.spirits.size()!=3:
		printerr("FAIL: Dusk spreads three little dragons")
		failures+=1
	await snap("dusk_three")
	sui_room(g.D.LING)
	g.cast(0)
	advance(13)
	g.attack()
	advance(6)
	await snap("ling_qingping")
	g.cast(1)
	advance(2)
	await snap("ling_xiaoyao")
	sui_room(g.D.LING)
	g.cast(2)
	advance(16)
	await snap("ling_pair")
	advance(23)
	await snap("ling_merge")
	advance(26)
	if g.sui.spirits.size()!=1 or g.sui.spirits[0].kind!="xianjing":
		printerr("FAIL: Ling's higher form")
		failures+=1
	await snap("ling_xianjing")
	advance(6)
	await snap("ling_slash")
	await capture_xianjing()
	sui_room(g.D.CHONGYUE)
	g.enemies[0].p=g.player+Vector2.RIGHT*106
	g.sui.progress=4
	g.cast(2)
	advance(10)
	g.attack()
	advance(3)
	await snap("chongyue_twin")
	sui_room(g.D.SHU)
	g.hp=3
	g.cast(0)
	advance(19)
	g.player+=Vector2(104,52)
	g.cast(2)
	advance(17)
	await snap("shu_fields")
	sui_room(g.D.YU)
	g.cast(2)
	g.cast(1)
	advance(13)
	g.attack()
	advance(6)
	await snap("yu_feast")
	await capture_combat_fx()
	print("Sui capture checks: ",failures-previous_failures," failures")

func capture_squad():
	var previous_failures=failures
	g.set_process(false)
	g.set_physics_process(false)
	g.rng.seed=9025
	squad_room(g.D.HOSHIGUMA)
	# One at 86 px crosses the 78 + 7 px boundary mid-swing. The farther
	# shot at 96 px is still outside after three frames.
	for offset in [Vector2(84,9),Vector2(68,-30),Vector2(56,48),Vector2(-135,10),Vector2(86,0),Vector2(96,0)]:
		g.projectile(g.player+offset,-offset.normalized(),105,8,false,g.RED,7)
	var safe=g.bullets.slice(3)
	g.attack()
	if g.bullets!=safe:
		printerr("FAIL: basic shield attack should initially block three shots")
		failures+=1
	advance(3)
	if g.bullets!=[safe[0],safe[2]]:
		printerr("FAIL: moving shield should block only the incoming fourth shot")
		failures+=1
	advance(6)
	await snap("hoshiguma_bash")
	squad_room(g.D.HOSHIGUMA)
	g.armor-=2
	g.armor_wait=0.6
	g.cast(1)
	advance(12)
	g.hurt(1,false,false,false,g.enemies[2])
	advance(4)
	await snap("hoshiguma_thorns")
	g.cast(0)
	g.cast(2)
	advance(45)
	g.attack()
	advance(4)
	await snap("hoshiguma_saw")
	squad_room(g.D.SWIRE)
	g.hp-=2
	g.cast(0)
	advance(14)
	await snap("swire_heal")
	await capture_trap()
	squad_room(g.D.SWIRE)
	g.cast(2)
	g.tick_status(6.0)
	advance(24)
	g.attack()
	advance(6)
	await snap("swire_tokens")
	g.cast(2)
	advance(7)
	await snap("swire_coins")
	await capture_crystals()
	squad_room(g.D.LIN)
	g.cast(0)
	g.cast(1)
	advance(32)
	g.attack()
	advance(7)
	await snap("lin_wall")
	g.cast(2)
	advance(28)
	g.hurt(1)
	advance(7)
	await snap("lin_shatter")
	g.enemies[0].hp=1
	g.attack()
	advance(6)
	await snap("lin_recast")
	print("Lungmen combat render checks: ",failures-previous_failures," failures")

func capture_trap():
	squad_room(g.D.SWIRE)
	g.enemies.clear()
	for offset in [Vector2(330,0),Vector2(-410,-161),Vector2(380,170),Vector2(-421,165)]:
		g.spawn(g.player+offset,3 if g.enemies.is_empty() else 1)
		g.enemies.back().cd=12
	var runner=g.enemies[0]
	runner.hp=800
	runner.max=800
	var pos=g.player
	g.cast(1)
	g.touch.move=Vector2.LEFT
	advance(38)
	g.touch.move=Vector2.ZERO
	advance(44)
	await snap("swire_charging")
	advance(120)
	await snap("swire_armed")
	if g.swire.bottles.size()!=1 or g.swire.bottles[0].p!=pos or runner.hp!=800:
		printerr("FAIL: visible enemies must not move or trigger a distant trap")
		failures+=1
	advance(70)
	await snap("swire_champagne")
	if not g.swire.bottles.is_empty() or runner.hp>=700 or runner.slow<=0:
		printerr("FAIL: approaching enemy should take two hits")
		failures+=1

func capture_crystals():
	squad_room(g.D.LIN)
	g.cast(2)
	advance(60)
	var orbit=await snap("lin_orbit")
	g.hurt(1)
	advance(40)
	var broken=await snap("lin_orbit_broken")
	# After one second the pair lies on the SW/NE diagonal. Another 2/3 s
	# moves both stars by a quarter turn, even with the wall broken.
	for side in [-1,1]:
		var offset=Vector2(-1,1).normalized()*side*4*g.D.BODY
		var before=Rect2i(Vector2i(g.player+offset)-Vector2i(23,23),Vector2i(46,46))
		var after=Rect2i(Vector2i(g.player+offset.rotated(PI/2))-Vector2i(23,23),Vector2i(46,46))
		if crystal_pixels(orbit,before)<80 or crystal_pixels(broken,after)<80 or crystal_pixels(broken,before)>45:
			printerr("FAIL: two crystal stars must orbit independently of the wall")
			failures+=1
	# Skip the rest of the buff without moving foes or the player.
	g.tick_status(g.buffs[2])
	var ended=await snap()
	for side in [-1,1]:
		var offset=Vector2(-1,-1).normalized()*side*4*g.D.BODY
		var area=Rect2i(Vector2i(g.player+offset)-Vector2i(23,23),Vector2i(46,46))
		if crystal_pixels(ended,area)>45:
			printerr("FAIL: stale crystal after skill ended")
			failures+=1

func crystal_pixels(img,area):
	var count=0
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var c=img.get_pixel(x,y)
			if c.b>0.72 and c.b-c.g>0.16 and c.r>c.g:count+=1
	return count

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
	var previous_failures=failures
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
	print("Results render checks: ",failures-previous_failures," failures")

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
		g.player=g.Shop.COUNTER+Vector2(78,48)
		await snap("shop_counter")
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
		var shot="chest_relic" if g.state=="reward" else "chest_coins"
		if not captured.has(shot) and g.room.used:
			advance(6)
			await snap(shot)
			if g.state=="reward":
				tap_key(KEY_D)
				tap_key(KEY_ENTER)
				await snap("chest_selected")
			captured[shot]=true
		if captured.size()==2:break
	if captured.size()!=2:
		printerr("FAIL: chest rewards")
		failures+=1
	g.rng.state=saved_rng
	g.set_process(true)

func shop_tap(p):
	for down in [true,false]:
		var event=InputEventScreenTouch.new()
		event.position=p+g.touch.margin
		event.pressed=down
		g._input(event)

func capture_shop_touch():
	g.set_process(false)
	g.set_physics_process(false)
	g.start_run(g.D.TEXAS)
	g.coins=60
	for cell in g.plan:
		if g.plan[cell].kind=="shop":
			g.enter_room(cell,g.Shop.SLOTS[1]+Vector2(-56,38))
			break
	g.hurt_time=0
	g.room.stock=[-1,0,1,2,3,4]
	await snap("mobile_shop")
	shop_tap(g.Shop.ACTION.get_center())
	if g.inventory!=[0] or g.coins!=50:
		failures+=1
		printerr("FAIL: mobile detail purchase")
	await snap("mobile_bought")
	g.message_time=0
	g.player=g.Shop.COUNTER+Vector2(78,48)
	await snap("mobile_counter")
	shop_tap(g.Shop.COUNTER)
	advance(25)
	await snap("mobile_refreshed")
	if g.coins!=47 or g.refresh_price()!=4 or g.room.stock[1]<0:
		failures+=1
		printerr("FAIL: mobile refresh")
	for cell in g.plan:
		if g.plan[cell].kind=="treasure":
			g.enter_room(cell,g.CENTER)
			break
	g.rng.seed=1
	shop_tap(g.CENTER)
	shop_tap(g.Touch.card(1).get_center())
	await snap("mobile_chest")
	shop_tap(g.Touch.PICK.get_center())
	if g.state!="play" or g.inventory.size()!=2:
		failures+=1
		printerr("FAIL: mobile chest choice")
	for cell in g.plan:
		if g.plan[cell].kind=="fight":
			g.plan[cell].kind="elite"
			g.enter_room(cell,g.CENTER)
			break
	for enemy in g.enemies:g.strike(enemy,enemy.hp,g.Damage.TRUE)
	advance(1)
	shop_tap(g.Touch.card(2).get_center())
	await snap("mobile_elite")
	shop_tap(g.Touch.PICK.get_center())
	if g.state!="play" or g.inventory.size()!=3:
		failures+=1
		printerr("FAIL: mobile elite choice")

func capture_pause():
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=true
	g.rng.seed=7334
	g.start_run(g.D.DUSK)
	g.depth=2
	g.next_floor()
	for id in g.D.ITEMS.size():
		if g.D.ITEMS[id][0] in ["折戟-一夫当关","断杖-典训"]:g.give(id)
	g.message_time=0
	g.hurt_time=0
	g.target()
	tap_key(KEY_TAB)
	var overview=await snap("pause_overview")
	var arrow=Rect2i(1064,262,80,124)
	var map=Rect2i(60,70,540,515)
	var initial_clock=g.clock
	g._process(0.56)
	g._physics_process(0.56)
	var pulse=await snap()
	if same_region(overview,pulse,arrow) or g.clock!=initial_clock or not same_region(overview,pulse,map):
		failures+=1
		printerr("FAIL: pause arrow should glow independently of the frozen battle")
	g.smooth_camera=false
	var still=await snap()
	g._process(0.56)
	var reduced=await snap()
	if not same_region(still,reduced,arrow) or bright_pixels(still,arrow)<300:
		failures+=1
		printerr("FAIL: reduced motion needs a steady white arrow")
	g.smooth_camera=true
	tap_key(KEY_D)
	var details=await snap("pause_skills")
	if not g.pause_skills or g.state!="pause" or not same_region(overview,details,map) or same_region(overview,details,Rect2i(650,120,390,452)):
		failures+=1
		printerr("FAIL: skill page must change only the right panel")
	for frame in [overview,details]:
		var tip_x=1125 if frame==overview else 1083
		if bright_pixels(frame,arrow)<300 or bright_pixels(frame,Rect2i(tip_x-8,316,16,16))<22:
			failures+=1
			printerr("FAIL: missing white page arrow or wrong direction")
	tap_key(KEY_LEFT)
	g.inventory=range(38)
	await snap("pause_many")
	if OS.get_cmdline_user_args().has("--pause-only"):
		for id in g.D.HEROES.size():
			g.start_run(id)
			g.message_time=0
			tap_key(KEY_TAB)
			tap_key(KEY_RIGHT)
			var sheet=await snap("pause_"+g.hero[4])
			for y in [128,213,339,465]:
				if bright_pixels(sheet,Rect2i(650,y+36,390,30))<70:
					failures+=1
					printerr("FAIL: missing description for ",g.hero[0]," at ",y)

func capture_mobile():
	g=load("res://scenes/main.tscn").instantiate()
	g.touch.enabled=true
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.checkpoint.path=""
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
	for id in ["penguin","siracusa"]:
		g.click(g.passage_sign(1).get_center())
		g._process(0.5)
		var plate=await snap("mobile_"+id)
		check_guide(plate,-1)
		if id=="penguin":check_guide(plate,1)
	for i in 2:
		g.click(g.passage_sign(-1).get_center())
		g._process(0.5)
	g.click(g.Halls.guide_rect(-1).get_center())
	g._process(0.5)
	await snap("mobile_lungmen")
	g.click(g.Halls.guide_rect(-1,"lungmen").get_center())
	g._process(0.5)
	await snap("mobile_yan")
	g.click(g.Halls.guide_rect(1,"yan").get_center())
	g._process(0.5)
	g.click(g.Halls.guide_rect(1,"lungmen").get_center())
	g._process(0.5)
	g.profile(0)
	g.tick_camera(1)
	await snap("mobile_profile")
	g.deploy()
	g.tick_camera(1)
	g.deck_pos=Vector2(617,296)
	await snap("mobile_deck")
	var initial=g.touch.snapshot()
	g.touch.mirror()
	g.click(g.Halls.guide_rect(-1).get_center())
	g._process(0.5)
	g.click(g.passage_sign(-1).get_center())
	g._process(0.5)
	g.step_deck(Vector2.RIGHT,0.50)
	g.step_deck(Vector2.ZERO,0)
	await capture_passage("mobile_yan_passage",1)
	g.click(g.passage_sign(1).get_center())
	g._process(0.5)
	g.step_deck(Vector2.RIGHT,574.0/302.0)
	g.step_deck(Vector2.RIGHT,0.50)
	g.step_deck(Vector2.ZERO,0)
	await capture_passage("mobile_lungmen_passage",1)
	g.click(g.passage_sign(1).get_center())
	g._process(0.5)
	g.touch.restore(initial)
	g.deck_pos=Vector2(617,296)
	g.checkpoint.data={"depth":2}
	g.open_modes()
	await snap("mobile_terminal")
	g.terminal.activate(g,g.terminal.PANEL)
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
	var page=g.Touch.PAUSE_PAGE.get_center()
	g.touch.press(g,3,page)
	g.touch.release(g,3,page,false)
	await snap("mobile_pause_skills")
	if not g.pause_skills or g.state!="pause":
		failures+=1
		printerr("FAIL: tap to view mobile skills")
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
	squad_room(g.D.SWIRE)
	g.cast(1)
	g.cast(2)
	g.touch.move=Vector2.LEFT
	advance(28)
	g.touch.move=Vector2.ZERO
	g.attack()
	advance(5)
	await snap("mobile_swire")
	squad_room(g.D.LIN)
	g.cast(0)
	g.cast(2)
	advance(25)
	g.attack()
	advance(6)
	await snap("mobile_lin")
	sui_room(g.D.DUSK)
	g.cast(0)
	g.cast(2)
	advance(46)
	g.attack()
	advance(14)
	await snap("mobile_dusk")
	sui_room(g.D.LING)
	g.cast(2)
	advance(63)
	g.cast(1)
	advance(9)
	await snap("mobile_ling")
	xianjing_duel(-1)
	advance(96)
	await snap("mobile_xianjing")
	advance(17)
	await snap("mobile_xianjing_cut")
	sui_room(g.D.CHONGYUE)
	g.sui.progress=5
	g.cast(1)
	advance(8)
	await snap("mobile_chongyue")
	for id in [g.D.HOSHIGUMA,g.D.WANG]:
		sui_room(id)
		var o=g.touch.center_at(3)
		g.touch.press(g,11,o)
		g.touch.release(g,11,o,false)
		advance(44)
		if id==g.D.HOSHIGUMA:
			var j=g.touch.center_at(0)
			g.touch.press(g,12,j)
			advance(27)
			var saw=await snap("mobile_saw")
			effect_pixels(saw,Rect2i(545,241,178,68),0.44,610,"touch Hannya")
			if g.attack_time<=0 or not g.touch.pressed(0):
				failures+=1
				printerr("FAIL: touch saw no longer cutting")
			g.touch.release(g,12,j,false)
		else:
			await snap("mobile_wang")
			if g.sui.ammo!=16:
				failures+=1
				printerr("FAIL: touch board first wave")
	g.music.stop()

func capture_training():
	g.set_process(false)
	g.set_physics_process(false)
	g.opening=0
	g.selected=g.D.PENANCE
	g.hall=g.Halls.residence(g.selected)
	g.terminal.open(g)
	tap_key(KEY_LEFT)
	g.terminal.tick(g,0.5)
	await snap("training_mode")
	tap_key(KEY_ENTER)
	if not g.training.active or g.state!="play" or g.enemies.size()!=3:
		printerr("FAIL: training entrance")
		failures+=1
		return
	await snap("training_room")
	g.cast(2)
	g.attack()
	advance(19)
	await snap("training_hit")
	g.touch.enabled=true
	g.start_run(g.D.ANGELINA,false,true)
	g.cast(2)
	advance(65)
	await snap("training_touch")
	tap_key(KEY_ESCAPE)
	await snap("training_pause")

func capture_terminal():
	var u=g.terminal
	var cc=g.cc
	var previous=g.smooth_camera
	var running=g.is_processing()
	var physics=g.is_physics_processing()
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=true
	g.title_action(0)
	g.opening=0
	for i in 2:
		g.switch_hall(1)
		g._process(0.5)
	g.profile(g.D.LAPPLAND)
	g.tick_camera(1.0)
	g.deploy()
	g.tick_camera(1.0)
	g.deck_pos=Vector2(640,265)
	await snap("mode_gate")
	tap_key(KEY_E)
	if g.state!="terminal" or g.selected!=g.D.LAPPLAND:failures+=1
	u.tick(g,0.6)
	await snap("mode_terminal")
	u.keyboard(g,KEY_R)
	await snap("difficulty_locked")
	u.levels.pending=18
	await snap("difficulty_preview")
	var original=g.difficulty.highest
	var choice=g.difficulty.choice
	g.difficulty.highest=18
	await snap("difficulty_18")
	u.keyboard(g,KEY_ENTER)
	await snap("mode_18")
	g.difficulty.highest=original
	g.difficulty.choice=choice
	u.keyboard(g,KEY_D)
	cc.opened=false
	u.tick(g,0.6)
	var inactive=await snap("cc_closed")
	cc.opened=true
	var launch=await snap("cc_open")
	if same_region(inactive,launch,Rect2i(126,250,992,235)):failures+=1
	u.tick(g,2.2)
	var drift=await snap()
	if same_region(drift,launch,Rect2i(60,520,1020,55)):failures+=1
	g.smooth_camera=false
	u.tick(g,1.2)
	if not same_region(drift,await snap(),Rect2i(60,520,1020,55)):failures+=1
	u.keyboard(g,KEY_ENTER)
	await snap("cc_theme")
	u.keyboard(g,KEY_ENTER)
	if g.state!="cc_tree" or g.selected!=g.D.LAPPLAND:failures+=1
	await snap("cc_empty")
	u.activate(g,u.START)
	await snap("cc_zero_battle")
	for e in g.enemies:g.strike(e,999999)
	g._physics_process(0.016)
	if g.state!="cc_result" or not cc.won or cc.best!=0 or cc.medals!=[0]:failures+=1
	await snap("cc_zero_result")
	u.back(g)
	for i in [0,2,5,8,9,11,12,13]:u.activate(g,i)
	u.hover=2
	var tree=await snap("cc_terms")
	if cc.selected.size()!=8 or cc.score()!=125:failures+=1
	u.scroll=u.limit(g)
	var shifted=await snap("cc_scroll")
	if same_region(tree,shifted,Rect2i(870,202,346,364)) or not same_region(tree,shifted,Rect2i(48,99,756,553)):failures+=1
	u.hover=12
	await snap("cc_armor")
	u.hover=u.NONE
	for i in cc.terms.size():
		if not cc.selected.has(i):u.activate(g,i)
	u.scroll=u.limit(g)
	await snap("cc_max")
	if cc.score()!=435:failures+=1
	u.pan=u.pan_limit(g)
	u.scroll=u.limit(g)
	u.node=cc.starts[7]+2
	await snap("cc_penalties")
	u.pan=0
	u.activate(g,u.CLEAR)
	for i in [0,2,5,8,9,11,12,13]:u.activate(g,i)
	u.activate(g,u.START)
	await snap("cc_battle")
	for e in g.enemies:g.strike(e,999999)
	g._physics_process(0.016)
	if g.state!="cc_result" or not cc.won or cc.best!=cc.score():failures+=1
	await snap("cc_result")
	u.back(g)
	u.back(g)
	u.hover=0
	await snap("cc_medals")
	g.cc=load("res://scripts/cc_data.gd").new()
	u.show_page(g,"title")
	g.smooth_camera=previous
	g.set_process(running)
	g.set_physics_process(physics)
	g.rng.seed=7334
	print("Terminal captures. Failures: ",failures)

func capture_higashi():
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=false
	g.title_action(0)
	g.opening=0
	for step in 3:
		g.switch_hall(1)
		g._process(0.5)
	if g.hall!="higashi":failures+=1
	await snap("higashi")
	for id in [g.D.SAGA,g.D.HARUKA,g.D.MIZUKI]:
		g.profile(id)
		g.tick_camera(1)
		await snap("profile_"+g.D.HEROES[id][4])
		g.back()
		g.tick_camera(1)
	g.smooth_camera=true
	for id in [g.D.SAGA,g.D.HARUKA,g.D.MIZUKI]:
		for slot in [-1,0,1,2]:
			g.start_run(id,false,true)
			g.player=g.CENTER
			g.clock=0.0
			g.hurt_time=0
			g.aim=Vector2.RIGHT
			g.enemies[0].p=g.player+Vector2(76,8)
			g.enemies[1].p=g.player+Vector2(-72,-55)
			g.enemies[2].p=g.player+Vector2(84,72)
			if slot>=0:g.cast(slot)
			if not (id==g.D.SAGA and slot==1):g.attack()
			if id==g.D.HARUKA and slot==2:
				g.hurt_time=0
				g.hurt(1,false,false,false,g.enemies[1])
			for frame in 8:g._physics_process(1.0/60)
			var key=g.D.HEROES[id][4]+"_"+["j","u","i","o"][slot+1]
			await snap(key)
			if slot==2 or (id==g.D.SAGA and slot in [0,1]):
				for frame in (18 if slot==1 else 22):g._physics_process(1.0/60)
				await snap(key+"_hold")

func capture_kazimierz():
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=false
	g.title_action(0)
	g.opening=0
	for step in 7:
		g.switch_hall(1)
		g._process(0.5)
	if g.hall!="kazimierz" or g.roster().keys()!=g.Sui.KAZIMIERZ.keys():failures+=1
	await snap("kazimierz")
	for id in g.Sui.KAZIMIERZ:
		g.profile(id)
		g.tick_camera(1)
		await snap("profile_"+g.D.HEROES[id][4])
		g.back()
		g.tick_camera(1)
	if OS.get_cmdline_user_args().has("--profiles"):return
	g.smooth_camera=true
	for id in g.Sui.KAZIMIERZ:
		for slot in [-1,0,1,2]:
			g.start_run(id,false,true)
			g.clock=0.0
			g.hurt_time=0
			g.player=Vector2(419,394)
			g.aim=Vector2.RIGHT
			var offsets=[Vector2(92,0),Vector2(162,-84),Vector2(170,77)]
			if id==g.D.MLYNAR:
				g.sui.stored=36.0
				if slot==2:offsets=[Vector2(161,0),Vector2(223,-104),Vector2(228,106)]
			if id==g.D.NEARL and slot==1:offsets=[Vector2(183,0),Vector2(218,-69),Vector2(223,62)]
			if id==g.D.BLEMISHINE:
				g.hp=2
				offsets=[Vector2(94,0),Vector2(36,-90),Vector2(-66,53)]
			if id==g.D.FLAMETAIL:offsets=[Vector2(97,0),Vector2(70,-80),Vector2(80,78)]
			if id==g.D.FARTOOTH:
				g.enemies[0].defense=0
				g.enemies[1].defense=20
				g.enemies[2].defense=20
				g.sui.still=10.0
				offsets=[Vector2(489 if slot==2 else 284,0),Vector2(422,-93),Vector2(450,88)]
			for k in offsets.size():g.enemies[k].p=g.player+offsets[k]
			if slot>=0:g.cast(slot)
			var label=g.D.HEROES[id][4]+"_"+["j","u","i","o"][slot+1]
			var frames=[5,11,18,26,32,38,46]
			if id==g.D.FARTOOTH:frames=[9,23,30,35,38,41,43,45,50,56]
			if id==g.D.BLEMISHINE and slot==1:frames.append(71)
			if id==g.D.MLYNAR and slot==1:frames.append(41)
			for n in range(1,frames.back()+1):
				if id==g.D.FLAMETAIL and slot==0 and n==15:g.hurt(1,false,false,false,g.enemies[0])
				if id==g.D.NEARL and slot==1 and n==34:g.hurt(1,false,false,false,g.enemies[0])
				if n==(1 if slot<0 else 23):g.attack()
				g.clock+=1.0/60
				g._physics_process(1.0/60)
				if n in frames:await snap(label+"_"+str(n))
			if g.training.hits<1:
				failures+=1
				printerr("No contact in ",label)

func capture_iberia():
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=false
	g.title_action(0)
	g.opening=0
	for step in 6:
		g.switch_hall(1)
		g._process(0.5)
	if g.hall!="iberia" or g.roster().keys()!=g.Sui.IBERIA.keys():failures+=1
	await snap("iberia")
	for id in g.Sui.IBERIA:
		g.profile(id)
		g.tick_camera(1)
		await snap("profile_"+g.D.HEROES[id][4])
		g.back()
		g.tick_camera(1)
	if OS.get_cmdline_user_args().has("--profiles"):return
	g.smooth_camera=true
	for id in g.Sui.IBERIA:
		for slot in [-1,0,1,2]:
			g.start_run(id,false,true)
			g.clock=0.0
			g.hurt_time=0
			g.player=Vector2(475,394)
			g.aim=Vector2.RIGHT
			var near=id==g.D.IRENE
			var offsets=[Vector2(213,0),Vector2(304,-88),Vector2(310,82)]
			if near:offsets=[Vector2(99,0),Vector2(184,-65),Vector2(186,64)]
			if id==g.D.LODESTAR and slot==2:offsets=[Vector2(122,-25),Vector2(242,-64),Vector2(218,88)]
			if near and slot==2:offsets=[Vector2(146,0),Vector2(-160,33),Vector2(60,-144)]
			for k in offsets.size():g.enemies[k].p=g.player+offsets[k]
			if id==g.D.LUMEN and slot>=0:
				g.hp=2
				if slot==1:g.freeze_left=1.0
			if slot>=0:g.cast(slot)
			if id==g.D.THORNS and slot==1:g.hurt(1,false,false,false,g.enemies[0])
			if slot<0 or (slot==0 and id in [g.D.IRENE,g.D.THORNS]) or (slot==2 and id==g.D.THORNS):
				g.attack()
			var label=g.D.HEROES[id][4]+"_"+["j","u","i","o"][slot+1]
			var frames=[6,12,20]
			if id==g.D.LODESTAR and slot>=0:frames=[12,42,89,144]
			if id==g.D.IRENE and slot==2:frames=[11,29,53,85,142]
			if id==g.D.LUMEN and slot>=0:frames=[11,27,69]
			if id==g.D.THORNS and slot==1:frames=[7,15,41]
			for n in range(1,frames.back()+1):
				if id==g.D.LUMEN and slot==2 and n==55:g.attack()
				if id==g.D.LODESTAR and n==137:g.attack()
				g.clock+=1.0/60
				g._physics_process(1.0/60)
				if n in frames:await snap(label+"_"+str(n))

func capture_students():
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=false
	g.title_action(0)
	g.opening=0
	for step in 5:
		g.switch_hall(1)
		g._process(0.5)
	if g.hall!="ursus_students" or g.roster().keys()!=[g.D.ZIMA,g.D.ROSA]:failures+=1
	await snap("students")
	for id in g.Sui.STUDENTS:
		g.profile(id)
		g.tick_camera(1)
		await snap("profile_"+g.D.HEROES[id][4])
		g.back()
		g.tick_camera(1)
	if OS.get_cmdline_user_args().has("--profiles"):return
	g.smooth_camera=true
	for id in g.Sui.STUDENTS:
		for slot in [-1,0,1,2]:
			g.start_run(id,false,true)
			g.clock=0.0
			g.hurt_time=0
			g.player=Vector2(473,385)
			g.aim=Vector2.RIGHT
			var offsets=[Vector2(77,0),Vector2(146,-67),Vector2(142,86)]
			if id==g.D.ROSA:offsets=[Vector2(269,-101),Vector2(350,9),Vector2(253,111)]
			elif slot==1:offsets=[Vector2(156,0),Vector2(183,-47),Vector2(197,48)]
			if slot==2 and id==g.D.ROSA:
				g.spawn(g.player+Vector2(183,16),3)
				offsets.append(Vector2(183,16))
			for j in offsets.size():g.enemies[j].p=g.player+offsets[j]
			if slot>=0:g.cast(slot)
			if slot!=2:g.attack()
			var key=g.D.HEROES[id][4]+"_"+["j","u","i","o"][slot+1]
			var frames=[7,11,18] if id==g.D.ZIMA else [7,13,22]
			if slot==2:frames=[15,23,248,258] if id==g.D.ZIMA else [11,62,145,483]
			for j in range(1,frames.back()+1):
				g.clock+=1.0/60
				g._physics_process(1.0/60)
				if j in frames:await snap(key+["","_hold","_late","_end"][frames.find(j)])

func capture_ursus():
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g.smooth_camera=false
	g.title_action(0)
	g.opening=0
	for step in 4:
		g.switch_hall(1)
		g._process(0.5)
	if g.hall!="ursus" or g.roster().keys()!=range(25,30):failures+=1
	await snap("ursus")
	for id in g.Sui.URSUS:
		g.profile(id)
		g.tick_camera(1)
		await snap("profile_"+g.D.HEROES[id][4])
		g.back()
		g.tick_camera(1)
	if OS.get_cmdline_user_args().has("--profiles"):return
	g.smooth_camera=true
	for id in g.Sui.URSUS:
		for slot in [-1,0,1,2]:
			g.start_run(id,false,true)
			g.clock=0.0
			g.hurt_time=0
			g.player=Vector2(492,374)
			g.aim=Vector2.RIGHT
			g.enemies[0].p=g.player+Vector2(88,0)
			g.enemies[1].p=g.player+Vector2(145,-74)
			g.enemies[2].p=g.player+Vector2(145,78)
			if id in [g.D.VIY,g.D.TOSKA] or (slot==2 and id==g.D.TALULAH):
				g.player.x-=120
				for e in g.enemies:e.p.x+=162
			if id==g.D.VIY:g.sui.progress=8
			if slot>=0:g.cast(slot)
			if id==g.D.TOSKA and slot==0:g.hurt(1,false,false,false,g.enemies[0])
			if id==g.D.TALULAH and slot==1:g.hurt(1,false,false,false,g.enemies[1])
			if id==g.D.DOMINION and slot==2:g.hurt(1,false,false,false,g.enemies[1])
			if not (id==g.D.TALULAH and slot>=0):g.attack()
			var key=g.D.HEROES[id][4]+"_"+["j","u","i","o"][slot+1]
			for frame in 7:
				g.clock+=1.0/60
				g._physics_process(1.0/60)
			await snap(key)
			for frame in (32 if id==g.D.TALULAH and slot==2 else 15):
				g.clock+=1.0/60
				g._physics_process(1.0/60)
			await snap(key+"_hold")
			if slot==2:
				for frame in 30:
					g.clock+=1.0/60
					g._physics_process(1.0/60)
				await snap(key+"_late")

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
	g.checkpoint.path=""
	if OS.get_cmdline_user_args().has("--kazimierz-only"):
		await capture_kazimierz()
		g.music.stop()
		g.queue_free()
		await process_frame
		await create_timer(0.25).timeout
		print("Kazimierz captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--iberia-only"):
		await capture_iberia()
		g.music.stop()
		g.queue_free()
		await process_frame
		await create_timer(0.25).timeout
		print("Iberia captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--students-only"):
		await capture_students()
		print("Student Union captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--ursus-only"):
		await capture_ursus()
		print("Ursus captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--higashi-only"):
		await capture_higashi()
		print("Higashi captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--ring-only"):
		await snap("title")
		await capture_ring()
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--training-only"):
		await capture_training()
		print("Training captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--cc-only"):
		await capture_terminal()
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--weapons-only"):
		await capture_weapons()
		await capture_tailors()
		print("Weapon captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--siracusa-only"):
		g.set_process_input(false)
		g.set_process(false)
		g.title_action(0)
		g.opening=0
		g.switch_hall(1)
		g._process(0.5)
		await capture_siracusa(await snap())
		await capture_tailors()
		print("Siracusa captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--shop-only"):
		await capture_shop()
		g.music.stop()
		g.queue_free()
		await process_frame
		g=load("res://scenes/main.tscn").instantiate()
		g.touch.enabled=true
		root.add_child(g)
		g.muted=true
		g.checkpoint.path=""
		g.rng.seed=2161
		await capture_shop_touch()
		g.music.stop()
		await create_timer(0.25).timeout
		print("Shop captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--sui-fx-only"):
		await capture_combat_fx()
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--pause-only"):
		await capture_pause()
		print("Pause captures. Failures: ",failures)
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--patriot-only"):
		await capture_population()
		await capture_patriot()
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--sui-only"):
		g.title_action(0)
		g.opening=0
		await capture_halls()
		await capture_sui()
		quit(int(failures>0))
		return
	if OS.get_cmdline_user_args().has("--lungmen-only"):
		g.title_action(0)
		g.opening=0
		await capture_halls()
		await capture_squad()
		quit(int(failures>0))
		return
	await snap("title")
	g.checkpoint.data={"depth":15}
	g.menu_item=1
	await snap("resume")
	g.checkpoint.data={}
	g.title_action(2)
	await snap("settings")
	g.back()
	await capture_terminal()
	g.title_action(0)
	g.opening=0
	await capture_halls()
	for i in g.SPOTS:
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
	if target.stun<1.8 or target.stun>2.0:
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
	await capture_squad()
	await capture_sui()
	await capture_tailors()
	await capture_population()
	await capture_patriot()
	await capture_pause()
	g.music.stop()
	g.queue_free()
	await process_frame
	await capture_mobile()
	await create_timer(0.25).timeout
	print("All captures. Failures: ",failures)
	quit(int(failures>0))
