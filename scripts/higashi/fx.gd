extends RefCounted

const Saga=preload("res://scripts/higashi/saga_fx.gd")
const D=preload("res://scripts/data.gd")
const Spark=preload("res://scripts/siracusa/fx.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const CYAN=Color("57e3ff")
const DEEP=Color("19226a")
const SUN=Color("ff9946")
const MILK=Color("fff9da")
const JADE=Color("a8fffa")

static func shard_b(b,p,angle,length,width,c):
	if length<0.5 or width<0.1 or c.a<=0.002:return
	var a=Vector2.from_angle(angle)
	var n=a.orthogonal()*width
	b.quad(p-a*length*0.28,p+n,p+a*length,p-n,c)

static func ray(g,p,angle,length,width,c):
	Spark.shard(g,p,angle,length,width,c)

static func star_b(b,p,size,c):
	if size<=0.6 or c.a<=0.002:return
	b.glow(p,1.7*size,c,c.a*0.6)
	for j in 4:
		shard_b(b,p,0.5*PI*j,size*(0.66 if j%2==0 else 1.0),0.16*size,c)
	b.diamond(p,size*0.25,Color(Color.WHITE,c.a))

static func star(g,p,size,c):
	if size<=0.6:return
	var b=Batch.new()
	star_b(b,p,size,c)
	b.flush(g)

# Curved strokes thicken at the cutting edge, taper at both ends.
static func stroke_b(b,p,r,tilt,start,span,weight,c,aspect=1.0):
	if absf(span)<0.03 or weight<0.15 or c.a<=0.002 or r<0.5:return
	var segs=clampi(ceili(absf(span)*sqrt(maxf(1.0,r))*0.65),4 if r<14.0 else 6,14)
	var ct=cos(tilt)
	var st=sin(tilt)
	var base=b.strip_begin()
	for i in segs+1:
		var u=float(i)/segs
		var a=start+span*u
		var dx=cos(a)
		var dy=sin(a)*aspect
		var rx=dx*ct-dy*st
		var ry=dx*st+dy*ct
		var hw=maxf(0.5,weight*sin(PI*(u-0.02))*(0.45+u)*0.5)
		b.strip_push(p+Vector2(rx*(r+hw),ry*(r+hw)),p+Vector2(rx*maxf(0.0,r-hw),ry*maxf(0.0,r-hw)),c,c)
	b.strip_end(base,segs)

static func stroke(g,p,r,tilt,start,span,weight,c,aspect=1.0):
	if absf(span)<0.03 or weight<0.15:return
	var b=Batch.new()
	stroke_b(b,p,r,tilt,start,span,weight,c,aspect)
	b.flush_polys(g)

static func koi_b(b,p,a,s,alpha):
	if alpha<=0.005:return
	var ca=cos(a)*s
	var sa=sin(a)*s
	var org=p.round()
	var fish=Color("ff8036",alpha)
	var pale=Color("ffe7bc",alpha)
	var x0=org+Vector2(-7*ca,-7*sa)
	var x1=org+Vector2(-17*ca+7*sa,-17*sa-7*ca)
	var x2=org+Vector2(-14*ca,-14*sa)
	var x3=org+Vector2(-18*ca-6*sa,-18*sa+6*ca)
	b.quad(x0,x1,x2,x3,fish)
	var body=PackedVector2Array([
		org+Vector2(-10*ca,-10*sa),
		org+Vector2(1*ca+6*sa,1*sa-6*ca),
		org+Vector2(9*ca+4*sa,9*sa-4*ca),
		org+Vector2(12*ca,12*sa),
		org+Vector2(8*ca-5*sa,8*sa+5*ca),
		org+Vector2(5*sa,5*ca)
	])
	b.poly(body,fish)
	b.line(org+Vector2(-5*ca+2*sa,-5*sa-2*ca),org+Vector2(1*ca-4*sa,1*sa+4*ca),3.0*s,pale)
	var eye=org+Vector2(7*ca+1*sa,7*sa-1*ca)
	b.rect(eye.x-s,eye.y-s,2.0*s,2.0*s,Color("561f2d",alpha))

static func koi(g,p,a,s,alpha):
	var b=Batch.new()
	koi_b(b,p,a,s,alpha)
	b.flush_polys(g)

static func bubble_b(b,p,r,t,alpha):
	if alpha<=0.004 or r<0.5:return
	var small=r<10.0
	var segs=8 if small else clampi(int(r*0.7),10,28)
	b.circle(p,r,Color(Color("bcecff"),0.069*alpha),segs)
	b.arc_ring(p,r,0,TAU,1.0,Color(MILK,0.44*alpha),segs)
	var phi=t*0.73
	var w=maxf(1.5,r*0.116)
	var rim=[SUN,JADE,Color("ffd1d9")]
	if small:
		b.arc_ring(p,r-0.8,phi,2.1,w,Color(rim[0],alpha*0.83),4)
		b.arc_ring(p,r-0.8,phi+2.4,2.1,w,Color(rim[1],alpha*0.83),4)
		b.circle(p+Vector2(-0.31,-0.8)*r,maxf(1.2,r*0.14),Color(Color.WHITE,alpha),4)
		return
	for j in 3:
		stroke_b(b,p,r-1,0,phi+TAU*j/3.0,1.95,w,Color(rim[j],alpha*0.83))
	stroke_b(b,p,r*0.87,0,3.54,0.76,maxf(1.6,r*0.095),Color(Color.WHITE,alpha))
	b.circle(p+Vector2(-0.31,-0.8)*r,maxf(1.2,r*0.048),Color(Color.WHITE,alpha),8)
	if r>=24:star_b(b,p+Vector2.from_angle(phi)*r,6,Color(MILK,alpha))

static func bubble(g,p,r,t,alpha):
	var b=Batch.new()
	bubble_b(b,p,r,t,alpha)
	b.flush(g,false)

static func field(g):
	var t=g.run_time
	var p=g.player
	match g.selected:
		D.SAGA:Saga.field(g)
		D.HARUKA:
			if g.buffs[2]>0:
				var r=g.sui.FESTIVAL
				var b=Batch.new()
				b.circle(p,r,Color(SUN,0.049),48)
				b.arc_ring(p,r,0,TAU,1.7,Color(MILK,0.7),84)
				for j in 2:
					var line=PackedVector2Array()
					line.resize(97)
					for x in 97:
						var a=TAU*x/96.0
						line[x]=p+Vector2.from_angle(a)*(r+sin(16*a+t*2+j*PI)*4)
					b.polyline(line,1.45,Color(SUN if j else JADE,0.59))
				for j in 20:
					var a=TAU*j/20+t*0.08
					var at=p+Vector2.from_angle(a)*r
					if j%5==0:koi_b(b,at,a+PI/2,0.9,0.9)
					else:b.diamond(at,3.6,Color(MILK,0.82))
				b.flush(g)
		D.MIZUKI:
			if g.buffs[1]>0 or g.buffs[2]>0:
				var b=Batch.new()
				b.glow(p,95,DEEP,0.56)
				for j in 4:
					stroke_b(b,p,47+j,0,j*PI*0.5+t,1.94,6,Color(CYAN if j==1 else DEEP,0.85),0.53)
				for j in 14:
					var a=TAU*j/14+t*0.44
					var sz=float(j%3+1)
					var qp=p+Vector2.from_angle(a)*Vector2(44,23)+Vector2.UP*absf(sin(t*2+j))*14
					b.rect(qp.x,qp.y,sz,sz,JADE)
				b.flush(g)
	for f in g.fx:
		if f.kind=="east_tide":tide(g,f,1.0-f.time/f.life)
		elif f.kind in ["east_cross","east_rally"]:effect(g,f,1.0-f.time/f.life)

static func lift(e):
	var left=e.float_left
	var duration=2.0 if e.boss>=0 else 4.0
	return smoothstep(0,0.22,minf(left,duration-left))*(34+sin(4*left)*4)

static func mark(g,e,h):
	var b=null
	if e.get("float_left",0)>0:
		b=Batch.new()
		bubble_b(b,e.p+Vector2.UP*(h+8),e.r+22,g.run_time,1)
	if e.get("bind",0)>0:
		if b==null:b=Batch.new()
		for j in 2:
			stroke_b(b,e.p+Vector2(0,j*5),e.r+3,0.2-j*0.4,g.run_time*3+j*PI,4.9,3,DEEP,0.46)
			stroke_b(b,e.p+Vector2(0,j*5),e.r+4,0.2-j*0.4,g.run_time*3+j*PI,4.4,1,CYAN,0.46)
	if b!=null:b.flush(g,false)

static func overlay(g):
	var p=g.player
	var t=g.run_time
	match g.selected:
		D.SAGA:Saga.overlay(g)
		D.HARUKA:
			if g.sui.bubbles>0:
				var b=Batch.new()
				bubble_b(b,p+Vector2.UP*19,49+1.5*sin(t*3),t,1.0)
				if g.sui.bubbles==2:
					var at=p+Vector2(56*cos(t*1.7),17*sin(t*1.7)-28)
					bubble_b(b,at,11,t,0.92)
				if g.sui.duet(g.buffs):
					for i in 2:
						var a=t*1.95+i*PI
						koi_b(b,p+Vector2.from_angle(a)*Vector2(51,28),a+PI/2,0.72,0.96)
				b.flush(g,false)
		D.MIZUKI:
			if g.sui.progress>0 or g.buffs[1]>0:
				var b=Batch.new()
				if g.sui.progress>0:star_b(b,p+Vector2(-27*g.facing,8),11+sin(t*3)*3,JADE)
				if g.buffs[1]>0:
					for i in [-1,1]:
						for n in 15:
							var u=n/15.0
							var point=p+Vector2(i*(22+14*sin(3*u)+5*sin(4*t+5*u)),16-u*46)
							b.circle(point,5.5-4.7*u,DEEP,8)
							b.rect(point.x-i*2,point.y-1,2,2,CYAN if n%3==0 else Color("4a5bb9"))
				b.flush(g)

static func tide(g,f,u):
	var p=f.p
	var out=1-pow(1-u,3)
	var r=f.size*(0.19+0.81*out)
	var k=1-smoothstep(0.46,1.0,u)
	var ink=f.mode>=2
	var b=Batch.new()
	b.circle(p,r,Color(DEEP if ink else CYAN,0.10*k),36)
	if ink:
		var dark_c=Color("0c173c",k*0.90)
		var mid_c=Color("606ecf" if f.mode==2 else "98deff",k*0.85)
		var dot_c=Color(JADE,k)
		for j in 10:
			var a=f.angle+j*TAU/10.0
			var v=Vector2.from_angle(a)
			var perp=v.orthogonal()
			var last=p
			var scale_j=1-0.041*(j%4)
			for n in range(1,13):
				var d=n/12.0
				var at=p+v*(r*d*scale_j)+perp*r*(0.047*sin(d*9-u*6+j)+0.08*d)*sin(d*2)
				var w=(1.06-d)*r*0.126
				b.line(last,at,w+2,dark_c)
				b.line(last,at,w*0.8,mid_c)
				if n%2==0:b.circle(at,w*0.21,dot_c,6)
				last=at
	for j in 5:
		var a=TAU*j/5+f.angle+u*0.64
		stroke_b(b,p,r,0,a,1.2,3.3,Color(CYAN,k*0.65))
		stroke_b(b,p,r*0.82,0,a+0.15,0.91,2.0,Color(JADE,k*0.66))
	for j in (32 if ink else 16):
		var v=Vector2.from_angle(j*2.4)
		var at=p+v*r*(0.36+0.15*(j%5))-Vector2.UP*(u*u-u)*56
		shard_b(b,at,v.angle(),3+j%7,1.6+j%3,Color(DEEP if j%2 else JADE,k))
	if f.wake:
		for j in 6:star_b(b,p+Vector2.from_angle(TAU*j/6)*r*0.68,13*k,CYAN)
	b.flush(g,false)

static func effect_b(b,f,u):
	var p=f.p
	var k=1-smoothstep(0.32,1.0,u)
	var r=f.size
	star_b(b,p,25*k,Color(MILK,k))
	for j in 8:
		var v=Vector2.from_angle(j*2.4+u*0.9)
		var at=p+v*r*(0.22+u)-Vector2.DOWN*20*u
		bubble_b(b,at,3+j%5,j+u,k)
	if f.kind=="east_koi":
		for j in 2:
			var ang=j*PI+u*4
			koi_b(b,p+Vector2.from_angle(ang)*r,ang+PI/2,0.98,k)
			stroke_b(b,p,r,0,ang-1.65,1.4,5,Color(SUN,k))

static func effect(g,f,u):
	var p=f.p
	var k=1-smoothstep(0.32,1.0,u)
	var r=f.size
	match f.kind:
		"east_sweep":Saga.sweep(g,f,u)
		"east_maple","east_verdict":Saga.hit(g,f,u)
		"east_cross":Saga.exorcism(g,f,u)
		"east_rally":Saga.rally(g,f,u)
		"east_pool":
			g.draw_arc(p,r*(0.4+0.6*u),0,TAU,56,Color(CYAN,k*0.69),2)
		"east_splash":
			var b=Batch.new()
			b.glow(p,r*1.4,CYAN,k*0.8)
			for j in 9:
				var v=Vector2.from_angle(TAU*j/9+0.3)
				shard_b(b,p+v*r*u,v.angle(),r*0.66,4,Color(CYAN if j%2 else JADE,k))
			star_b(b,p,17*k,Color(Color.WHITE,k))
			b.flush(g)
		"east_foam","east_koi":
			var b=Batch.new()
			effect_b(b,f,u)
			b.flush(g)
