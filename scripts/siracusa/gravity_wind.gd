extends RefCounted

# In screen space the near half of a gust hugs the ground. The far half
# lifts up behind the actor. Use the same parametric curve for both passes.
static func point(a,t,layer):
	var depth=sin(a)
	var rx=59.0+layer*13.0+5.0*sin(a*3.0+t*2.0+layer)
	var y=-12.0+depth*19.0+minf(depth,0.0)*(26+layer*6)
	y+=5*sin(a*2.0+layer+t*1.4)+5*layer+cos(a)*(layer-1)*19
	return Vector2(cos(a)*rx,y)

static func stroke(g,path,layer,alpha):
	if path.size()<2:return
	g.draw_polyline(path,Color("091d53",alpha*0.54),6.0 if layer==0 else 4.0)
	g.draw_polyline(path,Color("225db2",alpha*0.81),3.0 if layer==0 else 2.0)
	g.draw_polyline(path,Color("90ecff",alpha*0.95),1.0)
	# The second filament peels away at the tail.
	for i in path.size():
		path[i].y+=2.0+4.0*i/path.size()
	g.draw_polyline(path,Color("5fb9ff",alpha*0.57),1.0)

static func draw(g,front):
	var t=g.run_time
	var age=g.sui.durations[2]-g.buffs[2]
	var strength=smoothstep(0.0,0.32,g.buffs[2])*smoothstep(0.0,0.22,age)
	var p=g.player
	for layer in 3:
		var speed=1.86+layer*0.26
		for side in 2:
			var phase=t*speed+layer*2.12+PI*side
			var path=PackedVector2Array()
			var alpha=strength*(0.9-0.16*layer)
			for i in 29:
				var a=phase-i*(0.076-0.012*layer)
				if (sin(a)>=0)!=front:
					stroke(g,path,layer,alpha)
					path.clear()
					continue
				var q=(p+point(a,t,layer)).round()
				path.append(q)
				if i==0:
					g.glow(q,10,Color("42baff"),alpha*0.57)
					g.diamond(q,3.2-layer*0.45,Color("bffaff",alpha),true)
			stroke(g,path,layer,alpha)
	if not front:
		# Two tapered eddies climb the outer edges and curl back into the gusts.
		for side in [-1,1]:
			var u=fposmod(age*0.53+0.25*side,1)
			var alpha=sin(PI*u)*strength
			var center=p+Vector2(side*(79+u*12),9-63*u)
			var curl=PackedVector2Array()
			for j in 36:
				var f=j/35.0
				var a=f*TAU*1.13+u*0.81
				var q=Vector2(sin(a)*side,cos(a))*(2+21*(1-f))
				curl.append((center+q+Vector2(-side*39*pow(1-f,4),0)).round())
			stroke(g,curl,1,alpha)
	for i in 22:
		var a=i*2.4+t*(1.62+0.18*(i%4))
		if (sin(a)>=0)!=front:continue
		var u=fposmod(t*0.72+i*0.732,1)
		var q=p+point(a,t,i%3)*Vector2(0.75+u*0.48,1)-Vector2(0,9*u)
		var end=q+point(a-0.11,t,i%3)-point(a,t,i%3)
		g.draw_line(q.round(),end.round(),Color("8ce4ff",sin(PI*u)*strength),1.5)
