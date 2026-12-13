extends "res://scripts/state.gd"

func spawn(pos,kind,boss=-1):
	var elite = room.kind == "elite"
	var life = [26,36,33,68,24,42][kind]*(1.0+depth*0.10+depth*depth*0.003)
	var radius = 19
	if elite:
		life *= 1.55
		radius = 23
	if boss >= 0:
		life = [1040,1790,2920,4580,6900,9650][zone]*(0.62 if zone == 2 else 1.0)
		radius = 36
	enemies.append({"p":pos,"kind":kind,"boss":boss,"hp":life,"max":life,"r":radius,
		"cd":rng.randf_range(0.75,1.55),"flash":0.0,"push":Vector2.ZERO,
		"step":0,"face":-1,"walk":false,"phase":rng.randf()*6.28})

func nearest(pos):
	var closest = null
	var dist = INF
	for e in enemies:
		var d = pos.distance_squared_to(e.p)
		if d < dist and e.hp>0:
			dist = d
			closest = e
	return closest

func strike(e,amount,knock=0.0):
	if e.hp <= 0:
		return
	e.hp -= amount
	e.flash = 0.115
	if knock > 0:
		e.push = player.direction_to(e.p)*knock*(0.2 if e.boss>=0 else 1.0)
	add_effect("num",e.p+Vector2(rng.randf_range(-14,14),-35),WHITE,16,0.48,str(roundi(amount)))
	if e.hp <= 0:
		kills += 1
		add_effect("burst",e.p,RED,55,0.38)
		sound("hit",-16)

func hurt(raw,ice=false):
	if hurt_time>0 or hp<=0:
		return
	var loss = maxf(1,roundf(raw*(1+0.034*depth)*100.0/(100+stats[5])))
	hp = maxf(0,hp-loss)
	hurt_time = 0.8
	flash = 0.2
	if ice:
		slow_time = 1.5
	sound("hurt")
	add_effect("num",player-Vector2(0,52),RED,22,0.72,"-%d"%int(loss))

func projectile(origin,dir,velocity,power,ally,color,radius=6,pierce=false):
	bullets.append({"p":origin,"v":dir*velocity,"power":power,"ally":ally,
		"color":color,"r":radius,"pierce":pierce,"hits":[],"life":6.0})

func target():
	var e = nearest(player)
	if e != null:
		aim = player.direction_to(e.p)
		if aim.is_zero_approx():
			aim = Vector2.RIGHT*facing
		if abs(aim.x)>0.025:
			facing = 1 if aim.x>0 else -1

func attack():
	target()
	attack_time = hero[8]/(1+stats[1])
	var power = hero[7]*(1+stats[0])
	if selected == 1:
		sound("slash",-14)
		add_effect("arc",player,tint,122,0.20,"",aim.angle())
		for e in enemies:
			if player.distance_to(e.p)<114+e.r and player.direction_to(e.p).dot(aim)>-0.22:
				strike(e,power,210)
		for c in crates.duplicate():
			if player.distance_to(c)<128:
				break_box(c)
	else:
		projectile(player,aim,700,power,true,tint,8)
		sound("shot",-16)

func area(pos,radius,power,knock=0):
	for e in enemies:
		if pos.distance_to(e.p)<radius+e.r:
			strike(e,power,knock)
	for c in crates.duplicate():
		if pos.distance_to(c)<radius+18:
			break_box(c)
	add_effect("ring",pos,tint,radius,0.36)
	add_effect("burst",pos,tint,radius*0.78,0.36)

func skill_power():
	return hero[7]*(1.0+stats[0]+stats[6])

func cast(idx):
	if skill_cd[idx] > 0 or hp<=0:
		return
	if enemies.is_empty() and not (selected==2 and idx==0):
		toast("当前没有目标")
		return
	if selected==2 and idx==0 and hp>=max_hp:
		toast("生命值已满")
		return
	target()
	skill_cd[idx] = hero[9][idx][1]/(1.0+stats[4])
	var power = skill_power()
	sound("cast")
	add_effect("num",player-Vector2(0,55),tint,20,0.8,hero[9][idx][0])
	if idx == 2:
		ult_count = [16,12,5][selected]
		ult_wait = 0.0
		add_effect("ring",player,tint,215,0.48)
		return
	match selected*2+idx:
		0:
			for i in range(-3,4):
				projectile(player,aim.rotated(i*0.15),650,power*1.45,true,tint,10,true)
		1:
			area(player,188,power*3,680)
			for i in 20:
				projectile(player,aim.rotated(i*PI/10),460,power*1.6,true,tint,8,true)
		2:
			area(player,182,power*2.65,510)
			add_effect("arc",player,WHITE,182,0.26,"",aim.angle())
		3:
			for i in range(-1,2):
				projectile(player,aim.rotated(i*0.22),730,power*1.45,true,tint,22,true)
		4:
			regen(max_hp*0.25)
			sound("heal")
			add_effect("ring",player,MINT,100,0.4)
		5:
			bird_time = 10.0
			bird_cd = 0.0

func special_tick(dt):
	ult_wait -= dt
	if ult_count>0 and ult_wait<=0:
		ult_count -= 1
		ult_wait = [0.16,0.13,0.45][selected]
		var e = nearest(player)
		if e != null:
			match selected:
				0:
					var mark = enemies[rng.randi_range(0,enemies.size()-1)].p
					area(mark,84,skill_power()*1.12)
					add_effect("beam",mark,tint,17,0.26)
				1:
					strike(e,skill_power()*0.88)
					add_effect("cut",e.p,tint,99,0.19,"",rng.randf_range(-PI,PI))
				2:
					for other in enemies:
						add_effect("beam",other.p,tint,30,0.33)
						add_effect("ring",other.p,tint,74,0.38)
						strike(other,skill_power()*4.25)
			sound("slash" if selected==1 else "boom",-17)
	if bird_time > 0:
		bird_time -= dt
		bird_cd -= dt
		var e = nearest(bird_pos())
		if bird_cd<=0 and e!=null:
			bird_cd=0.32
			projectile(bird_pos(),bird_pos().direction_to(e.p),730,skill_power()*1.30,true,MINT,7)

func mark_ground(pos,radius,delay,damage,ice=false):
	warnings.append({"p":pos,"r":radius,"time":delay,"life":delay,"power":damage,"ice":ice})

func fan(e,count,spread,velocity,power,color=RED):
	var angle = e.p.angle_to_point(player)
	for j in count:
		var offset = (j-(count-1)/2.0)*spread
		projectile(e.p,Vector2.from_angle(angle+offset),velocity,power,false,color,7)

func boss_attack(e):
	var hard = e.hp < e.max*0.5
	var n = e.step
	e.cd = (1.42 if hard else 1.96)
	e.step += 1
	var extra = 2 if hard else 0
	var dir = e.p.direction_to(player)
	match e.boss:
		0:
			for i in 3+extra:
				mark_ground(clamp_pos(player+dir.orthogonal()*(i-1-extra/2.0)*97,12),75,0.98+i*0.06,14)
			if n%2==1:
				fan(e,5,0.29,198,10)
		1:
			fan(e,12+extra,TAU/(12+extra),170,11,GOLD)
			if n%2==0:
				mark_ground(player,104,1.1,14)
		2:
			fan(e,3+extra,0.175,320,10,Color("f9a9ff"))
		3:
			mark_ground(player,95,1.08,13)
			if enemies.size()==1 or n%2==1:
				fan(e,8,PI/4,156,9)
		4:
			fan(e,7+extra,0.26,198,11,Color("a6e6ff"))
			for i in 3:
				mark_ground(clamp_pos(player+Vector2(0,(i-1)*124),16),85,1.24,11,true)
		5:
			mark_ground(e.p,168,1.15,17)
			for i in 6:
				mark_ground(e.p+dir*105*(i+1),66,0.83+0.09*i,15)
			if hard:
				fan(e,5,0.46,210,13)
		6:
			fan(e,14+extra,TAU/(14+extra),175+(n%2)*48,11)
			for i in 4+extra:
				mark_ground(player if i==0 else Vector2(rng.randf_range(128,1152),rng.randf_range(170,574)),90,1.18+i*0.08,15)
	sound("bolt",-13)

func foe_attack(e):
	e.cd = rng.randf_range(1.9,2.7)*(0.83 if room.kind=="elite" else 1.0)
	match e.kind:
		0: e.push = e.p.direction_to(player)*335
		1: fan(e,1,0,226,8)
		2: fan(e,3,0.29,164,7,Color("e7a4ff"))
		3: mark_ground(e.p,105,0.9,12)
		4: mark_ground(player,66,1.04,9)
		5:
			for ally in enemies:
				if ally != e and ally.hp>0:
					ally.hp = minf(ally.max,ally.hp+ally.max*0.06)
					add_effect("ring",ally.p,MINT,38,0.32)
			fan(e,1,0,188,7)
	sound("bolt",-21)

func foes_tick(dt):
	for e in enemies:
		if e.hp <= 0:
			continue
		var dist = e.p.distance_to(player)
		var dir = e.p.direction_to(player)
		e.face = 1 if dir.x>0 else -1
		e.cd -= dt
		e.flash -= dt
		var boss = e.boss>=0
		var velocity = [107,65,59,58,76,63][e.kind]+depth*0.88
		var desired = [0,265,300,0,275,315][e.kind]
		if boss:
			velocity = 74+zone*5
			desired = 30 if e.boss==5 else 231
		var move = dir if dist>desired else dir.orthogonal()*0.47*sin(clock+e.phase)
		if dist<desired*0.65:
			move -= dir*0.62
		for other in enemies:
			if other != e and e.p.distance_to(other.p)<e.r+other.r+9:
				move += other.p.direction_to(e.p)*1.28
		if e.cd<=0:
			if boss:
				boss_attack(e)
			elif e.kind not in [0,3] or dist<150:
				foe_attack(e)
		e.walk = move.length()>0.3
		e.p = clamp_pos(e.p+(move.limit_length()*velocity+e.push)*dt,e.r)
		e.push = e.push.lerp(Vector2.ZERO,minf(1,dt*6))
		for c in crates.duplicate():
			if e.p.distance_to(c)<e.r+23:
				break_box(c)
		if dist<e.r+17:
			hurt(12 if boss else 8)

func break_box(pos):
	crates.erase(pos)
	add_effect("burst",pos,GOLD,38,0.25)

func hazards_tick(dt):
	for w in warnings.duplicate():
		w.time -= dt
		if w.time<=0:
			if w.p.distance_to(player)<w.r+9:
				hurt(w.power,w.ice)
			add_effect("ring",w.p,Color.SKY_BLUE if w.ice else RED,w.r,0.31)
			add_effect("beam",w.p,Color.SKY_BLUE if w.ice else RED,38,0.3)
			sound("boom",-15)
			warnings.erase(w)
	for b in bullets.duplicate():
		b.p += b.v*dt
		b.life -= dt
		if b.life<=0 or not FIELD.grow(12).has_point(b.p):
			bullets.erase(b)
			continue
		for c in crates.duplicate():
			if c.distance_to(b.p)<24+b.r:
				break_box(c)
				if not b.pierce:
					b.life=0
				break
		if b.life<=0:
			continue
		if b.ally:
			for e in enemies:
				if e.hp>0 and e not in b.hits and e.p.distance_to(b.p)<e.r+b.r:
					strike(e,b.power)
					add_effect("burst",b.p,b.color,24,0.21)
					b.hits.append(e)
					if not b.pierce:
						bullets.erase(b)
						break
		elif player.distance_to(b.p)<14+b.r:
			hurt(b.power)
			bullets.erase(b)
