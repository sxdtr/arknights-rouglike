extends "res://scripts/view.gd"
## This node is only simulated by World. It never joins the scene tree or
## reads global input, stores a checkpoint, unlocks a difficulty or plays BGM.
var axis = Vector2.ZERO
var firing = false
var last_input = 0.0
var rescues = 0
var helping = 0
var aid_time = 0.0
var revived = false
var fallen = false

func configure(team,id,operator,level,pools):
	squad=team
	seat=id
	add_child(music)
	tier_pools=pools
	difficulty.highest=level
	difficulty.choice=level
	rng.randomize()
	start_run(operator)

func next_floor(_restoring=false):
	# The whole squad changes floors together at the end of a simulation tick.
	pass

func sync_music():
	pass

func sound(key:String,gain=-10.0):
	if squad!=null:squad.cue(key,gain)

func movement_input() -> Vector2:
	return axis

func holding_attack():
	return firing

func interact():
	if state!="play" or action_locked() or hp<=0:return
	if helping:
		stop_aid()
		toast("已取消救援")
		return
	for ally in squad.members.values():
		if ally.hp>0 or player.distance_to(ally.player)>squad.AID_RADIUS:continue
		if ally.revived:
			toast("本房间已救援过 P%d，肃清后可归队"%ally.seat)
			continue
		if squad.helper(ally.seat)!=null:
			toast("已有队友正在救援 P%d"%ally.seat)
			continue
		helping=ally.seat
		aid_time=0.0
		sound("step")
		return
	if room.exit and can_interact() and nearby():
		squad.request(self,-1)
	else:
		super()

func cross_door(index:int):
	if state!="play" or not room.cleared or door_delay>0 or action_locked():return
	if index<0 or index>=4 or player.distance_to(DOORS[index])>110:return
	if not plan.has(cell+Plan.DIRS[index]):return
	squad.request(self,index)

func stop_aid():
	helping=0
	aid_time=0.0

func revive():
	revived=true
	fallen=false
	hp=maxi(1,ceili(max_hp*0.35))
	hurt_time=2.0
	player_stun=0.0
	burn_left=0.0
	freeze_left=0.0
	chill_left=0.0
	motion.reset()
	add_effect("ring",player,MINT,67,0.5)
	toast("已归队    ·    保护 2 秒")
	sound("heal")

func release_input():
	firing=false
	axis=Vector2.ZERO

func simulate(dt):
	clock+=dt
	message_time-=dt
	if hp<=0 or state!="play":
		release_input()
		for effect in fx.duplicate():
			effect.time-=dt
			if effect.time<=0:fx.erase(effect)
		return
	if squad.elapsed-last_input>0.42:release_input()
	previous_position=player
	advance_operator(dt)
	if not mon.is_empty() and buffs[2]>0:
		eye_history.push_front(mon_pose().eye)
		if eye_history.size()>11:eye_history.pop_back()

func expire_marks():
	# A disconnected or downed operator no longer advances its personal timers.
	var tags={
		D.DOMINION:["domain","checked"],D.WANG:["go_slow","drain_left"],
		D.HARUKA:["float_left"],D.TALULAH:["ignited"],D.VIY:["inscribed"],D.TOSKA:["winter"],
		D.THORNS:["venom","venom_tick","venom_power"],
		D.BLEMISHINE:["slumber"],D.NEARL:["sunlit"]
	}
	if tags.has(selected):
		for e in enemies:
			for key in tags[selected]:e.erase(key)

func down():
	if fallen:return
	fallen=true
	expire_marks()
	if selected in [D.LODESTAR,D.LUMEN]:sui.enter(self)
	stop_aid()
	end_sequence()
	release_input()
	motion.reset()
	dash_time=0.0
	mon.clear()
	add_effect("burst",player,RED,54,0.65)
