extends "res://tests/balance.gd"

# Optional, longer pacing test. The same pilot takes a legal route through
# all six acts. Combat, cooldowns, shopping and relics run in the real game.
const TRIALS=[14873,91439,61967,7829,33091,58231,13723,8951,40459,99719,10513,26921,
		47251,78643,32423,66271,87403,84067,12721,89119,25189,31883,42101,93523]
# Keep close-range pilots just inside their respective basic attack reach.
const REACH=[249,82,239,83,255,72,202,124,69,229,234,89,47,47,196,225,80,52,230,75,183,220,82,198,106,84,225,81,106,230,80,230,179,81,224,231,84,94,82,81,259]
var rooms=0
var rounds=0
var boss_times=[]
var dashes=0
var fight_time=0.0
var rested=false

func route(dest):
	var prev={g.cell:g.cell}
	var todo=[g.cell]
	while not todo.is_empty() and not prev.has(dest):
		var at=todo.pop_front()
		for d in g.Plan.DIRS:
			var q=at+d
			if not g.plan.has(q) or prev.has(q) or (g.plan[q].exit and q!=dest):continue
			prev[q]=at
			todo.append(q)
	var path=[]
	if not prev.has(dest):return path
	while dest!=g.cell:
		path.push_front(dest)
		dest=prev[dest]
	return path

func item_value(id):
	if id<0:return -INF
	var eff=g.D.item_eff(id)
	var value=g.D.item_tier(id)*0.025
	for key in ["atk","aspd","haste","skill_dmg","elite_dmg","armor_regen","pen","phys_dmg","arts_dmg","true_dmg","spd"]:
		value+=float(eff.get(key,0))*(1.0 if key in ["atk","haste"] else 0.52)
	for key in ["max_hp","armor_cap","revive","room_shield","shield_gate","frost_immune","fire_blast_ward"]:
		value+=float(eff.get(key,0))*0.16
	value-=float(eff.get("hp_cost",0))*0.18
	if g.hp<g.max_hp:value+=float(eff.get("heal",0))*0.08
	return value

func take_reward():
	g.choice=0
	for i in g.options.size():
		if item_value(g.options[i])>item_value(g.options[g.choice]):g.choice=i
	g.confirm_option()

func supplies():
	g.player=g.CENTER
	if g.room.kind=="treasure":
		g.interact()
		if g.state=="reward":take_reward()
	elif g.room.kind=="shop":
		# Buy at most one heal and one affordable relic at each new shop.
		if g.hp<g.max_hp and g.coins>=g.shop_price(0):
			g.player=g.Shop.SLOTS[0]
			g.interact()
		var best=-1
		for i in range(1,g.room.stock.size()):
			if g.shop_price(i)>g.coins:continue
			if best<0 or item_value(g.room.stock[i])>item_value(g.room.stock[best]):best=i
		if best>=0:
			g.player=g.Shop.SLOTS[best]
			g.interact()

func drive(target,tick_id):
	var delta=target.p-g.player
	var d=delta.normalized()
	var radius=REACH[g.selected]+(12 if target.boss>=0 else 0)
	var sign_y=1 if tick_id%210<105 else -1
	var move=d*clampf((delta.length()-radius)/42.0,-1,1)+d.orthogonal()*sign_y*0.82
	var imminent=false
	for w in g.warnings:
		var kind=w.get("type","")
		if w.time>0.52 or kind=="盾阵":continue
		if kind=="直投":
			var v=g.player-w.source
			if v.dot(w.dir)>0 and absf(v.cross(w.dir))<43:move+=w.dir.orthogonal()*sign_y*2.0
			continue
		var offset=g.player-w.p
		if offset.length()<w.r+34:
			move+=(offset.normalized() if offset.length_squared()>0.1 else d.orthogonal())*2.3
			if w.time<0.1:imminent=true
	# Keep a route around cover and away from the outside wall.
	for c in g.crates:
		var v=g.player-c
		if v.length_squared()<65*65 and v.dot(move)<0:
			move+=v.normalized()*0.85+v.normalized().orthogonal()*sign_y
	var edge=g.FIELD.grow(-62)
	move+=(g.player.clamp(edge.position,edge.end)-g.player)*0.048
	if g.dash_cd<=0 and g.hurt_time<0.08:
		for shot in g.bullets:
			if shot.ally:continue
			var v=g.player-shot.p
			if v.length_squared()>125*125:continue
			var t=clampf(v.dot(shot.v)/maxf(1,shot.v.length_squared()),0,0.095)
			if (v-shot.v*t).length()<shot.r+18:
				imminent=true
				break
	g.touch.move=move.limit_length()
	if imminent and g.hurt_time<0.08 and g.dash_cd<=0 and not g.action_locked():
		g.start_dash()
		dashes+=1

func duel():
	var boss=g.room.kind=="boss"
	var seconds=0.0
	while not g.room.cleared and g.state=="play" and g.hp>0:
		var tick_id=roundi(seconds/STEP)
		if tick_id%4==0:
			var e=g.nearest(g.player)
			if e!=null:drive(e,tick_id)
		frame(tick_id)
		seconds+=STEP
	g.touch.move=Vector2.ZERO
	fight_time+=seconds
	if not g.room.cleared or g.hp<=0:return false
	rooms+=1
	if boss:
		boss_times.append(snappedf(seconds,0.1))
	if g.state=="reward":take_reward()
	return true

func transit(before_boss=false):
	# Travel is accelerated only in cleared rooms. Allow three seconds of
	# real game time for picking up rewards and walking to the next door.
	g.touch.move=Vector2.ZERO
	# Keep the scripted route if the last hit was mid-dash next to a door.
	g.door_delay=maxf(g.door_delay,g.dash_time+0.2)
	for i in 30:
		g.clock+=0.1
		g._physics_process(0.1)
		if g.hp<=0:return false
	# The second preset represents a player who takes time to recover.
	# Let the same simulation refill armor and tick cooldowns normally.
	if rested:
		for i in (500 if before_boss else 120):
			if g.armor==g.max_armor and (not before_boss or (g.skill_cd[2]<=0 and g.buffs[2]<=0)):break
			g.clock+=0.1
			g._physics_process(0.1)
			if g.hp<=0:return false
	# Ice slugs can explode after room clear. Wait out the remaining
	# lock, exactly as a player would before entering the next room.
	while g.action_locked() and g.hp>0:
		g.clock+=STEP
		g._physics_process(STEP)
	if g.hp<=0:return false
	return true

func journey(id,seed_value):
	g.rng.seed=seed_value
	g.clock=0
	g.touch.move=Vector2.ZERO
	g.start_run(id)
	rooms=0
	rounds=0
	fight_time=0.0
	dashes=0
	boss_times=[]
	for floor_index in g.D.total_floors():
		if g.depth!=floor_index+1 or g.state!="play":
			failures+=1
			printerr("FAIL floor ",id," ",seed_value," ",floor_index+1," actual ",g.depth," ",g.state," ",g.room.kind)
			return
		if not duel():return
		var destinations={}
		for c in g.plan:destinations["exit" if g.plan[c].exit else g.plan[c].kind]=c
		for kind in ["treasure","shop","exit"]:
			var destination=destinations[kind]
			for next in route(destination):
				if not transit(g.plan[next].kind=="boss"):return
				var d=g.Plan.DIRS.find(next-g.cell)
				if d<0:
					failures+=1
					printerr("FAIL route ",g.cell," -> ",next)
					return
				var seen=g.plan[next].seen
				g.rng.seed=seed_value*10000+g.depth*121+(next.x+4)*11+next.y+4
				g.cross_door(d)
				if g.cell!=next:
					failures+=1
					printerr("FAIL door ",id," ",seed_value," ",g.depth," ",g.cell," -> ",next," ",g.state," ",g.door_delay," ",g.room.kind," ",g.room.cleared," ",g.freeze_left," ",g.player_stun)
					return
				if not g.room.cleared and not duel():return
				if not seen and g.room.kind in ["treasure","shop"]:supplies()
		if not g.room.exit or not g.room.cleared:
			failures+=1
			printerr("FAIL exit ",id," ",seed_value," ",g.depth," ",g.cell," ",g.room.kind)
			return
		rounds+=1
		if not transit():return
		g.rng.seed=seed_value*10000+(g.depth+1)*121
		# A dash can finish during the post-combat pause. Approach the
		# centre exit after that movement has completed.
		g.player=g.CENTER
		g.interact()
	if g.state!="win":
		printerr("FAIL finish ",id," ",seed_value," ",g.state," ",g.depth)
		failures+=1

func run():
	var start=0
	var series=0
	var first=0
	var last=0
	var trials=2
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.checkpoint.path=""
	g.muted=true
	g.smooth_camera=false
	last=g.D.HEROES.size()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--trials="):trials=int(arg.get_slice("=",1))
		if arg.begins_with("--from="):first=int(arg.get_slice("=",1))
		if arg.begins_with("--to="):last=int(arg.get_slice("=",1))
		if arg.begins_with("--series="):series=int(arg.get_slice("=",1))
		if arg=="--rested":rested=true
		if arg=="--holdout":start=12
	if REACH.size()!=g.D.HEROES.size() or trials<1 or trials>12 or series<0 or first<0 or first>=last or last>g.D.HEROES.size():
		printerr("FAIL invalid campaign options or roster length")
		quit(1)
		return
	var runs=0
	var wins=0
	var require_win=OS.get_cmdline_user_args().has("--require-win")
	print("id | seed | floors cleared | rooms | combat s | relics | dashes | stop | boss clear seconds")
	for id in range(first,last):
		for base_seed in TRIALS.slice(start,start+trials):
			var seed_value=base_seed+series*100000
			journey(id,seed_value)
			runs+=1
			if g.state=="win":
				wins+=1
			elif require_win:
				printerr("FAIL campaign ",g.hero[4]," ",seed_value," floor ",g.depth)
				failures+=1
			print("%s | %d | %d | %d | %.1f | %d | %d | %s | %s"%[g.hero[4],seed_value,rounds,rooms,fight_time,g.inventory.size(),dashes,"win" if g.state=="win" else g.room.kind,str(boss_times)])
	print("Campaign victories: ",wins," / ",runs)
	print("Campaign trials: ",runs,"  Failures: ",failures)
	quit(int(failures>0))
