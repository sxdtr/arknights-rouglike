extends SceneTree
var g
func _initialize():
	call_deferred("go")
func snap(id):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	img.save_png(OS.get_environment("SHOTS")+"/"+id+".png")
func go():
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
	await snap("select")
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
	g.set_physics_process(false)
	g.start_run(0)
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
	g.sheath_hits=5
	g.cast(0)
	g.cast(1)
	for i in 5:g._physics_process(1.0/60)
	await snap("chen")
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
	g.options=[8,11,13]
	await snap("reward")
	g.start_run(2)
	for p in g.plan:
		if g.plan[p].kind=="shop":
			g.enter_room(p,g.CENTER)
			g.interact()
			await snap("shop")
			break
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
	g.sheath_hits=5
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
	g.music.stop()
	await create_timer(0.25).timeout
	quit()
