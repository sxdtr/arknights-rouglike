extends Node2D

const D = preload("res://scripts/data.gd")
const Plan = preload("res://scripts/floor_plan.gd")
const CENTER = Vector2(640,372)
const FIELD = Rect2(80,120,1120,504)
const DOORS = [Vector2(1200,372),Vector2(640,624),Vector2(80,372),Vector2(640,120)]
const GOLD = Color("ffbf60")
const MINT = Color("6be5d3")
const RED = Color("ff6865")
const WHITE = Color("f7f4eb")
const GRAY = Color("9faab9")
const INK = Color("0e111a")
const SCREEN = Rect2(0,0,1280,720)
const Touch=preload("res://scripts/touch_controls.gd")
var touch=Touch.new()
var checkpoint = preload("res://scripts/checkpoint.gd").new()
var cc=preload("res://scripts/cc_data.gd").new()
var difficulty=preload("res://scripts/difficulty.gd").new()
var rng = RandomNumberGenerator.new()
var pics = {}
var sounds = {}
var music = preload("res://scripts/soundtrack.gd").new()
var silent_web=OS.has_feature("web") and AudioServer.get_driver_name()=="Dummy"
var muted = DisplayServer.get_name() == "headless" or silent_web
var font = SystemFont.new()
var bold = SystemFont.new()
var portraits = {
	"amiya":preload("res://art/portraits/amiya.png"),
	"chen":preload("res://art/portraits/chen.png"),
	"kaltsit":preload("res://art/portraits/kaltsit.png"),
	"texas":preload("res://art/portraits/texas.png"),
	"exusiai":preload("res://art/portraits/exusiai.png"),
	"hoshiguma":preload("res://art/portraits/hoshiguma.png"),
	"swire":preload("res://art/portraits/swire.png"),
	"lin":preload("res://art/portraits/lin.png"),
	"nian":preload("res://art/portraits/nian.png"),
	"dusk":preload("res://art/portraits/dusk.png"),
	"ling":preload("res://art/portraits/ling.png"),
	"chongyue":preload("res://art/portraits/chongyue.png"),
	"shu":preload("res://art/portraits/shu.png"),
	"yu":preload("res://art/portraits/yu.png"),
	"wang":preload("res://art/portraits/wang.png"),
	"lappland":preload("res://art/portraits/lappland.png"),
	"vulpisfoglia":preload("res://art/portraits/vulpisfoglia.png"),
	"penance":preload("res://art/portraits/penance.png"),
	"vigil":preload("res://art/portraits/vigil.png"),
	"bellone":preload("res://art/portraits/bellone.png"),
	"suzuran":preload("res://art/portraits/suzuran.png"),
	"angelina":preload("res://art/portraits/angelina.png"),
	"saga":preload("res://art/portraits/saga.png"),
	"haruka":preload("res://art/portraits/haruka.png"),
	"mizuki":preload("res://art/portraits/mizuki.png"),
	"talulah":preload("res://art/portraits/talulah.png"),
	"toska":preload("res://art/portraits/toska.png"),
	"hellagur":preload("res://art/portraits/hellagur.png"),
	"dominion":preload("res://art/portraits/dominion.png"),
	"viy":preload("res://art/portraits/viy.png"),
	"zima":preload("res://art/portraits/zima.png"),
	"rosa":preload("res://art/portraits/rosa.png"),
	"lodestar":preload("res://art/portraits/lodestar.png"),
	"irene":preload("res://art/portraits/irene.png"),
	"lumen":preload("res://art/portraits/lumen.png"),
	"thorns":preload("res://art/portraits/thorns.png"),
	"mlynar":preload("res://art/portraits/mlynar.png"),
	"nearl":preload("res://art/portraits/nearl.png"),
	"blemishine":preload("res://art/portraits/blemishine.png"),
	"flametail":preload("res://art/portraits/flametail.png"),
	"fartooth":preload("res://art/portraits/fartooth.png")
}
var master_level=10.0
var music_level=8.0
var effects_level=8.0
signal state_changed
var state = "title":
	set(value):
		if value==state:return
		if value=="pause" and state=="play":
			if training.active:Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			pause_skills=false
			pause_time=0.0
		if state=="pause":
			pause_hover=false
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		touch.reset()
		state=value
		state_changed.emit()
var clock = 0.0
var selected = 0
var choice = 0
var hero: Array = D.HEROES[0]
var tint = GOLD
var depth = 1
var zone = 0
var plan = {}
var room = {}
var cell = Vector2i.ZERO
var player = CENTER
var motion = preload("res://scripts/motion.gd").new()
var aim = Vector2.RIGHT
var facing = 1
const DASH_DURATION=0.11
const DASH_COOLDOWN=0.8
const FREEZE_DURATION=2.0
const PLAYER_RADIUS=17.0
const CRATE_CLEARANCE=41.0
var dash_time=0.0
var dash_cd=0.0
var last_move=Vector2.ZERO
var dash_dir=Vector2.ZERO
var dash_start=Vector2.ZERO
var dash_limit=0.0
var hp = 4
var max_hp = 4
var armor = 0
var max_armor = 0
var armor_wait = 0.0
var shield = false
var coins = 0
var item_icons={}
var kills = 0
var stats = []
var rstats = {}
var revive_used = 0
var pause_scroll = 0
var pause_skills=false
var pause_hover=false
var pause_time=0.0
var tier_pools = [[],[],[],[],[]]
var inventory = []
var enemies = []
var crates = []
var bullets = []
var warnings = []
var fx = []
var attack_time = 0.0
var skill_cd = [0.0,0.0,0.0]
var hurt_time = 0.0
var buffs = [0.0,0.0,0.0]
var slash_target = null
var mon = {}
const MON_GREEN = Color("baff53")
var ult_count = 0
var ult_wait = 0.0
var slow_time = 0.0
const BOSS_INTRO_TIME=1.65
var smooth_camera=true
var boss_intro=0.0
var rain={}
var chill_left=0.0
var freeze_left=0.0
var burn_left=0.0
var burn_tick=0.0
var player_stun=0.0
var knockback=Vector2.ZERO
var wall_shake=0.0
var eye_history=[]
var amiya_cast=0.0
var door_delay = 0.0
var message = ""
var message_time = 0.0
var options = []
var flash = 0.0
var run_time = 0.0
var training=preload("res://scripts/training.gd").new()

func _ready():
	rng.randomize()
	if silent_web:music.playback_enabled=false
	for f in [font,bold]:
		f.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei","Arial"])
	bold.font_weight = 700
	if OS.has_feature("web") or OS.has_feature("mobile") or touch.enabled:
		# Browsers cannot enumerate installed CJK fonts. Embed the used glyphs.
		var ui_font=preload("res://art/fonts/NotoSansSC-UI.ttf")
		var weight=TextServerManager.get_primary_interface().name_to_tag("weight")
		font=FontVariation.new()
		font.base_font=ui_font
		font.variation_opentype={weight:500}
		bold=FontVariation.new()
		bold.base_font=ui_font
		bold.variation_opentype={weight:700}
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	for operator in D.HEROES:
		var id = operator[4]
		pics[id] = load("res://art/pixel/"+id+".tres")
	for t in 5:tier_pools[t].clear()
	for id in range(-1,D.ITEMS.size()):
		if id>=0:tier_pools[D.item_tier(id)].append(id)
		var name_in_shop="medkit" if id==-1 else "item_%02d"%id
		var override_path="res://art/items/"+name_in_shop+".png"
		if ResourceLoader.exists(override_path):item_icons[id]=load(override_path)
	for i in 6:
		var squad="squad"+str(i)
		var path="res://art/pixel/enemies/"+squad+".png"
		pics[squad]=load(path)
	for key in ["chest","crate","stone"]:
		pics[key] = load("res://art/pixel/"+key+".svg")
	for key in ["hit","shot","slash","hurt","boom","step","cast","bolt","coin","clear","over","heal","gate"]:
		sounds[key] = load("res://audio/sfx/"+key+".wav")
	add_child(music)

func sync_music():
	match state:
		"title","help":music.switch_to("title")
		"select","profile","deck","terminal":music.switch_to("selection")
		"cc_theme","cc_tree","cc_result":music.switch_to("cc_lobby")
		"play","reward","win","lost":
			var boss = state=="play" and room.get("kind","")=="boss" and not room.get("cleared",true)
			music.switch_to("theme_%d_%s" % [zone+1,"boss" if boss else "field"])
		# Pausing or opening an event keeps the current music playing.

func apply_output():
	if silent_web:return
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(master_level/10.0,0.00001)))
	AudioServer.set_bus_mute(0,muted or master_level<=0)

func apply_effects():
	# Update already playing one-shots, preserving each sound's original trim.
	for child in get_children():
		if child is AudioStreamPlayer and child.has_meta("base_gain"):
			child.volume_linear=child.get_meta("base_gain")*effects_level/8.0

func sound(key:String, gain = -10.0):
	if silent_web or muted or master_level<=0 or effects_level==0 or get_child_count() > 22:
		return
	var s = AudioStreamPlayer.new()
	add_child(s)
	s.stream = sounds[key]
	s.set_meta("base_gain",db_to_linear(gain))
	s.volume_linear=db_to_linear(gain)*effects_level/8.0
	s.finished.connect(s.queue_free)
	s.play()

func toast(info):
	message = info
	message_time = 1.8

func add_effect(kind,pos,color,size,duration,text="",angle=0.0):
	fx.append({"kind":kind,"p":pos,"color":color,"size":size,"time":duration,"life":duration,"text":text,"angle":angle})

func regen(amount):
	var before = hp
	hp = mini(max_hp,hp+amount)
	if hp > before:
		add_effect("num",player-Vector2(0,42),MINT,20,0.75,"+%d"%roundi(hp-before))

func default_rstats() -> Dictionary:
	return {
		"phys_dmg":0.0,"arts_dmg":0.0,"true_dmg":0.0,"elite_dmg":0.0,
		"ctrl_dur":0.0,"ctrl_dmg":0.0,"dash_haste":0.0,"summon":0.0,
		"armor_cap":0,"armor_dmg":0.0,"low_hp_atk":0.0,
		"coin_atk":0.0,"coin_aspd":0.0,"room_gold":0,"discount":0.0,
		"kill_haste":0.0,"crate_bonus":0.0,"room_shield":0,
		"revive_total":0,"shield_gate":false,"frost_immune":false,"fire_blast_ward":false
	}

func rebuild_relics():
	stats = [0.0,0.0,0,0.0,0.0,0.0,0.0,0.0]
	rstats = default_rstats()
	for id in inventory:
		if id<0 or id>=D.ITEMS.size():continue
		var eff:Dictionary = D.item_eff(id)
		stats[0] += eff.get("atk",0.0)
		stats[1] += eff.get("aspd",0.0)
		stats[2] += int(eff.get("max_hp",0))
		stats[3] += eff.get("spd",0.0)
		stats[4] += eff.get("haste",0.0)
		stats[5] += eff.get("armor_regen",0.0)
		stats[6] += eff.get("skill_dmg",0.0)
		stats[7] += eff.get("pen",0.0)
		for k in ["phys_dmg","arts_dmg","true_dmg","elite_dmg","ctrl_dur","ctrl_dmg","dash_haste","summon","armor_dmg","low_hp_atk","coin_atk","coin_aspd","discount","kill_haste","crate_bonus"]:
			rstats[k] += eff.get(k,0.0)
		for ik in ["armor_cap","room_gold","room_shield"]:
			rstats[ik] += int(eff.get(ik,0))
		if eff.get("revive",0)>0:rstats.revive_total += int(eff["revive"])
		if eff.get("shield_gate",0)>0:rstats.shield_gate = true
		if eff.get("frost_immune",0)>0:rstats.frost_immune = true
		if eff.get("fire_blast_ward",0)>0:rstats.fire_blast_ward = true
	rstats.discount = clampf(rstats.discount, -0.60, 0.50)
	max_hp = maxi(1, D.HEROES[selected][6] + int(stats[2]) - difficulty.cap_loss())
	max_armor = maxi(0, D.ARMOR[selected] + int(rstats.armor_cap) - difficulty.cap_loss())
	hp = clampi(hp, 1 if hp > 0 else 0, max_hp)
	armor = clampi(armor, 0, max_armor)

func revive_charges_left() -> int:
	return maxi(0, int(rstats.get("revive_total",0)) - revive_used)

func blocked_items() -> Dictionary:
	var blocked = {}
	for id in inventory:
		blocked[id] = true
	for r in plan.values():
		if r is Dictionary and r.has("stock"):
			for sid in r.stock:
				if sid >= 0:blocked[sid] = true
	for oid in options:
		if oid >= 0:blocked[oid] = true
	return blocked

func give(id):
	if id<0 or id>=D.ITEMS.size():return
	if id in inventory:return
	var item = D.ITEMS[id]
	var eff:Dictionary = D.item_eff(id)
	var before_max_hp = max_hp
	var before_max_armor = max_armor
	inventory.append(id)
	rebuild_relics()
	if eff.has("heal"):
		regen(int(eff["heal"]))
	elif max_hp > before_max_hp:
		regen(max_hp - before_max_hp)
	if max_armor > before_max_armor and can_restore_armor():
		armor = mini(max_armor, armor + (max_armor - before_max_armor))
	if eff.has("heal_pct"):
		var lost = max_hp - hp
		if lost > 0:
			regen(maxi(1, roundi(lost * float(eff["heal_pct"]))))
	if eff.get("hp_cost",0) > 0 and hp > 0:
		hp = maxi(1, hp - int(eff["hp_cost"]))
	if eff.has("coin_loss"):
		coins -= roundi(coins * float(eff["coin_loss"]))
	if eff.has("coins"):
		coins = maxi(0, coins + int(eff["coins"]))
	if eff.get("gain_shield",0) > 0:
		shield = true
	if rstats.frost_immune:
		chill_left = 0.0
		freeze_left = 0.0
		slow_time = 0.0
	if rstats.fire_blast_ward:
		burn_left = 0.0
		burn_tick = 0.0
	toast("获得【%s】「%s」   %s"%[D.TIER_NAMES[item[2]],item[0],item[1]])
	sound("coin")

func roll_items(first,last,n):
	var blocked = blocked_items()
	var pool = []
	for id in range(maxi(0,first), mini(last+1, D.ITEMS.size())):
		if blocked.has(id):continue
		pool.append(id)
	var result = []
	for i in mini(n, pool.size()):
		result.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	return result

func roll_tier_items(weights:Array, n:int) -> Array:
	var result = []
	var chosen = blocked_items()
	for pick in n:
		var valid_tiers = []
		var total_w = 0
		for t in mini(5, weights.size()):
			var w = int(weights[t])
			if w <= 0:continue
			var has_cand = false
			for id in tier_pools[t]:
				if not chosen.has(id):
					has_cand = true
					break
			if has_cand:
				valid_tiers.append([t, w])
				total_w += w
		if total_w <= 0:
			for fb in D.ITEMS.size():
				if not chosen.has(fb):
					chosen[fb] = true
					result.append(fb)
					break
			continue
		var roll_w = rng.randi_range(1, total_w)
		var picked_tier = valid_tiers[0][0]
		for pair in valid_tiers:
			roll_w -= pair[1]
			if roll_w <= 0:
				picked_tier = pair[0]
				break
		var candidates = []
		for id in tier_pools[picked_tier]:
			if not chosen.has(id):
				candidates.append(id)
		var cid = candidates[rng.randi_range(0, candidates.size()-1)]
		chosen[cid] = true
		result.append(cid)
	return result

func speed_scale() -> float:
	return maxf(0.40, 1.0 + stats[3])

func haste_scale() -> float:
	# Timers divide by this value. A 15% longer cooldown is not -15% haste.
	var duration=1.0+cc.mods.get("cooldown",0.0) if cc.active else difficulty.cooldown()
	return maxf(0.35, 1.0 + stats[4])/duration

func armor_relic_scale() -> float:
	return maxf(0.30, 1.0 + stats[5])

func can_restore_armor() -> bool:
	return not (cc.active and cc.mods.has("armor_lock"))

func thorns_regen_bonus() -> float:
	return 0.10 if selected==D.HOSHIGUMA and buffs[1]>0 else 0.0

func armor_regen_scale() -> float:
	if not can_restore_armor():return 0.0
	return armor_relic_scale()*(1.0+thorns_regen_bonus())

func skill_dmg_scale() -> float:
	return maxf(0.20, 1.0 + stats[6])

func dash_scale() -> float:
	return maxf(0.35, 1.0 + float(rstats.get("dash_haste",0.0)))

func speed():
	var chill_mul = 0.64 if (slow_time>0 and not rstats.get("frost_immune",false)) else 1.0
	return (260 if selected == 1 else 240)*speed_scale()*chill_mul

func clamp_pos(pos:Vector2,rad:float):
	return pos.clamp(FIELD.position+Vector2.ONE*rad, FIELD.end-Vector2.ONE*rad)

func nearby():
	return player.distance_to(CENTER) < 108

func can_interact():
	return room.cleared and (room.exit or (not room.used and room.kind in ["shop","treasure","event"]))
