extends "res://scripts/sui_base.gd"

const Arc=preload("res://scripts/guard_arc.gd")
const HALF_ANGLE=acos(0.36)-PI/12
const IRON_REACH=128.0
var guards=0
var swinging=false

func _init():
	progress_limit=3

func begin_floor(g):
	progress=progress_limit
	guards=0
	g.buffs[1]=0.0

func blocking(g):
	return g.buffs[1]>0

func cancellable(i):return i==1

func cancel(g,i):
	if not cancellable(i):return false
	g.buffs[1]=0.0
	guards=0
	return true

func cast(g,i):
	swinging=false
	match i:
		0:
			g.buffs[0]=8.0
			restore_armor(g,2)
		1:
			g.buffs[1]=3.0
			guards=3
		2:
			g.buffs[2]=10.0
			g.chill_left*=0.5
			g.slow_time=maxf(0.0,g.slow_time*0.5)
	g.add_effect("seal",g.player,g.tint,[76,95,141][i],0.45)

func defend(g,loss,attacker):
	if blocking(g) and guards>0:
		guards-=1
		if attacker!=null and attacker.hp>0 and g.enemies.has(attacker):
			attacker.silence=5.0*g.ctrl_scale()
			link(g,g.player,attacker.p,g.tint)
			g.strike(attacker,g.skill_power()*2.10,g.Damage.ARTS)
		if guards==0:g.buffs[1]=0.0
	elif progress>0:progress-=1
	else:return loss
	g.add_effect("seal",g.player,g.GOLD,79,0.34)
	g.add_effect("num",g.player+Vector2.UP*56,g.GOLD,17,0.45,"抵挡")
	g.sound("step")
	return 0

func power_bonus(g):
	return (0.45 if g.buffs[0]>0 else 0.0)+(0.95 if g.buffs[2]>0 else 0.0)

func attack(g):
	swinging=true
	var heated=g.buffs[0]>0
	var arc=Arc.new(g.aim,IRON_REACH if g.buffs[2]>0 else Arc.REACH,HALF_ANGLE)
	arc.swing(g,"sui_sweep",g.attack_power(),g.Damage.ARTS if heated else g.Damage.PHYSICAL,38,heated)

func label(g):
	return ["铜印",str(guards)+" / 3"] if blocking(g) else ["干明可鉴",str(progress)+" / 3"]
