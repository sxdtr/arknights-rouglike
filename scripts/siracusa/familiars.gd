extends RefCounted

const D=preload("res://scripts/data.gd")
const Hunt=preload("res://scripts/siracusa/hunt_fx.gd")
const WOLVES=preload("res://art/pixel/siracusa_wolves.png")
const FOX=preload("res://art/pixel/siracusa_familiars.png")
const CELLS=[Rect2(116,141,380,368),Rect2(697,141,450,368),Rect2(15,753,568,399),Rect2(634,714,570,440)]

static func spirit(g,center,face,index,width,opacity=1.0):
	var src=CELLS[index]
	var size=src.size*width/src.size.x
	g.draw_set_transform(center.round(),0,Vector2(face,1))
	g.draw_texture_rect_region(WOLVES,Rect2(-size*0.5,size),src,Color(1,1,1,opacity))
	g.draw_set_transform(Vector2.ZERO)

static func head(g,p,face,bite,big,t):
	var width=70 if big else 58
	var eye=p+Vector2(face*width*0.26,0 if bite else 2)
	g.glow(p,32,Color("c21a44"),0.34 if big else 0.15)
	# Two broken brush strokes curl back from the white and black ribbons.
	for stroke in 2:
		var color=Color("100e1b") if stroke==0 else Color("eee8fd")
		for j in 14:
			var u=j/14.0
			var dy=sin(t*6-4*u+stroke*0.8)*(3+5*u)+stroke*4-4
			var tip=p+Vector2(-face*(width*0.31+j*2),dy)
			g.draw_rect(Rect2(tip.round(),Vector2(3,ceilf((5-2*stroke)*(1-u)))),Color(color,0.84-0.73*u))
	for i in 8:
		var k=fposmod(t*1.7+i*0.125,1)
		var dot=p+Vector2(-(0.35+k*0.65)*width*face,sin(i*4+k*5)*9-k*5)
		g.diamond(dot,3.5-2.4*k,Color("191327",1-k),true)
		if i%3==0:g.diamond(dot+Vector2.UP*2,1.7,Color("faf5fb",1-k),true)
	spirit(g,p,face,3 if bite else 2,width)
	g.glow(eye,8,Color("ff1233"),0.64)
	g.draw_line(eye-Vector2(face*4,2),eye+Vector2(face*4,1),Color("ff3045"),1.6)

static func draw(g):
	var t=g.run_time
	if g.selected==D.LAPPLAND:
		if g.buffs[0]>0:Hunt.mantle(g,g.sui.shoulder(g),g.facing,0)
		head(g,g.sui.shoulder(g),g.facing,g.attack_time>0.14,false,t)
		for w in g.sui.wolves:
			var bob=sin(t*3.1+w.slot*PI/2)*2.4
			var center=w.p+Vector2(0,-18+bob)
			if w.mode==0:Hunt.mantle(g,center,w.face,PI)
			if w.mode==1:
				for i in range(w.trail.size()-1,-1,-1):
					var mark=w.trail[i]
					if mark[0].distance_squared_to(w.p)<36:continue
					var q=mark[0]+Vector2(0,-18)
					spirit(g,q,mark[1],2,54-4*i,0.28-0.07*i)
					g.draw_line(q,center,Color("f8274a",0.46-i*0.10),2)
			head(g,center,w.face,w.cd>0.32,w.mode==2,t)
	elif g.selected==D.VIGIL and not g.sui.wolf.is_empty():
		var w=g.sui.wolf
		g.shadow(w.p+Vector2.DOWN*11,28)
		var lunge=w.pose>0
		var p=w.p-Vector2(0,19+(6 if lunge else sin(t*7)*1.6))
		g.glow(p,45,Color("439bff"),0.37)
		spirit(g,p,w.face,1 if lunge else 0,84 if lunge else 70)
		var fire=p+Vector2(w.face*21,-19)
		for j in (12 if g.buffs[2]>0 else 5):
			var k=fposmod(t*1.7+j*0.27,1.0)
			var pos=fire+Vector2(-w.face*(j%3*17+sin(j+k*4)*6),j%3*6-k*20)
			g.diamond(pos,4*(1-k)+1,Color("4dcaff",1-k),true)
			g.glow(pos,14,Color("3484ff"),0.46*(1-k))
		g.draw_rect(Rect2(w.p+Vector2(-21,14),Vector2(42,4)),Color("111c31"))
		g.draw_rect(Rect2(w.p+Vector2(-20,15),Vector2(40.0*w.hp/g.sui.maximum(g),2)),Color("65dcff"))
	elif g.selected==D.VULPISFOGLIA and g.buffs[2]>0:
		var face=g.facing
		var p=g.player+Vector2(-face*38,-50+sin(t*6)*5)
		g.glow(p,63,g.tint,0.4)
		g.draw_set_transform(p,0,Vector2(face,1))
		g.draw_texture_rect_region(FOX,Rect2(-76,-38,152,76),Rect2(618,761,635,318),Color(1,1,1,0.78))
		g.draw_set_transform(Vector2.ZERO)
