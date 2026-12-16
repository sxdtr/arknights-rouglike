extends "res://scripts/sui_strokes.gd"

const INK=Color("040910")
const TEAL=Color("0c3942")
const JADE=Color("28bbb9")
const FOAM=Color("c3fcf1")
const SCALE=Vector2(1,0.71)

# Step each droplet down to a broad pixel with an offset crown and a wet edge.
static func drop(g,p,size,c,glint=false):
	var r=roundi(size)
	if r<1 or c.a<=0.01:return
	var q=(p*0.5).round()*2
	g.rect(q.x-r,q.y-floori(0.7*r),r*2,maxi(2,roundi(1.4*r)),c)
	if r<3:return
	g.rect(q.x-r+2,q.y-r,r*2-4,r*2,c)
	if glint:g.rect(q.x-r+1,q.y-r+2,2,2,Color(JADE,c.a))

# Ink creeps out in uneven lobes. Separate flecks keep flying after the
# wash has stopped. All jitter is spatial, so pausing never reshuffles it.
static func spatter(g,p,r,age,mode):
	var a=1.0-smoothstep(0.4,0.99,age)
	var spread=1.0-pow(1.0-clampf(age*2.2,0.0,1.0),3)
	var reach=r*(0.24+0.76*spread)
	var count=18+mode*4
	for i in count:
		var d=Vector2.from_angle(2.4*i+mode*0.74+sin(i*0.71)*0.39)
		var ratio=0.36+0.58*fposmod(i*0.4142,1.0)
		var tip=p+d*SCALE*reach*ratio
		var w=(4+6*absf(sin(i*2.9)))*a
		var side=d.orthogonal()
		var v=d*reach*0.27
		var c=Color(INK,0.94*a)
		var root=tip-v*0.36
		fleck(g,root,v,w,c)
		drop(g,root,w*1.19,c)
		drop(g,root+side*w*0.6,w*0.64,Color(TEAL,0.8*a))
		drop(g,tip,w*0.86,c,true)
		fleck(g,tip-v*0.38+side*1.5,v*0.72,w*0.45,Color(TEAL,0.83*a))
		var end=tip+side*(3+i%5)
		g.draw_line((end-d*8).round(),(end+d*(5+i%10)).round(),Color(INK,a),2)
		var flight=d*(6+i%9+age*r*0.44)+Vector2(0,age*age*39-age*44)
		drop(g,end+flight,(1+i%5)*a,Color(JADE if i%5==1 else INK,a))
		drop(g,end+flight*0.77-side*4,(2+i%2)*a,c)
		drop(g,end+flight*1.44+side*7,(1+i%3)*a,Color(FOAM if i%7==0 else INK,a))
		if i%3==0:
			var ray=tip+side*3
			fleck(g,ray,d*15,1.8,Color(FOAM if mode==3 else JADE,a))

static func burst(g,f,k):
	var u=1.0-k
	var mode=f.stroke
	var a=smoothstep(0,0.49,k)
	var p=f.p+Vector2.UP*12
	var r=f.size*(1.0 if g.smooth_camera else 0.78)
	var fan=r*(0.34+0.66*smoothstep(0,0.35,u))
	# One small splash, a broad rising fan, then a full white-on-black wash.
	spatter(g,p,r,u,mode)
	g.glow(p,fan,JADE,0.51*a)
	for j in (4+mode):
		var theta=TAU*j/(4+mode)+u*1.5+f.angle
		var reach=fan*(0.66+0.16*sin(4*j))
		ribbon(g,p,reach,theta,1.85,reach*0.6,Color(INK,0.90*a),0.67)
		ribbon(g,p,reach-1,theta+0.18,1.45,reach*0.18,Color(TEAL,0.87*a),0.67)
		ribbon(g,p,reach,theta+0.34,1.16,3.1,Color(FOAM if mode==3 and j%2==0 else JADE,0.93*a),0.67)
	if mode==1:return
	# Split wet strokes into crooked, broken filaments. The dark edge
	# pools on the outside of each bend, leaving the centre open.
	for i in (7 if mode==2 else 9):
		var side=-1 if i%2 else 1
		var q=p+Vector2(side*(18+i*2),8)
		var v=Vector2(side*(0.26+0.073*i),-1.0+0.31*cos(3.71*i))*fan*0.91
		var w=(11+4*sin(i*5))*a
		var top=q
		for j in 10:
			var t=j*0.1
			var bend=sin(t*6.3+i*4.9)*t*11+sin(PI*t)*13*side
			var pos=q+v*t+Vector2(bend,0)
			var width=w*(1.0-t*0.85)*(0.9+0.21*sin(j*3.6+i))
			fleck(g,pos,v*0.16,width,Color(INK,a))
			drop(g,pos,width,Color(INK,a))
			drop(g,pos+Vector2(side*width*0.52,1),width*0.58,Color(TEAL,a))
			if j%3!=0:
				var edge=pos+Vector2(side*(width*0.67+3),1)
				fleck(g,edge,v*0.09,1.9,Color(JADE if mode==2 else FOAM,0.88*a))
			top=pos
		drop(g,top+v*u*0.43,(4+i%3)*a,Color(INK,a),true)
		drop(g,top+Vector2(side*9,-7),3*a,Color(JADE,a))
	if mode==3:
		for i in 3:
			var phi=i*TAU/3+u*1.5
			ribbon(g,p,fan*0.85,phi,1.76,6*a,Color(FOAM,a*0.84))
			ribbon(g,p,fan*0.89,phi+0.1,1.19,3*a,Color(INK,a))
