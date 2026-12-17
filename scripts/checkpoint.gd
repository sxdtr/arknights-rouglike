extends RefCounted

# Snapshot before Plan.generate(). Preserve the 64-bit random state exactly, including
# its sign. Replay the same generator and initial spawn without saving a live room.
const FIELDS = ["selected","depth","hp","max_hp","coins","kills","inventory","stats",
	"armor","max_armor","armor_wait","shield","buffs","skill_cd","attack_time",
	"mon","run_time","aim","facing"]
const D = preload("res://scripts/data.gd")
const Difficulty=preload("res://scripts/difficulty.gd")
const Sui=preload("res://scripts/sui_roster.gd")
const Hoshi=preload("res://scripts/hoshiguma.gd")
const Swire=preload("res://scripts/swire.gd")
const Lin=preload("res://scripts/lin.gd")
const VERSION = 2
const OLD_THEME_LENGTH = 5
const OLD_SWIRE_INTERVAL = 3.0
var path := ""
var data := {}
var failed := false

func open(slot: String):
	path = slot
	data = {}
	failed = false
	if not FileAccess.file_exists(path):return
	var file = FileAccess.open(path,FileAccess.READ)
	failed = true
	if not file or file.get_length()<36 or file.get_length()>262144:return
	var digest = file.get_buffer(32)
	var payload = file.get_buffer(file.get_length()-32)
	if checksum(payload)!=digest:return
	var snapshot = bytes_to_var(payload)
	# Keep the previous file untouched until the player reaches a new floor.
	if snapshot is Dictionary and snapshot.get("version")==1:
		var old_depth=snapshot.get("depth")
		if not old_depth is int or old_depth<1 or old_depth>D.THEMES.size()*OLD_THEME_LENGTH:return
		var theme=floori((old_depth-1)/float(OLD_THEME_LENGTH))
		var stage=(old_depth-1)%OLD_THEME_LENGTH+1
		var mapped=D.FLOORS_PER_THEME if stage==OLD_THEME_LENGTH else mini(stage,D.FLOORS_PER_THEME-1)
		snapshot.depth=theme*D.FLOORS_PER_THEME+mapped
		snapshot.version=VERSION
	if valid(snapshot):
		data = snapshot
		failed = false

func valid(s):
	if not s is Dictionary or s.get("version")!=VERSION or not s.get("rng") is int:return false
	if not s.has_all(FIELDS):return false
	var level=s.get("difficulty",0)
	if not level is int or level<0 or level>Difficulty.CAP:return false
	if not s.selected is int or s.selected<0 or s.selected>=D.HEROES.size():return false
	var cooldown=s.get("dash_cd",0.0)
	if not cooldown is float or not is_finite(cooldown) or cooldown<0.0:return false
	var rev=s.get("revive_used",0)
	if not rev is int or rev<0:return false
	# Old slots predate these operators. Absent values keep their starting state.
	var guards=s.get("guards",0)
	var tokens=s.get("tokens",0)
	var credit=s.get("income_left",0.0)
	var interval=s.get("income_interval",OLD_SWIRE_INTERVAL)
	var glass=s.get("wall_wait",0.0)
	if not guards is int or guards<0 or guards>Hoshi.GUARDS:return false
	if not tokens is int or tokens<0 or tokens>Swire.CAP:return false
	if not interval is float or interval not in [OLD_SWIRE_INTERVAL,Swire.INCOME]:return false
	if not credit is float or not is_finite(credit) or credit<0 or credit>interval:return false
	if not glass is float or not is_finite(glass) or glass<0 or glass>Lin.RECOVERY:return false
	if not s.depth is int or s.depth<1 or s.depth>D.total_floors():return false
	if not s.inventory is Array or not s.mon is Dictionary:return false
	for item_id in s.inventory:
		if not item_id is int or item_id<0 or item_id>=D.ITEMS.size():return false
	for key in ["stats","buffs","skill_cd"]:
		if not s[key] is Array or s[key].size()!=(8 if key=="stats" else 3):return false
	if not Sui.valid(s):return false
	return s.hp>0 and s.hp<=s.max_hp and s.armor>=0 and s.armor<=s.max_armor

func checksum(payload):
	var hash_ctx = HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(payload)
	return hash_ctx.finish()

func capture(game):
	if path.is_empty() or game.training.active:return
	var record = {"version":VERSION, "rng":game.rng.state, "dash_cd":game.dash_cd, "revive_used":game.revive_used}
	record.difficulty=game.difficulty.level
	match game.selected:
		D.HOSHIGUMA:record.guards=game.hoshi.guards
		D.SWIRE:
			record.tokens=game.swire.tokens
			record.income_left=game.swire.income_left
			record.income_interval=Swire.INCOME
		D.LIN:record.wall_wait=game.lin.wall_wait
	if Sui.HIGASHI.has(game.selected):record.higashi=game.sui.snapshot()
	elif Sui.SIRACUSA.has(game.selected):record.siracusa=game.sui.snapshot()
	elif game.sui!=null:record.sui=game.sui.snapshot()
	for key in FIELDS:record[key]=game.get(key)
	data=record.duplicate(true)
	var payload=var_to_bytes(record)
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	failed=true
	if not file:return
	var written=file.store_buffer(checksum(payload)) and file.store_buffer(payload)
	file.flush()
	written=written and file.get_error()==OK
	file.close()
	if written:
		failed=DirAccess.rename_absolute(path+".tmp",path)!=OK

func restore(game):
	var copy=data.duplicate(true)
	game.difficulty.level=copy.get("difficulty",0)
	game.difficulty.choice=game.difficulty.level
	game.difficulty.unlocked=false
	for key in FIELDS:game.set(key,copy[key])
	game.hoshi.guards=copy.get("guards",0)
	game.swire.reset()
	game.swire.tokens=copy.get("tokens",Swire.START)
	# Pre-0.18.2 saves only stored seconds. Keep the fraction left on the tick.
	if copy.has("income_left"):
		var interval=copy.get("income_interval",OLD_SWIRE_INTERVAL)
		game.swire.income_left=copy.income_left*(Swire.INCOME/interval)
	game.lin.wall_wait=copy.get("wall_wait",0.0)
	game.dash_cd=copy.get("dash_cd",0.0)
	game.revive_used=copy.get("revive_used",0)
	game.sui=Sui.create(game.selected)
	if game.sui!=null:game.sui.load_snapshot(copy.get("higashi",copy.get("siracusa",copy.get("sui"))))
	game.rebuild_relics()
	game.hp=mini(copy.hp, game.max_hp)
	game.armor=mini(copy.armor, game.max_armor)
	game.rng.state=copy.rng

func clear():
	data={}
	if path.is_empty():return
	failed=FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK
	if FileAccess.file_exists(path+".tmp"):DirAccess.remove_absolute(path+".tmp")
