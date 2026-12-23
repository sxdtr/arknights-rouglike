extends RefCounted

# Room-scale versions of the seven leader kits. Timers use simulation time.
const VIOLET = Color("cf86ff")
const ICE = Color("95edff")
const FLAME = Color("ff672e")
const Patriot=preload("res://scripts/patriot.gd")

# Twelve equal rows span the arena. The two omitted neighbours form
# one continuous passage, fixed from the first warning frame.
const RAIN_ROWS=12
const RAIN_LEAD=1.5
const RAIN_SPEED=288.0

static func start_rain(g):
	var width=g.FIELD.size.y/RAIN_ROWS
	var nearest=roundi((g.player.y-g.FIELD.position.y)/width)-1
	var gap=g.rng.randi_range(maxi(1,nearest-5),mini(RAIN_ROWS-3,nearest+5))
	g.rain.clear()
	g.rain.merge({"gap":gap,"width":width,"y":g.FIELD.position.y+(gap+1)*width,
		"time":RAIN_LEAD,"x":g.FIELD.position.x})
	# Do not strand a targeted shot, cross or fire pool in the indicated gap.
	g.bullets.assign(g.bullets.filter(func(b):return b.ally))
	g.warnings.clear()
	g.sound("bolt",-11)

static func tick_rain(g,dt):
	var wave=g.rain
	if wave.time>0:
		wave.time-=dt
		if wave.time>0.00001:return
		wave.time=0.0
		for row in RAIN_ROWS:
			if row==wave.gap or row==wave.gap+1:continue
			var p=Vector2(wave.x,g.FIELD.position.y+(row+0.5)*wave.width)
			g.projectile(p,Vector2.RIGHT,RAIN_SPEED,15,false,FLAME,wave.width/2.0)
			g.bullets.back().style="fire"
			if g.tracks_attacker():
				for enemy in g.enemies:
					if enemy.boss==6:
						g.bullets.back().attacker=enemy
						break
			g.add_effect("burst",p,FLAME,25,0.22)
		g.sound("boom",-13)
		return
	wave.x+=RAIN_SPEED*dt
	if wave.x>g.FIELD.end.x+wave.width:g.rain.clear()

static func change_phase(g,e):
	if e.boss<0 or e.second or e.hp<=0 or e.hp>e.max*0.5:return
	e.second=true
	e.cd=0.16 if e.boss==0 else 0.75
	if e.boss==5:
		e.defense*=0.42
		e.resistance=g.enemy_resistance(1.09)
		if g.cc.active:
			e.defense+=0.58*g.cc.mods.get("def",0)
			e.resistance+=g.cc.mods.get("res",0)
	if e.boss>=4:
		e.stun=maxf(e.stun,1.15)
		g.add_effect("ring",e.p,ICE if e.boss==4 else g.GOLD,166,1.1)
	g.add_effect("skill",e.p+Vector2.UP*90,g.GOLD,19,1.1,g.D.PHASES[e.boss])

static func mark(g,point,radius,delay,power,kind,icy=false):
	g.mark_ground(point,radius,delay,power,icy or kind=="ice")
	g.warnings.back().type=kind

static func volley(g,pos,dir,count,speed,col,damage):
	for j in count:
		var shot=dir.rotated((j-(count-1)*0.5)*0.105)
		g.projectile(pos,shot,speed,damage,false,col,8)
		g.bullets.back().style="arrow"

static func attack(g,e):
	var hard=e.hp<=e.max*0.5 or e.second
	var n=e.step
	var first=g.bullets.size()
	e.cd=1.21 if hard else 1.65
	e.step+=1
	e.pose=0.33
	var extra=4 if hard else 0
	var dir=e.p.direction_to(g.player)
	if dir.is_zero_approx():dir=Vector2.RIGHT*e.face
	var angle=n*0.32+e.phase
	match e.boss:
		0:
			# The tracking reticle locks in place for the last second.
			if n%3==0 or (hard and not e.charged):
				e.charged=hard
				for j in ([-1,0,1] if hard else [0]):
					mark(g,g.player,72,3.2,16,"C4")
					g.warnings.back().offset=dir.orthogonal()*j*133
			g.fan(e,7+extra,0.24,186,10)
			if n%2==1:g.spiral(e,12,angle,139,g.GOLD)
		1:
			var power=15 if hard else 10
			var melee=e.p.distance_to(g.player)<135
			mark(g,e.p if melee else g.player,133 if melee else 85,0.86,15 if melee else power,"破甲")
			g.spiral(e,18+extra,angle,173,g.GOLD)
			g.spiral(e,10+extra,-angle,126)
			if hard:g.fan(e,3,0.32,242,power)
		2:
			if n%4==3:
				mark(g,g.player,34,0.82,0,"紫箭")
				g.warnings.back().source=e.p
			else:
				g.fan(e,6+extra,0.155,298,10,VIOLET)
			if n%2==0:
				g.fan(e,5,0.3,190,9)
				for y in [180,566]:
					var p=Vector2(96 if n%4==0 else 1184,y)
					g.add_effect("ballista",p,VIOLET,20,1.0)
					volley(g,p,p.direction_to(g.player),3,218,VIOLET,10)
		3:
			var healed=0
			var chemist=g.ally_role(g.D.LODESTAR)
			for ally in g.enemies:
				if ally==e or ally.hp<=0 or ally.hp>=ally.max:continue
				var reduced=chemist!=null and chemist.contains(1,ally.p)
				ally.hp=minf(ally.max,ally.hp+ally.max*(0.006 if reduced else 0.012))
				g.add_effect("heal",ally.p,g.MINT,45,0.65)
				g.fx.back().source=e.p
				healed+=1
				if healed==3:break
			g.spiral(e,13+extra,angle,149,g.MINT)
		4:
			g.fan(e,10+extra,0.23,208,11,ICE)
			g.spiral(e,14+extra,-angle,140,Color("5aafff"))
			for j in (4 if hard else 3):
				var spot=g.player+Vector2.from_angle(j*TAU/3+angle)*(0 if j==0 else 142)
				mark(g,g.clamp_pos(spot,22),66,1.26,11,"ice")
		5:
			if Patriot.special(g,e,n,hard,dir):return
			if hard and n%2==1:
				# Show a fixed line, then throw along that line without retargeting.
				mark(g,g.player,16,0.68,17,"直投")
				g.warnings.back().source=e.p
				g.warnings.back().dir=dir
				e.cd=2.85
				g.sound("bolt",-13)
				return
			mark(g,e.p,150,1.25,17,"震地")
			if hard:
				mark(g,g.player,81,1.55,17,"投枪")
				e.cd=2.35
				g.warnings.back().source=e.p+Vector2(63*e.face,-24)
			else:
				for j in 4:mark(g,g.clamp_pos(e.p+dir*85*(j+1),5),58,0.79+0.13*j,15,"震地")
			g.spiral(e,16+extra,angle,162,g.GOLD)
			g.fan(e,7,0.34,221,11)
		6:
			if hard and n%3==1:
				start_rain(g)
				e.push=Vector2.ZERO
				return
			g.spiral(e,22+extra,angle,165)
			g.spiral(e,13+extra,-angle,218,g.GOLD)
			g.fan(e,5,0.19,236,12)
			if n%2==0:mark(g,g.player,90,1.14,12,"灼息")
	if e.boss in [2,4,6]:
		var style={2:"arrow",4:"ice",6:"fire"}[e.boss]
		for j in range(first,g.bullets.size()):g.bullets[j].style=style
	g.sound("bolt",-13)

static func resolve(g,w):
	var kind=w.get("type","")
	var impact=w.p
	if kind==Patriot.RING:
		Patriot.fire_ring(g,w)
		return
	if kind==Patriot.CROSS:Patriot.fire_cross(g,w)
	if kind=="直投":
		g.projectile(w.source,w.dir,670,w.power,false,g.GOLD,13)
		g.bullets.back().style="javelin"
		g.sound("slash")
		return
	if kind=="紫箭":
		volley(g,w.source,w.source.direction_to(impact),1,565,VIOLET,20)
		g.bullets.back().r=13
		return
	if kind=="ice":
		g.add_effect("frost",impact,ICE,w.r,3.5)
		g.add_effect("shatter",impact,ICE,w.r,0.68)
	if kind=="投枪":
		g.add_effect("spear",impact,g.GOLD,w.r,0.74)
		g.fx.back().source=w.source
	var burning=kind in ["灼息","引燃"]
	if kind=="虫爆":
		g.add_effect("ice_blast" if w.ice else "detonate",impact,ICE if w.ice else FLAME,w.r,0.62)
	elif burning:
		g.add_effect("inferno",impact,FLAME,w.r,0.73)
	if kind=="C4" or kind=="灼息":
		g.add_effect("burst",impact,FLAME,w.r*1.3,0.42)
	var reach=w.r if kind=="虫爆" else w.r+9
	var is_explosion=not burning and kind!="ice"
	var ignite=false
	for actor in g.combatants():
		if impact.distance_to(actor.player)<=reach:
			var vulnerable=actor.hurt(w.power,w.ice,burning,is_explosion,w.get("attacker"))
			if vulnerable and kind=="破甲" and not actor.rstats.get("fire_blast_ward",false):
				actor.armor_wait=maxf(5.0,actor.armor_wait)
				actor.add_effect("skill",actor.player+Vector2.UP*64,actor.GOLD,17,0.9,"护甲停充 5s")
			if vulnerable and kind=="灼息":ignite=true
		if not actor.mon.is_empty() and impact.distance_to(actor.mon.p)<w.r+18:
			var mon_raw=w.power*(1.0-actor.D.Relics.BLAST_REDUCTION) if (is_explosion and actor.rstats.get("fire_blast_ward",false)) else w.power
			actor.mon_hurt(mon_raw)
	if ignite:
		for j in 4:
			mark(g,g.clamp_pos(impact+Vector2.from_angle(j*PI/2)*85,6),53,1.0,12,"引燃")
	var color=ICE if w.ice else (FLAME if kind in ["引燃","灼息","C4","虫爆"] else g.RED)
	g.add_effect("ring",impact,color,w.r,0.31)
	if kind in ["震地",Patriot.CROSS]:g.add_effect("quake",impact,g.GOLD,w.r,0.5)
	elif kind not in ["ice","灼息","引燃","投枪","虫爆"]:g.add_effect("beam",impact,color,38,0.3)
	# Several outer points of the cross detonate on the same beat.
	if kind!=Patriot.CROSS or w.center:g.sound("boom",-15)
