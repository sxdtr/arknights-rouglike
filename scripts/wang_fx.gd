extends "res://scripts/sui_strokes.gd"

const Brush=preload("res://scripts/wang_ink.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const INK=Color("060910")
const LAKE=Color("19202b")
const DUST=Color("b99559")
const LINE=Color("ffe279")
const IVORY=Color("f7f2d8")
const UP=Vector2.UP

static func chip_b(b,p,w,h,color):
	var q=p.round()
	b.rect(q.x,q.y,w,h,color)

static func chip(g,p,w,h,color):
	var q=p.round()
	g.rect(q.x,q.y,w,h,color)

static func oval_b(b,p,r,ratio,angle,c,w=1.0,segs=20):
	if r<1 or c.a<=0.002:return
	var ca=cos(angle)
	var sa=sin(angle)
	var pts=PackedVector2Array()
	pts.resize(segs+1)
	for i in segs+1:
		var a=TAU*i/segs
		var lx=cos(a)*r
		var ly=sin(a)*r*ratio
		pts[i]=p+Vector2(lx*ca-ly*sa,lx*sa+ly*ca)
	b.polyline(pts,w,c)

static func piece_b(b,p,r,black,a=1.0):
	var q=p.round()
	b.circle(q+Vector2(0,1),r+0.7,Color(INK,a),12)
	b.circle(q,r,Color(LAKE if black else DUST,a),12)
	b.circle(q+UP,r-0.7,Color(INK if black else IVORY,a),12)
	b.arc_ring(q,r-0.6,0.5,2.3,1.0,Color(GOLD,0.73*a),8)
	b.arc_ring(q,r*0.69,3.62,1.08,1.1,Color(IVORY if black else Color.WHITE,0.55*a),5)
	chip_b(b,q+Vector2(-0.43,-0.64)*r,2,1,Color(LIGHT,a))

static func piece(g,p,r,black,a=1.0):
	var b=Batch.new()
	piece_b(b,p,r,black,a)
	b.flush_polys(g)

static func star_b(b,p,length,width,angle,color):
	if minf(length,width)<0.2 or color.a<=0.002:return
	var a=Vector2.from_angle(angle)*length
	var side=a.orthogonal()*(width/length)
	var c=a*0.19
	var d=side*0.19
	b.quad(p+a,p+d,p-a,p-d,color)
	b.quad(p+side,p+c,p-side,p-c,color)

static func impact_b(b,p,r,age,burst):
	var k=1.0-age
	var a=smoothstep(0,0.47,k)
	b.glow(p,r*1.5,GOLD,0.72*a)
	b.glow(p,r,LIGHT,0.58*k)
	oval_b(b,p,r*(0.3+0.7*age),0.60,-0.34,Color(INK,0.83*a),2.7*k,22)
	var theta=-0.54
	star_b(b,p,r*1.02*k,r*0.89*k,theta,Color(GOLD,0.92*a))
	star_b(b,p,r*0.87*k,r*0.78*k,theta,Color(INK,a))
	star_b(b,p,r*0.32*k,r*0.21*k,theta,Color(LIGHT,a))
	for j in (12 if burst else 7):
		var v=Vector2.from_angle(j*2.4)
		var q=p+v*r*(0.33+age*0.88+0.2*sin(9*j))
		Brush.fleck_b(b,q,v*8*k,1.45,Color(LIGHT if j%2 else INK,a))
		chip_b(b,q+v*4,2,2,Color(LINE,a))

static func gate(g,f,k):
	var a=1.0-k
	var r=9+6*smoothstep(0,0.45,a)
	var angle=f.angle+PI*0.5
	var b=Batch.new()
	b.glow(f.p,r*1.8,GOLD,0.70*k)
	oval_b(b,f.p,r,0.36,angle,Color(INK,k),5.5,20)
	oval_b(b,f.p,r,0.36,angle,Color(LIGHT,k),1.6,20)
	oval_b(b,f.p,r+3,0.41,angle,Color(GOLD,k*0.74),1.0,20)
	for i in 9:
		var d=Vector2.from_angle(i*2.4)
		Brush.fleck_b(b,f.p+d*r*(1.0+a),d*6,1.4,Color(LIGHT if i%2 else INK,k))
	b.flush(g)

static func projectile(g,b_shot):
	var d=b_shot.v.normalized()
	var n=d.orthogonal()
	var p=b_shot.p
	var length=minf(76,b_shot.p.distance_to(g.player))
	var b=Batch.new()
	if length>2:
		Brush.shaft_b(b,p,-d*length,5.2,Color(INK,0.96))
		Brush.shaft_b(b,p+n*1.8,-d*length,1.5,Color(DUST,0.86))
		for j in 13:
			var u=fposmod(j*0.619+clock(g)*4.0,1.0)
			var q=p-d*length*u+n*sin(j*4.1)*(3+u*6)
			Brush.fleck_b(b,q,d*(4+5*cos(j)),1.3,Color(GOLD if j%4==0 else INK,1-0.7*u))
	b.glow(p,17,GOLD,0.42)
	piece_b(b,p,b_shot.r,true)
	oval_b(b,p,b_shot.r+1,0.83,d.angle(),Color(LINE,0.83),1.0,16)
	b.flush(g)

static func impact(g,p,r,age,burst):
	var b=Batch.new()
	impact_b(b,p,r,age,burst)
	b.flush(g)

static func fall(g,p,field,age):
	# A heavy falling bead stretches into a broken column of ink.
	var u=clampf(age/0.12,0.0,1.0)
	var y=lerpf(field.position.y-40,p.y,u*u)
	var q=Vector2(p.x,y).round()
	var a=1.0-smoothstep(0.12,0.19,age)
	var tail=Vector2.UP*(y-field.position.y+65)
	var b=Batch.new()
	Brush.shaft_b(b,q,tail,23,Color(INK,a))
	for j in 8:
		var x=sin(2.4*j)*(21+4*cos(j))
		var start=q+Vector2(x,-12-8*j)
		Brush.shaft_b(b,start,tail*(0.35+0.05*j),1+j%3,Color(IVORY if j%3==1 else INK,a*0.83))
	Brush.shaft_b(b,q+Vector2(7,0),tail*0.8,2,Color(DUST,0.71*a))
	b.circle(q,21,Color(INK,a),18)
	b.arc_ring(q,19,0.4,2.2,2,Color(LINE,a*0.86),10)
	Brush.ribbon_b(b,q,18,3.3,2.15,5,Color(IVORY,a))
	for i in 13:
		var v=Vector2(sin(i*7.3)*23,-i*6.8-6)
		var point=q+v
		chip_b(b,point,3+i%3,6+i%5,Color(INK,a))
		if i%3==1:chip_b(b,point+Vector2(3,2),1,4,Color(GOLD,a))
	oval_b(b,p,24+u*16,0.43,0,Color(INK,0.88*a),4,20)
	b.flush_polys(g)

static func flood(g,p,field,age):
	var u=smoothstep(0.12,0.37,age)
	var a=1.0-smoothstep(0.35,0.46,age)
	var far=(field.size*0.5+(field.get_center()-p).abs()).length()
	var r=17+far*1.12*pow(u,1.42)
	var x0=field.position.x
	var x1=field.end.x
	var b=Batch.new()
	for y in range(int(field.position.y),int(field.end.y),4):
		var d=(y-p.y)/r
		if absf(d)>=1.0:continue
		var w=r*sqrt(1.0-d*d)
		var v=minf(31,w*0.19)
		var left=p.x-w+v*(0.56*sin(y*0.054+u)+0.25*sin(y*0.143)+0.14*sin(y*0.427))
		var right=p.x+w+v*(0.48*sin(y*0.072-u)+0.34*sin(y*0.152)+0.16*sin(y*0.511))
		var low=maxf(x0,roundf(left))
		var high=minf(x1,roundf(right))
		if high>low:b.rect(low,y,high-low,4,Color(INK,0.93*a))
		for edge in [left,right]:
			if edge<x0+2 or edge>x1-2:continue
			var dir=1 if edge==left else -1
			var vein=8+5*sin(y*0.07+u*4)
			var span=minf(w,13+vein)
			var x=clampf(edge+dir*vein,x0,x1)
			var start=clampf(x-span if dir<0 else x,x0,x1)
			b.rect(start,y,minf(span,x1-start),4,Color(LAKE,0.72*a))
			if y%16!=0:chip_b(b,Vector2(x-1,y),2,4,Color(DUST,0.69*a))
			chip_b(b,Vector2(edge-2,y),4,4,Color(LAKE,0.9*a))
			if y%12==0:chip_b(b,Vector2(edge,y),2,3,Color(DUST,0.64*a))
	for j in 56:
		var v=Vector2.from_angle(j*2.4)
		var q=p+v*(r+10+48*absf(cos(j*8)))
		if field.grow(-32).has_point(q):
			Brush.fleck_b(b,q-v*19,v*(27+j%9),5+j%8,Color(INK,a))
			Brush.fleck_b(b,q-v*21,v*24,1+j%4,Color(IVORY if j%5==0 else LAKE,0.77*a))
			Brush.bead_b(b,g,q,4+j%6,Color(INK,a))
			Brush.bead_b(b,g,q+v*16,2+j%3,Color(INK,a))
			Brush.bead_b(b,g,q+v*31,1+j%3,Color(DUST,a))
	b.flush_polys(g)
	Brush.opening(g,p,age)

static func grid(g,field,strength):
	var pitch=g.sui.SPACING
	var bounds=(field.size*0.5/pitch-Vector2.ONE*0.5).floor()
	var a=0.46*strength
	var b=Batch.new()
	for axis in [0,1]:
		var count=int(bounds[axis])
		var extent=Vector2(0,field.size.y) if axis==0 else Vector2(field.size.x,0)
		for i in range(-count-1,count+1):
			var p=field.position
			p[axis]=g.CENTER[axis]+(i+0.5)*pitch
			b.line(p,p+extent,5.0,Color("de9d2c",0.19*a))
			b.line(p,p+extent,1.15,Color(LINE,a))
			if (i+count)%4!=0:continue
			for j in range(-int(bounds[1-axis]),int(bounds[1-axis])+1,3):
				var node=p
				node[1-axis]=g.CENTER[1-axis]+(j+0.5)*pitch
				b.glow(node,9,LINE,0.44*strength)
				chip_b(b,node-Vector2.ONE,2,2,Color(LIGHT,0.81*strength))
	b.flush(g)

static func board(g):
	var role=g.sui
	if role.ammo>0 or role.fade_left>0:
		var time=role.board_age
		var field=g.FIELD
		var fade=1.0 if role.ammo>0 else smoothstep(0,role.FADE,role.fade_left)
		if g.smooth_camera and time<0.46:
			if time<0.19:fall(g,role.origin,field,time)
			if time>=0.12:flood(g,role.origin,field,time)
		var shade=smoothstep(0.29 if g.smooth_camera else 0.0,0.44,time)
		g.draw_rect(field,Color("040712",0.52*fade*shade))
		var strength=smoothstep(0.37 if g.smooth_camera else 0.1,role.OPENING,time)*fade
		if strength>0.01:grid(g,field,strength)
	for f in g.fx:
		if f.kind=="go_hit" and f.has("index"):Brush.burst(g,f)
	if role.stones.is_empty():return
	var b=Batch.new()
	var last=null
	for s in role.stones:
		if last!=null and last.group==s.group and last.index+1==s.index:
			var a=smoothstep(0,0.34,s.life)*(1.0-smoothstep(0,0.23,s.delay))
			b.line(last.p,s.p,3.0,Color(INK,0.46*a))
			b.line(last.p,s.p,1.0,Color(LINE,0.74*a))
		last=s
	for s in role.stones:
		var p=s.p
		var a=smoothstep(0,0.32,s.life)
		var u=clampf(s.delay/role.SEAL_TIME,0.0,1.0)
		var q=(p+UP*(56*u*u)).round()
		if u>=1.0:continue
		var landed=smoothstep(0,0.46,1.0-u)
		b.glow(p,16,GOLD,a*0.38)
		oval_b(b,p,9+u*4,0.42,0,Color(LINE,0.6*a),1.0,16)
		star_b(b,p,14,10,0.0,Color(LINE,a*(0.34+u*0.38)))
		if u>0.05:
			Brush.shaft_b(b,q,UP*(14+30*u),5,Color(INK,0.86*landed))
			Brush.shaft_b(b,q+Vector2(-2,0),UP*24,1,Color(IVORY,landed))
		piece_b(b,q,7.0,true,a*landed)
	b.flush(g)

static func hit(g,f,k):
	var age=1.0-k
	var p=f.p
	var a=smoothstep(0.0,0.55,k)
	var b=Batch.new()
	if f.style==1:
		var axis=Vector2.from_angle(f.angle)
		var side=axis.orthogonal()
		var spread=f.size*(0.64+0.36*smoothstep(0,0.30,age))
		var low=p-axis*spread
		var high=p+axis*spread
		b.line(low,high,31.0,Color(INK,0.71*a))
		b.line(low,high,10.0,Color(DUST,0.24*a))
		for signum in [-1,1]:
			var edge=side*16*signum
			b.line(low+edge,high+edge,1.3,Color(GOLD,a*0.79))
			for j in 17:
				var u=fposmod(j*0.618+age*0.26+signum*0.33,1)
				var q=low.lerp(high,u)
				var point=q+edge*(0.63+0.32*sin(j*4.27))
				var v=axis*minf(spread*minf(u,1.0-u)*2,12+9*cos(j*2.1))
				var ink=Color(INK if j%3 else DUST,0.77*a)
				Brush.fleck_b(b,point,v+side*signum*2,2+j%4,ink)
				chip_b(b,point-axis*5,3+j%3,3,ink)
				if j%2:
					Brush.fleck_b(b,q+edge,axis*6,1.3,Color(LIGHT,a))
					chip_b(b,q+edge*1.2,2,2,Color(LINE,a))
				else:
					Brush.fleck_b(b,q+edge*0.14,v,2+j%3,Color(IVORY,a*0.86))
					chip_b(b,point+side*2,2,2,Color(IVORY,a))
		b.line(low,high,3.0,Color(GOLD,0.68*a))
		b.line(low,high,1.3,Color(LIGHT,a))
	elif f.style==0:
		oval_b(b,p,19+7*age,0.52,0.24,Color(LINE,a*0.81),1.6,18)
		Brush.shaft_b(b,p,UP*42,5,Color(INK,0.92*a))
	if not f.has("hits") or f.hits.is_empty():impact_b(b,p,20,age,false)
	else:
		for target in f.hits:impact_b(b,target+UP*11,24 if f.style==2 else 33,age,f.style==1)
	b.flush(g)
