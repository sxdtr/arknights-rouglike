extends "res://scripts/sui_thrust.gd"

const SEED_LIFE=10.0
const ARMOR_BEAT=1.2
const RETURN_DISTANCE=STEP*2
const FIELD_RADIUS=STEP*1.5
const HARVEST_RADIUS=STEP*4
var radius=FIELD_RADIUS
var fields=[]
var irrigate=0.0
var pulses=0
var harvest=0.0
var harvest_hits=0
var occupied=false

func enter(g):
	thrusting=false
	radius=HARVEST_RADIUS if g.buffs[2]>0 else FIELD_RADIUS
	fields.clear()
	occupied=false
	irrigate=0.0
	if g.buffs[2]>0:plant(g)
	if blocking(g):plant(g,true)

func _init():
	reserve(0,3)

func begin_floor(g):
	# Healing beats already delivered are not replayed by a floor save.
	pulses=0 if g.buffs[1]<=0 else (1 if g.buffs[1]>1.5 else 2)
	harvest_hits=0
	harvest=0.0

func reason(g,i):
	if i==0 and g.hp*2>g.max_hp:return "半血可用"
	return ""

func blocking(g):
	return g.buffs[1]>0

func cancellable(i):return i==1

func cancel(g,i):
	if not cancellable(i):return false
	g.buffs[1]=0.0
	pulses=0
	return true

func plant(g,second=false):
	# Keep a harvest centered on its seed even beside a wall.
	var p=g.player if g.buffs[2]>0 else g.clamp_pos(g.player,FIELD_RADIUS)
	for field in fields:
		if field.second==second and field.p.distance_to(p)<STEP*0.65:
			field.life=SEED_LIFE
			return
	# A third healing pulse must not evict the last active harvest.
	if fields.size()>=3:
		var oldest=0
		if second and g.buffs[2]>0:
			var previous=fields.find_custom(func(bed):return bed.second)
			if previous>=0:oldest=previous
		fields.remove_at(oldest)
	var bed={"p":p,"life":SEED_LIFE,"second":second}
	fields.append(bed)
	g.add_effect("sow",p,g.tint,field_radius(bed),0.45)

func field_radius(bed):
	return FIELD_RADIUS if bed.second else radius

func field_at(p):
	var ordinary=null
	for field in fields:
		var r=field_radius(field)
		if p.distance_squared_to(field.p)>r*r:continue
		# Only one field can affect this point, irrespective of cast order.
		if r==HARVEST_RADIUS:return field
		ordinary=field
	return ordinary

func nourish(g,second=false):
	g.regen(1)
	plant(g,second)
	g.add_effect("rice_heal",g.player,g.tint,40,0.64)
	g.sound("heal",-15)

func cast(g,i):
	thrusting=false
	match i:
		0:nourish(g)
		1:
			g.buffs[1]=3.0
			pulses=1
			nourish(g,true)
		2:
			g.buffs[2]=10.0
			radius=HARVEST_RADIUS
			harvest_hits=0
			harvest=0.0
			plant(g)

func power_bonus(g):
	return (0.75 if occupied else 0.5) if g.buffs[2]>0 else 0.0

func rate(g,value):
	return value+(0.25 if occupied and g.buffs[2]>0 else 0.0)

func attack(g):
	var hit=thrust(g,g.Damage.PHYSICAL,g.buffs[2]>0)
	if g.buffs[2]>0 and hit:
		harvest_hits+=1
		if harvest_hits>=3 and harvest<=0:
			harvest_hits=0
			harvest=3.0
			nourish(g)

func advance(g,dt):
	if g.buffs[2]<=0:radius=FIELD_RADIUS
	harvest=maxf(0,harvest-dt)
	while pulses>0 and pulses<3 and g.buffs[1]<=3.0-1.5*pulses+0.00001:
		pulses+=1
		nourish(g,true)
	for field in fields:field.life-=dt
	for n in range(fields.size()-1,-1,-1):
		if fields[n].life<=0:fields.remove_at(n)
	var active=field_at(g.player)
	if active!=null:
		var accelerated=blocking(g) and field_radius(active)==FIELD_RADIUS
		irrigate+=dt*(1.5 if accelerated else 1.0)
		if irrigate>=ARMOR_BEAT-0.00001:
			irrigate-=ARMOR_BEAT
			if g.armor<g.max_armor:restore_armor(g,1)
	occupied=false
	for e in g.enemies:
		if e.hp<=0:continue
		if g.buffs[2]<=0:
			e.erase("sown")
			continue
		var bed=field_at(e.p)
		if bed!=null and not bed.second:
			occupied=true
			e.sown=e.p
		elif e.has("sown") and e.p.distance_to(e.sown)>=RETURN_DISTANCE:
			if e.boss>=0:e.slow=maxf(e.slow,1.5*g.ctrl_scale())
			else:
				link(g,e.p,e.sown,g.tint)
				e.p=g.clamp_pos(e.sown,e.r)
				e.push=Vector2.ZERO
			g.add_effect("sow",e.p,g.tint,55,0.3)
			e.erase("sown")

func label(g):
	return ["播种","丰收" if occupied else ("田中" if field_at(g.player)!=null else str(fields.size())+" / 3")]
