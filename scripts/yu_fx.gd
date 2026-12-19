extends "res://scripts/sui_strokes.gd"

const Batch=preload("res://scripts/fx_batch.gd")
const VERMILION=Color("ff4732")
const ROSE=Color("ff9a88")
const SOOT=Color("37142a")
const FIRE=Color("ffab46")

static func fleck_b(b,p,axis,w,c):
	if axis.length_squared()<0.04 or w<0.1 or c.a<=0.002:return
	var side=axis.normalized().orthogonal()*w
	b.quad(p-axis*0.7,p+side,p+axis,p-side,c)

static func star_b(b,p,length,width,angle,color):
	if minf(length,width)<0.2 or color.a<=0.002:return
	var a=Vector2.from_angle(angle)*length
	var side=a.orthogonal()*(width/length)
	var c=a*0.19
	var d=side*0.19
	b.quad(p+a,p+d,p-a,p-d,color)
	b.quad(p+side,p+c,p-side,p-c,color)

static func ribbon_b(b,p,r,start,span,width,c,ratio=1.0):
	if absf(span)<0.04 or r<1 or width<0.25 or c.a<=0.01:return
	var n=clampi(ceili(absf(span)*r/7.5),8,36)
	var base=b.strip_begin()
	for i in n+1:
		var u=float(i)/n
		var a=start+u*span
		var vx=cos(a)
		var vy=sin(a)*ratio
		var ink=width*pow(maxf(0.002,sin(PI*u)),0.72)*(0.62+0.68*u)
		b.strip_push(p+Vector2(vx*r,vy*r),p+Vector2(vx*maxf(0.3,r-ink),vy*maxf(0.3,r-ink)),c,c)
	b.strip_end(base,n)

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
	t=floorf(t*14)/14.0
	var b=Batch.new()
	b.line(start,end,13.0,Color(SOOT,0.51*a))
	b.line(start,end,7.0,Color(VERMILION,0.54*a))
	for i in range(count+1):
		var phase=t*1.34+i*0.619
		var u=fposmod(phase,1.0)
		var q=start.lerp(end,float(i)/count)
		var side=1 if i%2==0 else -1
		var sway=side*(5.0+3.0*sin(phase*TAU))
		var h=q+n*sway*0.63
		b.glow(q,19,VERMILION,0.40*a)
		var height=10+12*sin(u*PI)+4*cos(i*5.0)
		var ash=(h+n*(sway*0.81)+Vector2(4*sin(i+5*u),-height-12*u)).round()
		var fade=a*sin(PI*u)
		b.rect(ash.x,ash.y,3,5,Color(SOOT,0.72*fade))
		b.rect(ash.x+1,ash.y+1,2,2,Color(FIRE,fade))
		for j in 4:
			var v=j/4.0
			var x=sway*(0.28*sin(u*TAU+v*6)+v*0.63)
			var tip=(h+Vector2(x,-height*v)+n*side*(j-1)).round()
			var w=5-j
			var hh=ceilf(height*0.29)
			b.rect(tip.x-w,tip.y-hh,w*2,hh+1,Color(SOOT if j==3 else VERMILION,0.73*a))
			b.rect(tip.x-w+1,tip.y-hh+1,w,hh,Color([LIGHT,FIRE,ROSE,VERMILION][j],a*0.86))
		var coal=(q+n*sin(phase*6.4)*1.5).round()
		b.rect(coal.x-1,coal.y-2,3,5,Color(LIGHT,a*0.90))
	b.line(start,end,2.7,Color(ROSE,0.89*a))
	b.line(start,end,1.3,Color(LIGHT,0.93*a))
	b.flush(g)

static func field(g):
	var t=clock(g)
	if g.buffs[2]>0:wall(g,t)
	var p=g.player
	var r=g.sui.AURA
	var b=Batch.new()
	b.arc_ring(p,r,0,TAU,1.1,Color(VERMILION,0.20),48)
	for i in 8:
		var angle=i*TAU/8+t*0.23
		ribbon_b(b,p,r+0.7,angle,0.23,2,Color(ROSE,0.35))
	b.flush_polys(g)

static func operator(g):
	var hearth=g.buffs[2]>0
	if not hearth and g.buffs[0]<=0:return
	var p=g.player+Vector2.UP*19
	var t=clock(g)
	var r=49+1.3*sin(t*3)
	var col=ROSE if hearth else Color("fbe9cc")
	var rim=VERMILION if hearth else Color("dfccff")
	var b=Batch.new()
	b.circle(p,r,Color(rim,0.08),28)
	b.arc_ring(p,r,0,TAU,1.3,Color(col,0.52),36)
	for i in 3:
		var a=i*TAU/3+0.32*sin(1.4*t)
		ribbon_b(b,p,r-0.6,a,1.37,6,Color(col,0.21))
		ribbon_b(b,p,r+1,a,0.91,2.2,Color(LIGHT,0.72))
		var q=p+Vector2.from_angle(a)*r
		b.glow(q,17,rim,0.65)
		star_b(b,q,3,6,0.1,LIGHT)
	for i in 11:
		var u=fposmod(0.59*t+i*0.741,1)
		var phi=i*2.4+u*0.3
		var q=p+Vector2.from_angle(phi)*r*0.82+Vector2.UP*(u*17-9)
		b.diamond(q,2,Color(col,0.85*sin(u*PI)))
	b.flush(g)

static func heat_mark(g,e,p):
	var lit=e.get("scorch",0)>0
	var count=6 if e.boss>=0 else 4
	var center=p+Vector2(0,19)
	var b=Batch.new()
	b.circle(center,7,DARK,12)
	b.arc_ring(center,5.9,0,TAU,1.0,Color(FIRE,0.58),14)
	for j in count:
		var a=TAU*(float(j)/count)-PI/2
		b.arc_ring(center,6.2,a+0.09,TAU/count-0.18,2.0,
			GOLD if lit else (VERMILION if j<e.heat else Color("69323a")),5)
	if lit:b.glow(center,14,VERMILION,0.7)
	fleck_b(b,center,Vector2(0,-4),2.3,GOLD if lit else FIRE)
	b.flush(g)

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
	var b=Batch.new()
	b.poly(edge,Color(SOOT,k*0.33))
	edge.append(edge[0])
	b.polyline(edge,7,Color(VERMILION,flash*0.48))
	b.polyline(edge,2.0,Color(ROSE,flash))
	for i in 20:
		var v=Vector2.from_angle(i*TAU/20)
		var q=p+v*r*(0.91-0.71*smoothstep(0,0.45,a))
		var l=r*(0.16+0.1*cos(i*4))*flash
		fleck_b(b,q,-v*l+v.orthogonal()*l*0.42,11*flash,Color(VERMILION,flash*0.55))
		fleck_b(b,q,-v*l,4.4*flash,Color(GOLD,flash*0.82))
		var dust=p+v*r*(0.53+a*0.43+0.11*sin(i*32))
		b.circle(dust,10+13*a,Color(SOOT,0.31*k),10)
		if i%2==0:
			var chip=dust+Vector2.UP*(19*a)
			b.glow(chip,15,VERMILION,0.55*k)
			b.line(chip,chip-v*6,4,Color(ROSE,k))
	b.arc_ring(p,r*(0.48+0.46*a),0,TAU,1.6,Color(ROSE,k*0.56),28,0.91)
	b.flush(g,false)

static func blaze(g,f,k):
	var big=f.kind=="blaze"
	var p=f.p+Vector2.UP*(11 if big else 5)
	var age=1.0-k
	var r=f.size
	var b=Batch.new()
	b.glow(p,r,VERMILION,k*0.89)
	b.glow(p,0.63*r,GOLD,k*0.74)
	if big:
		ribbon_b(b,p,r*(0.46+0.6*age),age*3,4.73,16*k,Color(VERMILION,0.83*k),0.79)
		b.arc_ring(p,r*(0.3+age*0.85),0,TAU,2.1,Color(FIRE,0.85*k),24,0.70)
		star_b(b,p,22*k,31*k,0.12,Color(LIGHT,k))
	for i in (12 if big else 5):
		var q=p+Vector2(sin(i*2.4)*0.53,-age*0.83+0.18*cos(i*4.3))*r
		var v=Vector2(cos(i*2.4+5*age)*7,-r*0.32)
		fleck_b(b,q,v,r*0.13*k,Color(VERMILION,k*0.87))
		fleck_b(b,q,v*0.7,r*0.085*k,Color(FIRE,k))
		b.diamond(q+v,1+1.6*k,Color(LIGHT,k))
	b.flush(g)
