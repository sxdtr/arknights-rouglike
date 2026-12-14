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
var checkpoint = preload("res://scripts/checkpoint.gd").new()
var rng = RandomNumberGenerator.new()
var pics = {}
var sounds = {}
var music = preload("res://scripts/soundtrack.gd").new()
var muted = DisplayServer.get_name() == "headless"
var font = SystemFont.new()
var bold = SystemFont.new()
var portraits = {
	"amiya":preload("res://art/portraits/amiya.png"),
	"chen":preload("res://art/portraits/chen.png"),
	"kaltsit":preload("res://art/portraits/kaltsit.png"),
	"texas":preload("res://art/portraits/texas.png")
}
var music_level = 8
var effects_level = 8
signal state_changed
var state = "title":
	set(value):
		if value==state:return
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
var burst_left = 0
var burst_wait = 0.0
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

func _ready():
	rng.randomize()
	for f in [font,bold]:
		f.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei","Arial"])
	bold.font_weight = 700
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	for operator in D.HEROES:
		var id = operator[4]
		pics[id] = load("res://art/pixel/"+id+".tres")
	for id in range(-1,D.ITEMS.size()):
		var name_in_shop="medkit" if id==-1 else "item_%02d"%id
		var override_path="res://art/items/"+name_in_shop+".png"
		if ResourceLoader.exists(override_path):item_icons[id]=load(override_path)
	for i in 6:
		var squad="squad"+str(i)
		var path="res://art/pixel/enemies/"+squad+".png"
		pics[squad]=load(path)
	for key in ["chest","shop","crate","stone"]:
		pics[key] = load("res://art/pixel/"+key+".svg")
	for key in ["hit","shot","slash","hurt","boom","step","cast","bolt","coin","clear","over","heal","gate"]:
		sounds[key] = load("res://audio/sfx/"+key+".wav")
	add_child(music)

func sync_music():
	match state:
		"title","settings":music.switch_to("title")
		"select","profile","deck":music.switch_to("selection")
		"play","reward","win","lost":
			var boss = state=="play" and room.get("kind","")=="boss" and not room.get("cleared",true)
			music.switch_to("theme_%d_%s" % [zone+1,"boss" if boss else "field"])
		# Pause and in-room menus keep the current music playing.

func sound(key:String, gain = -10.0):
	if muted or effects_level==0 or get_child_count() > 22:
		return
	var s = AudioStreamPlayer.new()
	add_child(s)
	s.stream = sounds[key]
	s.volume_db = gain + linear_to_db(effects_level/8.0)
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

func give(id):
	if id==10 and id in inventory:return
	var item = D.ITEMS[id]
	stats[item[2]] += item[3]
	inventory.append(id)
	if id==7:stats[1]+=0.02
	if item[2] == 2:
		max_hp += item[3]
		regen(item[3])
	toast("获得「%s」   %s"%[item[0],item[1]])
	sound("coin")

func roll_items(first,last,n):
	var pool = range(first,last+1)
	if 10 in inventory:pool.erase(10)
	var result = []
	for i in n:
		result.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	return result

func speed():
	return (260 if selected == 1 else 240)*(1.0+stats[3])*(0.64 if slow_time>0 else 1.0)

func clamp_pos(pos:Vector2,rad:float):
	return pos.clamp(FIELD.position+Vector2.ONE*rad, FIELD.end-Vector2.ONE*rad)

func nearby():
	return player.distance_to(CENTER) < 108

func can_interact():
	return room.cleared and (room.exit or (not room.used and room.kind in ["shop","treasure","event"]))
