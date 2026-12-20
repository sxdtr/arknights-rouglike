extends RefCounted
## Only the host sends world frames. Clients send small JSON commands, never
## serialized variants. The schema below is local, fixed, and has no setters
## chosen by remote packet names. No resources, scenes or objects are decoded.
const D=preload("res://scripts/data.gd")
const Sui=preload("res://scripts/sui_roster.gd")
const Iberia=preload("res://scripts/iberia/base.gd")
const Motion=preload("res://scripts/motion.gd")
const Exusiai=preload("res://scripts/exusiai.gd")
const Texas=preload("res://scripts/texas.gd")
const Hoshi=preload("res://scripts/hoshiguma.gd")
const Swire=preload("res://scripts/swire.gd")
const Lin=preload("res://scripts/lin.gd")
const MAX_RAW=1048576
const COMMON=["clock","depth","zone","cell","crates","enemies","warnings","rain","boss_intro"]
const ACTOR=["player","aim","facing","hp","max_hp","armor","max_armor","armor_wait","shield","coins","kills",
	"stats","rstats","inventory","buffs","skill_cd","attack_time","dash_time","dash_cd","hurt_time","flash",
	"ult_count","ult_wait","mon","eye_history","slow_time","chill_left","freeze_left","burn_left","player_stun",
	"amiya_cast","run_time","message","message_time","options","fx","revive_used","door_delay","wall_shake"]
const MODULES=["motion","sui","texas","exusiai","hoshi","swire","lin"]
const OPTIONAL=[-1,-1,D.TEXAS,D.EXUSIAI,D.HOSHIGUMA,D.SWIRE,D.LIN]
var properties={}
var instances={}

func modules(id:int):
	if not instances.has(id):
		instances[id]=[Motion.new(),Sui.create(id),Texas.new(),Exusiai.new(),Hoshi.new(),Swire.new(),Lin.new()]
	return instances[id]

func names(module):
	var key=module.get_script()
	if not properties.has(key):
		var fields=[]
		for item in module.get_property_list():
			if item.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and item.name not in ["guard_arc","volleys"]:
				# Pending hits reference enemy dictionaries. Counters and patient
				# history are authoritative only and never used by the renderer.
				if module is Iberia and item.name in ["follow","guards","credit","alerted","immunity","second_power","delay","special","tending","counter","guard","quiet","opening","allies","tracking"]:
					continue
				fields.append(item.name)
		properties[key]=fields
	return properties[key]

static func values(obj,keys):
	var data=[]
	for k in keys:data.append(obj.get(k))
	return data

static func assign_values(obj,keys,data):
	for i in keys.size():obj.set(keys[i],data[i])

# Thin repeated cosmetic overlays only. No timer, collision, status or hit
# attribution is ever removed from the authoritative fighter.
static var fx_index=ACTOR.find("fx")
const LABEL_LIMIT=9
const BURST_LIMIT=6
static func effects_for_view(effects:Array):
	if effects.size()<=16:return effects
	var seen={}
	var labels=0
	var bursts=0
	var view=[]
	for index in range(effects.size()-1,-1,-1):
		var effect=effects[index]
		var kind=effect.kind
		if kind=="num" and not effect.text.begins_with("+") and not effect.text.begins_with("-"):
			if labels>=LABEL_LIMIT:continue
			var region=Vector2i(floori(effect.p.x/46),floori(effect.p.y/30))
			if seen.has(region):continue
			seen[region]=true
			labels+=1
		elif kind=="burst":
			if bursts>=BURST_LIMIT:continue
			bursts+=1
		view.append(effect)
	view.reverse()
	return view

# A hostile projectile references its entire attacker (sometimes including
# other marks and targets). Impact handling needs it, rendering never does.
static func visible_threats(items:Array):
	var view=[]
	for item in items:
		if item.has("attacker") or item.get("style","") in ["iberia","quill"]:
			item=item.duplicate()
			if item.get("style","") in ["iberia","quill"]:item.erase("focus")
			item.erase("attacker")
		view.append(item)
	return view

func capture(world):
	var lead=world.members[1]
	var team={}
	for f in world.members.values():
		var extra=[]
		for i in MODULES.size():
			var mod=f.get(MODULES[i])
			if mod==null or (OPTIONAL[i]>=0 and OPTIONAL[i]!=f.selected):
				extra.append([])
			else:
				extra.append(values(mod,names(mod)))
		var actor=values(f,ACTOR)
		actor[fx_index]=effects_for_view(f.fx)
		team[f.seat]={"id":f.selected,"data":actor,"extra":extra,
			"state":f.state,"plan":f.plan,"revived":f.revived,"helping":f.helping,"aid":f.aid_time}
	return {"epoch":world.epoch,"tick":world.steps,"data":values(lead,COMMON),
		"team":team,"shots":lead.bullets,"sounds":world.sounds.duplicate()}

static func encode(frame):
	var view=frame.duplicate()
	view.shots=visible_threats(frame.shots)
	if not frame.data[6].is_empty():
		view.data=frame.data.duplicate()
		view.data[6]=visible_threats(frame.data[6])
	var raw=var_to_bytes(view)
	if raw.size()>MAX_RAW:return PackedByteArray()
	var packet=PackedByteArray([0,0,0,0])
	packet.encode_u32(0,raw.size())
	packet.append_array(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	return packet

static func decode(packet:PackedByteArray):
	if packet.size()<6:return {}
	var length=packet.decode_u32(0)
	if length<1 or length>MAX_RAW:return {}
	var raw=packet.slice(4).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=length:return {}
	var frame=bytes_to_var(raw)
	return frame if frame is Dictionary else {}

static func slots(value,count):
	return value is Array and value.size()==count

func valid(frame:Dictionary,roster:Array,local_id:int):
	if not slots(frame.get("data"),COMMON.size()) or not frame.get("tick") is int or not frame.get("epoch") is int:return false
	if not frame.get("team") is Dictionary or not frame.team.has(local_id) or not frame.team.has(1):return false
	if not frame.get("shots") is Array or not frame.get("sounds") is Dictionary:return false
	if not frame.data[1] is int or frame.data[1]<1 or frame.data[1]>D.total_floors():return false
	if frame.data[2]!=D.theme_index(frame.data[1]) or not frame.data[3] is Vector2i:return false
	if not frame.data[4] is Array or not frame.data[5] is Array or not frame.data[6] is Array or not frame.data[7] is Dictionary:return false
	for id in frame.team:
		var a=frame.team[id]
		if not id is int or id<1 or id>4 or not a is Dictionary or not a.get("id") is int or a.id<0 or a.id!=roster[id-1]:return false
		if not slots(a.get("data"),ACTOR.size()) or not slots(a.get("extra"),MODULES.size()):return false
		if not a.get("plan") is Dictionary or not a.plan.has(frame.data[3]) or not a.get("revived") is bool:return false
		if not a.get("helping") is int or not a.get("aid") is float:return false
		if not a.get("state") in ["play","event","reward"] or not a.data[0] is Vector2 or not a.data[1] is Vector2:return false
		if not a.data[fx_index] is Array or not a.data[3] is int or not a.data[4] is int or a.data[4]<1:return false
		if not slots(a.data[ACTOR.find("buffs")],3) or not slots(a.data[ACTOR.find("skill_cd")],3) or not a.data[ACTOR.find("inventory")] is Array:return false
		if a.state=="reward" and not slots(a.data[ACTOR.find("options")],3):return false
		for i in MODULES.size():
			var mod=modules(a.id)[i]
			var count=0 if mod==null or (OPTIONAL[i]>=0 and OPTIONAL[i]!=a.id) else names(mod).size()
			if not slots(a.extra[i],count):return false
	return true

func project(g,actor):
	g.selected=actor.id
	g.hero=D.HEROES[actor.id]
	g.tint=Color(g.hero[5])
	g.plan=actor.plan
	g.room=actor.plan[g.cell]
	assign_values(g,ACTOR,actor.data)
	var aux=modules(actor.id)
	for i in MODULES.size():
		g.set(MODULES[i],aux[i])
		if actor.extra[i].size():assign_values(aux[i],names(aux[i]),actor.extra[i])
