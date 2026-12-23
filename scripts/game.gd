extends "res://scripts/combat.gd"

const Shop=preload("res://scripts/shop.gd")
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

func start_run(index,contract=false,practice=false):
	if contract and not cc.opened:return
	if cc.active:cc.finish(false)
	training.active=practice and not contract
	difficulty.begin(contract or training.active)
	aim = Vector2.RIGHT
	facing = 1
	dash_cd=0.0
	hoshi.guards=0
	lin.wall_wait=0.0
	swire.reset()
	selected = index
	sui=Sui.create(index)
	hero = D.HEROES[index]
	tint = Color(hero[5])
	max_hp = hero[6]
	hp = max_hp
	coins = 10
	kills = 0
	depth = 1
	stats = [0.0,0.0,0,0.0,0.0,0,0.0,0]
	revive_used = 0
	pause_scroll = 0
	options.clear()
	inventory.clear()
	rebuild_relics()
	skill_cd = [0.0,0.0,0.0]
	attack_time = 0.0
	run_time = 0.0
	armor = max_armor
	armor_wait = 0.0
	shield = false
	buffs = [0.0,0.0,0.0]
	mon = {}
	ult_wait = 0.0
	flash = 0.0
	state = "play"
	if training.active:
		training.stage(self)
	elif contract:
		cc.begin()
		cc.stage(self)
	else:next_floor()

func continue_run():
	if checkpoint.data.is_empty():return
	training.active=false
	if cc.active:cc.finish(false)
	options.clear()
	checkpoint.restore(self)
	hero=D.HEROES[selected]
	tint=Color(hero[5])
	flash=0.0
	state="play"
	next_floor(true)

func next_floor(restoring=false):
	if training.active:return
	if depth>D.total_floors():
		depth = D.total_floors()
		if not cc.active:difficulty.clear_level()
		checkpoint.clear()
		state="win"
		sync_music()
		sound("gate")
		return
	zone = D.theme_index(depth)
	if sui!=null:sui.begin_floor(self)
	if not restoring:checkpoint.capture(self)
	plan = Plan.generate(rng,depth)
	enter_room(Vector2i.ZERO,CENTER)
	toast("存档写入失败，本层仅在本次运行中可继续" if checkpoint.failed else "第 %02d 层    /    %s"%[depth,D.THEMES[zone][0]])
	sound("gate")

func enter_room(pos,origin,spawn_room=true):
	touch.tap_id=Touch.NONE
	cell = pos
	room = plan[pos]
	player = origin
	dash_time=0.0
	dash_start=origin
	dash_dir=Vector2.ZERO
	last_move=Vector2.ZERO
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
	swire.bottles.clear()
	if not mon.is_empty():
		mon.p=clamp_pos(origin+Vector2(0,66),26)
		mon.raise=0.0
		mon.swipe=Vector2.ZERO
	enemies.clear()
	crates.clear()
	warnings.clear()
	bullets.clear()
	fx.clear()
	if sui!=null:sui.enter(self)
	sync_music()
	if training.active:
		training.targets(self)
		return
	if not room.seen:
		room.seen = true
		if room.kind=="shop":
			room.stock = [Shop.MEDKIT] + shop_relics()
		if room.kind=="event":
			room.event = rng.randi_range(0,D.EVENTS.size()-1)
	if room.cleared:
		return
	if int(rstats.get("room_shield",0))>0 and room.kind in ["elite","boss"]:
		shield = true
	if not spawn_room:return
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
	if room.kind=="fight":count+=rng.randi_range(2,5)
	for i in count:
		var p=enemy_spawn()
		var pool=D.ARCHETYPES[zone]
		var skin=rng.randi_range(0,pool.size()-1)
		if pool[skin]==5 and i>0:skin=1
		spawn(p,pool[skin],-1,skin)

func spawn_clear(p:Vector2) -> bool:
	if p.distance_squared_to(player)<=288*288:return false
	for c in crates:
		if p.distance_squared_to(c)<=60*60:return false
	for e in enemies:
		if p.distance_squared_to(e.p)<=86*86:return false
	return true

func enemy_spawn() -> Vector2:
	for attempt in 100:
		var p=Vector2(rng.randi_range(126,1154),rng.randi_range(177,573))
		if spawn_clear(p):return p
	# A dense room can exhaust the random attempts. Search the same bounds
	# instead of accepting an occupied location on the last attempt.
	for y in range(177,574,12):
		for x in range(126,1155,12):
			if spawn_clear(Vector2(x,y)):return Vector2(x,y)
	push_error("No valid entry point for an enemy in layout %s"%room.layout)
	return FIELD.position+Vector2(40,40)

func offer_relics(weights):
	options=roll_tier_items(weights,3)
	choice=0
	state="reward"
	sync_music()

func finish_room():
	if training.active:return
	room.cleared = true
	rain.clear()
	fx=fx.filter(func(effect):return effect.kind!="frost")
	bullets.clear()
	# The doors open immediately. Only slug fuses remain live until we leave.
	warnings.assign(warnings.filter(func(w):return w.get("type","")=="虫爆"))
	end_sequence()
	swire.bottles.clear()
	if cc.active:
		cc.finish(true)
		state="cc_result"
		sync_music()
		sound("clear")
		return
	var reward = maxi(0,3+floori(zone/2.0)+int(rstats.get("room_gold",0)))
	if room.kind=="elite":
		reward += 4
		var elite_w = [10,34,33,17,6] if zone<3 else [4,24,36,25,11]
		offer_relics(elite_w)
	elif room.kind=="boss":
		reward += 10
		regen(1)
		var boss_w = [0,0,46,38,16] if zone<3 else [0,0,22,46,32]
		offer_relics(boss_w)
	else:
		toast("区域肃清    +%d 金币"%reward)
	coins += reward
	sound("clear")

func interact():
	if state!="play" or not can_interact():return
	if room.kind=="shop":
		if Shop.near_merchant(self):refresh_shop()
		else:buy_nearby()
		return
	if not nearby():
		return
	choice=0
	if room.exit:
		depth+=1
		next_floor()
	elif room.kind=="treasure":
		room.used=true
		if rng.randi_range(0,1)==0:
			var amount=rng.randi_range(8,15)
			coins+=amount
			add_effect("burst",CENTER,GOLD,48,0.35)
			add_effect("num",CENTER+Vector2.UP*52,GOLD,22,0.85,"+%d"%amount)
			toast("打开宝箱    获得 %d 枚金币"%amount)
			sound("coin")
		else:
			offer_relics([44,33,15,6,2])
	elif room.kind=="event":
		state=room.kind
		sound("step")

func shop_relics():
	var weights=[34,34,20,9,3] if zone<3 else [20,30,28,16,6]
	return roll_tier_items(weights,Shop.SLOTS.size()-1)

func refresh_price():
	return 3+room.get("refreshes",0)

func refresh_shop():
	var cost=refresh_price()
	if coins<cost:
		toast("金币不足    还差 %d 枚"%(cost-coins))
		return
	# Roll before replacing stock so blocked_items also excludes the old display.
	var fresh=shop_relics()
	if fresh.size()!=Shop.SLOTS.size()-1:
		toast("新藏品不足")
		return
	room.stock=[room.stock[0]]+fresh
	room.refreshes=room.get("refreshes",0)+1
	coins-=cost
	for i in range(1,Shop.SLOTS.size()):
		add_effect("burst",Shop.SLOTS[i]+Vector2.UP*22,D.item_color(room.stock[i]),38,0.32)
	sound("coin")
	toast("已刷新 5 件藏品    -%d 金币"%cost)

func shop_price(slot):
	var id=room.stock[slot]
	if id==Shop.SOLD:return 0
	var base=4+floori((depth-1)/4.0) if id==Shop.MEDKIT else D.TIER_BASE_PRICES[D.item_tier(id)]+depth-1
	return maxi(1,roundi(base*(1.0-float(rstats.get("discount",0.0)))))+difficulty.surcharge()

func buy_nearby():
	var slot=Shop.nearest_slot(self)
	if slot<0:return
	var id=room.stock[slot]
	if id==Shop.SOLD:return
	var price=shop_price(slot)
	if id==Shop.MEDKIT and hp>=max_hp:
		toast("生命值已满")
	elif coins<price:
		toast("金币不足    还差 %d 枚"%(price-coins))
	elif id in inventory:
		toast("本局已持有该收藏品")
	else:
		coins-=price
		room.stock[slot]=Shop.SOLD
		if id==Shop.MEDKIT:
			var restored=mini(2,max_hp-hp)
			regen(restored)
			sound("heal")
			toast("急救包    恢复 %d 点生命"%restored)
		else:
			give(id)

func confirm_option():
	if state=="reward":
		give(options[choice])
		options.clear()
		state="play"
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
					give(roll_tier_items([30,36,22,9,3],1)[0])
				3:
					if coins<8:
						toast("金币不足")
						return
					coins-=8
					give(roll_tier_items([38,35,18,7,2],1)[0])
				4: give(roll_tier_items([44,33,15,6,2],1)[0])
				5: coins+=12
			sound("coin")
		room.used=true
		state="play"

func _input(event):
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	game_key(event.keycode)

const PAUSE_ROWS=7

func pause_item_counts() -> Dictionary:
	var counts={}
	for id in inventory:counts[id]=counts.get(id,0)+1
	return counts

func pause_scroll_limit(kinds:int) -> int:
	return maxi(0,ceili(kinds/2.0)-PAUSE_ROWS)

func flip_pause_page():
	if state!="pause":return
	touch.reset()
	pause_skills=not pause_skills
	sound("step")

func game_key(key):
	if key==KEY_M:
		if silent_web:return
		muted=not muted
		apply_output()
		return
	if key==KEY_F11:
		get_window().mode = Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	var change = int(key in [KEY_D,KEY_RIGHT])-int(key in [KEY_A,KEY_LEFT])
	var confirm = key in [KEY_ENTER,KEY_SPACE,KEY_J,KEY_E]
	match state:
		"play":
			if action_locked() and key not in [KEY_ESCAPE,KEY_TAB,KEY_U,KEY_I,KEY_O]:return
			match key:
				KEY_ESCAPE,KEY_TAB: state="pause"
				KEY_E:
					if training.active:start_run(selected,false,true)
					else:interact()
				KEY_SHIFT: start_dash()
				KEY_J:
					if attack_time<=0: attack()
				KEY_U: cast(0)
				KEY_I: cast(1)
				KEY_O: cast(2)
		"pause":
			if key in [KEY_ESCAPE,KEY_TAB,KEY_ENTER]: state="play"
			if change:flip_pause_page()
			if not pause_skills:
				if key in [KEY_S,KEY_DOWN]: pause_scroll=mini(pause_scroll+1,pause_scroll_limit(pause_item_counts().size()))
				if key in [KEY_W,KEY_UP]: pause_scroll=maxi(0,pause_scroll-1)
			if key==KEY_R:
				if training.active:
					training.active=false
					state="select"
				else:state="abandon"
			if key==KEY_Q and (training.active or cc.active or not checkpoint.data.is_empty()):
				training.active=false
				if cc.active:cc.finish(false)
				state="title"
		"abandon":
			if key==KEY_ENTER:
				if cc.active:
					cc.finish(false)
					state="cc_tree"
					sync_music()
					return
				checkpoint.clear()
				state="select"
			elif key==KEY_ESCAPE: state="pause"
		"reward","event":
			if change:
				choice=posmod(choice+change,3)
				sound("step")
			if confirm: confirm_option()
			elif key==KEY_ESCAPE and state!="reward": state="play"

func movement_input() -> Vector2:
	var move=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	move+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	return (move+touch.move).limit_length()

func cross_door(i:int):
	var neighbor=cell+Plan.DIRS[i]
	if state!="play" or not room.cleared or door_delay>0 or action_locked() or neighbor not in plan:return
	enter_room(neighbor,DOORS[(i+2)%4]+Vector2(Plan.DIRS[i])*73)
	sound("step")

func dash_clearance(direction:Vector2) -> float:
	# Distance to the first wall or entry point on a crate's expanded circle.
	# Sweep the entire path so even a single long tick cannot skip a corner.
	var distance=D.BODY
	var bounds=FIELD.grow(-PLAYER_RADIUS)
	for axis in 2:
		if is_zero_approx(direction[axis]):continue
		var wall=bounds.end[axis] if direction[axis]>0 else bounds.position[axis]
		distance=minf(distance,(wall-player[axis])/direction[axis])
	for box in crates:
		var relative=box-player
		var along=relative.dot(direction)
		if along<=0:continue
		var across=relative.cross(direction)
		var chord_sq=CRATE_CLEARANCE*CRATE_CLEARANCE-across*across
		if chord_sq>0:distance=minf(distance,along-sqrt(chord_sq))
	return maxf(0.0,distance)

func start_dash():
	if state!="play" or hp<=0 or action_locked() or dash_cd>0 or dash_time>0:return
	var input=movement_input()
	if not input.is_zero_approx():last_move=input.normalized()
	dash_dir=Vector2(facing,0) if last_move.is_zero_approx() else last_move
	dash_start=player
	dash_limit=dash_clearance(dash_dir)
	dash_time=DASH_DURATION
	dash_cd=DASH_COOLDOWN/dash_scale()
	if selected==D.FLAMETAIL:sui.discount(self)
	add_effect("dash_dust",player+Vector2.DOWN*18,Color.WHITE,1.0,0.24,"",dash_dir.angle())
	add_effect("dash_wind",player,Color.WHITE,1.0,DASH_DURATION+0.065,"",dash_dir.angle())
	sound("step",-14)

func player_tick(dt):
	if freeze_left>0 or boss_intro>0:return
	if player_stun>0:
		player=clamp_pos(player+knockback*dt,17)
		knockback=knockback.move_toward(Vector2.ZERO,4100*dt)
		player_stun=maxf(0,player_stun-dt)
		motion.travel(0)
		return
	var move=movement_input()
	var before = player
	if dash_time>0:
		move=dash_dir
		var fraction=smoothstep(0.0,DASH_DURATION,DASH_DURATION-dash_time+dt)
		player=clamp_pos(dash_start+move*minf(dash_limit,D.BODY*fraction),PLAYER_RADIUS)
	elif move.length_squared()>0.01:
		last_move=move.normalized()
		player = clamp_pos(player+move*speed()*dt,PLAYER_RADIUS)
		for box in crates:
			if player.distance_to(box)<CRATE_CLEARANCE:
				player = box+box.direction_to(player)*CRATE_CLEARANCE
	if enemies.is_empty() and not move.is_zero_approx():
		aim=move
		if move.x!=0:facing=signi(int(sign(move.x)))
	if room.cleared and door_delay<=0:
		for i in 4:
			var neighbor = cell+Plan.DIRS[i]
			if neighbor in plan and player.distance_to(DOORS[i])<50 and move.dot(Vector2(Plan.DIRS[i]))>0.5:
				cross_door(i)
				return
	target()
	motion.travel(before.distance_to(player), (player.x-before.x)*facing<0)
	if holding_attack() and attack_time<=0:
		attack()

func holding_attack():
	return Input.is_key_pressed(KEY_J) or touch.pressed(0)

# One operator tick. In co-op the shared room advances once after the last operator.
func advance_operator(dt):
	if boss_intro>0:
		boss_intro=maxf(0.0,boss_intro-dt)
		if boss_intro<0.00001:boss_intro=0.0
		return
	run_time+=dt
	dash_cd=maxf(0.0,dash_cd-dt)
	if dash_cd<0.00001:dash_cd=0.0
	motion.tick(dt)
	amiya_cast=maxf(0,amiya_cast-dt)
	wall_shake=maxf(0,wall_shake-dt)
	# Retain the fractional frame of an uninterrupted spinning attack.
	# A fresh press after stopping never earns a stored hit.
	var saw_overrun=0.0
	if selected==D.HOSHIGUMA and buffs[2]>dt and attack_time>0:
		saw_overrun=maxf(0.0,dt-attack_time)
	attack_time-=dt
	if attack_time<0.00001:attack_time=0.0
	hurt_time=maxf(0.0,hurt_time-dt)
	slow_time-=dt
	flash-=dt
	door_delay-=dt
	for effect in fx.duplicate():
		effect.time -= dt
		if effect.kind=="storm":
			var age=effect.life-effect.time+0.00001
			if age>=texas.STORM_DELAY and age-dt<texas.STORM_DELAY:
				texas.storm_return(self,effect)
		if effect.time<=0.00001: fx.erase(effect)
	tick_status(dt)
	if hp>0:
		player_tick(dt)
		if saw_overrun>0 and attack_time>0:attack_time=maxf(0.0,attack_time-saw_overrun)
		if boss_intro>0:return
		special_tick(dt)
		return true
	return false

# Protect the final fraction of a dash, including the landing point.
func finish_step(dt):
	dash_time=maxf(0.0,dash_time-dt)
	if dash_time<0.00001:dash_time=0.0

func _physics_process(dt):
	if state!="play":return
	var player_from=player
	var opening=boss_intro>0
	if advance_operator(dt):
		foes_tick(dt)
		hazards_tick(dt,player_from)
		finish_step(dt)
	elif opening or boss_intro>0:return
	if training.active:
		if hp<=0:start_run(selected,false,true)
		return
	enemies=enemies.filter(func(e):return e.hp>0)
	if hp<=0:
		if cc.active:
			cc.finish(false)
			state="cc_result"
		else:
			checkpoint.clear()
			state="lost"
		sync_music()
		sound("over")
	elif not room.cleared and enemies.is_empty():
		finish_room()

func _process(dt):
	if state in ["title","settings","select","profile","play","deck"]:
		clock+=dt
	elif state=="pause" and smooth_camera:
		pause_time+=dt
	message_time-=dt
	queue_redraw()
