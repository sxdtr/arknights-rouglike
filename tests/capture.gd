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
	await snap("select")
	g.start_run(0)
	g.message_time=0
	g.hurt_time=0
	for i in 28: g._physics_process(0.016)
	g.attack()
	await snap("play")
	g.state="pause"
	await snap("pause")
	g.start_run(2)
	g.depth=15
	g.next_floor()
	for p in g.plan:
		if g.plan[p].exit: g.enter_room(p,Vector2(360,372))
	g.hurt_time=0
	g.cast(1)
	for e in g.enemies: g.boss_attack(e)
	for i in 25: g._physics_process(0.016)
	await snap("boss")
	g.state="reward"
	g.options=[8,11,13]
	await snap("reward")
	g.music.stop()
	await create_timer(0.25).timeout
	quit()
