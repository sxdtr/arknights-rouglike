extends "res://scripts/kazimierz/base.gd"

const RANGE=STEP*6.5
const SIGHT=10.0
var still=0.0
var reticle=Vector2.ZERO
var tracking=0.0

func _init():durations=[14.0,15.0,10.0]

func snapshot():
	var s=super.snapshot()
	s.still=still
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not scalar(s,"still",SIGHT):return false
	still=s.still
	return true

func valid_timers(timers):return super.valid_timers(timers) and timers.count(0.0)>=2
func reason(g,_i):return "瞄准中" if stance(g)>0 else ""
func label(_g):return ["凝神","攻击 +15%" if still>=SIGHT else "%.1f 秒"%(SIGHT-still)]
func rate(g,value):return value+[0,0.45,1.10,0][stance(g)]
func power_bonus(g):return (0.15 if still>=SIGHT else 0.0)+[0,0.45,0,1.40][stance(g)]

# Only the host knows which distant foes are engaged by other seats.
# Send the aim point, never a reference to the entire enemy.
func track(e):
	reticle=e.p if e!=null else Vector2.ZERO
	tracking=0.08

func advance(g,dt):
	still=minf(SIGHT,still+dt)
	tracking-=dt
	if stance(g)==0:reticle=Vector2.ZERO
	elif tracking<=0:track(priority(g))

func enter(_g):
	reticle=Vector2.ZERO
	tracking=0.0

func cast(g,i):
	start(g,i)
	track(priority(g))
	g.motion.direction=g.aim
	light(g,"scope",g.player,82,0.58,g.aim.angle(),i+1)

func engaged(g,e):
	if e.get("sunlit",false) or e.get("tethered",false) or e.get("bind",0)>0 or e.stun>0:return true
	for ally in g.combatants():
		if ally.hp>0 and ally.player.distance_to(e.p)<=STEP+e.r:return true
	return false

func priority(g):
	var best=null
	var best_armor=INF
	var nearest=INF
	var mode=stance(g)
	for e in g.enemies:
		if e.hp<=0 or e.get("slumber",0)>0:continue
		var distance=g.player.distance_to(e.p)
		if distance>RANGE+e.r and mode!=3 and (mode!=2 or not engaged(g,e)):continue
		var armor=e.defense*(1.0-0.15*e.get("fracture",0))
		if armor<best_armor or (armor==best_armor and distance<nearest):
			best=e
			best_armor=armor
			nearest=distance
	return best

func attack(g):
	var mode=stance(g)
	var target=priority(g)
	if mode>0:track(target)
	var extended=mode==3 or (mode==2 and target!=null and engaged(g,target))
	var speed=1960.0 if mode==3 else 1090.0
	# Flight beyond the usual radius and bonus damage are both decided by
	# actual swept impact, not by the enemy's location when aiming.
	var b=missile(g,null if mode==3 else target,g.attack_power(),g.Damage.PHYSICAL,speed,mode)
	b.style="quill"
	b.r=8 if mode==3 else 5
	b.life=(g.FIELD.size.length() if extended else RANGE)/speed
	b.origin=g.player
	light(g,"release",g.player,38,g.motion.duration,g.aim.angle(),mode)
	g.sound("shot",-15)

func contact(g,b,e):
	var far=b.mode==3 and b.p.distance_to(b.origin)>RANGE
	hit(g,e,b.power*(1.4 if far else 1.0))
	light(g,"plume",b.p,58 if far else 31,0.31,b.v.angle(),4 if far else b.mode)
