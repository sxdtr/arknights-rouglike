extends "res://scripts/ursus/base.gd"

# All three inputs are manual, including while the second skill is active.
# A prepared seal reacts to a hit without spending a second skill or cooldown.
var snow=false
var barrier=0
var guard_time=0.0
var spring=0.0
var weakness=0.0

func _init():
	durations=[0.0,15.0,10.0]
	progress_limit=1

func snapshot():
	var s=super.snapshot()
	s.merge({"snow":snow,"barrier":barrier,"guard":guard_time,"spring":spring,"weak":weakness})
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not s.get("snow") is bool:return false
	if not scalar(s,"guard",10.0) or not scalar(s,"spring",15.0) or not scalar(s,"weak",1.0) or s.weak>=1.0:return false
	if not s.get("barrier") is int or s.barrier<0 or s.barrier>12 or (s.guard>0)!=(s.barrier>0):return false
	snow=s.snow
	barrier=s.barrier
	guard_time=s.guard
	spring=s.spring
	weakness=s.weak
	return true

func reason(_g,i):return "已布印" if i==0 and progress else ""
func power_bonus(_g):return 1.2*spring/15.0
func rate(g,value):return value+(0.5 if g.buffs[1]>0 else 0.0)+(0.8 if g.buffs[2]>0 else 0.0)
func label(g):
	var first="屏障 %d"%barrier if barrier else ("雪印待发" if progress else "金枝弓")
	var second="春意 %.1f"%spring if spring>0 else ("雪箭就绪" if snow else ("春印待发" if g.buffs[2]>0 else "手动施放"))
	return [first,second]

func awaken(g):
	mend(g,g.attack_power()*0.8/125.0)
	for k in 3:
		if g.buffs[k]<=0:g.skill_cd[k]=maxf(0.0,g.skill_cd[k]-2.0)
	signal_fx(g,"sprout",g.player,47,0.6)

func cast(g,i):
	gesture=i
	start(g,i)
	snow=true
	if i==0:progress=1
	if i!=2 and g.buffs[2]>0:
		spring=15.0
		awaken(g)
	elif i==1:awaken(g)
	signal_fx(g,["seal","gust","boughs"][i],g.player,[49,68,83][i],0.73,0,i)

func defend(g,loss,attacker):
	if progress:
		progress=0
		barrier=clampi(ceili(g.attack_power()*2.5/50.0),1,12)
		guard_time=10.0
		if attacker!=null and attacker.hp>0:
			attacker.stun=maxf(attacker.stun,3.0*g.ctrl_scale())
			signal_fx(g,"leaf_hit",attacker.p,36,0.38,0,1)
		awaken(g)
		signal_fx(g,"seal",g.player,66,0.45,0,1)
	if attacker!=null and attacker.get("winter",0)>0:
		weakness+=loss*0.2
		var saved=floori(weakness+0.000001)
		weakness=maxf(0.0,weakness-saved)
		loss-=saved
	if barrier>0:
		var absorbed=mini(barrier,loss)
		barrier-=absorbed
		if barrier==0:guard_time=0.0
		loss-=absorbed
	return loss

func attack(g):
	gesture=-1
	var bloom=g.buffs[2]>0
	var foes=near(g,g.player)
	var power=g.skill_power()*2.20 if bloom else g.attack_power()
	var marked=snow
	if not foes.is_empty():snow=false
	else:foes=[null]
	for e in foes.slice(0,4 if bloom else 1):
		var b=launch(g,e,power,g.Damage.PHYSICAL if bloom else g.Damage.ARTS,874)
		b.mode=2 if bloom else (1 if marked else 0)
		b.snow=marked
		if bloom and e!=null:b.path_length=maxf(0,b.p.distance_to(e.p)-e.r-b.r)
		b.winter_power=g.skill_power()*0.8
	g.sound("shot",-16)

func contact(g,b,e):
	var victims=near(g,e.p,STEP) if b.snow else [e]
	if b.snow:signal_fx(g,"gust",e.p,STEP,0.44,b.v.angle(),2)
	for victim in victims:
		if b.mode==2:victim.stun=maxf(victim.stun,0.5*g.ctrl_scale())
		if b.snow:
			# Preserve the current tick phase when several arrows land together.
			if victim.get("winter",0.0)<=0:victim.winter_tick=1.0
			victim.winter=6.0
			victim.winter_damage=b.winter_power
		g.strike(victim,b.power,b.kind)
		signal_fx(g,"leaf_hit",victim.p,30 if b.mode else 21,0.32,b.v.angle(),b.mode)

func advance(g,dt):
	spring=maxf(0.0,spring-dt)
	if guard_time>0:
		guard_time=maxf(0.0,guard_time-dt)
		barrier=mini(barrier,ceili(guard_time/10.0*clampi(ceili(g.attack_power()*2.5/50.0),1,12)))
	if g.buffs[2]>0:
		for i in 2:
			if g.buffs[i]<=0:g.skill_cd[i]=maxf(0.0,g.skill_cd[i]-dt)
	for e in g.enemies:
		if e.hp<=0 or e.get("winter",0)<=0:continue
		e.winter_tick-=minf(dt,e.winter)
		e.winter=maxf(0.0,e.winter-dt)
		while e.winter_tick<=0.00001 and e.hp>0:
			e.winter_tick+=1.0
			g.strike(e,e.winter_damage,g.Damage.ARTS)
			signal_fx(g,"leaf_hit",e.p,14,0.22,-PI/2,1)
