extends RefCounted
## The host owns one dungeon. Each fighter has private skills, relics, event
## choices and shop stock. Enemy AI and projectiles advance once per room tick.
const Fighter=preload("res://scripts/joint/fighter.gd")
const Plan=preload("res://scripts/floor_plan.gd")
const D=preload("res://scripts/data.gd")
const Marks=preload("res://scripts/siracusa/base.gd")
const AID_SECONDS=7.0
const AID_RADIUS=94.0
const ACTIONS=["","attack","dash","skill","use","door","select","confirm","cancel"]
var members={}
var living=[]
var elapsed=0.0
var epoch=0
var depth=0
var result=""
var pending=-2
var sounds={}
var cleared=0
var mark_rules=Marks.new()
var steps=0
var paused=false

func set_paused(value:bool):
	if paused==value:return
	paused=value
	# Discard held movement/fire and any pre-pause actions still in transit.
	# Keep a rescue in progress and all gameplay timers exactly where they were.
	for f in members.values():f.release_input()
	if not paused:epoch+=1

func begin(operators:Array,level:int,pools:Array):
	for i in operators.size():
		if operators[i]<0:continue
		var f=Fighter.new()
		members[i+1]=f
		f.configure(self,i+1,operators[i],level,pools)
	next_floor()

func close():
	for f in members.values():
		f.squad=null
		f.free()
	members.clear()
	living.clear()
	sounds.clear()

func cue(key,gain):
	sounds[key]=maxf(sounds.get(key,-60.0),gain)

func next_floor():
	if depth>=D.total_floors():
		result="win"
		return
	depth+=1
	var layout=Plan.generate(members[1].rng,depth)
	for f in members.values():
		f.depth=depth
		f.zone=D.theme_index(depth)
		if f.sui!=null:f.sui.begin_floor(f)
		f.plan=layout.duplicate(true)
	enter(Vector2i.ZERO,Fighter.CENTER)
	for f in members.values():
		f.toast("第 %02d 层    /    %s"%[depth,D.THEMES[f.zone][0]])
	cue("gate",-11)

func enter(cell,anchor):
	pending=-2
	epoch+=1
	var lead=members[1]
	var spread=Vector2.DOWN if abs(anchor.x-640)>320 else Vector2.RIGHT
	var index=0
	for f in members.values():
		f.state="play"
		f.release_input()
		f.revived=false
		f.stop_aid()
		f.fallen=false
		f.bullets=[]
		f.crates=[]
		f.rain={}
		f.enemies=[]
		f.warnings=[]
		var p=anchor+spread*48*(index-(members.size()-1)*0.5)
		f.enter_room(cell,p,index==0)
		if f!=lead:
			for key in ["enemies","bullets","crates","warnings","rain","boss_intro"]:
				f.set(key,lead.get(key))
			if lead.room.has("event"):f.room.event=lead.room.event
		f.previous_position=p
		index+=1
	living=members.values()
	for e in lead.enemies:
		var scale=1.0+(members.size()-1)*(0.80 if e.boss>=0 else 0.50)
		e.max*=scale
		e.hp=e.max
		for f in living:
			if e.p.distance_to(f.player)<100:
				e.p=lead.enemy_spawn()
				break

func depart(id:int):
	if id<=1 or not members.has(id):return
	var f=members[id]
	f.end_sequence()
	f.expire_marks()
	f.bullets.assign(f.bullets.filter(func(b):return b.get("owner",0)!=id))
	living.erase(f)
	for other in members.values():
		if other.helping==id:other.stop_aid()
	members.erase(id)
	f.squad=null
	f.free()
	for ally in members.values():ally.toast("P%d 已退出行动"%id)

func helper(id):
	for f in members.values():
		if f.helping==id:return f
	return null

func tick_aid(dt):
	for f in members.values():
		if not f.helping:continue
		var ally=members.get(f.helping)
		if f.hp<=0 or ally==null or ally.hp>0 or ally.revived or f.player.distance_to(ally.player)>AID_RADIUS:
			f.stop_aid()
			continue
		f.aid_time+=dt
		if f.aid_time+0.00001<AID_SECONDS:continue
		ally.revive()
		f.rescues+=1
		f.stop_aid()
		f.toast("已救援  P%d"%ally.seat)

func closest(p):
	var who=living.front()
	var best=INF
	for f in living:
		var score=p.distance_squared_to(f.player)
		if f.selected==D.MLYNAR:score*=0.49
		elif f.selected==D.FARTOOTH and f.sui.stance(f)>0:score*=2.25
		if score<best:
			who=f
			best=score
	return who

func update_marks(enemy,dt):
	# Identical status keys from two operators must not expire twice as fast.
	mark_rules.update_marks(enemy,dt)
	if enemy.get("bind",0)>0:enemy.bind=maxf(0.0,enemy.bind-dt)

func request(f,direction):
	if not f.room.cleared or pending!=-2 or f.hp<=0:return
	if f.seat!=1:
		if f.message_time<=0:f.toast("由 P1 带队前进")
		return
	for ally in members.values():
		if ally.state!="play":
			if f.message_time<=0:f.toast("等待 P%d 完成选择"%ally.seat)
			return
	pending=direction

static func number(value,low,high):
	return (value is float or value is int) and is_finite(value) and value>=low and value<=high

func input(id:int,msg:Dictionary):
	if paused or result!="" or not members.has(id) or msg.get("epoch")!=epoch:return
	var f=members[id]
	if f.hp<=0:return
	var x=msg.get("x",0)
	var y=msg.get("y",0)
	var action=msg.get("action","")
	var n=msg.get("n",0)
	if not number(x,-1.01,1.01) or not number(y,-1.01,1.01) or not number(n,0,3) or int(n)!=n:return
	if not action is String or not action in ACTIONS or not msg.get("fire",false) is bool:return
	f.last_input=elapsed
	if f.state in ["reward","event"]:
		f.release_input()
		if n>2 or msg.get("view")!=f.state:return
		if action=="select" or action=="confirm":
			f.choice=int(n)
			if action=="confirm":f.confirm_option()
		elif action=="cancel" and f.state=="event":
			f.state="play"
		return
	if f.state!="play" or msg.get("view","play")!="play":return
	f.axis=Vector2(x,y).limit_length()
	f.firing=msg.get("fire",false)
	if action!="skill" and f.action_locked():return
	match action:
		"attack":
			if f.attack_time<=0:f.attack()
		"skill":
			if n<3:f.cast(int(n))
		"dash":f.start_dash()
		"use":f.interact()
		"door":f.cross_door(int(n))

func collect_living():
	living.clear()
	for f in members.values():
		if f.hp>0:living.append(f)
		else:f.down()
	if living.is_empty():result="lost"

func tick(dt:float):
	if paused or result!="" or members.is_empty():return
	elapsed+=dt
	steps+=1
	var leader=members[1]
	var intro=leader.boss_intro>0
	for f in members.values():f.simulate(dt)
	if intro:return
	collect_living()
	if result!="":return
	var active=living.front()
	active.foes_tick(dt)
	active.hazards_tick(dt,active.previous_position)
	for f in living:f.finish_step(dt)
	collect_living()
	if result!="":return
	tick_aid(dt)
	leader.enemies.assign(leader.enemies.filter(func(e):return e.hp>0))
	if not leader.room.cleared and leader.enemies.is_empty():
		cleared+=1
		for f in members.values():
			f.stop_aid()
			if f.hp<=0:f.revive()
			f.finish_room()
		collect_living()
	# An exploding slug can still down a teammate after the doors unlock.
	if leader.room.cleared and living.size()<members.size():
		for f in members.values():
			if f.hp<=0:f.revive()
		collect_living()
	if pending!=-2:
		if members.values().any(func(f):return f.state!="play"):
			pending=-2
		elif pending==-1:
			next_floor()
		else:
			var dir=Plan.DIRS[pending]
			enter(leader.cell+dir,Fighter.DOORS[(pending+2)%4]+Vector2(dir)*73)
			cue("step",-10)

func report():
	var rows=[]
	for f in members.values():
		rows.append([f.seat,f.selected,f.kills,f.rescues,f.inventory.size()])
	return {"op":"result","win":result=="win","depth":depth,"seconds":int(elapsed),"cleared":cleared,"rows":rows}
