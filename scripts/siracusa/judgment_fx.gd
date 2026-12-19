extends RefCounted

const Batch=preload("res://scripts/fx_batch.gd")
const GOLD=Color("ffce4c")
const LIGHT=Color("fffee2")
const EMBER=Color("ff8520")
const SHADOW=Color("592224")

static func spine_b(b,p,d,h,w,a):
	if h<1 or a<0.02:return
	var n=d.orthogonal()*w
	var tip=p+d*h
	var knee=p+d*h*0.28
	var root=p-d*h*0.17
	var left=knee-n
	var right=knee+n
	b.quad(root,left,tip,right,Color(SHADOW,a))
	b.tri(p,left+n*0.22,tip,Color(EMBER,a))
	b.tri(p,right-n*0.13,tip,Color(GOLD,a))
	b.line(p,tip,1.5,Color(LIGHT,a))

static func spine(g,p,d,h,w,a):
	var b=Batch.new()
	spine_b(b,p,d,h,w,a)
	b.flush_polys(g)

static func wings(g):
	var age=g.sui.durations[2]-g.buffs[2]
	var lift=sin(age*3.8)*2
	var flash=1.0-smoothstep(0.12,0.6,age)
	var center=g.player-Vector2(0,23)
	var b=Batch.new()
	b.glow(center,67,EMBER,0.34+0.26*flash)
	for side in [-1,1]:
		var root=center+Vector2(side*21,23+lift)
		for i in 3:
			var p=root+Vector2(side*(i*6),-i*11)
			var d=Vector2(side*(0.55+0.18*i),-0.84).normalized()
			var h=23+i*5+flash*16
			spine_b(b,p,d,h,6,0.88)
			spine_b(b,p+d*h*0.64,Vector2(0,-1),9,2.5,0.85)
			b.diamond(p,4,LIGHT)
		for j in 6:
			var f=fposmod(age*0.76+0.381*j,1)
			var q=root+Vector2((13+18*f+j%2*8)*side,-74*f)
			b.diamond(q.round(),3.5*sin(PI*f),GOLD)
	b.flush(g)

static func wave(g,f):
	var t=1-f.time/f.life
	var a=1-smoothstep(0.55,1,t)
	var reach=1-pow(1-minf(1,t/0.48),3)
	var center=f.impact.lerp(f.p,reach)
	var r=lerpf(8.0,f.size,reach)
	var b=Batch.new()
	b.circle(center,r,Color("fda31c",0.063*a),44)
	b.arc_ring(center,r,0,TAU,13.0,Color("fc8816",a*0.26),56)
	b.arc_ring(center,r,0,TAU,5.0,Color(EMBER,a),56)
	b.arc_ring(center,r,0,TAU,1.8,Color(LIGHT,a),56)
	var follow=r*(0.61+0.34*smoothstep(0.24,0.84,t))
	b.arc_ring(center,follow,0,TAU,1.5,Color(GOLD,0.52*a),48)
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
			b.polyline(path,4.5,Color(SHADOW,0.91*a))
			b.polyline(path,1.5,Color(EMBER,0.84*a))
			var fork=path[4]+(d+offset)*21*reach
			b.line(path[4],fork,3.0,Color(SHADOW,a))
			b.line(path[4],fork,1.0,Color(GOLD,0.68*a))
		var up=smoothstep(0.10+0.055*(i%2),0.43,t)
		var h=(37 if i%2==0 else 25)*up*a
		var base=q-d*h
		spine_b(b,base,d,h,8,a)
		for side in [-1,1]:
			var node=base+n*side*h*0.43
			var axis=d.rotated(-side*0.25)
			spine_b(b,node,axis,h*0.65,4,a)
			if h>1:
				b.line(node,base+d*h*0.45,2.0,Color(GOLD,a))
				spine_b(b,base+d*h*0.61,d.rotated(side*0.83),h*0.31,3,a)
			var drop=fposmod(i*0.23+side*0.15,1.0)
			var spark=q-d*(9+32*drop)+n*side*22-Vector2(0,54*t)
			b.diamond(spark.round(),(2+drop*2)*a,Color(LIGHT,a))
		b.arc_ring(center,r-6,angle+0.08,0.36,2.6,Color(GOLD,a),10)
		b.diamond(q,5.4*a,Color(LIGHT,a))
		if i%2==0:b.glow(q,28,EMBER,a*0.65)
	var flash=1-smoothstep(0.14,0.58,t)
	b.glow(f.impact,65,GOLD,flash*0.67)
	for j in range(-2,3):
		spine_b(b,f.impact+Vector2(8*j,0),Vector2.UP.rotated(j*0.17),(95-21*absi(j))*flash,5,flash)
	b.flush(g)
