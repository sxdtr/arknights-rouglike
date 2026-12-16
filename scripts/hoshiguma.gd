extends RefCounted

# Thorns reflects only a hit that got past dash, i-frames and the white shield.
# The source travels with delayed attacks so another foe cannot take the hit.
const Arc=preload("res://scripts/guard_arc.gd")
const GUARDS=2
const SAW_REACH=140.0
const BASH_REACH=Arc.REACH
const SAW_HALF_ANGLE=1.23-PI/12
const BASH_HALF_ANGLE=0.95-PI/12
const CUTS=3.0
var guards=0

func cast(g,i):
	match i:
		0:
			g.buffs[0]=8.0
			g.armor=mini(g.max_armor,g.armor+1)
			g.add_effect("guard_up",g.player,g.tint,72,0.55)
		1:
			guards=GUARDS
			g.buffs[1]=6.0
			g.add_effect("guard_up",g.player,g.tint,89,0.48)
		2:
			g.buffs[2]=7.0
			g.attack_time=0.0
			g.add_effect("guard_up",g.player,g.GOLD,SAW_REACH,0.52)

func intercept(g,attacker) -> bool:
	var block=g.buffs[1]>0 and guards>0
	if block:
		guards-=1
		if guards==0:g.buffs[1]=0.0
		g.add_effect("guard_up",g.player,g.tint,76,0.29)
		g.add_effect("num",g.player-Vector2(0,60),g.tint,18,0.55,"格挡")
		g.sound("step")
	if attacker!=null and attacker.hp>0 and g.enemies.has(attacker):
		g.add_effect("thorn",attacker.p,g.tint,28,0.22)
		g.fx.back().source=g.player
		g.strike(attacker,g.skill_power()*(2.4 if block else 1.0))
	return block

func attack(g):
	var saw=g.buffs[2]>0
	var arc=Arc.new(g.aim,SAW_REACH if saw else BASH_REACH,SAW_HALF_ANGLE if saw else BASH_HALF_ANGLE)
	arc.swing(g,"saw" if saw else "bash",g.skill_power() if saw else g.attack_power(),g.Damage.PHYSICAL,8 if saw else 95)
