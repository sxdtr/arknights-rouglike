extends "res://scripts/sui_strokes.gd"

const Batch=preload("res://scripts/fx_batch.gd")

# Ink lives below actors and hostile shots. Follow the cast clock and never
# draw from combat RNG, including when a paused game redraws the frame.
const BLACK=Color("03050b")
const SLATE=Color("262e3a")
const WASH=Color("646963")
const PAPER=Color("eee9d6")
const OCHRE=Color("c39249")

static func bead_b(b,g,p,r,color):
	var w=roundi(r)
	if w<1 or color.a<0.02 or not g.FIELD.grow(-w).has_point(p):return
	var q=p.round()
	b.rect(q.x-w,q.y-w+1,w*2,2*w-1,color)
	if w>1:b.rect(q.x-w+1,q.y-w,2*w-2,2*w+1,color)

static func fleck_b(b,p,axis,w,c):
	if axis.length_squared()<0.04 or w<0.1 or c.a<=0.002:return
	var side=axis.normalized().orthogonal()*w
	b.quad(p-axis*0.7,p+side,p+axis,p-side,c)

static func ribbon_b(b,p,r,start,span,width,c,ratio=1.0):
	if absf(span)<0.04 or r<1 or width<0.25 or c.a<=0.01:return
	var n=clampi(ceili(absf(span)*r/7.5),10,36)
	var base=b.strip_begin()
	for i in n+1:
		var u=float(i)/n
		var a=start+u*span
		var vx=cos(a)
		var vy=sin(a)*ratio
		var ink=width*pow(maxf(0.002,sin(PI*u)),0.72)*(0.62+0.68*u)
		b.strip_push(p+Vector2(vx*r,vy*r),p+Vector2(vx*maxf(0.3,r-ink),vy*maxf(0.3,r-ink)),c,c)
	b.strip_end(base,n)

static func shaft_b(b,p,delta,w,c):
	if delta.length_squared()<0.04:return
	var side=delta.normalized().orthogonal()*w
	var fade=Color(c,0)
	b.poly_colors(PackedVector2Array([p-side,p+side,p+delta+side*0.45,p+delta-side*0.45]),
		PackedColorArray([c,c,fade,fade]))

static func bead(g,p,r,color):
	var b=Batch.new()
	bead_b(b,g,p,r,color)
	b.flush_polys(g)

# A pale edge breaks up into dry, parallel hairs as the brush lifts.
static func sweep_b(b,p,r,start,arc,w,color,rim,a,aspect=1.0):
	if a<0.02 or r<4:return
	ribbon_b(b,p,r,start,arc,w,Color(color,a),aspect)
	ribbon_b(b,p,r-1,start+arc*0.06,arc*0.82,1.7,Color(rim,a*0.91),aspect)
	for j in 7:
		var u=0.05+0.1*j
		var offset=sin(PI*u)*w*(0.22+fposmod(j*0.382,0.52))
		var length=0.12+0.16*sin(0.47*j)
		ribbon_b(b,p,r-offset,start+arc*u,arc*length,1+(j%2),Color(rim,a*0.47),aspect)

static func sweep(g,p,r,start,arc,w,color,rim,a,aspect=1.0):
	var b=Batch.new()
	sweep_b(b,p,r,start,arc,w,color,rim,a,aspect)
	b.flush_polys(g)

static func opening(g,p,time):
	var t=clampf((time-0.12)/0.38,0.0,1.0)
	var a=smoothstep(0,0.1,t)*(1-smoothstep(0.58,1,t))
	if a<0.01:return
	var b=Batch.new()
	# The two stones pull opposite brush tails out of the falling ink.
	var r=36+125*(1.0-pow(1.0-t,2.3))
	var axis=Vector2(1.0,0.73)
	for i in 2:
		var phi=i*PI-1.54+2.55*t
		var color=BLACK if i==0 else PAPER
		var rim=GOLD if i==0 else OCHRE
		sweep_b(b,p,r+14,phi-2.69,2.94,48,SLATE,WASH,0.92*a,axis.y)
		if i==0:
			ribbon_b(b,p,r+5,phi-2.52,2.76,51,Color(PAPER,0.75*a),axis.y)
		sweep_b(b,p,r,phi-2.45,2.69,39,color,rim,0.98*a,axis.y)
		var q=(p+Vector2.from_angle(phi)*(r-13)*axis).round()
		b.circle(q,15,Color(rim,a),16)
		b.circle(q,14,Color(color,a),16)
		b.arc_ring(q,11,3.4,1.4,2.0,Color(rim,a),9)
		bead_b(b,g,q+Vector2(-4,-7),2,Color(LIGHT,a))
		for j in 13:
			var v=Vector2.from_angle(phi-j*0.19)
			var pos=p+v*axis*(r+10+12*sin(j*6.54))
			bead_b(b,g,pos,1+j%3,Color(rim,a))
			fleck_b(b,pos,-v.orthogonal()*(5+j%8),2+j%3,Color(color,a*0.74))
	for j in 32:
		var d=Vector2.from_angle(j*2.4)
		var speed=0.65+0.53*absf(sin(j*17.3))
		var q=p+d*(50+t*308*speed)*axis
		var c=Color([BLACK,SLATE,BLACK,OCHRE,PAPER][j%5],a*0.84)
		if not g.FIELD.grow(-18).has_point(q):continue
		fleck_b(b,q,d*(10+15*speed),1+j%6,c)
		bead_b(b,g,q+d*26,2+j%4,c)
		bead_b(b,g,q+d*34+d.orthogonal()*6,1+j%2,c)
	for i in 3:
		ribbon_b(b,p,r*1.36,t+i*TAU/3,1.85,4,Color(GOLD,0.75*a),axis.y)
	b.flush_polys(g)

# One print per stone. The periodic damage of 取势 carries no stone index.
static func burst(g,f):
	var k=f.time/f.life
	var t=1.0-k
	var a=smoothstep(0.0,0.64,k)
	var p=f.p
	var large=f.style==2
	var u=1.0-pow(1.0-t,4)
	var r=(73 if large else 57)*(0.51+u*0.49)
	var phi=f.angle+f.index*1.57
	var aspect=Vector2(1,0.74)
	var black=Color(BLACK,0.91*a)
	var b=Batch.new()
	b.circle(p,r*0.53,black,20)
	var count=(15 if large else 11) if g.smooth_camera else 6
	for j in count:
		var d=Vector2.from_angle(phi+j*2.4)
		var v=d*aspect
		var length=r*(0.6+0.42*absf(sin(5.71*j+phi)))
		var q=p+v*length
		var width=(6+j%8)*a
		fleck_b(b,p+v*(length*0.53),v*length*0.74,width*1.45,black)
		bead_b(b,g,q,width*0.79,black)
		var ink=Color(PAPER if j%3==0 else OCHRE,0.83*a)
		fleck_b(b,q-d*(3+width),v*(5+width),2.1,ink)
		if g.smooth_camera:
			var spit=q+v*r*u*(0.47+j%3*0.19)+Vector2.UP*(sin(PI*t)*17)
			fleck_b(b,q.lerp(spit,0.38),v*(11+j%7),2+j%4,black)
			bead_b(b,g,spit,2+j%5,black)
			bead_b(b,g,spit+d*9+v.orthogonal()*4,1+j%3,ink)
			bead_b(b,g,spit+d*18,1+j%2,black)
	var spin=phi+(1.5*t if g.smooth_camera else 0.0)
	sweep_b(b,p,r,spin,3.9,13,BLACK,PAPER,a,aspect.y)
	ribbon_b(b,p,r-6,spin+3.6,2.25,5,Color(GOLD,a),aspect.y)
	if large:
		# Keep the outer rim exactly on the damage radius, independent of
		# the half-body trigger adjustment to the other two skills.
		var edge=f.size*lerpf(0.27,1.0,smoothstep(0,0.55,t))
		b.arc_ring(p,edge,0,TAU,1.3,Color(GOLD,0.43*a),52)
		for side in 2:
			var start=spin+side*PI
			ribbon_b(b,p,edge,start,2.69,21*k,Color(BLACK,0.91*a))
			ribbon_b(b,p,edge-2,start+0.58,1.75,5.3*k,Color(PAPER,0.93*a))
			ribbon_b(b,p,edge-6,start+0.89,1.18,1.6*k,Color(GOLD,a))
			for j in 8:
				var dir=Vector2.from_angle(start+1.5+0.13*j)
				var q=p+dir*(edge-2-j%4)
				fleck_b(b,q,dir.orthogonal()*(9+j%5),3+j%4,black)
				bead_b(b,g,q-dir*(12+j%3),1+j%2,Color(PAPER,a))
	elif f.style==0 and not f.hits.is_empty():
		# Targets can be farther from the stone now. Ink traces that gap.
		var end=f.hits[0]
		if p.distance_squared_to(end)>4:
			shaft_b(b,p,end-p,6,black)
			shaft_b(b,p,end-p,1.6,Color(GOLD,a))
	elif f.style==1:
		var axis=Vector2.from_angle(f.angle)
		for side in [-1,1]:
			var end=p+axis*side*f.size*(0.64+0.36*smoothstep(0,0.30,t))
			for j in 7:
				var d=axis.rotated(sin(13.2*j)*0.87)*side
				var q=end+d*r*u*0.62
				fleck_b(b,end.lerp(q,0.6),d*r*0.46,3+j%3,black)
				bead_b(b,g,q+d*8,1+j%4,black)
				bead_b(b,g,q,1+j%2,Color(GOLD,a))
	b.flush_polys(g)
