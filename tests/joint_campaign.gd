extends SceneTree
## Follow real doors (including backtracking) and finish every room in a
## generated run. Shorten combat only, never bypass the shared floor gate.
const World=preload("res://scripts/joint/world.gd")
const Codec=preload("res://scripts/joint/codec.gd")
const Shop=preload("res://scripts/shop.gd")
const D=preload("res://scripts/data.gd")
const DT=1.0/60
var errors=0
var rooms=0
var gates=0
var codec=Codec.new()
var w
var lead
var roster
var visited={}
var types={}
var game

func _initialize():call_deferred("run")

func check(ok,label):
	if not ok:
		errors+=1
		if errors<=12:printerr("FAIL ",label," floor ",w.depth," step ",w.steps)

func send(id,action,n=0):
	w.input(id,{"epoch":w.epoch,"action":action,"n":n,"view":w.members[id].state})

func check_frame():
	var frame=Codec.decode(Codec.encode(codec.capture(w)))
	check(codec.valid(frame,roster,1),"synchronised snapshot")

func enter_direction(i):
	var dest=lead.cell+lead.Plan.DIRS[i]
	lead.player=lead.DOORS[i]
	lead.door_delay=0
	var key=w.epoch
	send(1,"door",i)
	w.tick(DT)
	check(lead.cell==dest and w.epoch==key+1,"door accepted")
	for ally in w.members.values():
		check(ally.cell==dest and ally.state=="play","party moved")
		check(not ally.helping and not ally.revived and ally.aid_time==0,"aid reset on entry")
	w.input(1,{"epoch":key,"action":"dash","x":1})
	check(lead.dash_time==0 and lead.axis==Vector2.ZERO,"ignore old-room input")

func clear():
	types[lead.room.kind]=true
	rooms+=1
	for step in 260:
		if lead.boss_intro==0:break
		w.tick(DT)
	check(lead.boss_intro==0,"intro elapsed")
	if not lead.room.cleared:
		for enemy in lead.enemies:enemy.hp=0
		w.tick(DT)
	check_frame()
	for id in w.members:
		var f=w.members[id]
		check(f.room.cleared and f.room.kind==lead.room.kind,"same room cleared")
		match f.room.kind:
			"shop":
				check(f.room.stock.size()>2 and f.room.stock[0]==Shop.MEDKIT,"individual stock")
				f.hp=maxi(1,f.max_hp-1)
				f.coins=100
				f.player=Shop.SLOTS[0]
				send(id,"use")
				if f.max_hp==1:
					check(f.hp==1 and f.room.stock[0]==Shop.MEDKIT and f.coins==100,"full health, no charge")
				else:
					check(f.hp==f.max_hp and f.room.stock[0]==Shop.SOLD and f.coins<100,"personal medkit")
			"event","treasure":
				f.player=f.CENTER
				check(not f.room.used,"independent interaction")
				send(id,"use")
				if f.room.kind=="event":
					check(f.state=="event" and f.room.event==lead.room.event,"shared event")
					send(id,"confirm",2)
				check(f.room.used,"personal chest/event consumed")
			"elite","boss":
				check(f.state=="reward" and f.options.size()==3,"three choices")
		if f.state=="reward":
			var selected=f.options[(id-1)%3]
			send(id,"confirm",(id-1)%3)
			check(f.inventory.has(selected) and f.options.is_empty(),"own reward")
			if id==1 and f.room.exit:
				f.player=f.CENTER
				send(id,"use")
				check(w.pending==-2,"P1 waits until last teammate chooses")
				gates+=1
		check(f.state=="play","all inputs confirmed")
	check_frame()

func visit():
	var here=lead.cell
	visited[here]=true
	clear()
	for i in 4:
		var dest=here+lead.Plan.DIRS[i]
		if not lead.plan.has(dest) or visited.has(dest):continue
		enter_direction(i)
		if errors>0:return
		visit()
		if errors>0:return
		enter_direction((i+2)%4)
		check(lead.cell==here and lead.room.cleared,"return without respawn")

func route_to_exit():
	var queue=[lead.cell]
	var path={lead.cell:[]}
	while queue.size():
		var at=queue.pop_front()
		if lead.plan[at].exit:return path[at]
		for i in 4:
			var dest=at+lead.Plan.DIRS[i]
			if lead.plan.has(dest) and not path.has(dest):
				path[dest]=path[at]+[i]
				queue.append(dest)
	return []

func campaign(picks,level):
	roster=picks
	w=World.new()
	w.begin(roster,level,game.tier_pools)
	lead=w.members[1]
	for id in w.members:w.members[id].rng.seed=20261219+id+level*10
	for index in D.total_floors():
		visited.clear()
		check(w.depth==index+1,"next floor")
		visit()
		if errors:break
		check(visited.size()==lead.plan.size(),"visited every room")
		for i in route_to_exit():enter_direction(i)
		check(lead.room.exit,"reached exit")
		for id in w.members:
			var f=w.members[id]
			f.player=f.CENTER
			check(f.difficulty.level==level and f.checkpoint.data.is_empty(),"locked level, no solo checkpoint")
			if id>1:send(id,"use")
		check(w.pending==-2,"no guest advance")
		send(1,"use")
		w.tick(DT)
		if errors:break
	check(w.result=="win" and w.report().win and w.report().rows.size()==w.members.size(),"unified victory")
	w.close()

func rescue():
	roster=[D.LING,D.MIZUKI,D.ZIMA,D.ROSA]
	w=World.new()
	w.begin(roster,0,game.tier_pools)
	lead=w.members[1]
	var target=w.members[3]
	for e in lead.enemies:
		e.stun=100.0
		e.bind=40.0
	for f in w.members.values():
		f.player=f.CENTER
		f.hurt_time=100.0
	target.max_hp=1
	target.hp=0
	w.tick(DT)
	send(1,"use")
	send(2,"use")
	check(w.helper(3)==lead and w.members[2].helping==0,"one rescuer at a time")
	for step in 300:w.tick(DT)
	check(is_equal_approx(lead.enemies[0].bind,40-301*DT),"one status tick per frame")
	lead.player+=Vector2(95,0)
	w.tick(DT)
	check(not lead.helping and target.hp==0 and not lead.aid_time,"break on departure")
	send(2,"use")
	for step in 120:w.tick(DT)
	w.members[2].hp=0
	w.tick(DT)
	check(not w.members[2].helping and target.hp==0,"break on rescuer down")
	w.members[2].player=Vector2(150,170)
	lead.player=target.player
	send(1,"use")
	for step in 419:w.tick(DT)
	check(target.hp==0 and lead.helping==3 and lead.rescues==0,"no early revive at 6.983 s")
	check_frame()
	w.tick(DT)
	check(target.hp==ceili(target.max_hp*0.35) and target.revived and lead.rescues==1 and not lead.helping,"exactly 7 seconds")
	target.hp=0
	w.tick(DT)
	send(1,"use")
	check(not lead.helping and target.hp==0,"one rescue per room")
	lead.player=w.members[2].player
	send(1,"use")
	w.depart(2)
	check(not lead.helping and lead.aid_time==0,"cancel when target leaves")
	for e in lead.enemies:e.hp=0
	w.tick(DT)
	check(target.hp>0 and w.living.size()==3,"regroup on clear")
	for i in 4:
		if lead.plan.has(lead.cell+lead.Plan.DIRS[i]):
			enter_direction(i)
			break
	w.close()

func run():
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.muted=true
	game.checkpoint.data={"depth":12}
	game.difficulty.highest=6
	rescue()
	for party in [[[0,-2,-2,1],0],[[D.ZIMA,4,D.DOMINION,-2],8],[[D.HARUKA,D.ROSA,12,20],18]]:
		campaign(party[0],party[1])
		if errors:break
	check(game.checkpoint.data=={"depth":12} and game.difficulty.highest==6,"solo progress intact")
	check(types.size()==7 and gates==3*D.THEMES.size(),"all room types and all boss gates")
	game.free()
	print("Co-op campaigns | ",rooms," unique rooms, ",gates," boss gates, ",errors," failures")
	quit(int(errors>0))
