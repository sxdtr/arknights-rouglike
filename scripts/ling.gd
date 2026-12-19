extends "res://scripts/sui_summons.gd"

const FUSION_TIME=0.80
const PULSE_RANGE=STEP*1.65
const SWEEP_RADIUS=108.0
const SWEEP_DOT=-0.25
var merging=0.0
var center=Vector2.ZERO
var next_pulse=-1.0
var split=[]

func _init():
	reserve(1,2)

const HOME={"qingping":Vector2(62,24),"xiaoyao":Vector2(-64,12),"xianjing":Vector2(0,-70)}
const LIVES={"qingping":14.0,"xiaoyao":9.0,"xianjing":10.0}

func snapshot():
	var record=super.snapshot()
	record.dragons={}
	for s in spirits:record.dragons[s.kind]=[s.life,s.cd]
	record.merge=merging
	record.pulse=next_pulse
	return record

func load_snapshot(record):
	if not super.load_snapshot(record) or not record.get("dragons") is Dictionary:return false
	var merge=record.get("merge")
	var pulse=record.get("pulse")
	if not merge is float or not is_finite(merge) or merge<0 or merge>FUSION_TIME:return false
	if not pulse is float or not is_finite(pulse) or (pulse<0 and pulse!=-1.0) or pulse>0.50001:return false
	merging=merge
	next_pulse=pulse
	for kind in record.dragons:
		var times=record.dragons[kind]
		if not LIVES.has(kind) or not times is Array or times.size()!=2:return false
		for value in times:
			if not value is float or not is_finite(value) or value<0:return false
		if times[0]<=0 or times[0]>LIVES[kind] or times[1]>0.72:return false
		spirits.append({"kind":kind,"life":times[0],"cd":times[1]})
	return not (merge>0 and record.dragons.has("xianjing"))

func enter(g):
	# Positions and target references are local. Carry only lifetimes and beats.
	var active=spirits
	spirits=[]
	for old in active:
		var s=spirit(g,old.kind,g.player+HOME[old.kind],old.life)
		s.cd=old.cd
		spirits.append(s)
	if merging>0:place_pair(g)

func place_pair(g):
	var foe=g.nearest(g.player)
	var front=g.clamp_pos(g.player+g.aim*76,32)
	center=g.clamp_pos(g.player.move_toward(foe.p,130) if foe!=null else front,35)
	split=[g.clamp_pos(center-g.aim.orthogonal()*64,23),g.clamp_pos(center+g.aim.orthogonal()*64,23)]
	g.add_effect("whirlpool",center,g.tint,PULSE_RANGE,merging)

func call_dragon(g,kind,pos,ttl):
	for s in spirits:
		if s.kind==kind:
			s.life=ttl
			return
	spirits.append(spirit(g,kind,pos,ttl))
	g.add_effect("whirlpool",pos,g.tint,51,0.36)

func attack(g):
	shot(g,"lantern")

func power_bonus(g):
	return (0.30 if g.buffs[0]>0 else 0.0)+(0.50 if g.buffs[2]>0 else 0.0)

func rate(g,value):
	return value+(0.35 if g.buffs[0]>0 else 0.0)

func defend(g,loss,_attacker):
	return maxi(1,loss-1) if g.buffs[2]>0 else loss

func cast(g,i):
	var front=g.clamp_pos(g.player+g.aim*76,32)
	match i:
		0:
			g.buffs[0]=10.0
			call_dragon(g,"qingping",front,14.0)
			g.add_effect("toast_gold",g.player,g.GOLD,72,0.52)
		1:
			call_dragon(g,"xiaoyao",g.clamp_pos(g.player+g.aim.orthogonal()*66,28),9.0)
			var splashes=[]
			bind(g,g.player,g.skill_power()*1.55,splashes,Vector2(g.facing*12,-12))
			for s in spirits:
				bind(g,s.p,g.skill_power()*1.55*summon_scale(g),splashes,Vector2(s.face*15,-14))
		2:
			g.buffs[2]=10.0
			merging=FUSION_TIME
			next_pulse=0.5
			place_pair(g)

func bind(g,source,power,splashes,offset):
	g.add_effect("azure_cast",source+offset,g.tint,32,0.33)
	for e in near(g,source,STEP*9).slice(0,2):
		e.bind=2.0*g.ctrl_scale()
		e.push=Vector2.ZERO
		var p=e.p+Vector2.UP*9
		g.add_effect("azure_stroke",p,g.tint,14,0.30)
		g.fx.back().source=source+offset
		g.fx.back().side=1 if source.y<e.p.y else -1
		# Several dragons can hit one target. Show every brush path, but
		# composite a single ink bloom so the cyan core stays readable.
		if not splashes.has(p):
			g.add_effect("azure_bloom",p,g.tint,e.r+22,0.63)
			splashes.append(p)
		g.strike(e,power,g.Damage.ARTS)

func bite(g,s,target):
	s.cd=0.72/(1.35 if g.buffs[0]>0 else 1.0)
	var power=g.attack_power()*summon_scale(g)
	match s.kind:
		"qingping":
			g.add_effect("ink_cut",target.p,g.tint,43,0.25,"",s.p.direction_to(target.p).angle())
			g.strike(target,power*0.86,g.Damage.ARTS if g.buffs[0]>0 else g.Damage.PHYSICAL)
		"xiaoyao":
			link(g,s.p,target.p,g.GOLD)
			g.strike(target,power*0.72,g.Damage.ARTS)
		"xianjing":
			s.swing_dir=s.p.direction_to(target.p)
			s.swing_face=signf(s.swing_dir.x) if absf(s.swing_dir.x)>0.001 else s.face
			g.add_effect("dragon_arc",s.p,g.tint,SWEEP_RADIUS,s.pose,"",s.swing_dir.angle())
			var arc=g.fx.back()
			arc.sweep_face=s.swing_face
			arc.half_span=acos(SWEEP_DOT)
			for e in near(g,s.p,SWEEP_RADIUS):
				if s.p.direction_to(e.p).dot(s.swing_dir)>=SWEEP_DOT:
					g.strike(e,power*1.05,g.Damage.ARTS)

func advance(g,dt):
	for e in g.enemies:
		if g.squad==null and e.get("bind",0)>0:e.bind=maxf(0.0,e.bind-dt)
	if next_pulse>=0:
		next_pulse-=dt
		if next_pulse<=0.00001:
			next_pulse+=0.5
			var power=g.skill_power()*0.2*summon_scale(g)
			for s in spirits:
				for e in near(g,s.p,PULSE_RANGE):g.strike(e,power,g.Damage.ARTS)
				g.add_effect("tide",s.p,g.tint,PULSE_RANGE,0.32)
		if g.buffs[2]<=0:next_pulse=-1.0
	animate(g,dt)
	if merging>0:
		merging-=dt
		if merging<=0.00001:
			merging=0.0
			split.clear()
			if g.buffs[2]>0:call_dragon(g,"xianjing",center,g.buffs[2])
			g.sound("bolt",-12)

func label(_g):
	return ["合体" if merging>0 else "召唤",str(spirits.size()+int(merging>0))+" / 3"]
