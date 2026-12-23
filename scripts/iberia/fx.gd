extends RefCounted
const D=preload("res://scripts/data.gd")
const Batch=preload("res://scripts/fx_batch.gd")
const Silver=preload("res://scripts/iberia/silver_fx.gd")
const Verdict=preload("res://scripts/iberia/verdict_fx.gd")
const Tide=preload("res://scripts/iberia/tide_fx.gd")
const Venom=preload("res://scripts/iberia/venom_fx.gd")

# Large casting flashes belong behind all actors, hit marks and projectiles
# belong in front. This also keeps overlapping treatments readable in co-op.
const BEHIND=["ib_water","ib_beacon","ib_crown","ib_retort","ib_rose","ib_judgment"]

static func field(g):
	if g.hp<=0:return
	var b=Batch.new()
	match g.selected:
		D.LODESTAR:Silver.field(g,b)
		D.IRENE:Verdict.field(g,b)
		D.LUMEN:Tide.field(g,b)
		D.THORNS:Venom.hero(g,b,true)
	for f in g.fx:
		if f.kind not in BEHIND:continue
		var t=clampf(1.0-f.time/f.life,0.0,1.0)
		match f.kind:
			"ib_water","ib_beacon":Tide.effect(b,f,t)
			"ib_crown","ib_retort":Venom.effect(b,f,t)
			_:Verdict.effect(b,f,t,g.player)
	b.flush(g)

# These marks belong to enemies and must be visible from all four seats.
static func mark(g,e,height):
	if e.get("loft",0)<=0 and e.get("venom",0)<=0:return
	var b=Batch.new()
	if e.get("loft",0)>0:Verdict.mark(b,e,g.run_time)
	if e.get("venom",0)>0:Venom.mark(b,e,g.run_time,height)
	b.flush(g)

# Combat uses ground coordinates for swept collision. Lift the projectile off
# the floor at release, then curve it towards the enemy's chest on screen.
static func release(g,shot,muzzle):
	var offset=Vector2.UP*14
	var age=shot.age
	if age>=0.11:return shot.p+offset
	var hand=muzzle-g.player
	if shot.mode>=3:
		hand=shot.v.normalized()*(24 if shot.mode==6 else 42)+Vector2.UP*15
	return shot.p+hand.lerp(offset,smoothstep(0.0,0.11,age))

static func overlay(g,muzzle):
	var b=Batch.new()
	if g.selected==D.THORNS:Venom.hero(g,b,false)
	for shot in g.bullets:
		if shot.style!="iberia" or shot.delay>0:continue
		var pt=release(g,shot,muzzle)
		match shot.mode:
			0:Silver.bolt(g,b,shot,pt)
			1,2:Tide.bolt(b,shot,pt)
			_:Venom.bolt(b,shot,pt)
	for f in g.fx:
		if not f.kind.begins_with("ib_") or f.kind in BEHIND:continue
		var t=clampf(1.0-f.time/f.life,0.0,1.0)
		match f.kind:
			"ib_nova","ib_toss","ib_ward":Silver.effect(g,b,f,t)
			"ib_splash","ib_stream":Tide.effect(b,f,t)
			"ib_saber","ib_ink":Venom.effect(b,f,t)
			_:Verdict.effect(b,f,t,muzzle)
	b.flush(g)
