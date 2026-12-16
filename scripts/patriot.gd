extends RefCounted

# Alternating salvos share their telegraph geometry with the renderer.
const RING="盾阵"
const CROSS="裂地"
const SHARD="cinder"
const SPACING=150.0
const RING_LEAD=0.90
const NEXT_RING=0.46
const FIRST_HIT=0.98
const OUTER_HIT=1.56
const TURN=0.22
const GLOW=Color("ffc766")
const RUST=Color("ff7655")

static func special(g,e,n,hard,dir):
	# Keep the original opening, and every other second-phase straight throw.
	if (not hard and n%4==1) or (hard and n%8==2):
		var side=1 if n%8<4 else -1
		var waves=3 if hard else 2
		var angle=dir.angle()+side*0.38
		g.add_effect("skill",e.p+Vector2.UP*90,GLOW,18,0.8,RING)
		warn_ring(g,e.p,angle,hard,waves,RING_LEAD,-side*TURN)
		e.cd=2.50 if hard else 2.15
		g.sound("bolt",-14)
		return true
	if (not hard and n%4==3) or (hard and n%8==6):
		var p=g.player
		var angle=PI/4 if hard else 0.0
		g.add_effect("skill",e.p+Vector2.UP*90,RUST,18,0.8,CROSS)
		warn_cross(g,p,angle,hard,true)
		for j in 4:
			var a=angle+j*PI/2
			var q=p+Vector2.from_angle(a)*SPACING
			# Do not clamp several blast centres on top of a cornered player.
			if g.FIELD.grow(-12).has_point(q):
				warn_cross(g,q,a,hard,false)
		e.cd=2.32
		g.sound("bolt",-14)
		return true
	return false

static func warn_ring(g,p,angle,hard,waves,delay,turn):
	g.warnings.append({"type":RING,"p":p,"angle":angle,"turn":turn,"waves":waves,
		"hard":hard,"time":delay,"life":delay,"r":0.0,"power":12,"ice":false})

static func warn_cross(g,p,angle,hard,center):
	var delay=FIRST_HIT if center else OUTER_HIT
	g.warnings.append({"type":CROSS,"p":p,"angle":angle,"hard":hard,"center":center,
		"time":delay,"life":delay,"r":68 if center else (61 if hard else 54),"power":15,"ice":false})

static func directions(w):
	# Leave three empty slots on each of two opposite sides. The shift
	# between successive waves is smaller than a gap's half-width.
	var half=14 if w.hard else 12
	var rays=PackedVector2Array()
	for side in 2:
		for i in range(2,half-1):
			rays.append(Vector2.from_angle(w.angle+side*PI+i*PI/half))
	return rays

static func shot(g,w,dir,speed,col):
	g.projectile(w.p,dir,speed,w.power,false,col,7)
	g.bullets.back().style=SHARD

static func fire_ring(g,w):
	for ray in directions(w):
		shot(g,w,ray,196 if w.hard else 176,GLOW)
	if w.waves>1:
		warn_ring(g,w.p,w.angle+w.turn,w.hard,w.waves-1,NEXT_RING,w.turn)
	g.add_effect("ring",w.p,GLOW,88,0.32)
	g.sound("bolt",-16)

static func fire_cross(g,w):
	if w.center:
		for axis in 4:
			for offset in [-0.14,0.0,0.14]:
				shot(g,w,Vector2.from_angle(w.angle+axis*PI/2+offset),SPACING/(OUTER_HIT-FIRST_HIT),RUST)
	else:
		# Spray outwards. The centre reopens after the first explosion.
		var count=7 if w.hard else 5
		for i in count:
			var a=w.angle+lerpf(-1.22,1.22,float(i)/(count-1))
			shot(g,w,Vector2.from_angle(a),207 if w.hard else 188,RUST)
