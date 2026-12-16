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

static func create(id):
	return ROLES[id].new() if ROLES.has(id) else null

static func valid(s):
	if not ROLES.has(s.selected):return not s.has("sui")
	var role=create(s.selected)
	if not role.load_snapshot(s.get("sui")):return false
	for values in [s.buffs,s.skill_cd]:
		for value in values:
			if not (value is int or value is float) or not is_finite(value) or value<0:return false
	for i in role.capacity:
		if (role.charges[i]<role.capacity[i])!=(s.skill_cd[i]>0):return false
	return true
