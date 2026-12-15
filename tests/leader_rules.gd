extends SceneTree
var g
var checks=0
var failures=0

func _initialize():
	call_deferred("go")

func verify(ok,note):
	checks+=1
	if not ok:
		printerr("FAIL ",note)
		failures+=1

func fight(zone):
	g.start_run(0)
	g.depth=(zone+1)*g.D.FLOORS_PER_THEME
	g.next_floor()
	for p in g.plan:
		if g.plan[p].exit:g.enter_room(p,Vector2(395,375))
	g._physics_process(g.BOSS_INTRO_TIME)
	g.hurt_time=0
	return g.enemies.front()

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=144
	g.set_physics_process(false)
	var e=fight(0)
	g.boss_attack(e)
	verify(e.pose>0 and g.warnings.size()==1,"throw animation")
	var w=g.warnings.front()
	g.player.x+=85
	g.hazards_tick(1.0)
	verify(w.p==g.player and w.time>1,"reticle tracks")
	g.hazards_tick(1.3)
	g.player.x+=115
	g.hazards_tick(0.1)
	verify(w.p!=g.player,"locked before blast")
	g.warnings.clear()
	g.strike(e,e.max*0.55,g.Damage.TRUE)
	g.boss_attack(e)
	verify(e.second and g.warnings.size()==3,"triple C4")
	e=fight(1)
	g.boss_attack(e)
	g.bullets.clear()
	g.hazards_tick(1)
	verify(g.armor_wait==5,"armor disruption")
	e=fight(2)
	e.hp-=150
	var hurt=e.hp
	g.boss_attack(g.enemies[1])
	verify(e.hp>hurt and e.hp<=e.max,"medic heals partner")
	e.step=3
	g.boss_attack(e)
	g.bullets.clear()
	g.hazards_tick(0.84)
	verify(g.bullets.size()==1 and g.bullets[0].power==20,"charged shot")
	e=fight(3)
	g.boss_attack(e)
	g.bullets.clear()
	g.hazards_tick(1.35)
	verify(g.fx.any(func(f):return f.kind=="frost"),"icy ground")
	g.slow_time=0
	g.hazards_tick(0.01)
	verify(g.slow_time>0,"lingering chill")
	e=fight(4)
	var defense=e.defense
	g.strike(e,e.max*0.51,g.Damage.TRUE)
	verify(is_equal_approx(e.defense,defense*0.42) and is_equal_approx(e.resistance,1.135),"phase two retains scaled defenses")
	verify(e.max==15520 and is_equal_approx(e.hp,e.max*0.49),"stance transition preserves scaled health")
	g.boss_attack(e)
	verify(e.defense<defense and g.warnings.back().type=="投枪","destruction stance")
	e=fight(5)
	g.strike(e,e.max*0.51,g.Damage.TRUE)
	g.boss_attack(e)
	verify(g.bullets.size()>40 and g.warnings.front().type=="灼息","fire barrage")
	g.bullets.clear()
	g.hazards_tick(1.2)
	verify(g.warnings.size()==4,"burn spreads in cross")
	print("Leader checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
