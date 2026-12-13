extends "res://scripts/game.gd"

var halo = GradientTexture2D.new()
var shade = GradientTexture2D.new()
func _ready():
	super()
	halo.gradient=Gradient.new()
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.36),Color(1,1,1,0)])
	halo.gradient.offsets=PackedFloat32Array([0,0.37,1])
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(0.5,0.5)
	halo.fill_to=Vector2(1,0.5)
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color(INK,0),INK])
	shade.fill_from=Vector2(0,0)
	shade.fill_to=Vector2(0,1)
	shade.height=160

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func outline(x,y,w,h,c,thick=2):
	draw_rect(Rect2(x,y,w,h),c,false,thick)

func label(s,x,y,size=18,c=WHITE,strong=false,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(bold if strong else font,Vector2(x,y),str(s),align,width,size,c)

func mid(s,x,y,size=18,c=WHITE,strong=false):
	label(s,x-450,y,size,c,strong,900,HORIZONTAL_ALIGNMENT_CENTER)

func glow(p,r,c,amount):
	draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,amount))

func icon(key,pos,scale_factor=3.0,face=1,mod=Color.WHITE):
	draw_set_transform(pos.round(),0,Vector2(face,1))
	var length = 24*scale_factor
	draw_texture_rect(pics[key],Rect2(-length/2,-length/2,length,length),false,mod)
	draw_set_transform(Vector2.ZERO)

func diamond(p,r,color,fill=false):
	var pts=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r,p+Vector2.UP*r])
	if fill: draw_colored_polygon(pts,color)
	else: draw_polyline(pts,color,2,true)

func select_view():
	draw_rect(SCREEN,INK)
	for i in 42:
		draw_line(Vector2(i*36,0),Vector2(i*36-220,720),Color("141a24"),1)
	glow(Vector2(212,180),470,Color(D.HEROES[selected][5]),0.12)
	diamond(Vector2(59,51),22,GOLD)
	diamond(Vector2(59,51),10,GOLD,true)
	rect(58,20,2,62,GOLD)
	label("余烬回廊",98,63,34,WHITE,true)
	label("A F T E R L I G H T",263,61,14,GOLD,true)
	label("选择出战角色",997,54,20,WHITE,true)
	label("01   /   03" if selected==0 else "0%d   /   03"%(selected+1),1144,54,17,GRAY,true)
	for i in 3:
		var h=D.HEROES[i]
		var x=36+409*i
		var on = selected==i
		var c=Color(h[5])
		var top = 95 if on else 105
		var col = WHITE if on else GRAY
		rect(x,top,390,463,INK)
		draw_texture_rect_region(team,Rect2(x,top,390,394),Rect2(i*512+3,0,506,511),Color.WHITE if on else Color(0.67,0.70,0.76))
		draw_texture_rect(shade,Rect2(x,top+241,390,154),false)
		rect(x,top+394,390,69,INK)
		rect(x+17,top+16,52,28,Color(INK,0.83))
		mid("0%d"%(i+1),x+43,top+36,16,c,true)
		label(h[0],x+22,top+363,36,WHITE,true)
		label(h[1],x+113,top+360,16,c,true)
		label(h[2]+"   /   "+h[3],x+23,top+395,17,col)
		icon(h[4],Vector2(x+335,top+355),3.3)
		rect(x+21,top+410,348,1,Color(c,0.32))
		label("生命   %d"%h[6],x+23,top+442,17,col,true)
		label("攻击   %d"%h[7],x+153,top+442,17,col,true)
		if on:
			rect(x+282,top+421,87,29,c)
			mid("已选择",x+325,top+442,16,INK,true)
		outline(x,top,390,463,c if on else Color("333945"),3 if on else 1)
	var current = D.HEROES[selected]
	for i in 3:
		var x=37+409*i
		var c=Color(current[5])
		rect(x,594,29,28,c)
		mid("UIO"[i],x+14,615,18,INK,true)
		var info=current[9][i]
		label(info[0],x+40,615,19,WHITE,true)
		label((str(info[1]).trim_suffix(".0")+" 秒")+("    /    终结技" if i==2 else ""),x+130,614,15,c)
		label(info[2],x,648,16,GRAY)
	rect(0,669,1280,51,Color("1c2430"))
	label("A / D    切换角色         M    声音"+("关" if muted else "开")+"         F11    全屏",38,702,17,WHITE)
	rect(1000,669,280,51,Color(current[5]))
	mid("ENTER     开始行动   ›",1140,702,20,INK,true)

func _draw():
	if state=="select":
		select_view()
		return
	arena()
	actors()
	hud()
	if state!="play":
		overlay()
	if message_time>0 and state in ["play","event","shop"]:
		var width = maxf(250,message.length()*18+56)
		var y = 152 if state=="play" else 578
		rect(640-width/2,y-25,width,37,Color(INK,0.92))
		mid(message,640,y,17,GOLD,true)

func arena():
	var t=D.THEMES[zone]
	var dark=Color(t[1])
	var slab=Color(t[2])
	var edge=Color(t[3])
	var light=Color(t[4])
	draw_rect(SCREEN,INK)
	rect(44,72,1192,582,dark.darkened(0.37))
	for j in 9:
		for i in 20:
			var x=80+i*56
			var y=120+j*56
			var k=absi(hash(Vector3i(i,j,room.layout)))%101
			var color = slab.lerp(dark,k*0.0017)
			rect(x,y,55,55,color.darkened(0.22))
			rect(x+1,y+1,54,52,color)
			rect(x+2,y+1,51,2,color.lightened(0.055))
			if k<8 and zone!=0:
				match zone:
					1,4:
						for a in 4:
							for b in 4:
								rect(x+5+a*10+b*2,y+19+b*4,5,4,edge.darkened(0.22))
					2:
						for a in 4:
							rect(x+7+9*a,y+23+sin(a*2)*10,9,6,light.darkened(0.51))
							rect(x+10+9*a,y+20+sin(a*2)*10,6,3,light.darkened(0.35))
					3,5:
						for a in 7:
							var xx=x+21+sin(a*1.7)*7
							rect(xx-2,y+4+a*7,14,9,dark)
							rect(xx,y+5+a*7,10,7,Color(light,0.52))
			elif k<12:
				rect(x+20,y+11,9,4,dark)
				rect(x+16,y+15,5,3,dark)
				rect(x+32,y+23,6,3,edge.darkened(0.23))
			elif k<24:
				for a in 4:
					rect(x+8,y+12+a*9,38,4,dark.lightened(0.044))
			elif k>89:
				for a in [5,46]:
					for b in [6,46]:
						rect(x+a,y+b,3,3,edge.darkened(0.17))
			elif k>82:
				for a in 5:
					rect(x+9+a*4,y+2+a*5,6,5,dark)
	for j in 3:
		outline(88+j*3,128+j*3,1104-j*6,488-j*6,Color(dark,0.27),3)
	# The inlaid floor mark and the architectural detail vary by zone.
	var faint=Color(edge,0.50)
	for r in [85,93]:
		draw_arc(CENTER,r,0,TAU,56,faint,2,true)
	for k in (zone+3):
		var a=TAU*k/(zone+3)
		var b=TAU*(k+1)/(zone+3)
		draw_line(CENTER+Vector2.from_angle(a)*78,CENTER+Vector2.from_angle(b)*78,faint,3,true)
	diamond(CENTER,38,faint)
	diamond(CENTER,26,faint,true)
	for i in 22:
		var x=46+i*54
		for y in [71,623]:
			rect(x,y,52,32,dark)
			rect(x+2,y,48,18,edge.darkened(0.21))
			rect(x+2,y,48,4,edge)
			rect(x+5,y+6,42,10,slab)
			if y==71:
				rect(x+2,91,48,24,slab.darkened(0.35))
				rect(x+4,92,44,4,dark)
				rect(x,115,54,5,dark.darkened(0.3))
	for x in [44,1200]:
		for i in 10:
			var y=77+i*56
			rect(x,y,36,54,dark)
			rect(x+3,y+2,30,48,edge.darkened(0.18))
			rect(x+6,y+6,24,44,slab)
			rect(x+9,y+12,18,32,slab.darkened(0.25))
	for x in [96,286,492,788,994,1184]:
		for y in [98,633]:
			rect(x-19,y-20,38,39,INK)
			rect(x-16,y-18,32,33,edge)
			rect(x-12,y-15,24,26,dark)
			rect(x-8,y-12,16,19,light.darkened(0.4))
			rect(x-5,y-9,10,13,light)
			rect(x-3,y-8,6,8,WHITE)
			glow(Vector2(x,y),96+sin(clock*4+x)*7,light,0.45)
	for x in [213,389,891,1067]:
		var deco=["mine","port","ivy","ice","fort","lava"][zone]
		var mirror=1 if x<640 else -1
		if zone==2 or zone==3:
			for i in 5:
				rect(x-16+i*9,110,5,8+((i+1)*17+x)%21,light.darkened(0.47))
		if zone==0 or zone==1:
			for i in 4:
				rect(x-4,72+i*6,7,4,INK)
		if zone==5:
			glow(Vector2(x,107),75+sin(clock*4+x)*13,light,0.5)
		icon(deco,Vector2(x,97+(3*sin(clock*4+x) if zone==5 else 0)),3,mirror)
	for x in [165,1115]:
		rect(x-28,83,56,54,dark)
		rect(x-23,83,46,50,light.darkened(0.56))
		rect(x-20,84,40,46,light.darkened(0.69))
		diamond(Vector2(x,105),13,light)
		label(str(zone+1),x-5,110,14,light,true)
	for i in 4:
		var neighbor=cell+Plan.DIRS[i]
		if neighbor not in plan: continue
		var p=DOORS[i]
		var c=room_color(plan[neighbor].kind) if room.cleared else RED
		draw_set_transform(p,i*PI/2.0)
		rect(-9,-54,40,108,INK)
		rect(-5,-49,34,98,c.darkened(0.64))
		for yy in [-51,44]:
			rect(-13,yy,44,8,edge)
			rect(-13,yy,19,5,c)
		if room.cleared:
			for j in 2:
				var xx=-24+j*13+sin(clock*5)*3
				draw_polyline(PackedVector2Array([Vector2(xx-7,-12),Vector2(xx+4,0),Vector2(xx-7,12)]),c,4)
		else:
			for a in 5: rect(-4,-41+a*18,28,6,edge)
			rect(-8,-6,32,12,c)
		draw_set_transform(Vector2.ZERO)
		glow(p,76,c,0.26)
		if room.cleared:
			var anchor=p-Vector2(Plan.DIRS[i])*56
			rect(anchor.x-24,anchor.y-13,48,25,Color(INK,0.86))
			mid(D.ROOMS[plan[neighbor].kind],anchor.x,anchor.y+6,15,c,true)
	for b in crates:
		shadow(b+Vector2(0,18),29)
		icon("crate",b-Vector2(0,16),3.2)
	if can_interact():
		var col=room_color(room.kind)
		glow(CENTER,130,col,0.34)
		if room.exit:
			col=MINT
			for n in 3:
				draw_arc(CENTER,48+n*8,clock+n*2,clock+n*2+4.7,40,col,3,true)
			diamond(CENTER,29+sin(clock*4)*5,col)
			diamond(CENTER,13,col,true)
		else:
			icon({"shop":"shop","treasure":"chest","event":"stone"}[room.kind],CENTER+Vector2(0,-24+sin(clock*3)*3),5)
		var prompt = ("结束行动" if depth==30 else "进入下一层") if room.exit else {"shop":"浏览商品","treasure":"开启宝箱","event":"调查遗迹"}[room.kind]
		rect(542,443,196,36,INK)
		mid(("E    " if nearby() else "靠近后按 E    ")+prompt,640,468,17,col,true)
	for i in 34:
		var p=Vector2(90+fmod(i*317+clock*10,1100),132+fposmod(i*179+clock*(-19 if zone!=3 else 23),479))
		rect(p.x,p.y,3,3,Color(light,0.48+sin(clock*2+i)*0.28))

func shadow(p,r):
	draw_set_transform(p,0,Vector2(1,0.32))
	draw_circle(Vector2.ZERO,r,Color("77080a11"))
	draw_set_transform(Vector2.ZERO)

func room_color(kind):
	return {"fight":WHITE,"elite":Color("d7a2ff"),"exit":MINT,"boss":RED,"shop":Color("6fbaff"),"event":Color("ed98f2"),"treasure":GOLD}[kind]

func actors():
	for w in warnings:
		var col=Color.SKY_BLUE if w.ice else RED
		draw_circle(w.p,w.r,Color(col,0.16))
		draw_arc(w.p,w.r,0,TAU,42,col,3)
		draw_circle(w.p,w.r*(1-w.time/w.life),Color(col,0.31))
	for e in enemies:
		var boss=e.boss>=0
		var elite=room.kind=="elite"
		var r=e.r
		var bob=sin(clock*(12 if e.walk else 4)+e.phase)
		var base=e.p+Vector2(0,r*0.9)
		shadow(base,r*1.32)
		if boss or elite:
			glow(e.p,r*2.45,RED if boss else Color.VIOLET,0.37)
		var key="boss"+str(e.boss) if boss else D.FOES[e.kind]
		var size=5.2 if boss else (3.9 if elite else 3.2)
		var p=base-Vector2(0,size*12+abs(bob)*4)
		if e.cd>0 and e.cd<0.25:
			p.y+=4
		if e.flash>0:
			p.x+=sin(e.flash*55)*4
		var modulate_foe = Color(2.4,1.8,1.8) if e.flash>0 else Color.WHITE
		if e.cd>0 and e.cd<0.28:
			modulate_foe=Color(1.8,1.15,0.85)
		icon(key,p,size,e.face,modulate_foe)
		if not boss:
			var y=e.p.y-47-(13 if elite else 0)
			rect(e.p.x-r-2,y-2,r*2+4,8,INK)
			rect(e.p.x-r,y,r*2*e.hp/e.max,4,RED if not elite else Color.VIOLET)
		if elite:
			var x=e.p.x
			var y=e.p.y-77
			rect(x-11,y,22,8,GOLD)
			for dx in [-11,-2,7]: rect(x+dx,y-5,5,6,GOLD)
		if e.cd<0.32 and e.cd>0:
			diamond(e.p+Vector2(0,-62 if not boss else -92),7,RED,true)
	if not enemies.is_empty():
		var target_e=nearest(player)
		if target_e!=null:
			var p=target_e.p
			for j in 4:
				var a=j*PI/2
				draw_arc(p,target_e.r+11,a+0.36,a+1.2,8,Color(WHITE,0.72),2,true)
	shadow(player+Vector2(0,19),30)
	var wobble=abs(sin(clock*12))*6 if walking else sin(clock*4)*1.6
	var offset=player-Vector2(0,23+wobble)
	var mod=Color(1,1,1,0.48) if hurt_time>0 and int(clock*14)%2==1 else Color.WHITE
	glow(player,64,tint,0.18)
	icon(hero[4],offset,3.6,facing,mod)
	diamond(player-Vector2(0,71+wobble),6,tint,true)
	var swing=clampf(attack_time*(1.0+stats[1])/hero[8],0.0,1.0)
	var weapon_angle=aim.angle()+(swing*(1.0-2.0*swing)*1.65 if selected==1 else 0.0)
	var hand=player+Vector2.from_angle(weapon_angle)*(26+sin(swing*PI)*11)
	draw_set_transform(hand,weapon_angle)
	if selected==1:
		rect(-11,-3,19,6,INK)
		rect(2,-9,5,18,GOLD)
		rect(7,-3,44,6,tint)
		rect(8,-3,41,3,WHITE)
		rect(51,-3,6,3,WHITE)
	elif selected==0:
		draw_arc(Vector2.ZERO,13,clock,clock+5.35,18,tint,3)
		diamond(Vector2.ZERO,8,tint,true)
		diamond(Vector2.ZERO,4,WHITE,true)
	else:
		rect(-6,-11,14,22,INK)
		rect(-3,-8,8,16,MINT)
		rect(-1,-5,4,10,WHITE)
	draw_set_transform(Vector2.ZERO)
	if bird_time>0: icon("bird",bird_pos(),2.5,facing)
	for b in bullets:
		var p=b.p
		var c=b.color
		var r=b.r
		glow(p,r*3.1,c,0.58)
		draw_line(p,p-b.v.normalized()*r*2.7,Color(c,0.62),r)
		draw_circle(p,r+2,INK if b.ally else Color("920f33"))
		draw_circle(p,r,c)
		draw_circle(p,r*0.47,WHITE)
	for effect in fx:
		var k=effect.time/effect.life
		var p=effect.p
		var c=Color(effect.color,minf(1,k*1.7))
		var r=effect.size
		var a=effect.angle
		match effect.kind:
			"num":
				mid(effect.text,p.x+1,p.y-42*(1-k)+2,r,Color(INK,c.a),true)
				mid(effect.text,p.x,p.y-42*(1-k),r,c,true)
			"arc":
				draw_arc(p,r*(1-k*0.32),a-1.69,a+1.69,30,c,10*k,true)
				draw_arc(p,r*(1-k*0.26),a-1.3,a+1.3,30,Color(WHITE,k),4,true)
			"ring":
				draw_arc(p,r*(1-k*k),0,TAU,48,c,6*k,true)
			"beam":
				draw_line(p,p+Vector2.UP*500,c,r*k)
				draw_line(p,p+Vector2.UP*500,Color(WHITE,k),r*k*0.48)
			"cut":
				draw_line(p+Vector2.from_angle(a)*r,p-Vector2.from_angle(a)*r,c,k*13)
			"burst":
				for i in 9:
					var pt=p+Vector2.from_angle(i*TAU/9)*(1-k)*r
					rect(pt.x,pt.y,7*k,7*k,c)
	if flash>0: draw_rect(SCREEN,Color(RED,flash))

func mini_map(origin,unit):
	var low=Vector2i.ZERO
	var high=Vector2i.ZERO
	for p in plan:
		low=low.min(p)
		high=high.max(p)
	var center=(Vector2(high)+Vector2(low))*0.5
	for p in plan:
		var loc=origin+(Vector2(p)-center)*unit
		for d in [Vector2i.DOWN,Vector2i.RIGHT]:
			if p+d in plan:
				draw_line(loc,loc+Vector2(d)*unit,Color("5c6879"),unit*0.19)
	for p in plan:
		var loc=origin+(Vector2(p)-center)*unit
		var c=room_color(plan[p].kind)
		if plan[p].cleared and plan[p].exit: c=MINT
		var visited=plan[p].seen and plan[p].cleared
		var size=unit*0.73
		if unit<20:
			rect(loc.x-size/2,loc.y-size/2,size,size,c.darkened(0.56) if visited else c)
			if p==cell: outline(loc.x-size/2-1,loc.y-size/2-1,size+2,size+2,GOLD,2)
		else:
			rect(loc.x-size/2,loc.y-size/2,size,size,Color("222937") if not visited else INK)
			outline(loc.x-size/2,loc.y-size/2,size,size,GOLD if p==cell else Color(c,0.55),3 if p==cell else 1)
			mid(D.ROOMS[plan[p].kind],loc.x,loc.y+5,14,c,true)
			if p==cell: diamond(loc-Vector2(0,size/2),5,GOLD,true)

func hud():
	rect(0,0,1280,70,INK)
	rect(0,650,1280,70,INK)
	icon(hero[4],Vector2(55,31),2.55)
	label(hero[0],100,28,19,tint,true)
	label("%d / %d"%[ceili(hp),int(max_hp)],179,28,17,WHITE,true)
	rect(100,39,228,13,Color("392131"))
	rect(100,39,228*hp/max_hp,13,RED)
	rect(100,39,228*hp/max_hp,3,Color("ffaba2"))
	for i in 9: rect(121+i*23,39,2,13,Color(INK,0.38))
	diamond(Vector2(375,35),10,GOLD,true)
	label(coins,397,42,21,GOLD,true)
	mid("%02d    /    %s    ·    %d / 5"%[zone+1,D.THEMES[zone][0],(depth-1)%5+1],640,31,21,WHITE,true)
	mid("第 %02d 层     ·     %s房     ·     探索 %d / %d"%[depth,D.ROOMS[room.kind],plan.values().filter(func(r):return r.seen).size(),plan.size()],640,56,15,GRAY)
	label("藏品  %02d"%inventory.size(),894,30,17,GOLD,true)
	label("TAB  地图 / 暂停",894,54,15,GRAY)
	mini_map(Vector2(1140,35),9)
	if room.kind=="boss" and not room.cleared:
		var width=536.0/enemies.size()
		for i in enemies.size():
			var e=enemies[i]
			var x=372+width*i
			rect(x,78,width-5,41,Color(INK,0.89))
			mid(D.BOSSES[e.boss]+("   ◆  狂暴" if e.hp<e.max*0.5 else ""),x+width/2,99,16,WHITE,true)
			rect(x+6,106,(width-17)*e.hp/e.max,7,RED)
	label("WASD   移动",36,681,17,WHITE,true)
	label("E   互动",36,704,15,GRAY)
	for i in 4:
		var x=208+i*229
		var col=tint if i<3 else GOLD
		var cd=skill_cd[i-1] if i>0 else attack_time
		var total=hero[9][i-1][1]/(1+stats[4]) if i>0 else hero[8]/(1+stats[1])
		rect(x,661,210,48,Color("202633"))
		rect(x,661,42,44,col if cd<=0 else Color("414957"))
		mid("JUIO"[i],x+21,691,21,INK if cd<=0 else WHITE,true)
		label(hero[3] if i==0 else hero[9][i-1][0],x+56,690,18,WHITE,true)
		var status="按住" if i==0 else ("%.1f s"%cd if cd>0 else ("终结技" if i==3 else "就绪"))
		mid(status,x+169,689,15,GRAY if cd>0 else col)
		rect(x,705,210*clampf(1-cd/total,0,1),4,col)
	mid("自动瞄准",1191,691,17,GRAY,true)

func overlay():
	draw_rect(SCREEN,Color(INK,0.86))
	if state=="pause":
		label("行动暂停",93,103,33,WHITE,true)
		label("第 %02d 层    /    %s"%[depth,D.THEMES[zone][0]],95,146,19,GOLD,true)
		mini_map(Vector2(329,366),60)
		label("当前角色    /    "+hero[0],660,109,23,tint,true)
		var lines=["攻击力   %.1f"%(hero[7]*(1+stats[0])),"攻速   +%d%%"%roundi(stats[1]*100),"技能伤害   +%d%%"%roundi(stats[6]*100),"技能充能   +%d%%"%roundi(stats[4]*100),"防御   %d"%stats[5],"移速   +%d%%"%roundi(stats[3]*100),"战后恢复   %d"%(2+stats[7]),"击败敌人   %d"%kills]
		for i in lines.size():
			label(lines[i],660+(i%2)*258,157+floori(i/2.0)*34,18,WHITE)
		label("持有藏品    /    %d"%inventory.size(),660,320,20,GOLD,true)
		var idx=0
		for id in D.ITEMS.size():
			if inventory.has(id):
				label(D.ITEMS[id][0]+"  × %d"%inventory.count(id),660+idx%2*254,357+floori(idx/2.0)*31,16,GOLD if id>=8 else WHITE)
				idx+=1
		mid("TAB / ESC    继续行动          M    声音"+("关" if muted else "开")+"          F11    全屏          R    放弃本局",640,663,18,GRAY)
	elif state in ["win","lost","abandon"]:
		var title={"win":"全域通关","lost":"行动终止","abandon":"确定放弃本局？"}[state]
		mid(title,640,297,46,GOLD if state=="win" else WHITE,true)
		mid("%s     /     第 %02d 层     /     击败 %d     /     藏品 %d     /     %02d:%02d"%[hero[0],depth,kills,inventory.size(),floori(run_time/60),int(run_time)%60],640,368,21,WHITE)
		mid("ENTER    放弃并返回选角           ESC    取消" if state=="abandon" else "ENTER    返回选角          R    再来一局",640,468,19,tint,true)
	else:
		var title="首领藏品"
		var subtitle="选择一件稀有藏品，随后前往出口"
		if state=="shop":
			title="行商驿站"
			subtitle="持有金币    %d"%coins
		elif state=="event":
			title=D.EVENTS[room.event][0]
			subtitle=D.EVENTS[room.event][1]
		mid(title,640,171,36,WHITE,true)
		mid(subtitle,640,215,19,GRAY)
		for i in 3:
			var x=129+i*348
			var c=GOLD if choice==i else GRAY
			var info
			var bottom=""
			if state=="shop":
				var id=room.stock[i]
				info=D.ITEMS[id] if id>=0 else (["急救包","恢复 40% 生命"] if id==-1 else ["已售出",""])
				bottom="%d 金币"%[30,30,12][i] if id!=-2 else ""
			elif state=="event":
				info=D.EVENTS[room.event][i+2]
				bottom="选择 0%d"%(i+1)
			else:
				info=D.ITEMS[options[i]]
				bottom="稀有"
			rect(x,260,326,246,Color("282932") if choice==i else Color("171d28"))
			outline(x,260,326,246,c,3 if choice==i else 1)
			diamond(Vector2(x+163,311),22,c)
			diamond(Vector2(x+163,311),9,c,true)
			mid(info[0],x+163,375,24,WHITE,true)
			mid(info[1],x+163,416,17,WHITE)
			mid(bottom,x+163,473,17,c,true)
		mid("A / D    切换          E / ENTER    确认"+("          ESC    返回" if state!="reward" else ""),640,640,18,WHITE)
