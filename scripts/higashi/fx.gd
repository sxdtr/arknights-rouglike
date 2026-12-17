extends RefCounted

const Saga=preload("res://scripts/higashi/saga_fx.gd")
const D=preload("res://scripts/data.gd")
const Spark=preload("res://scripts/siracusa/fx.gd")
const CYAN=Color("57e3ff")
const DEEP=Color("19226a")
const SUN=Color("ff9946")
const MILK=Color("fff9da")
const JADE=Color("a8fffa")

static func ray(g,p,angle,length,width,c):
	Spark.shard(g,p,angle,length,width,c)

static func star(g,p,size,c):
	if size<=0.6:return
	g.glow(p,1.7*size,c,c.a*0.6)
	for j in 4:
		ray(g,p,0.5*PI*j,size*(0.66 if j%2==0 else 1.0),0.16*size,c)
	g.diamond(p,size*0.25,Color(Color.WHITE,c.a),true)

# Curved strokes thicken at the cutting edge, taper at both ends.
static func stroke(g,p,r,tilt,start,span,weight,c,aspect=1.0):
	if absf(span)<0.03 or weight<0.15:return
	var last=p+(Vector2.from_angle(start)*Vector2(1,aspect)*r).rotated(tilt)
	for i in range(1,25):
		var u=i/24.0
		var at=p+(Vector2.from_angle(start+span*u)*Vector2(1,aspect)*r).rotated(tilt)
		g.draw_line(last,at,c,maxf(1,weight*sin(PI*(u-0.02))*(0.45+u)))
		last=at

static func field(g):
	var t=g.run_time
	var p=g.player
	match g.selected:
		D.SAGA:Saga.field(g)
		D.HARUKA:
			if g.buffs[2]<=0:return
			var r=g.sui.FESTIVAL
			g.draw_circle(p,r,Color(SUN,0.049))
			g.draw_arc(p,r,0,TAU,144,Color(MILK,0.7),1.7)
			for j in 2:
				var line=PackedVector2Array()
				for x in 161:
					var a=TAU*x/160.0
					line.append(p+Vector2.from_angle(a)*(r+sin(16*a+t*2+j*PI)*4))
				g.draw_polyline(line,Color(SUN if j else JADE,0.59),1.45)
			for j in 20:
				var a=TAU*j/20+t*0.08
				var at=p+Vector2.from_angle(a)*r
				if j%5==0:koi(g,at,a+PI/2,0.9,0.9)
				else:g.diamond(at,3.6,Color(MILK,0.82),true)
		D.MIZUKI:
			if g.buffs[1]>0 or g.buffs[2]>0:
				g.glow(p,95,DEEP,0.56)
				for j in 4:
					stroke(g,p,47+j,0,j*PI*0.5+t,1.94,6,Color(CYAN if j==1 else DEEP,0.85),0.53)
				for j in 14:
					var a=TAU*j/14+t*0.44
					g.draw_rect(Rect2(p+Vector2.from_angle(a)*Vector2(44,23)+Vector2.UP*absf(sin(t*2+j))*14,Vector2.ONE*(j%3+1)),JADE)
	for f in g.fx:
		if f.kind=="east_tide":tide(g,f,1.0-f.time/f.life)
		elif f.kind in ["east_cross","east_rally"]:effect(g,f,1.0-f.time/f.life)

static func lift(e):
	var left=e.float_left
	var duration=2.0 if e.boss>=0 else 4.0
	return smoothstep(0,0.22,minf(left,duration-left))*(34+sin(4*left)*4)

static func mark(g,e,h):
	if e.get("float_left",0)>0:
		bubble(g,e.p+Vector2.UP*(h+8),e.r+22,g.run_time,1)
	if e.get("bind",0)>0:
		for j in 2:
			stroke(g,e.p+Vector2(0,j*5),e.r+3,0.2-j*0.4,g.run_time*3+j*PI,4.9,3,DEEP,0.46)
			stroke(g,e.p+Vector2(0,j*5),e.r+4,0.2-j*0.4,g.run_time*3+j*PI,4.4,1,CYAN,0.46)

static func overlay(g):
	var p=g.player
	var t=g.run_time
	match g.selected:
		D.SAGA:Saga.overlay(g)
		D.HARUKA:
			if g.sui.bubbles>0:
				bubble(g,p+Vector2.UP*19,49+1.5*sin(t*3),t,1.0)
				if g.sui.bubbles==2:
					var at=p+Vector2(56*cos(t*1.7),17*sin(t*1.7)-28)
					bubble(g,at,11,t,0.92)
				if g.sui.duet(g.buffs):
					for i in 2:
						var a=t*1.95+i*PI
						koi(g,p+Vector2.from_angle(a)*Vector2(51,28),a+PI/2,0.72,0.96)
		D.MIZUKI:
			if g.sui.progress>0:star(g,p+Vector2(-27*g.facing,8),11+sin(t*3)*3,JADE)
			if g.buffs[1]>0:
				for i in [-1,1]:
					for n in 15:
						var u=n/15.0
						var point=p+Vector2(i*(22+14*sin(3*u)+5*sin(4*t+5*u)),16-u*46)
						g.draw_circle(point,5.5-4.7*u,DEEP)
						g.draw_rect(Rect2(point-Vector2(i*2,1),Vector2(2,2)),CYAN if n%3==0 else Color("4a5bb9"))

static func bubble(g,p,r,t,alpha):
	g.draw_circle(p,r,Color(Color("bcecff"),0.069*alpha))
	g.draw_arc(p,r,0,TAU,48,Color(MILK,0.44*alpha),1.0)
	var phi=t*0.73
	for j in 3:
		var start=phi+TAU*j/3.0
		stroke(g,p,r-1,0,start,1.95,maxf(1.5,r*0.116),Color([SUN,JADE,Color("ffd1d9")][j],alpha*0.83))
	stroke(g,p,r*0.87,0,3.54,0.76,maxf(1.6,r*0.095),Color(Color.WHITE,alpha))
	g.draw_circle(p+Vector2(-0.31,-0.8)*r,maxf(1.2,r*0.048),Color(Color.WHITE,alpha))
	if r>=24:star(g,p+Vector2.from_angle(phi)*r,6,Color(MILK,alpha))

static func koi(g,p,a,s,alpha):
	g.draw_set_transform(p.round(),a,Vector2.ONE*s)
	var fish=Color("ff8036",alpha)
	var pale=Color("ffe7bc",alpha)
	g.draw_colored_polygon(PackedVector2Array([Vector2(-7,0),Vector2(-17,-7),Vector2(-14,0),Vector2(-18,6)]),fish)
	g.draw_colored_polygon(PackedVector2Array([Vector2(-10,0),Vector2(1,-6),Vector2(9,-4),Vector2(12,0),Vector2(8,5),Vector2(0,5)]),fish)
	g.draw_line(Vector2(-5,-2),Vector2(1,4),pale,3)
	g.draw_rect(Rect2(6,-2,2,2),Color("561f2d",alpha))
	g.draw_set_transform(Vector2.ZERO)

static func tide(g,f,u):
	var p=f.p
	var out=1-pow(1-u,3)
	var r=f.size*(0.19+0.81*out)
	var k=1-smoothstep(0.46,1.0,u)
	var ink=f.mode>=2
	g.draw_circle(p,r,Color(DEEP if ink else CYAN,0.10*k))
	if ink:
		# Draw each strand from root to the fine wavering tip.
		for j in 10:
			var a=f.angle+j*TAU/10.0
			var v=Vector2.from_angle(a)
			var last=p
			for n in range(1,17):
				var d=n/16.0
				var at=p+v*(r*d*(1-0.041*(j%4)))+v.orthogonal()*r*(0.047*sin(d*9-u*6+j)+0.08*d)*sin(d*2)
				var w=(1.06-d)*r*0.126
				g.draw_line(last,at,Color("0c173c",k*0.90),w+2)
				g.draw_line(last,at,Color("606ecf" if f.mode==2 else "98deff",k*0.85),w*0.8)
				if n%3==0:g.draw_circle(at,w*0.21,Color(JADE,k))
				last=at
	for j in 5:
		var a=TAU*j/5+f.angle+u*0.64
		stroke(g,p,r,0,a,1.2,3.3,Color(CYAN,k*0.65))
		stroke(g,p,r*0.82,0,a+0.15,0.91,2.0,Color(JADE,k*0.66))
	for j in (32 if ink else 16):
		var v=Vector2.from_angle(j*2.4)
		var at=p+v*r*(0.36+0.15*(j%5))-Vector2.UP*(u*u-u)*56
		ray(g,at,v.angle(),3+j%7,1.6+j%3,Color(DEEP if j%2 else JADE,k))
	if f.wake:
		for j in 6:star(g,p+Vector2.from_angle(TAU*j/6)*r*0.68,13*k,CYAN)

static func effect(g,f,u):
	var p=f.p
	var k=1-smoothstep(0.32,1.0,u)
	var a=f.angle
	var r=f.size
	match f.kind:
		"east_sweep":Saga.sweep(g,f,u)
		"east_maple","east_verdict":Saga.hit(g,f,u)
		"east_cross":Saga.exorcism(g,f,u)
		"east_rally":Saga.rally(g,f,u)
		"east_pool":
			g.draw_arc(p,r*(0.4+0.6*u),0,TAU,88,Color(CYAN,k*0.69),2)
		"east_splash":
			g.glow(p,r*1.4,CYAN,k*0.8)
			for j in 9:
				var v=Vector2.from_angle(TAU*j/9+0.3)
				ray(g,p+v*r*u,v.angle(),r*0.66,4,Color(CYAN if j%2 else JADE,k))
			star(g,p,17*k,Color(Color.WHITE,k))
		"east_foam","east_koi":
			star(g,p,25*k,Color(MILK,k))
			for j in 8:
				var v=Vector2.from_angle(j*2.4+u*0.9)
				var at=p+v*r*(0.22+u)-Vector2.DOWN*20*u
				bubble(g,at,3+j%5,j+u,k)
			if f.kind=="east_koi":
				for j in 2:
					var b=j*PI+u*4
					koi(g,p+Vector2.from_angle(b)*r,b+PI/2,0.98,k)
					stroke(g,p,r,0,b-1.65,1.4,5,Color(SUN,k))
