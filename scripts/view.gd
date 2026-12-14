extends "res://scripts/game.gd"

const VFX=preload("res://scripts/pixel_fx.gd")
const PATRIOT=preload("res://art/pixel/enemies/patriot.png")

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

func _draw():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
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

const DISTRICTS=preload("res://art/arenas/districts.png")
const LEADERS_A=preload("res://art/pixel/enemies/leaders_a.png")
const LEADERS_B=preload("res://art/pixel/enemies/leaders_b.png")

func arena():
	var t=D.THEMES[zone]
	var edge=Color(t[3])
	var light=Color(t[4])
	draw_rect(SCREEN,INK)
	var source=Rect2(724*(zone%2)+2,362*floori(zone/2.0)+2,720,358)
	draw_texture_rect_region(DISTRICTS,Rect2(44,70,1192,580),source)
	# Keep the playable boundary legible on bright and dark tiles.
	outline(80,120,1120,504,Color(INK,0.55),3)
	outline(81,121,1118,502,Color(light,0.27),1)
	for x in [81,1184]:
		for y in [121,621]:rect(x,y,16,3,light)
	for j in 24:
		var px=85+fposmod(j*307+room.layout*253+sin(clock+j)*14,1106)
		var py=124+fposmod(j*181+clock*(36+j%8)*(1 if zone in [1,3] else -1),495)
		if zone==1:draw_line(Vector2(px,py),Vector2(px-3,py+12),Color("4490dfff"),2)
		elif zone==3:rect(px,py,3,3,Color(WHITE,0.55))
		elif zone in [0,4,5]:rect(px,py,3,4,Color(light,0.3+0.2*sin(clock+j)))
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

const WALK_SHEETS = [
	preload("res://art/pixel/animations/amiya.png"),
	preload("res://art/pixel/animations/chen.png"),
	preload("res://art/pixel/animations/kaltsit.png")
]
# Source coordinates of the ground under the torso. Hair and tails are asymmetric.
const PIVOTS = [
	[Vector2(230,435),Vector2(677,435),Vector2(1120,435),Vector2(1565,435),
	Vector2(226,872),Vector2(656,872),Vector2(1088,872),Vector2(1512,872)],
	[Vector2(251,416),Vector2(697,416),Vector2(1141,416),Vector2(1584,416),
	Vector2(247,865),Vector2(690,865),Vector2(1112,865),Vector2(1555,865)],
	[Vector2(226,414),Vector2(671,414),Vector2(1113,414),Vector2(1559,414),
	Vector2(226,860),Vector2(655,860),Vector2(1088,860),Vector2(1525,860)]
]
const HEIGHTS = [432.0,410.0,405.0]

func draw_operator(i,feet,height,face,mod,idle_lift):
	var frame=motion.frame()
	var scale_px=height/HEIGHTS[i]
	var pivot=PIVOTS[i][frame]
	var extent=Vector2(384,435 if i==0 else 414)
	var source=Rect2(pivot-Vector2(extent.x/2,extent.y),extent)
	var lift=idle_lift if frame==motion.IDLE else 0.0
	draw_set_transform((feet-Vector2(0,lift)).round(),0,Vector2(face,1))
	draw_texture_rect_region(WALK_SHEETS[i],Rect2((source.position-pivot)*scale_px,source.size*scale_px),source,mod)
	draw_set_transform(Vector2.ZERO)

const MON_SHEET = preload("res://art/pixel/mon3tr.png")
const MON_FRAMES = [Rect2(25,65,674,588),Rect2(734,48,696,515),Rect2(1450,112,722,602)]

const MON_EYES=[Vector2(494,382),Vector2(1188,337),Vector2(1916,419)]

func mon_pose():
	var p=mon.p
	var age=CLAW_PERIOD-mon.cd
	var raising=mon.raise>0.0
	var striking=age<0.15 and not mon.swipe.is_zero_approx()
	var frame=1 if raising else (2 if striking else 0)
	var dive=(1.0-smoothstep(0.04,0.26,age)) if not mon.swipe.is_zero_approx() else 0.0
	var drift=sin(clock*4.4)
	var direction=mon.swipe
	var face=mon.face
	if striking and absf(direction.x)>0.025:face=signf(direction.x)
	var center=p+Vector2(0,-49+drift*5)-Vector2(5*face,10)*mon.raise/CLAW_RAISE
	# Swing the leading hook toward the target, including above and below.
	var swing=Vector2(12*direction.x-25*face*(1-absf(direction.x)),11+direction.y*21)
	swing-=direction*clampf(63-mon.span,0,36)
	center+=swing*dive
	var angle=(0.045*sin(clock*4.4+0.7)+dive*direction.y*0.95)*face
	var eye=(MON_EYES[frame]-MON_FRAMES[frame].get_center())*0.178
	eye.x*=face
	return {"frame":frame,"center":center,"eye":center+eye.rotated(angle),"angle":angle,"face":face,"radius":32+drift*2+dive*7}

func _physics_process(dt):
	super(dt)
	if state=="play" and not mon.is_empty() and buffs[2]>0:
		eye_history.push_front(mon_pose().eye)
		if eye_history.size()>11:eye_history.pop_back()

func draw_mon():
	var p=mon.p
	var pose=mon_pose()
	var center=pose.center
	var face=pose.face
	var angle=pose.angle
	var source=MON_FRAMES[pose.frame]
	var size=source.size*0.178
	var strong=buffs[2]>0
	var col=VFX.RUBY if strong else VFX.SUN
	shadow(p+Vector2(0,27),pose.radius)
	glow(center,94,col,0.29)
	if strong:VFX.mist(self,center,face)
	if buffs[1]>0:VFX.aura(self,center,false)
	draw_set_transform(center.round(),angle,Vector2(face,1))
	draw_texture_rect_region(MON_SHEET,Rect2(-size/2,size),source,Color(2,1.4,1.4) if mon.immune>0.34 else Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	if buffs[1]>0:VFX.aura(self,center,true)
	if strong:VFX.eye(self,pose.eye,face)
	var label_y=clampf(p.y+43,140,614)
	rect(p.x-36,label_y,72,7,INK)
	rect(p.x-35,label_y+1,70.0*mon.hp/D.MON_HP,5,col)

# Source rectangles follow silhouette boundaries, not mathematical cell centres.
const SQUADS=[
	[Rect2(69,87,318,302),Rect2(459,55,330,334),Rect2(885,61,298,328),Rect2(47,444,357,349),Rect2(442,519,354,255),Rect2(850,451,371,342),Rect2(32,915,370,270),Rect2(440,858,380,327),Rect2(852,857,368,328)],
	[Rect2(57,65,330,322),Rect2(450,54,331,333),Rect2(868,65,344,322),Rect2(36,459,331,317),Rect2(427,532,370,235),Rect2(880,459,353,317),Rect2(25,914,354,267),Rect2(436,858,382,323),Rect2(855,870,314,311)],
	[Rect2(40,43,340,341),Rect2(463,44,345,340),Rect2(872,40,317,344),Rect2(45,436,360,340),Rect2(445,421,328,355),Rect2(868,436,334,340),Rect2(32,828,408,352),Rect2(446,828,383,352),Rect2(844,828,400,352)],
	[Rect2(55,96,436,365),Rect2(582,64,415,397),Rect2(1110,59,337,402),Rect2(65,562,434,393),Rect2(559,638,423,303),Rect2(1062,563,444,392)],
	[Rect2(38,74,371,298),Rect2(486,53,341,319),Rect2(885,39,336,333),Rect2(41,447,369,339),Rect2(452,452,369,334),Rect2(909,452,309,334),Rect2(35,849,368,358),Rect2(434,865,395,342),Rect2(852,852,382,355)],
	[Rect2(70,91,430,348),Rect2(575,64,423,375),Rect2(1117,67,323,378),Rect2(67,543,374,419),Rect2(562,539,445,423),Rect2(1104,545,360,417)]
]
const BOSS_RECTS=[
	[Rect2(15,6,312,350),Rect2(365,6,325,350),Rect2(703,6,383,350)],
	[Rect2(53,370,259,344),Rect2(373,370,285,344),Rect2(691,370,395,344)],
	[Rect2(35,723,252,345),Rect2(365,723,295,345),Rect2(674,723,412,345)],
	[Rect2(39,1081,253,353),Rect2(360,1081,290,353),Rect2(685,1081,401,353)],
	[Rect2(40,0,301,403),Rect2(449,0,309,403),Rect2(836,0,418,403)],
	[Rect2(74,24,528,651),Rect2(702,24,571,651),Rect2(1380,24,729,651)],
	[Rect2(23,840,313,375),Rect2(407,840,334,375),Rect2(802,840,452,375)]
]
const BOSS_X=[[178,532,838],[174,505,827],[158,505,802],[167,497,818],[192,607,1000],[355,988,1710],[196,586,1017]]

func enemy_sprite(e,foot,bob,mod):
	var boss=e.boss>=0
	var striking=e.pose>0
	var frame=0
	var direction=e.face
	var dest
	var source
	var sheet
	if boss:
		frame=2 if striking else (1 if e.cd<0.29 or (e.walk and bob>0.1) else 0)
		if e.boss==5:
			for w in warnings:
				if w.get("type","")=="直投":
					frame=1 if w.time>0.12 else 2
					direction=1 if w.dir.x>0 else -1
		if e.stun>0:frame=0
		source=BOSS_RECTS[e.boss][frame]
		sheet=PATRIOT if e.boss==5 else (LEADERS_A if e.boss<4 else LEADERS_B)
		var ratio=[106,106,104,100,118,132,114][e.boss]/source.size.y
		dest=Rect2(Vector2(source.position.x-BOSS_X[e.boss][frame],-source.size.y)*ratio,source.size*ratio)
	else:
		sheet=pics["squad"+str(zone)]
		source=SQUADS[zone][e.skin]
		var height=78 if room.kind=="elite" else 64
		var ratio=height/maxf(source.size.y,source.size.x*0.74)
		var size=source.size*ratio
		dest=Rect2(Vector2(-size.x/2,-size.y),size)
	var wind=clampf((0.23-e.cd)/0.23,0,1)
	var lunge=sin(PI*e.pose/(0.33 if boss else 0.21))
	var tilt=0.0 if boss else 0.055*bob-wind*0.1+lunge*0.18
	var pivot=foot+Vector2(direction*(lunge*9-wind*4),-absf(bob)*(4 if e.walk else 1.5))
	if e.flash>0:pivot.x+=sin(e.flash*55)*4
	draw_set_transform(pivot.round(),tilt*direction,Vector2(direction,1))
	draw_texture_rect_region(sheet,dest,source,mod)
	draw_set_transform(Vector2.ZERO)
	if e.boss==5:
		var throwing=warnings.any(func(w):return w.get("type","")=="投枪")
		var flying=bullets.any(func(b):return b.style=="javelin")
		var embedded=fx.any(func(f):return f.kind=="spear")
		if not throwing and not flying and not embedded:
			var grip=[Vector2(38,-48),Vector2(47,-76),Vector2(68,-61)][frame]
			var a=[-1.49,-1.09,-0.12][frame]
			var base=pivot+Vector2(grip.x*direction,grip.y)
			var axis=Vector2(cos(a)*direction,sin(a))
			VFX.black_spear(self,base+axis*92,axis.angle())


func actors():
	for effect in fx:
		if effect.kind=="frost":
			var alpha=minf(effect.time,1.0)
			draw_circle(effect.p,effect.size,Color(Leaders.ICE,0.23*alpha))
			for j in 6:
				var radial=Vector2.from_angle(j*TAU/6)
				draw_line(effect.p,effect.p+radial*effect.size,Color(Leaders.ICE,0.6*alpha),3)
				diamond(effect.p+radial*effect.size*0.74,6,Color(WHITE,0.65*alpha))
	for w in warnings:
		var kind=w.get("type","")
		if kind=="直投" or (kind=="投枪" and w.life-w.time<0.36):continue
		var col=Leaders.ICE if w.ice else (Leaders.VIOLET if kind=="紫箭" else RED)
		if kind=="紫箭":
			draw_line(w.source,w.p,Color(col,0.52),4,true)
			diamond(w.p,w.r*0.54,col)
		draw_circle(w.p,w.r,Color(col,0.16))
		draw_arc(w.p,w.r,0,TAU,42,col,3)
		var fraction=(w.life-w.time-0.36)/(w.life-0.36) if kind=="投枪" else 1.0-w.time/w.life
		draw_circle(w.p,w.r*clampf(fraction,0,1),Color(col,0.31))
		if kind!="" and kind!="ice":
			var caption=("C4   %.1f"%maxf(w.time,0.0)) if kind=="C4" else kind
			var top=w.p.y-103 if w.p.y>219 else w.p.y+38
			rect(w.p.x-33,top,66,23,Color(INK,0.9))
			mid(caption,w.p.x,top+17,15,GOLD if kind=="C4" and w.time>1.05 else WHITE,true)
	for e in enemies:
		var boss=e.boss>=0
		var elite=room.kind=="elite"
		var r=e.r
		var bob=sin(clock*(12 if e.walk else 4)+e.phase)
		var base=e.p+Vector2(0,r*0.9)
		shadow(base,r*1.32)
		if boss or elite:
			glow(e.p,r*2.45,RED if boss else Color.VIOLET,0.37)
		var modulate_foe = Color(2.4,1.8,1.8) if e.flash>0 else Color.WHITE
		if e.cd>0 and e.cd<0.28:
			modulate_foe=Color(1.8,1.15,0.85)
		enemy_sprite(e,base,bob,modulate_foe)
		if not boss:
			var y=e.p.y-47-(13 if elite else 0)
			rect(e.p.x-r-2,y-2,r*2+4,8,INK)
			rect(e.p.x-r,y,r*2*e.hp/e.max,4,RED if not elite else Color.VIOLET)
		if elite:
			var x=e.p.x
			var y=e.p.y-77
			rect(x-11,y,22,8,GOLD)
			for dx in [-11,-2,7]: rect(x+dx,y-5,5,6,GOLD)
		if e.stun>0:
			var top=e.p-Vector2(0,69 if not boss else 99)
			for j in 3:
				var a=clock*5+j*TAU/3.0
				diamond(top+Vector2(19*cos(a),7*sin(a)),5,GOLD,true)
			mid("%.1f"%e.stun,top.x,top.y-11,14,GOLD,true)
		elif e.cd<0.32 and e.cd>0:
			diamond(e.p+Vector2(0,-62 if not boss else -92),7,RED,true)
	if not enemies.is_empty():
		var target_e=nearest(player)
		if target_e!=null:
			var p=target_e.p
			for j in 4:
				var a=j*PI/2
				draw_arc(p,target_e.r+11,a+0.36,a+1.2,8,Color(WHITE,0.72),2,true)
	for w in warnings:
		if w.get("type","") in ["投枪","直投"]:VFX.telegraph(self,w)
	if not mon.is_empty():draw_mon()
	shadow(player+Vector2(0,19),30)
	var wobble=sin(clock*4)*1.6 if motion.frame()==motion.IDLE else 0.0
	var direction=motion.direction if motion.phase<1.0 else aim
	var face=signf(direction.x) if absf(direction.x)>0.025 else facing
	var offset=player-Vector2(0,22+wobble)
	var mod=Color(1,1,1,0.48) if hurt_time>0 and int(clock*14)%2==1 else Color.WHITE
	glow(player,64,tint,0.18)
	var arts=selected==0 and (buffs[0]>0 or buffs[2]>0 or amiya_cast>0)
	if arts:VFX.sigil(self,offset)
	draw_operator(selected,player+Vector2(0,19),84.0,face,mod,wobble)
	diamond(player-Vector2(0,78+wobble),6,tint,true)
	if shield:
		draw_circle(offset,50,Color(WHITE,0.09))
		draw_arc(offset,50,0,TAU,64,Color.WHITE,3,true)
		draw_arc(offset,54,clock*2,clock*2+2.2,30,Color.WHITE,2,true)
	if arts:VFX.lightning(self,offset)
	if player_stun>0:
		for j in 4:
			var angle=clock*6+j*PI*0.5
			VFX.spark(self,player+Vector2(24*cos(angle),-73+7*sin(angle)),5,GOLD)
		mid("眩晕 %.1f"%player_stun,player.x,player.y-93,16,GOLD,true)
	var weapon_angle=direction.angle()
	if selected==1:weapon_angle+=motion.blade_angle()*face
	var hand=player+Vector2.from_angle(weapon_angle)*(26+motion.extension())
	if selected==1 and motion.phase<1.0:
		# Keep the hilt between the two hands throughout the cut.
		var grip=Vector2(12,-10).lerp(Vector2(24,-15),smoothstep(0,0.21,motion.phase))
		grip=grip.lerp(Vector2(13,2),smoothstep(0.51,0.7,motion.phase))
		hand=(player+Vector2(grip.x*face,grip.y)).lerp(hand,smoothstep(0.8,1,motion.phase))
	draw_set_transform(hand,weapon_angle)
	if selected==1:
		draw_texture_rect(VFX.RED_BLADE,Rect2(-14,-6,75,12),false)
	elif selected==0:
		draw_arc(Vector2.ZERO,13,clock,clock+5.35,18,tint,3)
		diamond(Vector2.ZERO,8,tint,true)
		diamond(Vector2.ZERO,4,WHITE,true)
	else:
		draw_set_transform(Vector2.ZERO)
		var floating=hand+Vector2(0,-11+sin(clock*4)*3)
		glow(floating,29,MON_GREEN,0.36)
		VFX.stamp(self,VFX.CRYSTAL,floating,Vector2(18,38),0.1*sin(clock*3))
	draw_set_transform(Vector2.ZERO)
	for b in bullets:
		if b.style!="":
			VFX.projectile(self,b)
			continue
		var p=b.p
		var c=b.color
		var r=b.r
		glow(p,r*3.1,c,0.58)
		draw_line(p,p-b.v.normalized()*r*2.7,Color(c,0.62),r)
		draw_circle(p,r+2,INK if b.ally else Color("920f33"))
		draw_circle(p,r,c)
		if b.orb:
			draw_circle(p,r-2,Color("200817"))
			draw_arc(p,r*0.62,clock*8,clock*8+4.2,16,Color("e9003e"),2)
			draw_circle(p,2,RED)
		else:draw_circle(p,r*0.47,WHITE)
	for effect in fx:
		var k=effect.time/effect.life
		var p=effect.p
		var c=Color(effect.color,minf(1,k*1.7))
		var r=effect.size
		var a=effect.angle
		match effect.kind:
			"num","skill":
				mid(effect.text,p.x+1,p.y-42*(1-k)+2,r,Color(INK,c.a),true)
				mid(effect.text,p.x,p.y-42*(1-k),r,c,true)
			"heal":
				draw_line(effect.source,p,c,k*8,true)
				draw_arc(p,r,0,TAU,36,c,3,true)
				for j in 3:
					var point=p+Vector2((j-1)*27,-64*(1-k)-15)
					rect(point.x-7,point.y-2,14,4,c)
					rect(point.x-2,point.y-7,4,14,c)
			"spear","impact","quake":VFX.strike_ground(self,effect,k)
			"shatter","inferno":VFX.eruption(self,effect,k)
			"medkit":shop_icon(-1,p-Vector2(0,(1-k)*44),r)
			"sweep":
				draw_arc(p,r*(1-k*0.26),a-BASIC_HALF_ANGLE,a+BASIC_HALF_ANGLE,30,c,8*k,true)
				draw_arc(p,r*(1-k*0.21),a-BASIC_HALF_ANGLE,a+BASIC_HALF_ANGLE,30,Color(WHITE,k),3,true)
			"ballista":
				draw_circle(p,r,INK)
				diamond(p,r,c)
				draw_arc(p,14,-1.4,1.4,12,c,3,true)
			"claw":
				# Three tapered scratches travel across the enemy, mirrored for a left swipe.
				var side=1 if cos(a)>=0 else -1
				draw_set_transform(p+Vector2.UP*12,a,Vector2(1,side))
				for j in [-1,0,1]:
					var x=j*11
					var end=lerpf(7,38,smoothstep(0,0.52,1-k))
					var edge=PackedVector2Array([Vector2(x-12,-r*k),Vector2(x+4,-16*k),
						Vector2(x+10,3),Vector2(x+15,end),Vector2(x+2,6),Vector2(x-2,-10*k)])
					draw_colored_polygon(edge,c)
					draw_line(Vector2(x-5,-r*k*0.68),Vector2(x+12,end*0.86),Color(WHITE,k),3*k,true)
				draw_set_transform(Vector2.ZERO)
			"arc":
				draw_arc(p,r*(1-k*0.32),a-1.69,a+1.69,30,c,10*k,true)
				draw_arc(p,r*(1-k*0.26),a-1.3,a+1.3,30,Color(WHITE,k),4,true)
			"ring":
				draw_arc(p,r*(1-k*k),0,TAU,48,c,6*k,true)
			"lane","cut","finisher":VFX.blade(self,effect,k)
			"beam":
				draw_line(p,p+Vector2.UP*500,c,r*k)
				draw_line(p,p+Vector2.UP*500,Color(WHITE,k),r*k*0.48)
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
	label(hero[0],92,26,18,tint,true)
	label("生命 %d/%d"%[hp,max_hp],91,54,15,RED,true)
	label("护甲 %d/%d"%[armor,max_armor],183,54,15,Color.SKY_BLUE,true)
	if shield:label("护盾",293,54,15,WHITE,true)
	for i in max_hp:
		rect(166+i*14,14,11,13,RED if i<hp else Color("502d3c"))
	var ax=173+14*max_hp
	for i in max_armor:
		rect(ax+i*12,14,9,13,Color.SKY_BLUE if i<armor else Color("32435e"))
	if armor<max_armor:
		var advance=clampf(1-armor_wait/(ARMOR_STEP/(1+stats[5])),0,1)
		rect(ax+armor*12,27-13*advance,9,13*advance,MINT)
	diamond(Vector2(375,35),10,GOLD,true)
	label(coins,397,42,21,GOLD,true)
	mid("%02d    /    %s    ·    %d / 5"%[zone+1,D.THEMES[zone][0],(depth-1)%5+1],630,31,18,WHITE,true)
	mid("第 %02d 层     ·     %s房     ·     探索 %d / %d"%[depth,D.ROOMS[room.kind],plan.values().filter(func(r):return r.seen).size(),plan.size()],640,56,15,GRAY)
	if not mon.is_empty():
		mid("Mon3tr",826,29,15,MON_GREEN,true)
		mid("%d / 50"%mon.hp,826,54,16,WHITE,true)
	label("藏品  %02d"%inventory.size(),894,30,17,GOLD,true)
	label("TAB  地图 / 暂停",894,54,15,GRAY)
	mini_map(Vector2(1140,35),9)
	if room.kind=="boss" and not room.cleared:
		var width=536.0/enemies.size()
		for i in enemies.size():
			var e=enemies[i]
			var x=372+width*i
			rect(x,78,width-5,41,Color(INK,0.89))
			mid(D.BOSSES[e.boss]+("   ◆  "+D.PHASES[e.boss] if e.second else ""),x+width/2,99,16,WHITE,true)
			rect(x+6,106,(width-17)*e.hp/e.max,7,RED)
	label("WASD  移动",27,680,16,WHITE,true)
	label("E  互动",27,703,15,GRAY)
	for i in 4:
		var x=151+i*276
		var col=tint if i<3 else GOLD
		var cd=skill_cd[i-1] if i>0 else attack_time
		var total=hero[9][i-1][1]/(1+stats[4]) if i>0 else hero[8]/attack_rate()
		var charged=i==1 and selected==1
		var ready=sheath_hits==5 if charged else cd<=0
		var progress=sheath_hits/5.0 if charged else clampf(1-cd/total,0,1)
		var status="按住" if i==0 else ("%.1f 秒"%cd if cd>0 else "就绪")
		if charged:status="就绪" if ready else "%d / 5"%sheath_hits
		rect(x,661,262,48,Color("202633"))
		rect(x,661,42,44,col if ready else Color("414957"))
		mid("JUIO"[i],x+21,691,21,INK if ready else WHITE,true)
		label(hero[3] if i==0 else hero[9][i-1][0],x+52,690,17,WHITE,true)
		label(status,x+182,689,15,col if ready else GRAY,true,68,HORIZONTAL_ALIGNMENT_RIGHT)
		rect(x,705,262*progress,4,col)
		if i>0 and buffs[i-1]>0:
			rect(x+25,625,212,25,Color(INK,0.92))
			var active_text="生效中  %.1f 秒"%buffs[i-1]
			if selected==2 and mon.is_empty():
				active_text="攻速提升  %.1f 秒"%buffs[i-1] if i==2 else "Mon3tr 已退场"
			mid(active_text,x+131,643,15,col,true)

const CATALOG=preload("res://art/items/catalog.png")
func shop_icon(id,pos,width=78.0):
	var box=Rect2(pos-Vector2.ONE*width/2,Vector2.ONE*width)
	if id==-2:
		draw_line(pos-Vector2(13,0),pos+Vector2(-3,11),GRAY,4)
		draw_line(pos+Vector2(-3,11),pos+Vector2(17,-12),GRAY,4)
	elif item_icons.has(id):
		draw_texture_rect(item_icons[id],box,false)
	else:
		var cell=15 if id==-1 else id
		var cols=[4,322,616,935,1249]
		var rows=[9,319,621,908,1213]
		var col=cell%4
		var row=floori(cell/4.0)
		var source=Rect2(cols[col],rows[row],cols[col+1]-cols[col],rows[row+1]-rows[row])
		draw_texture_rect_region(CATALOG,box,source)

func overlay():
	draw_rect(SCREEN,Color(INK,0.86))
	if state=="pause":
		label("行动暂停",93,103,33,WHITE,true)
		label("第 %02d 层    /    %s"%[depth,D.THEMES[zone][0]],95,146,19,GOLD,true)
		mini_map(Vector2(329,366),60)
		mid("继续游戏将还原到本层入口，放弃将删除存档" if not checkpoint.failed else "存档写入失败，关闭游戏后可能丢失进度",640,620,17,GOLD)
		label("当前角色    /    "+hero[0],660,109,23,tint,true)
		var lines=["攻击力   %.1f"%attack_power(),"攻速   +%d%%"%roundi((attack_rate()-1)*100),"技能伤害   +%d%%"%roundi(stats[6]*100),"技能充能   +%d%%"%roundi(stats[4]*100),"护甲回复   +%d%%"%roundi(stats[5]*100),"移速   +%d%%"%roundi(stats[3]*100),"穿透   %d%%"%roundi(penetration()*100),"击败敌人   %d"%kills]
		for i in lines.size():
			label(lines[i],660+(i%2)*258,157+floori(i/2.0)*34,18,WHITE)
		label("持有藏品    /    %d"%inventory.size(),660,320,20,GOLD,true)
		var idx=0
		for id in D.ITEMS.size():
			if inventory.has(id):
				label(D.ITEMS[id][0]+"  × %d"%inventory.count(id),660+idx%2*254,357+floori(idx/2.0)*31,16,GOLD if id>=8 else WHITE)
				idx+=1
		mid("TAB / ESC    继续行动        Q    返回标题（保留入层存档）        M    声音"+("关" if muted else "开")+"          F11    全屏          R    放弃本局",640,663,18,GRAY)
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
				info=D.ITEMS[id] if id>=0 else (["急救包","恢复 2 点生命"] if id==-1 else ["已售出",""])
				bottom="%d 金币"%shop_price(i) if id!=-2 else ""
			elif state=="event":
				info=D.EVENTS[room.event][i+2]
				bottom="选择 0%d"%(i+1)
			else:
				info=D.ITEMS[options[i]]
				bottom="稀有"
			rect(x,260,326,246,Color("282932") if choice==i else Color("171d28"))
			outline(x,260,326,246,c,3 if choice==i else 1)
			if state=="event":
				diamond(Vector2(x+163,311),22,c)
				diamond(Vector2(x+163,311),9,c,true)
			else:
				var icon_id=room.stock[i] if state=="shop" else options[i]
				if icon_id!=-2:glow(Vector2(x+163,311),71,c,0.25)
				shop_icon(icon_id,Vector2(x+163,311))
			mid(info[0],x+163,375,24,WHITE,true)
			mid(info[1],x+163,416,17,WHITE)
			mid(bottom,x+163,473,17,c,true)
		mid("A / D    切换          E / ENTER    确认"+("          ESC    返回" if state!="reward" else ""),640,640,18,WHITE)
