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

func patriot_patterns():
	for hard in [false,true]:
		var e=fight(4)
		e.second=hard
		e.step=2 if hard else 1
		e.p=g.CENTER
		g.boss_attack(e)
		verify(g.warnings.size()==1 and g.warnings[0].type=="盾阵" and g.bullets.is_empty(),"Patriot warns before a salvo")
		var source=e.p
		var count=22 if hard else 18
		var waves=3 if hard else 2
		var first_angle=g.warnings.front().angle
		var turn=g.warnings.front().turn
		for beat in waves:
			var w=g.warnings.front()
			var dir=Vector2.from_angle(w.angle)
			verify(is_equal_approx(w.angle,first_angle+turn*beat),"fixed gap progression")
			g.foes_tick(0.01)
			verify(e.p==source,"hold position during warning")
			g.hazards_tick(w.time-0.02)
			verify(g.bullets.is_empty(),"salvo does not fire early")
			g.hazards_tick(0.02)
			verify(g.bullets.size()==count and g.bullets.all(func(b):return b.style=="cinder" and not b.ally and b.p==source),"each beat releases the correct number")
			verify(g.bullets.all(func(b):return absf(b.v.normalized().dot(dir))<=0.91),"two open routes matching the marker")
			g.bullets.clear()
		verify(g.warnings.is_empty(),"no stale follow-up after the last beat")
		e=fight(4)
		e.step=6 if hard else 3
		e.second=hard
		g.player=g.CENTER
		g.boss_attack(e)
		verify(g.warnings.size()==5 and g.bullets.is_empty(),"centre and four delayed points")
		var q=g.warnings[1].p
		verify(is_equal_approx(q.distance_to(g.CENTER),150) and (absf(q.y-g.CENTER.y)>90 if hard else q.y==g.CENTER.y),"phase two rotates the cross")
		g.hazards_tick(0.96)
		var before=g.armor
		g.dash_time=0.08
		g.hazards_tick(0.02)
		verify(g.armor==before and g.hurt_time==0 and g.bullets.size()==12 and g.warnings.size()==4,"dash through first blast preserves radial shots")
		var first=g.bullets[0]
		var p=first.p
		g.hazards_tick(0.02)
		verify(g.bullets.size()==12 and first.p.is_equal_approx(p+first.v*0.02) and first.life==6.0,"cinders pass through dash unchanged")
		g.bullets.clear()
		g.dash_time=0
		g.player=q
		g.hazards_tick(0.56)
		verify(g.armor==before-3 and g.bullets.size()==(28 if hard else 20) and g.warnings.is_empty(),"outer blast hits at the marked location")
		verify(g.bullets.all(func(b):return b.v.dot(b.p-g.CENTER)>0),"outer fragments travel away from the centre")
		g.bullets.clear()
		g.player=g.FIELD.position+Vector2(20,20)
		e.step=6 if hard else 3
		g.boss_attack(e)
		verify(g.warnings.size()<5 and g.warnings.all(func(w):return w.center or w.p.distance_to(g.player)>149),"edge points are omitted rather than stacked")
		g.finish_room()
		g.hazards_tick(2)
		verify(g.warnings.is_empty() and g.bullets.is_empty(),"room clear cancels pending patterns")
	evaluate_cycle()
	for hard in [false,true]:
		normal_walk(hard,true)
		normal_walk(hard,false)

# Four scripted exits using only ordinary movement. Keep the next attack
# outside the observation window. The boss can still approach and collide.
func normal_walk(hard,ring):
	var e=fight(4)
	g.player=Vector2(380 if ring else 535,372)
	e.p=Vector2(755 if ring else 975,372)
	if hard:g.strike(e,e.max*0.54,g.Damage.TRUE)
	e.step=(2 if ring else 6) if hard else (1 if ring else 3)
	g.boss_attack(e)
	e.cd=9.0
	var safe=true
	var peak=0
	var out=Vector2.UP if hard else Vector2(-1,-1).normalized()
	for frame in 270:
		var motion=Vector2.ZERO
		if ring:
			if frame>=22 and frame<48:motion=Vector2.UP
			if hard and frame>=116 and frame<140:motion=Vector2.DOWN
		else:
			if frame>=14 and frame<46:motion=out
			if frame>=104 and frame<136:motion=-out
			if hard and frame>=176 and frame<230:motion=Vector2.LEFT
		g.touch.move=motion
		g._physics_process(1.0/60.0)
		if g.hp!=g.max_hp or g.armor!=g.max_armor or g.hurt_time>0:safe=false
		peak=maxi(peak,g.bullets.size())
	g.touch.move=Vector2.ZERO
	var total=(66 if hard else 36) if ring else (40 if hard else 32)
	verify(peak==total and g.warnings.is_empty(),"all shots released during walk "+str([hard,ring]))
	verify(safe and g.dash_cd==0,"walkable throughout "+str([hard,ring]))

func evaluate_cycle():
	for phase in [false,true]:
		var e=fight(4)
		if phase:g.strike(e,e.max*0.54,g.Damage.TRUE)
		# Observe a complete rotation from the AI itself. Keep the observer
		# alive without advancing the enemy's cooldown or clearing its shots.
		g.hurt_time=32.0
		var order=[]
		var last_shot=0
		var has_shards=false
		for frame in 1800:
			var step=e.step
			g.clock+=1.0/60
			g._physics_process(1.0/60)
			if not has_shards:
				has_shards=g.bullets.any(func(b):return b.style=="cinder")
			if e.step!=step:
				order.append(g.warnings.back().type if not g.warnings.is_empty() else "missing")
				last_shot=frame
			if order.size()==8:break
		verify(e.second==phase and order.size()==8 and last_shot>600,"complete timed attack cycle within 30 s")
		verify(has_shards,"AI-driven salvos reach the bullet list")
		if phase:
			verify(order==["投枪","直投","盾阵","直投","投枪","直投","裂地","直投"],"second phase keeps alternating straight throws")
		else:
			verify(order==["震地","盾阵","震地","裂地","震地","盾阵","震地","裂地"],"first phase has three distinct attacks")

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.rng.seed=144
	g.set_physics_process(false)
	g.checkpoint.path=""
	patriot_patterns()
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
