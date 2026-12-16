extends "res://scripts/sui_base.gd"

const MASTERY=5
const LIFT=0.45
const BURST=97.0

func _init():
	reserve(0,3)
	reserve(1,2)
	progress_limit=MASTERY

func begin_floor(_g):
	progress=0

func automatic(i):
	return i==2 and progress>=MASTERY

func reach():
	return 168.0 if automatic(2) else 115.0

func reason(g,i):
	var e=g.nearest(g.player)
	if e==null:return "无目标"
	if g.player.distance_to(e.p)>[reach()+26,3*STEP,reach()+55][i]+e.r:return "距离过远"
	return ""

func hit(g,e,amount):
	var marked=e.get("truce",0)>0
	g.strike(e,amount*(1.30 if marked else 1.0),g.Damage.PHYSICAL)

func punch(g,foe,beats,skill):
	var duration=clampf(g.motion.duration*1.2,0.12,0.26)
	if skill:duration=0.48 if beats==3 else 0.32
	g.add_effect("fist",g.player,g.tint,reach(),duration,"",g.aim.angle())
	var f=g.fx.back()
	f.beats=beats
	f.skill=skill
	# Leave the flash at contact even after a lethal hit or a quick turn.
	if foe!=null:f.contact=foe.p

func attack(g):
	var twin=automatic(2)
	# Strikes focus a single foe. The area damage belongs to his skills.
	var e=g.nearest(g.player)
	var connects=e!=null and in_cone(g,e.p,e.r,reach())
	punch(g,e if connects else null,2 if twin else 1,false)
	if connects:
		for j in (2 if twin else 1):
			if e.hp<=0:break
			if g.rng.randf()<0.25:e.truce=2.5
			hit(g,e,g.attack_power())
	for c in g.crates.duplicate():
		if in_cone(g,c,22,reach()):g.break_box(c)
	g.sound("slash",-15)

func cast(g,i):
	var target=g.nearest(g.player)
	var power=g.skill_power()
	match i:
		0:
			# spend() already consumed the first charge.
			var combo=charges[0]==capacity[0]-1
			if combo:charges[0]=0
			punch(g,target,3 if combo else 1,true)
			for j in (3 if combo else 1):
				hit(g,target,power*2.9)
		1:
			g.add_effect("uplift",g.player,g.tint,STEP*3,LIFT,"",g.aim.angle())
			var wave=g.fx.back()
			wave.contacts=[]
			for e in near(g,g.player,STEP*3).slice(0,4):
				wave.contacts.append(e.p)
				hit(g,e,power*2.50)
				if e.hp>0 and e.get("truce",0)>0 and e.get("air",0)<=0:
					e.air=LIFT
					e.landing=power*3.0
					e.push=Vector2.ZERO
					e.stun=maxf(e.stun,LIFT)
		2:
			var twin=automatic(2)
			progress=mini(progress+1,MASTERY)
			var center=target.p
			for e in near(g,center,BURST):
				hit(g,e,power*2.7)
				if twin:hit(g,e,power*2.7)
			g.add_effect("master_strike",center,g.GOLD,BURST,0.62 if twin else 0.50,"",g.aim.angle())
			g.fx.back().origin=g.player
			g.fx.back().twin=twin

func advance(g,dt):
	for e in g.enemies:
		if e.get("truce",0)>0:e.truce=maxf(0.0,e.truce-dt)
		if e.hp<=0 or e.get("air",0)<=0:continue
		e.air-=dt
		if e.air<=0.00001:
			e.air=0.0
			e.truce=2.5
			hit(g,e,e.landing)
			g.add_effect("landing",e.p,g.tint,66,0.32)
	if automatic(2) and g.skill_cd[2]<=0 and not g.action_locked() and reason(g,2)=="":
		g.cast(2,true)

func label(_g):
	return ["我无","自动" if automatic(2) else "%d / 5"%progress]
