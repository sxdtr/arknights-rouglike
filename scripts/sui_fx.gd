extends RefCounted

const D=preload("res://scripts/data.gd")
const Ink=preload("res://scripts/sui_ink.gd")
const Bloom=preload("res://scripts/dusk_bloom.gd")
const Fists=preload("res://scripts/chongyue_fx.gd")
const Azure=preload("res://scripts/ling_ink_fx.gd")
const Nian=preload("res://scripts/nian_fx.gd")
const Yu=preload("res://scripts/yu_fx.gd")
const Shu=preload("res://scripts/shu_fx.gd")
const Wang=preload("res://scripts/wang_fx.gd")
const Strokes=preload("res://scripts/sui_strokes.gd")
const DARK=Color("101422")
const SUN=Color("ffd27d")
const WHITE=Color("ffffe7")
const ZERO=Vector2.ZERO

static func companions(g):
	Ink.companions(g)

static func projectile(g,b):
	if b.style=="go_stone":Wang.projectile(g,b)
	else:Ink.trail(g,b)

static func field(g):
	match g.selected:
		D.NIAN:
			if g.buffs[2]>0:Nian.iron(g)
		D.SHU:Shu.field(g)
		D.YU:Yu.field(g)
		D.WANG:Wang.board(g)
		D.CHONGYUE:
			if g.sui.automatic(2):Fists.mountains(g)
		D.LING:
			if g.sui.merging>0:Ink.pool(g,g.sui.center,73,0.91,g.run_time)
			for e in g.enemies:
				if e.get("bind",0.0)>0:Azure.pool(g,e)
		D.DUSK:
			if g.buffs[2]>0:Ink.pool(g,g.player+Vector2.DOWN*14,62,0.85,g.run_time)
			if g.buffs[1]>0:
				for i in 12:
					var a=g.run_time*0.22+TAU*i/12
					g.draw_arc(g.player,g.sui.FLOOD,a,a+0.38,14,Color(Ink.MINT,0.28),1.2,true)

static func marks(g,e,lift):
	var p=e.p+Vector2.UP*lift
	if e.get("truce",0)>0:
		var mark=p+Vector2(e.r+3,-28)
		g.diamond(mark,7,DARK,true)
		g.diamond(mark,6,SUN)
		g.draw_line(mark-Vector2(2,3),mark+Vector2(2,3),SUN,1.4)
	if lift>0:Fists.airborne(g,p,lift)
	if e.get("bind",0)>0:Azure.binds(g,e,p)
	if e.get("heat",0)>0 or e.get("scorch",0)>0:Yu.heat_mark(g,e,p)
	if e.get("drain_left",0)>0 or e.get("go_slow",0)>0:
		Wang.piece(g,p+Vector2(-e.r-2,-26),4.6,e.get("drain_left",0)>0)

static func operator(g):
	var p=g.player+Vector2.UP*18
	var t=g.clock if g.smooth_camera else 0.0
	match g.selected:
		D.NIAN:Nian.operator(g)
		D.YU:Yu.operator(g)
		D.LING:
			if g.buffs[0]>0:
				for i in 3:
					var a=t*4+TAU*i/3
					var v=Vector2.RIGHT.rotated(a)*Vector2(39,27)
					g.glow(p+v,14,SUN,0.55)
					g.diamond(p+v,3,SUN,true)
		D.SHU:Shu.operator(g)

static func beam(g,f,k):
	var p=f.p
	var a=f.source
	var dir=a.direction_to(p)
	var col=Ink.CYAN if g.selected==D.LING and f.color!=g.GOLD else f.color
	var end=p.lerp(a,pow(1.0-k,0.35))
	g.draw_line(end,p,Color(DARK,0.67*k),7)
	g.draw_line(end,p,Color(col,k),3.4)
	g.draw_line(end,p,Color(WHITE,k),1.35)
	for i in 5:
		var v=a.lerp(p,fposmod(i*0.2+1-k,1.0))+dir.orthogonal()*sin(5.0*i)*6
		g.diamond(v,2.5,Color(col,k),true)

static func ring(g,p,r,col,k):
	var alpha=smoothstep(0,0.58,k)
	g.draw_arc(p,r*(1.0-k*k),0,TAU,60,Color(col,alpha*0.85),2.2,true)
	for j in 8:
		var dir=Vector2.RIGHT.rotated(j*PI/4)
		var q=p+dir*r*(1.0-k*0.66)
		g.draw_line(q,q+dir*k*17,Color(col,alpha),1.8)
		g.diamond(q,1+3*k,Color(col,alpha),true)

# The streak is attached to the grip, never to a stale cast position.
static func thrust(g,grip,id,s):
	g.draw_set_transform(ZERO)
	var harvest=id==D.SHU
	var boost=g.buffs[2 if harvest else 1]>0
	var t=g.motion.phase
	var a=smoothstep(0.02,0.21,t)*(1.0-smoothstep(0.42,0.82,t))
	if a<0.02:return
	var d=g.motion.direction
	var side=d.orthogonal()
	var tip=(grip+d*(44 if harvest else 38)*s).round()
	var hue=Shu.LEAF if harvest else Yu.VERMILION
	var light=Shu.RICE if harvest else Yu.FIRE
	var back=tip-d*minf(46,23+52*t)*s
	g.glow(tip,(23 if boost else 15)*s,hue,a*0.65)
	for signum in [-1,1]:
		var parallel=side*signum
		var base=(back+parallel*(10 if boost else 8)*s).round()
		var point=(tip+(parallel*2+d*5)*s).round()
		g.draw_line(base,point,Color(hue,0.42*a),4*s)
		g.draw_line(base+d*6*s,point,Color(light,0.93*a),1.5*s)
		for j in (5 if boost else 3):
			var u=fposmod(t*1.45+0.38*j+0.127*signum,1.0)
			var q=(back.lerp(tip,u)+parallel*(8+4*sin(j+u*3))*s).round()
			if harvest and j%2:
				Shu.leaf(g,q,d.angle()+signum*0.38,7*s,Color(hue,a))
			else:
				g.draw_line(q,q+d*(3+j)*s,Color(light,a),2*s)
	Strokes.star(g,tip+d*2*s,10*a*s,6*a*s,d.angle(),Color(WHITE,a))

static func effect(g,f,k):
	var p=f.p
	var r=f.size
	var a=f.angle
	var color=f.color
	var age=1.0-k
	match f.kind:
		"azure_cast":Azure.cast(g,f,k)
		"azure_stroke":Azure.stroke(g,f,k)
		"azure_bloom":Azure.splash(g,f,k)
		"sui_link":
			if g.selected==D.SHU:Shu.return_light(g,f,k)
			else:beam(g,f,k)
		"rice_heal":Shu.heal(g,f,k)
		"sow":Shu.sow(g,f,k)
		"ink_arc","dragon_arc":Ink.crescent(g,f,k)
		"ink_cut":Ink.cut(g,f,k)
		"ink_bloom":Bloom.burst(g,f,k)
		"ink":
			Ink.splash(g,f,k)
			if f.get("stroke",0)==1:Bloom.spatter(g,f.p,f.size,age,1)
		"sui_hit":
			var hue=Shu.RICE
			if g.selected==D.YU:hue=Yu.FIRE
			if g.selected==D.NIAN:hue=Nian.SKY if f.boost else f.color
			Strokes.flare(g,p,r,age,hue)
		"sui_sweep":Nian.sweep(g,f,k)
		"thrust_guard":
			Strokes.flare(g,p,r,age,Shu.JADE if g.selected==D.SHU else Yu.FIRE)
			Strokes.star(g,p,6*k,15*k,a,Color(WHITE,k))
		"whirlpool","tide":
			Ink.pool(g,p,r*(0.42+0.58*age),k,age)
			g.glow(p,r*0.8,Ink.CYAN,0.33*k)
			for j in 7:
				var pos=p+Vector2(cos(j*3.6)*r*0.60,-age*r*(0.7+0.35*cos(j*1.74)))
				g.draw_line(pos,pos+Vector2.UP*14*k,Color(Ink.CYAN,k),1.4)
		"fist":Fists.punch(g,f,age)
		"uplift":Fists.lift(g,f,age)
		"landing":Fists.land(g,f,age)
		"master_strike":Fists.master(g,f,age)
		"feast":Yu.feast(g,f,k)
		"seal","toast_gold":
			ring(g,p,r,color,k)
			if f.kind=="seal":g.diamond(p,(0.95-k*0.65)*r,Color(SUN,k*0.39))
			if f.kind=="toast_gold":
				Ink.stroke(g,p,r*0.80,-3+age*5,1+age*5,11,Color(SUN,k))
		"blaze","ember":Yu.blaze(g,f,k)
		"go_gate":Wang.gate(g,f,k)
		"go_impact":Wang.impact(g,p,r,age,false)
		"go_hit":Wang.hit(g,f,k)
