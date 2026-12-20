extends RefCounted

const D=preload("res://scripts/data.gd")
const ROLES={
	D.NIAN:preload("res://scripts/nian.gd"),
	D.DUSK:preload("res://scripts/dusk.gd"),
	D.LING:preload("res://scripts/ling.gd"),
	D.CHONGYUE:preload("res://scripts/chongyue.gd"),
	D.SHU:preload("res://scripts/shu.gd"),
	D.YU:preload("res://scripts/yu.gd"),
	D.WANG:preload("res://scripts/wang.gd")
}

# The rosters share the action interface. Keep the original Sui save key
# and its charge validation confined to the original seven IDs.
const SIRACUSA={
	D.LAPPLAND:preload("res://scripts/siracusa/lappland.gd"),
	D.VULPISFOGLIA:preload("res://scripts/siracusa/vulpisfoglia.gd"),
	D.PENANCE:preload("res://scripts/siracusa/penance.gd"),
	D.VIGIL:preload("res://scripts/siracusa/vigil.gd"),
	D.BELLONE:preload("res://scripts/siracusa/bellone.gd"),
	D.SUZURAN:preload("res://scripts/siracusa/suzuran.gd"),
	D.ANGELINA:preload("res://scripts/siracusa/angelina.gd")
}

const HIGASHI={
	D.SAGA:preload("res://scripts/higashi/saga.gd"),
	D.HARUKA:preload("res://scripts/higashi/haruka.gd"),
	D.MIZUKI:preload("res://scripts/higashi/mizuki.gd")
}

const URSUS={
	D.TALULAH:preload("res://scripts/ursus/talulah.gd"),
	D.TOSKA:preload("res://scripts/ursus/toska.gd"),
	D.HELLAGUR:preload("res://scripts/ursus/hellagur.gd"),
	D.DOMINION:preload("res://scripts/ursus/dominion.gd"),
	D.VIY:preload("res://scripts/ursus/viy.gd")
}

const STUDENTS={
	D.ZIMA:preload("res://scripts/students/zima.gd"),
	D.ROSA:preload("res://scripts/students/rosa.gd")
}

const IBERIA={
	D.LODESTAR:preload("res://scripts/iberia/lodestar.gd"),
	D.IRENE:preload("res://scripts/iberia/irene.gd"),
	D.LUMEN:preload("res://scripts/iberia/lumen.gd"),
	D.THORNS:preload("res://scripts/iberia/thorns.gd")
}

const KAZIMIERZ={
	D.MLYNAR:preload("res://scripts/kazimierz/mlynar.gd"),
	D.NEARL:preload("res://scripts/kazimierz/nearl.gd"),
	D.BLEMISHINE:preload("res://scripts/kazimierz/blemishine.gd"),
	D.FLAMETAIL:preload("res://scripts/kazimierz/flametail.gd"),
	D.FARTOOTH:preload("res://scripts/kazimierz/fartooth.gd")
}

const GROUPS={"sui":ROLES,"siracusa":SIRACUSA,"higashi":HIGASHI,"ursus":URSUS,"students":STUDENTS,"iberia":IBERIA,"kazimierz":KAZIMIERZ}

static func save_key(id):
	for key in GROUPS:
		if GROUPS[key].has(id):return key
	return ""

static func create(id):
	var key=save_key(id)
	return GROUPS[key][id].new() if key!="" else null

static func valid(s):
	var key=save_key(s.selected)
	for k in GROUPS:
		if s.has(k)!=(k==key):return false
	var role=create(s.selected)
	if role==null:return true
	if not role.load_snapshot(s[key]):return false
	for values in [s.buffs,s.skill_cd]:
		for value in values:
			if not (value is int or value is float) or not is_finite(value) or value<0:return false
	if key!="sui" and not role.valid_timers(s.buffs):return false
	for i in role.capacity:
		if (role.charges[i]<role.capacity[i])!=(s.skill_cd[i]>0):return false
	return true
