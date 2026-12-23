extends "res://scripts/iberia/base.gd"

const Rosa=preload("res://scripts/students/rosa.gd")
const SWORD=STEP*1.98
const GALE=STEP*4.0
const VERDICT=STEP*4.55
const SALVO=12
const FIRST=0.36
const GAP=0.25
var rounds=0
var follow=[]
var delay=0.0
var second_power=0.0
var special=false

func _init():
	reserve(1,2)
	durations=[0.0,0.0,3.5]
	progress_limit=1

func label(g):
	if blocking(g):return ["判决","%02d / 12 铳"%rounds]
	return ["起风","已蓄势" if progress==1 else "二连斩"]

func rate(_g,value):return value+0.18
func blocking(g):return g.buffs[2]>0
func valid_timers(timers):return super.valid_timers(timers) and timers[2]==0.0

func stop(g):
	follow.clear()
	delay=0.0
	g.buffs[2]=0.0
	rounds=0

func begin_floor(g):stop(g)

func reason(g,i):
	if blocking(g):return "判决中"
	if i==0 and progress==1:return "已蓄势"
	return ""

func airborne(e):
	return e.get("loft",0.0)>0 or e.get("air",0.0)>0 or e.get("float_left",0.0)>0

func damage(g,e,amount):
	var pierce=0.5 if airborne(e) or g.rng.randf()<0.5 else 0.0
	g.strike(e,amount,g.Damage.PHYSICAL,0,0,0,1.0,pierce)

func lift(g,e,seconds):
	if e.hp<=0:return
	var time=seconds*g.ctrl_scale()*(0.5 if Rosa.weight(e)>3 else 1.0)
	e.loft=maxf(e.get("loft",0.0),time)
	e.loft_duration=e.loft
	e.push=Vector2.ZERO
	e.walk=false
	flash(g,"up",e.p,42,0.49,g.aim.angle())

func attack(g):
	var victims=cut(g,SWORD,"edge",progress)
	if victims.is_empty():return
	special=progress==1
	follow.clear()
	second_power=g.skill_power()*2.0 if special else g.attack_power()
	var e=victims.front()
	for other in victims:
		if other.p.distance_squared_to(g.player)<e.p.distance_squared_to(g.player):e=other
	damage(g,e,second_power)
	if special:
		progress=0
		lift(g,e,1.0)
	if e.hp>0:
		follow.append(e)
		delay=g.motion.duration*0.49

func cast(g,i):
	match i:
		0:
			progress=1
			flash(g,"rose",g.player,41,0.44)
		1:
			var side=g.aim.orthogonal()
			var hits=0
			for e in near(g,g.player,GALE+STEP):
				if airborne(e):continue
				var offset=e.p-g.player
				var forward=g.aim.dot(offset)
				if forward<0 or forward>GALE+e.r or absf(side.dot(offset))>1.4*STEP+e.r:continue
				damage(g,e,g.skill_power()*4.0)
				if Rosa.weight(e)<=3:lift(g,e,3.0)
				hits+=1
				if hits==6:break
			flash(g,"gale",g.player,GALE,0.53,g.aim.angle())
			g.sound("slash",-13)
		2:
			start(g,2)
			rounds=0
			flash(g,"judgment",g.player,VERDICT,0.71)
			for e in near(g,g.player,VERDICT):
				if airborne(e):continue
				damage(g,e,g.skill_power()*3.0)
				lift(g,e,4.0)

func round_at(g):
	var targets=near(g,g.player,VERDICT)
	if targets.is_empty():return
	var enemy=targets[g.rng.randi_range(0,targets.size()-1)]
	var aim=g.player.direction_to(enemy.p)
	if aim.is_zero_approx():aim=Vector2.RIGHT*g.facing
	if absf(aim.x)>0.025:g.facing=signf(aim.x)
	g.motion.strike(aim,GAP*0.94)
	var location=enemy.p
	var high=29.0 if airborne(enemy) else 0.0
	var effect=flash(g,"shot",location-Vector2(0,high+13),53,0.28,aim.angle(),rounds)
	effect.source=g.player
	for e in near(g,location,52):
		damage(g,e,2.50*g.skill_power())
	g.sound("shot",-16)

# Resolve the salvo on the simulation clock, including the last shot if a
# slow frame crosses the end of the channel. Never depend on draw frequency.
func window(g,dt):
	if not blocking(g):return
	var elapsed=durations[2]-g.buffs[2]+dt
	while rounds<SALVO and elapsed+0.00001>=FIRST+rounds*GAP:
		rounds+=1
		round_at(g)

func advance(g,dt):
	if follow.is_empty():return
	delay-=dt
	if delay>0.00001:return
	var e=follow.pop_back()
	if e.hp<=0:return
	damage(g,e,second_power)
	flash(g,"cross",e.p+Vector2.UP*(26 if airborne(e) else 0),34,0.23,g.player.direction_to(e.p).angle(),int(special))
