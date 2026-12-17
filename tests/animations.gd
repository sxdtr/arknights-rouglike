extends SceneTree
var g
var failures=0
var checks=0

func check(ok,detail):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",detail)

func _initialize():
	call_deferred("run")

func check_sheath():
	for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		g.start_run(1)
		g.crates.clear()
		g.enemies.clear()
		var hit=g.player+direction*133
		g.spawn(hit,3)
		g.enemies[0].hp=300
		g.cast(0)
		var trails=g.fx.filter(func(f):return f.kind=="sheath")
		check(trails.size()==1,"one sheath stroke per hit")
		if trails.is_empty():continue
		var trail=trails[0]
		check(trail.color==Color("ffe11b") and trail.hit==hit,"yellow impact at target")
		check(is_equal_approx(trail.life,g.motion.duration) and trail.side==g.facing,"sheath direction and timing")
		check(Vector2.from_angle(trail.angle).is_equal_approx(direction),"sheath follows aim")
		g._physics_process(0.14)
		g.state="pause"
		g._physics_process(0.5)
		check(is_equal_approx(trail.time,0.14) and is_equal_approx(g.motion.phase,0.5),"pause holds sheath and motion together")
		g.state="play"
		g._physics_process(0.15)
		check(not g.fx.has(trail) and g.motion.phase==1.0,"sheath fades with recovery")

func check_flying_dragon():
	var dragon=preload("res://scripts/xianjing.gd")
	var atlas=dragon.atlas.get_image()
	check(atlas.get_pixel(0,0).a==0.0,"no rectangular backdrop while flying")
	# One ivory talon from each foot, ordered rear to front. The raised
	# hind foot in the second pose falls below the midpoint of the atlas.
	var claws=[
		[Vector2i(140,424),Vector2i(275,481),Vector2i(474,438),Vector2i(580,390)],
		[Vector2i(920,473),Vector2i(1039,514),Vector2i(1265,369),Vector2i(1367,344)],
		[Vector2i(99,887),Vector2i(176,923),Vector2i(300,882),Vector2i(372,894)],
		[Vector2i(884,881),Vector2i(1003,959),Vector2i(1189,913),Vector2i(1292,895)]
	]
	for frame in claws.size():
		var cell=dragon.CELLS[frame]
		var muzzle=dragon.MOUTH[frame]
		check(cell.has_point(muzzle) and atlas.get_pixelv(Vector2i(muzzle)).a>0.9,"visible bite point "+str(frame))
		for point in claws[frame]:
			var c=atlas.get_pixelv(point)
			check(cell.has_point(Vector2(point)) and c.a>0.9 and c.r>0.85 and c.g>0.75 and c.r>c.b,"visible claw "+str(point))
			var bottom=(point.y-dragon.BASE[frame].y)*dragon.SCALE-1.0
			check(bottom<9.0,"claw stays above ground shadow even at lowest hover "+str(point))

func siracusa_assets(id):
	var name_id=g.D.HEROES[id][4]
	var sheet=g.WALK_SHEETS[id]
	var img=sheet.get_image()
	var gear=g.Equipment.SirGear.PIECES[id-g.D.LAPPLAND]
	var source_size=[1672,1348,2048,2048,1596,1024,1024][id-g.D.LAPPLAND]
	var portrait=g.portraits[name_id]
	check(g.pics[name_id].atlas==sheet and portrait.get_size()==Vector2.ONE*source_size,"original portrait and atlas "+name_id)
	var crop=g.ART[name_id]
	check(Rect2(Vector2.ZERO,portrait.get_size()).encloses(crop) and crop.size.y>800,"profile and results crop "+name_id)
	var source=portrait.get_image()
	check(source.has_mipmaps() and source.get_pixel(0,0).a<0.05,"transparent portrait with mipmaps "+name_id)
	check(gear.resource_path.ends_with("/"+name_id+".svg") and gear.get_image().get_pixel(0,0).a<0.1,"separate weapon "+name_id)
	var grip_x=g.Equipment.SirGear.HANDLE[id-g.D.LAPPLAND]
	var grip_y=20 if id==g.D.VIGIL else floori(gear.get_height()*0.5)
	var weapon=gear.get_image()
	check(weapon.get_pixel(grip_x,grip_y).a>0.8,"grip rests on a solid piece of equipment "+name_id)
	if id==g.D.ANGELINA:
		var handle=weapon.get_pixel(grip_x,grip_y)
		check(handle.r>2*handle.g,"Angelina's red grip")
		var tip=weapon.get_width()-16
		check(weapon.get_pixel(tip,grip_y).a<0.1 and weapon.get_pixel(tip,grip_y-5).a>0.8 and weapon.get_pixel(tip,grip_y+5).a>0.8,"split gravity emitter")
	elif id==g.D.SUZURAN:
		for side in [-1,1]:
			check(weapon.get_pixel(grip_x+80,grip_y+side*15).a<0.1,"open space inside staff cable")
			check(weapon.get_pixel(grip_x+156,grip_y+side*30).a>0.8,"radiating gold fins")
	var stamps=[]
	var size=sheet.get_size()/Vector2(4,2)
	for j in 8:
		var cell=Rect2i(Vector2(j%4,floori(j/4.0))*size,size)
		var frame=img.get_region(cell)
		var region=frame.get_used_rect()
		check(region.size.y>300 and cell.has_point(Vector2i(g.PIVOTS[id][j])),"visible pose with foot pivot "+str([name_id,j]))
		check(frame.get_pixel(0,0).a<0.1 and frame.get_pixel(440,440).a<0.1,"transparent "+str([id,j]))
		var stamp=hash(frame.get_data())
		check(not stamps.has(stamp),"distinct pose "+str([id,j]))
		stamps.append(stamp)

func check_wind():
	# The foreground gusts must pass below the face at every angle.
	for layer in 3:
		var top=INF
		for i in 181:
			for tick in 24:
				var q=g.SirFX.Wind.point(deg_to_rad(i),tick*0.375,layer)
				if absf(q.x)<26:top=minf(top,q.y)
		check(top>-10 and top<INF,"gravity wind keeps the face clear "+str(layer))

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	check_flying_dragon()
	check_wind()
	g.rng.seed=622
	var m=g.motion
	var dwdb=g.Equipment.DWDB.get_image()
	var sword=preload("res://art/pixel/equipment/dusk.svg").get_image()
	check(sword.get_size()==Vector2i(146,36) and sword.get_pixel(30,18).a>0.9,"Dusk hilt pivot")
	check(sword.get_pixel(60,16).r>sword.get_pixel(116,16).r and sword.get_pixel(139,18).a>0.8,"Dusk lacquer and dark tip")
	check(dwdb.get_size()==Vector2i(45,45) and dwdb.get_pixel(22,22).a==0,"open DWDB centre")
	check(dwdb.get_pixel(22,3).r>0.8 and dwdb.get_pixel(22,7).r<0.15,"scarlet and black DWDB frame")
	for i in g.D.HEROES.size():
		if g.Sui.SIRACUSA.has(i):siracusa_assets(i)
		g.hall=g.Halls.residence(i)
		check(g.PIVOTS[i].size()==8 and g.WALK_SHEETS[i]!=null,"complete movement and attack sheet for "+str(i))
		g.profile(i)
		g.deploy()
		check(m.frame()==m.IDLE,"deploy rests")
		var seen={}
		# Walk towards open floor. Nian starts less than one stride from the west wall.
		var direction=Vector2.RIGHT if g.deck_pos.x<g.HOME.x else Vector2.LEFT
		for j in 18:
			g.step_deck(direction,1.0/60)
			seen[m.frame()]=true
		check(seen.size()==4 and g.deck_facing==direction.x,"four deck steps for "+str(i))
		g.step_deck(Vector2.ZERO,1.0/60)
		check(m.frame()==m.IDLE,"stop")
		g.deck_pos=Vector2(165,360)
		g.step_deck(Vector2.LEFT,1.0/60)
		check(m.frame()==m.IDLE,"no sliding at wall")
		g.start_run(i)
		g.enemies.clear()
		g.crates.clear()
		g.spawn(g.player+Vector2.RIGHT*320,3)
		Input.action_press("ui_left")
		g.player_tick(0.02)
		check(m.moving and m.frame()==3 and g.facing==1,"backpedal while aiming")
		g.attack()
		check(m.frame()==m.WINDUP,"prepare")
		if i==g.D.EXUSIAI:
			check(g.WALK_SHEETS[i].get_size()==Vector2(1774,887) and g.PIVOTS[i].size()==8,"Exusiai eight poses")
			check(g.ExusiaiFX.EQUIPMENT.get_size()==Vector2(64,30) and g.bullets.back().style=="tracer","Exusiai equipment and tracer")
		if i==g.D.TEXAS:
			check(g.fx.back().kind=="twin_slash" and g.fx.back().color==g.texas.GOLD_EDGE,"gold to white slash")
			var f=g.TexasFX
			check(is_equal_approx(f.storm_opacity(0.20,0.0),0.90) and is_equal_approx(f.storm_opacity(0.20,1.0),0.90),"both blades initially at 90 percent opacity")
			check(f.storm_opacity(0.70,0.05)<f.storm_opacity(0.70,0.5) and f.storm_opacity(0.70,0.5)<f.storm_opacity(0.70,0.95),"fade moves from the trailing edge to the tip")
			check(f.storm_opacity(0.80,0.0)==0 and f.storm_opacity(0.80,1.0)>0.5 and is_zero_approx(f.storm_opacity(1.20,1.0)),"last part of each blade fades out fully")
			check(g.TexasFX.BLADES.all(func(b):return b.get_size()==Vector2(96,25)),"both sword textures")
			check(g.WALK_SHEETS[i].get_size()==Vector2(1774,887) and g.PIVOTS[i].size()==8,"Texas animation sheet")
		if i==1:
			var sweep=g.fx.back()
			check(sweep.kind=="sweep" and sweep.color==Color.WHITE,"white normal slash")
			check(is_equal_approx(sweep.life,m.duration) and sweep.side==1,"slash sync and direction")
			check(g.Equipment.SWORD.get_width()==100 and g.Equipment.BEACON.get_width()==162,"operator equipment atlas")
		g.state="pause"
		g._physics_process(0.5)
		check(m.phase==0,"pause")
		g.state="play"
		g._physics_process(m.duration*0.4)
		check(m.frame()==m.RELEASE,"release")
		g._physics_process(m.duration*0.35)
		check(m.frame()==m.RECOVER,"recovery")
		g._physics_process(m.duration*0.3)
		check(m.frame()<4,"resume walking")
		Input.action_release("ui_left")
		g.player_tick(0.01)
		check(m.frame()==m.IDLE,"idle")
		var seconds=m.duration
		g.stats[1]=0.3
		g.attack()
		check(m.duration<seconds,"attack speed")
		if i==1:
			check(is_equal_approx(g.fx.back().life,m.duration),"slash follows attack speed")
			g.enemies[0].p=g.player+Vector2.LEFT*75
			g.attack()
			check(g.fx.any(func(effect):return effect.kind=="sweep" and effect.side==-1),"mirrored slash")
		g.enter_room(g.cell,g.CENTER)
		check(m.frame()==m.IDLE,"room transition")
	for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		g.start_run(2)
		g.enemies.clear()
		g.cast(1)
		g.mon.p=g.CENTER
		g.spawn(g.mon.p+dir*60,3)
		var enemy=g.enemies[0]
		var initial=enemy.hp
		for j in 3:g.mon_tick(1.0/60)
		check(g.mon.raise>0 and enemy.hp==initial,"wind-up does not hit")
		g.mon_tick(1.0/60)
		check(enemy.hp<initial and g.mon.raise==0 and g.mon.swipe==dir,"claw impact")
		check(g.fx.back().kind=="claw" and g.fx.back().p==enemy.p,"marks align with target")
		var remaining=enemy.hp
		for j in 16:g.mon_tick(1.0/60)
		check(enemy.hp==remaining,"no extra hits")
		g.mon_tick(1.0/60)
		check(enemy.hp<remaining,"second swipe after 17 frames with +50 haste")
		g.mon.cd=0
		g.mon_tick(0.04)
		enemy.p+=dir*130
		g.mon_tick(0.08)
		check(g.mon.raise==0 and g.mon.cd<=0,"cancel raised claw out of reach")
	check_sheath()
	print("Animation assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
