extends "res://scripts/kazimierz/base.gd"

const REACH=STEP*2.10
const BAND=STEP*3.30
const LIMIT=26
const DASH_POINT=0.05
var stock=0
var perfect=false
var riposte=false
var allies=[]

func _init():
	durations=[0.0,10.0,8.0]

func snapshot():
	var s=super.snapshot()
	s.stock=stock
	s.perfect=perfect
	s.riposte=riposte
	return s

func load_snapshot(s):
	if not super.load_snapshot(s):return false
	if not s.get("stock") is int or s.stock<0 or s.stock>LIMIT:return false
	if not s.get("perfect") is bool or not s.get("riposte") is bool:return false
	stock=s.stock
	perfect=s.perfect
	riposte=s.riposte
	return true

func label(_g):return ["反击就绪" if riposte else ("必闪" if perfect else "红松骑士团"),"冲刺储备  %d"%stock]
func reason(_g,i):return "必闪待用" if i==0 and perfect else ""
func power_bonus(g):return 0.90 if g.buffs[2]>0 else 0.0
func rate(g,value):return value/0.70 if g.buffs[2]>0 else value

func supply(g,amount):
	stock=mini(LIMIT,stock+amount)
	discount(g)

func discount(g):
	# Redeem whole points only. Preserve the invulnerable travel time and
	# always leave a gap between dashes, even with high relic haste.
	var used=mini(stock,floori((g.dash_cd-0.20+0.000001)/DASH_POINT))
	if used<=0:return
	stock-=used
	g.dash_cd-=used*DASH_POINT

func dodge(g,ally,magic):
	if ally==g and perfect and not magic:
		perfect=false
	else:
		var chance=0.0
		if not magic:
			if g.Sui.KAZIMIERZ.has(ally.selected):chance=0.22
			if g.buffs[1]>0 and (ally==g or allies.has(ally.seat)):
				chance=1.0-(1.0-chance)*0.50
		if ally==g and g.buffs[2]>0:chance=maxf(chance,0.80)
		if chance<=0 or g.rng.randf()>=chance:return false
	if ally==g:riposte=true
	var streak=light(g,"evade",ally.player,61,0.38,ally.aim.angle(),int(g.buffs[2]>0))
	streak.counter=ally==g
	ally.add_effect("num",ally.player+Vector2(0,-66),g.tint,17,0.46,"闪避")
	ally.sound("step",-18)
	return true

func cast(g,i):
	start(g,i)
	match i:
		0:
			perfect=true
			supply(g,6)
			light(g,"rally",g.player,64,0.52,g.aim.angle(),0)
		1:
			supply(g,13)
			allies.clear()
			for ally in patients(g,BAND):
				allies.append(ally.seat)
				light(g,"banner",ally.player,55,0.68)
			light(g,"rally",g.player,BAND,0.49,g.aim.angle(),1)
			var power=g.skill_power()*2.40
			for e in near(g,g.player,BAND).slice(0,6):
				e.stun=maxf(e.stun,0.50*g.ctrl_scale())
				e.push=Vector2.ZERO
				hit(g,e,power)
				light(g,"pine",e.p,42,0.31,g.player.angle_to_point(e.p))
				echo(g,e,power,0.15,1)
		2:light(g,"rally",g.player,87,0.58,g.aim.angle(),2)

func attack(g):
	var blaze=g.buffs[2]>0
	var mode=int(riposte)+2*int(blaze)
	var victims=slash(g,REACH,"trail",mode,64 if riposte else (2 if blaze else 1))
	var power=g.attack_power()
	for e in victims:
		hit(g,e,power)
		light(g,"pine",e.p,30,0.22,g.aim.angle(),2 if blaze else 1)
		if riposte:echo(g,e,power,minf(0.105,g.motion.duration*0.46),2 if blaze else 1)
	if not victims.is_empty():riposte=false

func pulse(g,i,_beat):
	if i==2:supply(g,1)

func finish(_g,i):
	if i==1:allies.clear()

func advance(g,dt):
	echo_tick(g,dt)
