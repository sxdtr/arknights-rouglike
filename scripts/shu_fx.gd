extends "res://scripts/sui_strokes.gd"

const LEAF=Color("8fe659")
const MOSS=Color("4d861a")
const RICE=Color("eeff77")
const AMBER=Color("ffbf3e")
const JADE=Color("7ef8b0")

static func leaf(g,p,theta,size,c):
	if size<0.7:return
	var v=Vector2.from_angle(theta)*size
	var wing=v.orthogonal()
	g.draw_colored_polygon(PackedVector2Array([p,p+v*0.29+wing*0.32,p+v*0.73+wing*0.28,p+v,p+v*0.45-wing*0.14]),c)
	g.draw_line(p,p+v*0.87,Color(LIGHT,0.73*c.a),0.85,true)

# Clip the enlarged beds to the floor without moving the seed off the player.
static func soil(g,p,r,rim,a,ripe):
	var fill=Color("529873",a*(0.075 if ripe else 0.069))
	var edge=Color(rim,a*0.82)
	var bounds=g.FIELD
	if bounds.encloses(Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r)):
		g.draw_circle(p,r,fill)
		g.draw_arc(p,r-1,0,TAU,96,Color("42894d",a*0.21),4)
		g.draw_arc(p,r,0,TAU,96,edge,1.4)
		return
	# Only trace the original circular edge. The wall is not a return line.
	var outline=PackedVector2Array()
	for j in 128:outline.append(p+Vector2.from_angle(j*TAU/128)*r)
	var corners=PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),
		bounds.end,Vector2(bounds.position.x,bounds.end.y)])
	for part in Geometry2D.intersect_polygons(outline,corners):
		g.draw_colored_polygon(part,fill)
	outline.append(outline[0])
	for line in Geometry2D.intersect_polyline_with_polygon(outline,corners):
		g.draw_polyline(line,Color("42894d",a*0.21),4)
		g.draw_polyline(line,edge,1.4)

static func field(g):
	var t=clock(g)
	var inset=g.FIELD.grow(-9)
	for bed in g.sui.fields:
		var r=g.sui.field_radius(bed)
		var ripe=r==g.sui.HARVEST_RADIUS
		var p=bed.p
		var fade=smoothstep(0,0.48,bed.life)
		var a=fade*lerpf(0.66,1.0,smoothstep(0,0.26,g.sui.SEED_LIFE-bed.life))
		var rim=Color("9be990") if ripe else Color("70ce8a")
		soil(g,p,r,rim,a,ripe)
		var count=14 if ripe else 6
		for j in count:
			var theta=TAU*j/count+t*0.13
			var root=(p+Vector2.from_angle(theta)*(r-5)).round()
			if not inset.has_point(root):continue
			var span=16.0/r
			if inset.has_point(p+Vector2.from_angle(theta+span)*r):
				g.draw_arc(p,r-3,theta,theta+span,7,Color(rim,0.49*a),1)
			leaf(g,root,theta+1.67,6,Color(rim,a*0.8))
		for j in (32 if ripe else 14):
			var u=fposmod(j*0.618+t*0.32,1.0)
			var pos=p+Vector2.from_angle(2.4*j)*(r*(0.24+0.59*fposmod(j*0.41,1.0)))
			if not inset.has_point(pos):continue
			var seed=(pos+Vector2(sin(5*u+j)*2,4-u*9)).round()
			var alpha=a*(0.14+0.65*sin(PI*u))
			g.rect(seed.x,seed.y,2,2,Color(RICE if ripe and j%3==1 else rim,alpha))
			if j%3==0:
				leaf(g,pos.round(),-1.0,6,Color(LEAF,0.73*a))
				leaf(g,pos.round(),-2.4,4,Color(rim,0.55*a))

static func operator(g):
	var p=g.player+Vector2.DOWN*12
	var t=clock(g)
	if g.sui.field_at(g.player)!=null:g.glow(p,39,LEAF,0.36)
	if g.buffs[1]>0:
		for j in 3:
			var a=t*2.4+j*TAU/3
			ribbon(g,p,42,a,1.9,6,Color("c3c8ff",0.89),0.39)
			ribbon(g,p,39,a+0.37,1.68,2,Color(LIGHT,0.9),0.39)
		g.glow(p,57,Color("9598ff"),0.38)
	if g.buffs[2]>0:
		for i in 6:
			var phi=t*1.36+i*TAU/6
			var q=p+Vector2(36,16)*Vector2.from_angle(phi)+Vector2.UP*(i%3)*14
			leaf(g,q,phi+1.3,7,Color(RICE if i%2 else LEAF,0.9))

static func heal(g,f,k):
	var age=1.0-k
	var a=smoothstep(0,0.16,age)*smoothstep(0.0,0.72,k)
	var p=f.p+Vector2.DOWN*10
	g.glow(p,65,AMBER,0.55*a)
	g.glow(p+Vector2.UP*24,59,LEAF,0.52*a)
	oval(g,p,36+10*age,0.43,0.0,Color(RICE,a),3)
	shaft(g,p,Vector2.UP*123,32,Color(LEAF,0.25*a))
	for i in 7:
		var q=p+Vector2(cos(i*2.7)*26,sin(i*2.7)*9)
		var h=55+32*sin(i*3.75)+40*age
		shaft(g,q,Vector2.UP*h,3+2*sin(i*1.3),Color(RICE if i%2 else JADE,0.48*a))
		var tip=q+Vector2(sin(i*2.42+age*6)*10,-(15+68*age+sin(i*4.1)*12))
		star(g,tip,3.5,5.0,0.0,Color(LIGHT,a))
		leaf(g,tip+Vector2(5,6),-age*4+i,8,Color(LEAF,a))
	for i in 3:
		var theta=age*4.2+TAU*i/3
		ribbon(g,p-Vector2(0,age*22),36+age*5,theta,1.79,5,Color(RICE,a),0.46)

static func return_light(g,f,k):
	var age=1.0-k
	var v=f.p-f.source
	for i in 7:
		var u=clampf(age*1.58-i*0.083,0,1)
		var q=f.source+u*v+Vector2.UP*(sin(u*PI)*22)
		var light=sin(PI*u)
		g.glow(q,23,LEAF,0.66*light)
		g.draw_circle(q,4.6,Color(RICE,light))
		leaf(g,q,v.angle()+1.9,7,Color(LIGHT,light))

static func sow(g,f,k):
	var age=1.0-k
	var p=f.p
	g.glow(p,f.size,LEAF,0.41*k)
	for i in 12:
		var phi=i*TAU/12+age*0.31
		var q=p+Vector2.from_angle(phi)*f.size*(0.16+0.8*smoothstep(0,1,age))
		if not g.FIELD.grow(-10).has_point(q):continue
		g.glow(q,13,JADE,0.58*k)
		leaf(g,q,phi+0.6,4+7*k,Color(RICE if i%2 else LEAF,k))
