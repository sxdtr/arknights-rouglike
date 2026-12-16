extends "res://scripts/sui_strokes.gd"

const NIGHT=Color("050b14")
const BLUE=Color("0767c5")
const AZURE=Color("08cefc")
const FOAM=Color("b8fffb")

# Two-pixel broken brush marks, with no random sampling during rendering.
static func stain(g,p,size,col):
	var r=roundf(size)
	if r<1:return
	var q=p.round()
	var h=ceilf(r*0.56)
	g.rect(q.x-r,q.y-h,2*r,2*h,col)
	g.rect(q.x-h,q.y-r,2*h,2*r,col)

static func pool(g,e):
	var t=clock(g)
	var a=smoothstep(0,0.26,e.bind)
	var p=e.p+Vector2.DOWN*11
	var r=e.r+18
	g.draw_set_transform(p.round(),0,Vector2(1,0.37))
	g.draw_circle(Vector2.ZERO,r*0.90,Color(NIGHT,0.81*a))
	for j in 19:
		var d=Vector2.from_angle(2.4*j)
		var k=sin(t*4+j*1.4)
		stain(g,d*r*(0.82+k*0.18),r*(0.14+0.07*k),Color(NIGHT,0.79*a))
		if j%3==0:stain(g,d*r*1.19,2,Color(NIGHT,a))
	g.draw_set_transform(Vector2.ZERO)
	for j in 3:
		ribbon(g,p,r*(0.9-j*0.11),-t*2+j*2.1,3.8,3,Color(BLUE if j%2 else AZURE,a*0.64),0.37)
	for j in 14:
		var u=fposmod(t*0.95+j*0.617,1.0)
		var angle=j*2.4+u*0.7
		var x=cos(angle)*r*(1.1-u*0.45)
		var v=p+Vector2(x,10*sin(angle)-u*(57+16*cos(j)))
		var alpha=sin(PI*u)*a
		stain(g,v,2.2+cos(j)*1.3,Color(NIGHT,alpha))
		if j%4==0:stain(g,v+Vector2.UP*5,1.4,Color(AZURE,a*alpha))

static func binds(g,e,p):
	var a=smoothstep(0,0.24,e.bind)
	var t=clock(g)
	for signum in [-1,1]:
		var q=p+Vector2.UP*(3+sin(t*4)*3*signum)
		g.draw_set_transform(q.round(),signum*0.90,Vector2(1,0.46))
		var r=e.r+10
		g.draw_arc(Vector2.ZERO,r,0,TAU,32,Color(NIGHT,a*0.76),2.8)
		g.draw_arc(Vector2.ZERO,r,0,TAU,32,Color(AZURE,a*0.78),1.25)
		g.draw_arc(Vector2.ZERO,r,t*3,t*3+0.9,8,Color(FOAM,a),2.0)
		g.draw_set_transform(Vector2.ZERO)

static func cast(g,f,k):
	var t=1.0-k
	var a=smoothstep(0,0.65,k)
	g.glow(f.p,36,AZURE,0.83*a)
	star(g,f.p,24*a,10*a,0,Color(FOAM,a))
	for j in 9:
		var d=Vector2.from_angle(j*2.4+t)
		var p=f.p+d*28*(1.0-0.78*t)
		stain(g,p,2+j%2,Color(NIGHT,a))
		stain(g,p+d*5,1,Color(AZURE,a))

static func stroke(g,f,k):
	var age=1-k
	var a=smoothstep(0,0.56,k)
	var d=f.source.direction_to(f.p)
	if d.is_zero_approx():return
	var n=d.orthogonal()
	var head=smoothstep(0.0,0.50,age)
	var tail=0.98*smoothstep(0.10,1.0,age)
	var curve=14*f.side
	var last=Vector2.ZERO
	var count=clampi(ceili(f.source.distance_to(f.p)/7.0),8,42)
	for j in range(count+1):
		var u=lerpf(tail,head,float(j)/count)
		var v=sin(PI*u)*curve
		var p=(f.source.lerp(f.p,u)+n*v).round()
		var w=3+6*float(j)/count
		if j>0:
			g.draw_line(last,p,Color(NIGHT,a*0.91),w*1.42)
			g.draw_line(last+n*3,p+n*3,Color(BLUE,a*0.87),w*0.68)
			g.draw_line(last+n*1.6,p+n*1.6,Color(AZURE,a),w*0.39)
			if j%3==1:stain(g,p+n*8*sin(j*4.7),2,Color(NIGHT,a))
		last=p
	g.glow(last,26,AZURE,a*0.69)
	fleck(g,last,d*13,3,Color(FOAM,a))

static func splash(g,f,k):
	var age=1.0-k
	var a=smoothstep(0.17,0.32,age)*smoothstep(0.0,0.47,k)
	if a<0.01:return
	var p=f.p
	var r=f.size*(0.22+0.80*smoothstep(0.16,0.61,age))
	var spark=a*smoothstep(0.18,0.52,k)
	g.glow(p,r*1.33,BLUE,0.63*a)
	for j in 24:
		var d=Vector2.from_angle(j*2.4+p.x*0.03)
		var v=d*r*(0.74+0.23*cos(3.82*j+age*3.1))
		var q=p+v+Vector2.UP*age*8
		stain(g,q,6+3*cos(j),Color(NIGHT,a*0.94))
		stain(g,q+d*(2+j%6),3+j%3,Color(NIGHT,0.88*a))
		stain(g,q+d*(9+age*19),1.9+j%3,Color(NIGHT,a))
		stain(g,p+v*0.74,2+j%5,Color(BLUE,0.86*spark))
	for j in 14:
		var d=Vector2.from_angle(j*2.4+0.31+p.y*0.035)
		var q=p+d*r*(0.41+0.17*sin(7*j))
		var scale=0.63+0.29*cos(j*4.31+age*8.1)
		stain(g,q+d*7,2+j%3,Color(AZURE,spark*scale))
		if j%3==1:fleck(g,q,d*(6+9*scale),2,Color(FOAM,spark*0.86))
		stain(g,q,3+j%4,Color(AZURE if j%3 else BLUE,spark*0.91))
		if j%2==0:stain(g,q+d*14,2,Color(FOAM,spark*0.81))
	g.glow(p,r,AZURE,0.91*spark)
	stain(g,p,11*spark,Color(AZURE,spark))
	star(g,p,10*spark,6*spark,0.3,Color(FOAM,spark))
