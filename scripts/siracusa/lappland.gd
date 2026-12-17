extends "res://scripts/siracusa/base.gd"

const AURA=1.6*STEP
const PACK=[1,3,4]
const DELAY=[0.46,0.39,0.50]
const HIT=[0.65,0.55,0.65]
const ORBIT_SPEED=0.42
var wolves=[]
var last=null
var chain=0

func _init():durations=[6.0,7.0,10.0]

# Only combat cadence crosses floors. Targets and positions belong to the old room.
func snapshot():
	var clocks=[]
	for w in wolves:clocks.append([w.mode,w.cd,w.alternate])
	return {"clocks":clocks}

func load_snapshot(data):
	if not data is Dictionary or not data.get("clocks") is Array:return false
	wolves.clear()
	for row in data.clocks:
		if not row is Array or row.size()!=3 or not row[0] is int or row[0] not in [0,1,2]:return false
		if not row[1] is float or not is_finite(row[1]) or row[1]<0 or row[1]>DELAY[row[0]]:return false
		if not row[2] is bool:return false
		wolves.append({"mode":row[0],"cd":row[1],"alternate":row[2]})
	return true

func valid_timers(values):
	if not super.valid_timers(values) or minf(values[1],values[2])>0:return false
	for i in 3:
		if wolves.filter(func(w):return w.mode==i).size()!=(PACK[i] if values[i]>0 else 0):return false
	return true

func place(g,w,n):
	w.slot=n
	w.p=g.player+Vector2.from_angle(2.45+TAU*n/PACK[w.mode])*42
	w.target=null
	w.caught=false
	w.face=g.facing
	if w.mode==1:
		w.trail=[]
		w.sample=0.0

func enter(g):
	last=null
	chain=0
	var count=[0,0,0]
	for w in wolves:
		place(g,w,count[w.mode])
		count[w.mode]+=1

func factor(e):
	chain=mini(chain+1,5) if is_same(e,last) else 0
	last=e
	return 1.0+0.06*chain

func power_bonus(g):return (0.25 if g.buffs[0]>0 else 0.0)+(0.30 if g.buffs[1]>0 else 0.0)

func shoulder(g):
	return g.player+Vector2(-g.facing*55,-61+sin(g.run_time*4)*4)

func attack(g):
	var b=fire(g,g.nearest(g.player),g.attack_power(),925)
	b.silent=g.buffs[0]>0
	b.launch_offset=shoulder(g)-g.player+Vector2(21*g.facing,4)
	g.sound("shot",-18)

func cast(g,i):
	if i>0:
		g.buffs[3-i]=0.0
		finish(g,3-i)
	start(g,i)
	for n in PACK[i]:
		var w={"mode":i,"cd":0.06*n,"alternate":false}
		place(g,w,n)
		wolves.append(w)

func finish(g,i):
	for w in wolves.duplicate():
		if w.mode!=i:continue
		g.add_effect("sir_return",w.p,g.tint,14,0.31)
		wolves.erase(w)

func pulse(g,i,_beat):
	if i!=2:return
	for w in wolves:
		if w.mode!=2:continue
		for e in near(g,w.p,AURA):
			slow(g,e,0.6)
			g.strike(e,g.skill_power()*0.55*summon_scale(g),g.Damage.ARTS)

# Stable quarter-turn slots stay with the wolf even when the U wolf expires.
func hunt_position(g,w,center):
	var angle=2.45+w.slot*TAU/PACK[2]+(durations[2]-g.buffs[2])*ORBIT_SPEED
	var direction=Vector2.from_angle(angle)
	# Shift the orbit a short distance in from walls instead of pinning
	# every outward-facing head to the same corner.
	var shift=(g.clamp_pos(center,STEP+5)-center)*0.5
	var span=Vector2.ONE*STEP-shift.abs()
	var goal=center+shift+direction*span
	for mate in wolves:
		if mate.mode!=2 or is_same(w,mate) or is_same(w.target,mate.target):continue
		var delta=goal-mate.p
		if delta.length_squared()<44*44:
			var normal=delta.normalized() if delta.length_squared()>1 else direction
			goal+=normal*(44-delta.length())*0.5
	return g.clamp_pos(center+(goal-center).limit_length(STEP+16),5)

func advance(g,dt):
	var pack=near(g,g.player)
	for n in wolves.size():
		var w=wolves[n]
		if w.mode==1:
			w.sample-=dt
			if w.sample<=0:
				w.sample+=0.045
				w.trail.push_front([w.p,w.face])
				if w.trail.size()>3:w.trail.pop_back()
		w.cd=maxf(0,w.cd-dt)
		if w.target==null or w.target.hp<=0:
			while not pack.is_empty() and pack[n%pack.size()].hp<=0:pack.remove_at(n%pack.size())
			w.target=null if pack.is_empty() else pack[n%pack.size()]
			w.caught=false
		var e=w.target
		var offset=Vector2.from_angle(w.slot*2.40+g.run_time*1.65)
		if e==null:
			var idle=hunt_position(g,w,g.player) if w.mode==2 else g.player+offset*50
			w.p=w.p.move_toward(idle,560*dt)
			continue
		var goal=g.player+Vector2(39*g.facing,-17) if w.mode==0 else e.p+offset*80
		if w.mode==2:
			goal=hunt_position(g,w,e.p)
			# Chase at full speed, easing only the final few pixels.
			if w.caught:goal=w.p.lerp(goal,1.0-exp(-19.0*dt))
		else:goal=g.clamp_pos(goal,16)
		w.p=w.p.move_toward(goal,600*dt)
		if absf(e.p.x-w.p.x)>9:w.face=signi(int(e.p.x-w.p.x))
		if w.mode==2:
			for other in near(g,w.p,AURA):slow(g,other,0.32)
			if w.p.distance_to(e.p)>STEP+e.r:continue
			if not w.caught:
				w.caught=true
				if e.boss<0:e.fear=0.62*g.ctrl_scale()
				else:slow(g,e,0.62)
		if w.cd>0:continue
		w.cd=DELAY[w.mode]
		w.alternate=not w.alternate
		if w.mode==1 and not w.alternate:slow(g,e,0.65)
		if g.buffs[0]>0:e.silence=maxf(e.silence,2.0*g.ctrl_scale())
		g.strike(e,g.skill_power()*HIT[w.mode]*summon_scale(g),g.Damage.ARTS)
		g.add_effect("sir_beam",e.p,Color("ff385d") if w.mode==2 else g.tint,3,0.16)
		g.fx.back().source=w.p+Vector2.UP*17
		g.fx.back().hunt=w.mode
		g.fx.back().side=1 if w.alternate else -1
