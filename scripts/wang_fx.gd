extends "res://scripts/sui_strokes.gd"

const Brush=preload("res://scripts/wang_ink.gd")
const INK=Color("060910")
const LAKE=Color("19202b")
const DUST=Color("b99559")
const LINE=Color("ffe279")
const IVORY=Color("f7f2d8")
const UP=Vector2.UP

static func chip(g,p,w,h,color):
	var q=p.round()
	g.rect(q.x,q.y,w,h,color)

# A small bevel and a reflected window, with the rim concentrated on the
# lower edge. Keep the caller's transform for stones held in the palm.
static func piece(g,p,r,black,a=1.0):
	var q=p.round()
	g.draw_circle(q+Vector2(0,1),r+0.7,Color(INK,a))
	g.draw_circle(q,r,Color(LAKE if black else DUST,a))
	g.draw_circle(q+UP,r-0.7,Color(INK if black else IVORY,a))
	g.draw_arc(q,r-0.6,0.5,2.8,8,Color(GOLD,0.73*a),1.0)
	g.draw_arc(q,r*0.69,3.62,4.7,5,Color(IVORY if black else Color.WHITE,0.55*a),1.1)
	chip(g,q+Vector2(-0.43,-0.64)*r,2,1,Color(LIGHT,a))

static func gate(g,f,k):
	var a=1.0-k
	var r=9+6*smoothstep(0,0.45,a)
	var angle=f.angle+PI*0.5
	g.glow(f.p,r*1.8,GOLD,0.70*k)
	oval(g,f.p,r,0.36,angle,Color(INK,k),5.5)
	oval(g,f.p,r,0.36,angle,Color(LIGHT,k),1.6)
	oval(g,f.p,r+3,0.41,angle,Color(GOLD,k*0.74))
	for i in 9:
		var d=Vector2.from_angle(i*2.4)
		fleck(g,f.p+d*r*(1.0+a),d*6,1.4,Color(LIGHT if i%2 else INK,k))

static func projectile(g,b):
	var d=b.v.normalized()
	var n=d.orthogonal()
	var p=b.p
	var length=minf(76,b.p.distance_to(g.player))
	if length>2:
		shaft(g,p,-d*length,5.2,Color(INK,0.96))
		shaft(g,p+n*1.8,-d*length,1.5,Color(DUST,0.86))
		for j in 13:
			var u=fposmod(j*0.619+clock(g)*4.0,1.0)
			var q=p-d*length*u+n*sin(j*4.1)*(3+u*6)
			fleck(g,q,d*(4+5*cos(j)),1.3,Color(GOLD if j%4==0 else INK,1-0.7*u))
	g.glow(p,17,GOLD,0.42)
	piece(g,p,b.r,true)
	oval(g,p,b.r+1,0.83,d.angle(),Color(LINE,0.83))

static func impact(g,p,r,age,burst):
	var k=1.0-age
	var a=smoothstep(0,0.47,k)
	g.glow(p,r*1.5,GOLD,0.72*a)
	g.glow(p,r,LIGHT,0.58*k)
	oval(g,p,r*(0.3+0.7*age),0.60,-0.34,Color(INK,0.83*a),2.7*k)
	var theta=-0.54
	star(g,p,r*1.02*k,r*0.89*k,theta,Color(GOLD,0.92*a))
	star(g,p,r*0.87*k,r*0.78*k,theta,Color(INK,a))
	star(g,p,r*0.32*k,r*0.21*k,theta,Color(LIGHT,a))
	for j in (12 if burst else 7):
		var v=Vector2.from_angle(j*2.4)
		var q=p+v*r*(0.33+age*0.88+0.2*sin(9*j))
		fleck(g,q,v*8*k,1.45,Color(LIGHT if j%2 else INK,a))
		chip(g,q+v*4,2,2,Color(LINE,a))

static func fall(g,p,field,age):
	# A heavy falling bead stretches into a broken column of ink.
	var u=clampf(age/0.12,0.0,1.0)
	var y=lerpf(field.position.y-40,p.y,u*u)
	var q=Vector2(p.x,y).round()
	var a=1.0-smoothstep(0.12,0.19,age)
	var tail=Vector2.UP*(y-field.position.y+65)
	shaft(g,q,tail,23,Color(INK,a))
	for j in 8:
		var x=sin(2.4*j)*(21+4*cos(j))
		var start=q+Vector2(x,-12-8*j)
		shaft(g,start,tail*(0.35+0.05*j),1+j%3,Color(IVORY if j%3==1 else INK,a*0.83))
	shaft(g,q+Vector2(7,0),tail*0.8,2,Color(DUST,0.71*a))
	g.draw_circle(q,21,Color(INK,a))
	g.draw_arc(q,19,0.4,2.6,12,Color(LINE,a*0.86),2)
	ribbon(g,q,18,3.3,2.15,5,Color(IVORY,a))
	for i in 13:
		var v=Vector2(sin(i*7.3)*23,-i*6.8-6)
		var point=q+v
		chip(g,point,3+i%3,6+i%5,Color(INK,a))
		if i%3==1:chip(g,point+Vector2(3,2),1,4,Color(GOLD,a))
	oval(g,p,24+u*16,0.43,0,Color(INK,0.88*a),4)

static func flood(g,p,field,age):
	# Horizontal pixel runs clip a torn edge to the arena without masking
	# enemy sprites, hazard telegraphs or either HUD bar.
	var u=smoothstep(0.12,0.37,age)
	var a=1.0-smoothstep(0.35,0.46,age)
	var far=(field.size*0.5+(field.get_center()-p).abs()).length()
	var r=17+far*1.12*pow(u,1.42)
	var x0=field.position.x
	var x1=field.end.x
	for y in range(int(field.position.y),int(field.end.y),4):
		var d=(y-p.y)/r
		if absf(d)>=1.0:continue
		var w=r*sqrt(1.0-d*d)
		var v=minf(31,w*0.19)
		# Long lobes break up the wave. Smaller dry-brush notches travel
		# with them instead of flickering on independent scan lines.
		var left=p.x-w+v*(0.56*sin(y*0.054+u)+0.25*sin(y*0.143)+0.14*sin(y*0.427))
		var right=p.x+w+v*(0.48*sin(y*0.072-u)+0.34*sin(y*0.152)+0.16*sin(y*0.511))
		var low=maxf(x0,roundf(left))
		var high=minf(x1,roundf(right))
		if high>low:g.rect(low,y,high-low,4,Color(INK,0.93*a))
		for edge in [left,right]:
			if edge<x0+2 or edge>x1-2:continue
			var dir=1 if edge==left else -1
			var vein=8+5*sin(y*0.07+u*4)
			var span=minf(w,13+vein)
			var x=clampf(edge+dir*vein,x0,x1)
			var start=clampf(x-span if dir<0 else x,x0,x1)
			g.rect(start,y,minf(span,x1-start),4,Color(LAKE,0.72*a))
			if y%16!=0:chip(g,Vector2(x-1,y),2,4,Color(DUST,0.69*a))
			chip(g,Vector2(edge-2,y),4,4,Color(LAKE,0.9*a))
			if y%12==0:chip(g,Vector2(edge,y),2,3,Color(DUST,0.64*a))
	for j in 56:
		var v=Vector2.from_angle(j*2.4)
		var q=p+v*(r+10+48*absf(cos(j*8)))
		if field.grow(-32).has_point(q):
			fleck(g,q-v*19,v*(27+j%9),5+j%8,Color(INK,a))
			fleck(g,q-v*21,v*24,1+j%4,Color(IVORY if j%5==0 else LAKE,0.77*a))
			Brush.bead(g,q,4+j%6,Color(INK,a))
			Brush.bead(g,q+v*16,2+j%3,Color(INK,a))
			Brush.bead(g,q+v*31,1+j%3,Color(DUST,a))
	Brush.opening(g,p,age)

static func grid(g,field,strength):
	var pitch=g.sui.SPACING
	var bounds=(field.size*0.5/pitch-Vector2.ONE*0.5).floor()
	var a=0.46*strength
	for axis in [0,1]:
		var count=int(bounds[axis])
		var extent=Vector2(0,field.size.y) if axis==0 else Vector2(field.size.x,0)
		for i in range(-count-1,count+1):
			var p=field.position
			p[axis]=g.CENTER[axis]+(i+0.5)*pitch
			g.draw_line(p,p+extent,Color("de9d2c",0.19*a),5)
			g.draw_line(p,p+extent,Color(LINE,a),1.15)
			if (i+count)%4!=0:continue
			for j in range(-int(bounds[1-axis]),int(bounds[1-axis])+1,3):
				var node=p
				node[1-axis]=g.CENTER[1-axis]+(j+0.5)*pitch
				g.glow(node,9,LINE,0.44*strength)
				chip(g,node-Vector2.ONE,2,2,Color(LIGHT,0.81*strength))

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
	var last=null
	for s in role.stones:
		if last!=null and last.group==s.group and last.index+1==s.index:
			var a=smoothstep(0,0.34,s.life)*(1.0-smoothstep(0,0.23,s.delay))
			g.draw_line(last.p,s.p,Color(INK,0.46*a),3)
			g.draw_line(last.p,s.p,Color(LINE,0.74*a),1.0)
		last=s
	for s in role.stones:
		var p=s.p
		var a=smoothstep(0,0.32,s.life)
		var u=clampf(s.delay/role.SEAL_TIME,0.0,1.0)
		var q=(p+UP*(56*u*u)).round()
		if u>=1.0:continue
		var landed=smoothstep(0,0.46,1.0-u)
		g.glow(p,16,GOLD,a*0.38)
		oval(g,p,9+u*4,0.42,0,Color(LINE,0.6*a))
		star(g,p,14,10,0.0,Color(LINE,a*(0.34+u*0.38)))
		if u>0.05:
			shaft(g,q,UP*(14+30*u),5,Color(INK,0.86*landed))
			shaft(g,q+Vector2(-2,0),UP*24,1,Color(IVORY,landed))
		piece(g,q,7.0,true,a*landed)

static func hit(g,f,k):
	var age=1.0-k
	var p=f.p
	var a=smoothstep(0.0,0.55,k)
	if f.style==1:
		var axis=Vector2.from_angle(f.angle)
		var side=axis.orthogonal()
		var spread=f.size*(0.64+0.36*smoothstep(0,0.30,age))
		var low=p-axis*spread
		var high=p+axis*spread
		g.draw_line(low,high,Color(INK,0.71*a),31)
		g.draw_line(low,high,Color(DUST,0.24*a),10)
		# A rough strip of dark ink with an ivory core. Keep both gold
		# edges at the same half-width as the strip in Wang.trigger.
		for signum in [-1,1]:
			var edge=side*16*signum
			g.draw_line(low+edge,high+edge,Color(GOLD,a*0.79),1.3)
			for j in 17:
				var u=fposmod(j*0.618+age*0.26+signum*0.33,1)
				var q=low.lerp(high,u)
				var point=q+edge*(0.63+0.32*sin(j*4.27))
				var v=axis*minf(spread*minf(u,1.0-u)*2,12+9*cos(j*2.1))
				var ink=Color(INK if j%3 else DUST,0.77*a)
				fleck(g,point,v+side*signum*2,2+j%4,ink)
				chip(g,point-axis*5,3+j%3,3,ink)
				if j%2:
					fleck(g,q+edge,axis*6,1.3,Color(LIGHT,a))
					chip(g,q+edge*1.2,2,2,Color(LINE,a))
				else:
					fleck(g,q+edge*0.14,v,2+j%3,Color(IVORY,a*0.86))
					chip(g,point+side*2,2,2,Color(IVORY,a))
		g.draw_line(low,high,Color(GOLD,0.68*a),3)
		g.draw_line(low,high,Color(LIGHT,a),1.3)
	elif f.style==0:
		oval(g,p,19+7*age,0.52,0.24,Color(LINE,a*0.81),1.6)
		shaft(g,p,UP*42,5,Color(INK,0.92*a))
	if not f.has("hits") or f.hits.is_empty():impact(g,p,20,age,false)
	else:
		for target in f.hits:impact(g,target+UP*11,24 if f.style==2 else 33,age,f.style==1)
