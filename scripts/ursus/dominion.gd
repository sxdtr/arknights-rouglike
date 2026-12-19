extends "res://scripts/ursus/base.gd"

const REACH=2.22*STEP
const RADIUS=STEP*0.68
const SIDES=[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
var tiles=[]
var spread_wait=0.0
var fallen=false

func _init():
	progress_limit=2
	durations=[10.0,10.0,12.0]

# A floor checkpoint contains the first-use timer only inside the current
# floor. Like Haruka, walking through a door must not reset the second use.
func begin_floor(g):
	progress=0
	g.buffs[1]=0.0

func enter(_g):
	tiles.clear()
	spread_wait=0.0

func valid_timers(values):
	return super.valid_timers(values) and (values[1]==0 or progress==1)

func reason(_g,i):return "本层常驻" if i==1 and progress==2 else ""
func enhanced(g):return progress==2 or g.buffs[1]>0
func radius(g):return STEP*3.85 if g.buffs[2]>0 else (STEP*3.18 if enhanced(g) else REACH)
func rate(g,value):
	return value+(0.8 if g.buffs[0]>0 else 0.0)+(0.30 if progress==2 else 0.0)+(0.4 if g.buffs[2]>0 else 0.0)
func power_bonus(g):return (0.75 if enhanced(g) else 0.0)+(1.0 if g.buffs[2]>0 else 0.0)
func label(_g):return ["领域  +%d"%tiles.size(),"本层常驻" if progress==2 else "受戮 %d / 2"%progress]

func inside(g,p,r):
	if p.distance_squared_to(g.player)<=(radius(g)+r)**2:return true
	if g.buffs[2]>0:
		for tile in tiles:
			if tile.distance_squared_to(p)<=(RADIUS+r)**2:return true
	return false

func cast(g,i):
	gesture=i
	start(g,i)
	if i==0:
		for e in g.enemies:e.checked=false
	if i==1:
		progress+=1
		if progress==2:
			g.buffs[1]=0.0
			g.skill_cd[1]=0.0
	signal_fx(g,"breach",g.player,radius(g),0.68,0,i)
	if i==2:signal_fx(g,"spires",g.player,60,0.53,0,2)

func finish(_g,i):
	if i==2:tiles.clear()

func attack(g):
	gesture=-1
	var deep=g.buffs[2]>0
	var mode=2 if deep else int(enhanced(g))
	var cut=signal_fx(g,"rift",g.player,radius(g),minf(0.46,g.attack_time+0.15),g.aim.angle(),mode)
	cut.halt=g.buffs[0]>0
	for e in g.enemies:
		if e.hp>0 and inside(g,e.p,e.r):
			g.strike(e,g.attack_power())
			signal_fx(g,"thorn",e.p,30,0.28,g.aim.angle(),mode)
	for c in g.crates.duplicate():
		if inside(g,c,22):g.break_box(c)
	g.sound("slash",-18)

func spread(g,origin):
	spread_wait=0.5
	var points=[]
	for dir in SIDES:
		var p=g.clamp_pos(origin+dir*STEP,20)
		if not tiles.any(func(q):return q.distance_to(p)<STEP*0.42):
			if tiles.size()>=48:tiles.pop_front()
			tiles.append(p)
		points.append(p)
		signal_fx(g,"spires",p,42,0.48,dir.angle(),1)
	for e in g.enemies:
		if e.hp<=0:continue
		if points.any(func(p):return p.distance_to(e.p)<=RADIUS+e.r):
			g.strike(e,g.skill_power()*0.8)
			signal_fx(g,"thorn",e.p,38,0.32,0,2)

func defend(g,loss,attacker):
	if g.buffs[2]>0 and spread_wait<=0 and attacker!=null:spread(g,attacker.p)
	if g.rng.randf()<0.5:
		signal_fx(g,"veil",g.player,53,0.34)
		g.add_effect("num",g.player+Vector2.UP*61,g.tint,16,0.38,"闪避")
		return 0
	return loss

func on_fall(g):
	if fallen:return
	fallen=true
	signal_fx(g,"rift",g.player,radius(g),0.4,0,2)
	for e in g.enemies:
		if e.hp<=0 or not inside(g,e.p,e.r):continue
		e.stun=maxf(e.stun,5.0*g.ctrl_scale())
		g.strike(e,g.skill_power()*5,g.Damage.ARTS)

func advance(g,dt):
	fallen=false
	spread_wait=maxf(0.0,spread_wait-dt)
	for e in g.enemies:
		if e.hp<=0:continue
		e.domain=inside(g,e.p,e.r)
		if not e.domain:
			e.ash_tick=1.0
			continue
		if g.buffs[0]>0 and not e.get("checked",false):
			e.checked=true
			slow(g,e,5.0)
			signal_fx(g,"veil",e.p,29,0.43,0,1)
		e.ash_tick=e.get("ash_tick",1.0)-dt
		while e.ash_tick<=0.00001 and e.hp>0:
			e.ash_tick+=1
			g.strike(e,g.attack_power()*0.13,g.Damage.ARTS)
