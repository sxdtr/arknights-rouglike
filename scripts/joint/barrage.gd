extends RefCounted
## A single radial texture replaces three circles and a glow per plain enemy
## pellet. Draw tails first so the GPU can batch adjacent pellets of one color.
## Distinctive projectiles (ice, arrows, fire, shards...) use their usual paths.
const LIMIT=16
const MAX_COLORS=12
var textures={}
var plain=[]

func split(projectiles:Array,by_actor:Dictionary,local_id:int):
	plain.clear()
	var dense=projectiles.size()>=LIMIT
	for b in projectiles:
		var id=b.get("owner",0)
		if id==0:
			if dense and b.style=="" and not b.orb and not b.get("chimera",false):
				plain.append(b)
			else:by_actor[local_id].append(b)
		elif by_actor.has(id):by_actor[id].append(b)

func pellet(c:Color):
	if textures.has(c):return textures[c]
	if textures.size()>=MAX_COLORS:return null
	var texture=GradientTexture2D.new()
	texture.width=64
	texture.height=64
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(0.5,0.5)
	texture.fill_to=Vector2(1,0.5)
	var ramp=Gradient.new()
	var rim=Color("920f33")
	ramp.offsets=PackedFloat32Array([0.0,0.13,0.17,0.305,0.345,0.411,0.459,0.68,1.0])
	ramp.colors=PackedColorArray([Color.WHITE,Color.WHITE,c,c,rim,rim,Color(c,0.20),Color(c,0.085),Color(c,0.0)])
	texture.gradient=ramp
	textures[c]=texture
	return texture

func draw(g):
	for b in plain:
		g.draw_line(b.p,b.p-b.v.normalized()*b.r*2.7,Color(b.color,0.62),b.r)
	for b in plain:
		var radius=b.r*3.1
		var sprite=pellet(b.color)
		if sprite!=null:
			g.draw_texture_rect(sprite,Rect2(b.p-Vector2.ONE*radius,Vector2.ONE*radius*2),false)
		else:
			g.draw_circle(b.p,b.r+2,Color("920f33"))
			g.draw_circle(b.p,b.r,b.color)
			g.draw_circle(b.p,b.r*0.47,Color.WHITE)
