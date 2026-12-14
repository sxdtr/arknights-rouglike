extends RefCounted

# Snapshot before Plan.generate(). Preserve the 64-bit random state exactly, including
# its sign. Replay the same generator and initial spawn without saving a live room.
const FIELDS = ["selected","depth","hp","max_hp","coins","kills","inventory","stats",
	"armor","max_armor","armor_wait","shield","buffs","skill_cd","attack_time",
	"mon","sheath_hits","run_time","aim","facing"]
const VERSION = 1
var path := ""
var data := {}
var failed := false

func open(slot: String):
	path = slot
	data = {}
	if not FileAccess.file_exists(path):return
	var file = FileAccess.open(path,FileAccess.READ)
	failed = true
	if not file or file.get_length()<36 or file.get_length()>262144:return
	var digest = file.get_buffer(32)
	var payload = file.get_buffer(file.get_length()-32)
	if checksum(payload)!=digest:return
	var snapshot = bytes_to_var(payload)
	if valid(snapshot):
		data = snapshot
		failed = false

func valid(s):
	if not s is Dictionary or s.get("version")!=VERSION or not s.get("rng") is int:return false
	if not s.has_all(FIELDS):return false
	if not s.selected in [0,1,2] or not s.depth is int or s.depth<1 or s.depth>30:return false
	if not s.inventory is Array or not s.mon is Dictionary:return false
	for key in ["stats","buffs","skill_cd"]:
		if not s[key] is Array or s[key].size()!=(8 if key=="stats" else 3):return false
	return s.hp>0 and s.hp<=s.max_hp and s.armor>=0 and s.armor<=s.max_armor

func checksum(payload):
	var hash_ctx = HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(payload)
	return hash_ctx.finish()

func capture(game):
	if path.is_empty():return
	var record = {"version":VERSION, "rng":game.rng.state}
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
	for key in FIELDS:game.set(key,copy[key])
	game.rng.state=copy.rng

func clear():
	data={}
	if path.is_empty():return
	failed=FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK
	if FileAccess.file_exists(path+".tmp"):DirAccess.remove_absolute(path+".tmp")
