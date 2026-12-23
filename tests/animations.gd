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

func check_grip(id,frame,hand,img,cell,pin,weapon_scale):
	var key=g.D.HEROES[id][4]
	var point=Vector2i(hand[frame*2],hand[frame*2+1])
	check(cell.has_point(point) and img.get_pixelv(point).a>0.40,"hand touches pose "+str([key,frame,point]))
	var rig=g.Equipment.UrsusGear
	var a=rig.anchor(g,id,Vector2.ZERO,frame,1,84,hand,true)
	var b=rig.anchor(g,id,Vector2.ZERO,frame,-1,84,hand,true)
	check(a.is_equal_approx(b*Vector2(-1,1)) and a.y<0 and a.y>-84,"mirror grip "+str([key,frame]))
	for side in [-1,1]:
		if pin!=null:
			var p=a if side==1 else b
			var basis=g.Equipment.StudentGear.basis(p,side,frame*0.45-1.57,weapon_scale,pin)
			check((basis*pin).is_equal_approx(p),"rotating weapon grip "+str([key,frame,side]))
		if frame==g.motion.IDLE:
			# The lobby draws a padded square centered 48% of its height above the feet.
			var crop=g.pics[key].region
			var feet=Vector2(110,215)
			var anchor=rig.anchor(g,id,feet,frame,side,125.0,hand,false)
			var local=(anchor-feet+Vector2.DOWN*60.0)*Vector2(side,1)
			var projected=crop.get_center()+local*crop.size/125.0
			check(projected.distance_to(Vector2(point))<0.01,"idle icon grip "+str([key,side]))

func check_poses(id,joints,pin=null,weapon_scale=0.178):
	var key=g.D.HEROES[id][4]
	var img=g.WALK_SHEETS[id].get_image()
	var stamps=[]
	for j in 8:
		# Read the same region as the renderer, including space for trailing hair.
		var cell=Rect2i(g.operator_region(id,j))
		var frame=img.get_region(cell)
		var stamp=hash(frame.get_data())
		var label=str([key,j])
		check(not stamps.has(stamp) and frame.get_pixel(0,0).a<0.1,"unique transparent pose "+label)
		stamps.append(stamp)
		var pivot=Vector2i(g.PIVOTS[id][j])
		check(cell.has_point(pivot) and frame.get_used_rect().size.y>300,"planted pose "+label)
		var low=cell.end
		var high=cell.position
		# Ignore soft edge pixels. Sample every third column and the full sole row.
		for y in range(cell.position.y,cell.end.y):
			for x in range(cell.position.x,cell.end.x,1 if y==pivot.y else 3):
				if img.get_pixel(x,y).a<0.45:continue
				low.x=mini(low.x,x)
				low.y=mini(low.y,y)
				high.x=maxi(high.x,x)
				high.y=maxi(high.y,y)
		var bounds=Rect2i(low,high-low+Vector2i.ONE)
		check(cell.encloses(bounds.grow(1)) and high.y==pivot.y,"unclipped silhouette and ground contact "+label)
		check(absf(bounds.size.y/g.HEIGHTS[id]-1.0)<0.10,"consistent in-game scale "+label)
		if j==g.motion.IDLE:
			var crop=g.pics[key].region
			check(crop.encloses(Rect2(bounds)) and absf(bounds.size.y-g.HEIGHTS[id])<=2,"idle framing "+key)
			check(crop.size.x==crop.size.y and absf(g.HEIGHTS[id]/crop.size.y-0.97)<0.03,"matching icon scale "+key)
		for hand in joints:
			check_grip(id,j,hand,img,cell,pin,weapon_scale)

func siracusa_assets(id):
	var name_id=g.D.HEROES[id][4]
	var sheet=g.WALK_SHEETS[id]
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
	check_poses(id,[g.Equipment.SirGear.HANDS[id-g.D.LAPPLAND]])

func check_haruka_staff(art):
	var staff=g.Equipment.EastGear.HarukaStaff
	check(art.get_size()==Vector2i(672,272) and art.has_mipmaps(),"Haruka detailed staff and reduced scales")
	for tex in [staff.FISH,staff.TAG,staff.GLOVE]:
		var img=tex.get_image()
		check(img.has_mipmaps() and img.get_pixel(0,0).a<0.01 and img.get_used_rect().size.y>70,"Haruka transparent accessory "+tex.resource_path)
	var lacquer=art.get_pixel(586,112)
	var ivory=art.get_pixel(426,86)
	var gold=art.get_pixelv(Vector2i(2*staff.LAMP))
	check(lacquer.r>lacquer.g*2 and ivory.g>0.7 and gold.r>0.92 and gold.r>gold.b,"Haruka enamel, ivory and lantern")
	for point in [Vector2i(250,34),Vector2i(276,49),Vector2i(279,86),Vector2i(324,68)]:
		check(art.get_pixelv(point*2).a<0.08,"Haruka open spoke or split crest "+str(point))
	for point in [Vector2(321,51),Vector2(324,87),staff.TAG_PIN,staff.FISH_PIN]:
		check(art.get_pixelv(Vector2i(point*2)).a>0.85,"Haruka crest and trinket pivots "+str(point))
	var anchor=Vector2(583,411)
	for phase in [0.0,0.12,0.34,0.48,0.63,0.82,1.0]:
		for pitch in [-PI/2,0,PI/2]:
			var angle=staff.tilt(pitch,phase,0.0,false)
			var left=staff.basis(anchor,-1,angle,staff.SCALE)
			var right=staff.basis(anchor,1,angle,staff.SCALE)
			check((right*staff.GRIP).distance_to(anchor)<0.001 and (left*staff.GRIP).distance_to(anchor)<0.001,"Haruka grip remains fixed")
			var a=left*staff.FISH_PIN-anchor
			var b=right*staff.FISH_PIN-anchor
			check(a.distance_to(b*Vector2(-1,1))<0.001,"Haruka hanging fish follows facing")
			if phase>=0.63:check(angle>=-1.07 and angle<=0.24,"Haruka recovers clear of the cheek and floor")

func check_saga_blade(gear):
	var fx=gear.SagaFX
	for tex in [fx.MAPLE,fx.ECHO]:
		var image=tex.get_image()
		check(image.has_mipmaps() and image.get_pixel(0,0).a<0.01 and image.get_used_rect().size.x>100,"Saga layered effect "+tex.resource_path)
	var scale=gear.SCALE[0]
	var grips=gear.GRIPS[0]
	for hot in [false,true]:
		var r=fx.radius((2.8 if hot else 1.8)*g.D.BODY,hot)
		for pitch in [-PI/2,-PI/4,0,PI/4,PI/2]:
			var path=fx.arc(r,sin(pitch))
			for t in [0.13,0.24,0.46,0.58,0.66]:
				var frame=5 if t<0.18 else (6 if t<0.63 else 7)
				var hand=gear.Rig.anchor(g,g.D.SAGA,Vector2(0,19),frame,1,84,grips,true)
				var pose=fx.pose(pitch,t,gear.REST[0],hand,-1,r,scale)
				var tip=hand+(Vector2(265*pose.y,-27)*scale).rotated(pose.x)
				var stroke=path[0].bezier_interpolate(path[1],path[2],path[3],fx.progress(t)).rotated(pitch)
				check(tip.distance_to(stroke)<0.5,"Saga blade tip tracks arc "+str([hot,pitch,t,tip.distance_to(stroke)]))

func east_assets(id):
	var k=id-g.D.SAGA
	var key=g.D.HEROES[id][4]
	var atlas=g.WALK_SHEETS[id]
	var portrait=g.portraits[key]
	var gear=g.Equipment.EastGear
	var weapon=gear.BLADES[k].get_image()
	check(portrait.get_width()==[2048,1352,2048][k] and portrait.get_image().has_mipmaps(),"original portrait "+key)
	check(g.pics[key].atlas==atlas and gear.GRIPS[k].size()==16,"hand and atlas mapping "+key)
	check(weapon.get_pixel(gear.HANDLE[k],int(weapon.get_height()/2)).a>0.8,"solid grip "+key)
	if id==g.D.SAGA:check_saga_blade(gear)
	if id==g.D.HARUKA:check_haruka_staff(weapon)
	if id==g.D.MIZUKI:
		check(gear.OPEN.get_width()==284 and gear.OPEN.get_height()==224,"open parasol")
	check_poses(id,[gear.GRIPS[k]])

func ursus_assets(id):
	var key=g.D.HEROES[id][4]
	var k=id-g.D.TALULAH
	var atlas=g.WALK_SHEETS[id]
	var portrait=g.portraits[key]
	var gear=g.Equipment.UrsusGear
	var art=gear.BLADES[k].get_image()
	var grip=gear.PINS[k]
	check(portrait.get_width()==[1408,1532,1504,1328,1700][k] and portrait.get_image().has_mipmaps(),"Ursus source portrait "+key)
	check(g.pics[key] is AtlasTexture and g.pics[key].atlas==atlas and gear.HAND[k].size()==16,"dossier and joints "+key)
	check(art.get_pixelv(grip).a>0.8,"solid grip "+key)
	check(art.get_used_rect().size.x>96 and art.get_used_rect().size.y>32,"dedicated weapon "+key)
	if id==g.D.TOSKA:check(gear.ARROW.get_width()==176 and art.get_height()>=400,"independent bow limbs and arrow")
	if id==g.D.HELLAGUR:check(gear.SAYA.get_width()>200,"saya")
	if id==g.D.DOMINION:check(gear.STEEL.get_width()>120,"offhand knife")
	if id==g.D.VIY:check(gear.SHEATH.get_width()>140,"inscribed blade sheath")
	var joints=[gear.HAND[k]]
	if k>=3:joints.append(gear.AUX[k-3])
	check_poses(id,joints)

func student_assets(id):
	var key=g.D.HEROES[id][4]
	var k=id-g.D.ZIMA
	var gear=g.Equipment.StudentGear
	var atlas=g.WALK_SHEETS[id]
	var portrait=g.portraits[key]
	var weapon=[gear.Hammer,gear.Launcher][k].get_image()
	var grip=gear.GRIP[k]
	var hand=gear.HAND[k]
	check(portrait.get_width()==[1400,2048][k] and portrait.get_image().has_mipmaps(),"full student portrait "+key)
	check(g.pics[key] is AtlasTexture and g.pics[key].atlas==atlas and hand.size()==16,"student dossier and joints "+key)
	check(weapon.has_mipmaps() and weapon.get_pixelv(Vector2i(grip)).a>0.6,"mipmapped weapon, visible grip "+key)
	if id==g.D.ROSA:
		check(gear.Wheel.get_size()==Vector2(100,100) and gear.Bolt.get_width()>=180,"independent windlass and harpoon")
		check(gear.Wheel.get_image().get_pixel(50,50).a>0.8,"windlass hub")
	check_poses(id,[hand],grip,gear.SCALE[k])

func iberia_assets(id):
	var key=g.D.HEROES[id][4]
	var k=id-g.D.LODESTAR
	var gear=g.Equipment.IberiaGear
	var atlas=g.WALK_SHEETS[id]
	var portrait=g.portraits[key]
	var face=preload("res://scripts/joint/art.gd").FACES[id]
	var face_center=Vector2i(Vector2(face[0],face[1])*portrait.get_width()/160.0)
	check(portrait.get_width()==[1308,2048,2048,2048][k] and portrait.get_image().has_mipmaps(),"full portrait "+key)
	check(portrait.get_image().get_pixelv(face_center).a>0.95,"co-op cropped face "+key)
	check(g.pics[key] is AtlasTexture and g.pics[key].atlas==atlas,"shared profile and atlas "+key)
	var pieces=[[gear.Case,gear.Mercury,gear.Compass],[gear.Rapier,gear.Lantern,gear.Pistol],[gear.Bag,gear.Ray,gear.Keys],[gear.Saber]][k]
	for texture in pieces:
		var art=texture.get_image()
		check(art.has_mipmaps() and art.get_used_rect().size.x>=48 and art.get_used_rect().size.y>=44,"detailed weapon "+texture.resource_path)
	var joints=[gear.HAND[k]]
	if id!=g.D.THORNS:joints.append(gear.OFF[k])
	check_poses(id,joints,gear.PINS[k])

func kazimierz_assets(id):
	var key=g.D.HEROES[id][4]
	var k=id-g.D.MLYNAR
	var gear=g.Equipment.KazimierzGear
	var atlas=g.WALK_SHEETS[id]
	var portrait=g.portraits[key]
	var face=preload("res://scripts/joint/art.gd").FACES[id]
	var face_center=Vector2i(Vector2(face[0],face[1])*portrait.get_width()/160.0)
	check(portrait.get_width()==[2048,2048,1420,1024,2048][k] and portrait.get_image().has_mipmaps(),"full portrait "+key)
	check(portrait.get_image().get_pixelv(face_center).a>0.95,"co-op cropped face "+key)
	check(g.pics[key] is AtlasTexture and g.pics[key].atlas==atlas,"shared profile and atlas "+key)
	var pieces=[[gear.Longsword,gear.Paper,gear.Sheath],[gear.Lance,gear.Sun,gear.Plume],
		[gear.Inscription,gear.Shield],[gear.Rapier,gear.Scabbard],[gear.Arbalest,gear.Quill]][k]
	for texture in pieces:
		var art=texture.get_image()
		check(art.has_mipmaps() and art.get_used_rect().size.x>=48 and art.get_used_rect().size.y>=30,"detailed weapon "+texture.resource_path)
	check_poses(id,[gear.HAND[k],gear.OFF[k]],gear.PINS[k])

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
		if g.Sui.HIGASHI.has(i):east_assets(i)
		if g.Sui.URSUS.has(i):ursus_assets(i)
		if g.Sui.STUDENTS.has(i):student_assets(i)
		if g.Sui.IBERIA.has(i):iberia_assets(i)
		if g.Sui.KAZIMIERZ.has(i):kazimierz_assets(i)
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
