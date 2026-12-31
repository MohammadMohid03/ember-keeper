class_name Glyphs
extends RefCounted
## The interface's icons: flat silhouettes drawn in code, one or two tones each, in the wilderness-poster style.
## `paint` draws one on any canvas item, centred on `at` and about `radius` pixels from its centre to its edge.

const PLUM := Color(0.169, 0.118, 0.247)
const NIGHT := Color(0.09, 0.058, 0.145)
const MAGENTA := Color(0.478, 0.184, 0.353)
const ORANGE := Color(0.949, 0.361, 0.165)
const AMBER := Color(0.969, 0.647, 0.192)
const CREAM := Color(0.976, 0.851, 0.627)
const TEAL := Color(0.11, 0.29, 0.353)

const FLAME: Array[Vector2] = [Vector2(0.02, -1.0), Vector2(0.3, -0.45), Vector2(0.5, -0.62), Vector2(0.7, 0.05),
	Vector2(0.62, 0.6), Vector2(0.3, 0.95), Vector2(-0.3, 0.95), Vector2(-0.62, 0.6), Vector2(-0.7, 0.1),
	Vector2(-0.42, -0.3), Vector2(-0.22, -0.1)]


static func paint(ci: CanvasItem, glyph: StringName, at: Vector2, radius: float, tone: Color, second := Color(0, 0, 0, 0)) -> void:
	var two := second if second.a > 0.0 else tone.darkened(0.45)
	ci.draw_set_transform(at, 0.0, Vector2.ONE * radius)
	match glyph:
		&"flame":
			_poly(ci, FLAME, tone)
		&"heart":
			var pts: Array[Vector2] = []
			for k in 24:
				var a := TAU * k / 24.0
				pts.append(Vector2(pow(sin(a), 3.0) * 0.95,
					-(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) / 17.0))
			_poly(ci, pts, tone)
		&"log":
			_bar(ci, Vector2(-0.6, 0.32), Vector2(0.55, -0.25), 0.52, tone)
			ci.draw_circle(Vector2(0.55, -0.25), 0.15, two)
			_bar(ci, Vector2(-0.15, 0.05), Vector2(-0.3, -0.42), 0.16, tone)
		&"stone":
			_poly(ci, [Vector2(-0.95, 0.6), Vector2(-0.75, -0.3), Vector2(-0.1, -0.8), Vector2(0.65, -0.5), Vector2(0.95, 0.6)], tone)
			_poly(ci, [Vector2(0.1, 0.6), Vector2(0.2, -0.15), Vector2(0.65, -0.5), Vector2(0.95, 0.6)], two)
		&"hand":
			_bar(ci, Vector2(-0.45, 0.2), Vector2(-0.52, -0.5), 0.24, tone)
			_bar(ci, Vector2(-0.16, 0.2), Vector2(-0.18, -0.78), 0.24, tone)
			_bar(ci, Vector2(0.14, 0.2), Vector2(0.17, -0.74), 0.24, tone)
			_bar(ci, Vector2(0.42, 0.25), Vector2(0.5, -0.45), 0.24, tone)
			_bar(ci, Vector2(-0.35, 0.5), Vector2(-0.88, 0.1), 0.24, tone)
			_poly(ci, [Vector2(-0.57, 0.1), Vector2(0.54, 0.1), Vector2(0.5, 0.6), Vector2(0.25, 0.95), Vector2(-0.25, 0.95), Vector2(-0.52, 0.6)], tone)
		&"brand":
			_bar(ci, Vector2(-0.6, 0.85), Vector2(0.1, -0.02), 0.2, two)
			_flame(ci, Vector2(0.28, -0.35), 0.62, tone)
		&"scare":
			var pts: Array[Vector2] = []
			for k in 18:
				var a := TAU * k / 18.0 - PI * 0.5
				pts.append(Vector2(cos(a), sin(a)) * (1.0 if k % 2 == 0 else 0.58))
			_poly(ci, pts, tone)
			_flame(ci, Vector2(0.0, 0.02), 0.4, two)
		&"build":
			_bar(ci, Vector2(-0.6, 0.8), Vector2(0.15, -0.2), 0.22, two)
			ci.draw_set_transform(at + Vector2(0.2, -0.32) * radius, 0.64, Vector2.ONE * radius)
			ci.draw_rect(Rect2(-0.62, -0.27, 1.15, 0.54), tone)
		&"torch":
			_bar(ci, Vector2(0.0, 0.9), Vector2(0.0, 0.05), 0.2, two)
			_poly(ci, [Vector2(-0.3, -0.05), Vector2(0.3, -0.05), Vector2(0.18, 0.25), Vector2(-0.18, 0.25)], two)
			_flame(ci, Vector2(0.0, -0.5), 0.5, tone)
		&"wall":
			for row in 3:
				var y := -0.7 + row * 0.5
				var shift := 0.0 if row % 2 == 0 else -0.33
				for col in 3:
					var x0 := maxf(-0.95 + shift + col * 0.66, -0.95)
					var x1 := minf(-0.95 + shift + (col + 1) * 0.66 - 0.08, 0.95)
					ci.draw_rect(Rect2(x0, y, x1 - x0, 0.42), tone if (row + col) % 2 == 0 else tone.darkened(0.2))
		&"axe":
			_bar(ci, Vector2(-0.55, 0.85), Vector2(0.3, -0.7), 0.18, two)
			_poly(ci, [Vector2(0.05, -0.6), Vector2(0.35, -0.95), Vector2(0.85, -0.45), Vector2(0.9, 0.2), Vector2(0.45, -0.1), Vector2(-0.1, -0.2)], tone)
		&"pick":
			_bar(ci, Vector2(-0.55, 0.85), Vector2(0.3, -0.6), 0.18, two)
			_poly(ci, [Vector2(-0.6, -0.72), Vector2(0.15, -0.88), Vector2(0.62, -0.5), Vector2(0.88, 0.25), Vector2(0.4, -0.3), Vector2(0.05, -0.58)], tone)
		&"hearth":
			for k in 7:
				var a := PI + PI * k / 6.0
				ci.draw_circle(Vector2(cos(a) * 0.76, sin(a) * 0.76 + 0.25), 0.23, tone if k % 2 == 0 else tone.darkened(0.2))
			ci.draw_rect(Rect2(-0.98, 0.42, 1.96, 0.36), tone)
			_flame(ci, Vector2(0.0, 0.02), 0.42, two)
		&"pause":
			ci.draw_rect(Rect2(-0.6, -0.75, 0.42, 1.5), tone)
			ci.draw_rect(Rect2(0.18, -0.75, 0.42, 1.5), tone)
		&"lock":
			ci.draw_arc(Vector2(0.0, -0.2), 0.45, PI, TAU, 16, tone, 0.2)
			ci.draw_rect(Rect2(-0.7, -0.2, 1.4, 1.05), tone)
			ci.draw_circle(Vector2(0.0, 0.25), 0.16, two)
		&"moon":
			var pts: Array[Vector2] = []
			for k in 17:
				var a := lerpf(-PI * 0.62, PI * 0.62, k / 16.0) + PI
				pts.append(Vector2(cos(a), sin(a)) * 0.95)
			for k in range(1, 16):
				var a := lerpf(PI * 0.5, -PI * 0.5, k / 16.0) + PI
				pts.append(Vector2(cos(a) * 0.5 + 0.29, sin(a) * 0.9))
			_poly(ci, pts, tone)
		&"bolt":
			_poly(ci, [Vector2(0.25, -1.0), Vector2(-0.55, 0.15), Vector2(-0.05, 0.15), Vector2(-0.25, 1.0), Vector2(0.55, -0.2), Vector2(0.05, -0.2)], tone)
		&"sun":
			ci.draw_circle(Vector2.ZERO, 0.52, tone)
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				ci.draw_line(d * 0.68, d * 1.0, tone, 0.18)
	ci.draw_set_transform(Vector2.ZERO)


static func _poly(ci: CanvasItem, pts: Array[Vector2], tone: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array(pts), tone)


static func _flame(ci: CanvasItem, at: Vector2, s: float, tone: Color) -> void:
	var pts: Array[Vector2] = []
	for p in FLAME:
		pts.append(at + p * s)
	_poly(ci, pts, tone)


## A thick stroke with round ends.
static func _bar(ci: CanvasItem, a: Vector2, b: Vector2, width: float, tone: Color) -> void:
	ci.draw_line(a, b, tone, width)
	ci.draw_circle(a, width * 0.5, tone)
	ci.draw_circle(b, width * 0.5, tone)


## Text centred on `at` (its middle).
static func words(ci: Control, text: String, at: Vector2, size: int, tone: Color) -> void:
	var font := ci.get_theme_default_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var y := at.y + (font.get_ascent(size) - font.get_descent(size)) * 0.5
	ci.draw_string(font, Vector2(at.x - w * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tone)


## A ridge line filled down to `bottom`, the poster's layered hills.
static func ridge(ci: CanvasItem, box: Rect2, top: float, amp: float, waves: float, phase: float, tone: Color) -> void:
	var pts := PackedVector2Array()
	for k in 33:
		var u := k / 32.0
		var h := absf(sin(u * waves + phase)) * amp + sin(u * waves * 2.7 + phase * 1.9) * amp * 0.25
		pts.append(Vector2(box.position.x + box.size.x * u, clampf(top - h, box.position.y, box.end.y - 1.0)))
	pts.append(box.end)
	pts.append(Vector2(box.position.x, box.end.y))
	ci.draw_colored_polygon(pts, tone)
