extends RefCounted

const T=preload("res://scripts/touch_controls.gd")
const ACTION_LABELS=["普攻","技能一","技能二","技能三","闪避"]
const ATTACK_SIZE=40
const READY_SIZE=23
const TIMER_LABEL_SIZE=18
const HELP_BACK=Rect2(500,602,280,70)
const DARK=Color("091321")
const EDGE=Color("d6e6f8")
const BLUE=Color("91dfff")
const ACTIVE=Color("79ffd3")
const AMBER=Color("ffc365")

static func margins(g):
	var room=g.touch.margin
	if room==Vector2.ZERO:return
	g.draw_rect(Rect2(-room,g.SCREEN.size+room*2),DARK)
	for side in [-1,1]:
		if room.x>0:
			var x=640+side*640
			g.glow(Vector2(x,529),376,BLUE,0.065)
			g.rect(x,0,1,720,Color(EDGE,0.18))
		if room.y>0:
			var y=360+side*360
			g.glow(Vector2(640,y),468,BLUE,0.055)
			g.rect(0,y,1280,1,Color(EDGE,0.18))

static func stick(g,preview=null):
	var controls=g.touch if preview==null else preview
	var deck=g.state=="deck" and preview==null
	var anchor=controls.base(deck)
	var alpha=controls.opacity[T.MOVE]/100.0
	g.draw_set_transform(anchor,0,Vector2.ONE*controls.scale_at(T.MOVE))
	var p=Vector2.ZERO
	var r=T.DECK_RADIUS if deck else T.BASE_RADIUS
	var knob=g.touch.knob*(r/T.BASE_RADIUS) if preview==null else Vector2.ZERO
	var down=preview==null and g.touch.stick_id!=T.NONE
	var color=BLUE if down else EDGE
	var actor=(g.deck_pos-Vector2(0,60)) if deck else (g.player-Vector2(0,22))
	var real_r=controls.radius_at(T.MOVE,deck)
	var opacity=alpha if preview!=null else alpha*lerpf(0.18,1.0,smoothstep(real_r,real_r+55,actor.distance_to(anchor)))
	g.draw_circle(p,r,Color(DARK,0.40*opacity),true,-1,true)
	g.draw_arc(p,r,0,TAU,88,Color(color,0.42*alpha),2,true)
	g.draw_arc(p,r-7,0,TAU,88,Color(color,0.18*alpha),1.5,true)
	g.draw_arc(p,r*0.54,0,TAU,56,Color(color,0.18*alpha),1.5,true)
	for i in 4:
		var angle=i*PI/2
		var dir=Vector2.from_angle(angle)
		var normal=dir.orthogonal()
		var lit=g.touch.move.dot(dir)>0.35
		var tip=p+dir*(r-14)
		var edge=tip-dir*10
		g.draw_arc(p,r-1,angle-0.26,angle+0.26,10,Color(color,alpha if lit else 0.68*alpha),3,true)
		g.draw_polyline(PackedVector2Array([edge-normal*10,tip,edge+normal*10]),Color(color,alpha if lit else 0.78*alpha),3.0,true)
	if down:
		g.draw_line(p,knob,Color(color,0.23*alpha),22,true)
		g.glow(knob,61,color,0.27*opacity)
	g.draw_circle(knob,36,Color(DARK,0.69*opacity),true,-1,true)
	g.draw_circle(knob,33,Color(color,(0.32 if down else 0.18)*opacity),true,-1,true)
	g.draw_arc(knob,33,0,TAU,48,Color(color,0.90*alpha),2.5,true)
	g.draw_arc(knob,28,-2.46,-0.68,24,Color(color,0.39*alpha),2,true)
	g.diamond(knob,6,Color(color,0.9*alpha),true)
	g.draw_set_transform(Vector2.ZERO)

static func time_text(left:float) -> String:
	# Round up so no button reads 0.0 before the action really unlocks.
	return "%.1f"%(maxf(1.0,ceilf(left*10.0-0.00001))/10.0)

static func action(g,i:int,preview=null):
	var controls=g.touch if preview==null else preview
	var anchor=controls.center_at(i)
	var alpha=controls.opacity[i]/100.0
	g.draw_set_transform(anchor,0,Vector2.ONE*controls.scale_at(i))
	var p=Vector2.ZERO
	var r=T.RADII[i]
	var attack=i==0
	var dash=i==4
	var title=ACTION_LABELS[i]
	var accent=AMBER if i==3 else (ACTIVE if dash else BLUE)
	var cooldown=0.0
	var duration=0.0
	var period=1.0
	var locked=preview==null and g.skill_locked(i-1)
	var blocked=preview==null and attack and g.attack_blocked()
	if preview==null:
		if attack:
			cooldown=g.attack_time
			period=g.hero[8]/g.attack_rate()
		elif dash:
			cooldown=g.dash_cd
			period=g.DASH_COOLDOWN/g.dash_scale()
		else:
			cooldown=g.skill_cd[i-1]
			duration=g.buffs[i-1]
			period=g.hero[9][i-1][1]/g.haste_scale()
	var active=duration>0
	var reason=""
	if preview==null and g.selected==g.D.SWIRE and i in [1,2] and cooldown<=0:
		reason=g.swire.reason(g,i-1)
		blocked=reason!=""
	var cooling=cooldown>0 and not active
	var stocks=-1
	var auto_cast=false
	if preview==null and g.sui!=null and i in [1,2,3]:
		stocks=g.sui.charges.get(i-1,-1)
		auto_cast=g.sui.automatic(i-1)
		if not auto_cast and not active and (stocks>0 or not cooling):
			reason=g.sui.reason(g,i-1)
			blocked=reason!=""
	var down=preview==null and g.touch.pressed(i)
	var color=ACTIVE if active else accent
	var progress=clampf(1.0-cooldown/maxf(period,0.001),0,1) if cooling else 1.0
	var dim=(locked or blocked or (cooling and stocks<=0)) and not active
	# Preserve sight of the operator in the corners without moving any hit areas.
	var real_r=controls.radius_at(i)
	var fade=1.0 if preview!=null else lerpf(0.16,1.0,smoothstep(real_r,real_r+55,(g.player-Vector2(0,22)).distance_to(anchor)))
	var opacity=alpha*fade
	if down or active:g.glow(p,r+19,color,0.25*opacity)
	g.draw_circle(p,r+2,Color(DARK,(0.37 if not down else 0.58)*opacity),true,-1,true)
	g.draw_circle(p,r-4,Color(DARK,0.46*opacity),true,-1,true)
	g.draw_circle(p,r-6,Color(color,(0.27 if down else (0.05 if dim else 0.12))*opacity),true,-1,true)
	g.draw_arc(p,r+1,0,TAU,72,Color(EDGE,alpha*(0.34 if dim else 0.58)),1.5,true)
	g.draw_arc(p,r-5,0,TAU,72,Color(color,0.2*alpha),3,true)
	if progress>0.001:
		g.draw_arc(p,r-5,-PI*0.5,-PI*0.5+TAU*progress,72,Color(color,alpha*(0.95 if down or active else 0.80)),4 if attack or active else 3,true)
	if active:
		for angle in [0.0,PI]:
			var a=angle+(g.clock*2.0 if g.smooth_camera else 0.0)
			g.draw_arc(p,r+1,a,a+0.6,12,Color(g.WHITE,alpha),2.6,true)
	if attack:
		for angle in [0.0,PI]:
			g.draw_arc(p,r-13,angle-0.37,angle+0.37,16,Color(accent,0.58*alpha),2,true)
	# Rasterize at the selected font size instead of enlarging cached glyphs.
	g.draw_set_transform(Vector2.ZERO)
	var scale=controls.scale_at(i)
	if stocks>=0:
		var badge=anchor+Vector2(0.68,-0.68)*r*scale
		g.draw_circle(badge,12*scale,Color(DARK,alpha))
		g.draw_arc(badge,12*scale,0,TAU,24,Color(color,alpha),1.5)
		g.mid(str(stocks),badge.x,badge.y+5*scale,roundi(16*scale),Color(g.WHITE,alpha),true)
	if attack:
		g.mid(title,anchor.x,anchor.y+6*scale,roundi(ATTACK_SIZE*scale),Color(EDGE if dim else g.WHITE,alpha*maxf(0.28,fade)),true)
		g.mid("禁用" if blocked else (time_text(cooldown)+" 秒" if cooling else "长按连击"),anchor.x,anchor.y+40*scale,roundi(20*scale),Color(EDGE if dim else color,alpha),true)
	elif reason!="":
		g.mid(title,anchor.x,anchor.y,roundi(TIMER_LABEL_SIZE*scale),Color(g.WHITE,alpha),true)
		g.mid(reason,anchor.x,anchor.y+22*scale,roundi(15*scale),Color(EDGE,alpha),true)
	elif active or cooling:
		var status="生效" if active else "冷却"
		if active and g.selected==g.D.SWIRE and i==3:status="再按投掷"
		if active and g.selected==g.D.LIN and i==1:status="再按关闭"
		if active and g.sui!=null and g.sui.cancellable(i-1):status="再按收回"
		if stocks>0:status="充能"
		if auto_cast:status="自动"
		g.mid(title,anchor.x,anchor.y-14*scale,roundi(TIMER_LABEL_SIZE*scale),Color(color,alpha),true)
		var timer="%d发"%int(duration) if active and g.selected in [g.D.VIY,g.D.LUMEN] and i==3 else time_text(duration if active else cooldown)
		g.mid(timer,anchor.x,anchor.y+11*scale,roundi(25*scale),Color(g.WHITE,alpha),true)
		g.mid(status,anchor.x,anchor.y+29*scale,roundi(14*scale),Color(color if active else EDGE,alpha),true)
	elif auto_cast:
		g.mid(title,anchor.x,anchor.y,roundi(TIMER_LABEL_SIZE*scale),Color(color,alpha),true)
		g.mid("自动",anchor.x,anchor.y+22*scale,roundi(15*scale),Color(EDGE,alpha),true)
	else:
		g.mid(title,anchor.x,anchor.y+8*scale,roundi(READY_SIZE*scale),Color(g.WHITE,alpha*(0.55 if locked else 1.0)),true)

static func combat(g):
	if not g.training.active:g.mini_map(Vector2(1088,35),9)
	g.plate(T.PAUSE,Color("23374a"),10)
	g.rect(T.PAUSE.position.x,5,4,48,BLUE)
	var c=T.PAUSE.get_center()
	for side in [-1,1]:g.rect(c.x+side*7-3,c.y-12,6,24,g.WHITE)
	if g.state!="play":return
	stick(g)
	for i in T.KEYS.size():action(g,i)

static func button(g,box:Rect2,title:String,col:Color,filled=false,disabled=false):
	var ink=g.GRAY if disabled else col
	g.plate(box,Color(ink,0.39) if not filled else ink,11)
	if not filled:g.plate(box.grow(-2),Color("101d2d"),10)
	var c=box.get_center()
	g.mid(title,c.x,c.y+8,22,DARK if filled else ink,true)

static func confirmation(g,text:String):
	button(g,T.CANCEL,"取消",EDGE)
	button(g,T.CONFIRM,text,g.RED if g.state=="abandon" else AMBER,true)

static func pause(g):
	var empty=g.checkpoint.data.is_empty() and not g.cc.active and not g.training.active
	button(g,T.PAUSE_OPTIONS[0],"返回标题",EDGE,false,empty)
	var sound_text="无音频输出" if g.silent_web else ("开启声音" if g.muted else "静音")
	button(g,T.PAUSE_OPTIONS[1],sound_text,EDGE,false,g.silent_web)
	button(g,T.PAUSE_OPTIONS[2],"返回选人" if g.training.active else "放弃本局",g.RED)
	button(g,T.PAUSE_OPTIONS[3],"继续行动",BLUE,true)

static func choices(g):
	if g.state=="event":button(g,T.LEAVE,"返回",EDGE)
	button(g,T.PICK,"确认选择",AMBER,true)

static func help(g):
	g.draw_texture_rect(g.SKY,g.SCREEN,false)
	g.draw_rect(g.SCREEN,Color(DARK,0.88))
	g.mid("触控操作",640,112,40,g.WHITE,true)
	g.rect(581,137,118,3,AMBER)
	var rows=[
		["移动","拖动左下摇杆，松手停止"],
		["战斗","长按普攻自动瞄准并连续攻击，轻触技能一、技能二或技能三"],
		["闪避","轻触闪避，沿移动方向冲刺一个身位"],
		["互动","靠近后轻触舱门、宝箱、商品或出口，轻触坎诺特刷新藏品"],
		["暂停","轻触右上角的地图或暂停键"]
	]
	for i in rows.size():
		var y=193+i*64
		g.plate(Rect2(238,y-32,804,56),Color("142538"),8)
		g.label(rows[i][0],270,y+5,21,BLUE,true)
		g.label(rows[i][1],385,y+5,20,g.WHITE)
	g.mid("绿色倒计时表示技能仍在生效，结束后开始冷却",640,549,18,ACTIVE,true)
	button(g,HELP_BACK,"返回主菜单",AMBER,true)
