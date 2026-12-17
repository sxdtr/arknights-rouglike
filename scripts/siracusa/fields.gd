extends RefCounted

const ICE=Color("83ebff")
const WHITE=Color("f9fffb")
const AMBER=Color("ffab23")
const GOLD=Color("ffdf67")
const BRONZE=Color("71331a")

# Pixel foxfire. The two blue ears enclose a white flame; individual rows
# bend in the updraft, with the base pinned even as the tip curls.
const FLAME=[
	"         b",
	"        bb",
	"       bc",
	"      bcc    b",
	"     bccw    b",
	"  b  bcwwc   cb",
	"  cb bcwwccb cb",
	"  ccbcwawwcbbcb",
	" bccccaaaaccccb",
	" bcwcaawwaacwcb",
	" bcaawwwwwwaacb",
	"bcawwwwwwwwwacb",
	"bcawwbwwwbwwacb",
	" bcawwbwbwwacb",
	"  bcaawwwaacb",
	"   bbccacccb",
	"     bbbbb"
]
const FLAME_INK={"b":Color("3962e9"),"c":Color("30c5ff"),"a":Color("8cffff"),"w":Color("fffef2")}
static var flame_frames=[]

static func flame_texture(frame):
	if flame_frames.is_empty():
		for n in 8:
			var img=Image.create_empty(22,19,false,Image.FORMAT_RGBA8)
			for j in FLAME.size():
				var scale=pow(maxf(0,1-j/10.0),1.4)
				var shift=roundi(3*sin(n*TAU/8.0+0.44*j)*scale)
				for x in FLAME[j].length():
					var color=FLAME[j][x]
					if color!=" ":img.set_pixel(3+x+shift,j+1,FLAME_INK[color])
			flame_frames.append(ImageTexture.create_from_image(img))
	return flame_frames[frame%8]

static func foxfire(g):
	var p=g.player
	var t=g.run_time
	var age=g.sui.durations[2]-g.buffs[2]
	var r=g.sui.FIELD_RADIUS
	var beat=pow(1.0-fposmod(age,1.0),3)
	g.draw_circle(p,r,Color("4b99ef",0.094+0.044*beat))
	g.draw_arc(p,r,0,TAU,128,Color("528dff",0.62),5)
	g.draw_arc(p,r,0,TAU,128,ICE,1.5)
	g.draw_arc(p,r-9,0,TAU,128,Color(WHITE,0.39),1)
	for i in 9:
		var a=TAU*i/9.0+age*0.135
		var axis=Vector2.from_angle(a)
		var foot=p+axis*(r-18)
		# A pair of fine petal contours links each fire to the inner seal.
		for side in [-1,1]:
			var path=PackedVector2Array()
			for j in 17:
				var u=j/16.0
				var offset=side*(0.29*sin(PI*u)+0.06*(1-u))
				path.append(p+Vector2.from_angle(a+offset)*lerpf(48,r-18,u))
			g.draw_polyline(path,Color(ICE,0.16+beat*0.22),1.6)
		g.draw_arc(p,r-4,a-0.12,a+0.12,14,Color(WHITE,0.86),2.0)
		g.diamond(p+Vector2.from_angle(a+PI/9)*r,5,WHITE,true)
		var q=(foot-Vector2(0,10+4*sin(t*3+i*2.4))).round()
		g.glow(q,37+9*beat,Color("376afa"),0.80)
		g.glow(q,21,ICE,0.73)
		g.draw_texture_rect(flame_texture(int(age*10)+i*3),Rect2(q-Vector2(22,19),Vector2(44,38)),false)
		for j in 3:
			var f=fposmod(t*0.83+j/3.0+i*0.84,1.0)
			var mote=q+Vector2(12*sin(i+j*3.5+f*2.5),-8-f*28)
			g.diamond(mote.round(),3.4*sin(PI*f),ICE if j==1 else WHITE,true)
	for j in 38:
		var f=fposmod(t*0.29+j*0.318,1.0)
		var q=p+Vector2.from_angle(j*2.4+t*0.16)*(46+sqrt(f)*(r-56))
		var s=sin(PI*f)*3
		if s>0.4:
			g.draw_line(q-Vector2(s,0),q+Vector2(s,0),ICE,1.5)
			g.draw_line(q-Vector2(0,s*1.53),q+Vector2(0,s*1.53),WHITE,1.6)

# Two interlacing stems, alternating hooked thorns and small gold studs.
static func crown(g):
	var p=g.player
	var r=g.sui.THORNS
	var age=g.sui.durations[1]-g.buffs[1]
	var beat=pow(1.0-fposmod(age,1.0),3)
	g.draw_circle(p,r,Color("ffb520",0.076+0.05*beat))
	g.draw_arc(p,r,0,TAU,108,Color(AMBER,0.72),2)
	g.draw_arc(p,r-26,0,TAU,108,Color(GOLD,0.29),1)
	for i in 2:
		var path=PackedVector2Array()
		for j in 145:
			var a=TAU*j/144
			path.append(p+Vector2.from_angle(a)*(r-12+sin(12*a+PI*i)*6))
		g.draw_polyline(path,BRONZE,5)
		g.draw_polyline(path,AMBER if i==0 else GOLD,2.6)
	for i in 24:
		var a=TAU*i/24
		var d=Vector2.from_angle(a)
		var q=p+d*(r-12)
		var h=19+beat*8 if i%2 else 33+beat*10
		var n=d.orthogonal()*(1 if i%2 else -1)
		var tip=q-d*h+n*h*0.40
		var bend=q-d*h*0.54
		g.draw_colored_polygon(PackedVector2Array([q-n*8,bend-n*5,tip,bend+n*4,q+n*5]),BRONZE)
		g.draw_colored_polygon(PackedVector2Array([q-n*5,bend-n*3,tip,bend+n*2,q+n*3]),GOLD)
		g.draw_polyline(PackedVector2Array([q,bend,tip]),WHITE,1.5)
		g.diamond(q,6,AMBER,true)
		g.diamond(q,3.5,WHITE,true)
		if i%2==0:
			g.glow(q,21,GOLD,0.62)
			g.diamond(q+d*8,5,GOLD,true)
			g.draw_line(q+d*5,q+d*17,WHITE,1.5)
		var u=fposmod(age*0.63+i*0.317,1)
		var mote=tip-d*29-Vector2(0,40*u)
		g.diamond(mote,3.3*sin(PI*u),GOLD,true)
	# A radiant crown behind the shoulders leaves the face clear.
	var center=p-Vector2(0,27)
	g.glow(center,80,AMBER,0.36+beat*0.19)
	for radius in [46,50]:g.draw_arc(center,radius,-PI,0,44,GOLD,1.6)
	for j in 13:
		var d=Vector2.from_angle(-PI+j*PI/12)
		var q=center+d*50
		var h=20 if j%2==0 else 8
		g.draw_colored_polygon(PackedVector2Array([q+d*h,q+d.orthogonal()*3,q-d*4,q-d.orthogonal()*3]),GOLD)
		g.diamond(q,2.4,WHITE,true)

static func erupt(g,p,r,k):
	var a=minf(1,k*3)
	var h=r*(1-pow(k,4))*(0.5+0.5*a)
	for side in [-1,1]:
		var q=p+Vector2(9*side,4)
		var bend=q+Vector2(8*side,-h*0.55)
		var tip=q+Vector2(-4*side,-h)
		var path=PackedVector2Array([q,bend,tip])
		g.draw_polyline(path,Color(BRONZE,a),6)
		g.draw_polyline(path,Color(GOLD,a),3.5)
		g.draw_polyline(path,Color(WHITE,a),1.3)
		g.draw_line(bend,bend+Vector2(9*side,-11)*a,Color(AMBER,a),3)
		g.diamond(tip,4*a,Color(WHITE,a),true)
	g.glow(p,28,AMBER,0.55*k)
