extends RefCounted

const D=preload("res://scripts/data.gd")
const Flame=preload("res://scripts/ursus/flame_fx.gd")
const Grove=preload("res://scripts/ursus/toska_fx.gd")
const Moon=preload("res://scripts/ursus/moon_fx.gd")
const Domain=preload("res://scripts/ursus/domain_fx.gd")
const Prism=preload("res://scripts/ursus/prism_fx.gd")
const PAINTERS=[Flame,Grove,Moon,Domain,Prism]

static func field(g):
	PAINTERS[g.selected-D.TALULAH].field(g)

static func overlay(g):
	PAINTERS[g.selected-D.TALULAH].overlay(g)

static func mark(g,e):
	if g.selected!=D.HELLAGUR:PAINTERS[g.selected-D.TALULAH].mark(g,e)

static func projectile(g,b):
	PAINTERS[g.selected-D.TALULAH].projectile(g,b)

static func effect(g,f,u):
	PAINTERS[g.selected-D.TALULAH].effect(g,f,clampf(u,0.0,1.0))
