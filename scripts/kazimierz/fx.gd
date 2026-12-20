extends RefCounted

const D=preload("res://scripts/data.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const Gold=preload("res://scripts/kazimierz/gold_fx.gd")
const Dawn=preload("res://scripts/kazimierz/dawn_fx.gd")
const Pine=preload("res://scripts/kazimierz/pine_fx.gd")
const Quill=preload("res://scripts/kazimierz/quill_fx.gd")

const FLOOR=["kz_draw","kz_fall","kz_leap","kz_oath","kz_bloom","kz_rally","kz_scope","kz_banner","kz_evade"]

static func dispatch(b,f,muzzle=Vector2.ZERO):
	var t=clampf(1.0-f.time/f.life,0.0,1.0)
	match f.kind:
		"kz_return":Gold.second(b,f,t)
		"kz_gold","kz_spark","kz_draw","kz_sigil","kz_retort":Gold.effect(b,f,t)
		"kz_evade","kz_pine","kz_banner","kz_rally","kz_trail":Pine.effect(b,f,t)
		"kz_scope","kz_release","kz_plume":Quill.effect(b,f,t,muzzle)
		_:Dawn.effect(b,f,t,muzzle)

static func field(g):
	if g.hp<=0:return
	var b=Batch.new()
	match g.selected:
		D.MLYNAR:Gold.field(g,b)
		D.NEARL:Dawn.radiant(g,b)
		D.BLEMISHINE:Dawn.paladin(g,b)
		D.FLAMETAIL:Pine.field(g,b)
		D.FARTOOTH:Quill.field(g,b)
	for f in g.fx:
		if f.kind=="kz_evade":Pine.afterimage(g,f,clampf(1.0-f.time/f.life,0.0,1.0))
		if f.kind in FLOOR:dispatch(b,f)
	b.flush(g)

static func mark(g,e,height):
	if not e.get("sunlit",false) and e.get("slumber",0)<=0:return
	var b=Batch.new()
	Dawn.mark(b,e,height,g.run_time)
	b.flush(g)

static func overlay(g,muzzle):
	var b=Batch.new()
	if g.selected==D.FARTOOTH:
		for shot in g.bullets:
			if shot.style=="quill" and shot.delay<=0:Quill.bolt(g,b,shot,muzzle)
	for f in g.fx:
		if f.kind.begins_with("kz_") and f.kind not in FLOOR:dispatch(b,f,muzzle)
	b.flush(g)
