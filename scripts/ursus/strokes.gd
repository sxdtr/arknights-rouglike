extends RefCounted

# Combat-space brushwork. Each stroke tapers to a hairline, with a separately
# coloured outer rim. Use the simulation clock throughout so pausing freezes
# both the motes and the impacts. None of the brushwork draws from combat RNG.
const Batch=preload("res://scripts/fx_batch.gd")

static func polar(a,r,y=1.0):
	return Vector2(cos(a),sin(a)*y)*r

static func ink(c,a):
	return Color(c,clampf(c.a*a,0,1))

static func rot(v:Vector2,ca:float,sa:float) -> Vector2:
	return Vector2(v.x*ca-v.y*sa,v.x*sa+v.y*ca)

static func flash_b(b,p,r,c,a,spin=0.0,aspect=0.7):
	if r<=0.3 or a<=0.001:return
	var d=Vector2.from_angle(spin)
	var side=d.orthogonal()*aspect
	var u=d*r
	var v=side*r
	var col=ink(c,a)
	var k=0.135
	var c0=(u+v)*k
	var c1=(-u+v)*k
	var c2=-(u+v)*k
	var c3=(u-v)*k
	b.poly(PackedVector2Array([p+u,p+c0,p+v,p+c1,p-u,p+c2,p-v,p+c3]),col)

static func spark_b(b,p,r,c,a,angle=0.0):
	if r<=0.3 or a<=0.001:return
	b.glow(p,r*1.95,c,0.64*a)
	flash_b(b,p,r,c,a,angle)
	flash_b(b,p,r*0.73,Color("fff9ef"),a,angle,0.55)
	if a>0.1:b.circle(p,maxf(0.8,r*0.1),Color(1,1,1,a),8)

static func dart_b(b,tip,tail,w,c,a,ridge=0.34):
	if a<0.004 or w<=0.05 or tip.distance_squared_to(tail)<0.25:return
	var v=tip.direction_to(tail).orthogonal()*w
	var mid=tip.lerp(tail,ridge)
	b.quad(tip,mid+v,tail,mid-v,ink(c,a))

static func ray_b(b,p,q,r,c,a):
	dart_b(b,p,q,r,c,a*0.33,0.5)
	dart_b(b,p,q,r*0.47,c,a,0.5)
	dart_b(b,p.lerp(q,0.05),q.lerp(p,0.05),r*0.17,Color("fff6e3"),a,0.5)

static func arc_b(b,p,r,start,span,w,outer,inner,alpha,aspect=1.0):
	if r<2 or absf(span)<0.052 or w<0.11 or alpha<0.006:return
	var n=clampi(ceili(absf(span)*sqrt(r)*0.82),6,36)
	var base=b.strip_begin()
	for i in n+1:
		var t=float(i)/n
		var h=pow(maxf(0.002,sin(t*PI)),0.76)
		var a=start+span*t
		var dx=cos(a)
		var dy=sin(a)*aspect
		var width=clampf(w*h,0.088,0.82*r)
		var ox=dx*r
		var oy=dy*r
		var ix=dx*(r-width)
		var iy=dy*(r-width)
		b.strip_push(p+Vector2(ox,oy),p+Vector2(ix,iy),ink(outer,alpha*minf(1,h*3.1)),ink(inner,alpha*minf(1,h*2)))
	b.strip_end(base,n)

static func line_arc_b(b,p,r,start,span,colour,alpha,width=1.0,aspect=1.0):
	if alpha<=0.007 or r<1 or absf(span)<0.02:return
	var n=clampi(ceili(absf(span)*sqrt(r)*0.85),6,48)
	b.arc_ring(p,r,start,span,width,ink(colour,alpha),n,aspect)

static func ring_b(b,p,r,alpha,c,aspect=1.0,offset=0.0):
	var inner=c.lightened(0.6)
	var w=maxf(1.4,r*0.044)
	for j in 3:
		arc_b(b,p,r,offset+TAU*j/3.0,1.79,w,c,inner,alpha,aspect)

static func burst_b(b,p,r,progress,c1,c2,n=12,bias=0.0,aspect=1.0):
	for j in n:
		var t=clampf(progress*1.16-fmod(0.147*j,0.16),0.0,1.0)
		var l=1.0-(1.0-t)*(1.0-t)
		var a=bias+2.399963*j+sin(j*7.71)*0.17
		var axis=polar(a,r*(0.46+0.61*fmod(j*0.731+0.22,1.0)),aspect)
		var tip=p+axis*l+Vector2.DOWN*t*t*r*0.15
		var s=lerpf(0.055,0.36,fmod(0.618*j,1.0))*(1-t)
		dart_b(b,tip,tip-axis*s,1.05+(j%3)*0.48,c1 if j%3==0 else c2,1-t*t)
		if j%3==0:flash_b(b,tip,(1-t)*4.2,c2,1-t,a)

static func swirl_b(b,p,t,r,c,count,drift=0.0,amplitude=0.9):
	for i in count:
		var v=fposmod(t*(0.78+(i%4)*0.08)+i*0.61803,1.0)
		var a=i*2.39996+sin(t*3+i)*0.4
		var q=p+polar(a,r*(0.56+0.42*v),0.32)+Vector2(v*drift,-v*r*amplitude)
		var k=sin(PI*v)
		dart_b(b,q,q+Vector2(1+sin(a)*3,5+i%4),1.22,c,k)
		if i%5==0:flash_b(b,q,4.5*k,Color("fff7df"),k)

static func flash(g,p,r,c,a,spin=0.0,aspect=0.7):
	if r<=0.3 or a<=0.001:return
	var d=Vector2.from_angle(spin)
	var side=d.orthogonal()*aspect
	var u=d*r
	var v=side*r
	var poly=PackedVector2Array([p+u,p+(u+v)*0.135,p+v,p+(-u+v)*0.135,p-u,p-(u+v)*0.135,p-v,p+(u-v)*0.135])
	g.draw_colored_polygon(poly,ink(c,a))

static func spark(g,p,r,c,a,angle=0.0):
	g.glow(p,r*1.95,c,0.64*a)
	flash(g,p,r,c,a,angle)
	flash(g,p,r*0.73,Color("fff9ef"),a,angle,0.55)
	if a>0.1:g.draw_circle(p,maxf(0.8,r*0.1),Color(1,1,1,a))

static func dart(g,tip,tail,w,c,a,ridge=0.34):
	if a<0.004 or w<=0.05 or tip.distance_squared_to(tail)<0.25:return
	var v=tip.direction_to(tail).orthogonal()*w
	var mid=tip.lerp(tail,ridge)
	g.draw_colored_polygon(PackedVector2Array([tip,mid+v,tail,mid-v]),ink(c,a))

static func ray(g,p,q,r,c,a):
	dart(g,p,q,r,c,a*0.33,0.5)
	dart(g,p,q,r*0.47,c,a,0.5)
	dart(g,p.lerp(q,0.05),q.lerp(p,0.05),r*0.17,Color("fff6e3"),a,0.5)

# Convex-sided section of a circular or elliptical annulus. Endpoints stay
# slightly apart even during fade-out so the renderer never sees a zero face.
static func arc(g,p,r,start,span,w,outer,inner,alpha,aspect=1.0):
	if r<2 or absf(span)<0.052 or w<0.11 or alpha<0.006:return
	var n=clampi(ceili(absf(span)*sqrt(r)*0.98),7,52)
	var poly=PackedVector2Array()
	var colours=PackedColorArray()
	var count=2*n+2
	poly.resize(count)
	colours.resize(count)
	for i in n+1:
		var t=float(i)/n
		var h=pow(maxf(0.002,sin(t*PI)),0.76)
		var d=polar(start+span*t,1.0,aspect)
		var width=clampf(w*h,0.088,0.82*r)
		poly[i]=p+d*r
		poly[count-i-1]=p+d*(r-width)
		colours[i]=ink(outer,alpha*minf(1,h*3.1))
		colours[count-i-1]=ink(inner,alpha*minf(1,h*2))
	g.draw_polygon(poly,colours)

static func line_arc(g,p,r,start,span,colour,alpha,width=1.0,aspect=1.0):
	if alpha<=0.007 or r<1 or absf(span)<0.02:return
	var n=clampi(ceili(absf(span)*sqrt(r)),6,72)
	var path=PackedVector2Array()
	for i in n+1:path.push_back(p+polar(start+span*i/n,r,aspect))
	g.draw_polyline(path,ink(colour,alpha),width,true)

static func ring(g,p,r,alpha,c,aspect=1.0,offset=0.0):
	for j in 3:
		var a=offset+TAU*j/3.0
		arc(g,p,r,a,1.79,maxf(1.4,r*0.044),c,c.lightened(0.6),alpha,aspect)

static func burst(g,p,r,progress,c1,c2,n=12,bias=0.0,aspect=1.0):
	for j in n:
		var t=clampf(progress*1.16-fmod(0.147*j,0.16),0.0,1.0)
		var l=1.0-(1.0-t)*(1.0-t)
		var a=bias+2.399963*j+sin(j*7.71)*0.17
		var axis=polar(a,r*(0.46+0.61*fmod(j*0.731+0.22,1.0)),aspect)
		var tip=p+axis*l+Vector2.DOWN*t*t*r*0.15
		var s=lerpf(0.055,0.36,fmod(0.618*j,1.0))*(1-t)
		dart(g,tip,tip-axis*s,1.05+(j%3)*0.48,c1 if j%3==0 else c2,1-t*t)
		if j%3==0:flash(g,tip,(1-t)*4.2,c2,1-t,a)

static func swirl(g,p,t,r,c,count,drift=0.0,amplitude=0.9):
	for i in count:
		var v=fposmod(t*(0.78+(i%4)*0.08)+i*0.61803,1.0)
		var a=i*2.39996+sin(t*3+i)*0.4
		var q=p+polar(a,r*(0.56+0.42*v),0.32)+Vector2(v*drift,-v*r*amplitude)
		var k=sin(PI*v)
		dart(g,q,q+Vector2(1+sin(a)*3,5+i%4),1.22,c,k)
		if i%5==0:flash(g,q,4.5*k,Color("fff7df"),k)
