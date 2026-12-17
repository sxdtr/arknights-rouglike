extends RefCounted

const OFFSETS=[Vector2(-28,0),Vector2(74,-96),Vector2(74,96)]
const RESET=Rect2(901,9,129,52)
var active=false
var damage=0.0
var hits=0

func stage(g):
	g.touch.reset()
	g.zone=g.D.theme_index(1)
	g.coins=0
	damage=0.0
	hits=0
	if g.sui!=null:g.sui.begin_floor(g)
	# Use the normal entrance cleanup, but never generate or save a campaign.
	g.plan={Vector2i.ZERO:{"kind":"fight","cleared":false,"seen":true,"used":false,"exit":false,"layout":0,"stock":[]}}
	g.enter_room(Vector2i.ZERO,g.CENTER+OFFSETS[0]-Vector2.RIGHT*g.D.BODY)
	g.sound("gate")

func targets(g):
	for offset in OFFSETS:
		g.spawn(g.CENTER+offset,0)

static func reticle(g,p,r,c):
	g.draw_arc(p,r*0.73,0,TAU,48,c,2.8)
	g.draw_circle(p,r*0.19,c)
	for i in 4:
		var d=Vector2.from_angle(i*PI/2)
		g.draw_line(p+d*r*0.49,p+d*r,c,3)

static func preview(g):
	var region=g.SQUADS[0][0]
	var size=region.size*91.0/region.size.y
	for offset in OFFSETS:
		var center=Vector2(730,324)+offset*1.24
		g.draw_circle(center,56,Color("061422",0.48))
		for j in 4:
			var a=PI*0.5*j
			g.draw_arc(center,56,a+0.09,a+1.48,16,Color(g.GOLD,0.78),2.0)
			var v=Vector2.from_angle(a)
			g.draw_line(center+v*49,center+v*64,g.GOLD,3)
		g.draw_set_transform(center.round(),0,Vector2(-1,1))
		g.draw_texture_rect_region(g.pics["squad0"],Rect2(-size*0.5,size),region)
		g.draw_set_transform(Vector2.ZERO)
