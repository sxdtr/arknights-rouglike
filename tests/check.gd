extends SceneTree
const Plan=preload("res://scripts/floor_plan.gd")
var g
var failures=0

func _initialize():
	call_deferred("go")

func check(ok,what):
	if not ok:
		failures+=1
		if failures<20: printerr("FAIL ",what)

func go():
	var rng=RandomNumberGenerator.new()
	rng.seed=197
	var events=0
	var elites=0
	var combat=0
	for i in 3000:
		var depth=i%18+1
		var floor_map=Plan.generate(rng,depth)
		var kinds=floor_map.values().map(func(r):return r.kind)
		var reached=[Vector2i.ZERO]
		var front=0
		while front<reached.size():
			for d in Plan.DIRS:
				var nb=reached[front]+d
				if nb in floor_map and nb not in reached: reached.append(nb)
			front+=1
		check(reached.size()==floor_map.size(),"route")
		check(kinds.size()>=7 and kinds.size()<=10,"size")
		check(kinds.count("treasure")==1 and kinds.count("shop")==1,"special rooms")
		check(kinds.count("event")<=2,"events")
		check(kinds.count("boss")==int(depth%3==0) and kinds.count("exit")==int(depth%3!=0),"boss")
		check(floor_map.values().filter(func(r):return r.exit).size()==1,"exit count")
		events+=kinds.count("event")
		elites+=kinds.count("elite")
		combat+=kinds.count("elite")+kinds.count("fight")-1
	print("3000 floors. Event rooms: ",events," elite fraction: ",float(elites)/combat)
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=8211
	var ids=["lappland","vulpisfoglia","penance","vigil","bellone","suzuran","angelina","saga","haruka","mizuki","talulah","toska","hellagur","dominion","viy","zima","rosa","lodestar","irene","lumen","thorns","mlynar","nearl","blemishine","flametail","fartooth"]
	check(g.D.HEROES.size()==41 and g.INFO.size()==41 and g.Halls.ROOMS.kazimierz.operators.keys()==range(36,41) and g.Halls.ROOMS.iberia.operators.keys()==range(32,36) and g.Halls.ROOMS.ursus_students.operators.keys()==range(30,32) and g.Halls.ROOMS.ursus.operators.keys()==range(25,30) and g.Halls.ROOMS.higashi.operators.keys()==range(22,25) and g.Halls.ROOMS.siracusa.operators.keys()==range(15,22),"complete resident roster")
	for i in ids.size():
		var h=g.D.HEROES[15+i]
		check(h[4]==ids[i] and h[9].size()==3,"stable saved ID "+ids[i])
		for action in h[9]:
			check(action[1]>0 and not action[2].is_empty(),"cooldown and description "+action[0])
			for c in action[0]+action[2].replace("\n",""):
				check(preload("res://art/fonts/NotoSansSC-UI.ttf").has_char(c.unicode_at(0)),"skill glyph "+c)
	for hero in g.D.HEROES.size():
		g.options=[11,19,23]
		g.start_run(hero)
		check(g.options.is_empty(),"no previous boss rewards carried into the next run")
		g.hp-=1
		if hero==g.D.SHU:g.hp=floori(g.max_hp*0.5)
		if hero in [g.D.TALULAH,g.D.CHEN,g.D.CHONGYUE,g.D.BELLONE,g.D.VULPISFOGLIA,g.D.PENANCE]:
			g.enemies[0].p=g.player+Vector2.RIGHT*125
			g.enemies[0].hp=5000
		g.attack()
		# Swire starts with 3 tokens. Activate her third skill to afford both purchases.
		for i in ([2,0,1] if hero==g.D.SWIRE else [0,1,2]):
			# Exercise all three buttons independently, including exclusive stances.
			if g.Sui.KAZIMIERZ.has(hero) and i>0:g.start_run(hero)
			g.cast(i)
			if hero==g.D.NEARL and i==0:
				check(g.sui.progress==1 and g.sui.reason(g,0)!="","permanent long blade")
			else:check(g.skill_cd[i]>0,"cooldown "+str([hero,i]))
		if hero==2:check(not g.mon.is_empty() and g.hp==g.max_hp and g.shield,"summon/heal")
		for i in 220: g._physics_process(1.0/60)
		if hero==1:check(0<g.skill_cd[0] and g.skill_cd[0]<g.skill_cd[1] and g.skill_cd[1]<g.skill_cd[2],"independent cooldowns")
		g.hurt_time=0
		g.hp=1
		g.armor=0
		g.shield=false
		# Resolve a lethal hit after any innate shields and temporary blocks expire.
		g.hoshi.guards=0
		g.lin.wall_wait=1.0
		if hero==g.D.NIAN:g.sui.progress=0
		if hero==g.D.HARUKA:g.sui.bubbles=0
		if hero in [g.D.ZIMA,g.D.THORNS]:g.buffs.fill(0.0) # A rally can still absorb one whole pip.
		# Lethal true loss here bypasses probabilistic evasion and reactive seals.
		# Their individual contact and mitigation paths are covered by tests/ursus.gd.
		if g.Sui.URSUS.has(hero) or hero==g.D.LODESTAR or hero in [g.D.MLYNAR,g.D.NEARL,g.D.BLEMISHINE,g.D.FLAMETAIL]:g.take_points(1)
		else:g.hurt(9)
		g._physics_process(0.016)
		check(g.state=="lost","death "+g.hero[4])
		g.start_run(hero)
		check(g.hp==g.max_hp and g.depth==1 and g.inventory.is_empty(),"reset")
		for depth in range(1,19):
			check(g.depth==depth and g.zone==floori((depth-1)/3.0),"depth and theme")
			var dest
			for p in g.plan:
				if g.plan[p].exit:
					dest=p
					continue
				g.enter_room(p,g.CENTER)
				match g.room.kind:
					"shop":
						g.coins=100
						g.player=g.Shop.SLOTS[1]
						var bought_id=g.room.stock[1]
						var paid=g.shop_price(1)
						var bonus_coins=int(g.D.item_eff(bought_id).get("coins",0))
						g.interact()
						g.interact()
						var loss=roundi((100-paid)*float(g.D.item_eff(bought_id).get("coin_loss",0.0)))
						var expected=100-paid-loss+bonus_coins
						check(g.coins==expected and g.room.stock[1]==-2 and g.state=="play","shop")
					"event":
						g.interact()
						if g.room.event==1 and g.hp<=1:
							g.confirm_option()
							check(g.state=="event" and g.hp==1,"survive sacrifice")
							g.choice=1
						g.confirm_option()
						check(g.state=="play" and g.room.used,"event")
					"treasure":
						var n=g.inventory.size()
						var coins=g.coins
						g.interact()
						if g.state=="reward":
							check(g.options.size()==3 and g.inventory.size()==n,"treasure choice before pickup")
							g.confirm_option()
						var after=g.coins
						g.interact()
						check(g.room.used and g.coins==after and (g.inventory.size()==n+1 or (g.inventory.size()==n and after-coins in range(8,16))),"single chest reward")
					_:
						check(g.enemies.size()>=3,"combat")
						for e in g.enemies:
							g.foe_attack(e)
							g.strike(e,9999)
						g._physics_process(0.016)
						check(g.room.cleared and g.bullets.is_empty(),"immediate clear")
						if g.room.kind=="elite":
							check(g.state=="reward" and g.options.size()==3,"elite choice")
							g.confirm_option()
						check(g.warnings.all(func(w):return w.get("type","")=="虫爆"),"only slug fuses remain")
			g.enter_room(dest,g.CENTER)
			if depth%3==0:
				g._physics_process(g.BOSS_INTRO_TIME)
				check(not g.can_interact(),"gate locked")
				check(g.enemies.size()==(2 if depth==9 else 1),"boss count")
				check(g.enemies.map(func(e):return e.boss)==[[0],[1],[2,3],[4],[5],[6]][g.zone],"boss order")
				check(g.music.current=="theme_%d_boss"%(g.zone+1),"boss track")
				for e in g.enemies:
					g.boss_attack(e)
					e.hp=e.max*0.4
					g.boss_attack(e)
				for i in 100: g._physics_process(0.016)
				for e in g.enemies:g.strike(e,99999)
				g._physics_process(0.016)
				check(g.state=="reward" and g.options.size()==3 and g.options.all(func(id):return g.D.item_tier(id)>=2),"rare offer")
				g.confirm_option()
				# The straight throw can push the test pilot away from the exit.
				for step in 125:
					if g.player_stun<=0:break
					g._physics_process(1.0/60)
				check(g.player_stun<=0,"recovered after boss")
				if not g.nearby():
					var move="ui_right" if g.player.x<g.CENTER.x else "ui_left"
					Input.action_press(move)
					for step in 90:
						if g.nearby():break
						g._physics_process(1.0/60)
					Input.action_release(move)
			else:
				check(g.enemies.is_empty(),"empty exit")
			# Simulated clears skip all traversal. Wait in the open exit room
			# until the same passive armor recovery an exploring player gets.
			for step in 900:
				if g.armor>=g.max_armor:break
				g._physics_process(1.0/60)
			check(g.can_interact() and g.nearby(),"gate open")
			g.interact()
		check(g.state=="win" and g.depth==18,"victory")
	print(g.D.HEROES.size()," campaigns with simulated clears and ",g.D.HEROES.size()*3," skills. Failures: ",failures)
	quit(int(failures>0))
