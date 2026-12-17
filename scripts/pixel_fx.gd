extends RefCounted

# Reusable transparent sprites are drawn in world pixels. No gameplay RNG or
# independent timers: pause, slow frames and room transitions use the game's clock.
const ARROW=preload("res://art/pixel/fx/arrow.svg")
const SIGIL=preload("res://art/pixel/fx/sigil.svg")
const ICE = preload("res://art/pixel/fx/icicle.svg")
const FIRE = [preload("res://art/pixel/fx/fire0.svg"),preload("res://art/pixel/fx/fire1.svg")]
const JI = preload("res://art/pixel/fx/ji.svg")
const SABER = preload("res://art/pixel/fx/saber.svg")
const CLOUD = preload("res://art/pixel/fx/smoke.svg")
const RUBBLE = preload("res://art/pixel/fx/rubble.svg")
const RUBY = Color("ff103c")
const EMBER = Color("ff511e")
const SUN = Color("ffd52a")
const FROST = Color("83edff")

static func stamp(g,texture,center,size,angle=0.0,mod=Color.WHITE,flip=1):
	g.draw_set_transform(center.round(),angle,Vector2(flip,1))
	g.draw_texture_rect(texture,Rect2(-size/2,size),false,mod)
	g.draw_set_transform(Vector2.ZERO)

static func spark(g,p,r,c):
	var dot=p.snapped(Vector2(2,2))
	g.rect(dot.x-r,dot.y-1,2*r,2,c)
	g.rect(dot.x-1,dot.y-r,2,2*r,c)
	g.rect(dot.x-2,dot.y-2,4,4,Color(Color.WHITE,c.a))

static func puff(g,p,span,col,flip):
	stamp(g,CLOUD,p.snapped(Vector2(2,2)),Vector2(span,span*0.75),0,col,flip)

static func dash_dust(g,e):
	var k=e.time/e.life
	var travel=1.0-k*k
	var dir=Vector2.from_angle(e.angle)
	# Staggered, stepped puffs stay at the launch point when the operator moves.
	for i in 4:
		var side=[-1,1,-1,1][i]
		var p=e.p-dir*(i*4+travel*(13+i*4))
		p+=dir.orthogonal()*side*(2+i+travel*(6+i))
		p=(p+Vector2.UP*(3+travel*(6+i*2))).round()
		var r=ceilf((9-i)*sqrt(k))
		var gray=Color("d3dce7",k*0.7)
		var white=Color(Color.WHITE,k*0.94)
		g.rect(p.x-r,p.y-r*0.4,2*r,r,gray)
		g.rect(p.x-r*0.66,p.y-r,r*1.35,r,white)
		g.rect(p.x-r*0.36,p.y-r*1.3,r*0.75,r*0.5,white)
		var speck=p-dir*(6+travel*13)+Vector2.UP*(r+3)
		g.rect(speck.x,speck.y,3*k,3*k,white)

static func dash_wind(g,e):
	var age=e.life-e.time
	var phase=minf(1.0,age/g.DASH_DURATION)
	var alpha=smoothstep(0,0.016,age)*smoothstep(0,0.065,e.time)
	var dir=Vector2.from_angle(e.angle)
	var center=g.player+Vector2.UP*19
	for i in 3:
		var side=[1,-1,1][i]
		var span=[108,102,81][i]*(0.55+0.45*phase)
		var prev=Vector2.ZERO
		for j in 15:
			var u=j/14.0
			var x=[17,23,1][i]-span*(1-u)
			var y=side*([24,19,0][i]+sin(PI*u)*8+sin(phase*PI+i)*3-u*u*[0,8,4][i])
			var pt=(center+dir*x+dir.orthogonal()*y).round()
			if j>0:
				var peak=sin(PI*(j-0.5)/14.0)
				g.draw_line(prev,pt,Color(Color.WHITE,alpha*(0.18+peak*0.80)),1.0+1.4*peak,true)
			prev=pt
		var tail=center-dir*(span-6)+dir.orthogonal()*side*[24,19,0][i]
		g.draw_line(tail,tail+dir*10,Color(Color.WHITE,alpha*0.58),1.5)

static func chimera_orb(g,b):
	var p=b.p
	var r=b.r
	var dir=b.v.normalized()
	var black=Color("100310")
	var beat=floori(g.clock*24.0+b.life*5.0)
	g.glow(p,r*3.4,RUBY,0.67)
	g.draw_line(p-dir*r*2.6,p,Color(RUBY,0.6),r*0.95)
	g.draw_line(p-dir*r*2.3,p,black,r*0.55)
	g.draw_circle(p,r+2,black)
	g.draw_circle(p,r,RUBY)
	g.draw_circle(p-dir*0.10*r,r*0.78,black)
	g.draw_circle(p,r*0.41,Color("a2082e"))
	g.diamond(p,r*0.29,Color("ff5266"),true)
	for side in [-1,1]:
		var start=dir.angle()+beat*0.24+(PI if side==1 else 0.0)
		var line=PackedVector2Array()
		for j in 9:
			var radial=Vector2.from_angle(start+j*0.35+0.11*sin(7*j+beat))
			var distance=(1.09+0.29*sin(23*beat+j*2.52)+0.09*side*(-1 if j%2 else 1))*r
			line.append((p+radial*distance).round())
		var branch=PackedVector2Array([line[5],line[5]-dir*r*0.40+dir.orthogonal()*side*r*0.31,
			line[5]-dir*r*0.67+dir.orthogonal()*side*r*0.18,line[5]-dir*r*1.13+dir.orthogonal()*side*r*0.58])
		g.draw_polyline(branch,black,3.7)
		g.draw_polyline(branch,RUBY,1.6)
		g.draw_polyline(line,black,4.5)
		g.draw_polyline(line,RUBY,2.1)
		g.draw_line(line[3],line[4],Color("ffa092"),1.0)
		spark(g,line[6],2.5,Color("ff6879"))

static func flame(g,p,height,angle,seed,opacity=1.0):
	var beat=int(g.clock*12)+seed
	var size=Vector2(height*0.77,height*(1.0+0.07*sin(beat*2.8)))
	stamp(g,FIRE[beat%2],p,size,angle,Color(Color.WHITE,opacity),1 if beat%4<2 else -1)

static func projectile(g,b):
	var p=b.p
	var dir=b.v.normalized()
	var a=dir.angle()
	var r=b.r
	if b.style=="javelin":
		black_spear(g,p,a)
		return
	if b.style=="arrow":
		var col=b.color if r>8 else Color("ffbd65")
		g.glow(p,21,col,0.35)
		stamp(g,ARROW,p-dir*6,Vector2(37,11)*(1.35 if r>8 else 1.0),a)
		if r>8:g.draw_line(p-dir*19,p-dir*55,Color(col,0.65),3)
		return
	if b.style=="ice":
		g.glow(p,29,FROST,0.44)
		stamp(g,ICE,p-dir*5,Vector2(14,31),a+PI/2)
		var mote=p-dir*(21+fposmod(g.clock*80+p.x*0.06,13))
		g.rect(mote.x,mote.y,3,3,FROST)
	else:
		var large=r>12
		var span=55 if large else 26
		g.glow(p,r*3.7,EMBER,0.6)
		flame(g,p-dir*r*0.55,span,a-PI/2,int(b.life*3+p.y*0.03))
		for j in (4 if large else 1):
			var offset=fposmod(g.clock*2.8+j*0.26,1.0)
			var mote=p-dir*span*(0.45+offset*0.65)+dir.orthogonal()*sin(p.y+7*j)*r*0.72
			g.rect(mote.x,mote.y,4,4,Color(SUN,1-offset))

static func eruption(g,e,k):
	var age=1.0-k
	var frost=e.kind=="shatter"
	var col=FROST if frost else EMBER
	g.glow(e.p,e.size*1.45,col,0.46*k)
	var power=smoothstep(0,0.12,age)*(1-smoothstep(0.48,1.0,age))
	for i in [0,4,1,3,2]:
		var dx=(i-2)*0.4
		var h=(1-absf(dx)*0.56)*power*e.size*1.52
		var foot=e.p+Vector2(dx*e.size,6+sin(i*4)*9)
		if h<1:continue
		if frost:
			var a=dx*0.66
			stamp(g,ICE,foot+Vector2.UP.rotated(a)*h*0.42,Vector2(h*0.41,h),a,Color(Color.WHITE,minf(1,k*3)))
		else:
			flame(g,foot-Vector2(0,h*0.35),h,dx*0.32,i,minf(1,k*3))
	for j in 14:
		var dir=Vector2.from_angle(j*TAU/14)
		var pt=e.p+dir*(0.15+age)*e.size+Vector2.UP*(24+6*(j%4))*sin(age*PI)
		g.rect(pt.x,pt.y,4,6,Color(col,k))
		if j%3==0:spark(g,pt,4,Color(Color.WHITE,k))

static func black_spear(g,tip,angle,opacity=1.0):
	var axis=Vector2.from_angle(angle)
	g.glow(tip-axis*28,48,Color("ffa54e"),0.46*opacity)
	stamp(g,JI,tip-axis*70,Vector2(140,35),angle,Color(Color.WHITE,opacity))

static func telegraph(g,w):
	if w.type=="直投":
		var projected=w.source+w.dir*1300
		var corners=[g.FIELD.position,Vector2(g.FIELD.end.x,g.FIELD.position.y),g.FIELD.end,Vector2(g.FIELD.position.x,g.FIELD.end.y)]
		for i in 4:
			var point=Geometry2D.segment_intersects_segment(w.source,projected,corners[i],corners[(i+1)%4])
			if point!=null:
				projected=point
				break
		g.draw_dashed_line(w.source,projected,Color("ff6164bd"),4,16)
		g.draw_line(w.source,w.source.lerp(projected,1-w.time/w.life),Color("ffae58"),2)
		var top=w.source.y-133 if w.source.y>255 else w.source.y+44
		g.rect(w.source.x-28,top,56,23,Color(g.INK,0.9))
		g.mid("直投",w.source.x,top+17,15,g.GOLD,true)
		return
	var elapsed=w.life-w.time
	if elapsed<0.36:
		black_spear(g,w.source+Vector2.UP*(92+elapsed*1620),-PI/2)
	elif w.time<0.38:
		var y=w.time/0.38
		black_spear(g,w.p-Vector2(0,(w.p.y+130)*y),PI/2)

static func strike_ground(g,e,k):
	var age=1-k
	if e.kind in ["spear","quake"]:
		var opacity=minf(1,k*2.5)
		var heavy=e.kind=="spear"
		var count=9 if heavy else 6
		g.glow(e.p,e.size,Color("f78027"),0.46*k)
		# Dark stepped fissures, glowing seams, then fragments rising at the rim.
		for ray in count:
			var dir=Vector2.from_angle(ray*TAU/count+0.25+0.17*cos(ray*6.96))
			var normal=dir.orthogonal()
			var prev=e.p
			for j in range(1,1+mini(9,int(age*54))):
				var pt=(e.p+dir*(j*e.size/9)+normal*sin(j*8+ray*5)*6).snapped(Vector2(3,3))
				g.draw_line(prev,pt,Color("130c12",opacity),7)
				g.draw_line(prev,pt,Color("ff9536",opacity),2)
				prev=pt
				if j==4 and ray%2==0:
					var split=pt+dir.rotated(0.8)*e.size*0.24
					g.draw_line(pt,split,Color("130c12",opacity),4)
					g.draw_line(pt,split,Color("ffa938",opacity),1)
			var rock=e.p+dir*e.size*(0.62+0.14*sin(ray*4.7))
			var h=(22+ray%4*7 if heavy else 12+ray%3*6)*sin(PI*sqrt(age))
			if h<2:continue
			var size=Vector2((18+ray%3*5) if heavy else 15,h)
			var tilt=dir.x*0.46
			stamp(g,RUBBLE,rock+Vector2.UP.rotated(tilt)*h*0.45,size,tilt,Color(Color.WHITE,opacity),-1 if dir.x>0 else 1)
		if heavy:black_spear(g,e.p+Vector2.DOWN*14,PI/2,opacity)
	for j in 12:
		var dir=Vector2.from_angle(j*TAU/12)
		var pt=e.p+dir*e.size*age
		var rise=sin(age*PI)*(15+5*(j%4))
		puff(g,pt+Vector2.UP*rise*0.3,14+age*21,Color("d39d79",k*0.7),1 if j%2==0 else -1)
		pt.y-=rise
		g.rect(pt.x,pt.y,7,6,Color("3e2e35",k))
		g.rect(pt.x,pt.y,7,2,Color(SUN,k))

# A travelling blade, with a sharp leading point and a tapering wake. Draw
# separate bands on the same curve so the bright edge survives at 1x zoom.
static func crescent(g,p,r,angle,span,depth,outer,inner,c):
	var strip=PackedVector2Array()
	var back=PackedVector2Array()
	for i in 25:
		var u=i/24.0
		var v=Vector2.from_angle(angle+span*u)
		var edge=r*(0.84+0.16*u+0.11*sin(PI*u))
		var width=depth*sin(PI*u)*(0.42+1.15*u)
		strip.append(p+v*(edge-outer*width))
		if i>0 and i<24:back.append(p+v*(edge-inner*width))
	back.reverse()
	strip.append_array(back)
	g.draw_colored_polygon(strip,c)

static func cleave(g,e,k,shadow,base,light,depth):
	var t=1.0-k
	var tip=0.15+0.85*smoothstep(0.0,0.51,t)
	var tail=0.88*smoothstep(0.32,1.0,t)
	var sweep=e.face*e.half_angle*2
	var angle=e.angle+sweep*(tail-0.5)
	var span=sweep*(tip-tail)
	var alpha=smoothstep(0.0,0.44,k)
	var p=e.p+Vector2.UP*7
	var r=e.size
	var width=depth*(1.18 if e.get("strong",false) else 1.0)*minf(1,absf(span)*1.7)
	crescent(g,p,r,angle,span,width,-0.06,1.36,Color(shadow,0.76*alpha))
	crescent(g,p,r,angle,span,width,0,1.0,Color(base,0.94*alpha))
	crescent(g,p,r,angle,span,width,0.04,0.59,Color(light,alpha))
	crescent(g,p,r,angle,span,width,0.10,0.30,Color(Color.WHITE,alpha))
	crescent(g,p,r+6,angle+span*0.16,span*0.74,3,0,1,Color(light,alpha*0.88))
	crescent(g,p,r-width*0.58,angle-span*0.08,span*0.59,3,0,1,Color(light,alpha*0.78))
	var head=p+Vector2.from_angle(angle+span)*r
	g.glow(head,26,light,0.48*alpha)
	spark(g,head,5,Color(light,alpha))
	var hot=e.kind=="bash"
	if hot:
		# Sparks scatter off the heavy rim instead of following the whole arc.
		for i in 5:
			var v=Vector2.from_angle(e.angle+e.face*(0.38+i*0.38))
			var origin=head+v*9*t
			var end=origin+v*(8+i%3*6)*alpha
			g.draw_line(origin.round(),end.round(),Color(EMBER,alpha),3)
			g.draw_line(origin.round(),origin.lerp(end,0.78).round(),Color(SUN,alpha),1)
	elif g.selected==g.D.VULPISFOGLIA:
		# Forked silver discharge just inside the rapier's cutting edge.
		var bolt=PackedVector2Array()
		for i in 13:
			var ray=Vector2.from_angle(angle+span*(0.18+i*0.059))
			var gap=width*(0.68+0.41*sin(i*2.6+floor(t*10)))
			bolt.append((p+ray*(r-9-gap)).round())
		g.draw_polyline(bolt,Color(base,alpha*0.72),3)
		g.draw_polyline(bolt,Color(Color.WHITE,alpha),1)
	elif g.selected==g.D.BELLONE:
		crescent(g,p,r-18,angle+span*0.30,span*0.74,6,0,1,Color(base,alpha*0.86))
	for j in 10:
		var u=(j+0.3)/10.0
		var a=angle+span*u
		var normal=Vector2.from_angle(a)
		var pos=p+normal*(r-6+((j*13)%19)*t*1.6)
		var dir=Vector2.from_angle(a+e.face*(1.03+0.22*(j%3)))
		var length=(8+j%4*3)*alpha
		var col=Color(EMBER if hot else base,alpha)
		g.draw_line(pos.round(),(pos+dir*length).round(),col,3)
		g.draw_line(pos.round(),(pos+dir*length*0.72).round(),Color(SUN if hot else Color.WHITE,alpha),1)

static func blade(g,e,k):
	var lane=e.kind=="lane"
	var last=e.kind=="finisher"
	var length=e.size if lane else e.size*2
	var dir=Vector2.from_angle(e.angle)
	var center=e.p+dir*length*0.5 if lane else e.p
	var age=e.life-e.time
	var t=clampf(age/(0.32 if lane or last else 0.145),0,1)
	var side=dir.orthogonal()
	# Smoke remains after the bright edge passes. Each cut has its own path.
	for j in (13 if lane or last else 6):
		var f=fposmod(j*0.618+0.11,1.0)
		var u=clampf((age-f*0.06)/e.life,0,1)
		var sign_y=1 if j%2==0 else -1
		var loc=center+dir*((f-0.5)*length+14*u)+side*sign_y*(6+u*(23+j%4*6))
		loc.y-=u*16
		var density=sin(sqrt(u)*PI)
		var tone=Color("ffe9d1") if j%3==0 else Color("bdb0ac")
		puff(g,loc,12+u*31,Color(tone,density*0.68),sign_y)
		if u<0.7:
			var pt=loc+side*sign_y*9
			g.rect(pt.x,pt.y,5,4,Color(EMBER,1-u))
	if t>=1:return
	var intensity=1.0-smoothstep(0.28,1.0,t)
	var w=length*(0.86+minf(t,0.26)*0.7)
	var h=(54 if last else (41 if lane else 31))*(1.0-0.72*t)
	g.glow(center,w*0.47,RUBY,0.4*intensity)
	stamp(g,SABER,center,Vector2(w,h),e.angle,Color(Color.WHITE,intensity))
	stamp(g,SABER,center+side*(13+t*13),Vector2(w*0.78,h*0.24),e.angle+0.03,Color(RUBY,intensity))
	spark(g,center+dir*w*(minf(1,t*3)-0.52),10 if last else 7,Color(Color.WHITE,intensity))
	if last:
		stamp(g,SABER,center,Vector2(w*0.9,h*0.66),e.angle+PI*0.56,Color(Color.WHITE,intensity))
		spark(g,center,18,Color(SUN,intensity))

static func sigil(g,p):
	var lift=sin(g.clock*5)*4
	var center=p-Vector2(0,20+lift)
	g.glow(center,97,RUBY,0.58)
	stamp(g,SIGIL,center,Vector2(81,132))

static func lightning(g,p):
	var tick=floori(g.clock*16)
	for j in 4:
		var start=TAU*j/4+tick*0.105
		var prev=p+Vector2.from_angle(start)*39
		for i in range(1,9):
			var offset=sin(183*i+57*tick+j*13)
			var dir=Vector2.from_angle(start+0.165*i)
			var pt=(p+dir*(43+offset*13)).snapped(Vector2(2,2))
			g.draw_line(prev,pt,Color("15051b"),5)
			g.draw_line(prev,pt,RUBY,2)
			if i==4:
				g.draw_line(pt,pt+dir.rotated(0.45)*16,RUBY,2)
				spark(g,pt,4,Color("ff7f8d"))
			prev=pt

static func aura(g,center,front):
	# Split the tilted ellipse around the sprite to give the ring depth.
	var start=0 if front else 64
	for j in range(start,start+64):
		var a=j*TAU/128
		var pt=(center+Vector2(66*cos(a),22*sin(a)).rotated(-0.18)+Vector2(0,6*sin(g.clock*3.6))).snapped(Vector2(2,2))
		var bright=cos(a*3-g.clock*5)
		g.rect(pt.x-3,pt.y-3,7,7,Color(SUN,0.32))
		g.rect(pt.x-2,pt.y-1,5,3,SUN if bright<0.55 else Color("ffffb2"))
		if bright>0.997:spark(g,pt,6,Color.WHITE)

static func mist(g,center,face):
	g.glow(center,97,RUBY,0.4)
	for j in 21:
		var t=fposmod(g.clock*(0.7+(j%4)*0.12)+j*0.381,1)
		var pt=center+Vector2(face*(sin(j*5.61)*52-29*t),32-105*t+sin(j*2.97)*14)
		var tint=Color("e1052a") if j%3 else Color("77001f")
		puff(g,pt,26+24*t,Color(tint,sin(t*PI)*0.88),face)
		g.rect(pt.x-10,pt.y-14,3,6,Color(RUBY,1-t))

static func eye(g,pos,face):
	var prev=pos
	for j in g.eye_history.size():
		var t=(j+1.0)/(g.eye_history.size()+1.0)
		var next=g.eye_history[j]+Vector2(-face*38*t,-13*t+sin(g.clock*10-t*5)*t*5)
		var steps=maxi(1,ceili(prev.distance_to(next)/2.0))
		for i in steps:
			var pt=prev.lerp(next,float(i)/steps).snapped(Vector2(2,2))
			g.rect(pt.x-2,pt.y-2,5,5,Color(RUBY,(1-t)*0.6))
			g.rect(pt.x-1,pt.y-1,3,2,Color("ff3e44",1-t))
		prev=next
	g.glow(pos,21,RUBY,0.94)
	g.rect(pos.x-7,pos.y-2,14,4,RUBY)
	g.rect(pos.x-4,pos.y-1,8,2,Color("fff6de"))
