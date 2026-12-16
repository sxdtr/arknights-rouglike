extends RefCounted

# Shared drawing primitives. They never advance the simulation or consume
# random numbers. Only ambient motion follows the visual effects setting.
const D=preload("res://scripts/data.gd")
const DARK=Color("100f20")
const GOLD=Color("ffd987")
const LIGHT=Color("fffde6")

static func clock(g):
	return g.run_time if g.smooth_camera else 0.0

# An asymmetric pointed glint. A negative silhouette reads well on bright ink.
static func star(g,p,length,width,angle,color):
	if minf(length,width)<0.2 or color.a<=0:return
	var a=Vector2.from_angle(angle)*length
	var b=a.orthogonal()*(width/length)
	# Two convex diamonds keep tiny highlights stable even at a shallow
	# angle and at fractional positions near the right edge of the arena.
	var c=a*0.19
	var d=b*0.19
	g.draw_colored_polygon(PackedVector2Array([p+a,p+d,p-a,p-d]),color)
	g.draw_colored_polygon(PackedVector2Array([p+b,p+c,p-b,p-c]),color)

static func fleck(g,p,axis,w,c):
	if axis.length_squared()<0.04 or w<0.1 or c.a<=0:return
	var side=axis.normalized().orthogonal()*w
	g.draw_colored_polygon(PackedVector2Array([p-axis*0.7,p+side,p+axis,p-side]),c)

static func oval(g,p,r,ratio,angle,c,w=1.0):
	if r<1 or c.a<=0:return
	g.draw_set_transform(p,angle,Vector2(1,ratio))
	g.draw_arc(Vector2.ZERO,r,0,TAU,36,c,w,true)
	g.draw_set_transform(Vector2.ZERO)

# The inner and outer vertices share an angular parameter, so both edges
# come to a smooth point even on a short or mirrored arc.
static func ribbon(g,p,r,start,span,width,c,ratio=1.0):
	if absf(span)<0.04 or r<1 or width<0.25 or c.a<=0.01:return
	var n=clampi(ceili(absf(span)*r/6),10,44)
	var path=PackedVector2Array()
	path.resize(n*2)
	var scale=Vector2(1,ratio)
	for i in range(n+1):
		var u=float(i)/n
		var v=Vector2.from_angle(start+u*span)*scale
		path[i]=p+v*r
		if i>0 and i<n:
			var ink=width*pow(sin(PI*u),0.72)*(0.62+0.68*u)
			path[2*n-i]=p+v*maxf(0.3,r-ink)
	g.draw_colored_polygon(path,c)

static func flare(g,p,size,age,col):
	var fade=1.0-age
	g.glow(p,size,col,0.8*fade)
	var r=size*maxf(0.0,1.0-age*1.9)
	star(g,p,r*0.74,r*0.62,-0.8,Color(LIGHT,fade))
	for i in 7:
		var dir=Vector2.from_angle(i*2.4)
		var q=p+dir*size*(0.12+age*0.79)*(0.70+0.22*sin(i*4))
		fleck(g,q,dir*size*0.19*fade,1.5*fade,Color(col if i%2 else LIGHT,fade))

# Fade up from the source point. The feathered end is fully transparent.
static func shaft(g,p,delta,w,c):
	var side=delta.normalized().orthogonal()*w
	var fade=Color(c,0)
	g.draw_polygon(PackedVector2Array([p-side,p+side,p+delta+side*0.45,p+delta-side*0.45]),
		PackedColorArray([c,c,fade,fade]))
