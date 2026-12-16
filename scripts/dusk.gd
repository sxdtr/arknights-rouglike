extends "res://scripts/sui_summons.gd"

const SPLASH=65.0
const FLOOD=STEP*6
var first=true

func _init():
	reserve(0,3)
	progress_limit=15

func enter(_g):
	spirits.clear()
	first=true

func on_kill(_g):
	progress=mini(progress+1,progress_limit)

func power_bonus(g):
	return 0.02*progress+(0.35 if g.buffs[1]>0 else 0.0)+(1.05 if g.buffs[2]>0 else 0.0)

func rate(g,value):
	if g.buffs[1]>0:value+=0.35
	return value/1.4 if g.buffs[2]>0 else value

func reason(g,i):
	return "无目标" if i==0 and g.nearest(g.player)==null else ""

func cast(g,i):
	# Every successful cast opens with ink, even when I or O has no target.
	g.add_effect("ink_bloom",g.player,g.tint,[74,101,129][i],[0.43,0.52,0.64][i],"",g.aim.angle())
	g.fx.back().stroke=i+1
	match i:
		0:
			var p=g.nearest(g.player).p
			g.add_effect("ink_arc",g.player,g.tint,102,0.38,"",g.aim.angle())
			g.fx.back().stroke=1
			splash(g,p,STEP*2,g.skill_power()*2.20,false)
		1:
			g.buffs[1]=8.0
			g.add_effect("ink_arc",g.player,g.tint,112,0.5,"",g.aim.angle())
			g.fx.back().stroke=2
		2:
			g.buffs[2]=11.0
			g.add_effect("ink_arc",g.player,g.WHITE,145,0.64,"",g.aim.angle())
			g.fx.back().stroke=3

func summon(g,p):
	var target=g.nearest(p)
	if target==null:return
	first=false
	var side=-1 if target.p.x>g.player.x else 1
	var span=target.r+43
	if target.p.x<g.FIELD.position.x+span:side=1
	if target.p.x>g.FIELD.end.x-span:side=-1
	var spot=target.p+Vector2(side,0.15).normalized()*span
	for s in spirits:
		if is_same(s.get("focus"),target) or s.p.distance_to(spot)<38:
			s.life=9.0
			s.focus=target
			return
	if spirits.size()>=3:spirits.pop_front()
	spirits.append(spirit(g,"freeling",spot,9.0))
	spirits.back().focus=target
	g.add_effect("ink",spot,g.tint,52,0.42)

func splash(g,p,radius,power,summoning):
	var victims=near(g,p,radius)
	if not victims.is_empty() and (first or summoning):summon(g,p)
	for e in victims:g.strike(e,power,g.Damage.ARTS)
	g.add_effect("ink",p,g.tint,radius,0.41)
	g.fx.back().stroke=3 if summoning else (1 if radius>SPLASH else 0)
	g.sound("bolt",-17)

func attack(g):
	var wide=g.buffs[2]>0
	var victims=near(g,g.player,FLOOD if g.buffs[1]>0 else INF)
	var group=g.buffs[1]>0 and not victims.is_empty()
	var main=frontier(victims) if wide else null
	if main!=null and main.p!=g.player:
		g.aim=g.player.direction_to(main.p)
		g.motion.direction=g.aim
	g.add_effect("ink_arc",g.player,g.WHITE if wide else g.tint,108 if wide else 73,g.motion.duration,"",g.aim.angle())
	g.fx.back().stroke=3 if wide else (2 if g.buffs[1]>0 else 0)
	if group:
		# One hit per enemy even in an overlapping pack, one summon per stroke.
		if first or wide:summon(g,main.p if wide else victims[0].p)
		if wide:
			for other in near(g,main.p,STEP*2.2):
				if not victims.has(other):victims.append(other)
			g.add_effect("ink",main.p,g.tint,STEP*2.2,0.41)
			g.fx.back().stroke=3
		var power=g.attack_power()
		for e in victims:
			g.strike(e,power*(1.30 if e.hp*2<e.max else 1.0),g.Damage.ARTS)
			g.add_effect("ink_cut",e.p,g.tint,56,0.34,"",g.player.direction_to(e.p).angle())
			g.fx.back().stroke=2
		g.sound("bolt",-15)
		return
	shot(g,"ink_drop")
	g.bullets.back().wide=wide

func frontier(victims):
	# Spread the ink across unoccupied targets before refreshing a dragon.
	for foe in victims:
		if not spirits.any(func(s):return is_same(s.get("focus"),foe)):return foe
	return null if victims.is_empty() else victims.front()

func impact(g,b,p):
	splash(g,p,STEP*2.2 if b.wide else SPLASH,b.power,b.wide)

func bite(g,s,target):
	s.cd=0.84
	target.slow=maxf(target.slow,0.35*g.ctrl_scale())
	g.strike(target,g.attack_power()*0.42*summon_scale(g),g.Damage.ARTS)
	g.add_effect("ink_cut",target.p,g.GOLD,30,0.19,"",s.p.direction_to(target.p).angle())

func advance(g,dt):
	animate(g,dt)

func label(_g):
	return ["化境","%d / 15"%progress]
