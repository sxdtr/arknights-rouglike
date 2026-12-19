extends "res://scripts/ursus/base.gd"

const CAP=9
const AMMO=27
const JUMP=3.25*STEP
var stacks=0
var store_time=0.0
var relays=[]

func _init():
	progress_limit=CAP
	# Slot 2 is an ammunition counter. The common timer loop leaves it
	# untouched until an energy is released, including across room changes.
	durations=[9.0,10.0,float(AMMO)]

func snapshot():
	var data=super.snapshot()
	data.merge({"stacks":stacks,"store":store_time})
	return data

func load_snapshot(s):
	if not super.load_snapshot(s) or not scalar(s,"store",2.0):return false
	if not s.get("stacks") is int or s.stacks<0 or s.stacks>9:return false
	stacks=s.stacks
	store_time=s.store
	return true

func valid_timers(values):
	return super.valid_timers(values) and values[2]==floorf(values[2]) and (stacks==0 or values[1]>0)

func enter(_g):relays.clear()
func finish(_g,i):
	if i==1:stacks=0

func power_bonus(_g):return stacks*0.15+(0.10 if progress>=3 else 0.0)
func rate(g,value):
	var speed=value+stacks*0.08+(0.15 if progress<3 else 0.0)
	if g.buffs[0]>0:speed+=1.0
	if g.buffs[2]>0:speed+=1.80
	return speed/0.83 if g.buffs[1]>0 else speed

func cancellable(i):return i==2
func cancel(g,i):
	if i!=2:return false
	g.buffs[2]=0.0
	signal_fx(g,"sealbreak",g.player,42,0.32,0,2)
	return true

func label(g):
	var status="弹药  %d"%int(g.buffs[2]) if g.buffs[2]>0 else ("血印  %d/9"%stacks if g.buffs[1]>0 else "转置  %d"%floori(progress/3.0))
	return ["蓄能  %d/9"%progress,status]

func cast(g,i):
	gesture=i
	start(g,i)
	if i==1:stacks=0
	signal_fx(g,"sealbreak",g.player,54+10*i,0.58,g.aim.angle(),i)

# Count the projectiles at launch, in order. A converted cluster uses the
# attack value before its own stack gain, then strengthens the next blade.
func spend_stack(g,n):
	if g.buffs[1]>0:stacks=mini(9,stacks+n)

func focus(g):
	var target=null
	var d=INF
	for e in g.enemies:
		if e.hp<=0 or e.get("inscribed",0)>0:continue
		var gap=e.p.distance_squared_to(g.player)
		if gap<d:
			d=gap
			target=e
	return target

func shard(g,e,n,order):
	var b=launch(g,e,g.attack_power()*n,g.Damage.ARTS,858)
	b.mode=n
	b.offset=order
	b.links=0
	spend_stack(g,n)
	return b

func attack(g):
	gesture=-1
	var e=focus(g)
	if e==null:
		# Waiting for a mark to fade does not spend the bank or a single round.
		if not g.crates.is_empty():
			var c=g.crates[0]
			for box in g.crates:
				if g.player.distance_squared_to(box)<g.player.distance_squared_to(c):c=box
			g.aim=g.player.direction_to(c)
			var empty=launch(g,null,g.attack_power(),g.Damage.ARTS,860)
			empty.mode=1
			empty.offset=0
			empty.links=0
			empty.crate=true
		else:
			signal_fx(g,"focus",g.player,35,0.24,0,0)
			g.motion.phase=1.0
		return
	g.aim=g.player.direction_to(e.p)
	if g.aim==Vector2.ZERO:g.aim=Vector2.RIGHT*g.facing
	if absf(g.aim.x)>0.025:g.facing=signf(g.aim.x)
	g.motion.direction=g.aim
	var stored=progress
	var mode=0
	if g.buffs[2]>0:
		mode=2
		var spent=mini(stored,int(g.buffs[2]))
		var b=shard(g,e,1,0)
		b.links=spent
		b.relay_power=b.power*1.65
		g.buffs[2]-=spent
		spend_stack(g,spent)
		progress-=spent
	else:
		var clusters=floori(stored/3.0)
		var remaining=stored%3
		for k in clusters:shard(g,e,3,k+1)
		shard(g,e,1,0)
		for k in remaining:shard(g,e,1,-1-k)
		progress=0
		if stored>0:mode=1
	store_time=0.0
	signal_fx(g,"rune_cut",g.player,51,0.23,g.aim.angle(),mode)
	g.sound("shot",-18)

func mark(g,e,n):
	if e.hp<=0:return
	if e.get("inscribed",0.0)<=0:
		e.etch_tick=1.0
		e.layers=0
	# Repeated ricochets on a lone foe may fill the mark, but cannot
	# postpone the next aimed volley indefinitely once it is full.
	if e.layers<3:e.inscribed=5.0
	e.layers=mini(3,e.layers+n)
	e.etch_power=g.hero[7]*0.35*g.difficulty.base_attack()*(1.0+g.stats[0])

func contact(g,b,e):
	if b.get("crate",false):return
	mark(g,e,b.mode)
	g.strike(e,b.power,b.kind)
	signal_fx(g,"ruby",e.p,36 if b.mode==3 else 24,0.32,b.v.angle(),b.mode)
	if b.links>0:
		relays.append({"p":e.p,"last":e,"left":b.links,"delay":0.25,"power":b.relay_power,"seen":[e]})

func next_target(g,r):
	var best=null
	var priority=INF
	for e in g.enemies:
		if e.hp<=0:continue
		var d=r.p.distance_to(e.p)
		if d>JUMP+e.r:continue
		if is_same(e,r.last):d+=JUMP*4.0
		elif r.seen.any(func(prev):return is_same(prev,e)):d+=JUMP*2.0
		if d<priority:
			best=e
			priority=d
	return best

func relay(g,r):
	if r.last.hp>0:r.p=r.last.p
	var e=next_target(g,r)
	if e==null:
		r.left=0
		return
	var f=signal_fx(g,"relay",e.p,35,0.31,0,r.left)
	f.source=r.p
	mark(g,e,1)
	g.strike(e,r.power,g.Damage.ARTS)
	signal_fx(g,"ruby",e.p,32,0.32,0,2)
	r.p=e.p
	r.last=e
	r.seen.append(e)
	r.left-=1
	r.delay+=0.25

func advance(g,dt):
	for e in g.enemies:
		if e.hp<=0 or e.get("inscribed",0.0)<=0:continue
		e.etch_tick-=minf(dt,e.inscribed)
		e.inscribed=maxf(0.0,e.inscribed-dt)
		while e.etch_tick<=0.00001 and e.hp>0:
			e.etch_tick+=1.0
			g.strike(e,e.etch_power*e.layers,g.Damage.ARTS)
			signal_fx(g,"ruby",e.p,13,0.22,0,0)
	for j in range(relays.size()-1,-1,-1):
		var r=relays[j]
		r.delay-=dt
		while r.delay<=0.00001 and r.left>0:relay(g,r)
		if r.left<=0:relays.remove_at(j)
	if progress>=CAP or g.action_locked() or focus(g)!=null:
		store_time=0.0
		return
	store_time+=dt
	var interval=g.hero[8]/g.attack_rate()
	while store_time+0.000001>=interval and progress<CAP:
		store_time=maxf(store_time-interval,0.0)
		progress+=1
		if not g.enemies.is_empty():signal_fx(g,"focus",g.player,39,0.3,0,progress)
	if progress==CAP:store_time=0.0
