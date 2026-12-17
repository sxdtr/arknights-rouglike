extends "res://scripts/siracusa/base.gd"

const POUNCE=1.5*STEP
const LIFE=18.0
var wolf={}
var rounds=0
var delay=0.0
var gap=0.0

func _init():durations[2]=9.0

func snapshot():
	if wolf.is_empty():return {"wolf":{}}
	return {"wolf":{"hp":wolf.hp,"life":wolf.life,"rush":wolf.rush,"cd":wolf.cd}}

func load_snapshot(data):
	if not data is Dictionary or not data.get("wolf") is Dictionary:return false
	var saved=data.wolf
	if not saved.is_empty():
		var limits={"hp":100000,"life":LIFE,"rush":6.0,"cd":0.5}
		if saved.size()!=limits.size() or not saved.get("hp") is int:return false
		for key in limits:
			var value=saved.get(key)
			if not (value is int or value is float) or not is_finite(value) or value<0 or value>limits[key]:return false
		if saved.hp==0 or saved.life<=0 or saved.rush>saved.life:return false
	wolf=saved.duplicate()
	return true

func maximum(g):return roundi(100*summon_scale(g))

func cancel_sequence():rounds=0

func place(g):
	wolf.p=g.clamp_pos(g.player+Vector2(g.facing*46,17),24)
	wolf.face=g.facing
	wolf.pose=0.0
	wolf.hp=mini(wolf.hp,maximum(g))

func enter(g):
	rounds=0
	if not wolf.is_empty():place(g)

func summon(g):
	wolf={"hp":maximum(g),"life":LIFE,"rush":0.0,"cd":0.0}
	place(g)
	g.add_effect("sir_circle",wolf.p,g.tint,39,0.3)

func cast(g,i):
	var active=not wolf.is_empty()
	if not active:summon(g)
	match i:
		0:
			if active:
				wolf.hp=maximum(g)
				wolf.life=LIFE
				wolf.rush=6.0
		1:
			wolf.hp=mini(maximum(g),wolf.hp+roundi(maximum(g)*0.4))
			var e=g.nearest(g.player)
			if e!=null:
				var old=wolf.p
				wolf.face=1 if e.p.x>=old.x else -1
				wolf.p=e.p+e.p.direction_to(g.player)*(e.r+16)
				wolf.pose=0.25
				g.add_effect("sir_beam",wolf.p,g.tint,8,0.25)
				g.fx.back().source=old
			var b=fire(g,e,g.skill_power()*2.2,1280,g.Damage.PHYSICAL)
			b.push=65
			var center=e.p if e!=null else wolf.p
			g.add_effect("sir_circle",center,g.tint,POUNCE,0.38)
			for victim in near(g,center,POUNCE):
				g.strike(victim,g.skill_power()*3.0*summon_scale(g))
		2:
			start(g,i)
			wolf.life=maxf(wolf.life,durations[2])
			wolf.hp=maximum(g)

func shoot(g,burst):
	var b=fire(g,g.nearest(g.player),g.attack_power(),1220,g.Damage.PHYSICAL)
	if burst:b.extra=0.45*g.skill_power()
	g.add_effect("sir_star",g.player+g.aim*45+Vector2.UP*9,g.tint,17,0.09)
	g.sound("shot",-19)

func attack(g):
	var burst=g.buffs[2]>0
	shoot(g,burst)
	if burst:
		rounds=2
		gap=minf(0.065,g.attack_time/3.1)
		delay=gap

func advance(g,dt):
	delay-=dt
	if g.action_locked():rounds=0
	while rounds>0 and delay<=0:
		rounds-=1
		shoot(g,true)
		delay+=gap
	if wolf.is_empty():return
	wolf.life-=dt
	if wolf.life<=0.00001:
		wolf.clear()
		return
	wolf.rush=maxf(0,wolf.rush-dt)
	wolf.pose=maxf(0,wolf.pose-dt)
	wolf.cd=maxf(0,wolf.cd-dt)
	var e=g.nearest(wolf.p)
	var speed=1.5 if wolf.rush>0 else 1.0
	var goal=g.player+Vector2(-48*g.facing,23) if e==null else e.p+e.p.direction_to(g.player)*(e.r+14)
	var facing_point=e.p if e!=null else goal
	if absf(facing_point.x-wolf.p.x)>1:wolf.face=signf(facing_point.x-wolf.p.x)
	wolf.p=wolf.p.move_toward(g.clamp_pos(goal,18),375*speed*dt)
	if e==null or wolf.p.distance_to(e.p)>e.r+31 or wolf.cd>0:return
	wolf.cd=0.46/speed
	wolf.pose=0.19
	wolf.face=1 if e.p.x>=wolf.p.x else -1
	g.strike(e,g.attack_power()*1.2*summon_scale(g))
	if g.buffs[2]>0:g.strike(e,g.skill_power()*0.45*summon_scale(g),g.Damage.ARTS)
	hit_flash(g,e)

func intercept(g,b,previous):
	if wolf.is_empty() or crossing(previous,b.p,wolf.p,20+b.r)>1:return false
	wolf.hp-=maxi(1,roundi(b.power))
	g.add_effect("burst",wolf.p,g.tint,26,0.19)
	if wolf.hp<=0:wolf.clear()
	return true
