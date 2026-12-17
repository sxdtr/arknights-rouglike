extends "res://tests/progression.gd"

# Use the same 60 Hz pilot and seed for each preset. No relics or forced kills.
const PRESETS={
	0:[],
	60:[0,5,8,11,13,19],
	100:[6,7,9,15,16],
	200:[4,5,6,7,13,14,15,16,17,18,10],
	300:[0,1,2,3,4,5,6,7,8,9,10,11,13,14,15,16,18,21]
}
func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.checkpoint.path=""
	g.cc.read("")
	g.muted=true
	g.smooth_camera=false
	for points in PRESETS:
		var wins=0
		g.cc.selected.clear()
		for i in PRESETS[points]:g.cc.toggle(i)
		for id in g.D.HEROES.size():
			g.clock=0.0
			g.rng.seed=TRIALS[0]
			g.start_run(id,true)
			duel()
			if g.state!="cc_result" or g.cc.active or g.cc.final_score!=points:
				printerr("FAIL contract resolution ",g.hero[4]," at ",points)
				failures+=1
			if g.cc.won:wins+=1
			print("%s | %d pts | %.1f s | %s | HP %d"%[g.hero[4],points,g.run_time,"win" if g.cc.won else "loss",g.hp])
		if points==0 and (wins==0 or not g.cc.medals.has(0)):failures+=1
		print("Score ",points," clears: ",wins," / ",g.D.HEROES.size(),"  Failures: ",failures)
	quit(int(failures>0))
