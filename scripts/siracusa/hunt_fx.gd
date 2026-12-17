extends RefCounted

const INK=Color("150f21")
const BLOOD=Color("eb2043")
const SILVER=Color("fff6fa")
const VIOLET=Color("b192df")

# No angular clock or world coordinate in the footprint. Smoke rises in
# place, independently of the chase, including when changing targets.
static func field(g,w,r):
	var t=g.run_time
	var p=w.p
	var pulse=0.5+0.5*sin(t*1.65+w.slot)
	g.draw_circle(p,r,Color("35071c",0.12+pulse*0.04))
	g.draw_arc(p,r-1,0,TAU,72,Color(INK,0.58),4)
	g.draw_arc(p,r,0,TAU,72,Color(BLOOD,0.44+0.16*pulse),1.8)
	for i in 6:
		var a=i*TAU/6
		g.draw_arc(p,r-4,a+0.07,a+0.47,7,Color("ff5060",0.46+0.21*pulse),1.6)
		g.diamond(p+Vector2.from_angle(a)*r,3,Color("ff6573",0.85),true)
	for j in 16:
		var u=fposmod(t*0.31+j*0.628+w.slot*0.2,1)
		var alpha=sin(PI*u)
		var dir=Vector2.from_angle(j*2.4)
		var origin=p+dir*r*(0.53+0.35*absf(sin(j*1.9)))
		var q=(origin+Vector2(3*sin(5*u+j),-u*21)).round()
		var size=roundf(3+alpha*(4+j%5))
		g.draw_circle(q,size,Color("180b1c",0.39*alpha))
		g.draw_circle(q+Vector2(3,-5),size*0.71,Color("451021",0.32*alpha))
		g.draw_rect(Rect2(q+Vector2(0,-size-4),Vector2(2,3)),Color("ff3d4c",alpha*0.82))

# A pair of ink crescents around the two close-range spirits (U).
static func mantle(g,p,face,phase):
	var lift=sin(g.run_time*2.7+phase)*0.16
	for side in [-1,1]:
		var rim=PackedVector2Array()
		var edge=PackedVector2Array()
		for i in 23:
			var u=i/22.0
			var a=0.14+u*2.64+lift
			var v=Vector2(-cos(a)*face,sin(a)*side)
			var q=p+v*Vector2(41,25)
			rim.append(q)
			edge.append(q-v*6*sin(PI*u))
		edge.reverse()
		g.draw_colored_polygon(rim+edge,INK)
		g.draw_polyline(rim,Color("c4b4db"),1.5)
		g.draw_polyline(rim.slice(3,15),SILVER,2.8)
		g.draw_polyline(edge.slice(5,16),BLOOD,1.6)
		var q=rim[16]
		g.glow(q,10,BLOOD,0.56)
		g.diamond(q,3.3,SILVER,true)

static func volley(g,f,k):
	var dir=f.source.direction_to(f.p)
	var v=dir.orthogonal()*f.side
	var t=1.0-k
	var alpha=minf(1.0,2.5*k)
	var chase=f.hunt==1
	var c=BLOOD if chase else VIOLET
	var source=f.source+dir*minf(12,f.source.distance_to(f.p)*0.32)
	var point=f.p-Vector2(0,10)
	g.draw_line(source,point,Color(INK,alpha*0.84),7*k+1)
	g.draw_line(source,point,Color(c,alpha),4*k+1)
	g.draw_line(source,point,Color(SILVER,alpha),1.4)
	var bolt=source.lerp(point,smoothstep(0,0.68,t))
	g.glow(bolt,19,c,0.67*k)
	for sign_x in [-1,1]:
		var path=PackedVector2Array()
		for i in 13:
			var u=i/12.0
			var offset=sin(PI*u)*(7+sin(8*u-t*4)*3)*sign_x
			path.append(source.lerp(point,u)+v*offset)
		g.draw_polyline(path,Color(INK,k*0.89),2.7)
		g.draw_polyline(path,Color(SILVER if sign_x<0 else c,alpha),1.2)
	g.glow(point,30,c,k*0.7)
	if chase:
		# Three oblique claw gouges alternate direction with each strike.
		var rake=Vector2(0.62*f.side,-0.79)
		for i in range(-1,2):
			var q=point+Vector2(i*9,2*i)
			var length=(33-abs(i)*7)*(0.63+0.47*t)
			var a=q-rake*length
			var b=q+rake*length
			g.draw_line(a,b,Color(INK,alpha),5*alpha+1)
			g.draw_line(a.lerp(b,0.18),b,Color(BLOOD,alpha),3*alpha+0.5)
			g.draw_line(q,b,Color(SILVER,alpha),1.5)
	else:
		var r=13+11*t
		g.diamond(point,r,Color(INK,alpha))
		g.diamond(point,r-3,Color("ff3c59",alpha))
		g.draw_line(point-Vector2(r+6,0),point+Vector2(r+6,0),Color(SILVER,alpha),2)
		g.diamond(point,6*k,Color(SILVER,alpha),true)
