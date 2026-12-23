extends Node

# Integrated loudness measured on the supplied files. Apply trim in the player,
# leaving the original MP3 data intact and headroom for combat sounds.
const LUFS = {
	"title": -17.6, "selection": -19.0,
	"crossline": -16.9, "crossline_battle": -15.7,
	"joint_lobby": -9.2, "cc_lobby": -13.0,
	"theme_1_field": -16.4, "theme_1_boss": -20.0,
	"theme_2_field": -15.5, "theme_2_boss": -18.0,
	"theme_3_field": -14.0, "theme_3_boss": -13.9,
	"theme_4_field": -13.8, "theme_4_boss": -9.4,
	"theme_5_field": -14.5, "theme_5_boss": -16.2,
	"theme_6_field": -14.2, "theme_6_boss": -9.1,
}
const TARGET_LUFS = -29.0
const FADE_SECONDS = 0.55
var playback_enabled := DisplayServer.get_name() != "headless"
var current := ""
var players: Array[AudioStreamPlayer] = []
var keys := ["",""]
var target := 0
var blend := 0.0
var level := 8.0

func _ready():
	for i in 2:
		var player = AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	set_process(false)

func set_level(value: float):
	level = clampf(value, 0, 10)
	_apply_volume()

func switch_to(key: String):
	if key == current:return
	if not playback_enabled:
		current = key
		return
	# Reversing a fade reuses the playing channel, so backing out quickly
	# doesn't restart the previous track. Otherwise replace the quieter one.
	var next = keys.find(key)
	if next == -1:
		next = 0 if current.is_empty() or blend > 0.5 else 1
		var stream = load("res://audio/music/%s.mp3" % key) as AudioStreamMP3
		if not stream:
			push_error("Music unavailable: " + key)
			return
		players[next].stop()
		players[next].stream = stream
		keys[next] = key
	target = next
	current = key
	_apply_volume()
	if not players[target].playing:players[target].play()
	set_process(true)

func _apply_volume():
	for i in players.size():
		if keys[i].is_empty():continue
		var volume = db_to_linear(TARGET_LUFS - LUFS[keys[i]]) * (level / 8.0)
		var weight = sin(blend * PI / 2) if i == 1 else cos(blend * PI / 2)
		players[i].volume_linear = maxf(0.0, weight * volume)

func _process(delta):
	blend = move_toward(blend, float(target), delta / FADE_SECONDS)
	_apply_volume()
	if blend == float(target):
		var previous = 1 - target
		players[previous].stop()
		players[previous].stream = null
		keys[previous] = ""
		set_process(false)

func stop():
	set_process(false)
	for player in players:
		player.stop()
		player.stream = null
	keys = ["",""]
	current = ""
	target = 0
	blend = 0.0
