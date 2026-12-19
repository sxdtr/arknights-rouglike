extends "res://scripts/ursus/base.gd"

const REACH=STEP*1.8
var rested=0.0
var echoes=[]

func _init():
	progress_limit=1
	durations=[0.0,8.0,10.0]

func enter(_g):echoes.clear()
func cancel_sequence():echoes.clear()
func reason(_g,i):return "新月就绪" if i==0 and progress else ""
func power_bonus(g):return (0.8 if g.buffs[1]>0 else 0.0)+(1.0 if g.buffs[2]>0 else 0.0)
func fortitude(g):return clampf((1.0-float(g.hp)/maxi(g.max_hp,1))/0.7,0.0,1.0)
func rate(g,value):return value+fortitude(g)
func label(g):return ["坚忍 +%d%%"%roundi(100*fortitude(g)),"新月就绪" if progress else "汲取 %d%%"%floori(healing*100)]

func cast(g,i):
	gesture=i
	start(g,i)
	if i==0:progress=1
	signal_fx(g,"moon",g.player,[44,55,78][i],0.55,g.aim.angle(),i)

func dodge(g):
	if g.buffs[1]<=0 or g.rng.randf()>=0.75:return false
	signal_fx(g,"evade",g.player,51,0.33,g.aim.angle())
	g.add_effect("num",g.player+Vector2(0,-61),g.tint,17,0.4,"闪避")
	return true

func cut(g,e,power,angle,mode):
	if e.hp<=0:return
	g.strike(e,power)
	mend(g,0.10)
	signal_fx(g,"cut",e.p,34 if mode else 25,0.22,angle,mode)

func attack(g):
	var full=g.buffs[2]>0
	var crescent=progress>0
	var double=crescent or g.buffs[1]>0
	var reach=REACH+(STEP*2 if full else 0.0)
	var mode=3 if full else (2 if g.buffs[1]>0 else int(crescent))
	var foes=sweep(g,reach,mode)
	foes.sort_custom(func(a,b):return a.p.distance_squared_to(g.player)<b.p.distance_squared_to(g.player))
	if foes.is_empty():return
	progress=0
	rested=0.0
	var power=g.skill_power()*1.75 if crescent else g.attack_power()
	var hits=foes.slice(0,3 if full else 1)
	var angle=g.aim.angle()
	for e in hits:cut(g,e,power,angle+0.62,mode)
	if double:
		# The return stroke is a distinct contact and can be interrupted by ice.
		echoes.append({"wait":minf(0.115,g.attack_time*0.42),"targets":hits,
			"power":power,"angle":angle,"mode":mode,"range":reach,"face":g.facing})

func advance(g,dt):
	for k in range(echoes.size()-1,-1,-1):
		var echo=echoes[k]
		echo.wait-=dt
		if echo.wait>0:continue
		echoes.remove_at(k)
		var f=signal_fx(g,"swing",g.player,echo.range,0.18,echo.angle,echo.mode)
		f.reverse=true
		f.face=echo.face
		for e in echo.targets:cut(g,e,echo.power,echo.angle-0.62,echo.mode)
		g.sound("slash",-21)
	if g.hp>=g.max_hp or not near(g,g.player,STEP*1.1).is_empty():
		rested=0.0
	else:
		rested+=dt
		while rested>=1.0:
			rested-=1.0
			mend(g,0.10)
