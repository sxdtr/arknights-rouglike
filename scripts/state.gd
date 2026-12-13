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
var rng = RandomNumberGenerator.new()
var pics = {}
var sounds = {}
var music = AudioStreamPlayer.new()
var muted = DisplayServer.get_name() == "headless"
var font = SystemFont.new()
var bold = SystemFont.new()
var team = preload("res://art/portraits/team.png")
var state = "select"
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
var walking = false
var aim = Vector2.RIGHT
var facing = 1
var hp = 100.0
var max_hp = 100.0
var coins = 0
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
var bird_time = 0.0
var bird_cd = 0.0
var ult_count = 0
var ult_wait = 0.0
var slow_time = 0.0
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for key in D.FOES + ["atlas","flare","tide","bird","chest","shop","crate","stone","mine","port","ivy","ice","fort","lava"]:
		pics[key] = load("res://art/pixel/"+key+".svg")
	for i in 7:
		pics["boss"+str(i)] = load("res://art/pixel/boss%d.svg"%i)
	for key in ["hit","shot","slash","hurt","boom","step","cast","bolt","coin","clear","over","heal","gate"]:
		sounds[key] = load("res://audio/sfx/"+key+".wav")
	add_child(music)
	music.volume_db = -12
	music.finished.connect(func(): music.play())
	track(false)

func track(boss:bool):
	if DisplayServer.get_name() == "headless": return
	var song = load("res://audio/music/"+("siege" if boss else "drift")+".wav")
	if song != music.stream:
		music.stream = song
		music.play()

func sound(key:String, gain = -10.0):
	if muted or get_child_count() > 22:
		return
	var s = AudioStreamPlayer.new()
	add_child(s)
	s.stream = sounds[key]
	s.volume_db = gain
	s.finished.connect(s.queue_free)
	s.play()

func toast(info):
	message = info
	message_time = 1.8

func add_effect(kind,pos,color,size,duration,text="",angle=0.0):
	fx.append({"kind":kind,"p":pos,"color":color,"size":size,"time":duration,"life":duration,"text":text,"angle":angle})

func regen(amount):
	var before = hp
	hp = minf(max_hp,hp+amount)
	if hp > before:
		add_effect("num",player-Vector2(0,42),MINT,20,0.75,"+%d"%roundi(hp-before))

func give(id):
	var item = D.ITEMS[id]
	stats[item[2]] += item[3]
	inventory.append(id)
	if item[2] == 2:
		max_hp += item[3]
		regen(item[3])
	toast("获得「%s」   %s"%[item[0],item[1]])
	sound("coin")

func roll_items(first,last,n):
	var pool = range(first,last+1)
	var result = []
	for i in n:
		result.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	return result

func speed():
	return (260 if selected == 1 else 240)*(1.0+stats[3])*(0.64 if slow_time>0 else 1.0)

func bird_pos():
	return player + Vector2(-42*facing,-36+sin(clock*5)*8)

func clamp_pos(pos:Vector2,rad:float):
	return pos.clamp(FIELD.position+Vector2.ONE*rad, FIELD.end-Vector2.ONE*rad)

func nearby():
	return player.distance_to(CENTER) < 108

func can_interact():
	return room.cleared and (room.exit or (not room.used and room.kind in ["shop","treasure","event"]))
