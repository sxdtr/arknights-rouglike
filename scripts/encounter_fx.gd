extends RefCounted

const FX=preload("res://scripts/pixel_fx.gd")
const STAR=preload("res://art/pixel/fx/dizzy.svg")
const SNOW=preload("res://art/pixel/fx/chill.svg")
const CRIMSON=Color("ff4754")
const COOL=Color("82eeff")
const STRAW=Color("ffe75d")
const Formation=preload("res://scripts/patriot.gd")

static func formation_warning(g,w):
	var t=clampf(1.0-w.time/w.life,0.0,1.0)
	var p=w.p
	if w.type==Formation.RING:
		# Amber dashes are actual projectile lanes. Teal brackets point at
		# the two gaps without covering the operator, even near the walls.
		for d in Formation.directions(w):
			var start=p+d*(72+t*9)
			g.draw_line(start,start+d*(9+11*t),Color(g.INK,0.82),6)
			g.draw_line(start,start+d*(8+11*t),Formation.GLOW,3)
		for side in [1,-1]:
			var d=Vector2.from_angle(w.angle)*side
			var across=d.orthogonal()
			for j in 2:
				var tip=p+d*(94+j*14+t*8)
				var left=tip-d*9
				var arrow=PackedVector2Array([left-across*11,tip,left+across*11])
				g.draw_polyline(arrow,Color(g.INK,0.87),6)
				g.draw_polyline(arrow,Color("74f5dc"),3)
			g.draw_arc(p,63,d.angle()-1.07,d.angle()+1.07,24,Color(Formation.GLOW,0.20),2)
			g.draw_arc(p,63,d.angle()-1.07,d.angle()-1.07+maxf(0.01,t)*2.14,24,Formation.GLOW,2)
		return
	var r=w.r
	var col=Formation.RUST if w.center else Formation.GLOW
	g.draw_circle(p,r,Color(g.INK,0.25))
	g.draw_circle(p,r*t,Color(col,0.26))
	g.draw_arc(p,r,0,TAU,48,Color(g.INK,0.8),5)
	g.draw_arc(p,r,0,TAU,48,col,2)
	g.draw_arc(p,r-5,-PI/2,-PI/2+TAU*maxf(0.001,t),48,Color(col,0.85),2.5)
	if w.center:
		for j in 4:
			var d=Vector2.from_angle(w.angle+j*PI/2)
			g.draw_line(p+d*21,p+d*(r-12),col,3)
			g.draw_line(p+d*(r+4),p+d*(Formation.SPACING-63),Color(col,0.68),2)
	else:
		var d=Vector2.from_angle(w.angle)
		g.draw_line(p-d*8,p+d*7,col,2)
		g.diamond(p+d*10,4,col,true)

static func shard(g,b):
	var p=b.p.round()
	var d=b.v.normalized()
	g.glow(p,15,b.color,0.48)
	g.draw_line(p-d*16,p,Color(b.color,0.55),4)
	g.diamond(p,9,g.INK,true)
	g.diamond(p,7,b.color,true)
	g.diamond(p,3.7,Color("fff9d9"),true)

static func boss_bar(g):
	var leaders=g.enemies.filter(func(e):return e.boss>=0) if g.cc.active else g.enemies
	if leaders.is_empty():return
	var elapsed=g.BOSS_INTRO_TIME-g.boss_intro
	var t=smoothstep(0.58,g.BOSS_INTRO_TIME,elapsed)
	var show=1.0-t
	var cy=roundf(lerpf(360,97,t))
	var span=roundf(lerpf(826,536,t))
	var half=roundf(lerpf(48,22,t))
	var width=span/leaders.size()
	var px=roundi(lerpf(36,18,t))
	var pad=roundf(lerpf(22,9,t))
	if show>0:
		g.draw_rect(g.SCREEN,Color("050713",0.54*show))
		g.glow(Vector2(640,cy),430,CRIMSON,0.17*show)
		var tag_y=cy-half-26
		g.mid("首 领 战",640,tag_y+7,19,Color(g.WHITE,show),true)
		for side in [-1,1]:
			g.diamond(Vector2(640+side*62,tag_y),5,Color(CRIMSON,show),true)
			g.rect(640+(76 if side>0 else -212),tag_y-1,136,2,Color(CRIMSON,show*0.8))
	for i in leaders.size():
		var e=leaders[i]
		var x=640-span/2+width*i
		var name=g.D.BOSSES[e.boss]+("  ◆  "+g.D.PHASES[e.boss] if e.second else "")
		var y=cy+half-roundf(half*0.32)
		var h=roundf(lerpf(13,7,t))
		var left=x+pad
		var length=width-pad*2
		var hp=length*clampf(e.hp/e.max,0,1)
		g.rect(x+3,cy-half+3,width-4,half*2,Color("04070d",0.7))
		g.rect(x+2,cy-half,width-4,half*2,Color("10131f",0.96))
		g.rect(x+2,cy-half,width-4,2,Color("743545"))
		g.mid(name,x+width/2,cy+roundf(half*0.12),px,g.WHITE,true)
		g.rect(left,y-h,length,h,Color("552434"))
		g.rect(left,y-h,hp,h,CRIMSON)
		g.rect(left,y-h,hp,2,Color("ff9590"))
		for j in range(1,10):
			g.rect(roundf(left+j*length/10),y-h,2,h,Color(g.INK,0.48))
	for side in [-1,1]:
		var edge=640+side*(span/2-1)
		g.rect(edge-2,cy-half,4,half*2,CRIMSON)
		for j in 3:
			var dx=side*(11+j*11)
			var bright=0.9-0.23*j
			var radius=half*0.54
			g.draw_polyline(PackedVector2Array([Vector2(edge+dx+side*radius*0.48,cy-radius),
				Vector2(edge+dx,cy),Vector2(edge+dx+side*radius*0.48,cy+radius)]),
				Color(CRIMSON,bright),3+show*2)

static func stars(g,center,left):
	center.y=maxf(center.y,142 if g.room.kind=="boss" else 108)
	for j in 3:
		var a=g.clock*4.5+j*TAU/3.0
		var p=center+Vector2(26*cos(a),8*sin(a))
		var size=20+4*sin(a)
		g.glow(p,20,STRAW,0.36)
		FX.stamp(g,STAR,p,Vector2.ONE*size,0.18*sin(a*2))
	g.mid("%.1f"%left,center.x+1,center.y-17,15,g.INK,true)
	g.mid("%.1f"%left,center.x,center.y-19,15,STRAW,true)

static func badge(g):
	if g.player_stun>0:
		stars(g,g.player+Vector2.UP*84,g.player_stun)
		return
	var fire=g.burn_left>0
	var frozen=g.freeze_left>0
	var remaining=g.burn_left if fire else (g.freeze_left if frozen else g.chill_left)
	if remaining<=0:return
	var p=g.player+Vector2.UP*(119 if frozen else 87)
	# At the top wall put the badge beside the player, clear of the boss bar.
	if (p.y<137 and absf(p.x-640)<342) or p.y<88:
		p=Vector2(g.player.x+(-75 if g.player.x>1020 else 75),maxf(140,g.player.y-40))
	p=p.round()
	var col=Color("ffad40") if fire else COOL
	g.glow(p,35,col,0.4)
	g.rect(p.x-18,p.y-16,66,32,Color(g.INK,0.93))
	g.rect(p.x-18,p.y+16,66,2,Color(col,0.26))
	g.rect(p.x-18,p.y+16,66*remaining/(4.0 if fire else (g.FREEZE_DURATION if frozen else 5.0)),2,col)
	if fire:
		FX.flame(g,p+Vector2.UP*2,32,0,0)
	else:
		FX.stamp(g,SNOW,p,Vector2.ONE*30)
	g.mid("%.1f"%remaining,p.x+28,p.y+6,16,col,true)

# The ice has a back and a transparent front, each drawn around the operator.
static func crystal(g,front):
	var base=g.player.round()+Vector2.DOWN*22
	var h=120.0
	var width=42.0
	var tip=base+Vector2(3,-h)
	var a=base+Vector2(-width,-88)
	var b=base+Vector2(width,-92)
	var c=base+Vector2(width-4,-8)
	var d=base+Vector2(-width+3,-9)
	var foot=base+Vector2(4,4)
	var outline=PackedVector2Array([a,tip,b,c,foot,d,a])
	if not front:
		g.glow(base+Vector2.UP*55,116,COOL,0.64)
		g.draw_colored_polygon(outline,Color("285db3",0.9))
		for side in [-1,1]:
			FX.stamp(g,FX.ICE,base+Vector2(39*side,-29),Vector2(23,76),side*0.53)
		return
	var joint=base+Vector2(-9,-76)
	g.draw_colored_polygon(PackedVector2Array([a,tip,b,joint]),Color("d6ffff",0.75))
	g.draw_colored_polygon(PackedVector2Array([a,joint,foot,d]),Color("65d5ff",0.50))
	g.draw_colored_polygon(PackedVector2Array([joint,b,c,foot]),Color("75caff",0.28))
	g.draw_colored_polygon(PackedVector2Array([b,c,foot,b+Vector2(-12,34)]),Color("3a90ef",0.46))
	g.draw_colored_polygon(PackedVector2Array([a,d,foot,a+Vector2(9,37)]),Color("d5fcff",0.45))
	g.draw_polyline(outline,COOL,4)
	g.draw_polyline(PackedVector2Array([d,a,tip,b]),Color("edffff"),2)
	g.draw_polyline(PackedVector2Array([a,joint,b]),Color("e3ffff",0.9),3)
	g.draw_line(joint,foot,Color("d6ffff",0.47),2)
	for j in 4:
		var p=base+Vector2([-34,35,-17,26][j],[-83,-46,-21,-89][j])
		FX.spark(g,p,5+sin(g.clock*5+j*1.9)*3,Color.WHITE)
	for j in 3:
		FX.stamp(g,FX.ICE,base+Vector2((j-1)*25,-7),Vector2(18,33-j*5),0.42*(j-1))

static func thaw(g,e,k):
	for j in 14:
		var a=j*TAU/14
		var p=e.p+Vector2.from_angle(a)*(0.45+0.8*(1-k))*e.size
		p.y+=38*(1-k)*(1-k)
		FX.stamp(g,FX.ICE,p,Vector2(10,26)*k,a+3*k,Color(Color.WHITE,k))

static func fire_lane(g):
	var wave=g.rain
	var x=g.FIELD.position.x
	var y=wave.y
	var span=g.FIELD.size.x
	var waiting=wave.time>0
	var intensity=1.0 if waiting else 0.5
	var tone=Color("76ffde")
	g.rect(x,y-wave.width,span,2*wave.width,Color(tone,0.15*intensity))
	for sign_y in [-1,1]:
		var edge=y+sign_y*wave.width
		g.rect(x,edge-1,span,2,Color(tone,0.88*intensity))
		g.draw_dashed_line(Vector2(x,edge-sign_y*14),Vector2(x+span,edge-sign_y*14),Color(tone,0.52*intensity),2,12)
	for j in 9:
		var p=Vector2(x+20+fposmod(g.clock*50+j*120,span-40),y)
		g.draw_polyline(PackedVector2Array([p+Vector2(-8,-8),p,p+Vector2(-8,8)]),Color(tone,intensity*0.75),4)
	if waiting:
		for row in g.Leaders.RAIN_ROWS:
			if row==wave.gap or row==wave.gap+1:continue
			var p=Vector2(x,g.FIELD.position.y+(row+0.5)*wave.width)
			g.glow(p,48,FX.EMBER,0.72)
			g.rect(p.x,p.y-19,span,38,Color(FX.EMBER,0.07))
			g.rect(p.x,p.y-19,4,38,Color("ff9151"))
			FX.flame(g,p,35,-PI/2,row)
		var cx=260 if g.player.x>430 else 978
		g.rect(cx-122,y-18,244,36,Color(g.INK,0.94))
		g.mid("火雨  %.1f 秒    ›    安全通道"%wave.time,cx,y+6,17,tone,true)
		g.rect(cx-122,y+17,244*(1-wave.time/g.Leaders.RAIN_LEAD),2,tone)

static func slug_warning(g,w):
	var p=w.p
	var t=clampf(1-w.time/w.life,0,1)
	var edge=Color("329dff") if w.ice else Color("ff2746")
	var timer=Color("b7f9ff") if w.ice else Color("ffb169")
	var ticks=Color("69dfff") if w.ice else Color("ff7777")
	g.draw_circle(p,w.r,Color(edge,0.14+0.04*sin(t*32)))
	g.draw_circle(p,w.r*t,Color(edge,0.27))
	g.draw_arc(p,w.r,0,TAU,92,edge,4)
	g.draw_arc(p,w.r-7,-PI/2,-PI/2+TAU*t,92,timer,3)
	for j in 12:
		var d=Vector2.from_angle(j*TAU/12)
		g.draw_line(p+d*(w.r-15),p+d*(w.r-3),ticks,3)
	g.glow(p,72,edge,0.6)
	if w.ice:
		g.diamond(p,25,Color("092452"),true)
		g.diamond(p,25,ticks)
		FX.stamp(g,SNOW,p,Vector2(32,32))
	else:
		g.diamond(p,20,Color("4a0c1b"),true)
		g.diamond(p,20,g.RED)
		g.mid("!",p.x,p.y+7,22,g.WHITE,true)
	var y=p.y+28 if p.y<590 else p.y-54
	g.rect(p.x-48,y,96,26,Color(g.INK,0.93))
	g.mid(("冰爆" if w.ice else "自爆")+"  %.1f 秒"%w.time,p.x,y+19,15,timer if w.ice else g.WHITE,true)

static func ice_blast(g,e,k):
	# One impact, followed by visual shards only. No lingering ice patch.
	var age=1.0-k
	var wave=1.0-pow(k,5)
	var radius=e.size*wave
	g.glow(e.p,e.size*1.25,Color("2699ff"),0.95*k)
	g.draw_circle(e.p,radius,Color("56caff",0.34*k*k))
	g.draw_arc(e.p,radius,0,TAU,72,Color(COOL,k),8*k)
	var alpha=minf(1.0,2*k)
	for j in 12:
		var a=j*TAU/12-PI/2
		var d=Vector2.from_angle(a)
		var edge=e.p+d*radius
		var length=(61 if j%2==0 else 36)*k
		var point=e.p+d*(radius*(0.82 if j%2==0 else 0.63))
		FX.stamp(g,FX.ICE,point,Vector2(length*0.43,length),a+PI/2,Color(Color.WHITE,alpha))
		if j%2==0:
			g.draw_line(e.p,point,Color(COOL,k*k),3)
			for side in [-1,1]:
				var fork=point+d.rotated(side*0.85)*length*0.4
				g.draw_line(point-d*length*0.2,fork,Color(Color.WHITE,k*k),2)
			FX.spark(g,edge,7*k,Color(Color.WHITE,alpha))
		var mote=e.p+d.rotated(0.18)*(0.22+0.75*age)*e.size
		mote.y-=sin(PI*age)*(14+6*(j%4))
		g.diamond(mote,5*k,Color(g.WHITE,k),true)
	FX.stamp(g,SNOW,e.p,Vector2.ONE*(44+32*wave),0,Color(Color.WHITE,alpha))

static func detonate(g,e,k):
	var t=1.0-k
	var wave=1.0-pow(k,4)
	g.glow(e.p,e.size*1.35,FX.EMBER,0.8*k)
	g.draw_arc(e.p,e.size*wave,0,TAU,64,Color(FX.SUN,k),10*k)
	g.draw_circle(e.p,e.size*wave,Color(FX.EMBER,0.43*k*k))
	for j in 12:
		var angle=j*TAU/12
		var p=e.p+Vector2.from_angle(angle)*e.size*(0.35+0.6*t)*(0.8+0.2*sin(17*j))
		var span=(80+24*(j%3))*k
		FX.puff(g,p+Vector2.UP*t*68,span,Color("4a2636",k),1)
		FX.flame(g,p,span,angle+PI/2,j,k)
		var mote=e.p+Vector2.from_angle(angle+0.1)*wave*e.size
		g.rect(mote.x,mote.y,6*k,6*k,Color(FX.SUN,k))
	FX.flame(g,e.p+Vector2.UP*30,153*k,0,0,k)
