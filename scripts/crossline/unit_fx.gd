extends RefCounted
## Visual state is keyed by seat and unit UID, never by a mutable row index.
const Face=preload("res://scripts/crossline/card_face.gd")
const CardSprite=preload("res://scripts/crossline/card_sprite.gd")
const RED=Color("ff454c")
const ICE=Color("89eaff")
const BURN_START=.19
const BURN_END=.66
const LAND=.57
const END=.74
var age=0.0
var waiting=false
var hits={}
var leaving=[]
var anchors=[{},{}]

func active():
	return not hits.is_empty() or not leaving.is_empty()

func clear():
	for item in leaving:
		if is_instance_valid(item.sprite):
			item.sprite.hide()
			item.sprite.queue_free()
	leaving.clear()
	hits.clear()
	anchors=[{},{}]
	age=0.0
	waiting=false

# Only visible cards need pictures. Keep the unmodified stats and original
# rectangle even for simultaneous deaths and for identically named summons.
func snapshot(b):
	var previous={"rows":[{},{}],"next":b.duel.next_uid}
	for side in 2:
		var layout=b.layout(side)
		for i in range(layout.first,layout.end):
			var u=b.duel.sides[side].units[i]
			previous.rows[side][u.uid]={"box":b.cell(layout,i),"card":b.View.unit_data(b.duel,side,u)}
	return previous

func play(g,b,previous):
	for e in b.duel.events:
		var key=Vector2i(e.side,e.uid)
		if e.value<0 or e.has("blocked"):
			hits[key]=e.value<0 or hits.get(key,false)
		if not e.has("depart"):continue
		var old=previous.rows[e.side].get(e.uid)
		if old==null:
			if e.uid<previous.next:continue # Outside the scrolled window.
			# A deployment trap may remove a card before its first rendered frame.
			# A deployed operator can also have summoned units *after* its own slot.
			var units=b.duel.sides[e.side].units
			var index=0
			while index<units.size() and units[index].uid<e.uid:index+=1
			var row=b.layout(e.side,units.size()+1)
			if index<row.first or index>=row.end:continue
			old={"box":b.cell(row,index),"card":b.duel.cards[e.card_id].duplicate()}
			for i in range(row.first,row.end):
				if i==index:continue
				var u=units[i if i<index else i-1]
				anchors[e.side][u.uid]=b.cell(row,i)
		else:
			for uid in previous.rows[e.side]:anchors[e.side][uid]=previous.rows[e.side][uid].box
		anchors[e.side][e.uid]=old.box
		var item={"side":e.side,"uid":e.uid,"box":old.box,"card":old.card,
			"health":e.get("health",0),"hand":e.get("hand_index",-1),"sprite":null}
		if e.depart=="return":
			item.printed=b.duel.hand_card(e.side,e.card_id)
			if e.side==1:
				var n=b.duel.sides[1].hand.size()
				item.to=b.back_box(n,mini(item.hand,30))
			else:
				var info=b.layout(b.HAND_ROW)
				item.to=b.cell(info,clampi(item.hand,info.first,info.end-1))
		else:
			hits[key]=true
		leaving.append(item)
	if not active():return
	waiting=b.trap_fx.active()
	if not waiting:start(g)

func start(g):
	waiting=false
	for item in leaving:
		item.card.health=item.health
		if DisplayServer.get_name()=="headless":continue
		item.sprite=CardSprite.new()
		item.sprite.attach(g,Vector2i(item.box.size.round()))
		item.sprite.material.set_shader_parameter("fallen",item.hand<0)
		item.sprite.material.set_shader_parameter("returning",item.hand>=0)
		item.sprite.render_card(item.card,hp_color(item.side,item.uid))
		item.sprite.material.set_shader_parameter("phase",item.uid*3.41)
	pose()

func tick(g,dt):
	if waiting:start(g)
	age+=dt
	if age>=END:
		clear()
		return
	pose()

func in_transit(side,index):
	if age<LAND:
		for item in leaving:
			if item.side==side and item.hand==index:return true
	return false

func row_busy(side):
	return not anchors[side].is_empty() and age<END

func box(side,uid,destination):
	if not row_busy(side):return destination
	if not anchors[side].has(uid):return Rect2() if age<LAND else destination
	var start=anchors[side][uid]
	var t=smoothstep(.51,END,age)
	return Rect2(start.position.lerp(destination.position,t),start.size.lerp(destination.size,t))

func offset(side,uid):
	var key=Vector2i(side,uid)
	if waiting or not hits.has(key) or age>=.26:return Vector2.ZERO
	var amount=(6.0 if hits[key] else 3.0)*pow(1.0-age/.26,1.6)
	return (Vector2(sin(age*107+uid),sin(age*72)*.52)*amount).round()

func hp_color(side,uid):
	if waiting or not hits.get(Vector2i(side,uid),false):return Color.WHITE
	return RED.lerp(Color.WHITE,smoothstep(.23,.53,age))

# Thin, tapered splinters with a bright core. All paths are sampled from
# the effect clock, including when a slow frame skips the impact itself.
static func shard(g,p,axis,length,width,color):
	if length<.6 or width<.1:return
	var wing=axis.orthogonal()*width
	g.draw_colored_polygon(PackedVector2Array([p+axis*length,p+wing,p-axis*length*.35,p-wing]),color)

func impact(g,side,uid,p,size):
	var key=Vector2i(side,uid)
	if waiting or not hits.has(key) or age>=.32:return
	var t=age/.32
	var tint=RED if hits[key] else ICE
	var flash=pow(1-t,2)
	var edge=size*.49
	g.glow(p,edge.y*1.7,tint,.85*flash)
	if uid==0:
		g.draw_arc(p,49+6*t,0,TAU,48,Color(tint,flash),3,true)
	else:
		for sx in [-1,1]:
			for sy in [-1,1]:
				var corner=p+edge*Vector2(sx,sy)
				var a=corner-Vector2(0,sy*7)
				var z=corner-Vector2(sx*7,0)
				var path=PackedVector2Array([a-Vector2(0,sy*30),a,z,z-Vector2(sx*22,0)])
				g.draw_polyline(path,Color(tint,flash*.35),5,true)
				g.draw_polyline(path,Color(tint.lerp(Color.WHITE,flash*.6),flash),1.6,true)
	for i in 14:
		var ray=Vector2.from_angle((i+.31*sin(i*51+uid))*TAU/14+uid)
		var rim=1.0/maxf(absf(ray.x)/edge.x,absf(ray.y)/edge.y)
		var dist=(.8+sin(i*33+uid)*.4)*(1-pow(1-t,3))*23
		var pos=p+ray*(rim+dist)
		var color=tint.lerp(Color.WHITE,.84 if i%3==0 else .18)
		shard(g,pos,ray,3+flash*(13 if i%2 else 6),1.6*(1-t),Color(color,1-t))
		if i%3==0:g.glow(pos,13,tint,flash)

# The card and its wake use the same cubic, so the streamers follow the
# original path even when a card on the far left has to fly across the table.
static func flight_point(item,t):
	var p=item.box.get_center()
	var z=item.to.get_center()
	var axis=Vector2.UP if item.side==1 else Vector2.DOWN
	return p.bezier_interpolate(p+axis*207,z+(p-z)*.22+Vector2(20*axis.y,0),z,t)

func pose():
	for item in leaving:
		var sprite=item.sprite
		if not sprite:continue
		var r=item.box
		if item.hand<0:
			# A casualty never moves to center or changes scale.
			sprite.position=r.get_center()+offset(item.side,item.uid)
			sprite.scale=r.size/Vector2(sprite.surface.size)
			sprite.visible=age<BURN_END
			sprite.material.set_shader_parameter("burn",clampf((age-BURN_START)/(BURN_END-BURN_START),0,1))
		else:
			var t=clampf((age-.06)/(LAND-.06),0,1)
			var flip=smoothstep(.26,.78,t)
			var direction=-1.0 if item.side==1 else 1.0
			sprite.position=flight_point(item,t)+offset(item.side,item.uid)
			sprite.position.y-=direction*9*sin(PI*minf(age/.06,1))
			sprite.rotation=direction*.42*sin(PI*t)
			sprite.scale=r.size.lerp(item.to.size,flip)/Vector2(sprite.surface.size)
			sprite.material.set_shader_parameter("yaw",PI*flip if item.side==1 else -.45*sin(PI*t))
			sprite.material.set_shader_parameter("sweep",t)
			sprite.visible=age<LAND
			if item.side==0 and t>.68 and not item.has("restored"):
				# In hand the card has its printed stats again.
				item.restored=true
				sprite.render_card(item.printed)

func draw(g):
	for item in leaving:
		if waiting:
			Face.draw(g,item.card,item.box)
			continue
		impact(g,item.side,item.uid,item.box.get_center()+offset(item.side,item.uid),item.box.size)
		if item.hand>=0:wake(g,item)
		elif age>BURN_START:ashes(g,item)

func ashes(g,item):
	var r=item.box
	var t=(age-BURN_START)/(BURN_END-BURN_START)
	var heat=sin(PI*minf(t,1.0))
	var p=r.get_center()+Vector2.DOWN*r.size.y*(.6-1.26*t)
	g.glow(p,r.size.x*.85,Color("ff540a"),heat*.4)
	# Tiny embers and larger flakes separate from the rising burn front.
	for i in 37:
		var born=.04+fmod(i*.618,1.0)*.74
		var life=(t-born)/(.27+.15*fmod(i*.45,1.0))
		if life<=0 or life>=1:continue
		var seed_angle=i*1.74+item.uid
		var x=sin(seed_angle)*(.45+.22*life)+.089*life*sin(seed_angle*3+life*7)
		var y=.58-born*1.24-life*(.18+.19*cos(seed_angle))-.09*life*life
		var pos=r.get_center()+r.size*Vector2(x,y)
		var light=sin(life*PI)
		if i%4==0:
			var coal=Color("ffae45").lerp(Color("2e1812"),smoothstep(.03,.53,life))
			shard(g,pos,Vector2.from_angle(seed_angle+life*7),3.8*light,1.6*light,Color(coal,light))
		else:
			var dir=Vector2(.5*cos(seed_angle+life*4),-1)
			g.glow(pos,8+4*sin(i),Color("ff5500"),light*.8)
			g.draw_line(pos,pos+dir*(1.5+2*light),Color("ffe491",light),1.4,true)

func wake(g,item):
	var t=clampf((age-.06)/(LAND-.06),0,1)
	var dir=Vector2.UP if item.side==1 else Vector2.DOWN
	var p=item.box.get_center()
	var force=sin(PI*minf(age/.38,1.0))
	# Two compressed pressure waves, followed by a fan of icy fragments.
	if age<.38:
		var k=1-pow(1-age/.38,2)
		var base=p-dir*(36-22*k)
		g.glow(base,77,ICE,.65*force)
		for j in 2:
			var arc=PackedVector2Array()
			var ink=PackedColorArray()
			for i in 31:
				var a=PI*(i/30.0-.5)
				var local=Vector2.RIGHT*sin(a)*(22+42*k+j*8)-dir*cos(a)*(9+14*k+j*7)
				arc.append(base+local+dir*local.x*.14)
				ink.append(Color(ICE.lerp(Color.WHITE,.7-j*.5),maxf(0,cos(a))*force))
			g.draw_polyline_colors(arc,ink,3-j*1.7,true)
		for i in 18:
			var axis=dir.rotated(sin(42*i)*1.26)
			var pos=base+axis*(18+57*k*(.75+.35*sin(i)))
			shard(g,pos,axis,force*(4+i%5*2),1.3*force,Color(ICE,force))
	if t>0 and t<1:
		var alpha=smoothstep(0,.17,t)*(1-smoothstep(.71,1,t))
		g.glow(flight_point(item,t),68,ICE,.55*alpha)
		for i in 11:
			var trail=PackedVector2Array()
			var ink=PackedColorArray()
			var x=(i-5)*item.box.size.x*.092
			var span=minf(t,.27+.15*cos(i*13))
			for j in 13:
				var f=j/12.0
				var s=t-(1-f)*span
				var spread=x*(1.14-f*.36)+sin(s*7+i*3)*9
				trail.append(flight_point(item,s)+Vector2(spread,0))
				ink.append(Color(ICE if i%3 else Color.WHITE,f*alpha*.95))
			g.draw_polyline_colors(trail,ink,2.8 if i%4==0 else 1.15,true)
	if age>LAND-.07:
		var landing=item.to.get_center()-dir*item.to.size.y*.32
		var light=sin(PI*clampf((age-LAND+.07)/.23,0,1))
		g.glow(landing,56,ICE,.75*light)
		shard(g,landing,Vector2.RIGHT,44*light,1.8*light,Color(Color.WHITE,light))
		shard(g,landing,Vector2.LEFT,44*light,1.8*light,Color(Color.WHITE,light))
