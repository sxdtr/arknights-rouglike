extends "res://scripts/sui_base.gd"

const Arc=preload("res://scripts/guard_arc.gd")
var durations=[0.0,0.0,0.0]

func label(g):
	match g.selected:
		D.LAPPLAND:return ["狼灵 / 连击","%d  /  +%d%%"%[g.sui.wolves.size(),6*g.sui.chain]]
		D.VIGIL:
			var wolf=g.sui.wolf
			if wolf.is_empty():return ["狼影","未召唤"]
			return ["狼影  %d"%wolf.hp,"%.1f 秒"%wolf.life]
		_:return [g.hero[2],"%.2f 秒"%(g.hero[8]/g.attack_rate())]

func valid_timers(timers):
	for i in 3:
		if timers[i]>durations[i]:return false
	return true

func start(g,i):
	g.buffs[i]=durations[i]

func summon_scale(g):
	return maxf(0.35,1.0+g.rstats.get("summon",0.0))

# The incoming clock still contains the last fractional step of a skill.
# Deriving whole-second beats from it keeps them exact after a floor save.
func window(g,dt):
	for i in 3:
		var remaining=g.buffs[i]
		if remaining<=0:continue
		var age=durations[i]-remaining
		for beat in range(floori(age+0.00001)+1,floori(age+minf(dt,remaining)+0.00001)+1):
			pulse(g,i,beat)
		if remaining<=dt+0.00001:finish(g,i)

func pulse(_g,_i,_beat):pass
func finish(_g,_i):pass

func update_marks(e,dt):
	for key in ["fear","foxfire","break_left"]:
		if e.get(key,0)<=0:continue
		e[key]=maxf(0,e[key]-dt)
		if key=="break_left" and e[key]==0:e.fracture=0

func slow(g,e,seconds):
	e.slow=maxf(e.slow,seconds*g.ctrl_scale())

func hit_flash(g,e):
	g.add_effect("sir_spark",e.p,g.tint,24,0.22,"",g.aim.angle())

func arc(g,reach,strong=false):
	var area=Arc.new(g.aim,reach,1.12)
	g.motion.guard_arc=area
	g.add_effect("sir_edge",g.player,g.tint,reach,g.motion.duration,"",g.aim.angle())
	area.trail=g.fx.back()
	area.trail.face=g.facing
	area.trail.strong=strong
	area.trail.half_angle=area.half_angle
	for c in g.crates.duplicate():
		if area.contains(c-g.player,22):g.break_box(c)
	for b in g.bullets.duplicate():
		if area.parry(g,b,b.p,g.player):g.bullets.erase(b)
	g.sound("slash",-17)
	var result=[]
	for e in g.enemies:
		if e.hp>0 and area.contains(e.p-g.player,e.r):result.append(e)
	return result

func fire(g,e,power,speed=850.0,kind=1):
	var axis=g.aim if e==null else g.player.direction_to(e.p)
	if axis.is_zero_approx():axis=g.aim
	g.projectile(g.player,axis,speed,power,true,g.tint,6)
	var b=g.bullets.back()
	b.style="siracusa"
	b.kind=kind
	if kind==g.Damage.ARTS:b.focus=e
	b.slow_time=0.0
	b.push=0.0
	b.extra=0.0
	b.silent=false
	return b

# Resolve at the first intersection, including shots crossing cover in one frame.
func impact(g,b,previous):
	var first=2.0
	var target=null
	for c in g.crates:
		var u=crossing(previous,b.p,c,24+b.r)
		if u<first:
			first=u
			target=c
	for e in g.enemies:
		if e.hp<=0:continue
		var u=crossing(previous,b.p,e.p,e.r+b.r)
		if u<first:
			first=u
			target=e
	if target==null:return false
	if target is Vector2:
		g.break_box(target)
	else:
		if b.silent:target.silence=maxf(target.silence,2.0*g.ctrl_scale())
		if b.slow_time>0:slow(g,target,b.slow_time)
		g.strike(target,b.power*factor(target),b.kind,b.push)
		if b.extra>0:g.strike(target,b.extra,g.Damage.ARTS)
		hit_flash(g,target)
	return true

func factor(_target):return 1.0

func crossing(a,b,p,r):
	if a.distance_squared_to(p)<=r*r:return 0.0
	if a==b:return 2.0
	var t=Geometry2D.segment_intersects_circle(a,b,p,r)
	return t if t>=0 else 2.0

func volley(g,count,slow_time,push):
	var targets=near(g,g.player)
	if targets.is_empty():targets.append(null)
	for e in targets.slice(0,count):
		var b=fire(g,e,g.attack_power())
		b.slow_time=slow_time
		b.push=push
	g.sound("shot",-19)
