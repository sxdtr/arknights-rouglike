extends RefCounted
## Rules reference only. Combat itself is resolved in duel.gd.
const Rules=preload("res://scripts/crossline/duel.gd")
const Book=preload("res://scripts/crossline/decks.gd")
const WHITE=Color.WHITE
const DIM=Color("bcbcbc")
const LINE=Color("383838")
const Status=preload("res://scripts/crossline/card_status.gd")
const FACTIONS=4
const STATUS=5
const TITLES=["基础流程","战斗与反击","场上槽位","关键词","阵营玩法","特殊效果"]
const OPENING=[
	["构筑","每副 %d 张。普通同名卡最多 %d 张，核心卡最多 %d 张。"%[Book.LIMIT,Book.COPIES,Book.CORE_COPIES],"四类牌合计最多两个外部阵营。罗德岛、公共阵营和主战不占名额。"],
	["起手","随机决定先后手。双方各抽 %d 张，可换牌一次，数量不限。换下的牌洗回牌库。"%Rules.HAND,"后手首回合额外得到「应急补给」，使用后本回合费用加 1。"],
	["回合开始","抽 1 张牌并补满费用。首回合各 3 费，从第二回合起上限每回合加 1，最高 %d 费。"%Rules.MAX_COST,"主战技艺冷却减 1。主战和可行动的干员恢复攻击次数。"],
	["行动","拖牌到场上使用，按提示选目标。先选攻击者，再选敌方目标。","点「结束回合」或按 E 交给对手，未用的费用不会保留。"],
	["疲劳与胜负","牌库抽空后，每次再抽牌依次失去 1、2、3… 点生命，护盾无法抵消。","主战生命归零的一方落败。双方同时归零则为平局。"]
]
const SLOTS=[
	["干员","无上限","拖到我方召唤区，干员自动居中排列。","通常从下回合开始攻击。先锋和具有速战的干员可立即攻击。"],
	["装备","%d 槽"%Rules.GEAR,"拖到我方半场装备给主战。满槽时拖到旧装备上，或松手后选替换位。","主战每次攻击通常消耗每件装备 1 点耐久，耐久归零时损毁。"],
	["场地","1 槽","拖到我方半场即可放置，新场地自动替换旧场地。","每到自己的回合开始，剩余回合数减 1，归零时失效。"],
	["陷阱","%d 槽"%Rules.TRAPS,"把陷阱技艺盖放在空槽中，对手只看得到牌背。同名陷阱不可重复盖放。","符合条件时按放置顺序触发并消耗。即时技艺拖到召唤区使用，不占槽。"]
]
const TERMS=[
	["先锋速战","先锋和带有速战的干员在登场回合即可攻击。"],
	["阻挡","有可选的阻挡者时，普通攻击必须先选其中一名。技艺按卡面选目标。"],
	["远程","主动攻击不受反击。被近战干员攻击时，仍会正常回击。"],
	["潜行","不能被敌方指定，仍保护主战。主动攻击时解除，也可能被效果解除。"],
	["停滞","也称冻结。限制本回合或下个己方回合的主动攻击，详见「特殊效果」。"],
	["护盾","先抵消等量伤害，剩余伤害再扣生命。失去生命的效果可无视护盾。"],
	["回手","将非召唤干员移回原主人的手牌，移除场上状态，不触发退场效果。"],
	["反击","受到近战干员的主动攻击时，按反击值额外还击，不消耗攻击次数。"],
	["沉默","禁用干员特性和技能，清除护盾、潜行、停滞与持续伤害，保留当前攻击力和生命值。"],
	["持续伤害","也称灼烧。己方回合末按标记值受到伤害，再将标记减 1。重复施加取较高值。"]
]
const MATRIX=[
	["攻击方","攻击干员时承受","攻击主战时承受"],
	["近战干员","目标攻击力 + 反击值","仅目标反击值"],
	["远程干员","无","无"],
	["主战角色","无","无"]
]

static func heading(g,index):
	g.label(TITLES[index],340,174,28,WHITE,true)
	g.label("%02d    /    %02d"%[index+1,TITLES.size()],1098,172,16,DIM,false,140,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(340,195,898,1,LINE)

static func basics(g):
	var values=[Book.LIMIT,Rules.MAX_HP,Rules.HAND,3,Rules.MAX_COST]
	for i in values.size():
		var x=340+180*i
		g.label(str(values[i]),x,247,30,WHITE,true)
		g.label(["卡组张数","主战生命","起手牌数","首回合费用","费用上限"][i],x+48,245,16,DIM)
	for i in OPENING.size():
		var y=312+i*80
		var row=OPENING[i]
		g.rect(340,y-36,898,1,LINE)
		g.label(row[0],340,y,19,WHITE,true)
		g.label(row[1],470,y,17,WHITE)
		g.label(row[2],470,y+28,17,DIM)

static func combat(g):
	g.label("主战保护",340,237,20,WHITE,true)
	g.label("只要敌方场上仍有存活干员，普通攻击、伤害技艺和主战技能都不能直接伤害敌方主战。",340,270,18,WHITE)
	g.label("潜行干员和召唤物同样提供保护。仅明确写有「可越过干员」的效果可绕过保护。",340,300,18,DIM)
	g.label("主战已受到的持续伤害会照常结算。疲劳也会直接扣除生命。",340,329,17,DIM)
	g.label("战斗与反击矩阵",340,368,20,WHITE,true)
	for i in MATRIX.size():
		var y=382+i*49
		g.rect(340,y,898,48,WHITE if i==0 else Color("141414"))
		for j in 3:
			g.label(MATRIX[i][j],[362,593,959][j],y+31,18,Color.BLACK if i==0 else WHITE,i==0 or j==0)
	g.label("伤害按出手时的数值计算。即使目标在这一击中退场，也会结算应有的反击。",340,620,17,WHITE)
	g.label("攻击被陷阱取消时不结算交战伤害。反击与陷阱、持续伤害等效果分开计算。",340,651,17,DIM)

static func slots(g):
	for i in SLOTS.size():
		var y=254+i*108
		var row=SLOTS[i]
		g.label(row[0],340,y,22,WHITE,true)
		g.label(row[1],340,y+32,17,DIM)
		g.label(row[2],481,y,18,WHITE)
		g.label(row[3],481,y+32,17,DIM)
		g.rect(340,y+70,898,1,LINE)
	g.label("取消出牌时，将卡拖回手牌区再松开，也可按 Esc 或点击鼠标右键。",340,674,16,DIM)

static func draw(g,index):
	heading(g,index)
	match index:
		0:basics(g)
		1:combat(g)
		2:slots(g)
		STATUS:statuses(g)
		3:
			for i in TERMS.size():
				var y=227+i*47
				g.label(TERMS[i][0],340,y,18,WHITE,true)
				g.label(TERMS[i][1],466,y,17,Color("dddddd"))
				if i<TERMS.size()-1:g.rect(340,y+15,898,1,LINE)

static func statuses(g):
	for i in Status.GUIDE.size():
		var row=Status.GUIDE[i]
		var y=236+137*i
		g.label(row[0],341,y,23,WHITE,true)
		g.label(row[1],342,y+29,16,DIM)
		for j in 3:g.label(row[j+2],474,y+30*j,17,WHITE if j==0 else DIM)
		g.rect(340,y+98,898,1,LINE)
	g.rect(340,631,5,40,WHITE)
	g.label("对战时点选干员、召唤物或主战，在右侧详情栏向下滑动，查看当前效果。",361,646,17,WHITE,true)
	g.label("可用滚轮、拖动滚动条或按 Page Down 翻阅。点击底部按钮可在卡面与效果之间切换。",361,673,16,DIM)
