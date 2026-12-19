extends "res://scripts/sui_strokes.gd"

const Batch=preload("res://scripts/fx_batch.gd")
const LEAF=Color("8fe659")
const MOSS=Color("4d861a")
const RICE=Color("eeff77")
const AMBER=Color("ffbf3e")
const JADE=Color("7ef8b0")

static func leaf_b(b,p,theta,size,c):
	if size<0.7 or c.a<=0.002:return
	var v=Vector2.from_angle(theta)*size
	var wing=v.orthogonal()
	b.poly(PackedVector2Array([p,p+v*0.29+wing*0.32,p+v*0.73+wing*0.28,p+v,p+v*0.45-wing*0.14]),c)
	b.line(p,p+v*0.87,0.85,Color(LIGHT,0.73*c.a))

static func leaf(g,p,theta,size,c):
	if size<0.7:return
	var v=Vector2.from_angle(theta)*size
	var wing=v.orthogonal()
	g.draw_colored_polygon(PackedVector2Array([p,p+v*0.29+wing*0.32,p+v*0.73+wing*0.28,p+v,p+v*0.45-wing*0.14]),c)
	g.draw_line(p,p+v*0.87,Color(LIGHT,0.73*c.a),0.85,true)

# Clip the enlarged beds to the floor without moving the seed off the player.
static func soil_b(b,g,p,r,rim,a,ripe):
	var fill=Color("529873",a*(0.075 if ripe else 0.069))
	var edge=Color(rim,a*0.82)
	var bounds=g.FIELD
	if bounds.encloses(Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r)):
		b.circle(p,r,fill,48)
		b.arc_ring(p,r-1,0,TAU,4,Color("42894d",a*0.21),56)
		b.arc_ring(p,r,0,TAU,1.4,edge,56)
		return
	# Only trace the original circular edge. The wall is not a return line.
	var outline=PackedVector2Array()
	outline.resize(72)
	for j in 72:outline[j]=p+Vector2.from_angle(j*TAU/72)*r
	var corners=PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),
		bounds.end,Vector2(bounds.position.x,bounds.end.y)])
	for part in Geometry2D.intersect_polygons(outline,corners):
		b.poly(part,fill)
	outline.append(outline[0])
	for line in Geometry2D.intersect_polyline_with_polygon(outline,corners):
		b.polyline(line,4,Color("42894d",a*0.21))
		b.polyline(line,1.4,edge)

static func field(g):
	if g.sui.fields.is_empty():return
	var t=clock(g)
	var inset=g.FIELD.grow(-9)
	var b=Batch.new()
	for bed in g.sui.fields:
		var r=g.sui.field_radius(bed)
		var ripe=r==g.sui.HARVEST_RADIUS
		var p=bed.p
		var fade=smoothstep(0,0.48,bed.life)
		var a=fade*lerpf(0.66,1.0,smoothstep(0,0.26,g.sui.SEED_LIFE-bed.life))
		var rim=Color("9be990") if ripe else Color("70ce8a")
		soil_b(b,g,p,r,rim,a,ripe)
		var count=14 if ripe else 6
		for j in count:
			var theta=TAU*j/count+t*0.13
			var root=(p+Vector2.from_angle(theta)*(r-5)).round()
			if not inset.has_point(root):continue
			var span=16.0/r
			if inset.has_point(p+Vector2.from_angle(theta+span)*r):
				b.arc_ring(p,r-3,theta,span,1,Color(rim,0.49*a),5)
			leaf_b(b,root,theta+1.67,6,Color(rim,a*0.8))
		for j in (32 if ripe else 14):
			var u=fposmod(j*0.618+t*0.32,1.0)
			var pos=p+Vector2.from_angle(2.4*j)*(r*(0.24+0.59*fposmod(j*0.41,1.0)))
			if not inset.has_point(pos):continue
			var seed=(pos+Vector2(sin(5*u+j)*2,4-u*9)).round()
			var alpha=a*(0.14+0.65*sin(PI*u))
			b.rect(seed.x,seed.y,2,2,Color(RICE if ripe and j%3==1 else rim,alpha))
			if j%3==0:
				leaf_b(b,pos.round(),-1.0,6,Color(LEAF,0.73*a))
				leaf_b(b,pos.round(),-2.4,4,Color(rim,0.55*a))
	b.flush_polys(g)

static func ribbon_b(b,p,r,start,span,width,c,ratio=1.0):
	if absf(span)<0.04 or r<1 or width<0.25 or c.a<=0.01:return
	var n=clampi(ceili(absf(span)*r/7.5),10,32)
	var base=b.strip_begin()
	for i in range(n+1):
		var u=float(i)/n
		var a=start+u*span
		var vx=cos(a)
		var vy=sin(a)*ratio
		var ink=width*pow(maxf(0.002,sin(PI*u)),0.72)*(0.62+0.68*u)
		b.strip_push(p+Vector2(vx*r,vy*r),p+Vector2(vx*maxf(0.3,r-ink),vy*maxf(0.3,r-ink)),c,c)
	b.strip_end(base,n)

static func operator(g):
	var p=g.player+Vector2.DOWN*12
	var t=clock(g)
	var b=Batch.new()
	if g.sui.field_at(g.player)!=null:b.glow(p,39,LEAF,0.36)
	if g.buffs[1]>0:
		for j in 3:
			var a=t*2.4+j*TAU/3
			ribbon_b(b,p,42,a,1.9,6,Color("c3c8ff",0.89),0.39)
			ribbon_b(b,p,39,a+0.37,1.68,2,Color(LIGHT,0.9),0.39)
		b.glow(p,57,Color("9598ff"),0.38)
	if g.buffs[2]>0:
		for i in 6:
			var phi=t*1.36+i*TAU/6
			var q=p+Vector2(36,16)*Vector2.from_angle(phi)+Vector2.UP*(i%3)*14
			leaf_b(b,q,phi+1.3,7,Color(RICE if i%2 else LEAF,0.9))
	b.flush(g)

static func heal(g,f,k):
	var age=1.0-k
	var a=smoothstep(0,0.16,age)*smoothstep(0.0,0.72,k)
	var p=f.p+Vector2.DOWN*10
	var b=Batch.new()
	b.glow(p,65,AMBER,0.55*a)
	b.glow(p+Vector2.UP*24,59,LEAF,0.52*a)
	b.arc_ring(p,36+10*age,0,TAU,3,Color(RICE,a),28,0.43)
	var sw=32.0
	var fade_c=Color(LEAF,0)
	var sc=Color(LEAF,0.25*a)
	b.poly_colors(PackedVector2Array([p-Vector2(sw,0),p+Vector2(sw,0),p+Vector2(sw*0.45,-123),p-Vector2(sw*0.45,-123)]),PackedColorArray([sc,sc,fade_c,fade_c]))
	for i in 7:
		var q=p+Vector2(cos(i*2.7)*26,sin(i*2.7)*9)
		var h=55+32*sin(i*3.75)+40*age
		var w=3+2*sin(i*1.3)
		var col=Color(RICE if i%2 else JADE,0.48*a)
		var fc=Color(col,0)
		b.poly_colors(PackedVector2Array([q-Vector2(w,0),q+Vector2(w,0),q+Vector2(w*0.45,-h),q-Vector2(w*0.45,-h)]),PackedColorArray([col,col,fc,fc]))
		var tip=q+Vector2(sin(i*2.42+age*6)*10,-(15+68*age+sin(i*4.1)*12))
		var sa=Vector2(3.5,0);var sb=Vector2(0,5.0)
		b.quad(tip+sa,tip+sb*0.19,tip-sa,tip-sb*0.19,Color(LIGHT,a))
		b.quad(tip+sb,tip+sa*0.19,tip-sb,tip-sa*0.19,Color(LIGHT,a))
		leaf_b(b,tip+Vector2(5,6),-age*4+i,8,Color(LEAF,a))
	for i in 3:
		var theta=age*4.2+TAU*i/3
		ribbon_b(b,p-Vector2(0,age*22),36+age*5,theta,1.79,5,Color(RICE,a),0.46)
	b.flush(g)

static func return_light(g,f,k):
	var age=1.0-k
	var v=f.p-f.source
	var b=Batch.new()
	for i in 7:
		var u=clampf(age*1.58-i*0.083,0,1)
		var q=f.source+u*v+Vector2.UP*(sin(u*PI)*22)
		var light=sin(PI*u)
		b.glow(q,23,LEAF,0.66*light)
		b.circle(q,4.6,Color(RICE,light),10)
		leaf_b(b,q,v.angle()+1.9,7,Color(LIGHT,light))
	b.flush(g)

static func sow(g,f,k):
	var age=1.0-k
	var p=f.p
	var b=Batch.new()
	b.glow(p,f.size,LEAF,0.41*k)
	for i in 12:
		var phi=i*TAU/12+age*0.31
		var q=p+Vector2.from_angle(phi)*f.size*(0.16+0.8*smoothstep(0,1,age))
		if not g.FIELD.grow(-10).has_point(q):continue
		b.glow(q,13,JADE,0.58*k)
		leaf_b(b,q,phi+0.6,4+7*k,Color(RICE if i%2 else LEAF,k))
	b.flush(g)
