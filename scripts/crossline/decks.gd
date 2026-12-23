extends RefCounted
## A saved slot owns a list of stable card identifiers. An edit always uses a copy.
const D=preload("res://scripts/data.gd")
const FILE="user://crossline_decks.json"
const FORMAT=1
const DEFAULT_SLOTS=3
const LIMIT=40
const COPIES=3
const CORE_COPIES=1
const MAX_EXTRA_FACTIONS=2
const LIMIT_FACTIONS=true
const UNIVERSAL=["罗德岛","公共阵营"]
const NAME_LIMIT=20
const CATEGORIES=["干员卡","装备卡","技艺卡","场地卡"]
const FILTERS=["全部卡牌","可以加入","已装备","未装备"]
# Keep the full roster selectable even before all factions have cards.
const Samples=preload("res://scripts/crossline/sample_cards.gd")
static var LEADERS=Samples.HEROES.keys()
const FACTIONS=Samples.FACTIONS
const MAX_COST=10
var pool={}
var sets={}
var leader=LEADERS[0]
var draft=[]
var path=""
var ready=false
var read_failed=false
var error=""
var slots:
	get:return sets[leader].slots
var active:
	get:return sets[leader].active
var current:
	get:return slots[active]
var dirty:
	get:return draft!=current.cards
var complete:
	get:return draft.size()==LIMIT and valid_cards(draft)

func _init():
	pool=Samples.build()

static func default_name(index):
	return "卡组 %d"%(index+1)

static func defaults():
	var rows=[]
	for i in DEFAULT_SLOTS:rows.append({"name":default_name(i),"cards":[]})
	return {"active":0,"slots":rows}

func read(file,preferred=LEADERS[0]):
	ready=true
	path=file
	leader=preferred if preferred in LEADERS else LEADERS[0]
	sets={}
	error=""
	read_failed=false
	for id in Samples.ORIGINAL_HEROES:sets[id]=defaults()
	if not path.is_empty() and FileAccess.file_exists(path):
		var json=JSON.new()
		if json.parse(FileAccess.get_file_as_string(path))==OK and valid_data(json.data):
			var data=json.data
			for id in LEADERS:
				if data.sets.has(id):
					sets[id]=data.sets[id]
					sets[id].active=int(sets[id].active)
			leader=data.leader
		else:
			read_failed=true
			error="卡组文件无法读取，已保留原文件"
	if not sets.has(leader):sets[leader]=defaults()
	draft=current.cards.duplicate()

static func clean_name(value):
	return value.replace("\n"," ").replace("\r"," ").replace("\t"," ").strip_edges()

func valid_data(data):
	if not (data is Dictionary and data.get("version")==FORMAT and data.get("sets") is Dictionary):return false
	if data.get("leader") not in LEADERS or not data.sets.has(data.leader):return false
	for id in data.sets:
		if id not in LEADERS:return false
		var group=data.sets[id]
		if not (group is Dictionary and group.get("slots") is Array):return false
		var index=group.get("active")
		if not (index is float or index is int) or index!=int(index):return false
		if group.slots.size()<DEFAULT_SLOTS or index<0 or index>=group.slots.size():return false
		for row in group.slots:
			if not (row is Dictionary and row.get("name") is String and row.get("cards") is Array):return false
			if row.name!=clean_name(row.name) or row.name.is_empty() or row.name.length()>NAME_LIMIT:return false
			if not storable(row.cards):return false
	return true

# Format 1 allowed three of every card and mixed factions. Reading, renaming
# and saving a draft must never reject a structurally sound historical slot.
func storable(list):
	if list.size()>LIMIT:return false
	for id in list:
		if not (id is String) or not pool.has(id) or list.count(id)>COPIES:return false
	return true

func copy_limit(id):
	return CORE_COPIES if pool[id].core else COPIES

func external_factions(list):
	var result=[]
	for id in list:
		var group=pool[id].get("faction","")
		if group!="" and group not in UNIVERSAL and group not in result:result.append(group)
	return result

func rule_issue(list):
	if not storable(list):return "卡牌或数量异常"
	for id in list:
		if pool[id].core and list.count(id)>CORE_COPIES:
			return "%s为核心卡，限 1 张"%pool[id].name
	if LIMIT_FACTIONS and external_factions(list).size()>MAX_EXTRA_FACTIONS:
		return "外部阵营超过 %d 个"%MAX_EXTRA_FACTIONS
	return ""

func valid_cards(list):
	return rule_issue(list).is_empty()

func play_issue(list):
	var issue=rule_issue(list)
	if issue!="":return issue
	return "" if list.size()==LIMIT else "当前卡组 %d / %d 张"%[list.size(),LIMIT]

func addition_issue(id,groups):
	if draft.size()>=LIMIT:return "卡组已满 %d 张，请先移除卡牌"%LIMIT
	if draft.count(id)>=copy_limit(id):
		return "同名核心卡限 1 张" if pool[id].core else "同一卡牌最多加入 %d 张"%COPIES
	var group=pool[id].get("faction","")
	if LIMIT_FACTIONS and groups.size()>=MAX_EXTRA_FACTIONS and group!="" and group not in UNIVERSAL and group not in groups:
		return "最多选 %d 个外部阵营，罗德岛和公共阵营不占名额"%MAX_EXTRA_FACTIONS
	return ""

static func search_key(value:String):
	return value.to_lower().replace(" ","").replace("　","").replace("：",":").strip_edges()

func available(category,filter,costs=[],factions=[],query=""):
	var ids=[]
	var term=search_key(query)
	var groups=external_factions(draft) if filter==1 else []
	for id in pool:
		var card=pool[id]
		if card.category!=category:continue
		if not factions.is_empty() and card.faction not in factions:continue
		if not costs.is_empty() and mini(card.cost,MAX_COST) not in costs:continue
		if not term.is_empty() and not search_key(card.name).contains(term):continue
		var n=draft.count(id)
		if filter==1 and addition_issue(id,groups)!="":continue
		if filter==2 and n==0:continue
		if filter==3 and n!=0:continue
		ids.append(id)
	return ids

# Keep live CPU opponents and the mirrored simulation on the same legal decks.
func route_deck(group,partner,route):
	var result=[]
	for cat in [1,2,3]:
		var own=available(cat,0,[],[group])
		var support=available(cat,0,[],[partner])
		for id in [own[route],own[route],own[1-route],support[route],support[route]]:
			if result.count(id)<copy_limit(id):result.append(id)
	for id in ["skill_chant","skill_snipe_shot","skill_supply_drop"]:result.append(id)
	var units=available(0,0,[],[group,partner])
	var cheap=available(0,0,[1,2,3],["公共阵营","罗德岛"])
	var mid=available(0,0,[4,5,6],["罗德岛"])
	for n in 3:
		for id in units:
			if result.size()>=31:break
			if result.count(id)<copy_limit(id):result.append(id)
	for n in 3:
		for id in cheap+mid:
			if result.size()==40:break
			if result.count(id)<copy_limit(id):result.append(id)
	assert(play_issue(result)=="")
	return result

func stacks():
	var counts={}
	for id in draft:counts[id]=counts.get(id,0)+1
	return counts

func add(id):
	if not pool.has(id):return false
	error=addition_issue(id,external_factions(draft))
	if error!="":return false
	draft.append(id)
	return true

func remove(id):
	var index=draft.rfind(id)
	if index<0:return false
	draft.remove_at(index)
	return true

func discard():
	draft=current.cards.duplicate()

# Install the new snapshot only after a complete write. A failed write leaves
# both the last saved file and the editable draft in place.
func commit(next,hero):
	if read_failed:
		error="卡组文件无法读取，已保留原文件"
		return false
	if not path.is_empty():
		error="无法写入卡组，修改仍保留在编辑器中"
		var tmp=path+".tmp"
		var file=FileAccess.open(tmp,FileAccess.WRITE)
		if file==null:return false
		file.store_string(JSON.stringify({"version":FORMAT,"leader":hero,"sets":next}))
		file.flush()
		var result=file.get_error()
		file.close()
		if result!=OK:return false
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path))!=OK:return false
	error=""
	sets=next
	leader=hero
	return true

func switch_to(hero,index):
	if hero not in LEADERS or index<0:return false
	var next=sets.duplicate(true)
	if not next.has(hero):next[hero]=defaults()
	if index>=next[hero].slots.size():return false
	next[hero].active=index
	if not commit(next,hero):return false
	discard()
	return true

# "save" writes a draft, "rename" changes only the label, "empty" creates
# an unpopulated slot in the switcher. Index == size means append.
func write_slot(index,value,action="save"):
	var title=clean_name(value)
	if title.is_empty() or title.length()>NAME_LIMIT:
		error="请输入 1 至 %d 个字符的卡组名"%NAME_LIMIT
		return false
	if index<0 or index>slots.size() or action not in ["save","rename","empty"]:return false
	if action=="rename" and index==slots.size():return false
	if action=="empty" and index!=slots.size():return false
	if not storable(draft):return false
	var next=sets.duplicate(true)
	var group=next[leader]
	if action=="rename":
		group.slots[index].name=title
		return commit(next,leader)
	var row={"name":title,"cards":draft.duplicate() if action=="save" else []}
	if index==slots.size():group.slots.append(row)
	else:group.slots[index]=row
	group.active=index
	if not commit(next,leader):return false
	discard()
	return true
