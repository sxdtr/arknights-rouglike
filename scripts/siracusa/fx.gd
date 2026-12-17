extends RefCounted

const D=preload("res://scripts/data.gd")
const Familiars=preload("res://scripts/siracusa/familiars.gd")
const DARK=Color("131124")
const PALE=Color("fffaf0")
const SUN=Color("ffdc56")
const RED=Color("db2047")

static func shard(g,p,angle,length,width,c):
	# The last fade frame can collapse both tips onto the same pixel.
	if length<0.5 or width<0.1:return
	var a=Vector2.from_angle(angle)
	var n=a.orthogonal()*width
	g.draw_colored_polygon(PackedVector2Array([p-a*length*0.28,p+n,p+a*length,p-n]),c)

static func star(g,p,r,c):
	if r<1.0:return
	g.glow(p,r*1.4,c,0.44)
	for j in 4:shard(g,p,j*PI/2,r*(1 if j%2 else 0.7),r*0.14,c)
	g.diamond(p,r*0.26,Color(PALE,c.a),true)

# All damaging fields use their simulation radius in world space.
static func boundary(g,p,r,c,t,n):
	g.draw_circle(p,r,Color(c,0.055))
	g.draw_arc(p,r-4,0,TAU,96,Color(c,0.28),1.7)
	g.draw_arc(p,r,0,TAU,96,Color(c,0.58),2)
	for j in n:
		var a=t*0.4+j*TAU/n
		g.draw_arc(p,r-1,a,a+PI/n,10,Color(c,0.98),3)
		g.diamond(p+Vector2.from_angle(a)*r,4.5,c,true)

static func smoke(g,p,r,t,c):
	for j in 21:
		var a=t*0.83+j*2.4
		var frac=fposmod(t*0.55+j*0.236,1)
		var pos=p+Vector2.from_angle(a)*(r*(0.45+frac*0.48))
		pos.y-=frac*14
		var radius=(0.45+sin(PI*frac))*r*0.18
		g.draw_circle(pos,radius,Color(DARK,0.35*sin(PI*frac)))
		g.draw_arc(pos,radius,a,a+1.6,6,Color(c,0.58*sin(PI*frac)),2.0)
		g.diamond(pos,radius*0.18,Color(c,1-frac),true)

# Swirling wisps pass behind the body and reappear in front of the boots.
static func gravity_mist(g,front):
	var t=g.run_time
	var strength=smoothstep(0.0,0.32,g.buffs[2])*smoothstep(0.0,0.22,g.sui.durations[2]-g.buffs[2])
	for j in 5:
		var phase=t*1.55+TAU*j/5
		for k in 14:
			var u=k/14.0
			var a=phase-u*1.24
			if (sin(a)>=0)!=front:continue
			var wave=sin(a*3+t*2.6+j)*5
			var p=g.player+Vector2(cos(a)*(61+wave),sin(a)*27-13-u*23+wave)
			var edge=sin(PI*(0.09+u*0.90))
			var size=roundf((5+edge*9+sin(a*7+t+j)*3)/2)*2
			var alpha=strength*edge*(0.74 if front else 0.96)
			var q=p.snapped(Vector2(2,2))
			g.draw_rect(Rect2(q-Vector2(size,size*0.5),Vector2(size*2,size)),Color("06133e",alpha*0.67))
			g.draw_rect(Rect2(q-Vector2(size*0.5,size),Vector2(size,size*1.5)),Color("0a2561",alpha*0.74))
			g.draw_rect(Rect2(q-Vector2(size*0.5,size),Vector2(size,4)),Color("1c4ba1",alpha*0.79))
			if k%3==1:g.draw_rect(Rect2(q-Vector2(0,size+4),Vector2(4,2)),Color("539cf6",alpha))

static func field(g):
	var t=g.run_time
	var p=g.player
	var c=g.tint
	var role=g.sui
	match g.selected:
		D.LAPPLAND:
			for w in role.wolves:
				if w.mode!=2:continue
				g.draw_circle(w.p,role.AURA,Color("38081e",0.17))
				boundary(g,w.p,role.AURA,RED,t,5)
				smoke(g,w.p,role.AURA,t+w.p.x,RED)
		D.PENANCE:
			if g.buffs[1]<=0:return
			var r=role.THORNS
			boundary(g,p,r,SUN,t,12)
			for j in 36:
				var a=j*TAU/36+t*0.4
				var b=a+TAU/36
				var v=Vector2.from_angle(a)
				var n=p+v*(r-13)
				var tip=p+Vector2.from_angle(b)*(r-13)
				var bend=n.lerp(tip,0.5)-v*(8 if j%2 else -8)
				g.draw_polyline(PackedVector2Array([n,bend,tip]),Color("d6933f"),3)
				shard(g,bend,a+0.4,16 if j%3 else 28,4,SUN)
				if j%3==0:star(g,n,10,PALE)
		D.BELLONE:
			if g.buffs[1]>0 or g.buffs[2]>0:
				smoke(g,p,62,t,c)
				g.glow(p,87,c,0.26)
		D.SUZURAN:
			if g.buffs[2]<=0:return
			var r=role.FIELD_RADIUS
			boundary(g,p,r,c,t,9)
			for j in 9:
				var a=TAU*j/9+t*0.4
				var pos=p+Vector2.from_angle(a)*(r-16)
				var sc=0.92+sin(t*4+j)*0.14
				g.glow(pos,39,c,0.65)
				shard(g,pos,-1.7+0.32*sin(t*6+j),24*sc,9,c)
				shard(g,pos,-1.25,15*sc,5,PALE)
				g.diamond(pos,6,PALE,true)
			for j in 46:
				var f=fposmod(t*0.44+j*0.318,1.0)
				var dot=p+Vector2.from_angle(j*2.4+t*0.16)*sqrt(f)*r
				g.diamond(dot,4*sin(PI*f),Color(PALE,0.79),true)
		D.ANGELINA:
			if g.buffs[1]>0:
				g.draw_arc(p+Vector2.DOWN*16,27,t*4,t*4+4.7,27,c,2.5)
			if g.buffs[2]<=0:return
			gravity_mist(g,false)
			for j in 3:
				var radius=51+13*j
				var a=t*(1.5+j*0.7)*(-1 if j==1 else 1)
				g.draw_arc(p,radius,a,a+4.7,60,Color("061530",0.83),6)
				g.draw_arc(p,radius+3,a,a+4.7,60,Color(c,0.86),1.8)
				g.draw_arc(p,radius-3,a,a+1.5,23,Color("8db7ff"),2)
				for i in 3:
					var theta=a+i*2.1
					var q=p+Vector2.from_angle(theta)*radius
					g.shadow(q,8)
					q.y-=15+9*sin(t*3+i+j)
					g.draw_set_transform(q.round(),theta,Vector2.ONE)
					g.draw_colored_polygon(PackedVector2Array([Vector2(-8,-2),Vector2(1,-8),Vector2(8,-4),Vector2(4,7),Vector2(-3,6)]),Color("152440"))
					g.draw_line(Vector2(-7,-2),Vector2(1,-7),c,2)
					g.draw_line(Vector2(1,-6),Vector2(3,1),Color("6d8ed8"),3)
					g.draw_set_transform(Vector2.ZERO)

static func marks(g,e):
	var p=e.p+Vector2.UP*46
	if e.get("fracture",0)>0:
		for j in e.fracture:
			var point=p+Vector2(10*(j-1),0)
			g.diamond(point,6,DARK,true)
			g.diamond(point,4,g.tint,true)
			g.draw_line(point-Vector2(2,-3),point+Vector2(2,-3),PALE,1)
	if e.get("foxfire",0)>0:
		g.draw_arc(e.p,e.r+6,0,TAU,32,Color(g.tint,0.77),2)
		star(g,p,8,g.tint)
	if e.get("fear",0)>0:
		for side in [-1,1]:shard(g,p+Vector2(side*5,0),side*0.55,7,2,RED)

static func overlay(g):
	if g.selected==D.ANGELINA and g.buffs[2]>0:gravity_mist(g,true)
	var p=g.player+Vector2.UP*17
	var t=g.run_time
	if g.selected in [D.ANGELINA,D.SUZURAN] and g.buffs[0]>0:
		for j in 2:
			var a=t*3.8+PI*j
			var v=Vector2.from_angle(a)
			var q=p+v*47
			g.glow(q,18,SUN,0.6)
			var pts=PackedVector2Array([q+v*9,q-v*5+v.orthogonal()*7,q-v*5-v.orthogonal()*7])
			g.draw_colored_polygon(pts,SUN)
			pts.append(pts[0])
			g.draw_polyline(pts,PALE,1.4)
	if g.selected==D.SUZURAN and g.buffs[1]>0:
		for j in 3:
			var a=t*2.8+j*TAU/3
			g.draw_arc(p,43,a,a+1.7,24,g.tint,2)
			star(g,p+Vector2.from_angle(a)*43,10,g.tint)
	if g.selected==D.VULPISFOGLIA and g.buffs[2]>0:
		for j in 3:
			var points=PackedVector2Array()
			for k in 9:
				var a=t*4+j*TAU/3+k*0.17
				points.append(p+Vector2.from_angle(a)*(44+sin(k*15+floor(t*13))*8))
			g.draw_polyline(points,Color("9553ff",0.66),5)
			g.draw_polyline(points,PALE,1.8)
	if g.selected==D.PENANCE and g.buffs[2]>0:
		for j in 16:
			var a=t+j*TAU/16
			shard(g,p+Vector2.from_angle(a)*49,a+0.65,13,3,SUN)

static func projectile(g,b,staff_tip=null):
	var dir=b.v.normalized()
	var p=b.p
	var c=b.color
	var trail=30.0
	if b.has("launch_offset"):
		# Ease the visible bolt from the wolf to the centreline of the shot.
		p+=b.launch_offset*clampf(1.0-(6.0-b.life)/0.13,0.0,1.0)
	elif staff_tip!=null:
		# Fan the first few frames out from the staff. Leave world collisions intact.
		var age=6.0-b.life
		var travel=minf(0.15,g.motion.duration*g.motion.RELEASE_END)
		if age<travel:
			var end=p+b.v*(travel-age)
			dir=staff_tip.direction_to(end)
			p=staff_tip.lerp(end,age/travel)
			trail=minf(trail,staff_tip.distance_to(p))
	g.glow(p,20,c,0.53)
	g.draw_line(p,p-dir*trail,Color(c,0.38),5)
	g.draw_line(p,p-dir*minf(trail,19),Color(PALE,0.85),2)
	if g.selected==D.VIGIL:
		shard(g,p,dir.angle(),11,3,PALE)
		if b.extra>0:g.draw_line(p,p-dir*40,Color("4a89ff"),2)
		return
	g.draw_circle(p,9,DARK)
	g.draw_arc(p,8,g.run_time*9,g.run_time*9+5.2,20,c,2.5)
	g.diamond(p,6,PALE,true)
	if g.selected==D.SUZURAN:star(g,p,12,c)

static func slam(g,p,r,t):
	var expand=1.0-pow(1.0-minf(1,t*2.9),3)
	var alpha=smoothstep(0.0,0.42,1-t)
	var ring=r*maxf(0.05,expand)
	var flash=1.0-smoothstep(0.07,0.48,t)
	g.glow(p,62,SUN,0.54*alpha)
	g.draw_circle(p,ring,Color("ffb222",flash*0.55))
	# Fork the fissures along fixed directions so they stay locked to the floor.
	for j in 7:
		var dir=Vector2.from_angle(j*TAU/7+0.12*sin(j*3.7))
		var n=dir.orthogonal()*(1 if j%2 else -1)
		var a=p+dir*ring*0.39+n*3
		var b=p+dir*ring*0.63-n*2
		var end=p+dir*(ring+3*(j%3))+n*2
		var path=PackedVector2Array([p,a.round(),b.round(),end.round()])
		g.draw_polyline(path,Color(DARK,alpha),5)
		g.draw_polyline(path,Color("ff9922",alpha),2)
		g.draw_line(b.round(),(end-n*10).round(),Color(DARK,alpha),2)
		g.draw_line(a.round(),b.round(),Color(PALE,alpha),1)
	g.draw_arc(p,ring,0,TAU,24,Color("ff9d15",alpha),5)
	g.draw_arc(p,ring,0,TAU,24,Color(PALE,alpha),2)
	for j in 14:
		var angle=j*TAU/14
		var d=Vector2.from_angle(angle)
		var q=p+d*ring
		var jump=sin(PI*t)*(13+j*7%18)
		var rock=q+d*12*t-Vector2(0,jump)
		if j%2==0:
			g.diamond(rock.round(),4,Color(DARK,alpha),true)
			g.diamond((rock-Vector2(1,1)).round(),2.5,Color("ffc856",alpha),true)
		else:
			shard(g,rock,angle,12*alpha,1.6,Color(PALE,alpha))
		if flash>0:
			shard(g,q,angle,flash*(10+9*(j%3)),3,Color(SUN,flash))
	if flash>0:
		star(g,p,22*flash,Color(PALE,flash))
		shard(g,p,-PI/2,63*flash,3,Color(PALE,flash))

static func effect(g,f,k,staff_tip=null):
	var p=f.p
	var t=1.0-k
	var r=f.size
	var c=Color(f.color,minf(1,k*2))
	match f.kind:
		"sir_edge":
			match g.selected:
				D.BELLONE:
					smoke(g,p+Vector2.from_angle(f.angle)*r*0.69,28,t,c)
					g.VFX.cleave(g,f,k,Color("370623"),Color("e31652"),Color("ff8bad"),19)
				D.VULPISFOGLIA:
					g.VFX.cleave(g,f,k,Color("24133d"),Color("9052ff"),Color("decaff"),15)
				D.PENANCE:
					g.VFX.cleave(g,f,k,DARK,Color("ff9824"),SUN,22)
		"sir_star":star(g,p,r*sqrt(k),c)
		"sir_spark":
			for j in 7:
				var a=f.angle+j*2.4
				shard(g,p+Vector2.from_angle(a)*r*t,a,12*k,2,c)
			star(g,p,11*k,c)
		"sir_circle":
			var radius=r*(1.0-k*k)
			g.draw_arc(p,radius,0,TAU,80,c,3.0)
			g.draw_arc(p,radius*0.92,0,TAU,80,Color(PALE,k),1.7)
			for j in 18:
				var a=j*TAU/18
				shard(g,p+Vector2.from_angle(a)*radius,a,14*k,3,c)
		"sir_dagger":
			var point=p+Vector2(0,-50*maxf(0,1-t*4))
			g.draw_line(point,point+Vector2(-12,-100*k),c,3)
			shard(g,point-Vector2(4,42),1.46,44,7,DARK)
			shard(g,point-Vector2(4,42),1.46,44,3.5,c)
			g.draw_line(point+Vector2(-14,-43),point+Vector2(6,-45),c,3)
			star(g,point,17*k,PALE)
		"sir_cross":
			for j in [-1,1]:
				var v=Vector2.from_angle(j*0.84)
				g.draw_line(p-v*r,p+v*r,c,6*k)
				g.draw_line(p-v*r,p+v*r,Color(PALE,k),2*k)
			smoke(g,p,r,t,c)
		"sir_beam":
			var source=f.source if staff_tip==null else staff_tip
			g.draw_line(source,p,Color(c,k*0.37),r*2.5)
			g.draw_line(source,p,c,r)
			g.draw_line(source,p,Color(PALE,k),1.5)
			if staff_tip!=null:star(g,source,4.0+3.0*k,c)
		"sir_return":
			var goal=g.sui.shoulder(g)
			var q=p.lerp(goal,t)
			Familiars.spirit(g,q,1 if goal.x>=p.x else -1,2,58,k)
