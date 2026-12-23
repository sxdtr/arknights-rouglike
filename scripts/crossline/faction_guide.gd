extends RefCounted
## Strategy suggestions only. The examples reference the read-only catalog.
const FIRST=30
const EXAMPLE=60
const COLS=7
const WHITE=Color.WHITE
const DIM=Color("bcbcbc")
const LINE=Color("383838")
const ENTRIES=[
	{"name":"罗德岛","style":"均衡续航 · 召唤协同","types":"医疗 / 辅助 / 召唤","cards":["art_rhodes_deploy","art_rhodes_med"],
		"steps":[
			"A  凯尔希 · 召唤铁桶  /  罗德岛战术电台",
			"B  阿米娅 · 战术变速  /  博士银印",
			"先用阻挡召唤物挡刀，或留治疗牌把溢出回复转成护盾。"]},
	{"name":"炎","style":"先锋回费 · 场地阵法","types":"先锋 / 场地 / 重装","cards":["art_yan_paint","art_yan_stars"],
		"steps":[
			"A  令 · 岁家召唤  /  “岁怒”",
			"B  陈 · 龙门快斩  /  登天斧",
			"用场地强化镜像，或先回费装武器，给主战留出进攻机会。"]},
	{"name":"东","style":"精兵作战 · 停滞反杀","types":"辅助 / 特种 / 场地","cards":["art_higashi_mirror","trap_higashi_cicada"],
		"steps":[
			"A  遥 · 绯樱精兵  /  “刀舞”",
			"B  嵯峨 · 忍宗停滞  /  契心聆铃",
			"控制己方人数吃满强化，或用陷阱停住敌方主力再反击。"]},
	{"name":"乌萨斯","style":"铁壁防守 · 受伤反击","types":"重装 / 近卫 / 场地","cards":["art_ursus_rage","art_ursus_wall"],
		"steps":[
			"A  赫拉格 · 冰原狂战  /  乌萨斯弯刀",
			"B  塔露拉 · 冻土铁壁  /  乌萨斯断刃",
			"主动受伤叠攻击，或让阻挡干员在前排承受进攻并反击。"]},
	{"name":"叙拉古","style":"陷阱反制 · 潜行伏击","types":"特种 / 陷阱 / 场地","cards":["art_siracusa_pact","trap_siracusa_pack"],
		"steps":[
			"A  缄默德克萨斯 · 陷阱烧血  /  叙拉古人的愤怒",
			"B  贝洛内 · 潜行刺杀  /  贵族刺剑",
			"用密约提前布置陷阱，或在敌人攻击时叫出狼影抢节奏。"]},
	{"name":"卡西米尔","style":"双槽装备 · 主战决胜","types":"装备 / 狙击 / 场地","cards":["art_kazimierz_dual","art_kazimierz_charge"],
		"steps":[
			"A  玛恩纳 · 双刀斩杀  /  国王的新枪",
			"B  耀骑士临光 · 红松速战  /  骑士骨血",
			"双持后再修耐久，或让骑士速战抢攻，靠护盾保住队伍。"]},
	{"name":"维多利亚","style":"铺开阵线 · 全队进攻","types":"先锋 / 召唤 / 技艺","cards":["art_victoria_banner","art_victoria_lion"],
		"steps":[
			"A  琴柳 · 军团铺场  /  诸王的冠冕",
			"B  维娜·维多利亚 · 蒸汽盾阵  /  古旧的蒸汽甲胄",
			"先铺新兵再吃战旗强化，或留冲锋给刚登场的维多利亚干员。"]},
	{"name":"哥伦比亚","style":"抽牌蓄力 · 减费爆发","types":"先锋 / 技艺 / 场地","cards":["art_columbia_proto","art_columbia_vc"],
		"steps":[
			"A  缪尔赛思 · 手牌减费  /  衍生者终端-超级改",
			"B  山 · 机动连击  /  战场装置LUD-99X",
			"手里留高攻干员复制镜像，或先抽牌减费再连续打出大牌。"]},
	{"name":"拉特兰","style":"远程齐射 · 多段点杀","types":"狙击 / 技艺 / 装备","cards":["art_laterano_barrage","art_laterano_sweet"],
		"steps":[
			"A  能天使 · 远程弹幕  /  残弩-连珠",
			"B  空弦 · 圣堂祝福  /  残弩-交叉火力",
			"用远程队伍增加弹幕次数，或把额外攻击交给高攻射手。"]},
	{"name":"莱塔尼亚","style":"技艺连锁 · 延迟爆发","types":"术师 / 主动技艺 / 场地","cards":["art_leithanien_finale","art_leithanien_duet"],
		"steps":[
			"A  艾雅法拉 · 双月核爆  /  莱塔尼亚权杖（重铸）",
			"B  黑键 · 双音控场  /  断杖-织法者",
			"前期用小技艺降低终幕费用，或靠音符给场地追加蓄能。"]},
	{"name":"谢拉格","style":"停滞增伤 · 后期控场","types":"辅助 / 重装 / 技艺","cards":["art_kjerag_avalanche","trap_kjerag_mist"],
		"steps":[
			"A  灵知 · 停滞处决  /  仪式铃",
			"B  圣聆初雪 · 圣山防反  /  凝冰砥石",
			"先冻结再用雪崩击破，或用寒雾拖住双核争取回复时间。"]},
	{"name":"阿戈尔","style":"集中强化 · 单核突破","types":"特种 / 召唤 / 技艺","cards":["art_aegir_assimilate","art_aegir_spawn"],
		"steps":[
			"A  水月 · 大群献祭  /  “海洋的脉搏”",
			"B  浊心斯卡蒂 · 涌潮铺场  /  神音海螺",
			"保留一名主力吸收队友，或铺开幼体，用数量换持续伤害。"]},
	{"name":"伊比利亚","style":"削弱敌阵 · 沉默处决","types":"辅助 / 近卫 / 技艺","cards":["art_iberia_verdict","art_iberia_cleanse"],
		"steps":[
			"A  艾丽妮 · 审判沉默  /  达里奥的提灯",
			"B  流明 · 净海磨血  /  “审判庭之火”",
			"用沉默拆掉敌方能力，或净化己方再削弱敌方主攻手。"]},
	{"name":"米诺斯","style":"单兵迎战 · 护盾反击","types":"重装 / 近卫 / 技艺","cards":["art_minos_labors","art_minos_duel"],
		"steps":[
			"A  帕拉斯 · 孤胆战神  /  米诺斯颂诗",
			"B  火神 · 圣庙方阵  /  湖中神盾",
			"让唯一干员吃满护盾，或指定敌方核心，在决斗中先加盾。"]},
	{"name":"雷姆必拓","style":"退场补给 · 装备接力","types":"近卫 / 先锋 / 装备","cards":["art_rim_excavate","art_rim_detonate"],
		"steps":[
			"A  莱伊 · 碎装接力  /  “剑锤”",
			"B  暴行 · 遗言循环  /  易爆建材箱",
			"提前攒补给检索装备，或重复触发退场效果并保住干员。"]},
	{"name":"玻利瓦尔","style":"加速疲劳 · 耐久消耗","types":"近卫 / 装备 / 技艺","cards":["art_bolivar_blockade","trap_bolivar_escort"],
		"steps":[
			"A  羽毛笔 · 磨库疲劳  /  金酒之杯",
			"B  龙舌兰 · 借抽爆发  /  黄铜指南针",
			"牌库见底时强迫对手抽牌，或用押运加费打乱出牌顺序。"]},
	{"name":"萨米","style":"定向抽牌 · 冰雪干扰","types":"狙击 / 场地 / 技艺","cards":["art_sami_foldartal","art_sami_howl"],
		"steps":[
			"A  提丰 · 高费狙杀  /  萨米大“蜡烛”",
			"B  寒檀 · 萨满冰控  /  雪牝的护手",
			"用密文板拿高费牌并停滞，或等敌方大牌上场再用呼啸。"]},
	{"name":"萨尔贡","style":"持续侵蚀 · 引爆收尾","types":"术师 / 技艺 / 陷阱","cards":["art_sargon_inferno","trap_sargon_venom"],
		"steps":[
			"A  异客 · 热砂侵蚀  /  火油与药膏",
			"B  佩佩 · 绿洲引爆  /  几丁质刺刃",
			"先挂持续伤害再引爆，或让毒陷阱追击已有灼烧的敌人。"]},
	{"name":"汐斯塔","style":"混合出牌 · 回合末回复","types":"医疗 / 场地 / 低费技艺","cards":["art_siesta_encore","art_siesta_improv"],
		"steps":[
			"A  黑 · 多类连击  /  R-45便携式“留声机”",
			"B  锡兰 · 商街续航  /  立体艺术装置",
			"先打两类牌再安可，或检索缺少的牌类补齐本回合连招。"]},
	{"name":"塔拉","style":"亡火复燃 · 退场连锁","types":"医疗 / 场地 / 复活技艺","cards":["art_tara_pyre","trap_tara_undying"],
		"steps":[
			"A  焰影苇草 · 亡火烧血  /  不灭的火炬",
			"B  死芒 · 薪火复活  /  冰中火",
			"等主力退场再双人返场，或提前盖好陷阱让关键干员复活。"]},
	{"name":"深海猎人","style":"同族协同 · 自愈强攻","types":"近卫 / 狙击 / 医疗","cards":["art_hunter_resonate","art_hunter_undying"],
		"steps":[
			"A  斯卡蒂 · 同族强攻  /  海潮的气息",
			"B  乌尔比安 · 孤猎换血  /  猎印",
			"同族不足先检索，或让主力带着不屈效果主动换血。"]},
	{"name":"S.W.E.E.P.","style":"排除陷阱 · 潜行突袭","types":"特种 / 侦察技艺 / 场地","cards":["art_sweep_decap","trap_sweep_wiretap"],
		"steps":[
			"A  阿斯卡纶 · 潜行斩首  /  锈刃-处决",
			"B  红 · 反制拆雷  /  Scout的狙击镜",
			"用斩首处理潜行残血目标，或拦截陷阱和抽牌技艺。"]},
	{"name":"巴别塔","style":"以血换牌 · 逆转战局","types":"核心干员 / 技艺 / 场地","cards":["art_babel_civ","art_babel_forge"],
		"steps":[
			"A  特蕾西娅 · 控血逆转  /  巴别塔誓言",
			"B  维什戴尔 · 血祭抢费  /  “文明的存续”",
			"低血时恢复战线，或用主战生命换解场，触发自损收益。"]},
	{"name":"黑钢国际","style":"战术防具 · 护盾增幅","types":"重装 / 装备 / 护盾技艺","cards":["art_blacksteel_bash","art_blacksteel_vest"],
		"steps":[
			"A  涤火杰西卡 · 重甲盾击  /  堡垒协议-固守",
			"B  雷蛇 · 火力充能  /  远程协议-遥击",
			"先叠盾再打盾击，或给全队补盾并修复双槽装备。"]},
	{"name":"格拉斯哥帮","style":"街头速攻 · 退场接力","types":"先锋 / 近卫 / 低费干员","cards":["art_glasgow_ambush","art_glasgow_relay"],
		"steps":[
			"A  推进之王 · 街头速攻  /  突击协议-利刃",
			"B  因陀罗 · 铁拳传功  /  “断剑”",
			"保留低费干员打出围殴，或先接力再让高攻友方主动交换。"]},
	{"name":"喀兰贸易","style":"积攒补给 · 提前出击","types":"先锋 / 场地 / 高费近卫","cards":["art_karlan_vault","art_karlan_hire"],
		"steps":[
			"A  银灰 · 囤币跳费  /  恐魔金像",
			"B  锏 · 豪商压场  /  坎诺特印记",
			"留两张补给检索高费干员，或把剩余费用一次换成佣兵。"]},
	{"name":"莱茵生命","style":"护盾转攻 · 单体爆发","types":"重装 / 医疗 / 技艺","cards":["art_rhine_overload","art_rhine_double"],
		"steps":[
			"A  塞雷娅 · 巨盾爆破  /  源石环境发生器",
			"B  伊芙利特 · 科研灼烧  /  医者-强效试剂",
			"叠盾后一次转攻，或把护盾集中在单个核心身上再翻倍。"]},
	{"name":"公共阵营","style":"低费补位 · 灵活过渡","types":"预备干员 / 阻挡 / 医疗","cards":["pub_scout","pub_guard"],
		"steps":[
			"和罗德岛一样，公共阵营不占两个外部阵营的名额。",
			"用 1 费先锋换掉残血目标，退场后留下应急补给。",
			"缺防守就补重装和医疗，撑到主力上场再反攻。"]}
]

static func faction_box(i):
	return Rect2(340+i%COLS*130,211+i/COLS*52,118,44)

static func example_box(i):
	return Rect2(907+i*172,450,159,209)

static func hit(p):
	for i in ENTRIES.size():
		if faction_box(i).has_point(p):return FIRST+i
	for i in 2:
		if example_box(i).has_point(p):return EXAMPLE+i
	return -1

static func draw(g,c,hot):
	g.label("每个阵营可选两条主战路线。四类卡牌共用两个外部阵营名额。",490,172,16,DIM)
	for i in ENTRIES.size():
		var box=faction_box(i)
		var selected=c.faction_index==i
		g.draw_rect(box,WHITE if selected else Color("171717"))
		if hot==FIRST+i:g.draw_rect(box.grow(2),WHITE,false,1)
		var name=ENTRIES[i].name
		g.mid(name,box.get_center().x,box.position.y+29,18,Color.BLACK if selected else WHITE,true)
	g.rect(340,426,898,1,LINE)
	var row=ENTRIES[c.faction_index]
	var title=row.name
	g.label(title,340,476,26,WHITE,true)
	var edge=340+g.bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	g.rect(edge+17,456,1,21,LINE)
	g.label(row.style,edge+35,475,21,WHITE,true)
	g.label("配牌",340,515,17,DIM)
	g.label(row.types,402,515,17,DIM)
	g.rect(340,535,538,1,LINE)
	for i in row.steps.size():
		var y=572+i*44
		g.label("%02d"%(i+1),340,y-1,15,DIM,true)
		var text=row.steps[i]
		var size=c.View.Face.fit_text(g.font,text,501,18)
		g.label(text,377,y,size,WHITE)
	for i in row.cards.size():
		var card=c.book.pool[row.cards[i]]
		c.View.Face.draw(g,card,example_box(i),0,hot==EXAMPLE+i)
	var text="点击卡牌放大" if row.name=="公共阵营" else "流派 A                          流派 B"
	g.mid(text,1072,689,15,DIM,true)
