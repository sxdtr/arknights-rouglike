extends "res://scripts/sui_strokes.gd"

const Batch=preload("res://scripts/fx_batch.gd")
const SPIRIT=preload("res://art/pixel/hannya.png")
const BARK=Color("410e23")
const BLOOD=Color("c31036")
const CRIMSON=Color("fc3047")
const FANG=Color("ff9a83")
const JADE=Color("0ba67d")
const FOAM=Color("9bffdb")

static func ribbon_b(b,p:Vector2,r:float,start:float,span:float,width:float,c:Color,ratio=1.0):
	if absf(span)<0.04 or r<1 or width<0.25 or c.a<=0.01:return
	var n=clampi(ceili(absf(span)*r/7.5),10,36)
	var base=b.strip_begin()
	for i in range(n+1):
		var u=float(i)/n
		var a=start+u*span
		var vx=cos(a)
		var vy=sin(a)*ratio
		var ink=width*pow(maxf(0.002,sin(PI*u)),0.72)*(0.62+0.68*u)
		b.strip_push(p+Vector2(vx*r,vy*r),p+Vector2(vx*maxf(0.3,r-ink),vy*maxf(0.3,r-ink)),c,c)
	b.strip_end(base,n)

static func fleck_b(b,p:Vector2,axis:Vector2,w:float,c:Color):
	if axis.length_squared()<0.04 or w<0.1 or c.a<=0.002:return
	var side=axis.normalized().orthogonal()*w
	b.quad(p-axis*0.7,p+side,p+axis,p-side,c)

static func star_b(b,p:Vector2,length:float,width:float,angle:float,color:Color):
	if minf(length,width)<0.2 or color.a<=0.002:return
	var a=Vector2.from_angle(angle)*length
	var side=a.orthogonal()*(width/length)
	var c=a*0.19
	var d=side*0.19
	b.quad(p+a,p+d,p-a,p-d,color)
	b.quad(p+side,p+c,p-side,p-c,color)

# Two braided stems with outward curved thorns beneath the guard counters.
static func thorns(g):
	var p=(g.player+Vector2.DOWN*14).round()
	var t=clock(g)
	var scale=Vector2(1,0.56)
	var size=47.0
	var a=0.90+0.09*sin(t*4.2)
	var b=Batch.new()
	b.glow(p,66,BLOOD,0.41*a)
	var vine=PackedVector2Array()
	var twist=PackedVector2Array()
	vine.resize(65)
	twist.resize(65)
	for i in 65:
		var phi=i*TAU/64
		var d=Vector2.from_angle(phi)*scale
		var knot=2.8*sin(phi*12-t*1.4)
		vine[i]=(p+d*(size+knot)).round()
		twist[i]=(p+d*(size-knot)).round()
	b.polyline(twist,5,Color(BARK,a))
	b.polyline(twist,2.5,Color(BLOOD,a))
	b.polyline(vine,4,Color(BARK,a))
	b.polyline(vine,2,Color(CRIMSON,a))
	for i in 24:
		var phi=i*TAU/24+t*0.17
		var d=Vector2.from_angle(phi)
		var tan=d.orthogonal()*(1 if i%2 else -1)
		var q=(p+d*scale*size).round()
		var h=10+4*cos(i*3.8+t*2)
		var v=d*scale*h+Vector2.UP*(3 if d.y<0 else 0)
		var stem=q-tan*4
		var tip=(q+v+tan*6).round()
		b.poly(PackedVector2Array([stem,q+v*0.62,tip,q+v*0.27+tan*3,q+tan*5]),Color(BLOOD,a))
		b.line(stem.round(),(q+v*0.62).round(),2.1,Color(CRIMSON,a))
		b.line((q+v*0.62).round(),tip,1.2,Color(FANG,a))
		if i%3==0:
			var u=fposmod(i*0.312+0.62*t,1.0)
			var ember=(q+v-Vector2(0,u*22)).round()
			b.rect(ember.x,ember.y,2,3,Color(CRIMSON,sin(PI*u)))
			b.glow(q,11,CRIMSON,0.55*a)
	b.flush(g)

static func apparition(g):
	var t=clock(g)
	var dir=g.motion.direction if g.motion.phase<1.0 else g.aim
	var face=signf(dir.x) if absf(dir.x)>0.025 else g.facing
	var a=smoothstep(0,0.2,7.0-g.buffs[2])*smoothstep(0,0.36,g.buffs[2])
	if a<0.01:return
	var p=g.player+Vector2(-10*face,-22)
	var q=(p+Vector2(2*face,-62+3*sin(2.8*t))).round()
	# The head is one pixel sprite. Only the ink outside its silhouette
	# circles around the operator. Both layers are below enemy telegraphs.
	var b=Batch.new()
	b.glow(q,87,JADE,a*0.48)
	for j in 5:
		var r=68+j*4+sin(t*3+j)*2
		var angle=-PI*0.51+0.12*sin(t*3+j*2.4)+j*0.12
		var theta=-PI-angle if face<0 else angle
		ribbon_b(b,p,r,theta,-face*(3.7-j*0.22),11-j*1.8,Color(JADE if j%2==0 else FOAM,a*(0.46-j*0.05)),0.90)
	for j in 8:
		var phi=t*1.4+j*TAU/8
		var d=Vector2.from_angle(phi)
		var s=(p+d*Vector2(77,67)).round()
		fleck_b(b,s,d.orthogonal()*(7+3*sin(phi*3)),1.8,Color(FOAM,a*0.69))
	b.flush(g)
	g.draw_set_transform(q,0,Vector2(-face,1))
	g.draw_texture_rect(SPIRIT,Rect2(-84,-42,168,84),false,Color(1.08,1.17,1.08,0.89*a))
	g.draw_set_transform(Vector2.ZERO)
	var eye=q+Vector2(30*face,7)
	g.glow(eye,14,FOAM,0.61*a)
	var b2=Batch.new()
	star_b(b2,eye,6,2,-0.35*face,Color(LIGHT,a))
	b2.flush_polys(g)

static func disc(g,p,angle,s,face):
	var b=Batch.new()
	# Three amber wakes follow the vertices of the spinning shield.
	for corner in [Vector2(-25,-14),Vector2(19,-22),Vector2(6,31)]:
		var phi=angle+(corner*Vector2(face,1)).angle()
		var tip=(p+Vector2.from_angle(phi)*corner.length()*s).round()
		ribbon_b(b,p,corner.length()*s,phi-1.35*face,1.35*face,3.4*s,Color("fc7634",0.89))
		ribbon_b(b,p,corner.length()*s,phi-0.94*face,0.94*face,1.6*s,Color(GOLD,0.94))
		b.glow(tip,12*s,GOLD,0.7)
		star_b(b,tip,6*s,3*s,phi,Color(LIGHT,0.89))
	b.flush(g)
