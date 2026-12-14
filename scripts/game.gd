extends "res://scripts/combat.gd"

const BOX_LAYOUTS = [
	[[-330,-110],[330,110],[-330,110],[330,-110]],
	[[-220,-108],[-220,-52],[220,108],[220,52]],
	[[-370,145],[370,-145],[-150,145],[150,-145]],
	[[-265,0],[-321,0],[265,0],[321,0]],
	[[-310,-140],[310,-140],[0,130],[0,-130]],
	[[-180,-90],[-180,90],[180,-90],[180,90]],
	[[-360,120],[-304,120],[360,-120],[304,-120]],
	[[-192,150],[192,-150],[-248,150],[248,-150]]
]

func start_run(index):
	aim = Vector2.RIGHT
	facing = 1
	selected = index
	hero = D.HEROES[index]
	tint = Color(hero[5])
	max_hp = hero[6]
	hp = max_hp
	coins = 10
	kills = 0
	depth = 1
	stats = [0.0,0.0,0,0.0,0.0,0,0.0,0]
	inventory.clear()
	skill_cd = [0.0,0.0,0.0]
	attack_time = 0.0
	run_time = 0.0
	max_armor = D.ARMOR[index]
	armor = max_armor
	armor_wait = 0.0
	shield = false
	buffs = [0.0,0.0,0.0]
	mon = {}
	sheath_hits = 0
	ult_wait = 0.0
	burst_wait = 0.0
	flash = 0.0
	state = "play"
	next_floor()

func continue_run():
	if checkpoint.data.is_empty():return
	checkpoint.restore(self)
	hero=D.HEROES[selected]
	tint=Color(hero[5])
	flash=0.0
	state="play"
	next_floor(true)

func next_floor(restoring=false):
	if depth>D.total_floors():
		depth = D.total_floors()
		checkpoint.clear()
		state="win"
		sync_music()
		sound("gate")
		return
	zone = D.theme_index(depth)
	if not restoring:checkpoint.capture(self)
	plan = Plan.generate(rng,depth)
	enter_room(Vector2i.ZERO,CENTER)
	toast("存档写入失败，本层仅在本次运行中可继续" if checkpoint.failed else "第 %02d 层    /    %s"%[depth,D.THEMES[zone][0]])
	sound("gate")

func enter_room(pos,origin):
	cell = pos
	room = plan[pos]
	player = origin
	motion.reset()
	boss_intro=0.0
	rain.clear()
	chill_left=0.0
	freeze_left=0.0
	burn_left=0.0
	burn_tick=0.0
	player_stun=0.0
	knockback=Vector2.ZERO
	wall_shake=0.0
	eye_history.clear()
	amiya_cast=0.0
	door_delay = 0.4
	slow_time = 0
	hurt_time = 0.8
	message_time = 0.0
	end_sequence()
	if not mon.is_empty():
		mon.p=clamp_pos(origin+Vector2(0,66),26)
		mon.raise=0.0
		mon.swipe=Vector2.ZERO
	enemies.clear()
	crates.clear()
	warnings.clear()
	bullets.clear()
	fx.clear()
	sync_music()
	if not room.seen:
		room.seen = true
		if room.kind=="shop":
			room.stock = roll_items(0,7,2)+[-1]
		if room.kind=="event":
			room.event = rng.randi_range(0,D.EVENTS.size()-1)
	if room.cleared:
		return
	if room.kind=="boss":
		boss_intro=BOSS_INTRO_TIME if smooth_camera else 0.0
		var group = D.THEMES[zone][5]
		for i in group.size():
			var offset = -300 if player.x>700 else 300
			spawn(CENTER+Vector2(offset,0 if group.size()==1 else i*240-120),1,group[i])
		return
	for pair in BOX_LAYOUTS[room.layout]:
		var box = CENTER+Vector2(pair[0],pair[1])
		if box.distance_to(player)>86:
			crates.append(box)
	# Six extra perimeter obstacles leave the door axes and spawn points open.
	for j in 6:
		var flank=1 if (j+room.layout)%2==0 else -1
		var box=CENTER+Vector2([-440,-330,-110,110,330,440][j],flank*183)
		if box.distance_to(player)>86 and crates.all(func(c):return c.distance_to(box)>54):
			crates.append(box)
	var count = 3+mini(4,floori(depth/6.0))+rng.randi_range(0,1)
	for i in count:
		var p:Vector2
		for attempt in 100:
			p = Vector2(rng.randi_range(126,1154),rng.randi_range(177,573))
			if p.distance_to(player)>288 and crates.all(func(c):return p.distance_to(c)>60) and enemies.all(func(e):return p.distance_to(e.p)>86):
				break
		var pool=D.ARCHETYPES[zone]
		var skin=rng.randi_range(0,pool.size()-1)
		if pool[skin]==5 and i>0:skin=1
		spawn(p,pool[skin],-1,skin)

func finish_room():
	room.cleared = true
	rain.clear()
	fx=fx.filter(func(effect):return effect.kind!="frost")
	bullets.clear()
	# The doors open immediately. Only slug fuses remain live until we leave.
	warnings=warnings.filter(func(w):return w.get("type","")=="虫爆")
	end_sequence()
	var reward = 3+floori(zone/2.0)
	if room.kind=="elite":
		reward += 4
		give(rng.randi_range(0,7))
	elif room.kind=="boss":
		reward += 10
		regen(1)
		options = roll_items(8,14,3)
		choice = 0
		state = "reward"
		sync_music()
	else:
		toast("区域肃清    +%d 金币"%reward)
	coins += reward
	sound("clear")

func interact():
	if not can_interact() or not nearby():
		return
	choice=0
	if room.exit:
		depth+=1
		next_floor()
	elif room.kind=="treasure":
		room.used=true
		give(rng.randi_range(0,7))
	elif room.kind in ["shop","event"]:
		state=room.kind
		sound("step")

func shop_price(slot):
	return 4+floori((depth-1)/4.0) if slot==2 else 12+floori((depth-1)/2.0)

func confirm_option():
	if state=="reward":
		give(options[choice])
		state="play"
	elif state=="shop":
		var id = room.stock[choice]
		var price = shop_price(choice)
		if id==-2:
			toast("这件商品已售出")
		elif coins<price:
			toast("金币不足")
		elif id==-1 and hp>=max_hp:
			toast("生命值已满")
		else:
			coins-=price
			if id==-1:
				regen(2)
				sound("heal")
				toast("恢复 2 点生命")
			else:
				give(id)
			room.stock[choice]=-2
	elif state=="event":
		if choice!=2:
			match room.event*2+choice:
				0: regen(2)
				1: coins+=10
				2:
					if hp<=1:
						toast("生命不足，无法交换")
						return
					hp-=1
					give(rng.randi_range(0,7))
				3:
					if coins<8:
						toast("金币不足")
						return
					coins-=8
					give(rng.randi_range(0,7))
				4: give(rng.randi_range(0,7))
				5: coins+=12
			sound("coin")
		room.used=true
		state="play"

func _input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key = event.keycode
	if key==KEY_M:
		muted=not muted
		AudioServer.set_bus_mute(0,muted)
		return
	if key==KEY_F11:
		get_window().mode = Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	var change = int(key in [KEY_D,KEY_RIGHT])-int(key in [KEY_A,KEY_LEFT])
	var confirm = key in [KEY_ENTER,KEY_SPACE,KEY_J,KEY_E]
	match state:
		"play":
			if action_locked() and key not in [KEY_ESCAPE,KEY_TAB]:return
			match key:
				KEY_ESCAPE,KEY_TAB: state="pause"
				KEY_E: interact()
				KEY_J:
					if attack_time<=0: attack()
				KEY_U: cast(0)
				KEY_I: cast(1)
				KEY_O: cast(2)
		"pause":
			if key in [KEY_ESCAPE,KEY_TAB,KEY_ENTER]: state="play"
			if key==KEY_R: state="abandon"
			if key==KEY_Q and not checkpoint.data.is_empty():
				state="title"
		"abandon":
			if key==KEY_ENTER:
				checkpoint.clear()
				state="select"
			elif key==KEY_ESCAPE: state="pause"
		"win","lost":
			if key==KEY_ENTER: state="select"
			elif key==KEY_R: start_run(selected)
		"reward","event","shop":
			if change:
				choice=posmod(choice+change,3)
				sound("step")
			if confirm: confirm_option()
			elif key==KEY_ESCAPE and state!="reward": state="play"

func player_tick(dt):
	if freeze_left>0 or boss_intro>0:return
	if player_stun>0:
		player=clamp_pos(player+knockback*dt,17)
		knockback=knockback.move_toward(Vector2.ZERO,4100*dt)
		player_stun=maxf(0,player_stun-dt)
		motion.travel(0)
		return
	var move = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	move += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	move = move.limit_length()
	var before = player
	if move.length_squared()>0.01:
		player = clamp_pos(player+move*speed()*dt,17)
		for box in crates:
			if player.distance_to(box)<41:
				player = box+box.direction_to(player)*41
		if enemies.is_empty():
			aim=move
			if move.x!=0: facing=signi(int(sign(move.x)))
	if room.cleared and door_delay<=0:
		for i in 4:
			var neighbor = cell+Plan.DIRS[i]
			if neighbor in plan and player.distance_to(DOORS[i])<50 and move.dot(Vector2(Plan.DIRS[i]))>0.5:
				enter_room(neighbor,DOORS[(i+2)%4]+Vector2(Plan.DIRS[i])*73)
				sound("step")
				return
	target()
	motion.travel(before.distance_to(player), (player.x-before.x)*facing<0)
	if Input.is_key_pressed(KEY_J) and attack_time<=0:
		attack()

func _physics_process(dt):
	if state!="play":
		return
	if boss_intro>0:
		boss_intro=maxf(0.0,boss_intro-dt)
		if boss_intro<0.00001:boss_intro=0.0
		return
	run_time+=dt
	for i in 3:
		skill_cd[i]=maxf(0,skill_cd[i]-dt)
	motion.tick(dt)
	amiya_cast=maxf(0,amiya_cast-dt)
	wall_shake=maxf(0,wall_shake-dt)
	attack_time-=dt
	hurt_time-=dt
	slow_time-=dt
	flash-=dt
	door_delay-=dt
	for effect in fx.duplicate():
		effect.time -= dt
		if effect.time<=0: fx.erase(effect)
	tick_status(dt)
	if hp>0:
		player_tick(dt)
		if boss_intro>0:return
		special_tick(dt)
		foes_tick(dt)
		hazards_tick(dt)
	enemies=enemies.filter(func(e):return e.hp>0)
	if hp<=0:
		checkpoint.clear()
		state="lost"
		sync_music()
		sound("over")
	elif not room.cleared and enemies.is_empty():
		finish_room()

func _process(dt):
	if state in ["title","settings","select","profile","play","deck"]:
		clock+=dt
	message_time-=dt
	queue_redraw()
