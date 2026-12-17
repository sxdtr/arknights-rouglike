extends RefCounted

# Local art coordinates are relative to an 84 px operator. Gear follows the
# same hand on the walk, release and recovery frames, including mirrored poses.
const D=preload("res://scripts/data.gd")
const HoshiFX=preload("res://scripts/hoshi_fx.gd")
const EDGE=Color("111523")
const STEEL=Color("8293a4")
const MINT=Color("58f6bf")
const GOLD=Color("ffc350")
const GLASS=Color("c693ff")
const PEARL=Color("fff7da")
const ZERO=Vector2.ZERO

static func shield(g,p,s,rotation,face,saw):
	g.draw_set_transform(p.round(),rotation,Vector2(s*face,s))
	# Each sector has a polished edge, narrow vents and an inset bearing.
	var base=PackedVector2Array([Vector2(-25,-14),Vector2(19,-22),Vector2(6,31)])
	for i in 3:
		var a=base[i]
		var b=base[(i+1)%3]
		g.draw_colored_polygon(PackedVector2Array([a,b,ZERO]),[Color("2a323d"),Color("131820"),Color("212830")][i])
		g.draw_colored_polygon(PackedVector2Array([a,b,b*0.80,a*0.80]),[Color("98a2a8"),Color("606875"),Color("4a515b")][i])
		g.draw_colored_polygon(PackedVector2Array([a*0.97,a.lerp(b,0.64)*0.97,a.lerp(b,0.25)*0.8]),Color("c6ced7"))
		g.draw_line(a,b,Color("070b12"),1.45)
		g.draw_line(a*0.82,b*0.82,Color("090c10"),1.3)
		g.draw_line(a.lerp(b,0.2)*0.93,a.lerp(b,0.56)*0.93,Color("e6f8ff"),0.7)
		for j in 5:
			var slot=a.lerp(b,0.37+j*0.057)
			g.draw_line(slot*0.60,slot*0.74,Color("070c10"),1.45)
			g.draw_line(slot*0.62,slot*0.67,MINT if saw else STEEL,0.7)
		var hub=a*0.50
		g.draw_circle(hub,5.35,Color("101317"))
		g.draw_arc(hub,4.65,0,TAU,15,Color("444e58"),0.9)
		g.draw_arc(hub,4.65,3.2,5.6,9,Color("8894a3"),0.7)
		g.draw_circle(hub,3.2,Color("252d31"))
		g.draw_line(hub*1.36,ZERO,EDGE,3.6)
		g.draw_line(hub*1.36,ZERO,Color("14181d"),2.45)
		g.draw_line(hub*1.34,hub*0.62,MINT if saw else STEEL,0.75)
		for j in [-1,1]:
			var bolt=a.lerp(base[(i+j+3)%3],0.22)*0.675
			g.draw_circle(bolt,1.3,EDGE)
			g.draw_circle(bolt,0.62,Color("cfd5dc"))
	g.draw_circle(ZERO,7.8,Color("090c12"))
	g.draw_arc(ZERO,6.9,0,TAU,24,Color("4f5962"),1.35)
	g.draw_arc(ZERO,6.9,3.0,5.1,9,Color("b7cad0"),0.85)
	for i in 8:g.draw_circle(Vector2.from_angle(i*TAU/8)*6.9,0.51,EDGE)
	g.draw_circle(ZERO,5.3,Color("252d38"))
	g.draw_arc(ZERO,4.8,0,TAU,22,Color("10141e"),1)
	for v in base:g.draw_line(ZERO,v.normalized()*4.5,STEEL,1.1)
	g.draw_circle(ZERO,2.2,EDGE)
	g.draw_circle(ZERO,1.46,MINT if saw else Color("8fbdba"))
	g.draw_set_transform(ZERO)
static func coin(g,p,r,phase,opacity=1.0):
	g.draw_set_transform(p.round(),-0.32,Vector2(0.38+0.62*absf(cos(phase)),1)*r)
	g.draw_circle(ZERO,1.12,Color(EDGE,opacity))
	g.draw_circle(ZERO,0.97,Color(GOLD,opacity))
	g.draw_circle(ZERO,0.73,Color(Color("bb631d"),opacity))
	g.draw_arc(ZERO,0.81,2.7,5.35,12,Color(PEARL,opacity),0.25)
	g.diamond(ZERO,0.53,Color(GOLD,opacity),true)
	g.diamond(ZERO,0.23,Color(Color("86501f"),opacity),true)
	g.rect(-0.55,-0.75,0.23,0.22,Color(Color.WHITE,opacity))
	g.draw_set_transform(ZERO)

static func bottle(g,p,s,tilt):
	g.draw_set_transform(p.round(),tilt,Vector2.ONE*s)
	g.rect(-6,-11,12,15,EDGE)
	g.rect(-4,-15,8,20,EDGE)
	g.rect(-3,-24,6,13,EDGE)
	g.rect(-2,-20,4,9,Color("146b60"))
	g.rect(-4,-12,8,14,Color("0b504b"))
	g.rect(-2,-13,2,14,Color("70c894"))
	g.rect(-4,-22,8,3,GOLD)
	g.rect(-2,-24,4,2,PEARL)
	g.rect(-5,-9,10,7,PEARL)
	g.diamond(Vector2(0,-6),3,Color("d75830"),true)
	g.draw_set_transform(ZERO)

static func glass_blade(g,grip,angle,face,s):
	g.draw_set_transform(grip.round(),angle,Vector2(s,s*face))
	g.draw_line(Vector2(-7,0),Vector2(9,0),EDGE,4)
	g.draw_line(Vector2(-6,0),Vector2(7,0),Color("e6c4ff"),1.3)
	var tip=Vector2(47,0)
	var shoulder=Vector2(14,0)
	var root=Vector2(6,0)
	for side in [-1,1]:
		var point=Vector2(13,side*3.4)
		g.draw_colored_polygon(PackedVector2Array([root,point,tip]),Color("eae4ff") if side<0 else Color("8970de"))
		var facet=Vector2(23,1.2*side)
		g.draw_colored_polygon(PackedVector2Array([point,facet,shoulder]),Color("a197cd") if side<0 else Color("e5c1ff"))
		g.draw_colored_polygon(PackedVector2Array([tip,Vector2(33,0),facet]),Color("a3e6ff") if side<0 else Color("c8adfc"))
		g.draw_line(point,tip,Color("262541"),1.4)
		g.draw_line(point.lerp(shoulder,0.22),tip,Color("d6fcff"),0.85)
		g.draw_line(point,Vector2(8,5*side),EDGE,1.7)
		g.draw_line(Vector2(11,3*side),Vector2(8,5*side),Color("aabdd5"),0.95)
		g.draw_line(Vector2(4.5,0),Vector2(7,6*side),EDGE,2.8)
		g.draw_line(Vector2(5,0),Vector2(9,6*side),GLASS,1.3)
	g.draw_line(shoulder,tip,Color.WHITE,1.0)
	g.diamond(root,4,EDGE,true)
	g.diamond(root,2.6,Color("c5d8ed"),true)
	g.diamond(root,1.7,Color("704ab9"),true)
	g.rect(5,-1,1,1,Color.WHITE)
	g.diamond(Vector2(-7,0),1.8,STEEL,true)
	g.draw_set_transform(ZERO)

static func held(g,id,feet,frame,face,height,battle=false):
	var s=height/84.0
	var step=[1,0,-1,0,0,-3,7,3][frame]
	var grip=feet+Vector2((14+step)*face,-25.0-(5 if frame==6 else 0))*s
	var t=g.clock if battle or g.smooth_camera else 0.0
	match id:
		D.HOSHIGUMA:
			var saw=battle and g.buffs[2]>0
			var center=grip+Vector2(14*face,-1)*s
			if saw:
				var cutting=g.attack_time>0.0
				var aim=g.motion.direction if cutting else g.aim
				center=feet+(Vector2(19*face,-29)+aim*(28 if cutting else 10))*s
				var rotation=g.run_time*(17 if g.smooth_camera else 8)*face
				shield(g,center,s*1.18,rotation,face,true)
				HoshiFX.disc(g,center,rotation,s*1.18,face)
				return
			var tilt=-0.11+step*0.025
			if battle and g.motion.phase<1:
				if frame==g.motion.RELEASE:
					grip+=Vector2(2*face,-9)*s
					center+=Vector2(0,-7)*s
				var sweep=g.motion.blade_angle()*0.68
				center+=g.motion.direction.rotated(sweep*face)*g.motion.extension()*s*0.78
				tilt+=sweep
				g.draw_line(grip,center,EDGE,8*s)
				g.draw_line(grip,center,STEEL,3*s)
				g.draw_line(grip,center,MINT,s)
			shield(g,center,s,tilt*face,face,false)
		D.SWIRE:
			var bag=grip+Vector2(2*face,7)*s
			g.draw_set_transform(bag.round(),(0.13+0.02*step)*face,Vector2(s*face,s))
			g.draw_arc(Vector2(-1,-5),4.4,PI,TAU,12,EDGE,2.6)
			g.draw_arc(Vector2(-1,-5),4.4,PI,TAU,12,Color("e3c48e"),1.0)
			g.rect(-9,-6,18,12,EDGE)
			g.rect(-8,-5,14,10,Color("bfb8ac"))
			g.rect(-8,-5,14,7,PEARL)
			g.rect(-8,-2,14,5,Color("d7d9ce"))
			g.rect(-8,-2,14,1,Color("8a826f"))
			g.rect(-8,-4,14,1,Color.WHITE)
			g.rect(6,-4,2,8,Color("655146"))
			g.rect(7,-3,1,6,Color("a57f50"))
			for x in [-6,3]:
				g.rect(x,-5,1.6,10,Color("705239"))
				g.rect(x,-3,1,2,GOLD)
				g.rect(x,1,1,1,PEARL)
			g.diamond(Vector2(-1,-1),2.8,Color("79431c"),true)
			g.diamond(Vector2(-1,-1),1.9,GOLD,true)
			g.rect(-1.5,-2,1,1,Color.WHITE)
			g.draw_set_transform(ZERO)
			coin(g,feet+Vector2((-21-step)*face,-36+sin(t*3)*2)*s,4.5*s,t*2)
		D.LIN:
			var angle=0.57*face+(PI if face<0 else 0)
			if battle and g.motion.phase<1:angle=g.motion.direction.angle()+g.motion.blade_angle()*face
			glass_blade(g,grip,angle,face,s)

static func token(g,b):
	var d=b.v.normalized()
	g.draw_line(b.p-d*27,b.p,Color(GOLD,0.35),5)
	g.draw_line(b.p-d*16,b.p,PEARL,2)
	coin(g,b.p,7,g.clock*18)

static func shard(g,p,angle,r,alpha):
	var d=Vector2.from_angle(angle)*r
	var edge=d.orthogonal()*0.38
	g.draw_colored_polygon(PackedVector2Array([p-d*0.6,p+edge,p+d]),Color(GLASS,alpha))
	g.draw_colored_polygon(PackedVector2Array([p-d*0.6,p-edge,p+d]),Color(Color("dbfaff"),alpha))
	g.draw_line(p-d*0.6,p+d,Color(Color.WHITE,alpha),1.1)

static func amethyst(g,p,rotation,light):
	g.glow(p,39,Color("9f49ff"),0.55*light)
	var outline=PackedVector2Array()
	for i in 8:
		var a=rotation+i*PI/4
		var point=p+Vector2.from_angle(a)*(24 if i%2==0 else 18)
		var left=p+Vector2.from_angle(a-PI/8)*8.5
		var right=p+Vector2.from_angle(a+PI/8)*8.5
		outline.append(left)
		outline.append(point)
		# Light and dark facets share a ridge so all eight points stay distinct.
		g.draw_colored_polygon(PackedVector2Array([left,point,p]),Color("d39bff") if i%2==0 else Color("b56dff"))
		g.draw_colored_polygon(PackedVector2Array([right,point,p]),Color("6922e5") if i%2==0 else Color("5026a7"))
		g.draw_line(p.lerp(point,0.28),point,Color("f6e5ff"),1.0)
	outline.append(outline[0])
	g.draw_polyline(outline,Color("42186f"),2.8)
	g.draw_polyline(outline,Color("e7c2ff"),1.1)
	g.diamond(p,8,Color("57179d"),true)
	g.diamond(p,6,Color("ae66ff"),true)
	g.diamond(p,4,Color("e4baff"),true)
	g.diamond(p-Vector2(0,1),2,Color.WHITE,true)
	g.glow(p,11,Color("e3bcff"),0.35*light)

static func crystal_orbit(g):
	# Use the remaining skill time so pause and checkpoint restore preserve phase.
	var elapsed=g.lin.BURST_DURATION-g.buffs[2]
	var r=g.lin.radius(g)
	var center=g.player
	var phase=elapsed*TAU*3/g.lin.BURST_DURATION
	for side in 2:
		var a=phase+side*PI
		var p=center+Vector2.from_angle(a)*r
		for i in 10:
			var k=1.0-i/10.0
			var end=a-0.072*i
			g.draw_arc(center,r,end-0.074,end,5,Color(Color("a64dff"),0.45*k),7*k+1)
			g.draw_arc(center,r,end-0.074,end,5,Color(Color("f3d6ff"),0.92*k),2*k+0.5)
		for i in 3:
			var angle=a-0.18-0.17*i
			var offset=7 if i%2==0 else -8
			shard(g,center+Vector2.from_angle(angle)*(r+offset),angle+PI/2,7-i,0.9-i*0.22)
		amethyst(g,p,elapsed*1.4,0.88+0.12*cos(elapsed*6))

static func field(g):
	var t=g.clock
	var center=g.player-Vector2(0,22)
	if g.selected==D.LIN and g.buffs[2]>0:crystal_orbit(g)
	if g.selected==D.HOSHIGUMA:
		if g.buffs[2]>0:HoshiFX.apparition(g)
		if g.buffs[1]>0:HoshiFX.thorns(g)
		if g.buffs[0]>0:
			for n in 6:
				var a=t*0.7+n*TAU/6
				g.draw_arc(g.player+Vector2.DOWN*10,39,a,a+0.82,18,Color(MINT,0.58),2)
		for i in g.hoshi.guards:
			var p=center+Vector2((i-0.5*(g.hoshi.guards-1))*22,42)
			g.diamond(p,9,EDGE,true)
			g.diamond(p,7,MINT,true)
			g.diamond(p,4,Color("195560"),true)
	elif g.selected==D.SWIRE:
		for b in g.swire.bottles:
			var fill=g.swire.charge(b.age)
			var col=GOLD if fill==1.0 else PEARL
			var r=g.swire.BOTTLE_RADIUS
			g.draw_circle(b.p,r,Color(GOLD,0.085))
			g.draw_arc(b.p,r,0,TAU,48,Color(GOLD,0.4),1.5)
			g.draw_arc(b.p,r,-PI/2,TAU*fill-PI/2,48,Color(col,0.96),2.5)
			bottle(g,b.p,1.16,-0.13)
			if fill==1.0:g.glow(b.p,29,GOLD,0.22)
			var hits=2 if fill==1.0 else 1
			for j in hits:
				g.diamond(b.p+Vector2(j*12-(hits-1)*6,12),4,col,true)
		if g.buffs[2]>0:
			for i in mini(5,g.swire.tokens):
				var a=t*2+i*TAU/5
				coin(g,center+Vector2(cos(a)*48,sin(a)*24),5,a*3)
	elif g.selected==D.LIN and g.lin.wall_wait<=0.0:
		var high=g.buffs[2]>0
		var r=50.0 if high else 45.0
		var shell=PackedVector2Array()
		for i in 8:shell.append(center+Vector2.from_angle(PI/8+i*TAU/8)*r)
		g.draw_colored_polygon(shell,Color(GLASS,0.08))
		for i in 8:
			var a=shell[i]
			var b=shell[(i+1)%8]
			g.draw_line(a,b,Color(GLASS,0.76 if high else 0.52),2)
			g.draw_line(a.lerp(center,0.14),b,Color(Color("aeceff"),0.38),1)
			if i%2==0:shard(g,a,PI*0.5,5+sin(i+t*3),0.88)
	for e in g.enemies:
		if e.slow<=0:continue
		var p=e.p+Vector2(0,e.r+4)
		for i in 2:
			var a=p+Vector2.DOWN*(5*i+sin(t*5)*2)
			g.draw_polyline(PackedVector2Array([a+Vector2(-7,-4),a,a+Vector2(7,-4)]),g.tint,2.75)

static func swing(g,e,k):
	if e.kind=="bash":
		g.VFX.cleave(g,e,k,Color("082732"),Color("00bc88"),Color("9cffd4"),23)
		return
	var progress=1.0-k
	var half_angle=e.half_angle
	var rad=e.size*(1.0-0.08*k*k)-9
	var center=g.player
	g.draw_arc(center,rad,e.angle-half_angle,e.angle+half_angle,48,Color(MINT,0.20*k),16)
	g.draw_arc(center,rad+4,e.angle-half_angle,e.angle+half_angle,48,Color(MINT,0.82*k),3)
	var teeth=18
	var step=2*half_angle/teeth
	for n in teeth:
		var angle=e.angle-half_angle+step*n
		var corner=center+Vector2.from_angle(angle)*rad
		var tip=center+Vector2.from_angle(angle+step*0.84)*(rad+9)
		var end=center+Vector2.from_angle(angle+step)*(rad-4)
		g.draw_colored_polygon(PackedVector2Array([corner,tip,end]),Color(PEARL,k))
		if n%3==0:
			var d=Vector2.from_angle(angle+0.09)
			g.draw_line(tip+d*progress*4,tip+d*progress*12,Color(GOLD,k),2.0)
			HoshiFX.star(g,tip,5*k,2*k,angle,Color(PEARL,k))

static func prism(g,e,k):
	var burst=e.kind=="glass_break"
	var n=12 if burst else 8
	var r=e.size*(1-0.52*k*k*k)
	var offset=k*0.20
	g.draw_arc(e.p,r,0,TAU,72,Color(GLASS,0.5*k),3)
	for i in n:
		var a=i*TAU/n+offset
		var d=Vector2.from_angle(a)
		var p=e.p+d*r
		var edge=e.p+Vector2.from_angle(a+TAU/n)*r
		var inner=e.p+Vector2.from_angle(a+PI/n)*r*0.52
		g.draw_colored_polygon(PackedVector2Array([p,edge,inner]),Color(GLASS,0.12*k))
		g.draw_polyline(PackedVector2Array([p,inner,edge]),Color(GLASS,k*0.52),1.7)
		g.draw_line(p,edge,Color(Color("d3efff"),0.8*k),1.6)
		shard(g,p,a,9 if not burst else 16,k)
		if burst:
			shard(g,inner,a-0.55,12.0,k)
			shard(g,e.p+d*r*0.73,a+0.25,6.0,k)
			g.draw_line(e.p+d*r*0.36,p,Color(Color.WHITE,0.43*k),1.5)

static func effect(g,e):
	var k=e.time/e.life
	var u=1.0-k
	var c=e.color
	match e.kind:
		"guard_up","glass_up":
			var p=e.p-Vector2(0,18)
			g.draw_arc(p,e.size*(1-0.55*k*k),0,TAU,48,Color(c,k*0.7),3)
			for n in 8:
				var a=n*TAU/8+u*0.26
				var point=p+Vector2.from_angle(a)*e.size*(1-0.44*k)
				if e.kind=="glass_up":shard(g,point,a,7,k)
				else:g.diamond(point,6,Color(c,k),true)
		"bash","saw":swing(g,e,k)
		"thorn","coin_stream":
			var v=e.p-e.source
			var is_coin=e.kind=="coin_stream"
			var start=e.source+v*u
			g.draw_line(start,e.p,Color(c,k*0.38),5)
			g.draw_line(start,e.p,Color(PEARL,k),1.4)
			if is_coin:coin(g,start,8,7*u,k)
			for n in 6:
				var d=Vector2.from_angle(TAU*n/6+u)
				g.draw_line(e.p+d*4,e.p+d*(11+16*u),Color(c,k),2)
		"delivery":
			g.draw_arc(e.p,e.size*(0.4+u*0.6),0,TAU,44,Color(PEARL,k),2)
			for n in 4:
				var d=Vector2.from_angle(n*PI/2)
				g.diamond(e.p+d*e.size,4+3*k,Color(GOLD,k),true)
		"dividend","champagne":
			# Both hits resolve on entry. The second spray follows the first
			# without checking collision or damaging a second enemy.
			if e.has("delay"):
				if e.life-e.time<=e.delay:return
				k=e.time/(e.life-e.delay)
				u=1.0-k
			for n in 12:
				var d=Vector2.from_angle(n*TAU/12+0.08*u+(PI/12 if e.has("delay") else 0.0))
				var p=e.p+d*e.size*sqrt(u)-Vector2(0,26*u)
				if e.kind=="dividend" and n%2==0:coin(g,p,6,n+u*3,k)
				else:
					g.draw_circle(p,5*k+1,Color(PEARL,k*0.8))
					g.draw_circle(p-d*12,3*k+0.5,Color(GOLD,k))
			g.draw_arc(e.p,e.size*sqrt(u),0,TAU,44,Color(c,k),2.8)
		"prism","glass_break":prism(g,e,k)

static func hud(g):
	var title=""
	var value=""
	match g.selected:
		D.HOSHIGUMA:
			title="荆棘"
			value="反伤 240%" if g.buffs[1]>0 else "反击"
			if g.hoshi.guards>0:value="格挡 ×%d"%g.hoshi.guards
		D.SWIRE:
			title="代币"
			value="%d / %d"%[g.swire.tokens,g.swire.CAP]
		D.LIN:
			title="琉璃璧"
			value="%.1f 秒"%g.lin.wall_wait if g.lin.wall_wait>0 else ("抵挡 3" if g.buffs[2]>0 else "抵挡 1")
		_:return
	g.mid(title,826,29,15,g.tint,true)
	g.mid(value,826,54,16,g.WHITE,true)
	if g.selected==D.SWIRE and g.buffs[2]>0 and g.swire.tokens<g.swire.CAP:
		var progress=1.0-g.swire.income_left/g.swire.INCOME
		if g.buffs[2]>=g.swire.income_left:
			g.rect(797,59,58,2,Color("3f362d"))
			g.rect(797,59,58*progress,2,GOLD)
