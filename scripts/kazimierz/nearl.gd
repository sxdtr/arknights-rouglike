extends "res://scripts/kazimierz/base.gd"

const LAND=STEP*2.1
const AURA=STEP*1.26
const REACH=[STEP*2.26,STEP*3.95,STEP*2.3,STEP*4.4]
var shields=0
var sun=Vector2.ZERO
var opening=false

func _init():
	durations=[0.0,12.0,15.0]
	progress_limit=1

func snapshot():
	var s=super.snapshot()
	s.shields=shields
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not s.get("shields") is int or s.shields<0 or s.shields>4:return false
	shields=s.shields
	return true

func valid_timers(timers):
	return super.valid_timers(timers) and (timers[1]==0 or timers[2]==0) and (shields==0 or timers[1]>0)

func begin_floor(g):
	progress=0
	g.skill_cd[0]=0.0

func enter(g):
	# Replant a still-active summon at the new door. Never reuse a
	# coordinate belonging to another room or to a previous floor.
	sun=site(g) if g.buffs[2]>0 else Vector2.ZERO
	opening=not g.training.active and not g.room.cleared

func stance(g):return maxi(progress,super.stance(g))
func label(g):
	match stance(g):
		1:return ["灿焰长刃","本层常驻"]
		2:return ["逐夜烁光","护盾  %d / 4"%shields]
		3:return ["耀阳颔首","阻挡转真伤"]
	return ["破晓","无视 20% 防御"]
func reason(g,i):
	if i==0 and progress==1:return "本层常驻"
	return "剑式生效" if stance(g)>1 else ""

func power_bonus(g):return [0.0,0.70,1.60,1.40][stance(g)]
func rate(g,value):return value+(0.50 if stance(g)==1 else 0.0)

func defend(g,loss,_attacker):
	if shields>0:
		shields-=1
		light(g,"seal",g.player,52,0.38,0,shields)
		g.sound("step")
		return 0
	return prevent(loss,0.5) if g.buffs[2]>0 else loss

func local_allies(g):
	for a in g.combatants():
		if a!=g and a.hp>0 and g.Sui.KAZIMIERZ.has(a.selected):return true
	return false

func land(g,p,r,ratio,mode):
	var twice=mode<3 and local_allies(g)
	var power=g.skill_power()*ratio
	light(g,"fall",p,r,0.63,g.aim.angle(),mode)
	for e in near(g,p,r):
		e.stun=maxf(e.stun,3.0*g.ctrl_scale())
		e.push=Vector2.ZERO
		hit(g,e,power,g.Damage.TRUE)
		if twice:hit(g,e,power,g.Damage.TRUE)

func site(g):
	# Pick the nearest free cardinal tile facing the target.
	var forward=Vector2.RIGHT.rotated(roundf(g.aim.angle()/(PI/2))*PI/2)
	for side in [0,1,-1,2]:
		var p=g.player+forward.rotated(side*PI/2)*STEP
		if not g.FIELD.grow(-18).has_point(p):continue
		if g.crates.all(func(c):return c.distance_to(p)>38):return p
	return g.player

func block(g):
	for e in g.enemies:e.erase("sunlit")
	if g.buffs[2]<=0:return
	var n=0
	for e in near(g,sun,AURA):
		if e.get("loft",0)>0:continue
		e.sunlit=true
		n+=1
		if n==2:break

func cast(g,i):
	start(g,i)
	match i:
		0:
			progress=1
			g.skill_cd[0]=0.0
			light(g,"oath",g.player,81,0.55,g.aim.angle(),1)
		1:
			shields=4
			if not local_allies(g):g.skill_cd[1]*=1.25
			var e=g.nearest(g.player)
			var origin=g.player
			if e!=null and g.dash_time<=0:
				var distance=clampf(g.player.distance_to(e.p)-e.r-29,0,STEP*2.6)
				var dest=g.player+g.aim*distance
				if g.crates.all(func(c):return c.distance_to(dest)>=g.CRATE_CLEARANCE):
					g.player=g.clamp_pos(dest,g.PLAYER_RADIUS)
			var streak=light(g,"leap",g.player,48,0.42,g.aim.angle())
			streak.source=origin
			opening=false
			land(g,g.player,LAND,0.80,2)
		2:
			sun=site(g)
			land(g,sun,LAND,1.10,3)
			block(g)

func attack(g):
	var mode=stance(g)
	var hits=slash(g,REACH[mode],"lance",mode,1)
	for e in hits:
		var held=mode==3 and (e.get("sunlit",false) or e.p.distance_to(g.player)<=STEP+e.r)
		hit(g,e,g.attack_power(),g.Damage.TRUE if held else g.Damage.PHYSICAL,0.2)
		light(g,"sunhit",e.p,37,0.28,g.aim.angle(),4 if held else mode)

func finish(g,i):
	if i==1:shields=0
	if i==2:
		sun=Vector2.ZERO
		for e in g.enemies:e.erase("sunlit")

func advance(g,_dt):
	if opening and not g.enemies.is_empty():
		opening=false
		land(g,g.player,LAND,0.80,0)
	if g.buffs[2]>0:block(g)
