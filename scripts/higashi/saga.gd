extends "res://scripts/siracusa/base.gd"

const EXPEL=3.5*STEP
const EDGE=1.8*STEP
var spirit=0.0
# Visual pose for the current motion only. It never changes hit timings.
var gesture=-1
var empowered_cut=false

func _init():
	durations=[8.0,0.0,10.0]
	reserve(1,3)

func snapshot():
	var data=super.snapshot()
	data.spirit=spirit
	return data

func load_snapshot(data):
	if not super.load_snapshot(data):return false
	var left=data.get("spirit")
	if not left is float or not is_finite(left) or left<0 or left>durations[2]:return false
	spirit=left
	return true

func valid_timers(values):
	return super.valid_timers(values) and spirit>=maxf(values[0],values[2])

func advance(_g,dt):spirit=maxf(0.0,spirit-dt)
func power_bonus(g):return (0.35 if spirit>0 else 0.0)+(1.3 if g.buffs[2]>0 else 0.0)
func rate(g,value):return value/1.48 if g.buffs[2]>0 else value
func label(g):
	if spirit>0:return ["振奋  +35%","%.1f 秒"%spirit]
	return ["除恶","%d / 3"%charges[1]]

func cast(g,i):
	gesture=i
	start(g,i)
	spirit=maxf(spirit,[8.0,4.0,10.0][i])
	if i!=1:
		g.add_effect("east_rally",g.player,g.tint,65,0.72)
		g.fx.back().boost=i==2
		return
	# Renew the seal only on targets hit again. Earlier strikes and their
	# numbers remain independent, including when a previous target has died.
	var targets=near(g,g.player,EXPEL).slice(0,6)
	for f in g.fx.duplicate():
		if f.kind=="east_cross" or (f.kind=="east_verdict" and targets.any(func(e):return is_same(e,f.foe))):
			g.fx.erase(f)
	var first=g.fx.size()
	g.add_effect("east_cross",g.player,Color("79e8ff"),EXPEL,0.68,"",g.aim.angle())
	var force=g.skill_power()*4.0
	for e in targets:
		g.strike(e,force)
		var execute=e.hp>0 and e.boss<0 and e.hp<=0.10*e.max and not g.training.active
		if execute:g.strike(e,e.hp+1,g.Damage.TRUE)
		g.add_effect("east_verdict",e.p,g.tint,47,0.88,"",(e.p-g.player).angle())
		g.fx.back().face=1 if e.p.x>=g.player.x else -1
		g.fx.back().finish=execute
		g.fx.back().foe=e
	space_numbers(g,first)
	g.sound("slash",-12)

func reach(hot):return EDGE+(STEP if hot else 0.0)

func attack(g):
	gesture=-1
	var hot=g.buffs[2]>0
	empowered_cut=hot
	var first=g.fx.size()
	var contact=false
	var area=Arc.new(g.aim,reach(hot),1.09)
	var doubles=[]
	for e in g.enemies:
		if e.hp<=0 or not area.contains(e.p-g.player,e.r):continue
		contact=true
		var second=hot and e.hp<0.5*e.max
		g.add_effect("east_maple",e.p,g.tint,52 if hot else 38,0.63,"",g.aim.angle())
		var mark=g.fx.back()
		mark.face=g.facing
		mark.boost=hot
		mark.second=false
		if second:doubles.append([e,mark])
	var power=g.attack_power()
	area.swing(g,"east_sweep",power,g.Damage.PHYSICAL,54,hot)
	area.trail.contact=contact
	for pair in doubles:
		var target=pair[0]
		if target.hp>0:
			pair[1].second=true
			g.strike(target,power)
	space_numbers(g,first)

# Reserve one row of rising numbers on either side of Saga. Rapid charges
# can hit six foes at once, with the next labels already halfway up the screen.
func space_numbers(g,first):
	var rows=[]
	for i in g.fx.size():
		var label=g.fx[i]
		if label.kind!="num":continue
		var p=label.p+Vector2.UP*42*(1-label.time/label.life)
		if i>=first:
			var side=1 if p.x>=g.player.x else -1
			for lane in [0,1,-1,2,-2,3,-3,4,-4]:
				var x=clampf(p.x+side*lane*41,25.0,g.SCREEN.end.x-25)
				if absf(x-g.player.x)<51 and p.y>g.player.y-103 and p.y<g.player.y+36:continue
				if rows.any(func(at):return absf(x-at.x)<38 and absf(p.y-at.y)<19):continue
				label.p.x=x
				p.x=x
				break
		rows.append(p)
