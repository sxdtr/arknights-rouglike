extends RefCounted
## Batches convex polygons, rects, lines, arcs, and glows into minimal
## RenderingServer canvas submissions while preserving exact draw order.

var pts := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()
var glows := []

func clear() -> void:
	pts.clear()
	cols.clear()
	idx.clear()
	glows.clear()

func glow(p: Vector2, r: float, c: Color, a: float) -> void:
	if r <= 0.2 or a <= 0.004:
		return
	glows.append([p, r, c, a])

func flush_glows(g) -> void:
	if glows.is_empty():
		return
	for item in glows:
		g.glow(item[0], item[1], item[2], item[3])
	glows.clear()

func flush_polys(g) -> void:
	if idx.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(), idx, pts, cols)
	pts.clear()
	cols.clear()
	idx.clear()

func flush(g, glows_first := true) -> void:
	if glows_first:
		flush_glows(g)
		flush_polys(g)
	else:
		flush_polys(g)
		flush_glows(g)

func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	if col.a <= 0.002:
		return
	var base := pts.size()
	pts.push_back(a)
	pts.push_back(b)
	pts.push_back(c)
	pts.push_back(d)
	cols.push_back(col)
	cols.push_back(col)
	cols.push_back(col)
	cols.push_back(col)
	idx.push_back(base)
	idx.push_back(base + 1)
	idx.push_back(base + 2)
	idx.push_back(base)
	idx.push_back(base + 2)
	idx.push_back(base + 3)

func tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	if col.a <= 0.002:
		return
	var base := pts.size()
	pts.push_back(a)
	pts.push_back(b)
	pts.push_back(c)
	cols.push_back(col)
	cols.push_back(col)
	cols.push_back(col)
	idx.push_back(base)
	idx.push_back(base + 1)
	idx.push_back(base + 2)

func rect(x: float, y: float, w: float, h: float, col: Color) -> void:
	if w <= 0.0 or h <= 0.0 or col.a <= 0.002:
		return
	quad(Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), col)

func diamond(p: Vector2, r: float, col: Color) -> void:
	if r < 0.25 or col.a <= 0.002:
		return
	quad(p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0), col)

func poly(points: PackedVector2Array, col: Color) -> void:
	var n := points.size()
	if n < 3 or col.a <= 0.002:
		return
	var base := pts.size()
	pts.append_array(points)
	for i in n:
		cols.push_back(col)
	for i in range(1, n - 1):
		idx.push_back(base)
		idx.push_back(base + i)
		idx.push_back(base + i + 1)

func poly_colors(points: PackedVector2Array, colors: PackedColorArray) -> void:
	var n := points.size()
	if n < 3:
		return
	var base := pts.size()
	pts.append_array(points)
	cols.append_array(colors)
	for i in range(1, n - 1):
		idx.push_back(base)
		idx.push_back(base + i)
		idx.push_back(base + i + 1)

func line(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	if col.a <= 0.002 or w <= 0.02:
		return
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return
	var n := Vector2(-d.y, d.x) * (w * 0.5 / l)
	quad(a - n, b - n, b + n, a + n, col)

func polyline(points: PackedVector2Array, w: float, col: Color) -> void:
	var n := points.size()
	if n < 2 or col.a <= 0.002 or w <= 0.02:
		return
	for i in n - 1:
		line(points[i], points[i + 1], w, col)

func polyline_colors(points: PackedVector2Array, colors: PackedColorArray, w: float) -> void:
	var n := points.size()
	if n < 2 or w <= 0.02:
		return
	var half := w * 0.5
	for i in n - 1:
		var a := points[i]
		var b := points[i + 1]
		var d := b - a
		var l := d.length()
		if l < 0.05:
			continue
		var ca := colors[i]
		var cb := colors[i + 1]
		if ca.a <= 0.002 and cb.a <= 0.002:
			continue
		var off := Vector2(-d.y, d.x) * (half / l)
		var base := pts.size()
		pts.push_back(a - off)
		pts.push_back(b - off)
		pts.push_back(b + off)
		pts.push_back(a + off)
		cols.push_back(ca)
		cols.push_back(cb)
		cols.push_back(cb)
		cols.push_back(ca)
		idx.push_back(base)
		idx.push_back(base + 1)
		idx.push_back(base + 2)
		idx.push_back(base)
		idx.push_back(base + 2)
		idx.push_back(base + 3)

func circle(p: Vector2, r: float, col: Color, segs := 14) -> void:
	if r < 0.25 or col.a <= 0.002:
		return
	var base := pts.size()
	pts.push_back(p)
	cols.push_back(col)
	for i in segs:
		var a := TAU * i / segs
		pts.push_back(p + Vector2(cos(a), sin(a)) * r)
		cols.push_back(col)
	for i in segs:
		idx.push_back(base)
		idx.push_back(base + 1 + i)
		idx.push_back(base + 1 + ((i + 1) % segs))

func arc_ring(p: Vector2, r: float, start: float, span: float, w: float, col: Color, segs := 28, aspect := 1.0) -> void:
	if r < 1.0 or absf(span) < 0.02 or w <= 0.05 or col.a <= 0.002:
		return
	var hw := w * 0.5
	var base := pts.size()
	for i in segs + 1:
		var a := start + span * i / segs
		var dx := cos(a)
		var dy := sin(a)
		var cx := dx * r
		var cy := dy * r * aspect
		var nx := dx * hw
		var ny := dy * hw * aspect
		pts.push_back(p + Vector2(cx + nx, cy + ny))
		pts.push_back(p + Vector2(cx - nx, cy - ny))
		cols.push_back(col)
		cols.push_back(col)
	for i in segs:
		var k := base + i * 2
		idx.push_back(k)
		idx.push_back(k + 2)
		idx.push_back(k + 3)
		idx.push_back(k)
		idx.push_back(k + 3)
		idx.push_back(k + 1)

func strip_begin() -> int:
	return pts.size()

func strip_push(outer_pt: Vector2, inner_pt: Vector2, outer_c: Color, inner_c: Color) -> void:
	pts.push_back(outer_pt)
	pts.push_back(inner_pt)
	cols.push_back(outer_c)
	cols.push_back(inner_c)

func strip_end(base: int, segs: int) -> void:
	for i in segs:
		var k := base + i * 2
		idx.push_back(k)
		idx.push_back(k + 2)
		idx.push_back(k + 3)
		idx.push_back(k)
		idx.push_back(k + 3)
		idx.push_back(k + 1)
