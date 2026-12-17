extends "res://scripts/siracusa/base.gd"

var focus=null
func _init():durations=[6.0,6.0,9.0]
func valid_timers(values):return super.valid_timers(values) and minf(values[1],values[2])==0
func enter(_g):focus=null
func power_bonus(g):return (0.35 if g.buffs[0]>0 else 0.0)+(1.4 if g.buffs[2]>0 else 0.0)
func rate(g,value):return (value+(0.30 if g.buffs[0]>0 else 0.0))*(4.0 if g.buffs[1]>0 else 1.0)

func cast(g,i):
	if i>0:
		g.buffs[3-i]=0.0
		focus=null
	start(g,i)

func attack(g):
	if g.buffs[1]>0:
		if focus==null or focus.hp<=0:focus=g.nearest(g.player)
		if focus!=null:
			g.aim=g.player.direction_to(focus.p)
			g.motion.direction=g.aim
			slow(g,focus,0.55)
			g.strike(focus,g.skill_power()*0.65,g.Damage.ARTS)
			g.add_effect("sir_beam",focus.p,g.tint,4,0.115)
			g.fx.back().source=g.player+g.aim*32+Vector2.UP*16
			hit_flash(g,focus)
			return
	var wide=g.buffs[2]>0
	volley(g,5 if wide else 1,0.62 if g.buffs[0]>0 or wide else 0.20,93 if wide else 0)
