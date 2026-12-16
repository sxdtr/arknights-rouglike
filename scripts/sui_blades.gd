extends RefCounted

# Small, layered pixel silhouettes. The hand sits at (0,0), in the same
# 84-pixel space as the combat sprites. Bake the paths once for all scales.
const D=preload("res://scripts/data.gd")
const OUTLINE=Color("0b0c18")
const SUN=Color("ffdc86")

static func shapes(rows:Array) -> Array:
	var layers=[]
	for row in rows:
		var path=PackedVector2Array()
		for i in range(1,row.size(),2):path.append(Vector2(row[i],row[i+1]))
		layers.append([Color(row[0]),path])
	return layers

# Wang: dark gold, cold silver and a silk-wrapped chestnut grip.
static var wang=shapes([
	["090b15", 6,-5, 48,-4, 56,-3, 64,0, 53,4, 6,5],
	["565669", 9,-3.5, 51,-2.8, 61,0, 10,2],
	["aeafbe", 12,-3.4, 38,-3, 23,-2, 15,-1],
	["232434", 10,-1.7, 47,-2, 61,0, 13,3],
	["989eaf", 11,2, 47,0, 61,0, 52,3, 12,4],
	["fff6dc", 13,3, 48,1, 61,0, 51,2.5, 31,3.5],
	["ffdf8f", 12,-0.7, 38,-0.6, 33,0.3, 13,0.6],
	["fffbf2", 44,-2.6, 52,-2, 60,0, 54,-0.5],
	["7f5729", 6,-4, 17,-4, 21,0, 16,4, 6,4],
	["e5b35c", 8,-4, 16,-4, 20,0, 15,-2, 11,-1, 8,4],
	["262033", 10,-1, 16,-2, 19,0, 14,2, 10,2],
	["ffdc86", 11,0, 14,-1.5, 17,0, 14,1.5],
	["090b15", -17,-2, -14,-4, -10,-3, -3,-3, -3,3, -11,3, -14,4, -17,2],
	["78422e", -14,-2, -3,-2, -3,2, -14,2],
	["bc7850", -14,-2, -3,-2, -6,-0.5, -13,-0.5],
	["c99340", -16,-1, -14,-3, -11,-2, -11,2, -14,3, -16,1],
	["ffedaa", -16,-1, -14,-3, -12,-2, -14,0],
	["39212b", -14,0, -13,-1, -12,0, -13,1],
	["efddbd", -9,-2, -7,-2, -5,2, -7,2],
	["cdc9c6", -6,-2, -4,-2, -2,2, -4,2],
	["1a141b", 3,-3, 6,-3, 6,3, 3,3],
	["fffbea", 3,-2, 4,-2, 6,2, 3,2],
	["0e0d19", 3,-9, 7,-8, 11,-4, 10,0, 11,4, 7,8, 3,9, 4,4, 5,0, 4,-4],
	["986128", 5,-7, 10,-4, 8,1, 10,4, 5,7, 6,3, 6,-3],
	["f4c167", 5,-7, 10,-4, 7,-3, 6,1, 8,4, 5,7, 6,3],
	["fff4c9", 5,-7, 8,-6, 7,-4, 5,-5],
	["302739", 4,0, 7,-3, 11,0, 7,3],
	["fff0c3", 6,0, 7,-1.5, 9,0, 7,1.5]
])

# Yu: two stepped jade inlays cross a thin vermilion stripe.
static var yu=shapes([
	["090e18", 1,-6, 6,-8, 11,-6, 15,-6, 17,-4, 30,-4, 38,0, 30,5, 14,5, 10,7, 3,6],
	["465e66", 6,-5, 13,-5, 16,-3, 30,-3, 36,0, 29,4, 8,4],
	["93b3ab", 13,-3, 28,-3, 36,0, 29,1, 12,1],
	["b9d3bf", 10,3, 26,1, 35,0, 29,4, 14,4],
	["edffdf", 15,3, 24,3, 32,1, 29,3, 20,4, 15,4],
	["385562", 9,-2.5, 27,-2, 32,0, 27,1.5, 10,2],
	["781e38", 6,-1.7, 28,-1.4, 30,0, 28,1, 6,1.8],
	["f32e45", 7,-1, 28,-1, 30,0, 27,0.8, 7,0.8],
	["ff9684", 20,-1, 26,-1, 24,0, 20,0],
	["10121d", -10,-5, -7,-4, -6,-3, -2,-3, -2,3, -6,3, -8,5, -10,4],
	["415461", -9,-3, -3,-2, -3,2, -9,3],
	["a1bcb0", -9,-3, -7,-2, -7,3, -9,4],
	["0c1521", 3,-6, 8,-6, 11,-3, 13,-3, 16,0, 19,0, 19,3, 15,3, 12,0, 11,0, 10,5, 6,6],
	["799698", 4,-5, 8,-5, 10,-2, 13,-2, 16,1, 18,1, 18,2.5, 15,2.5, 12,-0.5, 8,-0.5, 6,5, 4,5],
	["c7e2c9", 4,-5, 8,-5, 10,-2, 13,-2, 16,1, 18,1, 16,2, 12,-1, 9,-1, 7,-3, 4,-3],
	["cf223e", 7,-2, 9,0, 7,3, 6,0],
	["6a8b90", 5,5, 9,2, 13,2, 16,5, 12,5, 10,6],
	["b3d2b8", 5,5, 9,2, 13,2, 14,3, 10,3, 8,5]
])

# Shu: translucent ivory ruler with a flat end and pale gold husks.
static var shu=shapes([
	["141728", 4,-4, 40,-4, 44,-2, 44,3, 41,4, 4,4],
	["9cac74", 6,-3, 41,-3, 43,-1, 43,3, 6,3],
	["cbdbb0", 9,-2, 42,-2, 42,3, 9,3],
	["f7fff0", 14,1, 42,-0.5, 43,2, 41,3, 12,3],
	["97c3ac", 13,2, 29,2, 25,3, 10,3],
	["a1ac4b", 8,-3, 32,-3, 28,-1, 20,-1, 17,1, 8,2],
	["778330", 8,-2, 23,-2, 17,0, 14,-1, 11,2],
	["faf6b1", 9,-2, 19,-2, 15,-1, 12,1, 9,2],
	["c4cd73", 39,-2, 41,-2, 43,0, 41,2, 41,0],
	["ffffff", 24,-2, 28,-2, 23,2, 21,2],
	["111328", -10,-2, -8,-4, -4,-3, -2,-3, -2,3, -8,3, -10,1],
	["555776", -8,-2, -2,-2, -2,0, -8,1],
	["c4cbd6", -7,-2, -5,-2, -6,2, -8,2],
	["ffffed", -4,-2, -3,-2, -4,2, -5,2],
	["18141b", 2,-6, 6,-7, 10,-4, 15,-4, 11,0, 14,4, 10,5, 7,7, 3,5, 5,0],
	["aa732b", 3,-5, 6,-6, 11,-3, 9,1, 12,4, 7,6, 4,5, 6,0],
	["e1be53", 4,-5, 6,-6, 9,-4, 14,-4, 10,-1, 7,-1],
	["fff3b6", 4,-5, 6,-6, 9,-4, 6,-4, 7,-1],
	["798138", 6,1, 9,-2, 11,-2, 9,1, 12,3, 8,3],
	["e0bd51", 4,5, 8,1, 11,1, 8,5],
	["fff3b4", 4,5, 7,2, 8,2, 6,5]
])

# Nian: squared dark silhouette with red facets and a pale mint rim.
static var nian=shapes([
	["100e20", 2,-5, 7,-7, 11,-5, 20,-5, 22,-7, 35,-6, 36,-4, 36,4, 34,5, 20,5, 18,3, 14,6, 4,5],
	["464050", 5,-4, 21,-4, 23,-6, 35,-5, 35,3, 19,3, 15,5, 7,4],
	["766d82", 19,-3, 23,-6, 35,-5, 35,-3, 30,-4, 27,-3],
	["1e1a2d", 7,-1, 19,-2, 35,-1, 35,2, 22,2, 18,1, 6,3],
	["789c9e", 14,5, 18,1, 21,3, 35,3, 34,4, 20,4, 18,3, 17,5],
	["befff0", 14,5, 18,1, 19,2, 17,5],
	["aa2231", 6,-4, 11,-4, 19,-1, 23,0, 13,2, 7,4],
	["ff4523", 4,-4, 9,-4, 13,-1, 19,0, 12,1, 8,3, 4,3],
	["ffd78a", 9,-3, 14,-1, 12,0, 16,0, 10,1],
	["cdc5ba", 29,-3, 33,-3, 33,-2, 29,-2],
	["100d1a", -10,-3, -2,-3, -2,3, -10,3],
	["922226", -9,-2, -3,-2, -3,2, -9,2],
	["f46235", -9,-2, -3,-2, -3,-1, -8,0],
	["401125", 2,-7, 6,-8, 6,-4, 10,-6, 9,-2, 13,0, 10,2, 10,6, 6,4, 5,8, 2,6, 4,0],
	["c51534", 3,-6, 5,-7, 5,-1, 9,-5, 8,0, 11,0, 8,2, 9,5, 5,3, 4,7, 3,5, 4,0],
	["ff6241", 3,-6, 5,-7, 4,-4, 5,0, 9,-5, 8,-2, 5,2],
	["ffb868", 5,3, 9,0, 8,2, 9,4]
])

# Ribbons are drawn in character space so the ends fall independently of
# the sprite's rotation. Only the attachment point follows the hand.
static func pendant(g,id,p,t,frame,hand_y):
	var wave=sin(3.2*t)
	var wind=[-4,-6,-8,-5,-3,-9,-10,-6][frame]+1.7*wave
	var drop=clampf(-hand_y-p.y-2,8,21)
	var mid=p+Vector2(wind*0.29,drop*0.53)
	var end=p+Vector2(wind,drop)
	if id==D.WANG:
		var cord=PackedVector2Array([p,mid,end])
		g.draw_polyline(cord,OUTLINE,3.4)
		g.draw_polyline(cord,Color("c49954"),0.94)
		g.draw_arc(p+Vector2.DOWN*2.8,2.5,0,TAU,10,OUTLINE,2.8)
		g.draw_arc(p+Vector2.DOWN*2.8,2.5,0,TAU,10,SUN,1)
		g.diamond(mid,3.3,OUTLINE,true)
		g.draw_line(mid-Vector2(2.2,2.2),mid+Vector2(2.2,2.2),SUN,1.1)
		g.draw_line(mid-Vector2(2.2,-2.2),mid+Vector2(2.2,-2.2),SUN,1.1)
		g.diamond(mid,2.1,SUN,true)
		g.draw_circle(mid,0.95,Color("a76132"))
		var knot=mid+Vector2(4.2,-2)
		var tail=end+Vector2(4+wave*2,-1.7)
		g.draw_line(p+Vector2(1,0),knot,Color("c4c1bb"),1.4)
		g.draw_colored_polygon(PackedVector2Array([knot-Vector2(1.5,0),knot+Vector2(1.5,0),tail+Vector2(1,0),tail-Vector2(1,1)]),Color("ded5cf"))
		g.draw_circle(end,2.1,OUTLINE)
		g.draw_circle(end,1.25,SUN)
	else:
		var tail=end+Vector2(2.5*wave,-1)
		var silk=PackedVector2Array([p,mid+Vector2(3,0),tail,mid])
		g.draw_colored_polygon(silk,Color("b48227"))
		g.draw_polyline(PackedVector2Array([p,mid,tail]),Color("f6d975"),1)
		g.draw_line(mid,tail+Vector2(-2,0.5),Color("d4b141"),1.4)

static func wisps(g,t):
	var curl=sin(t*2.3)*2.4
	var root=Vector2(33,1)
	var bend=Vector2(23+curl,-7.5)
	var end=Vector2(8+curl,-14)
	var path=PackedVector2Array()
	var colors=PackedColorArray()
	for i in 25:
		var u=i/24.0
		if u<0.5:
			path.append(root.bezier_interpolate(Vector2(33,-6),Vector2(18+curl,0),bend,u*2))
		else:
			path.append(bend.bezier_interpolate(Vector2(28+curl,-15),Vector2(12+curl,-8),end,u*2-1))
		colors.append(Color(1,1,0.94,pow(sin(PI*u),0.65)*0.82))
	g.draw_polyline_colors(path,colors,1.35,true)
	g.draw_polyline(path.slice(4,16),Color(0.87,1,0.94,0.24),3.2,true)

static func embers(g,t):
	var c=Color("ff601f")
	g.glow(Vector2(9,0),11,c,0.27+0.05*sin(t*6))
	for i in 9:
		var k=fposmod(t*0.94+i*0.397,1.0)
		var p=Vector2(6+(i*5)%13+k*4,-3-10*k)
		if i%3==2:p.y=-p.y*0.8
		var color=Color("b6ffe5") if i%3==2 else Color("ffe397")
		g.draw_line(p,p+Vector2(1.7,1.1),Color(color,sin(PI*k)),1.8)
		if i%3==0:g.glow(p,4,c,sin(PI*k)*0.38)

static func draw(g,id,feet,hand,angle,face,s,t,frame):
	var side=1.0 if frame>=6 and id!=D.WANG else -1.0
	var mirror=Vector2(face,1)
	var grip=(feet+hand*mirror*s).round()
	if id==D.WANG or id==D.SHU:
		g.draw_set_transform(grip,0,mirror*s)
		pendant(g,id,Vector2.from_angle(angle)*7,t,frame,hand.y)
	g.draw_set_transform(grip,angle*face,Vector2(face,side)*s)
	if id in [D.SHU,D.YU]:
		# Join the two ends of the grip across the hand in all eight poses.
		g.draw_line(Vector2(-3,0),Vector2(6,0),OUTLINE,4)
		g.draw_line(Vector2(-2,-0.5),Vector2(6,-0.5),Color("786342" if id==D.SHU else "4b3441"),1.6)
	var art
	match id:
		D.WANG:
			art=wang
			if frame>=6:
				g.draw_line(Vector2(-4,0),Vector2(5,0),OUTLINE,6)
				g.draw_line(Vector2(-4,0),Vector2(5,0),Color("8e4e31"),3.5)
		D.YU:art=yu
		D.SHU:art=shu
		D.NIAN:art=nian
	for layer in art:g.draw_colored_polygon(layer[1],layer[0])
	match id:
		D.NIAN:embers(g,t)
		D.SHU:wisps(g,t)
		D.YU:
			g.glow(Vector2(23,-0.4),7,Color("ff3448"),0.16+0.04*sin(4*t))
			for x in [21,23,25]:g.draw_line(Vector2(x,-1.2),Vector2(x+0.3,0.5),Color("bf213a"),0.7)
		D.WANG:
			g.draw_line(Vector2(35,-2.8),Vector2(30,2),Color("efeaff",0.65),1)
