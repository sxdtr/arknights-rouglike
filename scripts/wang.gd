extends "res://scripts/sui_base.gd"

const SPACING=42.0
const AMMO=20
const OPENING=0.50
const FADE=0.46
const PERIOD=0.65
const DURATION=OPENING+PERIOD*(AMMO/4-1)
const SEAL_TIME=0.24
const PAIR_TRIGGER=22.0+STEP*0.5
const BOARD_TRIGGER=54.0
const LINE=STEP*3.0
const BLAST_RADIUS=STEP*2.6
var stones=[]
var serial=0
var ammo=0
var wait=0.0
var board_age=0.0
var fade_left=0.0
var origin=Vector2.ZERO

func _init():
	progress_limit=8

func begin_floor(g):
	if ammo>0:close(g)

func enter(g):
	stones.clear()
	if ammo>0:close(g)
	fade_left=0.0
	board_age=0.0

func reason(g,_i):
	return "无目标" if g.nearest(g.player)==null else ""

func blocking(g):
	return g.buffs[2]>0

func close(g):
	if ammo>0 and board_age>=OPENING:fade_left=FADE
	progress=mini(progress_limit,progress+ammo)
	ammo=0
	wait=0.0
	g.buffs[2]=0.0

func cancellable(i):return i==2

func cancel(g,i):
	if not cancellable(i):return false
	close(g)
	return true

func attack(g):
	shot(g,"go_stone")
	g.bullets.back().kind=g.Damage.PHYSICAL
	g.add_effect("go_gate",g.player+g.aim*32+Vector2.UP*9,g.tint,14,0.24,"",g.aim.angle())

func cast(g,i):
	if i==2:
		g.buffs[2]=DURATION
		ammo=AMMO
		wait=OPENING
		origin=g.player
		board_age=0.0
		fade_left=0.0
	else:
		var extra=mini(1,progress)
		progress-=extra
		place(g,i,2+extra)

func play_wave(g):
	if g.action_locked() or g.nearest(g.player)==null:return
	place(g,2,4)
	ammo-=4
	wait+=PERIOD
	if ammo<=0:close(g)

func place(g,style,count):
	var target=g.nearest(g.player)
	# Paired skills align with the nearest neighbour. The ultimate selects
	# the four grid intersections around the target when each wave starts.
	var axis=g.player.direction_to(target.p)
	if axis.is_zero_approx():axis=Vector2.RIGHT
	var neighbours=near(g,target.p,LINE)
	if neighbours.size()>1:
		var other=neighbours[1]
		if not target.p.is_equal_approx(other.p):axis=target.p.direction_to(other.p)
	var positions=[]
	var target_pos=target.p
	if style==2:
		target_pos=g.CENTER+((target.p-g.CENTER)/SPACING).round()*SPACING
		var limits=(g.FIELD.size*0.5/SPACING-Vector2.ONE*0.5).floor()*SPACING
		target_pos=target_pos.clamp(g.CENTER-limits,g.CENTER+limits)
	for j in count:
		var offset=axis*((j-(count-1)*0.5)*SPACING)
		if style==2:offset=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)][j]*SPACING*0.5
		positions.append(offset)
	for offset in positions:
		target_pos=g.clamp_pos(target_pos+offset,14)-offset
	serial+=1
	# Linked stones inherit the line strength at placement. Triggering one
	# cannot retroactively weaken its neighbours, including delayed damage.
	var amount=g.skill_power()*[1.15,3.40,1.85][style]*(1.0+0.10*(count-1))
	for j in count:
		var pos=target_pos+positions[j]
		stones.append({"p":pos,"axis":axis,"style":style,"group":serial,"index":j,
			"delay":SEAL_TIME+0.045*j,"life":7.0,"power":amount,"count":count})
	g.sound("step",-15)

func trigger(g,s,victim):
	var p=s.p
	var ignore=0.12*(s.count-1)
	var reach=[30.0,LINE,BLAST_RADIUS][s.style]
	g.add_effect("go_hit",p,g.tint,reach,0.35,"",s.axis.angle())
	var impact=g.fx.back()
	impact.style=s.style
	impact.index=s.index
	impact.hits=[]
	match s.style:
		0:
			victim.slow=maxf(victim.slow,4.0*g.ctrl_scale())
			impact.hits.append(victim.p)
			# Paired hits refresh a single drain instead of stacking dots.
			victim.drain_left=4
			if victim.get("drain_wait",0.0)<=0:victim.drain_wait=1.0
			victim.drain_power=s.power
			victim.drain_ignore=ignore
		1:
			for e in g.enemies:
				if e.hp<=0:continue
				var point=Geometry2D.get_closest_point_to_segment(e.p,p-s.axis*LINE,p+s.axis*LINE)
				if point.distance_to(e.p)>16+e.r:continue
				impact.hits.append(e.p)
				e.go_slow=maxf(e.get("go_slow",0.0),4.0*g.ctrl_scale())
				g.strike(e,s.power,g.Damage.ARTS,0,0,ignore)
		2:
			for e in near(g,p,reach):
				impact.hits.append(e.p)
				g.strike(e,s.power,g.Damage.ARTS,0,0,ignore)

func advance(g,dt):
	fade_left=maxf(0,fade_left-dt)
	if ammo>0:
		board_age+=dt
		wait-=dt
		if wait<=0.00001 and not g.room.cleared:play_wave(g)
		if ammo>0 and (not blocking(g) or g.room.cleared):close(g)
	for e in g.enemies:
		if e.get("go_slow",0)>0:e.go_slow=maxf(0.0,e.go_slow-dt)
		if e.get("drain_left",0)<=0 or e.hp<=0:continue
		e.drain_wait-=dt
		while e.drain_wait<=0.00001 and e.drain_left>0:
			e.drain_wait+=1.0
			e.drain_left-=1
			g.strike(e,e.drain_power,g.Damage.ARTS,0,0,e.drain_ignore)
			g.add_effect("go_hit",e.p,g.tint,28,0.20)
			g.fx.back().style=0
		if e.drain_left==0:e.drain_wait=0.0
	for n in range(stones.size()-1,-1,-1):
		var s=stones[n]
		s.life-=dt
		s.delay-=dt
		if s.life<=0.0:
			stones.remove_at(n)
			continue
		if s.delay>0:continue
		var victim=contact(g,s)
		if victim!=null:
			trigger(g,s,victim)
			stones.remove_at(n)

# A smaller enemy just outside the circle must not hide a larger hitbox.
func contact(g,s):
	var radius=BOARD_TRIGGER if s.style==2 else PAIR_TRIGGER
	var closest=null
	var best=INF
	for e in g.enemies:
		if e.hp<=0:continue
		var distance=s.p.distance_squared_to(e.p)
		var reach=radius+e.r
		if distance<best and distance<=reach*reach:
			closest=e
			best=distance
	return closest

func label(g):
	return ["天下劫",str(ammo)+" / 20"] if blocking(g) else ["余子",str(progress)+" / 8"]
