extends RefCounted

const TEXAS = 3
const EXUSIAI = 4
const ARMOR = [5,6,4,4,4]
const BODY = 52.0
const MON_HP = 150
const HEROES = [
	["阿米娅","AMIYA","术师","DWDB-221E","amiya","65d8ff",4,15,0.29,[
		["战术咏唱",15.0,"攻击速度 +30，持续 5 秒。"],
		["精神爆发",20.0,"持续 10 秒，期间无法普攻。\n每秒自动八连发，逐发瞄准。\n每枚造成攻击力 80% 的法术伤害。"],
		["奇美拉",30.0,"攻击力 +250%，改为真实伤害。\n法球放大至 150%，缠绕红黑闪电。\n持续 10 秒。"]]],
	["陈","CH'EN","剑士","赤霄","chen","ff736c",6,27,0.32,[
		["鞘击",10.0,"对范围内最近的敌人造成 200%\n物理伤害，并使其眩晕 3 秒。"],
		["赤霄：拔刀",20.0,"前方 5 × 1 身位内清除敌弹，造成\n300% 物理和 300% 法术伤害，\n并使其眩晕 3 秒。"],
		["赤霄：绝影",30.0,"前 9 刀每刀造成 150% 物理伤害。\n第 10 刀物理和法术伤害各 200%，\n并眩晕目标 3 秒。"]]],
	["凯尔希","KAL'TSIT","医师","Mon2tr","kaltsit","c0eb8b",5,17,0.31,[
		["指令：加固",20.0,"回复 1 点生命，获得一层护盾。\n攻速 +20，持续 10 秒。\n为在场的 Mon3tr 回复 30 点生命。"],
		["指令：战术协同",25.0,"召唤 Mon3tr 近战 10 秒。\n自身和 Mon3tr 攻速均 +50，\nMon3tr 攻击力 +25%。"],
		["指令：熔毁",35.0,"召唤 Mon3tr 近战 15 秒，其攻击力\n+350%，造成真实伤害。"]]],
	["缄默德克萨斯","TEXAS","特种","蓝莓与黑巧","texas","90baff",4,27,0.26,[
		["细雨无声",15.0,"攻击力 +70%，持续 5 秒。\n命中使敌人沉默 5 秒，沉默期间\n高能源石虫和冰爆源石虫不会自爆。"],
		["阵雨连绵",20.0,"3 身位内连斩两刀，各 100% 法伤。\n间隔 0.3 秒，法抗 −30% 持续 10 秒。\n自身攻击 +50%，法术二连击 10 秒。"],
		["剑雨滂沱",35.0,"半径 4 身位内落下两轮 165% 法术\n剑雨，眩晕 2 秒。随后 8 秒跟随自身，\n每秒造成 130% 法伤并眩晕 0.2 秒。"]]],
	["能天使","EXUSIAI","狙击","守护铳","exusiai","ffb449",3,18,0.30,[
		["冲锋模式",8.0,"向前方快速三连发。每发造成\n攻击力 145% 的物理伤害。"],
		["扫射模式",20.0,"普攻变为四连发，每发造成 100%\n物理伤害。持续 10 秒，替换过载。"],
		["过载模式",25.0,"普攻变为五连发，攻速 +20，\n攻击力提升至 110%。\n持续 10 秒，替换扫射。"]]]
]
# Theme, background stone, tile, highlight, light, boss indices.
const THEMES = [
	["切尔诺伯格","201d30","43394a","796071","ffae59",[0]],
	["龙门-外环","241d28","4b3337","97574a","ff7852",[1]],
	["龙门-近卫局大楼","14232b","294143","426869","61edb3",[2,3]],
	["龙门-地下","182439","354e69","658db4","8de4ff",[4]],
	["切尔诺伯格-核心城","181b26","313845","696d7c","f5cb75",[5]],
	["切尔诺伯格-塔顶","240f27","472237","83314c","ff4665",[6]]
]
const FLOORS_PER_THEME = 3

static func total_floors() -> int:
	return THEMES.size() * FLOORS_PER_THEME

static func theme_index(depth: int) -> int:
	return floori((depth - 1) / float(FLOORS_PER_THEME))

static func floor_in_theme(depth: int) -> int:
	return (depth - 1) % FLOORS_PER_THEME + 1

static func is_boss_floor(depth: int) -> bool:
	return floor_in_theme(depth) == FLOORS_PER_THEME

const BOSSES = ["W","碎骨","浮士德","梅菲斯特","霜星-冬痕","爱国者","不死的黑蛇"]
const PHASES = ["多重 C4","狂暴","强击","再生","寒潮","毁灭姿态","不息恶火"]
# Combat archetype per atlas cell: rush, ranged, caster, heavy, area, support.
const ARCHETYPES = [
	[0,1,2,3,4,2,3,0,0], [0,1,2,3,4,3,3,0,0],
	[0,0,2,3,4,0,3,3,0], [0,1,2,3,4,0],
	[0,1,5,3,0,1,1,1,3], [0,1,2,3,0,5]
]
const ROOMS = {"fight":"战斗","elite":"精英","exit":"出口","boss":"首领","treasure":"宝箱","shop":"商店","event":"机遇"}
const Relics = preload("res://scripts/relic_catalog.gd")
const TIER_NAMES = Relics.TIER_NAMES
const TIER_COLORS = Relics.TIER_COLORS
const TIER_BASE_PRICES = Relics.TIER_BASE_PRICES
const ITEMS = Relics.ITEMS

static func item_tier(id: int) -> int:
	return ITEMS[id][2]

static func item_icon_cell(id: int) -> int:
	return ITEMS[id][3]

static func item_unique(id: int) -> bool:
	return ITEMS[id][4]

static func item_eff(id: int) -> Dictionary:
	return ITEMS[id][5]

static func item_theme(id: int) -> String:
	return ITEMS[id][6]

static func item_color(id: int) -> Color:
	return TIER_COLORS[ITEMS[id][2]]

static func find_item(item_name: String) -> int:
	return Relics.find_by_name(item_name)
const EVENTS = [
	["废弃的诊疗台","屏幕还亮着，可以启动一次。",["接受治疗","恢复 2 点生命"],["拆卸零件","获得 10 枚金币"],["离开","保留现状"]],
	["井底的回声","井边有台天平，另一端放着一件藏品。",["献出生命","消耗 1 点生命换取随机藏品"],["投币许愿","花费 8 枚金币换取随机藏品"],["离开","保留现状"]],
	["迷途的信使","信使在等你选择报酬。",["接过包裹","获得 1 件随机藏品"],["收下钱袋","获得 12 枚金币"],["离开","保留现状"]]
]
