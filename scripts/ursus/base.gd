extends "res://scripts/siracusa/base.gd"

# Only the actor's resources travel between rooms. Timed marks, targets, embers,
# ricochets and painted floor tiles belong to the fight in which they were made.
var healing=0.0
var gesture=-1

func snapshot():
	var s=super.snapshot()
	s.healing=healing
	return s

func load_snapshot(s):
	if not super.load_snapshot(s) or not scalar(s,"healing",1.0) or s.healing>=1.0:return false
	healing=s.healing
	return true

func scalar(s,key,cap):
	var v=s.get(key)
	return v is float and is_finite(v) and v>=0 and v<=cap

func mend(g,pips):
	if g.hp<=0 or g.hp>=g.max_hp:return
	healing+=pips
	var whole=floori(healing+0.000001)
	if whole>=1:
		healing=maxf(0.0,healing-whole)
		g.regen(whole)

func signal_fx(g,tag,p,radius,time,angle=0.0,mode=0):
	g.add_effect("us_"+tag,p,g.tint,radius,time,"",angle)
	var f=g.fx.back()
	f.mode=mode
	f.face=g.facing
	return f

func sweep(g,reach,mode):
	gesture=-1
	var victims=arc(g,reach,mode>0)
	var trail=g.motion.guard_arc.trail
	trail.kind="us_swing"
	trail.mode=mode
	trail.life=maxf(trail.life,0.14)
	trail.time=trail.life
	return victims

func launch(g,e,power,kind,speed):
	var b=fire(g,e,power,speed,kind)
	b.style="ursus"
	b.age=0.0
	b.life=2.5
	if e!=null:b.focus=e
	b.mode=0
	return b

# Sweep the whole projectile path. An individually locked arrow or shard
# reaches its intended victim even if other shots share part of its path.
func impact(g,b,previous):
	var first=2.0
	var target=null
	var lock=b.get("focus")
	for c in g.crates:
		var u=crossing(previous,b.p,c,22+b.r)
		if u<first:
			first=u
			target=c
	for e in g.enemies:
		if e.hp<=0 or (b.style=="quill" and e.get("slumber",0)>0):continue
		if lock!=null and lock.hp>0 and not is_same(e,lock):continue
		var u=crossing(previous,b.p,e.p,e.r+b.r)
		if u<first:
			first=u
			target=e
	if target==null:return false
	b.p=previous.lerp(b.p,clampf(first,0,1))
	if target is Vector2:g.break_box(target)
	else:contact(g,b,target)
	return true

func contact(g,b,e):
	g.strike(e,b.power,b.kind)
