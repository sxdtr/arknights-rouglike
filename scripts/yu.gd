extends "res://scripts/sui_thrust.gd"

const AURA=STEP*2.1
const FEAST=STEP*3.5
var aura_left=1.0
var origin=Vector2.ZERO
var normal=Vector2.RIGHT
var detonations=0

func enter(g):
	thrusting=false
	aura_left=1.0
	detonations=0
	if g.buffs[2]>0:wall(g)

func wall(g):
	normal=g.aim.normalized() if not g.aim.is_zero_approx() else Vector2.RIGHT*g.facing
	origin=g.clamp_pos(g.player+normal*STEP*0.65,10)

func across(a,b):
	var d=(a-origin).dot(normal)
	var f=(b-origin).dot(normal)
	return (d<0 and f>=0) or (d>0 and f<=0)

func intercept(g,b,old):
	# One roll per crossing. Never roll while the player is dashing.
	if g.buffs[2]<=0 or g.dash_time>0 or b.style=="javelin" or b.ally:return false
	if not across(old,b.p) or g.rng.randf()>=0.20:return false
	g.add_effect("burst",b.p,g.GOLD,24,0.23)
	return true

func heat(g,e,stacks):
	if e.hp<=0 or e.get("scorch",0)>0:return
	e.heat=e.get("heat",0)+stacks
	if e.heat<(6 if e.boss>=0 else 4):return
	e.heat=0
	e.scorch=4.0
	e.arts_down=maxf(4.0,e.arts_down)
	detonations+=1
	g.add_effect("blaze",e.p,g.tint,67,0.42)
	g.strike(e,g.skill_power()*1.75,g.Damage.TRUE)
	g.sound("boom",-17)

func advance(g,dt):
	for e in g.enemies:
		if e.get("scorch",0)>0:e.scorch=maxf(0.0,e.scorch-dt)
	aura_left-=dt
	if aura_left>0.00001:return
	aura_left+=1.0
	for e in near(g,g.player,AURA):
		heat(g,e,1)
		g.strike(e,g.attack_power()*0.30,g.Damage.ARTS)
		g.add_effect("ember",e.p,g.tint,23,0.26)

func defend(g,loss,attacker):
	if g.buffs[0]>0:
		if attacker!=null and attacker.hp>0 and g.enemies.has(attacker):
			heat(g,attacker,2)
			link(g,g.player,attacker.p,g.tint)
		return maxi(1,loss-1)
	return loss

func power_bonus(g):
	return (1.35 if g.buffs[1]>0 else 0.0)+(0.65 if g.buffs[2]>0 else 0.0)

func contact(g,e):
	if g.buffs[2]>0 and across(g.player,e.p):heat(g,e,1)

func attack(g):
	var active=g.buffs[1]>0
	thrust(g,g.Damage.ARTS if active else g.Damage.PHYSICAL,active)

func cast(g,i):
	thrusting=false
	match i:
		0:
			g.buffs[0]=8.0
			restore_armor(g,3)
		1:
			restore_armor(g,2)
			var power=g.skill_power()
			var index=0
			for e in near(g,g.player,FEAST):
				g.strike(e,power,g.Damage.ARTS)
				if e.hp<=0 or e.boss>=0:continue
				var spot=g.clamp_pos(g.player+g.aim.rotated([0,0.34,-0.34,0.6,-0.6][index%5])*(STEP+floori(index/5.0)*28),e.r)
				index+=1
				if g.crates.any(func(c):return c.distance_to(spot)<23+e.r):continue
				link(g,e.p,spot,g.tint)
				e.p=spot
				e.push=Vector2.ZERO
			g.buffs[1]=7.0
			g.add_effect("feast",g.player,g.tint,FEAST,0.4)
		2:
			g.buffs[2]=10.0
			wall(g)
			restore_armor(g,1)
			g.add_effect("blaze",origin,g.GOLD,67,0.45)

func label(g):
	var e=g.nearest(g.player)
	if e==null:return ["灼燃","—"]
	if e.get("scorch",0)>0:return ["灼燃爆发","%.1f 秒"%e.scorch]
	return ["灼燃","%d / %d"%[e.get("heat",0),6 if e.boss>=0 else 4]]
