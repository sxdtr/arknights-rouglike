extends RefCounted

const DRAGONS=preload("res://art/pixel/animations/ling_dragons.png")
const Xianjing=preload("res://scripts/xianjing.gd")
const FREELING=preload("res://art/pixel/animations/freeling.png")
const DARK=Color("070b14")
const DEEP=Color("092d43")
const CYAN=Color("66e6ff")
const PALE=Color("d0fff9")
const MINT=Color("46dbc8")
const SUN=Color("ffbf51")
const ZERO=Vector2.ZERO

# The two silhouettes in the second row interlock at the smoke / muzzle.
# UV boundaries follow the transparent gutter so the tail and nose stay intact.
const COIL=[
	[Vector2(22,0),Vector2(614,0),Vector2(614,603),Vector2(22,603)],
	[Vector2(664,0),Vector2(1263,0),Vector2(1263,603),Vector2(664,603)],
	[Vector2(12,641),Vector2(610,641),Vector2(610,860),Vector2(525,914),Vector2(525,1214),Vector2(12,1214)],
	[Vector2(610,641),Vector2(1263,641),Vector2(1263,1214),Vector2(525,1214),Vector2(525,914),Vector2(610,860)]
]
const COIL_FEET=[Vector2(308,560),Vector2(960,565),Vector2(308,1147),Vector2(992,1150)]
const SMALL_X=[224,664,1076,1518]

static func companion(g,kind,p,face,frame,alpha,t):
	var coil=kind=="freeling"
	var height=74.0 if coil else 56.0
	var feet=p+Vector2(0,13+sin(t*4.6+p.x*0.01)*1.6)
	g.shadow(p+Vector2.DOWN*16,28 if coil else 19)
	if coil:
		g.glow(p+Vector2.UP*18,50,MINT,0.31*alpha)
		g.glow(p+Vector2.UP*28,30,PALE,0.16*alpha)
	else:
		g.glow(p,36,CYAN,0.19*alpha)
	g.draw_set_transform(feet.round(),0,Vector2(-face if coil else face,1))
	var mod=Color(Color.WHITE,alpha)
	if coil:
		mod=Color(1.08,1.16,1.17,alpha)
		var pts=PackedVector2Array()
		var uv=PackedVector2Array()
		for pt in COIL[frame]:
			pts.append((pt-COIL_FEET[frame])*(height/532.0))
			uv.append(pt/FREELING.get_size())
		g.draw_polygon(pts,PackedColorArray([mod]),uv,FREELING)
		var eye=[Vector2(142,341),Vector2(798,185),Vector2(124,961),Vector2(648,932)][frame]
		var glint=(eye-COIL_FEET[frame])*(height/532.0)
		g.glow(glint,11,SUN,0.64*alpha)
		g.draw_line(glint-Vector2(5,0),glint+Vector2(3,-1),Color("ffed83",alpha),1.3)
	else:
		var size=DRAGONS.get_size()/Vector2(4,2)
		var crop=Rect2(Vector2(frame,0)*size,size)
		var pivot=Vector2(SMALL_X[frame],346)
		var s=height/302.0
		g.draw_texture_rect_region(DRAGONS,Rect2((crop.position-pivot)*s,size*s),crop,mod)
	g.draw_set_transform(ZERO)

static func coil_frame(s):
	# Keep the long body coiled at rest. Compress before contact, then
	# extend the muzzle on the damage frame and lift the neck to recover.
	if s.pose>0.18:return 3
	if s.pose>0.06:return 1
	if s.cd>0 and s.cd<0.15 and s.appear<0.24:return 2
	return 0

static func companions(g):
	var role=g.sui
	var t=g.clock if g.smooth_camera else 0.0
	if g.selected==g.D.LING and role.merging>0:
		var a=1.0-role.merging/role.FUSION_TIME
		for i in 2:
			var p=role.split[i].lerp(role.center,smoothstep(0.10,0.88,a))
			p+=Vector2.RIGHT.rotated(a*PI+i*PI)*sin(a*PI)*20
			companion(g,"xianjing_small",p,1 if p.x<role.center.x else -1,int(a*5)%2,1.0-smoothstep(0.74,1.0,a),t)
		for j in 11:
			var q=role.center+Vector2(46*cos(2.4*j)*(1-a),15)
			var rise=fposmod(a*2+j*0.27,1.0)
			var top=q+Vector2.UP*(10+rise*103)
			g.draw_line(top,top+Vector2.DOWN*(14+rise*19),Color(CYAN,0.8*a*(1-rise)),1.5)
			g.glow(top,10,CYAN,0.5*a)
	for s in role.spirits:
		var alpha=clampf(minf((0.40-s.appear)*7,s.life*5),0.0,1.0)
		if s.kind=="xianjing":
			var foe=g.nearest(s.p) if s.cd<Xianjing.WINDUP else null
			Xianjing.draw(g,s,Xianjing.stance(s,foe),alpha)
			continue
		var frame=int(s.travel*0.038+t*1.5)%2
		if s.kind=="freeling":
			frame=coil_frame(s)
		elif s.pose>0:
			frame=1 if s.pose>0.262 else (2 if s.pose>0.108 else 3)
		companion(g,s.kind,s.p,s.face,frame,alpha,t)
		if s.kind=="xiaoyao":
			var p=s.p+Vector2.DOWN*21
			g.draw_polyline(PackedVector2Array([p+Vector2(-6,-3),p,p+Vector2(6,-3)]),Color(SUN,alpha),2.3)

# A tapered wash, built with one contour and a separate rim. Keep the
# centre transparent so hit telegraphs and ink dragons are visible.
static func stroke(g,p,r,a,b,width,col):
	if absf(a-b)<0.006 or width<0.05 or col.a<0.005:return
	var pts=PackedVector2Array()
	var inner=PackedVector2Array()
	var count=clampi(ceili(absf(b-a)*r/7.0),12,68)
	for i in count+1:
		var u=float(i)/count
		var v=Vector2.RIGHT.rotated(lerpf(a,b,u))
		var w=width*pow(maxf(sin(PI*u),0.0),0.73)*(0.68+0.46*u)
		pts.append(p+v*r)
		if i>0 and i<count:inner.append(p+v*(r-w))
	inner.reverse()
	pts.append_array(inner)
	g.draw_colored_polygon(pts,col)

static func crescent(g,f,k):
	var a=1.0-k
	var mode=f.get("stroke",3)
	var side=f.get("sweep_face",-1.0 if cos(f.angle)<0 else 1.0)
	var p=f.p+Vector2.UP*17
	var r=f.size
	var dragon=f.kind=="dragon_arc"
	var col=CYAN if dragon else MINT
	var tail:float
	var tip:float
	if dragon:
		# The first frame is already at sword contact. Let the wave continue
		# down the same flank, confined to the forward sector of the hit.
		var half_span=f.half_span
		tail=f.angle+side*lerpf(-half_span,half_span*0.68,smoothstep(0.4,1.0,a))
		tip=f.angle+side*lerpf(-0.36,half_span,smoothstep(0.0,0.53,a))
	else:
		var span=[2.56,3.33,3.13,4.94][mode]
		tail=f.angle-side*span*(0.54-0.72*smoothstep(0.40,1.0,a))
		tip=f.angle+side*span*(smoothstep(-0.14,0.46,a)-0.54)
	var alpha=smoothstep(0,0.55,k)
	var width=(22.0 if mode==3 else 14.0)*(0.6+0.4*k)
	stroke(g,p,r,tail,tip,width,Color(DARK,alpha*0.93))
	stroke(g,p,r-4,tail-0.29*side,tip-0.21*side,width*0.27,Color(DEEP,alpha))
	stroke(g,p,r-0.85*width,tail,tip+0.11*side,2.6,Color(DARK,alpha*0.72))
	if mode==0 or mode==1:
		# Dry-brush edges break into droplets behind the moving tip.
		for j in 17:
			var u=0.5+0.49*sin(1.72*j)
			var v=Vector2.RIGHT.rotated(lerpf(tail,tip,u))
			var at=p+v*(r-width*0.58+cos(4.6*j)*6.0)
			var droplet=(1.0+3.0*absf(sin(j*0.49)))*sin(PI*u)
			g.draw_circle(at,maxf(0.4,droplet),Color(DARK,alpha*0.86))
			g.draw_line(at,at+v.orthogonal()*side*droplet*3.0,Color(DARK,alpha*0.67),2.4)
	if mode in [1,3]:
		stroke(g,p,r+1,tail,tip,3.3 if mode==1 else 6.1,Color(col,alpha))
		stroke(g,p,r+1.6,tail+0.33*side,tip+0.026*side,1.9,Color(PALE,alpha))
		var q=p+Vector2.RIGHT.rotated(tip)*(r-4)
		g.glow(q,22,col,alpha*0.5)
		if mode==3:
			stroke(g,p,r-1,lerpf(tail,tip,0.43),tip+0.03*side,8,Color(PALE,alpha*0.89))
			stroke(g,p,r+7,tail,tip-0.23*side,1.5,Color(CYAN,alpha*0.5))
	for j in 13:
		var dir=Vector2.RIGHT.rotated(lerpf(tail,tip,fposmod(j*0.618,1)))
		var q=p+dir*(r+cos(j*7.3)*9+a*10)
		g.draw_line(q,q+dir.orthogonal()*side*(4+j%6),Color(col if j%4==0 else DARK,alpha),1.6)

static func pool(g,p,r,fade,t):
	g.draw_set_transform(p,0,Vector2(1,0.47))
	g.draw_circle(ZERO,r*0.67,Color(DARK,0.37*fade))
	for i in 3:
		var angle=t*2.1+2.1*i
		stroke(g,ZERO,r*0.9,angle,angle+2.8,r*0.39,Color(DARK,0.85*fade))
		stroke(g,ZERO,r*0.93,angle+0.5,angle+2.9,2.5,Color(CYAN,0.7*fade))
	g.draw_set_transform(ZERO)

static func splash(g,f,k):
	var age=1.0-k
	var a=smoothstep(0,0.7,k)
	var r=f.size*(0.38+0.62*smoothstep(0,0.62,age))
	var p=f.p
	pool(g,p+Vector2.DOWN*8,r,a,age*1.3)
	var wide=f.get("stroke",0)==3
	if wide:
		# Silver gouache rises from inside the ink before the rim fades.
		for j in 3:
			var start=age*1.4+j*TAU/3.0
			stroke(g,p,r,start,start+2.88,11.0*k,Color(DARK,a*0.85))
			stroke(g,p,r-1.0,start+0.44,start+2.8,3.2*k,Color(PALE,a*0.87))
			stroke(g,p,r+5.0,start+0.6,start+2.4,1.5,Color(CYAN,a*0.67))
		for j in 8:
			var dir=Vector2.UP.rotated(-0.98+j*0.28)
			var base=p+dir*11
			var side=dir.orthogonal()*k*9.0
			var tip=base+dir*r*(0.85+0.20*sin(j*4.9))
			g.draw_colored_polygon(PackedVector2Array([base-side,tip,base+side]),Color(PALE,0.84*k))
			g.draw_line(base,tip+dir*14,Color(Color.WHITE_SMOKE,0.54*k),1.2)
	elif f.has("stroke"):
		for i in 3:
			var start=age*1.6+i*TAU/3.0
			stroke(g,p,r,start,start+2.65,12.0*k,Color(DARK,a*0.89))
			stroke(g,p,r+6,start+0.66,start+2.15,1.7,Color(DARK,a*0.82))
	for j in 12:
		var dir=Vector2.RIGHT.rotated(j*2.4+0.38)
		var q=p+dir*Vector2(1,0.46)*r*(0.4+0.51*absf(cos(j)))
		var d=dir*Vector2(0.34,0.42)+Vector2(0.26,-0.62)
		var tip=q+d*r*(0.27+0.84*absf(sin(j*4.1)))*(0.4+0.6*age)
		var side=d.orthogonal()*r*0.067*k
		var color=MINT if j%4==1 else (Color("b5c8c1") if j%5==0 and wide else DARK)
		g.draw_colored_polygon(PackedVector2Array([q-side,tip,q+side]),Color(color,0.83*a))
		g.draw_circle(tip+d*8,1.1+j%3,Color(color,a))
	g.glow(p,36,PALE,k*k*0.52)

static func cut(g,f,k):
	var age=1.0-k
	var p=f.p+Vector2.UP*11
	var r=f.size
	var angle=f.angle
	var flood=f.get("stroke",0)==2
	if flood:angle=-0.28+0.18*sin(p.y*0.09)
	var dir=Vector2.RIGHT.rotated(angle)
	var norm=dir.orthogonal()
	var flash=1.0-smoothstep(0.08,0.39,age)
	var gold=f.color==g.GOLD
	var light=SUN if gold else CYAN
	if flash*r>1.5:
		g.glow(p,r,light,flash*0.75)
		g.diamond(p,flash*0.34*r,Color(PALE,flash),true)
	var a=smoothstep(0.0,0.40,k)
	if gold:
		# Confine the glint to the target so it never paints over the dragon's eyes.
		var nose=p-dir*r*(0.52-age*0.5)
		var tip=p+dir*r*(0.55+0.41*age)
		g.draw_line(nose,tip,Color(SUN,0.94*a),3.0)
		g.draw_line(nose,tip-dir*4,Color(PALE,a),1.2)
		for i in [-1,1]:
			var lead=p+norm*i*(6+age*12)+dir*r*age*0.5
			g.draw_line(lead-dir*3,lead+dir*4,Color(SUN,a),1.4)
		return
	if flood:
		g.glow(p,r*1.45,Color("29add2"),0.46*a)
		for i in 9:
			var root=p+Vector2(6.2*(i-4),sin(i*4.3)*8+13)
			var tip=root+Vector2(1.0,-1.3+sin(i*1.29)*0.62)*r*(0.15+0.26*age+0.27*absf(sin(i*2.41)))
			var w=Vector2(6.7*k,0)
			g.draw_colored_polygon(PackedVector2Array([root-w,tip,root+w]),Color(DARK,a*0.80))
			g.draw_circle(tip+Vector2(5,-4),1+i%2,Color(DARK,a))
			g.draw_line(tip+Vector2(-8,9),tip+Vector2(-4,4),Color(CYAN,0.84*a),1.3)
	for j in range(-2,3):
		var mid=p+norm*(j*5+sin(3.7*j)*2)
		var from=mid-dir*r*(1.0-0.17*abs(j)-0.38*age)
		var to=mid+dir*r*(0.64+0.73*age-0.15*abs(j))
		var col=light if j==1 and not flood else DARK
		g.draw_colored_polygon(PackedVector2Array([from,mid-norm*4,to,mid+norm*3]),Color(col,a))
		if j==0:g.draw_line(from,to,Color(Color.WHITE,flash),3)
		if j==1 and flood:g.draw_line(mid,to,Color(CYAN,a*0.62),1.2)
		g.draw_line(to+dir*4,to+dir*(6+abs(j)),Color(col,a),2)

static func trail(g,b):
	var dir=b.v.normalized()
	var p=b.p
	var lantern=b.style=="lantern"
	var color=SUN if lantern else MINT
	var tip=b.r
	g.glow(p,tip*3.5,color,0.42)
	for j in range(-2,3):
		var q=p+dir.orthogonal()*j*2.2
		var end=q-dir*(46-abs(j)*11)+dir.orthogonal()*(4*sin(j*2+g.run_time*26))
		var w=dir.orthogonal()*2.5
		g.draw_colored_polygon(PackedVector2Array([q-w,end,q+w]),color if lantern and j==0 else DARK)
		g.draw_circle(end-dir*(6+abs(j)),1.6,DARK)
	g.draw_circle(p,tip+1.5,DARK)
	g.draw_arc(p,tip,dir.angle()-1.9,dir.angle()+1.9,14,color,2)
	if lantern:
		g.draw_circle(p,tip-1,SUN)
		g.diamond(p,tip*0.74,Color("fff7d1"),true)
	else:
		g.draw_circle(p-dir*2,tip*0.55,DEEP)
		g.draw_line(p+dir*2,p+dir*4,PALE,2)
