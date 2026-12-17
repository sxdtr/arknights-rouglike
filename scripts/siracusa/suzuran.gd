extends "res://scripts/siracusa/base.gd"

const FIELD_RADIUS=4.0*D.BODY
func _init():durations=[6.0,9.0,10.0]
func power_bonus(g):return (0.3 if g.buffs[0]>0 else 0.0)+(0.4 if g.buffs[1]>0 else 0.0)
func rate(g,value):return value+(0.35 if g.buffs[0]>0 else 0.0)
func attack(g):volley(g,3 if g.buffs[1]>0 else 1,0.22,0)

func cast(g,i):
	start(g,i)
	if i==2:illuminate(g)

func illuminate(g):
	for e in near(g,g.player,FIELD_RADIUS):
		e.foxfire=0.12
		slow(g,e,0.35)

func advance(g,_dt):
	if g.buffs[2]>0:illuminate(g)

func pulse(g,i,beat):
	if i!=2:return
	illuminate(g)
	for e in near(g,g.player,FIELD_RADIUS):
		g.strike(e,1.2*g.skill_power(),g.Damage.ARTS)
		hit_flash(g,e)
	if beat%2==0:restore_armor(g,1)
	if beat%5==0:g.regen(1)
	g.add_effect("sir_circle",g.player,g.tint,FIELD_RADIUS,0.58)
