extends "res://scripts/kazimierz/base.gd"

const REACH=STEP*2.12
const REST=STEP*1.86
const CARE=STEP*4.0
var primed=false

func _init():
	reserve(0,3)
	durations=[0.0,6.0,12.0]

func snapshot():
	var s=super.snapshot()
	s.primed=primed
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not s.get("primed") is bool:return false
	primed=s.primed
	return true

func valid_timers(timers):
	return super.valid_timers(timers) and (timers[1]==0 or timers[2]==0)

func label(_g):return ["光芒涌动","已蓄势" if primed else "%d / 3"%charges[0]]
func reason(g,i):
	if i==0:return "已蓄势" if primed else ""
	return "辉光生效" if stance(g)>0 else ""

func power_bonus(g):return 1.1 if stance(g)>0 else 0.0

func priority(g):
	var found=null
	var closest=INF
	for e in g.enemies:
		if e.hp<=0 or e.get("slumber",0)<=0:continue
		var d=g.player.distance_to(e.p)
		if d<closest and d<=REACH+e.r:
			found=e
			closest=d
	return g.nearest(g.player) if found==null else found

func inspire(g):
	for slot in [1,2]:
		if g.buffs[slot]<=0:g.skill_cd[slot]=maxf(0.0,g.skill_cd[slot]-0.40)

func defend(g,loss,_attacker):
	inspire(g)
	return prevent(loss,1.0-1.0/1.60) if g.buffs[2]>0 else loss

func cast(g,i):
	start(g,i)
	light(g,"bloom",g.player,[59,REST,112][i],0.62,g.aim.angle(),i)
	match i:
		0:primed=true
		1:
			for e in near(g,g.player,REST):
				if e.get("loft",0.0)>0:continue
				e.slumber=durations[1]*g.ctrl_scale()
				e.push=Vector2.ZERO
				e.walk=false

func pulse(g,i,_beat):
	if i!=1:return
	for ally in patients(g,CARE):recover(g,ally,0.20*g.skill_power(),1)

func tend(g,ratio,other):
	for ally in patients(g,CARE):
		if (other and ally==g) or ally.hp>=ally.max_hp:continue
		recover(g,ally,g.skill_power()*ratio,2 if other else 0)
		break

func attack(g):
	var mode=1 if primed else stance(g)
	var victims=slash(g,REACH,"crescent",mode,64)
	if victims.is_empty():return
	var e=victims[0]
	for target in victims:
		if target.get("slumber",0)>0:
			e=target
			break
	var mercy=1.40 if e.get("slumber",0)>0 else 1.0
	hit(g,e,(g.skill_power()*2.60 if primed else g.attack_power())*mercy)
	light(g,"blossom",e.p,40,0.34,g.aim.angle(),mode)
	inspire(g)
	if primed:
		primed=false
		tend(g,1.50,false)
	if g.buffs[2]>0:
		hit(g,e,g.skill_power()*mercy,g.Damage.ARTS)
		tend(g,1.0,true)
