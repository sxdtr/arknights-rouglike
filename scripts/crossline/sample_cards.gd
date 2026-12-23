extends RefCounted
## Collectible cards and separate, non-deck tokens. IDs (not values or effects) are persisted in decks.
const D=preload("res://scripts/data.gd")
const ORIGINAL_HEROES={
	"amiya":{"name":"精神爆发","cost":2,"cd":2,"effect":"对一个敌方目标造成 2 点伤害，抽 1 张牌。","target":true},
	"chen":{"name":"赤霄","cost":3,"cd":3,"effect":"本回合主战攻击 +3，可额外攻击一次。","target":false},
	"kaltsit":{"name":"战术协同","cost":3,"cd":3,"effect":"召唤一个 3/4 的 Mon3tr，具有阻挡。","target":false}
}
# Portrait, faction, cost, attack, health, keywords, printed effect. Keep the original library order.
const UNITS=[
	[0,"罗德岛",3,3,3,[],"进场时若敌方无干员，\n其主战受到 2 点伤害。"],
	[D.CHEN,"炎",4,5,3,["rush"],"速战。登场当回合\n即可攻击。"],
	[2,"罗德岛",4,2,5,[],"回合末为伤势最重的\n友方（含主战）回复 2。"],
	[D.TEXAS,"叙拉古",4,3,3,["bounce"],"进场将 1 名费用 ≤3\n的敌方非召唤干员\n弹回手牌。"],
	[D.EXUSIAI,"拉特兰",3,3,2,["ranged"],"远程。主动攻击时\n不受反击。"],
	[D.HOSHIGUMA,"炎",6,3,10,["block"],"阻挡。敌方攻击时\n必须优先选择阻挡者。"],
	[D.SWIRE,"炎",2,2,3,[],"退场时抽 1 张牌。"],
	[D.LIN,"炎",3,3,3,["stealth"],"潜行。主动攻击前\n无法被敌方指定。"],
	[D.NIAN,"炎",5,3,6,["block"],"阻挡。进场时\n获得 2 点护盾。"],
	[D.DUSK,"炎",4,3,3,[],"进场时召唤 1 个\n1/2 的小自在。"],
	[D.LING,"炎",5,3,5,[],"进场时全体友方\n（含主战）获 1 护盾。"],
	[D.CHONGYUE,"炎",4,4,4,[],"每次主动攻击后，\n自身攻击永久 +1。"],
	[D.FLAMETAIL,"卡西米尔",2,2,2,[],"先锋。进场时\n本回合费用 +1。"],
	[D.SHU,"炎",5,2,7,["block"],"阻挡。回合末全体\n友方回复 1，有场地\n则改为回复 2。"],
	[D.YU,"炎",4,2,6,["block"],"阻挡，反击 1。\n被攻击时对攻击者\n施加持续伤害 1。"],
	[D.WANG,"炎",6,3,5,[],"进场对全体敌方干员\n造成 2 点伤害，召唤\n2/2 阻挡的棋子。"],
	[D.LAPPLAND,"叙拉古",5,4,4,["ranged"],"远程。进场沉默 1 名\n敌方干员，召唤 2/1\n速战的狼灵。"],
	[D.VULPISFOGLIA,"叙拉古",2,2,2,["stealth"],"先锋，潜行。进场时\n本回合费用 +1。"],
	[D.PENANCE,"叙拉古",5,3,7,["block"],"阻挡，反击 2。\n进场获得 2 点护盾。"],
	[D.VIGIL,"叙拉古",3,2,3,[],"先锋。进场召唤 1 个\n2/1 速战的狼影。"],
	[D.BELLONE,"叙拉古",4,4,3,["stealth"],"潜行。主动攻击击倒\n目标后重新潜行。"],
	[D.SUZURAN,"叙拉古",4,1,5,[],"回合末使攻击最高的\n敌方干员停滞 1。"],
	[D.ANGELINA,"叙拉古",3,2,3,["bounce"],"进场将费用 ≤2 的敌方\n非召唤干员回手。若无\n目标，另 1 名友方干员\n获得 +1/+1。"],
	[D.SAGA,"东",5,4,5,[],"先锋。进场本回合\n费用 +2，下一名部署\n的友方干员获得速战。"],
	[D.HARUKA,"东",3,2,4,[],"回合末若己方干员\n不超过 2 名，自身与\n主战各获 2 点护盾。"],
	[D.MIZUKI,"阿戈尔",4,3,5,[],"每当其他干员退场，\n自身永久 +1/+1。"],
	[D.TALULAH,"乌萨斯",7,6,6,[],"进场对所有敌方干员\n造成 2 点伤害并施加\n持续伤害 2。"],
	[D.TOSKA,"乌萨斯",3,2,4,[],"进场使 1 名敌方干员\n停滞 1，己方主战\n获得 2 点护盾。"],
	[D.HELLAGUR,"乌萨斯",6,4,7,[],"每次受伤后攻击 +2。\n主动攻击后自身\n回复 2 点生命。"],
	[D.DOMINION,"乌萨斯",5,3,6,[],"反击 2。进场使全体\n敌方干员停滞 1。"],
	[D.VIY,"乌萨斯",4,3,4,["ranged"],"远程。每当其他友方\n干员受伤，本回合\n自身攻击 +1。"],
	[D.ZIMA,"乌萨斯",4,3,5,["block"],"阻挡。进场本回合费用\n+1，其他乌萨斯友方\n干员攻击 +1。"],
	[D.ROSA,"乌萨斯",5,4,4,["ranged"],"远程。攻击阻挡目标\n时伤害 +2。"],
	[D.LODESTAR,"伊比利亚",4,2,5,[],"进场使 1 名敌方干员\n攻击 −2（最低 0），\n最重伤友方回复 2。"],
	[D.IRENE,"伊比利亚",4,4,4,[],"进场沉默 1 名敌方\n干员并对其造成\n2 点伤害。"],
	[D.LUMEN,"伊比利亚",3,1,4,[],"进场解除 1 名友方\n干员的停滞与持续\n伤害，并为其回复 3。"],
	[D.THORNS,"伊比利亚",5,4,5,["ranged"],"远程，反击 1。\n主动攻击命中时施加\n持续伤害 2。"],
	[D.MLYNAR,"卡西米尔",6,3,8,["block"],"阻挡，反击 2。\n己方回合末若本回合\n未攻击，永久攻击 +2。"],
	[D.NEARL,"卡西米尔",6,5,5,["rush"],"速战。进场获 3 护盾\n并使 1 名敌方干员\n停滞 1。"],
	[D.BLEMISHINE,"卡西米尔",4,2,6,["block"],"阻挡。主动攻击后\n为最重伤的友方\n（含主战）回复 2。"],
	[D.FARTOOTH,"卡西米尔",4,4,2,["ranged"],"远程。己方主战有\n装备时自身攻击 +1。"]
]
# Card-only operators use their stable IDs instead of a main roster index.
const CARD_UNITS=[
	["pub_scout","预备干员-先锋","先锋","公共阵营",1,1,2,[],"先锋。退场时获得\n1 张应急补给。"],
	["pub_guard","预备干员-重装","重装","公共阵营",2,1,4,["block"],"阻挡。进场获得\n1 点护盾。"],
	["pub_medic","预备干员-医疗","医疗","公共阵营",2,0,3,[],"回合末为伤势最重的\n友方（含主战）回复 2。"],
	["pub_agent","预备干员-特种","特种","公共阵营",3,2,3,["stealth"],"潜行。进场使 1 名\n敌方干员停滞 1。"],
	["tequila","龙舌兰","近卫","玻利瓦尔",4,1,7,[],"对手每从牌库抽 1 张，\n本回合自身攻击 +2。\n每回合限 2 次。"],
	["muelsyse","缪尔赛思","先锋","哥伦比亚",5,3,4,[],"先锋。进场召唤流形，\n复制手牌中最高攻击\n干员的攻血，至多 4/4。"],
	["gnosis","灵知","辅助","谢拉格",5,2,6,[],"光环。处于停滞的\n敌方干员受到的\n伤害 +2。"],
	["eyjafjalla","艾雅法拉","术师","莱塔尼亚",6,3,5,[],"进场随机对敌方干员\n造成 2 点伤害，共 4 次。\n无干员时命中其主战。"],
	["pallas","帕拉斯","近卫","米诺斯",4,4,4,[],"进场使另 1 名友方\n干员获得 +2/+1\n与 2 点护盾。"],
	["savage","暴行","近卫","雷姆必拓",3,3,3,[],"退场时获得 1 张\n应急补给，并从牌库\n抽 1 张装备卡。"],
	["typhon","提丰","狙击","萨米",6,5,4,["ranged"],"远程。攻击停滞或\n费用 ≥5 的干员时\n伤害 +2。"],
	["passenger","异客","术师","萨尔贡",5,3,5,[],"进场对至多 2 名敌方\n干员施加持续伤害 2。"],
	["saileach","琴柳","先锋","维多利亚",3,2,3,[],"先锋。进场召唤 1/2\n阻挡的军旗，\n本回合费用 +1。"],
	["ascalon","阿斯卡纶","特种","S.W.E.E.P.",4,3,4,["stealth"],"潜行。主动攻击命中\n后施加持续伤害 2。"],
	["theresia","特蕾西娅","辅助","巴别塔",6,2,7,[],"进场若己方主战生命\n≤15，全体友方干员\n+2/+2，主战回复 5。"],
	["skadi","斯卡蒂","近卫","深海猎人",6,5,6,["rush"],"速战。回合末回复 2。\n场上每有另 1 名深海\n猎人，自身 +2/+2。"],
	["jessica","涤火杰西卡","重装","黑钢国际",5,2,7,["block"],"阻挡。进场获 3 护盾。\n额外攻击等于自身\n护盾值的一半，向下取整。"],
	["indra","因陀罗","先锋","格拉斯哥帮",2,2,2,[],"退场时使随机另 1 名\n友方干员永久攻击 +2。"],
	["silverash","银灰","近卫","喀兰贸易",7,6,6,["rush"],"速战。进场解除全体\n敌方干员的潜行并\n对其各造成 3 点伤害。"],
	["saria","塞雷娅","重装","莱茵生命",6,3,8,["block"],"阻挡。进场全体友方\n干员获 2 点护盾。\n回合末己方全体干员\n回复 2。"],
	["ceylon","锡兰","医疗","汐斯塔",3,1,4,[],"回合末有场地时己方\n全体干员回复 2，否则\n最重伤干员回复 2。"],
	["reed","焰影苇草","医疗","塔拉",5,3,5,[],"敌方干员退场时，对\n其主战造成 2 点伤害。\n可越过干员。"]
]
# Card name is independent of the item whose icon is reused.
const GEAR=[
	["gear_scope","原装瞄准镜",7,2,1,3,"主战攻击 +1。"],
	["gear_mask","原装防毒面具",56,3,1,3,"主战攻击 +1。\n反击非远程干员 1 点。"],
	["gear_pistol","原装手枪",167,2,2,2,"主战攻击 +2。"],
	["gear_ring","原装指环",203,3,1,3,"主战攻击 +1。\n主战攻击造成伤害时\n主战回复 2。"],
	["gear_scepter","原装法杖",256,4,3,2,"主战攻击 +3。"],
	["gear_map","原装地图",6,1,1,1,"主战攻击 +1。\n装备时抽 1 张牌。"],
	["gear_chixiao","赤霄剑鞘",718,4,3,3,"主战攻击 +3。\n主战攻击击倒干员时\n可再攻击 1 次。\n每回合限 1 次。"],
	["gear_lance","骑士枪铭·辉光",479,3,2,3,"主战攻击 +2。\n拥有 2 件装备时\n额外提供 +2 攻击。"],
	["gear_tactical_shield","战术盾牌 MK-II",772,3,1,4,"主战攻击 +1。\n装备时获 3 护盾。\n有护盾时本件不耗耐久。"],
	["gear_drill","采矿钻锤",214,2,2,2,"主战攻击 +2。\n损毁时抽 1 张牌并\n获得 1 张应急补给。"]
]
const ARTS=[
	["skill_chant","战术咏唱","crystal",2,false,"抽 2 张牌。"],
	["skill_shadow","赤霄：绝影","blade",2,true,"使对手打出的\n下一张技艺卡失效。"],
	["skill_fortify","指令：加固","shield",1,false,"己方主战回复 3 点\n生命并获 2 点护盾。"],
	["skill_rain","剑雨滂沱","burst",2,true,"下一名敌方干员进场\n受到 2 点伤害并\n停滞 1。"],
	["skill_overload","过载模式","bullet",3,false,"对 1 个敌方目标\n造成 4 点伤害。"],
	["skill_thorns","荆棘","tower",2,true,"阻止一次敌方攻击，\n对攻击者造成 2 点伤害。"],
	["skill_arc","战术电弧","broken_blade",2,false,"对 1 名敌方干员\n造成 3 点伤害。"],
	["skill_purify","审判庭净火","broken_shield",4,false,"随机摧毁敌方 1 件\n装备或场地，沉默\n1 名敌方干员。"],
	["skill_blizzard","暴风雪降临","sluggish",4,false,"敌方全体干员停滞 1\n并受到 1 点伤害。"],
	["skill_swarm","皇家近卫征召","home",3,false,"召唤 2 名 1/2 阻挡\n的卫队新兵。"],
	["skill_sweep","绝密反查","last",2,false,"随机清除敌方 1 张\n陷阱，解除敌方全体\n潜行，抽 1 张牌。"],
	["skill_ember","余烬重燃","heart",3,false,"复活最近退场的己方\n非召唤干员，使其以\n2 点生命返场。"],
	["skill_oath","薪火誓约","cross",2,false,"己方主战失去 3 生命，\n无视护盾，可越过干员。\n本回合费用 +2，抽 1 张。"],
	["skill_convert","生态转化","clock",2,false,"清空 1 名友方干员\n全部护盾，本回合\n获得等量攻击。"],
	["skill_curfew","宵禁令","clock",3,true,"对手本回合打出第 2 张\n牌时，使其下回合费用\n上限不增加，己方抽 1 张。"],
	["skill_vendetta","清算伏击","blade",2,true,"敌方部署费用 ≤4 的\n非召唤干员时，对其\n造成 2 点伤害并回手。"],
	["skill_warning","危机预警","shield",2,true,"敌方攻击己方主战时\n伤害减半（向上取整），\n己方抽 1 张牌。"]
]
const PLACES=[
	["field_city","切尔诺伯格",0,2,3,"己方全体干员\n攻击 +1。"],
	["field_ring","龙门外环",1,2,3,"回合末己方主战\n回复 2 点生命。"],
	["field_tower","近卫局大楼",2,3,3,"己方主战攻击 +2。"],
	["field_underground","龙门地下",3,2,3,"回合末己方干员\n各获得 1 点护盾。"],
	["field_core","核心城",4,2,3,"部署干员时若敌方\n无干员，其主战\n受到 1 点伤害。"],
	["field_spire","核心城塔顶",5,3,3,"回合末若敌方无干员，\n其主战受到 2 点伤害。"],
	["field_volsinii","沃尔西尼夜幕",2,3,3,"己方陷阱触发时，对\n敌方主战造成 2 点伤害。\n可越过干员。"],
	["field_arena","英雄竞技场",0,3,3,"若己方只有 1 名干员，\n该干员获得 +2/+2\n与反击 2。"],
	["field_obsidian","黑曜石庆典",1,3,3,"本回合打出至少 2 类牌，\n回合末主战回复 2，\n随机 1 名己方干员\n获 1 点护盾。"],
	["field_sands","热砂蚀域",4,3,3,"敌方回合末对其生命\n最高的干员施加持续\n伤害 2，无干员时\n改为施加给其主战。"]
]

const CORE=["wang","lappland","saga","talulah","hellagur","thorns","mlynar","nearl","muelsyse","gnosis","eyjafjalla","typhon","theresia","skadi","silverash","saria","reed","gear_chixiao"]
# Targeting, event hooks and parameters shared by play, preview and CPU projections.
const RULES={
	"yu":{"counter":1},
	"penance":{"counter":2},
	"dominion":{"counter":2},
	"thorns":{"counter":1,"burn":2},
	"mlynar":{"counter":2},
	"ascalon":{"burn":2},
	"texas":{"target":"bounce","ceiling":3},
	"angelina":{"target":"bounce","ceiling":2},
	"passenger":{"target":"pair","burn":2},
	"lumen":{"target":"ally"},
	"pallas":{"target":"ally"},
	"reed":{"bypass":true},
	"gear_mask":{"counter":1},
	"gear_tactical_shield":{"shielded":true},
	"skill_overload":{"target":"enemy","damage":4},
	"skill_arc":{"target":"unit","damage":3},
	"skill_purify":{"target":"purge"},
	"skill_convert":{"target":"shield"},
	"skill_oath":{"bypass":true,"true_loss":true},
	"field_volsinii":{"bypass":true},
	"skill_thorns":{"trigger":"attack"},
	"skill_warning":{"trigger":"attack"},
	"skill_rain":{"trigger":"deploy"},
	"skill_vendetta":{"trigger":"deploy"},
	"skill_shadow":{"trigger":"play"},
	"skill_curfew":{"trigger":"play"},
	"nearl":{"target":"unit"},
	"toska":{"target":"unit"},
	"irene":{"target":"unit"},
	"lappland":{"target":"unit"},
	"lodestar":{"target":"unit"},
	"pub_agent":{"target":"unit"},
	"flametail":{"mana":1},
	"vulpisfoglia":{"mana":1},
	"saga":{"mana":2},
	"saileach":{"mana":1},
	"zima":{"mana":1}
}
# Summons have independent identities even when their stats match.
# Name, attack, health, keywords, printed effect. Art uses the token ID.
const SUMMONS={
	"chess_piece":["棋子",2,2,["block"],"阻挡。由望召唤。"],
	"mon3tr":["Mon3tr",3,4,["block"],"阻挡。由凯尔希的\n战术协同召唤。"],
	"ink":["小自在",1,2,[],"由夕召唤。"],
	"wolf_shadow":["狼影",2,1,["rush"],"速战。由伺夜或\n城防征召召唤。"],
	"flow":["流形",1,1,[],"缪尔赛思复制手牌中\n攻击最高干员的攻血，\n至多 4/4。"],
	"tactical_point":["战术点",2,1,["rush"],"速战。由可露希尔召唤。"],
	"slumber_beast":["眠兽",1,2,["block"],"阻挡。由夜半召唤。"],
	"robot_otter":["机械水獭",1,2,[],"由梅尔召唤。"],
	"tentacle":["触手",1,2,[],"由深海色召唤。"],
	"santra":["桑特拉",2,2,["block"],"阻挡。由电弧召唤。"],
	"mobile_camera":["移动摄影仪",1,2,[],"由稀音召唤。"],
	"carlton":["卡尔顿",1,2,[],"由莫菲丝召唤。"],
	"lament_servant":["悲叹的奴仆",1,2,[],"由死芒召唤。"],
	"crab_guard":["磐蟹护卫队",1,2,["block"],"阻挡。由豆苗召唤。"],
	"dragon_l":["龙腾L",2,2,["block"],"阻挡。由麦哲伦召唤。"],
	"paper_doll":["纸偶",1,2,["block"],"阻挡。由风丸\n退场时召唤。"],
	"verdant_double":["替身",1,2,["block"],"阻挡。维荻退场时\n召唤的替身。"],
	"fang_hound":["牙猎犬",1,2,["block"],"阻挡。由罗德岛\n隐秘队召唤。"],
	"cherry_3":["樱桃三号",1,2,["block"],"阻挡。由渡桥召唤。"],
	"puppet_dancer":["木偶舞者",1,2,[],"由特克诺召唤。"],
	"clockwork_bird":["发条羽兽",1,2,[],"由衡沙召唤。"],
	"bena_double":["替身",1,2,["block"],"阻挡。贝娜退场时\n召唤的替身。"],
	"battle_flag":["军旗",1,2,["block"],"阻挡。由琴柳召唤。"],
	"specter_double":["替身",1,2,["block"],"阻挡。归溟幽灵鲨退场时\n召唤的替身。"],
	"wolf_spirit":["狼灵",2,1,["rush"],"速战。由荒芜拉普兰德\n召唤。"],
	"recruit":["卫队新兵",1,2,["block"],"阻挡。优先承受攻击。"],
	"ink_stone":["镜像",2,2,["block"],"阻挡。由镜像替身\n召唤并承受攻击。"]
}
const FACTION_PATH="res://scripts/crossline/faction_expansion.json"
static var PACK=integers(JSON.parse_string(FileAccess.get_file_as_string(FACTION_PATH)))
static var HEROES=leader_data()
static var GENERATED=generated_cards()

static func generated_cards():
	var cards={
		"reserve":{"name":"应急补给","cost":0,"art":"cross","category":2,"detail":"应急卡","effect":"本回合获得\n1 点临时费用。","trap":false}
	}
	for id in SUMMONS:
		var row=SUMMONS[id]
		cards[id]={"name":row[0],"attack":row[1],"health":row[2],"traits":row[3],"effect":row[4],
			"cost":0,"category":0,"detail":"召唤物","art":-3,"summon_art":id}
	for id in PACK.new_tokens:
		var c=PACK.new_tokens[id].duplicate(true)
		c.summon_art=id
		if c.has("rule"):c.target=c.rule.target
		cards[id]=c
	return cards

static func leader_data():
	var leaders=ORIGINAL_HEROES.duplicate(true)
	var routes={}
	for row in PACK.leaders:
		var skill=row.duplicate(true)
		skill.title=skill.name
		skill.name=skill.skill_name
		skill.mode=skill.target
		skill.target=skill.mode!="none"
		skill.route="B" if row.faction in routes else "A"
		routes[row.faction]=true
		if ORIGINAL_HEROES.has(row.id):skill.merge(ORIGINAL_HEROES[row.id],true)
		leaders[row.id]=skill
	return leaders

# Every list is independently playable. Theme decks are also used by the balance harness.
const PRESET=[
	"pub_scout","pub_scout","pub_guard","pub_guard","pub_medic","amiya","amiya","kaltsit","kaltsit",
	"swire","swire","lin","chen","chen","nian","shu","dusk",
	"exusiai","exusiai","exusiai","yu","chongyue","chongyue","wang","ling",
	"gear_pistol","gear_pistol","gear_map","gear_lance","gear_mask",
	"skill_chant","skill_rain","skill_arc","skill_arc","skill_overload","skill_thorns","skill_blizzard",
	"field_city","field_spire","field_ring"
]
const YAN_SIRACUSA=[
	"pub_scout","pub_guard","pub_guard","swire","swire","vulpisfoglia","vulpisfoglia","lappland","penance",
	"penance","texas","texas","texas","bellone","bellone","chen","chen",
	"chen","yu","yu","wang","swire","vulpisfoglia","yu",
	"gear_chixiao","gear_pistol","gear_drill","gear_scepter","gear_scepter",
	"skill_overload","skill_purify","skill_rain","skill_shadow","skill_warning","skill_warning","skill_vendetta","skill_vendetta","skill_purify",
	"field_volsinii","field_volsinii"
]
const URSUS_IBERIA=[
	"pub_scout","pub_guard","pub_guard","pub_agent","pub_agent","viy","viy","zima","zima",
	"dominion","hellagur","talulah","thorns","irene","irene","irene","rosa",
	"rosa","lodestar","lumen","pub_guard","viy","zima",
	"gear_chixiao","gear_pistol","gear_pistol","gear_scepter","gear_scepter",
	"skill_vendetta","skill_overload","skill_arc","skill_arc","skill_blizzard","skill_warning","skill_purify","skill_warning","skill_vendetta","skill_purify",
	"field_ursus_warship","field_spire"
]
const KAZIMIERZ_LATERANO=[
	"pub_scout","pub_scout","pub_scout","pub_guard","pub_guard","pub_agent","pub_agent","amiya","amiya",
	"kaltsit","kaltsit","flametail","flametail","flametail","exusiai","exusiai","exusiai",
	"fartooth","blemishine","blemishine","nearl","mlynar","pub_guard",
	"gear_drill","gear_drill","gear_drill","gear_chixiao","gear_lance","gear_lance","gear_lance","gear_scepter","gear_scepter",
	"skill_arc","skill_overload","skill_blizzard","skill_warning","skill_purify","skill_arc","skill_purify",
	"field_tower"
]
const YAN_HIGASHI=[
	"pub_scout","pub_guard","pub_guard","swire","swire","swire","chen","chen","chen",
	"haruka","haruka","dusk","dusk","dusk","chongyue","chongyue","chongyue",
	"ling","saga","wang","yu","nian","pub_guard","yu",
	"gear_chixiao","gear_tactical_shield","gear_scepter","gear_scepter","gear_scepter","gear_drill","gear_drill",
	"skill_overload","skill_arc","skill_warning","skill_blizzard","skill_vendetta","skill_purify","skill_purify",
	"field_core","field_spire"
]
const EXPANDED_THEMES={
	"维多利亚+哥伦比亚":[
		"op_vigna","op_bstalk","op_cathy","op_pudd","op_puzzle","op_grani","op_skfire","op_cutter",
		"op_coldst","op_harold","op_bpipe","op_tinman","op_horn","op_gdglow","op_serum","op_heyak",
		"op_vigna","op_bstalk","op_cathy","op_pudd","op_puzzle","op_grani","op_skfire","op_cutter",
		"gear_pistol","gear_ring","gear_map","gear_lance","field_victoria_port","field_columbia_trimount","skill_fire_line","skill_frost_lance",
		"skill_deep_freeze","skill_supply_drop","skill_snipe_shot","skill_iron_discipline","trap_frost_wall","trap_ambush_shot","trap_counter_slash","trap_supply_intercept"
	],
	"炎+东":[
		"op_fang","op_kroos","op_wanqin","op_nothin","op_rope","op_sora","op_tknogi","op_utage",
		"op_makiri","op_hmau","op_bison","op_akafyu","op_qiubai","op_chen3","op_lmlee","op_kichi",
		"op_fang","op_kroos","op_wanqin","op_nothin","op_rope","op_sora","op_tknogi","op_utage",
		"gear_pistol","gear_ring","gear_map","gear_lance","field_yan_street","field_higashi_garden","skill_call_militia","skill_shadow_veil",
		"skill_war_drums","skill_tactical_retreat","skill_aegis_wall","skill_duel_challenge","trap_mirror_guard","trap_smoke_bomb","trap_tax_toll","trap_snare_wire"
	],
	"乌萨斯+萨尔贡":[
		"op_wintim","op_medic2","op_leto","op_sesa","op_flint","op_botany","op_alga","op_bubble",
		"op_mantic","op_tomimi","op_branch","op_absin","op_pepe","op_narant","op_tuye","op_beewax",
		"op_wintim","op_medic2","op_leto","op_sesa","op_flint","op_botany","op_alga","op_bubble",
		"gear_pistol","gear_ring","gear_map","gear_lance","field_ursus_warship","field_sargon_oasis","skill_scorched_earth","skill_venom_mist",
		"skill_detonate_burn","skill_blood_ritual","skill_titan_infusion","skill_mine_blast","trap_blood_debt","trap_iron_cage","trap_flame_mine","trap_last_resort"
	],
	"拉特兰+莱塔尼亚":[
		"op_confes","op_falco","op_akkord","op_glaze","op_spikes","op_inside","op_skgoat","op_spuria",
		"op_kaitou","op_excu","op_cello","op_agoat2","op_ebnhlz","op_archet","op_pianst","op_angel2",
		"op_confes","op_falco","op_akkord","op_glaze","op_spikes","op_inside","op_skgoat","op_spuria",
		"gear_pistol","gear_ring","gear_map","gear_lance","field_laterano_cathedral","field_leithanien_hall","skill_holy_sanction","skill_pierce_arrow",
		"skill_silence_order","skill_cathedral_hymn","skill_soul_echo","skill_raze_ground","trap_backfire","trap_silence_snare","trap_emergency_shield","trap_counter_slash"
	]
}

const THEMES={
	"炎+叙拉古":YAN_SIRACUSA,
	"乌萨斯+伊比利亚":URSUS_IBERIA,
	"卡西米尔+拉特兰":KAZIMIERZ_LATERANO,
	"炎+东":YAN_HIGASHI
}

static func operator_card(art,name,role,row):
	return {"category":0,"art":art,"name":name,"detail":role,"faction":row[0],
		"cost":row[1],"attack":row[2],"health":row[3],"traits":row[4],"effect":row[5]}

const FACTIONS=[
	"罗德岛","公共阵营","炎","阿戈尔","玻利瓦尔","哥伦比亚","东","伊比利亚",
	"卡西米尔","谢拉格","拉特兰","莱塔尼亚","米诺斯","雷姆必拓","萨米",
	"萨尔贡","叙拉古","乌萨斯","维多利亚","S.W.E.E.P.","巴别塔","深海猎人",
	"黑钢国际","格拉斯哥帮","喀兰贸易","莱茵生命","汐斯塔","塔拉"
]
const EXPANSION="res://scripts/crossline/expansion_cards.json"
static var extra={}

# JSON stores all numbers as doubles. Combat math and indices require integers.
static func integers(value):
	if value is float:return int(value)
	if value is Dictionary or value is Array:
		for key in (value.keys() if value is Dictionary else range(value.size())):
			value[key]=integers(value[key])
	return value

static func expansion(base):
	if not extra.is_empty():return extra
	var groups=JSON.parse_string(FileAccess.get_file_as_string(EXPANSION))
	if not groups is Dictionary or not groups.has_all(["operators","fields","arts"]) or groups.operators.size()!=357 or groups.fields.size()!=30 or groups.arts.size()!=50:
		push_error("Incomplete Crossline expansion")
		return {}
	var parsed={}
	for row in groups.operators+groups.fields+groups.arts:
		if not row is Dictionary or not row.has_all(["id","name","cost","effect","core","rule"]):
			push_error("Missing expansion data")
			return {}
		var card=integers(row)
		var id=card.id
		if card.has("role"):
			card.merge({"category":0,"detail":card.role,"art":-3})
		elif card.has("duration"):
			card.merge({"category":3,"detail":"场地","field_id":id,"art":0})
		elif card.has("trap"):
			card.merge({"category":2,"detail":"陷阱" if card.trap else "技艺","art":"crystal"})
		else:
			push_error("Invalid expansion type: "+id)
			return {}
		var ok=not id.is_empty() and id not in base and id not in GENERATED and id not in parsed and card.rule is Dictionary
		match card.category:
			0:ok=ok and card.has_all(["portrait","faction","subprofession","traits","health","attack","star"]) and card.faction in FACTIONS and card.portrait==id
			2:ok=ok and card.has_all(["scene","trap"]) and card.rule.has("op") and card.trap==card.rule.has("trigger")
			3:ok=ok and card.has_all(["scene","field_id","duration"])
			_:ok=false
		if not ok:
			push_error("Invalid expansion card: "+id)
			return {}
		if card.category==0:
			for event in ["on_enter","on_enter_extra","on_exit"]:
				var action=card.rule.get(event,{})
				if action.get("op")=="summon" and action.get("token","") not in SUMMONS:
					push_error("Unknown summon for "+id)
					return {}
		for key in ["target","counter","burn","mana","ceiling","trigger","bypass"]:
			if card.rule.has(key) and (key!="mana" or card.category==0):card[key]=card.rule[key]
		if card.get("bypass",false) and "越过干员" not in card.effect:
			card.effect+="\n可越过干员。"
		parsed[id]=card
	extra=parsed
	return extra

static func build():
	var cards={}
	for row in UNITS:
		var hero=D.HEROES[row[0]]
		cards[hero[4]]=operator_card(row[0],hero[0],hero[2],row.slice(1))
	for row in CARD_UNITS:
		cards[row[0]]=operator_card(-3,row[1],row[2],row.slice(3))
		cards[row[0]].portrait=row[0]
	for row in GEAR:
		cards[row[0]]={"category":1,"name":row[1],"art":row[2],"detail":"装备",
			"cost":row[3],"attack":row[4],"durability":row[5],"effect":row[6]}
	for row in ARTS:
		cards[row[0]]={"category":2,"name":row[1],"art":row[2],"cost":row[3],
			"detail":"陷阱" if row[4] else "技艺","trap":row[4],"effect":row[5]}
	for row in PLACES:
		cards[row[0]]={"category":3,"name":row[1],"art":row[2],"field_id":row[0],"detail":"场地",
			"cost":row[3],"duration":row[4],"effect":row[5]}
	for id in cards:
		cards[id].core=id in CORE
		if RULES.has(id):cards[id].merge(RULES[id])
	cards.merge(expansion(cards))
	if not merge_factions(cards):
		push_error("Invalid faction expansion")
		return {}
	return cards

static var checked=false

static func merge_factions(cards):
	if cards.size()!=537:return false
	for id in cards:
		var c=cards[id]
		if c.category==0:continue
		if c.has("rule"):
			c=c.duplicate()
			cards[id]=c
		c.faction="公共阵营"
		if PACK.gear_renames.has(id):c.name=PACK.gear_renames[id].name
		if PACK.field_updates.has(id):
			c.merge(PACK.field_updates[id],true)
			if c.has("rule"):c.bypass=c.rule.get("bypass",false)
	for entry in PACK.new_fields+PACK.new_gear+PACK.new_arts:
		var id=entry.id
		if cards.has(id) or GENERATED.has(id):return false
		var c=entry.duplicate()
		if c.has("duration"):c.merge({"category":3,"detail":"场地","field_id":id,"art":0})
		elif c.has("durability"):c.merge({"category":1,"detail":"装备"})
		else:
			c.merge({"category":2,"detail":"陷阱" if c.trap else "技艺","art":"crystal"})
			for key in ["target","trigger","bypass"]:
				if c.rule.has(key):c[key]=c.rule[key]
		cards[id]=c
	if checked:return true
	var counts=[0,0,0,0]
	var used={}
	for c in cards.values():
		if c.faction not in FACTIONS:return false
		counts[c.category]+=1
		if c.has("scene") and not ResourceLoader.exists("res://art/crossline/scenes/%s.webp"%c.scene):
			push_error(c.scene)
			return false
		if c.category==1:
			if c.art<0 or c.art>=D.ITEMS.size() or used.has(c.art) or c.name!=D.ITEMS[c.art][0]:
				push_error("Relic mismatch %s %d"%[c.name,c.art])
				return false
			used[c.art]=true
	checked=counts==[420,64,121,62] and HEROES.size()==54
	return checked
