extends "res://scripts/iberia/base.gd"

const RAIN=STEP*2.1
const RANGE_LIMIT=STEP*8.0
const RESCUE=12.0
const AMMO=8
var immunity={}
var alerted={}
var emergency=0.0
var tending=0.0
var rain_at=Vector2.ZERO

func _init():
	reserve(1,2)
	durations=[5.0,0.0,float(AMMO)]

func snapshot():
	var s=super.snapshot()
	s.emergency=emergency
	s.tending=tending
	return s

func load_snapshot(record):
	if not super.load_snapshot(record) or not scalar(record,"emergency",RESCUE) or not scalar(record,"tending",8.0):return false
	emergency=record.emergency
	tending=record.tending
	return true

func valid_timers(timers):
	return super.valid_timers(timers) and timers[0]==0 and floorf(timers[2])==timers[2]

func enter(g):
	immunity.clear()
	alerted.clear()
	g.buffs[0]=0.0

func begin_floor(g):enter(g)
func label(g):
	if g.buffs[2]>0:return ["灯火不灭","灯火  %d / 8"%g.buffs[2]]
	return ["应急处理","就绪" if emergency<=0 else "%.1f 秒"%emergency]

func power_bonus(g):return 0.55 if g.buffs[2]>0 else 0.0
func rate(g,value):return value+(0.30 if g.buffs[2]>0 else 0.0)
func cancellable(i):return i==2
func cancel(g,i):
	if i!=2:return false
	g.buffs[2]=0.0
	return true

func resist(ally):return immunity.get(ally.seat,0.0)>0
func sick(ally):
	return ally.player_stun>0 or ally.freeze_left>0 or ally.chill_left>0 or ally.slow_time>0 or ally.burn_left>0

func clean(ally):
	ally.freeze_left=0.0
	ally.chill_left=0.0
	ally.slow_time=0.0
	ally.burn_left=0.0
	ally.burn_tick=0.0
	ally.player_stun=0.0
	ally.knockback=Vector2.ZERO
	alerted[ally.seat]=false

func treat(g,ally,power,cleanse=false,ray=true):
	if ally.hp<=0:return
	if cleanse:clean(ally)
	heal(g,ally,power/44.0)
	immunity[ally.seat]=6.0 if ally.hp>ally.max_hp*0.75 else 4.0
	if ray:
		var shot=flash(g,"stream",ally.player,34,0.53,0.0,int(cleanse))
		shot.source=g.player+Vector2(g.facing*20,-31)
	flash(g,"water",ally.player,44,0.72,0.0,int(cleanse))

func attack(g):
	missile(g,g.nearest(g.player),g.attack_power(),g.Damage.ARTS,790.0,2 if g.buffs[2]>0 else 1)
	g.sound("shot",-21)

func contact(g,b,e):
	g.strike(e,b.power,b.kind)
	flash(g,"splash",b.p+Vector2.UP*14,24,0.29,b.v.angle(),b.mode)

func cast(g,i):
	var team=patients(g,RANGE_LIMIT)
	match i:
		0:
			start(g,0)
			rain_at=g.player if team.is_empty() else team.front().player
			var rain=flash(g,"stream",rain_at,42,0.44)
			rain.source=g.player+Vector2(g.facing*16,-30)
		1:
			# spend() has already removed the first charge.
			var full=charges[1]==1
			if full:
				charges[1]=0
				team=by_condition(team)
				if g.action_locked():
					team.erase(g)
					team.push_front(g)
			for ally in team.slice(0,3):
				treat(g,ally,g.skill_power()*2.6,full)
			g.sound("heal",-13)
		2:
			start(g,2)
			flash(g,"beacon",g.player,73,0.72)
			tending=0.0

# Keep the health-priority order within each group, including equal-HP ties.
func by_condition(team):
	var urgent=[]
	var others=[]
	for ally in team:
		if sick(ally):urgent.append(ally)
		else:others.append(ally)
	return urgent+others

func pulse(g,i,_beat):
	if i!=0:return
	for ally in g.combatants():
		var delta=(ally.player-rain_at).abs()
		if maxf(delta.x,delta.y)<=RAIN:treat(g,ally,g.skill_power()*0.55,false,false)

func window(g,dt):
	# The third meter counts dispels, never seconds.
	if g.buffs[0]<=0:return
	var remain=g.buffs[0]
	for n in range(1+floori(5.0-remain+0.00001),1+floori(5.0-maxf(0.0,remain-dt)+0.00001)):
		pulse(g,0,n)

func advance(g,dt):
	for id in immunity:
		immunity[id]=maxf(0.0,immunity[id]-dt)
	emergency=maxf(0.0,emergency-dt)
	tending=maxf(0.0,tending-dt)
	var targets=patients(g,RANGE_LIMIT)
	for ally in targets:
		var unusual=sick(ally)
		if unusual and not alerted.get(ally.seat,false) and emergency<=0:
			treat(g,ally,g.attack_power()*0.80)
			emergency=RESCUE
		alerted[ally.seat]=unusual
	if tending>0.00001:return
	var lit=g.buffs[2]>0
	if lit:targets=by_condition(targets)
	for ally in targets:
		var use=lit and sick(ally)
		if not use and (ally.hp>=ally.max_hp or g.action_locked()):continue
		tending=2.4/g.attack_rate()
		treat(g,ally,g.attack_power()*(2.0*g.skill_dmg_scale() if use else 1.0),use)
		if use:
			g.buffs[2]-=1.0
			g.sound("heal",-15)
		return
