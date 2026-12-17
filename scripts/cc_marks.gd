extends RefCounted

# Unit paths for the terminal glyphs, rendered at their native UI scale.
static func path(g,pairs,c,w=0):
	var pts=PackedVector2Array()
	for i in range(0,pairs.size(),2):pts.append(Vector2(pairs[i],pairs[i+1]))
	if w>0:g.draw_polyline(pts,c,w,true)
	else:g.draw_colored_polygon(pts,c)

static func mark(g,p,size,c):
	for i in 6:
		g.draw_set_transform(p,i*PI/3,Vector2.ONE*size/50)
		path(g,[2.6,-49,11,-44,11,-25,28.5,-34.8,37,-29.8,10,-14,2.6,-18],c)
		path(g,[16,-41,23,-37,16,-33],c)
	g.draw_set_transform(Vector2.ZERO)

static func triangle(g,p,size,c):
	g.draw_set_transform(p,0,Vector2.ONE*size/50)
	path(g,[-45,35,-4,-40,-4,-20,-27,24,0,24,7,35],c)
	path(g,[2,-40,44,35,15,35,9,24,25,24,2,-19],c)
	path(g,[-13,16,0,-9,13,16,4,16,0,8,-4,16],c)
	g.draw_set_transform(Vector2.ZERO)

static func glyph(g,kind,p,c,scale=1.0):
	g.draw_set_transform(p,0,Vector2.ONE*scale)
	match kind:
		"heart":
			path(g,[-16,-9,-10,-15,-4,-15,0,-10,6,-15,12,-15,17,-8,16,0,0,16,-16,0],c)
		"shield":
			path(g,[-14,-12,0,-17,14,-12,13,4,0,17,-13,4,-14,-12],c,4)
			path(g,[-8,-8,0,-11,0,10,-7,2],c)
		"blade":
			path(g,[-10,3,8,-15,17,-17,15,-8,-3,10],c)
			path(g,[-15,0,0,15],c,4)
			path(g,[-7,7,-16,16],c,5)
		"broken_blade":
			path(g,[-10,3,-3,-4,1,-2,4,-3,5,2,-3,10],c)
			path(g,[0,-8,8,-15,17,-17,15,-8,9,-2,8,-8,3,-6],c)
			path(g,[-15,0,0,15],c,4)
			path(g,[-7,7,-16,16],c,5)
		"broken_shield":
			path(g,[-1,-16,-14,-12,-13,4,-2,15,0,4,-6,4],c,3.5)
			path(g,[4,-15,14,-12,13,4,3,14,6,0,0,0,4,-15],c,3.5)
		"last":
			path(g,[-15,-9,-9,-15,-3,-15,0,-10,6,-15,12,-15,17,-8,16,0,0,16,-16,0,-15,-9],c,3)
			path(g,[-15,0,-6,0,-3,-5,1,6,5,-1,16,-1],c,3)
		"burst":
			path(g,[-15,15,0,-18,16,15,0,5],c)
			path(g,[-18,-3,-11,-14,-7,-11,-13,0],c)
			path(g,[18,-3,11,-14,7,-11,13,0],c)
		"cross":
			path(g,[-5,-16,5,-16,5,-5,16,-5,16,5,5,5,5,16,-5,16,-5,5,-16,5,-16,-5,-5,-5],c)
		"tower":
			path(g,[-16,-15,-10,-15,-10,-8,-3,-8,-3,-15,3,-15,3,-8,10,-8,10,-15,16,-15,16,-2,12,1,14,15,4,15,4,6,-4,6,-4,15,-14,15,-12,1,-16,-2],c)
		"crystal":
			path(g,[-14,0,0,-17,14,0,0,17,-14,0],c,3.2)
			path(g,[-6,0,0,-9,6,0,0,9],c)
		"clock":
			g.draw_arc(Vector2.ZERO,15,0,TAU,32,c,3.4,true)
			path(g,[0,-10,0,0,8,5],c,3)
		"sluggish":
			path(g,[-15,9,8,-14,16,-16,14,-8,-9,15],c)
			path(g,[-15,2,-2,15],c,4)
			path(g,[-13,-15,-13,-4,-18,-9,-13,-4,-8,-9],c,3)
		"boot":
			path(g,[-11,-16,1,-16,4,2,15,6,16,11,-13,11,-13,2,-9,1],c)
			path(g,[-14,16,16,16],c,3)
			path(g,[9,-15,9,-5,4,-10,9,-5,15,-10],c,3)
		"bullet":
			path(g,[-11,0,3,-14,16,-16,14,-3,0,11],c)
			path(g,[-14,4,-4,14],c,4)
		"home":
			path(g,[-17,-1,0,-15,17,-1],c,3.4)
			path(g,[-12,-2,-12,13,-4,13,-4,3,4,3,4,13,12,13,12,-2],c,3.4)
		_:
			path(g,[-15,-13,-3,0,-15,13],c,5)
			path(g,[-1,-13,12,0,-1,13],c,5)
	g.draw_set_transform(Vector2.ZERO)
