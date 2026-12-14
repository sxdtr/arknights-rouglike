extends RefCounted

const D = preload("res://scripts/data.gd")
const DIRS = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const EVENT_RATE = 0.20
const ELITE_RATE = 0.20

# Store only cell coordinates. Adjacent cells always share a two-way door.
static func generate(rng: RandomNumberGenerator, depth: int) -> Dictionary:
	var count = rng.randi_range(7,10)
	var cells = [Vector2i.ZERO]
	while cells.size() < count:
		var source = cells[rng.randi_range(0,cells.size()-1)]
		var dest = source + DIRS[rng.randi_range(0,3)]
		if dest not in cells and abs(dest.x) <= 3 and abs(dest.y) <= 3:
			cells.append(dest)
	var order = [Vector2i.ZERO]
	var front = 0
	while front < order.size():
		for d in DIRS:
			var neighbor = order[front]+d
			if neighbor in cells and neighbor not in order:
				order.append(neighbor)
		front += 1
	var last = order.back()
	var plan = {}
	for p in cells:
		plan[p] = {"kind":"fight","cleared":false,"seen":false,"used":false,
			"exit":p == last, "layout":rng.randi_range(0,7),"stock":[]}
	cells.erase(last)
	cells.erase(Vector2i.ZERO)
	for kind in ["treasure","shop"]:
		var cell = cells.pop_at(rng.randi_range(0,cells.size()-1))
		plan[cell].kind = kind
		plan[cell].cleared = true
	var events = 0
	while not cells.is_empty():
		var cell = cells.pop_at(rng.randi_range(0,cells.size()-1))
		if events < 2 and rng.randf() < EVENT_RATE:
			plan[cell].kind = "event"
			plan[cell].cleared = true
			events += 1
		elif rng.randf() < ELITE_RATE:
			plan[cell].kind = "elite"
	var boss = D.is_boss_floor(depth)
	plan[last].kind = "boss" if boss else "exit"
	plan[last].cleared = not boss
	return plan
