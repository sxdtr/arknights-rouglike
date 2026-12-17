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

static func create(id):
	if HIGASHI.has(id):return HIGASHI[id].new()
	if SIRACUSA.has(id):return SIRACUSA[id].new()
	return ROLES[id].new() if ROLES.has(id) else null

static func valid(s):
	var east=HIGASHI.has(s.selected)
	if s.has("higashi")!=east:return false
	var local_role=SIRACUSA.has(s.selected)
	if s.has("siracusa")!=local_role or s.has("sui")!=ROLES.has(s.selected):return false
	var role=create(s.selected)
	if role==null:return true
	if not role.load_snapshot(s.higashi if east else (s.siracusa if local_role else s.sui)):return false
	for values in [s.buffs,s.skill_cd]:
		for value in values:
			if not (value is int or value is float) or not is_finite(value) or value<0:return false
	if (local_role or east) and not role.valid_timers(s.buffs):return false
	for i in role.capacity:
		if (role.charges[i]<role.capacity[i])!=(s.skill_cd[i]>0):return false
	return true
