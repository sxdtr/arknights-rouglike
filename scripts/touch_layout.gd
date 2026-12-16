extends RefCounted

# The editor and the live input layer share this geometry. Persist normalized
# coordinates, never coordinates projected for a temporary window size.
const Halls=preload("res://scripts/halls.gd")
const STICK=Vector2(154,589)
const BASE_RADIUS=96.0
const DECK_STICK=Vector2(148,625)
const DECK_RADIUS=75.0
const DECK_DOOR=Rect2(521,36,238,221)
const CENTERS=[Vector2(1082,597),Vector2(911,630),Vector2(988,475),Vector2(1134,452),Vector2(798,572)]
const WIDE=[Vector2(1084,610),Vector2(911,630),Vector2(988,491),Vector2(1166,479),Vector2(798,579)]
const RADII=[90.0,50.0,50.0,50.0,46.0]
const MOVE=5
const COUNT=6
const MIN_SIZE=70
const MAX_SIZE=150
const MIN_OPACITY=30
const TOP=94.0
const DESIGN=Vector2(1280,720)
# Verified non-overlapping positions even with every control at 150%.
# Only needed when projecting a crowded layout onto a different screen.
const SPACIOUS=[Vector2(1050,554),Vector2(800,615),Vector2(1020,246),
	Vector2(1178,182),Vector2(700,225),Vector2(230,554)]
var margin:=Vector2.ZERO
var pad:=Vector2.ZERO
var bounds:=Rect2(0,TOP,1280,720-TOP)
var reserved:Array=[]
var sizes=[100,100,100,100,100,100]
var opacity=[100,100,100,100,100,100]
var anchors:Array=[]
var points:Array=CENTERS+[STICK]
var deck_point:=DECK_STICK
var protected_points:Array=[]
var deck_targets=[DECK_DOOR]

func _init():
	# A single deck layout must leave every hall's visible guides tappable.
	for id in Halls.ROOMS:
		for side in Halls.ROOMS[id].links:
			var box=Halls.guide_rect(side,id)
			if box not in deck_targets:deck_targets.append(box)

func set_targets(targets:Array):
	reserved=targets
	# The shop slots are a few pixels off center. Protect both sides of
	# the reflection so a left-handed layout can be mirrored back exactly.
	protected_points=targets.duplicate()
	for p in targets:
		var opposite=Vector2(DESIGN.x-p.x,p.y)
		if opposite not in protected_points:protected_points.append(opposite)

func layout(view:Vector2):
	margin=((view-DESIGN)*0.5).floor().max(Vector2.ZERO)
	pad=(margin*0.75).round().min(Vector2(220,116))
	bounds=Rect2(-margin.x,TOP,1280+2*margin.x,720+margin.y-TOP)
	reflow()

func base(deck=false) -> Vector2:
	return deck_point if deck else points[MOVE]

func center_at(i:int) -> Vector2:
	return points[i]

func scale_at(i:int) -> float:
	return sizes[i]/100.0

func radius_at(i:int,deck=false) -> float:
	var r=RADII[i] if i!=MOVE else (DECK_RADIUS if deck else BASE_RADIUS)
	return r*scale_at(i)

func hit_radius(i:int,deck=false) -> float:
	return radius_at(i,deck)+(8.0 if i==MOVE else 5.0)

func snapshot() -> Dictionary:
	return {"sizes":sizes.duplicate(),"opacity":opacity.duplicate(),"anchors":anchors.duplicate()}

static func percentages(raw,low:int,high:int) -> Array:
	var out=[100,100,100,100,100,100]
	if raw is Array and raw.size()==COUNT:
		for i in COUNT:
			if (raw[i] is int or raw[i] is float) and is_finite(raw[i]):
				out[i]=clampi(roundi(raw[i]),low,high)
	return out

func restore(data):
	if not data is Dictionary:data={}
	sizes=percentages(data.get("sizes"),MIN_SIZE,MAX_SIZE)
	opacity=percentages(data.get("opacity"),MIN_OPACITY,100)
	var raw=data.get("anchors")
	anchors=[]
	if raw is Array and raw.size()==COUNT:
		for p in raw:
			if not p is Vector2 or not p.is_finite() or p!=p.clamp(Vector2.ZERO,Vector2.ONE):
				anchors.clear()
				break
			anchors.append(p)
	reflow()

func remember():
	anchors=[]
	for p in points:anchors.append((p-bounds.position)/bounds.size)
	fit_deck()

func reflow():
	var defaults=WIDE if pad.x>0 else CENTERS
	var taken=[]
	# A large joystick has fewer possible homes than a skill button.
	var order=range(COUNT)
	order.sort_custom(func(a,b):return hit_radius(a)>hit_radius(b))
	for i in order:
		var p=STICK+Vector2(-pad.x,pad.y) if i==MOVE else defaults[i]+pad
		if not anchors.is_empty():p=bounds.position+anchors[i]*bounds.size
		points[i]=closest(i,p,taken)
		if not points[i].is_finite():
			points=SPACIOUS.duplicate()
			break
		taken.append(i)
	fit_deck()

func fit_deck():
	# On the deck keep the side passages and departure gate tappable.
	var p=DECK_STICK+Vector2(-pad.x,pad.y) if anchors.is_empty() else base()
	deck_point=closest(MOVE,p,[],true)

func bounded(i:int,p:Vector2,deck=false) -> Vector2:
	var box=bounds.grow(-hit_radius(i,deck)-6)
	return p.clamp(box.position,box.end)

func available(i:int,p:Vector2,taken:Array,deck=false) -> bool:
	var r=hit_radius(i,deck)
	if deck:
		for box in deck_targets:
			if p.distance_to(p.clamp(box.position,box.end))<r+1:return false
		return true
	# Leave a central touch target at every door, shop item and interactable.
	for target in protected_points:
		if p.distance_squared_to(target)<(r+24)*(r+24)-0.1:return false
	for j in taken:
		var gap=r+hit_radius(j)+1
		if p.distance_squared_to(points[j])<gap*gap-0.1:return false
	return true

func closest(i:int,want:Vector2,taken:Array,deck=false) -> Vector2:
	var p=bounded(i,want,deck)
	if available(i,p,taken,deck):return p
	# Search only on edits or resize. The first free ring stays near the drop.
	var box=bounds.grow(-hit_radius(i,deck)-6)
	for ring in range(1,ceili(bounds.size.length()/8.0)+1):
		var count=mini(96,ring*8)
		for n in count:
			var q=p+Vector2.from_angle(TAU*n/count)*(ring*8)
			if q==q.clamp(box.position,box.end) and available(i,q,taken,deck):return q
	return Vector2.INF

func place(i:int,p:Vector2) -> bool:
	var others=range(COUNT)
	others.erase(i)
	var target=closest(i,p,others)
	if not target.is_finite():
		# The saved anchors still represent the last valid drop.
		reflow()
		return true
	points[i]=target
	remember()
	return points[i].distance_to(p)>1

func mirror():
	for i in COUNT:points[i].x=1280-points[i].x
	remember()
