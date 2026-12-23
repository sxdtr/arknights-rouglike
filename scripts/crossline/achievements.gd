extends RefCounted
## Crossline keeps its own record. Never infer card wins from dungeon or co-op saves.
const Book=preload("res://scripts/crossline/decks.gd")
const CPU=preload("res://scripts/crossline/duel_ai.gd")
const RECENT_LIMIT=10
const FILE="user://crossline_achievements.cfg"
const GOALS=[
	["entry","初次落子","首次进入纵横策略",1],
	["deck","自成一派","首次保存一套 %d 张的完整卡组"%Book.LIMIT,1],
	["cpu","破局","在人机对战中取得一次胜利",1],
	["lan","同桌对弈","在局域网完成一场对局",1],
	["join","应邀而来","通过「加入对弈」完成一场对局",1],
	["matches","纵横棋局","累计完成十场对局",10],
]
var count=[0,0,0,0,0,0]
var path=""
var ready=false
var save_failed=false
var config=ConfigFile.new()
# Achievement progress is capped, so it cannot supply lifetime totals.
var games=0
var wins=0
var level_wins=[]
var leaders={}
var recent=[]

func _init():
	reset_stats()

func reset_stats():
	games=0
	wins=0
	level_wins.resize(CPU.LEVELS.size())
	level_wins.fill(0)
	leaders.clear()
	for id in Book.LEADERS:leaders[id]={"games":0,"wins":0}
	recent.clear()

static func number(value,limit=2147483647):
	return clampi(value,0,limit) if value is int else 0

static func valid_record(row):
	if not row is Dictionary:return false
	var stamp=row.get("time")
	if not stamp is String or stamp.length()!=16 or stamp.contains("\n"):return false
	if row.get("leader") not in Book.LEADERS or row.get("result") not in ["win","loss","draw"]:return false
	if row.get("kind") in ["lan","join"]:return row.get("level")==-1 and number(row.get("rounds"))>0
	return row.get("level") is int and row.level>=0 and row.level<CPU.LEVELS.size() and number(row.get("rounds"))>0

func read_stats():
	games=number(config.get_value("records","games",0))
	wins=number(config.get_value("records","wins",0),games)
	var levels=config.get_value("records","level_wins",[])
	if levels is Array:
		for i in mini(levels.size(),level_wins.size()):
			level_wins[i]=number(levels[i],wins)
	var usage=config.get_value("records","leaders",{})
	if usage is Dictionary:
		for id in leaders:
			if not usage.get(id) is Dictionary:continue
			leaders[id].games=number(usage[id].get("games"),games)
			leaders[id].wins=number(usage[id].get("wins"),mini(wins,leaders[id].games))
	var history=config.get_value("records","recent",[])
	if history is Array:
		for row in history:
			if valid_record(row):recent.append(row)
			if recent.size()==RECENT_LIMIT:break

func highest():
	for level in range(level_wins.size()-1,-1,-1):
		if level_wins[level]>0:return CPU.LEVELS[level]
	return "暂无"

func read(file):
	ready=true
	path=file
	config=ConfigFile.new()
	count.fill(0)
	reset_stats()
	save_failed=false
	if path.is_empty() or not FileAccess.file_exists(path):return
	if config.load(path)!=OK:
		save_failed=true
		return
	read_stats()
	for i in GOALS.size():
		var v=config.get_value("progress",GOALS[i][0],0)
		if v is int:count[i]=clampi(v,0,GOALS[i][3])

func unlocked(i):
	return count[i]>=GOALS[i][3]

func total():
	var n=0
	for i in GOALS.size():
		if unlocked(i):n+=1
	return n

# Match goals stay locked until a completed match is reported.
func award(ids,changed=false):
	for i in GOALS.size():
		if GOALS[i][0] in ids and not unlocked(i):
			count[i]+=1
			config.set_value("progress",GOALS[i][0],count[i])
			changed=true
	if changed and not path.is_empty() and not save_failed:
		save_failed=config.save(path)!=OK

func match_finished(kind,won,duel=null,level=-1):
	if kind not in ["cpu","lan","join"]:return
	var ids=["matches"]
	if kind!="cpu" or won:ids.append(kind)
	if duel==null:
		award(ids)
		return
	# The battle controller calls this once, after the final move resolves.
	if duel.winner==duel.NONE:return
	var leader=duel.sides[0].leader
	games+=1
	wins+=int(won)
	leaders[leader].games+=1
	leaders[leader].wins+=int(won)
	if won and kind=="cpu" and level>=0 and level<level_wins.size():level_wins[level]+=1
	var result="draw" if duel.winner==duel.BOTH else ("win" if won else "loss")
	recent.push_front({"time":Time.get_datetime_string_from_system(false,true).left(16),
		"leader":leader,"level":level,"kind":kind,"rounds":maxi(duel.sides[0].turns,duel.sides[1].turns),"result":result})
	if recent.size()>RECENT_LIMIT:recent.pop_back()
	config.set_value("records","games",games)
	config.set_value("records","wins",wins)
	config.set_value("records","level_wins",level_wins)
	config.set_value("records","leaders",leaders)
	config.set_value("records","recent",recent)
	# One write even when an achievement and the statistics change together.
	award(ids,true)
