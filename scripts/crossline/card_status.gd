extends RefCounted
## Only read public board state. A row is a title followed by short lines
## that fit the narrow inspector without relying on system word wrapping.
const GUIDE=[
	["沉默","在场期间","禁用干员的技能和特性，清除已有的护盾、反击、潜行、停滞和灼烧。",
	"本回合刚登场的干员还会失去攻击次数。之后仍可获得护盾或新标记。",
	"净化不能解除沉默。回手再部署时，卡牌恢复原有能力。"],
	["冻结","停滞","干员在自己的回合仍有攻击次数时，立即停止本回合的主动攻击。",
	"其他情况限制下个己方回合。停滞不妨碍还击，受限回合结束后解除。",
	"主战触发「冰墙阻截」时，本次攻击被取消，剩余次数清零，下个己方回合也不能攻击。"],
	["灼烧","持续伤害","在持有者的回合末按标记值造成伤害，再将标记减 1，减到 0 时解除。",
	"再次施加取较高值。例如灼烧 3 通常依次造成 3、2、1 点伤害，护盾可抵消。",
	"主战已有的灼烧会穿过干员保护。净化可清除干员的停滞和灼烧。"]
]

# Printed keywords explain what a card can do, separately from any
# conditions actually affecting a fighter. Include wrapped lines in search.
static func keywords(card):
	var text=card.effect.replace("\n","")
	var result=[]
	if "沉默" in text:
		result.append(["沉默","禁用技能和特性，清除护盾、","反击、潜行、停滞和灼烧。","回手再部署可恢复。"])
	if "停滞" in text or "冻结" in text:
		result.append(["冻结 · 停滞","己方回合仍可攻击时立即停滞，","否则限制下个己方回合。","仍可还击，净化可解除。"])
	if "持续伤害" in text or "灼烧" in text or card.get("burn",0)>0:
		result.append(["灼烧 · 持续伤害","己方回合末按标记值受伤，","标记减 1。再次施加取高值。","护盾可抵消，净化可清除。"])
	return result

static func rows(d,side,uid):
	var result=[]
	var u=d.unit(side,uid)
	if u==null:return result
	var s=d.sides[side]
	var h=s.history
	var hero=uid==0
	if not hero and u.silenced:
		result.append(["沉默","技能和特性已失效。","回手再部署后恢复。"])
	var now=(h.get("stopped",false) and d.turn==side) if hero else u.stopped
	var later=h.get("frozen",false) if hero else u.stun
	if now or later:
		var when="本回合" if now else "下个己方回合"
		if now and later:when="本回合和下个己方回合"
		result.append(["冻结 · 停滞",when+"无法主动攻击。","仍可还击，受限回合末解除。"])
		if not hero:
			var extra=d.field_rule(1-side).get("stasis_vuln",0)
			for other in d.sides[1-side].units:
				if d.active(other,"gnosis"):extra+=2
			if extra>0:result.append(["停滞易伤","停滞期间受到的伤害 +%d。"%extra])
	if u.burn>0:
		result.append(["灼烧  %d"%u.burn,"己方回合末受到 %d 点伤害。"%u.burn,
			"结算后降至 %d，重复取高值。"%(u.burn-1) if u.burn>1 else "本次结算后解除。"])
	if u.armor>0:
		result.append(["护盾  %d"%u.armor,"先抵消伤害，耗尽后扣血。"])
	var counter=d.counter_power(side,uid)
	if counter>0:
		result.append(["反击  %d"%counter,"受近战干员攻击时，","额外还击 %d 点。"%counter])
	if hero:
		if d.protected_leader(side):
			result.append(["主战保护","有干员在场，阻止普通攻击","和未注明可越过干员的伤害。"])
		if h.get("locked",false):result.append(["费用封锁","下回合费用上限暂停增长。"])
		if h.get("debt",0)>0:result.append(["费用透支","下回合可用费用减少 %d。"%h.debt])
		if s.buff:result.append(["临时攻击  %+d"%s.buff,"本回合结束后失效。"])
		if s.cd>0:result.append(["技艺冷却  %d"%s.cd,"己方回合开始时减 1。"])
		return result
	if uid in h.round.get("undying",{}):result.append(["不屈","本回合生命最低保留 1 点。","攻击后回复 %d 点生命。"%h.round.undying[uid]])
	if uid in h.round.get("baton",{}):result.append(["接力","本回合退场时向随机友方传递","最多 %d 点攻击并赋予速战。"%h.round.baton[uid]])
	if uid in h.round.get("death_draw",{}):result.append(["退场补给","本回合退场时抽 1 张牌。"])
	if uid in h.round.get("guard",{}):result.append(["掩护","本回合首次受伤减少 1 点。"])
	if u.hidden:result.append(["潜行","无法被敌方指定，仍保护主战。","主动攻击或被揭露后解除。"])
	if d.has_trait(u,"block"):result.append(["阻挡","敌方普通攻击须优先选择","可以被指定的阻挡者。"])
	if d.has_trait(u,"ranged"):result.append(["远程","主动攻击时不会受到还击。"])
	if uid in h.round.fresh and u.attacks>0 and not u.stopped:
		result.append(["速战","登场回合即可主动攻击。"])
	if d.token(u):result.append(["召唤物","可保护主战，无法回手。","退场后不计入阵亡干员。"])
	if not u.silenced and d.cards[u.id].get("burn",0)>0:
		result.append(["攻击附带灼烧","主动命中时施加持续伤害。"])
	var temp=h.round.temp.get(uid,0)
	if temp:result.append(["临时攻击  %+d"%temp,"当前回合结束时失效。"])
	var growth=h.growth.get(uid,0)
	if u.buff or growth:
		result.append(["属性变化","攻击 %+d，生命上限 %+d。"%[u.buff,growth],"离场后移除。"])
	var hp=h.auras.get(uid,0)
	var atk=d.attack_power(side,uid)-maxi(0,d.cards[u.id].attack+u.buff+temp)
	if atk or hp:
		result.append(["条件加成","攻击 %+d，生命上限 %+d。"%[atk,hp],"随场上条件变化。"])
	return result
