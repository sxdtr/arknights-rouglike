extends RefCounted

# Atlas order: four steps, rest, wind-up, release and follow-through.
const IDLE = 4
const WINDUP = 5
const RELEASE = 6
const RECOVER = 7
const RELEASE_END = 0.63
const STRIDE = 96.0

var stride := 0.0
var moving := false
var phase := 1.0
var duration := 0.25
var direction := Vector2.RIGHT
var guard_arc

func reset():
	guard_arc = null
	stride = 0.0
	moving = false
	phase = 1.0

func travel(distance: float, backwards := false):
	moving = distance > 0.001
	var advance = distance / STRIDE
	stride = fposmod(stride + (-advance if backwards else advance), 1.0) if moving else 0.0

func strike(aim: Vector2, seconds: float):
	guard_arc = null
	direction = aim
	duration = seconds
	phase = 0.0

func tick(dt: float):
	phase = minf(1.0, phase + dt / duration)
	if phase >= RELEASE_END: guard_arc = null

func frame() -> int:
	if phase < 0.18: return WINDUP
	if phase < RELEASE_END: return RELEASE
	if phase < 1.0: return RECOVER
	return int(stride * 4) if moving else IDLE

func extension() -> float:
	if phase < 0.18: return lerpf(-4.0, 12.0, phase / 0.18)
	return 12.0 * (1.0 - smoothstep(0.38, 1.0, phase))

static func swing_angle(progress: float) -> float:
	return lerpf(-1.25,0.90,smoothstep(0.0,0.52,progress))

func blade_angle() -> float:
	return swing_angle(phase) - 0.9 * smoothstep(0.6,1.0,phase)
