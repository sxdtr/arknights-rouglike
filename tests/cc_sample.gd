extends RefCounted

# Extra modifiers and prerequisite chains are test-only.
const GROUPS=["敌方攻势","敌方生命","敌方防御","干员限制","战场环境"]
# name, points, effect, symbol, additive adjustments, prerequisite (optional)
const TERMS=[
	["急袭 I",10,"敌方攻击速度增加 10%。","blade",{"tempo":0.10}],
	["急袭 II",15,"敌方攻击速度再增加 15%。","blade",{"tempo":0.15},0],
	["急袭 III",20,"敌方移动速度增加 20%。","speed",{"move":0.20},1],
	["强击",30,"每次受到的直接伤害增加 1 点。","cross",{"damage":1},2],
	["体魄 I",10,"敌方生命上限增加 15%。","heart",{"life":0.15}],
	["体魄 II",15,"敌方生命上限再增加 20%。","heart",{"life":0.20},4],
	["体魄 III",20,"敌方生命上限再增加 25%。","heart",{"life":0.25},5],
	["堡垒",30,"爱国者额外增加 40% 基础生命。","tower",{"boss_life":0.40},6],
	["铁甲 I",10,"敌方物理防御增加 2 点。","shield",{"def":2}],
	["铁甲 II",15,"敌方法防倍率增加 0.15。","crystal",{"res":0.15},8],
	["铁甲 III",20,"敌方物理防御再增加 3 点。","shield",{"def":3},9],
	["壁垒",30,"敌方法防倍率再增加 0.25。","crystal",{"res":0.25},10],
	["脆弱",15,"干员最大生命减少 1 点。","heart",{"hp":1}],
	["破损",20,"干员护甲上限减少 2 点。","shield",{"armor":2}],
	["疲惫",20,"干员移动速度降低 15%。","speed",{"spd":0.15}],
	["迟滞",25,"干员普攻速度降低 20%。","blade",{"rate":0.20}],
	["热浪",15,"敌方弹丸飞行速度增加 25%。","bullet",{"bullet":0.25}],
	["封锁",20,"冲刺冷却恢复速度降低 40%。","speed",{"dash":0.40}],
	["腐蚀",20,"护甲恢复速度降低 50%。","tower",{"regen":0.50}],
	["过载",25,"所有主动技能冷却恢复速度降低 30%。","clock",{"haste":0.30}]
]

static func install(cc,extra=0):
	cc.selected.clear()
	cc.groups.clear()
	cc.terms.clear()
	cc.starts.clear()
	cc.group_of.clear()
	for i in GROUPS.size():
		cc.add_group(GROUPS[i],TERMS.slice(i*4,i*4+4))
	for i in extra:cc.add_group(GROUPS[3],TERMS.slice(12,16))
	cc.preview=true
