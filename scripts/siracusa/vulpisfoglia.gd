extends "res://scripts/siracusa/base.gd"

const STORM=3.5*D.BODY
var earned=false

func _init():durations[2]=9.0

func snapshot():return {"earned":earned}

func load_snapshot(data):
	if not data is Dictionary or not data.get("earned") is bool:return false
	earned=data.earned
	return true

func valid_timers(values):return super.valid_timers(values) and (not earned or values[2]>0)

func on_kill(g):
	if g.buffs[2]>0:earned=true

func finish(g,i):
	if i==2 and earned:
		g.shield=true
		earned=false

func power_bonus(g):return 0.8 if g.buffs[2]>0 else 0.0
func rate(g,value):return value+1.5*g.buffs[2]/durations[2]

func attack(g):
	var fox=g.buffs[2]>0
	for e in arc(g,(2.75 if fox else 1.8)*STEP,fox):
		if fox:e.stun=maxf(e.stun,0.08*g.ctrl_scale())
		g.strike(e,g.attack_power())
		hit_flash(g,e)

func cast(g,i):
	match i:
		0:
			for e in arc(g,2.75*STEP,true):
				g.strike(e,g.skill_power()*2.6)
				g.strike(e,g.skill_power()*1.5,g.Damage.ARTS)
				hit_flash(g,e)
			restore_armor(g,1)
		1:
			g.add_effect("sir_circle",g.player,g.tint,STORM,0.42)
			for e in near(g,g.player,STORM):
				if e.slow>0 or e.stun>0 or e.get("bind",0)>0 or e.silence>0:
					e.stun=maxf(e.stun,2.0*g.ctrl_scale())
				else:slow(g,e,3.0)
				g.strike(e,g.skill_power()*3.2,g.Damage.ARTS)
				g.add_effect("sir_dagger",e.p,g.tint,65,0.48)
		2:
			earned=false
			start(g,i)
