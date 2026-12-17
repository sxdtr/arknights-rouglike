extends RefCounted

# One section per season in a dedicated file. Never share the floor checkpoint.
const SEASON="furnace_01"
const TITLE="熔炉行动"
const OPEN=true
# Each row is an independent line of tiers, not an unlock chain.
# Label, glyph, modifier, description, values (display units), scores.
const RANKS=["Ⅰ","Ⅱ","Ⅲ","Ⅳ"]
const LINES=[
	["源石技艺：活性","heart","life","所有敌人生命值 +%d%%。",[35,60,85,110],[10,15,20,25]],
	["护甲强化","shield","def_pct","所有敌人防御力 +%d%%。",[25,50,75,100],[10,15,20,25]],
	["武器受损","broken_blade","atk","我方攻击力 -%d%%。",[5,10,15],[10,20,30]],
	["护甲受损","broken_shield","armor","我方护甲上限 -%d，最低为 0。",[2],[15]],
	["法术抗性","crystal","res","所有敌人法术抗性 +%d。",[5,10,15,20],[5,10,15,20]],
	["最终防线","last","last","我方生命上限固定为 %d，保留护甲。",[1],[30]],
	["源石技艺：爆发","burst","damage","敌人每次直接攻击伤害 +%d。",[2],[20]],
	["设备受损","clock","cooldown","我方技能冷却时间 +%d%%。",[10,15,20],[5,10,15]],
	["怠惰","sluggish","rate","我方攻击速度 -%d%%。",[5,10,15],[5,10,15]],
	["失能","boot","spd","我方移动速度 -%d%%。",[5,10,15],[5,10,15]]
]
const PERCENT=["life","def_pct","atk","cooldown","rate","spd"]
const TARGETS=[50,150,250]
var groups=[]
var terms=[]
var starts=[]
var group_of=[]
var preview=false
const MEDALS=[
	["初次交锋","首次完成熔炉行动。","blade"],
	["余温","通关评分达到 50 分。","speed"],
	["赤焰","通关评分达到 150 分。","crystal"],
	["熔心","通关评分达到 250 分。","tower"],
	["逆境","选中任意一档护甲受损并通关。","shield"],
	["穿越火线","选满法术抗性四档并通关。","bullet"]
]
var opened=OPEN
var selected={}
var mods={}
var path=""
var best=0
var medals=[]
var earned=[]
var previous=0
var save_failed=false
var active=false
var won=false
var final_score=0

func _init():
	for line in LINES:
		var entries=[]
		for tier in line[4].size():
			var value=line[4][tier]
			var key=line[2]
			# 1 point of Arts resistance adds 0.01 to the game's Arts divisor.
			var amount=value/100.0 if key in PERCENT or key=="res" else value
			var name=line[0]+RANKS[tier] if line[4].size()>1 else line[0]
			entries.append([name,line[5][tier],line[3]%value,line[1],{key:amount}])
		# The second armor term changes recovery, independently of the cap.
		if line[2]=="armor":
			entries[0][0]+=RANKS[0]
			entries.append([line[0]+RANKS[1],30,"我方护甲不会恢复。",line[1],{"armor_lock":1}])
		add_group(line[0],entries)

func add_group(label,entries):
	starts.append(terms.size())
	for entry in entries:
		group_of.append(groups.size())
		terms.append(entry)
	groups.append(label)

func group_end(row):
	return starts[row+1] if row+1<starts.size() else terms.size()

func display_value(row,tier=-1):
	if preview:return ""
	var line=LINES[row]
	if line[2]=="last":return "1 HP"
	if line[2]=="armor" and (tier==1 or (tier<0 and selected.has(starts[row]+1))):
		if tier<0 and selected.has(starts[row]):return "-%d / 不恢复"%line[4][0]
		return "不恢复"
	var total=0
	for i in line[4].size():
		if tier==i or (tier<0 and selected.has(starts[row]+i)):total+=line[4][i]
	var sign="-" if line[2] in ["atk","armor","rate","spd"] else "+"
	return sign+str(total)+("%" if line[2] in PERCENT else "")

func read(file):
	path=file
	best=0
	medals=[]
	save_failed=false
	if path=="" or not FileAccess.file_exists(path):return
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK:
		save_failed=true
		return
	var record=cfg.get_value(SEASON,"best",0)
	if record is int:best=maxi(0,record)
	for i in MEDALS.size():
		var qualified=i>=1 and i<=TARGETS.size() and best>=TARGETS[i-1]
		if qualified or cfg.get_value(SEASON,"medal_%d"%i,false)==true:medals.append(i)

func store_record():
	if path=="":return
	var cfg=ConfigFile.new()
	if FileAccess.file_exists(path) and cfg.load(path)!=OK:
		save_failed=true
		return
	cfg.set_value(SEASON,"best",best)
	for i in medals:cfg.set_value(SEASON,"medal_%d"%i,true)
	save_failed=cfg.save(path)!=OK

func score(group=-1,all_terms=false):
	var total=0
	for i in terms.size():
		if group>=0 and group_of[i]!=group:continue
		if all_terms or selected.has(i):total+=terms[i][1]
	return total

func prerequisite(i):
	# Only allow earlier nodes as dependencies. The removal pass uses this order.
	if terms[i].size()>5 and terms[i][5]>=0 and terms[i][5]<i:return terms[i][5]
	return -1

func toggle(i):
	if active or i<0 or i>=terms.size():return
	if selected.has(i):
		selected.erase(i)
		for j in terms.size():
			var need=prerequisite(j)
			if need>=0 and not selected.has(need):selected.erase(j)
	else:
		while i>=0:
			selected[i]=true
			i=prerequisite(i)

func begin():
	mods.clear()
	for i in selected:
		for key in terms[i][4]:
			mods[key]=mods.get(key,0)+terms[i][4][key]
	active=true
	earned=[]
	final_score=score()
	previous=best
	won=false

func finish(victory):
	if not active:return
	active=false
	mods.clear()
	won=victory
	if not won:return
	best=maxi(best,final_score)
	var conditions=[true,best>=TARGETS[0],best>=TARGETS[1],best>=TARGETS[2],score(3)>0,full_group(4)]
	for i in MEDALS.size():
		if conditions[i] and not medals.has(i):
			medals.append(i)
			earned.append(i)
	store_record()

func full_group(group):
	return score(group)>0 and score(group)==score(group,true)

func adjust_enemy(e):
	var leader=e.boss>=0
	var life=3200 if leader else 185
	e.max=roundi(life*(1.0+mods.get("life",0)+(mods.get("boss_life",0) if leader else 0)))
	e.hp=e.max
	e.defense=(5.0 if leader else 2.0)*(1.0+mods.get("def_pct",0))+mods.get("def",0)
	e.resistance=(1.14 if leader else 1.06)+mods.get("res",0)

func stage(g):
	g.zone=4
	g.coins=0
	g.max_hp=1 if mods.has("last") else maxi(1,g.max_hp-mods.get("hp",0))
	g.stats[0]-=mods.get("atk",0)
	g.max_armor=maxi(0,g.max_armor-mods.get("armor",0))
	g.hp=g.max_hp
	g.armor=g.max_armor
	g.stats[3]-=mods.get("spd",0)
	g.stats[1]-=mods.get("rate",0)
	g.stats[4]-=mods.get("haste",0)
	g.stats[5]-=mods.get("regen",0)
	g.rstats.dash_haste=-mods.get("dash",0)
	if g.sui!=null:g.sui.begin_floor(g)
	g.plan={Vector2i.ZERO:{"kind":"boss","cleared":false,"seen":false,"used":false,"exit":false,"layout":0,"stock":[]}}
	g.enter_room(Vector2i.ZERO,g.CENTER+Vector2(-300,0))
	for side in [-1,1]:
		g.spawn(g.CENTER+Vector2(85,side*172),1)
	for e in g.enemies:adjust_enemy(e)
