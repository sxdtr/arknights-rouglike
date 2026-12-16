extends "res://scripts/sui_strokes.gd"

const VERMILION=Color("ff4732")
const ROSE=Color("ff9a88")
const SOOT=Color("37142a")
const FIRE=Color("ffab46")

# Use the very same plane as the projectile and heat checks in Yu.across.
static func wall(g,t):
	var n=g.sui.normal
	var d=n.orthogonal()
	var p=g.sui.origin
	var edges=PackedVector2Array([g.FIELD.position,Vector2(g.FIELD.end.x,g.FIELD.position.y),
		g.FIELD.end,Vector2(g.FIELD.position.x,g.FIELD.end.y)])
	var spans=Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p-d*1400,p+d*1400]),edges)
	if spans.is_empty():return
	var start=spans[0][0]
	var end=spans[0][-1]
	var length=start.distance_to(end)
	if length<1:return
	var count=ceili(length/13.0)
	var a=smoothstep(0.0,0.27,g.buffs[2])
	# The straight core marks the collision plane. The curls above it
	# advance at a lower frame rate to match the operator sprites.
	t=floorf(t*14)/14.0
	g.draw_line(start,end,Color(SOOT,0.51*a),13)
	g.draw_line(start,end,Color(VERMILION,0.54*a),7)
	for i in range(count+1):
		var phase=t*1.34+i*0.619
		var u=fposmod(phase,1.0)
		var q=start.lerp(end,float(i)/count)
		var side=1 if i%2==0 else -1
		var sway=side*(5.0+3.0*sin(phase*TAU))
		var h=q+n*sway*0.63
		g.glow(q,19,VERMILION,0.40*a)
		var height=10+12*sin(u*PI)+4*cos(i*5.0)
		var ash=(h+n*(sway*0.81)+Vector2(4*sin(i+5*u),-height-12*u)).round()
		var fade=a*sin(PI*u)
		g.rect(ash.x,ash.y,3,5,Color(SOOT,0.72*fade))
		g.rect(ash.x+1,ash.y+1,2,2,Color(FIRE,fade))
		# Four offset tiers with a bright narrow heart, dark tips and
		# detached coals. The rising edge stays vertical on diagonal casts.
		for j in 4:
			var v=j/4.0
			var x=sway*(0.28*sin(u*TAU+v*6)+v*0.63)
			var tip=(h+Vector2(x,-height*v)+n*side*(j-1)).round()
			var w=5-j
			var hh=ceilf(height*0.29)
			g.rect(tip.x-w,tip.y-hh,w*2,hh+1,Color(SOOT if j==3 else VERMILION,0.73*a))
			g.rect(tip.x-w+1,tip.y-hh+1,w,hh,Color([LIGHT,FIRE,ROSE,VERMILION][j],a*0.86))
		var coal=(q+n*sin(phase*6.4)*1.5).round()
		g.rect(coal.x-1,coal.y-2,3,5,Color(LIGHT,a*0.90))
	g.draw_line(start,end,Color(ROSE,0.89*a),2.7)
	g.draw_line(start,end,Color(LIGHT,0.93*a),1.3)

static func field(g):
	var t=clock(g)
	if g.buffs[2]>0:wall(g,t)
	var p=g.player
	var r=g.sui.AURA
	g.draw_arc(p,r,0,TAU,80,Color(VERMILION,0.20),1.1,true)
	for i in 8:
		var angle=i*TAU/8+t*0.23
		ribbon(g,p,r+0.7,angle,0.23,2,Color(ROSE,0.35))

# A translucent shell with glints, leaving the face and hand readable.
static func operator(g):
	var hearth=g.buffs[2]>0
	if not hearth and g.buffs[0]<=0:return
	var p=g.player+Vector2.UP*19
	var t=clock(g)
	var r=49+1.3*sin(t*3)
	var col=ROSE if hearth else Color("fbe9cc")
	var rim=VERMILION if hearth else Color("dfccff")
	g.draw_circle(p,r,Color(rim,0.08))
	g.draw_arc(p,r,0,TAU,56,Color(col,0.52),1.3,true)
	for i in 3:
		var a=i*TAU/3+0.32*sin(1.4*t)
		ribbon(g,p,r-0.6,a,1.37,6,Color(col,0.21))
		ribbon(g,p,r+1,a,0.91,2.2,Color(LIGHT,0.72))
		var q=p+Vector2.from_angle(a)*r
		g.glow(q,17,rim,0.65)
		star(g,q,3,6,0.1,LIGHT)
	for i in 11:
		var u=fposmod(0.59*t+i*0.741,1)
		var phi=i*2.4+u*0.3
		var q=p+Vector2.from_angle(phi)*r*0.82+Vector2.UP*(u*17-9)
		g.diamond(q,2,Color(col,0.85*sin(u*PI)),true)

static func heat_mark(g,e,p):
	var lit=e.get("scorch",0)>0
	var count=6 if e.boss>=0 else 4
	var center=p+Vector2(0,19)
	g.draw_circle(center,7,DARK)
	g.draw_arc(center,5.9,0,TAU,16,Color(FIRE,0.58),1)
	for j in count:
		var a=TAU*(float(j)/count)-PI/2
		g.draw_arc(center,6.2,a+0.09,a+TAU/count-0.09,5,
			GOLD if lit else (VERMILION if j<e.heat else Color("69323a")),2.0,true)
	if lit:g.glow(center,14,VERMILION,0.7)
	fleck(g,center,Vector2(0,-4),2.3,GOLD if lit else FIRE)

# The stepped border is the cast flash, not a second lingering damage zone.
static func feast(g,f,k):
	var a=1.0-k
	var p=f.p
	var r=f.size*(0.94+0.06*smoothstep(0,0.16,a))
	var edge=PackedVector2Array()
	for i in 4:
		for v in [Vector2(-1,-5),Vector2(1,-5),Vector2(1,-3),Vector2(3,-3),Vector2(3,-1)]:
			edge.append(p+v.rotated(i*PI/2)*r/5)
	var flash=smoothstep(0.22,0.83,k)
	g.draw_colored_polygon(edge,Color(SOOT,k*0.33))
	edge.append(edge[0])
	g.draw_polyline(edge,Color(VERMILION,flash*0.48),7,true)
	g.draw_polyline(edge,Color(ROSE,flash),2.0,true)
	for i in 20:
		var v=Vector2.from_angle(i*TAU/20)
		var q=p+v*r*(0.91-0.71*smoothstep(0,0.45,a))
		var l=r*(0.16+0.1*cos(i*4))*flash
		fleck(g,q,-v*l+v.orthogonal()*l*0.42,11*flash,Color(VERMILION,flash*0.55))
		fleck(g,q,-v*l,4.4*flash,Color(GOLD,flash*0.82))
		var dust=p+v*r*(0.53+a*0.43+0.11*sin(i*32))
		g.draw_circle(dust,10+13*a,Color(SOOT,0.31*k))
		if i%2==0:
			var chip=dust+Vector2.UP*(19*a)
			g.glow(chip,15,VERMILION,0.55*k)
			g.draw_line(chip,chip-v*6,Color(ROSE,k),4)
	oval(g,p,r*(0.48+0.46*a),0.91,0,Color(ROSE,k*0.56),1.6)

static func blaze(g,f,k):
	var big=f.kind=="blaze"
	var p=f.p+Vector2.UP*(11 if big else 5)
	var age=1.0-k
	var r=f.size
	g.glow(p,r,VERMILION,k*0.89)
	g.glow(p,0.63*r,GOLD,k*0.74)
	if big:
		ribbon(g,p,r*(0.46+0.6*age),age*3,4.73,16*k,Color(VERMILION,0.83*k),0.79)
		oval(g,p,r*(0.3+age*0.85),0.70,0,Color(FIRE,0.85*k),2.1)
		star(g,p,22*k,31*k,0.12,Color(LIGHT,k))
	for i in (12 if big else 5):
		var q=p+Vector2(sin(i*2.4)*0.53,-age*0.83+0.18*cos(i*4.3))*r
		var v=Vector2(cos(i*2.4+5*age)*7,-r*0.32)
		fleck(g,q,v,r*0.13*k,Color(VERMILION,k*0.87))
		fleck(g,q,v*0.7,r*0.085*k,Color(FIRE,k))
		g.diamond(q+v,1+1.6*k,Color(LIGHT,k),true)
