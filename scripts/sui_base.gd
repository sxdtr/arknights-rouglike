extends RefCounted

# One instance per run. Keep permanent resources separate from room actors.
const D=preload("res://scripts/data.gd")
const STEP=D.BODY
var capacity={}
var charges={}
var progress=0
var progress_limit=0

func number_pos(enemy,clock:float) -> Vector2:
	# Simultaneous spirit and stone strikes can share a target.
	# Fan out each batch until the previous labels have risen by one row.
	var slot=0
	if clock-enemy.get("sui_hit_time",-1.0)<0.25:
		slot=(enemy.sui_hit_slot+1)%9
	enemy.sui_hit_time=clock
	enemy.sui_hit_slot=slot
	return enemy.p+Vector2([0,-38,38][slot%3],-58-27*floori(slot/3.0))

func reserve(i,limit):
	capacity[i]=limit
	charges[i]=limit

func cancel_sequence():pass

func snapshot():
	return {"charges":charges.duplicate(),"progress":progress}

func load_snapshot(record):
	if not record is Dictionary:return false
	var counters=record.get("charges")
	var amount=record.get("progress")
	if not amount is int or amount<0 or amount>progress_limit:return false
	if not counters is Dictionary or counters.size()!=capacity.size():return false
	for i in capacity:
		var n=counters.get(i)
		if not n is int or n<0 or n>capacity[i]:return false
	charges=counters.duplicate()
	progress=amount
	return true

func available(i):
	return charges.get(i,0)>0

func spend(g,i):
	# The oldest missing charge owns the timer. Further uses never restart it.
	if capacity.has(i):
		charges[i]-=1
		if g.skill_cd[i]>0:return
	g.skill_cd[i]=g.hero[9][i][1]/g.haste_scale()

func refill(g):
	for i in capacity:
		if charges[i]<capacity[i] and g.skill_cd[i]<=0:
			charges[i]+=1
			if charges[i]<capacity[i]:g.skill_cd[i]=g.hero[9][i][1]/g.haste_scale()

func tick(g,dt):
	refill(g)
	if g.hp>0:advance(g,dt)

func begin_floor(_g):pass
func enter(_g):pass
func advance(_g,_dt):pass
func reason(_g,_i):return ""
func blocking(_g):return false
func automatic(_i):return false
func cancellable(_i):return false
func cancel(_g,_i):return false
func power_bonus(_g):return 0.0
func rate(_g,value):return value
func defend(_g,loss,_attacker):return loss
func label(_g):return []
func on_kill(_g):pass

func near(g,center,radius=INF):
	var result=[]
	for e in g.enemies:
		if e.hp>0 and center.distance_to(e.p)<=radius+e.r:result.append(e)
	result.sort_custom(func(a,b):return center.distance_squared_to(a.p)<center.distance_squared_to(b.p))
	return result

func in_cone(g,p,r,reach):
	var v=p-g.player
	return v.length()<=reach+r and (v.is_zero_approx() or v.normalized().dot(g.aim)>=0.36)

func shot(g,style):
	g.projectile(g.player,g.aim,780,g.attack_power(),true,g.tint,8)
	g.bullets.back().style=style
	g.sound("shot",-16)

func restore_armor(g,n):
	if not g.can_restore_armor():return
	g.armor=mini(g.max_armor,g.armor+n)
	if g.armor==g.max_armor:g.armor_wait=0.0
	g.add_effect("ring",g.player,Color.SKY_BLUE,55,0.31)

func link(g,from,to,color):
	g.add_effect("sui_link",to,color,12,0.23)
	g.fx.back().source=from
