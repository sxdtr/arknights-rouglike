extends "res://scripts/siracusa/base.gd"

func _init():durations=[0.0,8.0,9.0]
func power_bonus(g):return 0.8 if g.buffs[2]>0 else 0.0
func rate(g,value):return value+(0.45 if g.buffs[1]>0 else 0.0)+(0.50 if g.buffs[2]>0 else 0.0)

func mark(e,n):
	e.fracture=mini(3,e.get("fracture",0)+n)
	e.break_left=5.0

func attack(g):
	var finish_move=g.buffs[2]>0
	for e in arc(g,(2.65 if g.buffs[1]>0 else 1.65)*STEP,finish_move):
		if g.buffs[1]>0:
			mark(e,1)
			if e.fracture==3:slow(g,e,0.6)
		var execution=finish_move and e.hp*2<e.max
		g.strike(e,g.attack_power(),g.Damage.PHYSICAL,0,0,0,1.5 if execution else 1.0)
		if finish_move:g.add_effect("sir_cross",e.p,g.tint,39,0.21)
		else:hit_flash(g,e)

func cast(g,i):
	if i==0:
		for e in arc(g,2.6*STEP,true):
			mark(e,3)
			g.strike(e,3.6*g.skill_power())
			g.add_effect("sir_cross",e.p,g.tint,48,0.28)
	else:start(g,i)
