extends SceneTree

# Reproducible pacing comparisons, not a win-rate prediction. Run separately
# from the quick rules tests. Each subject receives the same map and foes.
const STEP=1.0/60.0
const WINDOW=48
var depths=[1,9,18]
var seeds=[1147,2073,3526,4998,6227,8054]
var g
var failures=0

func _initialize():
	call_deferred("run")

func prepare(id,depth,seed_value):
	g.touch.move=Vector2.ZERO
	g.rng.seed=seed_value
	g.clock=0.0
	g.start_run(id)
	if depth>1:
		g.depth=depth
		g.next_floor()
	g.crates.clear()
	g.hurt_time=0.0

func skills():
	if g.action_locked():return
	var target=g.nearest(g.player)
	if target==null:return
	var distance=g.player.distance_to(target.p)-target.r
	for i in [2,1,0]:
		if g.buffs[i]>0:continue
		if g.skill_cd[i]>0 and (g.sui==null or not g.sui.available(i)):continue
		if g.sui!=null and (g.sui.automatic(i) or g.sui.reason(g,i)!=""):continue
		if i==1 and g.selected==g.D.SHU and g.hp==g.max_hp:continue
		if i==1 and g.selected==g.D.NIAN and g.armor>1:continue
		if g.selected==g.D.SWIRE and g.swire.reason(g,i)!="":continue
		# Mutually exclusive modes must run their full duration. Wait to
		# spend close-range skills until an opponent can actually be hit.
		if g.selected in [g.D.EXUSIAI,g.D.LAPPLAND,g.D.PENANCE,g.D.ANGELINA] and i>0 and g.buffs[3-i]>0:continue
		if g.selected in [g.D.VULPISFOGLIA,g.D.BELLONE,g.D.PENANCE] and i==0 and distance>130:continue
		if g.selected in [g.D.VULPISFOGLIA,g.D.PENANCE] and i==1 and distance>150:continue
		if g.selected==g.D.IRENE and i!=0 and distance>(g.sui.VERDICT if i==2 else g.sui.GALE):continue
		# Do not enter a stance that requires incoming hits against inert dummies.
		if g.selected==g.D.THORNS and i==1 and (target.stun>100 or g.armor>1):continue
		if g.selected==g.D.ZIMA and i==2 and distance>115:continue
		if g.selected==g.D.FLAMETAIL and i==1 and distance>g.sui.BAND:continue
		if g.selected==g.D.BLEMISHINE and i==1 and distance>g.sui.REST:continue
		if g.selected==g.D.NEARL and i==2 and distance>g.sui.LAND+g.D.BODY:continue
		if g.selected==g.D.SAGA and i==1 and distance>g.sui.EXPEL:continue
		if g.selected==g.D.CHEN and i<2 and distance>(g.SHEATH_REACH if i==0 else g.BLADE_LENGTH):continue
		if g.selected==g.D.TEXAS and i>0 and distance>(g.texas.STORM_RADIUS if i==1 else g.texas.RAIN_RADIUS):continue
		if g.selected==g.D.YU and i==1 and distance>g.sui.FEAST:continue
		if g.selected==g.D.SHU and i==2 and distance>140:continue
		if g.selected==g.D.LING and i==1 and distance>g.D.BODY*9:continue
		g.cast(i)

func frame(n):
	g.clock+=STEP
	if n%6==0:skills()
	if g.attack_time<=0:g.attack()
	g._physics_process(STEP)

func dummy(id,depth,count):
	prepare(id,depth,2134)
	g.enemies.clear()
	# Place targets at the end of a thrust or under Penance's hammer.
	var distance=g.D.BODY if id in [g.D.SHU,g.D.YU,g.D.PENANCE] else 94.0
	for n in count:
		g.spawn(g.player+Vector2.RIGHT.rotated((n-(count-1)*0.5)*0.58)*distance,1)
		var e=g.enemies.back()
		e.max=1000000.0
		e.hp=e.max
		# Disable AI and displacement. Keep real armor, resistance and hit tests.
		e.stun=10000.0
	for n in WINDOW*60:
		# Refresh every step because some skills replace an existing stun.
		for e in g.enemies:e.stun=10000.0
		frame(n)
	var total=0.0
	for e in g.enemies:total+=e.max-e.hp
	if total<=0 or g.enemies.size()!=count:failures+=1
	return total/WINDOW

func arena(id,depth,seed_value,boss=false):
	prepare(id,depth,seed_value)
	if boss:
		for cell in g.plan:
			if g.plan[cell].kind=="boss":
				# The three runs begin at different distances from the leader.
				var spawn=Vector2(375,390)+[Vector2.ZERO,Vector2(60,-148),Vector2(-80,110)][seeds.find(seed_value)]
				g.enter_room(cell,spawn)
				break
		g.boss_intro=0.0
		g.hurt_time=0.0
	var ranged=id in [0,2,g.D.EXUSIAI,g.D.SWIRE,g.D.DUSK,g.D.LING,g.D.WANG,
		g.D.LAPPLAND,g.D.VIGIL,g.D.SUZURAN,g.D.ANGELINA,g.D.HARUKA,g.D.TOSKA,g.D.VIY,g.D.ROSA,g.D.LODESTAR,g.D.LUMEN,g.D.THORNS,g.D.FARTOOTH]
	var reach=236.0 if ranged else (121.0 if id==g.D.LIN else 88.0)
	if id in [g.D.SHU,g.D.YU]:reach=g.D.BODY-5.0
	if id==g.D.PENANCE:reach=g.D.BODY
	if id in [g.D.NIAN,g.D.HOSHIGUMA]:reach=72.0
	if id==g.D.SUZURAN:reach=183.0
	if id==g.D.BELLONE:reach=75.0
	if id==g.D.HARUKA:reach=198.0
	if id in [g.D.MIZUKI,g.D.DOMINION]:reach=106.0
	var n=0
	while not g.room.cleared and g.state=="play" and g.hp>0:
		var target=g.nearest(g.player)
		if target==null:break
		var offset=target.p-g.player
		var aim=offset.normalized()
		var drift=aim.orthogonal()*(1 if n%240<120 else -1)
		g.touch.move=(aim*clampf((offset.length()-reach)/45,-1,1)+drift*0.6).limit_length()
		# No dash, no relics. All subjects circle the nearest target and hold J.
		frame(n)
		n+=1
	var cleared=g.room.cleared and g.hp>0
	if boss and seed_value==seeds[0]:
		var hp_left=0.0
		for e in g.enemies:hp_left+=e.hp/e.max
		print("  %s B%d: %.1fs / enemy %.1f%% / vitals %d"%[g.hero[4],depth,g.run_time,100*hp_left,g.hp+g.armor])
	return [int(cleared),g.run_time,float(maxi(0,g.hp)+g.armor)/(g.max_hp+g.max_armor) if cleared else 0.0]

func run():
	if OS.get_cmdline_user_args().has("--holdout"):
		depths=[2,11,16]
		seeds=[917,3109,5241,6705,7346,9699]
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.checkpoint.path=""
	g.muted=true
	print("id | single DPS | three DPS | cleared | mean fight time | HP+armor left | by floor | first two bosses / 6")
	for id in g.D.HEROES.size():
		var single=0.0
		var pack=0.0
		var won=0
		var seconds=0.0
		var remaining=0.0
		var results=[]
		for depth in depths:
			single+=dummy(id,depth,1)
			pack+=dummy(id,depth,3)
			var wins=0
			for roll in seeds:
				var values=arena(id,depth,roll)
				wins+=values[0]
				seconds+=values[1]
				remaining+=values[2]
			won+=wins
			results.append(wins)
		var bosses=0
		for depth in [3,6]:
			for roll in seeds.slice(0,3):
				bosses+=arena(id,depth,roll,true)[0]
		var total=depths.size()*seeds.size()
		print("%s | %.1f | %.1f | %d/%d | %.2f | %.1f%% | %s | %d"%[g.hero[4],single/depths.size(),pack/depths.size(),won,total,seconds/total,100*remaining/total,str(results),bosses])
		if won==0:failures+=1
	print("Balance scenarios: ",g.D.HEROES.size()*(depths.size()*(2+seeds.size())+6),"  Failures: ",failures)
	quit(int(failures>0))
