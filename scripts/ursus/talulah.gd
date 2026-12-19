extends "res://scripts/ursus/base.gd"

const EDGE=1.90*STEP
const FLARE=3.25*STEP
const BLAST=0.94*STEP
const EMBER=32.0
const CHANNEL=12.0
var stances=[]
var mitigation=0.0
var footprints=[]
var wave_clock=0.0
var wave_id=0

func _init():
	reserve(1,5)
	progress_limit=1
	durations=[0.0,0.0,CHANNEL]

func snapshot():
	var s=super.snapshot()
	s.merge({"stances":stances.duplicate(),"mitigation":mitigation,"wave":wave_clock})
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not scalar(s,"mitigation",1.0) or s.mitigation>=1.0 or not scalar(s,"wave",1.34):return false
	var stack=s.get("stances")
	if not stack is Array or stack.size()>5:return false
	for n in stack:
		if not n is float or not is_finite(n) or n<=0 or n>5:return false
	stances=stack.duplicate()
	mitigation=s.mitigation
	wave_clock=s.wave
	return true

func valid_timers(values):
	return super.valid_timers(values) and (values[2]>0 or wave_clock==0)

func enter(_g):
	footprints.clear()
	wave_id=0

func reason(g,i):
	if i==0:
		if g.buffs[2]>0:return "引导中"
		if near(g,g.player,FLARE).is_empty():return "距敌过远"
	return "已架剑" if i==1 and progress==1 else ""

func blocking(g):return g.buffs[2]>0
func cancellable(i):return i==2
func cancel(g,i):
	if i!=2:return false
	g.buffs[2]=0.0
	wave_clock=0.0
	signal_fx(g,"cinder",g.player,51,0.36)
	return true

func power_bonus(g):return stances.size()*0.60+(1.40 if g.buffs[2]>0 else 0.0)
func label(g):
	return ["架剑" if progress else "反击 %d/5"%charges[1],("过载" if g.buffs[2]<=6 else "引导") if blocking(g) else "攻防 %d 层"%stances.size()]

func threshold(e):return EMBER*(2 if e.boss>=0 else 1)

func scorch(g,e,power):
	if e.hp<=0:return
	var heat=g.damage_to(e,power,g.Damage.ARTS)*0.11
	g.strike(e,power,g.Damage.ARTS)
	if e.hp<=0 or e.get("ignited",0.0)>0:return
	e.heat=e.get("heat",0.0)+heat
	if e.heat<threshold(e):return
	e.heat=0.0
	e.ignited=10.0
	e.arts_down=maxf(e.arts_down,10.0)
	brand(g,e.p)
	signal_fx(g,"flare",e.p,56,0.44,0.0,2)
	g.strike(e,EMBER*7.0,g.Damage.TRUE)

func brand(g,p):
	for patch in footprints:
		if patch.p.distance_squared_to(p)<30*30:
			patch.life=3.0
			return
	if footprints.size()>=25:footprints.pop_front()
	footprints.append({"p":p,"life":3.0,"power":g.attack_power()*0.12})

func attack(g):
	var all=not stances.is_empty()
	var foes=sweep(g,EDGE,1 if all else 0)
	foes.sort_custom(func(a,b):return a.p.distance_squared_to(g.player)<b.p.distance_squared_to(g.player))
	for e in foes:
		scorch(g,e,g.attack_power())
		signal_fx(g,"cut",e.p,29,0.23,g.aim.angle(),0)
		if not all:break

func cast(g,i):
	gesture=i
	match i:
		0:
			var target=near(g,g.player,FLARE).front()
			var spot=target.p
			var power=g.skill_power()*6
			var victims=near(g,spot,STEP*1.12)
			for e in victims:
				e.fear=maxf(e.get("fear",0),3.0*g.ctrl_scale())
				scorch(g,e,power)
			signal_fx(g,"swing",g.player,minf(EDGE+22,g.player.distance_to(spot)+19),0.33,g.aim.angle(),2)
			signal_fx(g,"flare",spot,STEP*1.12,0.50,g.aim.angle(),1)
			g.sound("slash",-16)
		1:
			progress=1
			signal_fx(g,"guard",g.player,53,0.48,g.aim.angle())
		2:
			start(g,i)
			wave_clock=0.0
			signal_fx(g,"cinder",g.player,72,0.64,0.0,1)
			emit_wave(g,false)

func defend(g,loss,attacker):
	if progress:
		progress=0
		var e=attacker if attacker!=null and attacker.hp>0 else g.nearest(g.player)
		signal_fx(g,"guard",g.player,60,0.36,g.aim.angle(),1)
		if e!=null:
			var power=g.skill_power()*3.0
			signal_fx(g,"flare",e.p,BLAST,0.41,0.0,1)
			for enemy in near(g,e.p,BLAST):
				mend(g,g.damage_to(enemy,power,g.Damage.ARTS)*0.05/50.0)
				scorch(g,enemy,power)
		if stances.size()>=5:stances.pop_front()
		stances.append(5.0)
		# Carry 10% damage through ten single-pip hits instead of rounding it away.
		mitigation+=loss*0.90
	elif not stances.is_empty():
		mitigation+=loss*(1.0-1.0/(1.0+0.6*stances.size()))
	var absorbed=floori(mitigation+0.000001)
	mitigation=maxf(0.0,mitigation-absorbed)
	return maxi(0,loss-absorbed)

func emit_wave(g,over):
	var axis=g.aim
	var focus=g.nearest(g.player)
	if focus!=null and focus.p!=g.player:axis=g.player.direction_to(focus.p)
	var count=6 if over else 2
	wave_id+=1
	wave_clock=1.0 if over else 4.0/3.0
	# Clip parallel lanes against the field. A clipped lane must never
	# converge with its neighbour near a wall or fire from outside the room.
	var field=g.FIELD.grow(-1.0)
	for i in range(-count,count+1):
		var centre=g.player+axis.orthogonal()*i*STEP*0.76
		var t0=-2.6*STEP
		var t1=1500.0
		for d in 2:
			if absf(axis[d])<0.00001:
				if centre[d]<field.position[d] or centre[d]>field.end[d]:t1=t0-1.0
				continue
			var lo=(field.position[d]-centre[d])/axis[d]
			var hi=(field.end[d]-centre[d])/axis[d]
			t0=maxf(t0,minf(lo,hi))
			t1=minf(t1,maxf(lo,hi))
		if t1-t0<4.0:continue
		g.projectile(centre+axis*t0,axis,535.0,g.skill_power()*2.50,true,g.tint,11)
		var b=g.bullets.back()
		b.style="ursus"
		b.mode=int(over)
		b.age=0.0
		b.wave=wave_id
		b.life=3.1
	g.sound("shot",-16)

func contact(g,b,target):
	var p=target.p
	signal_fx(g,"nova",p,BLAST,0.39,b.v.angle(),b.mode)
	for e in near(g,p,BLAST):
		var value=b.power*(0.15 if e.get("wave",-1)==b.wave else 1.0)
		e.wave=b.wave
		if e.get("ignited",0.0)>0:g.strike(e,value,g.Damage.TRUE)
		else:scorch(g,e,value)

func advance(g,dt):
	for i in range(stances.size()-1,-1,-1):
		stances[i]-=dt
		if stances[i]<=0:stances.remove_at(i)
	if g.buffs[2]>0:
		wave_clock-=dt
		if wave_clock<=0.00001 and not g.action_locked():emit_wave(g,g.buffs[2]<=CHANNEL*0.5)
		wave_clock=maxf(wave_clock,0)
	else:wave_clock=0.0
	for i in range(footprints.size()-1,-1,-1):
		footprints[i].life-=dt
		if footprints[i].life<=0:footprints.remove_at(i)
	for e in g.enemies:
		if e.hp<=0:continue
		if e.get("ignited",0.0)>0:
			e.ignited=maxf(0.0,e.ignited-dt)
			if e.ignited>5.0:brand(g,e.p)
		var fire=0.0
		for spot in footprints:
			if e.p.distance_squared_to(spot.p)<(25.0+e.r)**2:fire=maxf(fire,spot.power)
		if fire<=0:
			e.burn_clock=0.30
			continue
		e.burn_clock=e.get("burn_clock",0.30)-dt
		if e.burn_clock<=0.00001:
			e.burn_clock+=0.30
			scorch(g,e,fire)
