extends RefCounted

const Zima=preload("res://scripts/students/zima_fx.gd")
const Rosa=preload("res://scripts/students/rosa_fx.gd")
const D=preload("res://scripts/data.gd")

static func field(g):
	if g.selected==D.ZIMA:Zima.field(g)
	else:Rosa.field(g)

static func mark(g,e):
	if g.selected==D.ZIMA:Zima.mark(g,e)
	else:Rosa.mark(g,e)

static func overlay(g,tip):
	if g.selected==D.ZIMA:Zima.overlay(g,tip)
	else:Rosa.overlay(g,tip)

static func effect(g,f,t):
	if g.selected==D.ZIMA:Zima.effect(g,f,t)
	else:Rosa.effect(g,f,t)
