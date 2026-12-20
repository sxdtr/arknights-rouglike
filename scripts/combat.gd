extends "res://scripts/state.gd"

enum Damage { PHYSICAL, ARTS, TRUE }
const HIT_COLORS = [Color("fff2cf"),Color("95d8ff"),Color("ff91cb")]
const BASIC_REACH = 114.0*0.8
const BASIC_HALF_ANGLE = acos(-0.22)-PI/4.0
const SHEATH_REACH = 114.0*1.5
const CHEN_STUN = 2.0
const BLADE_LENGTH = D.BODY*5
const CLAW_PERIOD = 0.42
const CLAW_RAISE = 0.1
const SYNERGY_HASTE = 0.50
const MON_SPEED = 390.0
const ARMOR_DELAY = 3.0
const ARMOR_STEP = 1.25
const ENEMY_HP_SCALE = 2.0
const ENEMY_DEFENSE_SCALE = 1.5
const ELITE_HP_SCALE = 1.65*1.30
const SPIRIT_DURATION = 10.0
const SPIRIT_INTERVAL = 1.0
const SPIRIT_ORBS = 8
const SPIRIT_GAP = 0.105

const Leaders=preload("res://scripts/leaders.gd")
const Sui=preload("res://scripts/sui_roster.gd")
var squad=null
var seat=0
var previous_position=CENTER
var sui=null
var exusiai=preload("res://scripts/exusiai.gd").new()
var texas=preload("res://scripts/texas.gd").new()
var hoshi=preload("res://scripts/hoshiguma.gd").new()
var swire=preload("res://scripts/swire.gd").new()
var lin=preload("res://scripts/lin.gd").new()

func enemy_resistance(base:float) -> float:
	# As in damage_to(), 1.0 is neutral and only the excess is Arts resistance.
	return 1.0+(base-1.0)*ENEMY_DEFENSE_SCALE*difficulty.enemy_scale()

func spawn(pos,kind,boss=-1,skin=-1):
	var elite = room.kind == "elite"
	var life = [32,44,41,82,31,52][kind]*(1.0+depth*0.125+depth*depth*0.0036)
	var radius = 19
	var defense = [1,2,1,6,1,2][kind]+depth*0.18
	var resistance = [1.03,1.08,1.14,1.02,1.17,1.12][kind]+depth*0.009
	if elite:
		life *= ELITE_HP_SCALE
		radius = 23
		defense += 1.5
		resistance += 0.05
	if boss >= 0:
		life = [1190,2070,3380,5230,7760,10850][zone]*(0.62 if zone == 2 else 1.0)
		radius = 36
		defense=4+depth*0.24
		resistance=1.12+depth*0.012
	if boss==5:
		defense*=1.45
		resistance+=0.28
	# Scale the final stats once, including floor growth and elite / boss bonuses.
	life*=ENEMY_HP_SCALE*difficulty.health_scale(elite or boss>=0)
	defense*=ENEMY_DEFENSE_SCALE*difficulty.enemy_scale()
	resistance=enemy_resistance(resistance)
	enemies.append({"p":pos,"skin":maxi(0,skin if skin>=0 else D.ARCHETYPES[zone].find(kind)),
		"pose":0.0,"second":false,"charged":false,"kind":kind,"boss":boss,"hp":life,"max":life,"r":radius,
		"cd":rng.randf_range(0.75,1.55),"flash":0.0,"push":Vector2.ZERO,
		"defense":defense,"resistance":resistance,"stun":0.0,"silence":0.0,"arts_down":0.0,"slow":0.0,
		"step":0,"face":-1,"walk":false,"phase":rng.randf()*6.28})

func nearest(pos):
	var closest = null
	var dist = INF
	for e in enemies:
		var d = pos.distance_squared_to(e.p)
		if d < dist and e.hp>0 and (selected==D.BLEMISHINE or e.get("slumber",0)<=0):
			dist = d
			closest = e
	return closest

func penetration():
	return clampf(stats[7],-0.50,1.0)

func ctrl_scale() -> float:
	return maxf(0.35,1.0+float(rstats.get("ctrl_dur",0.0)))

func mon_max_hp() -> int:
	return maxi(1,roundi(D.MON_HP*maxf(0.35,1.0+float(rstats.get("summon",0.0)))))

# A support can be any occupied seat. The authoritative simulation shares
# their fields without copying one set of timers into every fighter.
func ally_role(id):
	if selected==id and hp>0:return sui
	if squad!=null:
		for f in squad.living:
			if f.selected==id and f.hp>0:return f.sui
	return null

func damage_to(e,amount,kind,arts_ignore=0.0,physical_ignore=0.0):
	var mult=1.0
	match kind:
		Damage.PHYSICAL:mult=maxf(0.25,1.0+float(rstats.get("phys_dmg",0.0)))
		Damage.ARTS:mult=maxf(0.25,1.0+float(rstats.get("arts_dmg",0.0)))
		Damage.TRUE:mult=maxf(0.25,1.0+float(rstats.get("true_dmg",0.0)))
	if room.get("kind","")=="elite" or e.get("boss",-1)>=0:
		mult*=maxf(0.25,1.0+float(rstats.get("elite_dmg",0.0)))
	if (e.get("slow",0.0)>0 or e.get("stun",0.0)>0 or e.get("silence",0.0)>0
			or e.get("arts_down",0.0)>0 or e.get("bind",0)>0 or e.get("tethered",false) or e.get("go_slow",0)>0 or e.get("loft",0)>0 or e.get("slumber",0)>0 or e.get("sunlit",false)):
		mult*=maxf(0.25,1.0+float(rstats.get("ctrl_dmg",0.0)))
	if armor>0 or shield:
		mult*=maxf(0.25,1.0+float(rstats.get("armor_dmg",0.0)))
	if e.get("foxfire",0)>0:mult*=1.30
	amount*=mult
	var remaining=1.0-penetration()
	var chemist=ally_role(D.LODESTAR)
	if chemist!=null and e.has("p"):remaining*=1.0-chemist.weakening(e.p)
	match kind:
		Damage.PHYSICAL:
			var defense=e.defense*(1.0-0.15*e.get("fracture",0))
			return maxf(5.0,amount-defense*remaining*(1.0-physical_ignore))
		Damage.ARTS:
			# 1.0 is the neutral damage multiplier, only the excess is resistance.
			var resist=e.resistance-1.0
			if e.get("ignited",0.0)>0:resist=maxf(0.0,resist-0.20)
			elif e.get("arts_down",0.0)>0:remaining*=0.70
			return amount/(1.0+resist*remaining*(1.0-arts_ignore))
	return amount

func strike(e,amount,kind=Damage.PHYSICAL,knock=0.0,number_offset=0.0,arts_ignore=0.0,final_scale=1.0,physical_ignore=0.0):
	if e.hp<=0 or (e.get("slumber",0)>0 and selected!=D.BLEMISHINE):return
	# Apply on hit before checking deaths, including a lethal first hit.
	if selected==D.TEXAS and buffs[0]>0:e.silence=5.0*ctrl_scale()
	var value=damage_to(e,amount,kind,arts_ignore,physical_ignore)*final_scale
	if training.active:
		training.damage+=value
		training.hits+=1
	else:e.hp-=value
	Leaders.change_phase(self,e)
	e.flash=0.115
	if knock>0 and not training.active:
		e.push=player.direction_to(e.p)*knock*(0.2 if e.boss>=0 else 1.0)
	var cutting=selected==D.HOSHIGUMA and final_scale<1.0
	var p=e.p+Vector2(rng.randf_range(-9,9)+[-14,14,0][kind]+number_offset,-46-kind*12)
	if selected==D.EXUSIAI:p=exusiai.number_pos(e,run_time)
	elif selected in [D.DUSK,D.LING,D.CHONGYUE,D.WANG] or Sui.SIRACUSA.has(selected) or Sui.HIGASHI.has(selected) or Sui.URSUS.has(selected) or Sui.STUDENTS.has(selected) or Sui.IBERIA.has(selected) or Sui.KAZIMIERZ.has(selected):p=sui.number_pos(e,run_time)
	elif cutting:
		# Alternate short-lived labels. Keep each cut visible without a
		# solid column of numbers over the target and incoming shots.
		var side=1 if e.p.x>=player.x else -1
		var slot=(e.get("cut_slot",0)+1)%3 if run_time-e.get("cut_at",-1.0)<0.23 else 0
		e.cut_slot=slot
		e.cut_at=run_time
		p=e.p+Vector2([4,24,-16][slot]*side,-50)
	if e.get("loft",0)>0:p.y-=31
	if e.stun>0:p.x+=58 if e.p.x>=player.x else -58
	add_effect("num",p,HIT_COLORS[kind],14 if cutting else 16,0.29 if cutting else 0.48,str(roundi(value)))
	if e.hp<=0:
		kills+=1
		if selected==D.SWIRE:swire.earn()
		if sui!=null:sui.on_kill(self)
		var kh=float(rstats.get("kill_haste",0.0))
		if kh>0:
			for si in 3:
				if buffs[si]<=0:skill_cd[si]=maxf(0.0,skill_cd[si]-kh)
			if sui!=null:sui.refill(self)
		# Slot 4 is an explosive slug only in the Outskirts and Underground.
		if zone in [1,3] and e.boss<0 and e.skin==4 and e.silence<=0:
			Leaders.mark(self,e.p,D.BODY*3,2.0,12,"虫爆",zone==3)
		add_effect("burst",e.p,RED,55,0.38)
		sound("hit",-16)

func action_locked():
	return boss_intro>0 or freeze_left>0 or player_stun>0

# Keyboard, touch and the authoritative host all use this check. Only a
# fully charged Peilin can release a frozen or stunned Lumen.
func skill_locked(slot):
	if not action_locked():return false
	return boss_intro>0 or selected!=D.LUMEN or slot!=1 or sui==null or sui.charges[1]<2

func resist_scale():
	var medic=ally_role(D.LUMEN)
	return 0.5 if (selected==D.NIAN and buffs[2]>0) or (medic!=null and medic.resist(self)) else 1.0

# Only a direct hit that passes the guard can apply a status. Projectile
# power still scales damage to Mon3tr, while operators use the theme tier.
func hurt(_raw,ice=false,fire=false,explosion=false,attacker=null) -> bool:
	if dash_time>0 or hp<=0 or boss_intro>0:return false
	# Each incoming strike can trigger active Thorns, even when a shield or
	# damage grace absorbs it. Passive counters still require a real hit.
	var thorns=selected==D.HOSHIGUMA and buffs[1]>0
	if thorns:hoshi.reflect_hit(self,attacker)
	if selected==D.THORNS:sui.retaliate(self,attacker)
	if hurt_time>0:return false
	if fire and rstats.get("fire_blast_ward",false):
		add_effect("num",player-Vector2(0,58),GOLD,17,0.48,"免疫火焰")
		return false
	hurt_time=D.HIT_GRACE[selected]
	if shield:
		shield=false
		add_effect("ring",player,WHITE,96,0.34)
		add_effect("num",player-Vector2(0,60),WHITE,19,0.56,"抵挡")
		sound("step")
		return false
	# Only a live operator can provide a squad talent. The shared grace
	# interval prevents rolling repeatedly against one contact frame.
	var captain=ally_role(D.FLAMETAIL)
	if captain!=null:
		for ally in combatants():
			if ally.hp>0 and ally.selected==D.FLAMETAIL and captain.dodge(ally,self,ice or fire or explosion):return false
	if Sui.KAZIMIERZ.has(selected) and attacker!=null:
		for ally in combatants():
			if ally.hp>0 and ally.selected==D.MLYNAR:ally.sui.reflect(ally,self,attacker)
	var base_loss=1+floori(zone/2.0)
	if cc.active:base_loss=1+cc.mods.get("damage",0)
	var loss=base_loss
	var keep_armor_timer=false
	if explosion and rstats.get("fire_blast_ward",false):
		loss=maxi(1,roundi(base_loss*(1.0-D.Relics.BLAST_REDUCTION)))
		keep_armor_timer=(base_loss==1)
	if selected==D.HOSHIGUMA:
		if not thorns:hoshi.reflect_hit(self,attacker)
		if hoshi.block_hit(self):return false
		if buffs[0]>0:loss=maxi(1,loss-1)
	if selected==D.LIN:
		loss=lin.absorb(self,loss)
		if loss==0:return false
	if selected==D.HELLAGUR and not (ice or fire or explosion) and sui.dodge(self):return false
	if sui!=null:
		loss=sui.defend(self,loss,attacker)
		if loss==0:return false
	var chemist=ally_role(D.LODESTAR)
	if chemist!=null:
		loss=chemist.protect(self,loss,attacker)
		if loss==0:return false
	take_points(loss,keep_armor_timer)
	if ice and freeze_left<=0 and not rstats.get("frost_immune",false):
		if chill_left>0:
			chill_left=0.0
			freeze_left=FREEZE_DURATION*resist_scale()
			motion.reset()
			end_sequence()
			add_effect("burst",player+Vector2.UP*23,Leaders.ICE,58,0.3)
		else:
			chill_left=5.0*resist_scale()
			slow_time=1.5*resist_scale()
	if fire and not rstats.get("fire_blast_ward",false):
		if burn_left<=0:burn_tick=2.0
		burn_left=4.0
	return true

func take_points(loss,keep_armor_timer=false):
	if dash_time>0:return
	if selected==D.FARTOOTH and loss>0:sui.still=0.0
	var had_armor=armor>0
	var absorbed=mini(loss,armor)
	armor-=absorbed
	var hp_loss=loss-absorbed
	var gated=false
	if had_armor and hp_loss>0 and rstats.get("shield_gate",false):
		hp_loss=0
		gated=true
	hp=maxi(0,hp-hp_loss)
	if not keep_armor_timer:
		armor_wait=maxf(armor_wait,ARMOR_DELAY)
	flash=0.16
	sound("hurt")
	var shown=absorbed+hp_loss
	var side=58 if player.x<640 else -58
	add_effect("num",player+Vector2(side,-41),Color.SKY_BLUE if hp_loss==0 else RED,22,0.72,"-%d"%shown)
	if gated:
		add_effect("num",player-Vector2(0,62),MINT,18,0.68,"护盾抵消")
	if hp<=0 and selected==D.DOMINION:sui.on_fall(self)
	if hp<=0 and revive_charges_left()>0:
		trigger_revive()

func trigger_revive():
	revive_used+=1
	hp=maxi(1,ceili(max_hp*D.Relics.REVIVE_FRACTION))
	if can_restore_armor():
		armor=mini(max_armor,maxi(armor,ceili(max_armor*D.Relics.REVIVE_FRACTION)))
	chill_left=0.0
	freeze_left=0.0
	burn_left=0.0
	burn_tick=0.0
	player_stun=0.0
	knockback=Vector2.ZERO
	slow_time=0.0
	hurt_time=D.Relics.REVIVE_GRACE
	add_effect("ring",player,GOLD,132,0.55)
	add_effect("num",player-Vector2(0,66),GOLD,22,0.95,"绝境复苏")
	sound("heal")

func attack_power():
	var bonus=2.5 if selected==0 and buffs[2]>0 else 0.0
	if selected==D.EXUSIAI and buffs[2]>0:bonus=0.10
	if selected==D.TEXAS:
		if buffs[0]>0:bonus+=0.70
		if buffs[1]>0:bonus+=0.50
	if selected==D.HOSHIGUMA:
		if buffs[0]>0:bonus+=0.40
		if buffs[2]>0:bonus+=1.00
	if selected==D.LIN:
		if buffs[0]>0:bonus+=0.60
		if buffs[2]>0:bonus+=0.95
	if sui!=null:bonus+=sui.power_bonus(self)
	var atk_pct=stats[0]+floori(coins/5.0)*float(rstats.get("coin_atk",0.0))
	if hp*2<=max_hp:atk_pct+=float(rstats.get("low_hp_atk",0.0))
	return hero[7]*difficulty.base_attack()*maxf(0.25,1.0+atk_pct)*(1.0+bonus)

func attack_rate():
	var rate=1.0+stats[1]+floori(coins/5.0)*float(rstats.get("coin_aspd",0.0))
	var chemist=ally_role(D.LODESTAR)
	if chemist!=null:rate+=chemist.horizon(self,player)
	if selected==0 and buffs[0]>0:rate+=0.30
	if selected==D.EXUSIAI and buffs[2]>0:rate+=0.20
	if selected==2:
		if buffs[0]>0:rate+=0.20
		if buffs[1]>0:rate+=SYNERGY_HASTE
	if selected==D.HOSHIGUMA and buffs[2]>0:return maxf(0.35,rate+0.40)*hoshi.CUTS
	if selected==D.LIN:
		if buffs[1]>0:rate+=0.60
		if buffs[0]>0:rate/=1.35
	if sui!=null:rate=sui.rate(self,rate)
	return maxf(0.35,rate)

func spell_type():
	return Damage.TRUE if selected==0 and buffs[2]>0 else Damage.ARTS

func skill_power():
	return attack_power()*skill_dmg_scale()

func projectile(origin,dir,velocity,power,ally,color,radius=6,orb=false):
	if cc.active and not ally:velocity*=1.0+cc.mods.get("bullet",0)
	var chimera=ally and selected==0 and buffs[2]>0
	if chimera:
		radius*=1.5
		color=Color("ff143e")
	bullets.append({"p":origin,"v":dir*velocity,"power":power,"ally":ally,
		"owner":seat if ally else 0,"color":color,"r":radius,"style":"","orb":orb,"chimera":chimera,"kind":spell_type() if ally else -1,"life":6.0})

func target():
	var e=sui.priority(self) if selected in [D.ROSA,D.BLEMISHINE,D.FARTOOTH] else nearest(player)
	if selected==D.FARTOOTH and e==null:e=nearest(player)
	if e!=null:
		aim=player.direction_to(e.p)
		if aim.is_zero_approx():aim=Vector2.RIGHT*facing
		if abs(aim.x)>0.025:facing=1 if aim.x>0 else -1
	return e

func in_slash(p,radius):
	var offset=p-player
	return offset.length()<=BASIC_REACH+radius and (offset.is_zero_approx() or offset.normalized().dot(aim)>=cos(BASIC_HALF_ANGLE))

func spirit_active() -> bool:
	return selected==0 and buffs[1]>0

func attack_blocked():
	return spirit_active() or (sui!=null and sui.blocking(self))

func attack():
	if action_locked() or attack_blocked():return
	target()
	attack_time=hero[8]/attack_rate()
	if selected==D.EXUSIAI:
		exusiai.attack(self)
		return
	if selected==D.TEXAS:
		texas.attack(self)
		return
	motion.strike(aim,attack_time*0.73)
	if sui!=null:
		sui.attack(self)
	elif selected==D.HOSHIGUMA:
		hoshi.attack(self)
	elif selected==D.SWIRE:
		swire.attack(self)
	elif selected==D.LIN:
		lin.attack(self)
	elif selected==D.CHEN:
		sound("slash",-14)
		add_effect("sweep",player,Color.WHITE,BASIC_REACH,motion.duration,"",aim.angle())
		fx.back().side=signf(aim.x) if absf(aim.x)>0.025 else facing
		melee_sweep(attack_power(),Damage.PHYSICAL,170)
	else:
		projectile(player,aim,700,attack_power(),true,tint,8)
		sound("shot",-16)

func can_clear_shot(b):
	return dash_time<=0 and not b.ally and b.style!="javelin"

func melee_sweep(power,kind,knock):
	for b in bullets.duplicate():
		if can_clear_shot(b) and in_slash(b.p,b.r):
			add_effect("burst",b.p,WHITE,24,0.18)
			bullets.erase(b)
	for e in enemies:
		if e.hp>0 and in_slash(e.p,e.r):
			strike(e,power,kind,knock)
	for c in crates.duplicate():
		if in_slash(c,20):break_box(c)

func blade_lane(p,radius):
	# Local coordinates of the 5 x 1 strip, including collision circles at its edges.
	var local=(p-player).rotated(-aim.angle())
	var contact=local.clamp(Vector2(0,-D.BODY/2),Vector2(BLADE_LENGTH,D.BODY/2))
	return local.distance_squared_to(contact)<=radius*radius

func dual_strike(e,amount):
	strike(e,amount,Damage.PHYSICAL)
	strike(e,amount,Damage.ARTS)

func draw_blade():
	add_effect("lane",player,tint,BLADE_LENGTH,0.64,"",aim.angle())
	for e in enemies:
		if e.hp>0 and blade_lane(e.p,e.r):
			dual_strike(e,skill_power()*3.0)
			e.stun=maxf(e.stun,CHEN_STUN*ctrl_scale())
			e.push=Vector2.ZERO
	for b in bullets.duplicate():
		if can_clear_shot(b) and blade_lane(b.p,b.r):
			add_effect("burst",b.p,WHITE,24,0.25)
			bullets.erase(b)
	sound("slash")

func cast(idx,automated=false):
	if state!="play" or hp<=0 or boss_intro>0:return
	if skill_locked(idx):return
	if sui!=null and sui.automatic(idx)!=automated:return
	if buffs[idx]>0:
		if sui!=null and sui.cancel(self,idx):sound("step")
		if selected==D.SWIRE and idx==2:swire.cash_out(self)
		if selected==D.LIN and idx==0:
			buffs[0]=0.0
			sound("step")
		return
	if skill_cd[idx]>0 and (sui==null or not sui.available(idx)):return
	if sui!=null:
		var blocked=sui.reason(self,idx)
		if blocked!="":
			toast(blocked)
			return
	if selected==D.SWIRE:
		var reason=swire.reason(self,idx)
		if reason!="":
			toast(reason)
			return
	var e=nearest(player)
	if selected==1 and idx==0 and (e==null or e.p.distance_to(player)>SHEATH_REACH+e.r):
		toast("目标不在鞘击范围内")
		return
	if e==null and ((selected==0 and idx==1) or (selected==1 and idx==2)):
		toast("当前没有目标")
		return
	target()
	# Instant defensive buffs must not restart an in-flight verdict.
	if selected not in [D.ZIMA,D.ROSA] and (selected!=D.PENANCE or not (sui.pending and sui.judgment)):
		motion.strike(aim,0.28)
	if selected==0:amiya_cast=1.05
	if sui!=null:sui.spend(self,idx)
	else:skill_cd[idx]=hero[9][idx][1]/haste_scale()
	sound("cast")
	fx=fx.filter(func(f):return f.kind!="skill")
	var above_umbrella=selected in [D.MIZUKI,D.LUMEN] and (idx==2 or buffs[2]>0)
	add_effect("skill",player-Vector2(0,116 if above_umbrella else 78),tint,19,0.7,hero[9][idx][0])
	if sui!=null:
		sui.cast(self,idx)
		return
	if selected==D.EXUSIAI:
		exusiai.cast(self,idx)
		return
	if selected==D.TEXAS:
		texas.cast(self,idx)
		return
	if selected==D.HOSHIGUMA:
		hoshi.cast(self,idx)
		return
	if selected==D.SWIRE:
		swire.cast(self,idx)
		return
	if selected==D.LIN:
		lin.cast(self,idx)
		return
	match selected*3+idx:
		0:
			buffs[0]=5.0
			add_effect("ring",player,tint,90,0.4)
		1:
			buffs[1]=SPIRIT_DURATION
			emit_orb()
		2:
			buffs[2]=10.0
			add_effect("burst",player,Color("ff4060"),118,0.46)
		3:
			e.stun=CHEN_STUN*ctrl_scale()
			e.push=Vector2.ZERO
			strike(e,skill_power()*2)
			add_effect("sheath",player,Color("ffe11b"),SHEATH_REACH,motion.duration,"",aim.angle())
			fx.back().side=facing
			fx.back().hit=e.p
		4:draw_blade()
		5:
			ult_count=10
			ult_wait=0
			slash_target=e
		6:
			regen(1)
			shield=true
			buffs[0]=10.0
			if not mon.is_empty():
				var cap=mon_max_hp()
				var restored=mini(cap-mon.hp,30)
				mon.hp+=restored
				if restored>0:
					add_effect("num",mon.p+Vector2.UP*90,MON_GREEN,18,0.72,"+%d"%restored)
					add_effect("heal",mon.p+Vector2.UP*36,MINT,32,0.48)
					fx.back().source=player+Vector2.UP*18
			sound("heal")
			add_effect("ring",player,WHITE,80,0.32)
		7,8:
			buffs[idx]=10.0 if idx==1 else 15.0
			if mon.is_empty():
				mon={"p":clamp_pos(player+aim*75,30),"hp":mon_max_hp(),"face":facing,"cd":0.0,"immune":0.0,
					"raise":0.0,"swipe":Vector2.ZERO,"span":0.0}
			add_effect("burst",mon.p,MON_GREEN,86,0.36)

func emit_orb():
	if target()==null:return
	projectile(player,aim,595,skill_power()*0.80,true,Color("f3294b"),11,true)
	sound("shot",-18)

func tick_spirit(before,after):
	if action_locked() or enemies.is_empty():return
	# Use the saved buff clock so crossing rooms and loading cannot restart a volley.
	# Cast already emitted t=0. Visit only shots in (start, stop].
	var start=SPIRIT_DURATION-before+0.00001
	var stop=SPIRIT_DURATION-after+0.00001
	var wave=floorf(start/SPIRIT_INTERVAL)*SPIRIT_INTERVAL
	while wave<=stop and wave<SPIRIT_DURATION:
		for shot in SPIRIT_ORBS:
			var at=wave+shot*SPIRIT_GAP
			if at>stop:break
			if at<=start:continue
			emit_orb()
			if shot==0:motion.strike(aim,0.28)
		wave+=SPIRIT_INTERVAL

func end_sequence():
	if Sui.STUDENTS.has(selected) or selected==D.IRENE:sui.stop(self)
	elif sui!=null:sui.cancel_sequence()
	exusiai.volleys.clear()
	texas.reset()
	swire.stop()
	ult_count=0
	slash_target=null

func tick_status(dt):
	if (Sui.SIRACUSA.has(selected) or Sui.URSUS.has(selected) or Sui.STUDENTS.has(selected) or Sui.IBERIA.has(selected) or Sui.KAZIMIERZ.has(selected)) and hp>0:sui.window(self,dt)
	var previous_spirit=buffs[1]
	var previous_rain=buffs[2]
	# Armor wait is stored in seconds at the permanent rate. Apply Thorns to
	# the portion of this step with the buff, including a partly filled bar.
	var armor_elapsed=dt+minf(dt,buffs[1])*thorns_regen_bonus()
	for i in 3:
		# Only the part of this step after the active window counts as cooldown.
		if selected in [D.VIY,D.LUMEN] and i==2 and buffs[2]>0:continue # Stored rounds have no time limit.
		var elapsed=maxf(0.0,dt-buffs[i])
		skill_cd[i]=maxf(0.0,skill_cd[i]-elapsed)
		if skill_cd[i]<0.00001:skill_cd[i]=0.0
		buffs[i]-=dt
		if buffs[i]<0.00001:buffs[i]=0.0
	if selected==D.HOSHIGUMA and buffs[1]<=0:hoshi.guards=0
	if selected==D.SWIRE and previous_rain>0:
		swire.income(minf(dt,previous_rain))
		if buffs[2]<=0 and not action_locked():
			swire.cash_out(self)
	if selected==D.LIN:lin.tick(self,dt)
	if selected==0 and previous_spirit>0:
		tick_spirit(previous_spirit,buffs[1])
	if selected==D.TEXAS and previous_rain>0:
		texas.tick_rain(self,previous_rain,buffs[2])
	chill_left=maxf(0,chill_left-dt)
	if chill_left<0.00001:chill_left=0.0
	if freeze_left>0:
		freeze_left-=dt
		if freeze_left<=0.00001:
			freeze_left=0.0
			add_effect("thaw",player+Vector2.UP*22,Leaders.ICE,72,0.42)
	if armor<max_armor and can_restore_armor():
		armor_wait-=armor_elapsed
		if armor_wait<=0.00001:
			armor+=1
			armor_wait=ARMOR_STEP/armor_relic_scale() if armor<max_armor else 0.0
			add_effect("ring",player,Color.SKY_BLUE,36,0.19)

	# Keep the tick cadence across refreshes. Include the final tick at 4 s.
	if burn_left>0:
		if rstats.get("fire_blast_ward",false):
			burn_left=0.0
			burn_tick=0.0
		else:
			burn_tick-=minf(burn_left,dt)
			burn_left-=dt
			while burn_tick<=0.00001 and hp>0:
				take_points(1)
				burn_tick+=2.0
			if burn_left<=0.00001:
				burn_left=0.0
				burn_tick=0.0
	if sui!=null:sui.tick(self,dt)

func special_tick(dt):
	if selected==D.EXUSIAI:exusiai.tick(self,dt)
	if selected==D.TEXAS:texas.tick_combo(self,dt)
	if selected==D.SWIRE:swire.tick(self,dt)
	if ult_count>0:
		ult_wait-=dt
		if ult_wait<=0:
			if slash_target==null or slash_target.hp<=0:slash_target=nearest(player)
			if slash_target!=null:
				var pos=slash_target.p
				if ult_count==1:
					dual_strike(slash_target,skill_power()*2.0)
					slash_target.stun=maxf(slash_target.stun,CHEN_STUN*ctrl_scale())
					slash_target.push=Vector2.ZERO
					add_effect("burst",pos,GOLD,98,0.29)
				else:
					strike(slash_target,skill_power()*1.5)
				add_effect("finisher" if ult_count==1 else "cut",pos,tint,137 if ult_count==1 else 94,0.62 if ult_count==1 else 0.35,"",ult_count*1.83)
				sound("slash",-15)
			ult_count-=1
			ult_wait+=0.095
			if ult_count==0:slash_target=null
	if not mon.is_empty():mon_tick(dt)
	if mon.is_empty() or buffs[2]<=0:eye_history.clear()

func mon_power():
	var bonus=0.25 if buffs[1]>0 else 0.0
	if buffs[2]>0:bonus+=3.5
	return attack_power()*(1.0+bonus)*maxf(0.35,1.0+float(rstats.get("summon",0.0)))

func mon_tick(dt):
	if buffs[1]<=0 and buffs[2]<=0:
		dismiss_mon()
		return
	mon.immune-=dt
	# Scale only the claw animation and its cooldown, never flight or immunity.
	var claw_dt=dt*(1.0+SYNERGY_HASTE if buffs[1]>0 else 1.0)
	mon.cd-=claw_dt
	var e=nearest(mon.p)
	var goal=player+Vector2(-74*facing,0) if e==null else e.p
	var dir=mon.p.direction_to(goal)
	if abs(dir.x)>0.02:mon.face=1 if dir.x>0 else -1
	var reach=0 if e==null else 47+e.r
	var distance=mon.p.distance_to(goal)
	# Raise the claws on the approach or during the last part of recovery.
	if e!=null and mon.cd<=CLAW_RAISE and distance<=reach+MON_SPEED*CLAW_RAISE:
		mon.raise=minf(CLAW_RAISE,mon.raise+claw_dt)
	else:
		mon.raise=0.0
	if distance>reach:
		mon.p=clamp_pos(mon.p.move_toward(goal,MON_SPEED*dt),28)
	elif e!=null and mon.cd<=0 and is_equal_approx(mon.raise,CLAW_RAISE):
		mon.cd=CLAW_PERIOD
		mon.raise=0.0
		mon.span=distance
		mon.swipe=dir if not dir.is_zero_approx() else Vector2.RIGHT*mon.face
		strike(e,mon_power()*skill_dmg_scale(),Damage.TRUE if buffs[2]>0 else Damage.PHYSICAL)
		add_effect("claw",e.p,MON_GREEN,40,0.19,"",mon.swipe.angle())
		sound("slash",-17)

func mon_hurt(raw):
	if mon.is_empty() or mon.immune>0:return
	mon.hp=maxi(0,mon.hp-maxi(1,roundi(raw*0.45)))
	mon.immune=0.48
	if mon.hp<=0:dismiss_mon()

func dismiss_mon():
	eye_history.clear()
	add_effect("burst",mon.p,MON_GREEN,74,0.33)
	mon={}

func mark_ground(pos,radius,delay,damage,ice=false):
	warnings.append({"p":pos,"r":radius,"time":delay,"life":delay,"power":damage,"ice":ice})

func fan(e,count,spread,velocity,power,color=RED):
	var angle = e.p.angle_to_point(player)
	for j in count:
		var offset = (j-(count-1)/2.0)*spread
		projectile(e.p,Vector2.from_angle(angle+offset),velocity,power,false,color,7)

func spiral(e,count,angle,velocity,color=RED):
	for i in count:
		projectile(e.p,Vector2.from_angle(angle+i*TAU/count),velocity,10,false,color,7)

# Keep the original attacker through fans, delayed impacts and phase changes.
func tracks_attacker():
	return squad!=null or selected in [D.HOSHIGUMA,D.NIAN,D.YU,D.HARUKA,D.TALULAH,D.TOSKA,D.DOMINION,D.LODESTAR,D.THORNS,D.MLYNAR]

func tag_attack(e,first_shot,first_warning):
	if e==null or not tracks_attacker():return
	for i in range(first_shot,bullets.size()):bullets[i].attacker=e
	for i in range(first_warning,warnings.size()):
		warnings[i].attacker=e
		if squad!=null:warnings[i].tracked=seat

func boss_attack(e):
	var first_shot=bullets.size()
	var first_warning=warnings.size()
	Leaders.attack(self,e)
	tag_attack(e,first_shot,first_warning)

func foe_attack(e):
	var first_shot=bullets.size()
	var first_warning=warnings.size()
	e.pose=0.21
	var elite=room.kind=="elite"
	e.cd=rng.randf_range(1.8,2.4)*(0.86 if elite else 1.0)/(1.0+0.005*depth)
	var extra=(2 if elite else 0)+(2 if depth>=16 else 0)
	match e.kind:
		0:e.push=e.p.direction_to(player)*352
		1:
			var first=bullets.size()
			fan(e,3+extra,0.27,231,8)
			for i in range(first,bullets.size()):bullets[i].style="arrow"
		2:fan(e,5+extra,0.31,172,7,Color("e7a4ff"))
		3:
			mark_ground(e.p,105,0.9,12)
			spiral(e,6+extra,e.phase,149)
		4:
			mark_ground(player,66,1.04,9)
			fan(e,3+extra,0.44,165,8)
		5:
			for ally in enemies:
				if ally!=e and ally.hp>0:
					ally.hp=minf(ally.max,ally.hp+ally.max*0.05)
					add_effect("ring",ally.p,MINT,38,0.32)
			fan(e,3+extra,0.29,194,7)
	tag_attack(e,first_shot,first_warning)
	sound("bolt",-21)

func combatants():
	return [self] if squad==null else squad.living

func foes_tick(dt):
	var chemist=ally_role(D.LODESTAR)
	for e in enemies:
		if e.hp <= 0:
			continue
		e.pose=maxf(0,e.pose-dt)
		if squad!=null:squad.update_marks(e,dt)
		elif Sui.SIRACUSA.has(selected) or selected==D.TALULAH:sui.update_marks(e,dt)
		for key in ["silence","arts_down","slow"]:
			if e[key]>0:
				e[key]-=dt
				if e[key]<0.00001:e[key]=0.0
		var asleep=e.get("slumber",0.0)>0
		if asleep:
			e.slumber-=dt
			if e.slumber<=0.00001:e.erase("slumber")
		var suspended=e.get("loft",0.0)>0
		if suspended:
			e.loft=maxf(0.0,e.loft-dt)
			if e.loft<0.00001:
				e.erase("loft")
				e.erase("loft_duration")
		if asleep or suspended or e.stun>0 or training.active:
			e.stun=maxf(0,e.stun-dt)
			if e.stun<0.00001:e.stun=0.0
			e.flash-=dt
			e.walk=false
			if training.active:e.push=Vector2.ZERO
			continue
		if e.boss==6 and not rain.is_empty():
			e.walk=false
			e.flash-=dt
			continue
		var target_actor = self if squad==null else squad.closest(e.p)
		var dist = e.p.distance_to(target_actor.player)
		var dir = e.p.direction_to(target_actor.player)
		e.face = 1 if dir.x>0 else -1
		var tempo=1.0+cc.mods.get("tempo",0) if cc.active else 1.0
		if chemist!=null:tempo*=1.0-chemist.horizon(self,e.p)
		e.cd-=dt*tempo*(0.85 if e.get("domain",false) else 1.0)
		e.flash -= dt
		var boss = e.boss>=0
		var velocity = [113,69,64,62,81,69][e.kind]+depth*1.06
		var desired = [0,265,300,0,275,315][e.kind]
		if boss:
			velocity = (54 if not e.second else 106) if e.boss==5 else 78+zone*6
			desired = [231,118,322,306,231,30,175][e.boss]
		if cc.active:velocity*=1.0+cc.mods.get("move",0)
		if e.slow>0:velocity*=0.20
		if e.get("go_slow",0)>0:velocity*=0.50
		var move = dir if dist>desired else dir.orthogonal()*0.47*sin(clock+e.phase)
		if dist<desired*0.65:
			move -= dir*0.62
		if e.get("fear",0)>0:move=-dir
		for other in enemies:
			if other != e and e.p.distance_to(other.p)<e.r+other.r+9:
				move += other.p.direction_to(e.p)*1.28
		if e.cd<=0 and e.get("fear",0)<=0:
			if boss:
				target_actor.boss_attack(e)
			elif e.kind not in [0,3] or dist<150:
				target_actor.foe_attack(e)
		if e.get("sunlit",false) or e.get("bind",0)>0 or e.get("tethered",false) or (e.boss==5 and warnings.any(func(w):return w.get("type","") in ["直投",Leaders.Patriot.RING])):
			move=Vector2.ZERO
			e.push=Vector2.ZERO
		e.walk = move.length()>0.3
		e.p = clamp_pos(e.p+(move.limit_length()*velocity+e.push)*dt,e.r)
		e.push = e.push.lerp(Vector2.ZERO,minf(1,dt*6))
		for c in crates.duplicate():
			if e.p.distance_to(c)<e.r+23:
				break_box(c)
		for actor in combatants():
			if not actor.mon.is_empty() and actor.mon.p.distance_to(e.p)<e.r+24:
				actor.mon_hurt(12 if boss else 8)
			var gap = dist if squad==null else e.p.distance_to(actor.player)
			if gap<e.r+17 and rain.is_empty() and actor.hurt_time<=0:
				actor.hurt(12 if boss else 8,e.boss==4,e.boss==6,false,e)

func break_box(pos):
	if pos not in crates:return
	crates.erase(pos)
	add_effect("burst",pos,GOLD,38,0.25)
	box_reward(pos,rng.randi_range(0,99))

func box_reward(pos,roll):
	var mult=maxf(0.0,1.0+float(rstats.get("crate_bonus",0.0)))
	var med_cap=roundi(1.0*mult)-1
	var coin_cap=mini(95,roundi(11.0*mult)-1)
	if roll<=med_cap:
		regen(2)
		add_effect("medkit",pos,MINT,42,0.75)
		sound("heal")
	elif roll<=coin_cap:
		coins+=1
		add_effect("num",pos,GOLD,19,0.7,"金币 +1")
		sound("coin")

func straight_hit(b,from):
	var point=Geometry2D.get_closest_point_to_segment(player,from,b.p)
	if dash_time<=0 and point.distance_to(player)<=14+b.r:
		if hurt(b.power,false,false,false,b.get("attacker")):
			knockback=b.v.normalized()*1370
			player_stun=2.0*resist_scale()
			motion.reset()
			end_sequence()
		add_effect("burst",point,RED,60,0.31)
		return true
	return false

func straight_impact(b,from):
	for actor in combatants():
		if actor.straight_hit(b,from):return true
	if not FIELD.has_point(b.p):
		var edge=b.p.clamp(FIELD.position,FIELD.end)
		wall_shake=0.32
		add_effect("impact",edge,GOLD,64,0.46)
		sound("boom")
		return true
	return false

func hazards_tick(dt,player_from=player):
	for actor in combatants():
		if actor.motion.guard_arc!=null and actor.dash_time<=0:
			actor.motion.guard_arc.trail.p=actor.player
		for effect in actor.fx:
			if effect.kind!="frost":continue
			for other in combatants():
				if other.dash_time<=0 and not other.rstats.get("frost_immune",false) and effect.p.distance_to(other.player)<effect.size:
					other.slow_time=maxf(other.slow_time,0.28)
	# Shots released by an expiring warning start moving on the next tick.
	var active_bullets=bullets.size()
	if not rain.is_empty():Leaders.tick_rain(self,dt)
	for w in warnings.duplicate():
		w.time-=dt
		if w.get("type","")=="C4" and w.time>1.05:
			var tracked=self if squad==null else squad.members.get(w.get("tracked",0),self)
			w.p=clamp_pos(tracked.player+w.offset,12)
		if w.time<=0.00001:
			var first_shot=bullets.size()
			var first_warning=warnings.size()
			Leaders.resolve(self,w)
			tag_attack(w.get("attacker"),first_shot,first_warning)
			warnings.erase(w)
	for i in range(active_bullets-1,-1,-1):
		var shooter=self if squad==null else squad.members.get(bullets[i].get("owner",0),self)
		shooter.advance_shot(i,dt,player_from)

func advance_shot(i,dt,player_from):
	var b=bullets[i]
	var previous=b.p
	var flight=dt
	if b.style in ["iberia","quill"]:
		flight=minf(b.life,maxf(0.0,dt-b.delay))
		b.delay=maxf(0.0,b.delay-dt)
		if flight<=0:return
	if b.style in ["tracer","harpoon"] and b.delay>0:
		flight=maxf(0.0,dt-b.delay)
		b.delay=0.0
	if b.get("focus")!=null and b.focus.hp>0:
		b.v=previous.direction_to(b.focus.p)*b.v.length()
	b.p+=b.v*flight
	if b.style in ["siracusa","ursus","harpoon","iberia","quill"]:
		if b.style!="siracusa":b.age+=flight
		b.life-=flight
		if sui.impact(self,b,previous) or not FIELD.grow(12).has_point(b.p) or b.life<=0:
			bullets.remove_at(i)
		return
	# A dash is transparent to the projectile. A crossing never spends
	# lifetime, but the arena, crates and Mon3tr still have collisions.
	var crossing=false
	if not b.ally:
		for actor in combatants():
			if actor.dash_time<=0:continue
			var start=player_from if squad==null else actor.previous_position
			if Geometry2D.get_closest_point_to_segment(Vector2.ZERO,previous-start,b.p-actor.player).length()<=14+b.r:
				crossing=true
				break
	if not crossing:b.life-=flight
	if b.style=="tracer":
		if exusiai.impact(self,b,previous) or b.life<=0 or not FIELD.grow(12).has_point(b.p):
			bullets.remove_at(i)
		return
	# Patriot's throw resolves against the player or the wall before any
	# swing or summon can intercept it. Shields still work inside hurt().
	if b.style=="javelin":
		if straight_impact(b,previous) or b.life<=0:bullets.remove_at(i)
		return
	for actor in combatants():
		var start=player_from if squad==null else actor.previous_position
		if actor.selected==D.VIGIL and not b.ally and actor.sui.intercept(actor,b,previous):
			bullets.remove_at(i)
			return
		if actor.motion.guard_arc!=null and actor.motion.guard_arc.parry(actor,b,previous,start):
			bullets.remove_at(i)
			return
	if b.life<=0 or not FIELD.grow(12).has_point(b.p):
		bullets.remove_at(i)
		return
	for actor in combatants():
		var start=player_from if squad==null else actor.previous_position
		if actor.selected in [D.SHU,D.YU] and actor.sui.parry(actor,b,previous,start):
			bullets.remove_at(i)
			return
		if actor.selected==D.YU and actor.sui.intercept(actor,b,previous):
			bullets.remove_at(i)
			return
	for c in crates:
		if c.distance_to(b.p)<24+b.r:
			break_box(c)
			if b.style=="ink_drop":sui.impact(self,b,b.p)
			elif b.style=="go_stone":add_effect("go_impact",b.p,b.color,25,0.25,"",b.v.angle())
			b.life=0
			break
	if b.life>0:
		if b.ally:
			for e in enemies:
				if e.hp>0 and e.p.distance_to(b.p)<e.r+b.r:
					if b.style=="ink_drop":sui.impact(self,b,b.p)
					else:
						strike(e,b.power,b.kind)
						add_effect("go_impact" if b.style=="go_stone" else "burst",b.p,b.color,24,0.21,"",b.v.angle())
					b.life=0
					break
		else:
			for actor in combatants():
				if not actor.mon.is_empty() and actor.mon.p.distance_to(b.p)<22+b.r:
					actor.mon_hurt(b.power)
					b.life=0
					break
				if actor.dash_time<=0 and actor.player.distance_to(b.p)<14+b.r:
					actor.hurt(b.power,b.style=="ice",b.style=="fire",false,b.get("attacker"))
					b.life=0
					break
	if b.life<=0:bullets.remove_at(i)
