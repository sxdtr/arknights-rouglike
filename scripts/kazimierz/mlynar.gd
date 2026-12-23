extends "res://scripts/kazimierz/base.gd"

const FULL=40.0
const REACH=[STEP*2.05,STEP*2.4,STEP*3.35,STEP*5.6]
var stored=0.0
var preserve=false
var losses=0

func _init():
	durations=[12.0,10.0,14.0]

func snapshot():
	var s=super.snapshot()
	s.stored=stored
	s.preserve=preserve
	s.losses=losses
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not scalar(s,"stored",FULL):return false
	if not s.get("preserve") is bool or not s.get("losses") is int or s.losses<0 or s.losses>10:return false
	preserve=s.preserve
	stored=s.stored
	losses=s.losses
	return true

func valid_timers(timers):
	return super.valid_timers(timers) and timers.count(0.0)>=2 and (not preserve or timers[1]>0) and (losses==0 or timers[2]>0)

func reason(g,_i):return "剑式生效" if stance(g)>0 else ""
func cancellable(i):return i==1

func cancel(g,i):
	if i!=1:return false
	finish(g,i)
	g.buffs[i]=0.0
	light(g,"draw",g.player,45,0.41,g.aim.angle(),0)
	return true

func label(g):
	if preserve:return ["未宽解的悲哀","蓄力保留"]
	var power=multiplier(g)*stored/FULL
	return ["剑势  %d%%"%floori(stored/FULL*100),("生效 +%d%%" if stance(g)>0 else "待发 +%d%%")%roundi(power*100)]

func crowded(g):
	var n=0
	for e in g.enemies:
		if e.hp>0 and e.p.distance_squared_to(g.player)<=pow(STEP*3+e.r,2):
			n+=1
			if n==3:return true
	return false

func multiplier(g):return 2.0*(2.0-losses*0.10 if g.buffs[2]>0 else 1.0)
func power_bonus(g):
	var bonus=stored/FULL*multiplier(g) if stance(g)>0 else 0.0
	return (1.0+bonus)*(1.15 if crowded(g) else 1.10)-1.0

func rate(g,value):
	return value*g.hero[8]/(g.hero[8]+0.30) if g.buffs[1]>0 else value

func defend(g,loss,_attacker):
	var remaining=0.85 if crowded(g) else 1.0
	if g.buffs[0]>0:remaining/=1.60
	return prevent(loss,1.0-remaining)

func covers(g,e):
	var v=e.p-g.player
	return v.length()<=REACH[3]+e.r and (v.is_zero_approx() or v.normalized().dot(g.aim)>=cos(1.12))

func reflect(g,ally,e):
	if not e is Dictionary or e.get("hp",0)<=0 or e.get("slumber",0)>0:return
	g.strike(e,g.attack_power()*0.15,g.Damage.TRUE)
	var f=light(g,"retort",e.p,26,0.24)
	f.source=ally.player

func on_kill(g):
	if g.buffs[1]>0:preserve=true
	if g.buffs[2]>0:losses=mini(10,losses+1)

func cast(g,i):
	start(g,i)
	preserve=false
	losses=0
	light(g,"draw",g.player,73+i*15,0.52,g.aim.angle(),i+1)

func attack(g):
	var mode=stance(g)
	var amount=g.attack_power()*0.80 if mode==0 else g.skill_power()*[0,2.0,1.90,1.80][mode]
	var hits=slash(g,REACH[mode],"gold",mode,5 if mode==3 else 1)
	for e in hits:
		hit(g,e,amount)
		light(g,"spark",e.p,31 if mode<3 else 49,0.31,g.aim.angle(),mode)
		if mode==2:echo(g,e,amount,minf(0.24,g.motion.duration*0.47),0)

func finish(_g,i):
	if i!=1 or not preserve:stored=0.0
	preserve=false
	losses=0

func window(g,dt):
	var active=maxf(g.buffs[0],maxf(g.buffs[1],g.buffs[2]))
	super.window(g,dt)
	stored=minf(FULL,stored+maxf(0.0,dt-active))

func advance(g,dt):
	echo_tick(g,dt)
