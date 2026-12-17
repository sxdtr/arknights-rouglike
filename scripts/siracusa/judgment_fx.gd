extends RefCounted

const GOLD=Color("ffce4c")
const LIGHT=Color("fffee2")
const EMBER=Color("ff8520")
const SHADOW=Color("592224")

# Faceted thorns catch a bright edge on one side, a bronze shadow on the other.
static func spine(g,p,d,h,w,a):
	if h<1 or a<0.02:return
	var n=d.orthogonal()*w
	var tip=p+d*h
	var knee=p+d*h*0.28
	var root=p-d*h*0.17
	var left=knee-n
	var right=knee+n
	g.draw_colored_polygon(PackedVector2Array([root,left,tip,right]),Color(SHADOW,a))
	g.draw_colored_polygon(PackedVector2Array([p,left+n*0.22,tip]),Color(EMBER,a))
	g.draw_colored_polygon(PackedVector2Array([p,right-n*0.13,tip]),Color(GOLD,a))
	g.draw_line(p,tip,Color(LIGHT,a),1.5)

# Small paired wings stay behind the bearer during O, including between swings.
static func wings(g):
	var age=g.sui.durations[2]-g.buffs[2]
	var lift=sin(age*3.8)*2
	var flash=1.0-smoothstep(0.12,0.6,age)
	var center=g.player-Vector2(0,23)
	g.glow(center,67,EMBER,0.34+0.26*flash)
	for side in [-1,1]:
		var root=center+Vector2(side*21,23+lift)
		for i in 3:
			var p=root+Vector2(side*(i*6),-i*11)
			var d=Vector2(side*(0.55+0.18*i),-0.84).normalized()
			var h=23+i*5+flash*16
			spine(g,p,d,h,6,0.88)
			spine(g,p+d*h*0.64,Vector2(0,-1),9,2.5,0.85)
			g.diamond(p,4,LIGHT,true)
		for j in 6:
			var f=fposmod(age*0.76+0.381*j,1)
			var q=root+Vector2((13+18*f+j%2*8)*side,-74*f)
			g.diamond(q.round(),3.5*sin(PI*f),GOLD,true)

# The front originates at the hammer. At full radius its centre coincides
# with the damage centre recorded when the blow landed, even while dashing.
static func wave(g,f):
	var t=1-f.time/f.life
	var a=1-smoothstep(0.55,1,t)
	var reach=1-pow(1-minf(1,t/0.48),3)
	var center=f.impact.lerp(f.p,reach)
	var r=lerpf(8.0,f.size,reach)
	g.draw_circle(center,r,Color("fda31c",0.063*a))
	g.draw_arc(center,r,0,TAU,112,Color("fc8816",a*0.26),13)
	g.draw_arc(center,r,0,TAU,112,Color(EMBER,a),5.0)
	g.draw_arc(center,r,0,TAU,112,Color(LIGHT,a),1.8)
	var follow=r*(0.61+0.34*smoothstep(0.24,0.84,t))
	g.draw_arc(center,follow,0,TAU,96,Color(GOLD,0.52*a),1.5)
	for i in 12:
		var angle=TAU*i/12
		var d=Vector2.from_angle(angle)
		var n=d.orthogonal()
		var q=center+d*r
		var offset=n*(1 if i%2==0 else -1)
		var end=f.p+d*(f.size-16)
		var path=PackedVector2Array([f.impact])
		for j in range(1,8):
			var delta=offset*9.0*sin(3.63*j+i*1.37) if j<7 else Vector2.ZERO
			var crack=f.impact.lerp(end,j/7.0)+delta
			path.append(f.impact.lerp(crack,reach))
		if reach>0.02:
			g.draw_polyline(path,Color(SHADOW,0.91*a),4.5)
			g.draw_polyline(path,Color(EMBER,0.84*a),1.5)
			var fork=path[4]+(d+offset)*21*reach
			g.draw_line(path[4],fork,Color(SHADOW,a),3)
			g.draw_line(path[4],fork,Color(GOLD,0.68*a),1)
		var up=smoothstep(0.10+0.055*(i%2),0.43,t)
		var h=(37 if i%2==0 else 25)*up*a
		var base=q-d*h
		spine(g,base,d,h,8,a)
		for side in [-1,1]:
			var node=base+n*side*h*0.43
			var axis=d.rotated(-side*0.25)
			spine(g,node,axis,h*0.65,4,a)
			if h>1:
				g.draw_line(node,base+d*h*0.45,Color(GOLD,a),2)
				spine(g,base+d*h*0.61,d.rotated(side*0.83),h*0.31,3,a)
			var drop=fposmod(i*0.23+side*0.15,1.0)
			var spark=q-d*(9+32*drop)+n*side*22-Vector2(0,54*t)
			g.diamond(spark.round(),(2+drop*2)*a,Color(LIGHT,a),true)
		g.draw_arc(center,r-6,angle+0.08,angle+0.44,12,Color(GOLD,a),2.6)
		g.diamond(q,5.4*a,Color(LIGHT,a),true)
		if i%2==0:g.glow(q,28,EMBER,a*0.65)
	# Backlit impact column with a brief white centre.
	var flash=1-smoothstep(0.14,0.58,t)
	g.glow(f.impact,65,GOLD,flash*0.67)
	for j in range(-2,3):
		spine(g,f.impact+Vector2(8*j,0),Vector2.UP.rotated(j*0.17),(95-21*absi(j))*flash,5,flash)
