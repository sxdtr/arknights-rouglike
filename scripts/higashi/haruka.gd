extends "res://scripts/siracusa/base.gd"

# Healing and protection use fractional pips because the player has single-digit HP.
const PER_HP=300.0
const FIELD=4.6*STEP
const FESTIVAL=6.0*STEP
var bubbles=0
var healing=0.0
var ward=0.0

func _init():
	durations=[8.0,9.0,10.0]
	progress_limit=2

# Floor checkpoints are taken on entry. Normalize old saves here as well.
func begin_floor(g):
	progress=0
	g.buffs[1]=0.0
	trim_bubbles(g.buffs)

func snapshot():
	var data=super.snapshot()
	data.merge({"bubbles":bubbles,"healing":healing,"ward":ward})
	return data

func load_snapshot(data):
	if not super.load_snapshot(data):return false
	var n=data.get("bubbles")
	if not n is int or n<0 or n>2:return false
	for k in ["healing","ward"]:
		var value=data.get(k)
		if not value is float or not is_finite(value) or value<0 or value>=1:return false
	bubbles=n
	healing=data.healing
	ward=data.ward
	return true

func valid_timers(values):
	if not super.valid_timers(values):return false
	if progress!=1 and values[1]>0:return false
	if not duet(values) and bubbles>1:return false
	return bubbles==0 or active(values)

func duet(values):return values[1]>0 or progress==2
func active(values):return duet(values) or values[0]>0 or values[2]>0
func reason(_g,i):return "常驻" if i==1 and progress==2 else ""
func power_bonus(g):return (0.4 if progress==2 else 0.0)+(0.55 if g.buffs[2]>0 else 0.0)
func rate(g,value):return (value+(0.6 if g.buffs[0]>0 else 0.0))*(1.6 if g.buffs[2]>0 else 1.0)
func label(_g):return ["浮泡  %d"%bubbles,"本层常驻" if progress==2 else "栖萤 %d / 2"%progress]

func cast(g,i):
	start(g,i)
	if i==1:
		progress+=1
		if progress==2:
			g.buffs[1]=0.0
			g.skill_cd[1]=0.0
	bubbles=2 if duet(g.buffs) else 1
	g.add_effect("east_foam",g.player,g.tint,64,0.55)

func mend(g,amount):
	if g.hp==g.max_hp:return
	healing+=amount/PER_HP
	if healing>=1:
		g.regen(floori(healing))
		healing=fmod(healing,1.0)

func attack(g):
	var festival=g.buffs[2]>0
	var pair=duet(g.buffs)
	if active(g.buffs):
		# One healer in a solo squad. Convert the second protection target into a reserve bubble.
		bubbles=2 if pair else 1
		if g.nearest(g.player)!=null:mend(g,g.attack_power()*0.75)
	var targets=near(g,g.player,FESTIVAL if festival else FIELD)
	if pair and not targets.is_empty():
		for e in targets.slice(0,3):
			g.strike(e,g.skill_power()*0.75*2.0,g.Damage.ARTS)
			g.add_effect("east_koi",e.p,g.tint,34,0.40)
	else:
		fire(g,g.nearest(g.player),g.attack_power(),930)
	g.sound("shot",-20)

func hit_flash(g,e):
	g.add_effect("east_foam",e.p,g.tint,29,0.32)

func defend(g,loss,attacker):
	if bubbles==0:return loss
	var festival=g.buffs[2]>0
	if g.buffs[0]<=0:bubbles-=1
	ward+=loss*(0.6 if festival else 0.3)
	var prevented=floori(ward+0.000001)
	ward=maxf(0.0,ward-prevented)
	g.add_effect("east_foam",g.player,g.tint,58,0.4)
	mend(g,g.attack_power()*0.25)
	if festival and attacker!=null and attacker.hp>0:
		var seconds=(2.0 if attacker.boss>=0 else 4.0)
		attacker.stun=maxf(attacker.stun,seconds)
		attacker.float_left=seconds
		attacker.float_force=g.skill_power()*0.8
		attacker.float_tick=1.0
		attacker.push=Vector2.ZERO
	return loss-prevented

func trim_bubbles(values):
	if not active(values):bubbles=0
	elif not duet(values):bubbles=mini(bubbles,1)

func advance(g,dt):
	trim_bubbles(g.buffs)
	for e in g.enemies:
		if e.hp<=0 or e.get("float_left",0)<=0:continue
		e.float_tick-=minf(dt,e.float_left)
		e.float_left=maxf(0,e.float_left-dt)
		while e.float_tick<=0.00001 and e.hp>0:
			e.float_tick+=1
			g.strike(e,e.float_force,g.Damage.ARTS)
			hit_flash(g,e)
