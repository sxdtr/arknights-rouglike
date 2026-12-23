extends RefCounted
## A presentation queue only. The duel has already resolved all reactions.
const CardSprite=preload("res://scripts/crossline/card_sprite.gd")
const FLIGHT=.48
const IGNITION=.94
const BURN=.84
const DURATION=IGNITION+BURN+.18
const CENTER=Vector2(640,356)
const GOLD=Color("ffad47")
const COAL=Color("ff5015")
var queue=[]
var slots=[[],[]]
var age=0.0
var sprite

func active():
	return not queue.is_empty()

func clear():
	queue.clear()
	slots=[[],[]]
	age=0.0
	if is_instance_valid(sprite):
		sprite.hide()
		sprite.queue_free()
		sprite=null

func play(g,b,before):
	# Several distinct hooks can consume traps in a single action. Resolve
	# against the original layout, not the compacted array after each hook.
	for event in b.duel.events:
		if not event.has("trap_id"):continue
		var side=event.side
		var i=event.get("trap_slot",before[side].find(event.trap_id))
		if i<0:continue
		queue.append({"side":side,"slot":i,"card":b.duel.cards[event.trap_id],"text":event.text,"box":b.slot(b.TRAP,side,i)})
	if not active():return
	slots=before
	slots[1].fill("back")
	if DisplayServer.get_name()!="headless":
		sprite=CardSprite.new()
		sprite.attach(g,Vector2i(480,630))
	reveal()

func reveal():
	var item=queue.front()
	slots[item.side][item.slot]=""
	if sprite:
		sprite.render_card(item.card)
		pose()

func tick(dt):
	age+=dt
	while age>=DURATION:
		age-=DURATION
		queue.pop_front()
		if not active():
			var remainder=age
			clear()
			return remainder
		reveal()
	if sprite:pose()
	return 0.0

func pose():
	var current=queue.front()
	var start=current.box.get_center()
	var t=minf(age/FLIGHT,1.0)
	var travel=1.0-pow(1.0-t,2.4)
	var turn=smoothstep(0.0,1.0,t)
	var direction=1.0 if current.side==1 else -1.0
	var bank=sin(PI*turn)
	var yaw=direction*(PI if current.side==1 else TAU)*(1.0-turn)
	var width=lerpf(current.box.size.x,344.0,turn)+sin(PI*t)*65.0*t+24.0*smoothstep(FLIGHT,IGNITION+BURN,age)
	sprite.position=start.lerp(CENTER,travel)+Vector2(86*direction,-54)*sin(PI*travel)
	sprite.scale=Vector2.ONE*width/sprite.surface.size.x
	sprite.rotation=direction*bank*.89
	sprite.material.set_shader_parameter("yaw",yaw)
	sprite.material.set_shader_parameter("sweep",(age-.26)/.5)
	sprite.material.set_shader_parameter("burn",clampf((age-IGNITION)/BURN,0,1))
	sprite.visible=age<IGNITION+BURN

func draw(g):
	var item=queue.front()
	var dim=smoothstep(0,.28,age)*(1.0-smoothstep(IGNITION+.49,DURATION,age))
	g.draw_rect(Rect2(-g.touch.margin,g.SCREEN.size+2*g.touch.margin),Color(0,0,0,.70*dim))
	var t=minf(1,age/FLIGHT)
	if t<1:
		var p=item.box.get_center()
		g.glow(p,102,GOLD,.4*(1-t))
		g.draw_rect(item.box.grow(12*t),Color(GOLD,1-t),false,2,true)
		g.draw_arc(p,31+72*t,0,TAU,64,Color(GOLD,1-t),2,true)
	var caption=smoothstep(.31,.49,age)*(1.0-smoothstep(IGNITION+.16,IGNITION+.51,age))
	var ink=Color("ffe5b8",caption)
	g.mid("敌方陷阱触发" if item.side==1 else "我方陷阱触发",640,88,21,ink,true)
	for sign_x in [-1,1]:
		var mark=Vector2(640+sign_x*89,80)
		g.diamond(mark,7,Color(GOLD,caption))
		g.diamond(mark,3,ink,true)
		g.draw_line(mark+Vector2(sign_x*14,0),mark+Vector2(sign_x*79,0),Color(GOLD,.7*caption))
	if age>IGNITION:embers(g,(age-IGNITION)/BURN)

# Fixed paths keep replays stable and never consume a combat random number.
func embers(g,t):
	var wind_offset=queue.front().slot
	for i in 128:
		var seed_angle=i*1.7312
		var start=.055+fmod(i*.618034,1.0)*.76
		var life=(t-start)/(.22+.20*fmod(i*.371,1.0))
		if life<0 or life>1:continue
		var wind=sin(seed_angle+wind_offset)
		var x=wind*(155+96*life)+sin(i+life*5)*29
		var y=259-577*start-life*(109+66*cos(seed_angle))
		var p=CENTER+Vector2(x,y)
		var light=sin(PI*life)
		var size=(1.28+1.08*sin(i*.71))*light
		if size<.12:continue
		if i%5==0:
			# Tumbling fragments cool from orange to charcoal.
			var axis=Vector2.from_angle(i+life*8)*size*2.1
			var across=axis.orthogonal()*.42
			var tint=COAL.lerp(Color("20110e"),smoothstep(.05,.59,life))
			g.draw_colored_polygon(PackedVector2Array([p-axis,p+across,p+axis,p-across]),Color(tint,light))
			continue
		var color=GOLD.lerp(COAL,life)
		g.glow(p,6+size*4,color,light*.44)
		g.draw_line(p,p+Vector2(-wind,2.3+cos(i))*size,Color(color,light),1.4,true)
		if i%4==0:g.draw_circle(p,size*.85,Color("fff6b9",light),true,-1,true)
