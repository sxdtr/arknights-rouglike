extends RefCounted

# The blade and its fringe share the same triangles. This keeps a continuous
# white cutting edge on tight turns and avoids dark seams between line segments.
const Batch=preload("res://scripts/fx_batch.gd")
const MAPLE=preload("res://art/pixel/equipment/saga_maple.svg")
const FIRE=[Color("a3112500"),Color("ee2a0b66"),Color("ff6209bd"),Color("ffb016f2"),Color("fff570"),Color("ffffed"),Color("ff8e23c9"),Color("fe3c0800")]
const ICE=[Color("0734ad00"),Color("0574fd75"),Color("00ceffe6"),Color("55ebff"),Color("f1ffff"),Color.WHITE,Color("62faffef"),Color("0ea1ff00")]
const AURA=[Color("2015aa00"),Color("502acc45"),Color("802aeb70"),Color("ce54dda6"),Color("ff7cb5d6"),Color("ffc0ab"),Color("ff4a55bd"),Color("c22e9d00")]
const BLOOD=[Color("3d0a2600"),Color("af061e4c"),Color("dc1717a3"),Color("ff4021dd"),Color("ff8547"),Color("fff4ae"),Color("eb3026ac"),Color("fb321100")]
const PROFILE=[-1.25,-0.61,-0.31,-0.13,0.02,0.13,0.23,0.59]
const STEPS=26
const COLD=Color("32cfff")
const HOT=Color("ff5916")
const LIGHT=Color("ffeb91")
const PEARL=Color("d9ffff")
static var indices=PackedInt32Array()

static func topology():
	var count=PROFILE.size()
	var triangles=PackedInt32Array()
	for row in STEPS:
		for col in count-1:
			var a=row*count+col
			triangles.append_array(PackedInt32Array([a,a+1,a+count,a+count,a+1,a+count+1]))
	return triangles

# Reveal and retire the stroke by distance along the original curve. The tip
# travels ahead of the broad, luminous belly, leaving a fine filament behind.
static func brush(g,a:Vector2,b:Vector2,c:Vector2,d:Vector2,width:float,ink:Array,alpha:float,low=0.0,high=1.0,bias=0.48):
	if alpha<0.015 or high-low<0.009 or width<0.15:return
	if indices.is_empty():indices=topology()
	var pos=PackedVector2Array()
	var colors=PackedColorArray()
	pos.resize((STEPS+1)*PROFILE.size())
	colors.resize(pos.size())
	var index=0
	for i in STEPS+1:
		var u=float(i)/STEPS
		var q=lerpf(low,high,u)
		var center=a.bezier_interpolate(b,c,d,q)
		var normal=a.bezier_derivative(b,c,d,q).normalized().orthogonal()
		var taper=maxf(0.005,sin(u*PI))
		var shape=pow(taper,0.72)*(1.0+bias*(u*2-1.0))
		var strength=alpha*minf(1.0,taper*5.6)*(0.81+0.19*u)
		normal*=width*shape
		for j in PROFILE.size():
			var value:Color=ink[j]
			pos[index]=center+normal*PROFILE[j]
			colors[index]=Color(value,value.a*strength)
			index+=1
	RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(),indices,pos,colors)

static func silk(g,a:Vector2,b:Vector2,c:Vector2,d:Vector2,color:Color,width=1.0,low=0.0,high=1.0):
	if high-low<0.01 or color.a<0.03:return
	var points=PackedVector2Array()
	var colors=PackedColorArray()
	for i in 19:
		var u=i/18.0
		points.append(a.bezier_interpolate(b,c,d,lerpf(low,high,u)))
		colors.append(Color(color,color.a*clampf(minf(3.5*u,4.0-4.0*u),0.0,1.0)))
	g.draw_polyline_colors(points,colors,width,true)

static func glint(g,p,angle,r,alpha,color=LIGHT):
	if alpha<0.02 or r<1:return
	var v=Vector2.from_angle(angle)
	var n=v.orthogonal()
	g.glow(p,r*1.25,color,alpha*0.52)
	g.glow(p,r*0.53,Color.WHITE,alpha*0.9)
	for i in 2:
		var axis=v if i==0 else n
		var length=r*(1.18 if i==0 else 0.61)
		var side=axis.orthogonal()*maxf(0.73,r*0.085)
		var ink=Color(Color.WHITE,alpha)
		var dim=Color(color,alpha*0.20)
		g.draw_polygon(PackedVector2Array([p-axis*length,p-side,p+axis*length,p+side]),PackedColorArray([dim,ink,dim,ink]))

static func leaf(g,p,size,turn,phase,opacity,warmth=0.0):
	if opacity<0.025 or size<1.5:return
	# Foreshortening about the midrib lets the leaf turn edge-on in flight.
	var scale=Vector2(0.21+0.79*absf(cos(phase)),1.0)
	g.draw_set_transform(p,turn,scale)
	var tint=Color(1.0,1.0+warmth,1.0-warmth*0.4,opacity)
	g.draw_texture_rect(MAPLE,Rect2(-0.5*size,-0.54*size,size,size),false,tint)
	g.draw_set_transform(Vector2.ZERO)

static func spark(g,p,v,w,c):
	var n=v.normalized().orthogonal()*w
	g.draw_polygon(PackedVector2Array([p-v,p-n,p+v*0.27,p+n]),PackedColorArray([Color(c,0),c,Color(Color.WHITE,c.a),c]))

static func xform(pos:Vector2,rot:float,sc:=Vector2.ONE)->Transform2D:
	var x=Vector2(cos(rot),sin(rot))
	return Transform2D(x*sc.x,Vector2(-x.y,x.x)*sc.y,pos)

static func brush_b(b,a:Vector2,bc:Vector2,c:Vector2,d:Vector2,width:float,ink:Array,alpha:float,low=0.0,high=1.0,bias=0.48,steps=16,xf=Transform2D.IDENTITY):
	if alpha<0.015 or high-low<0.009 or width<0.15:return
	var pts=b.pts
	var cols=b.cols
	var idx=b.idx
	var base=pts.size()
	var count=PROFILE.size()
	var vcount=(steps+1)*count
	var icount=steps*(count-1)*6
	var ibase=idx.size()
	pts.resize(base+vcount)
	cols.resize(base+vcount)
	idx.resize(ibase+icount)
	var vi=base
	for i in steps+1:
		var u=float(i)/steps
		var q=lerpf(low,high,u)
		var center=a.bezier_interpolate(bc,c,d,q)
		var normal=a.bezier_derivative(bc,c,d,q).normalized().orthogonal()
		var taper=maxf(0.005,sin(u*PI))
		var shape=pow(taper,0.72)*(1.0+bias*(u*2-1.0))
		var strength=alpha*minf(1.0,taper*5.6)*(0.81+0.19*u)
		normal*=width*shape
		for j in count:
			var value:Color=ink[j]
			pts[vi]=xf*(center+normal*PROFILE[j])
			cols[vi]=Color(value,value.a*strength)
			vi+=1
	var ii=ibase
	for row in steps:
		var r0=base+row*count
		var r1=r0+count
		for col in count-1:
			var k=r0+col
			var m=r1+col
			idx[ii]=k
			idx[ii+1]=k+1
			idx[ii+2]=m
			idx[ii+3]=m
			idx[ii+4]=k+1
			idx[ii+5]=m+1
			ii+=6
	b.pts=pts
	b.cols=cols
	b.idx=idx

static func silk_b(b,a:Vector2,bc:Vector2,c:Vector2,d:Vector2,color:Color,width=1.0,low=0.0,high=1.0,steps=12,xf=Transform2D.IDENTITY):
	if high-low<0.01 or color.a<0.03:return
	var points=PackedVector2Array()
	var colors=PackedColorArray()
	points.resize(steps+1)
	colors.resize(steps+1)
	for i in steps+1:
		var u=float(i)/steps
		points[i]=xf*a.bezier_interpolate(bc,c,d,lerpf(low,high,u))
		colors[i]=Color(color,color.a*clampf(minf(3.5*u,4.0-4.0*u),0.0,1.0))
	b.polyline_colors(points,colors,width)

static func glint_b(b,p:Vector2,angle:float,r:float,alpha:float,color=LIGHT,xf=Transform2D.IDENTITY):
	if alpha<0.02 or r<1:return
	var v=Vector2.from_angle(angle)
	var n=v.orthogonal()
	var wp=xf*p
	b.glow(wp,r*1.25,color,alpha*0.52)
	b.glow(wp,r*0.53,Color.WHITE,alpha*0.9)
	var ink=Color(Color.WHITE,alpha)
	var dim=Color(color,alpha*0.20)
	for i in 2:
		var axis=v if i==0 else n
		var length=r*(1.18 if i==0 else 0.61)
		var side=axis.orthogonal()*maxf(0.73,r*0.085)
		b.poly_colors(PackedVector2Array([xf*(p-axis*length),xf*(p-side),xf*(p+axis*length),xf*(p+side)]),PackedColorArray([dim,ink,dim,ink]))

static func spark_b(b,p:Vector2,v:Vector2,w:float,c:Color,xf=Transform2D.IDENTITY):
	if c.a<=0.002 or v.length_squared()<0.01:return
	var n=v.normalized().orthogonal()*w
	b.poly_colors(PackedVector2Array([xf*(p-v),xf*(p-n),xf*(p+v*0.27),xf*(p+n)]),PackedColorArray([Color(c,0),c,Color(Color.WHITE,c.a),c]))

static func flush_leaves(g,leaves:Array):
	if leaves.is_empty():return
	for item in leaves:
		leaf(g,item[0],item[1],item[2],item[3],item[4],item[5])
