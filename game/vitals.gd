class_name Vitals
extends Control
## The upper left of the HUD: the fire as a burning gauge (its flame shrinks and its ring empties with the fuel), the
## keeper's health as a heart and a slanted bar that drains with a trailing ghost, and the brand's time while one burns.

var fuel := 100.0
var fuel_ratio := 1.0
var health_ratio := 1.0
var brand_ratio := 0.0
var hearth := false
var fire_lit := true

var _ghost := 1.0
var _flare := 0.0
var _hit := 0.0
var _t := 0.0


func flare() -> void:
	_flare = 1.0


func hit() -> void:
	_hit = 1.0


func _process(delta: float) -> void:
	_t += delta
	_ghost = maxf(health_ratio, move_toward(_ghost, health_ratio, delta * 0.35))
	_flare = move_toward(_flare, 0.0, delta * 1.8)
	_hit = move_toward(_hit, 0.0, delta * 2.5)
	queue_redraw()


## A bar leaning like a poster's banner.
func _slant(at: Vector2, w: float, h: float, tone: Color) -> void:
	if w < 1.0:
		return
	var lean := h * 0.45
	draw_colored_polygon(PackedVector2Array([at + Vector2(lean, 0), at + Vector2(w + lean, 0), at + Vector2(w, h), at + Vector2(0, h)]), tone)


func _draw() -> void:
	var low := fuel_ratio < 0.25 and fire_lit
	var beat := low and fmod(_t * 3.0, 1.0) < 0.5
	_slant(Vector2(90, 16), 480, 148, Color(Glyphs.PLUM, 0.82))
	# The fire's gauge.
	var c := Vector2(92, 92)
	var r := 88.0 + _flare * 10.0
	draw_circle(c, r, Glyphs.NIGHT)
	draw_arc(c, r - 11.0, 0.0, TAU, 64, Glyphs.MAGENTA.darkened(0.45), 14.0)
	if fuel_ratio > 0.004:
		var tone := Glyphs.CREAM if beat else Glyphs.ORANGE.lerp(Glyphs.AMBER, _flare)
		draw_arc(c, r - 11.0, -PI * 0.5, -PI * 0.5 + TAU * fuel_ratio, 64, tone, 14.0)
	if fire_lit:
		var s := (0.5 + 0.5 * sqrt(fuel_ratio)) * 50.0 * (1.0 + _flare * 0.25)
		var lick := 1.0 + 0.05 * signf(sin(_t * 9.0))
		var foot := c.y + 44.0
		Glyphs.paint(self, &"flame", Vector2(c.x, foot - s * lick), s * lick, Glyphs.ORANGE)
		Glyphs.paint(self, &"flame", Vector2(c.x + 1.5 * sin(_t * 7.0), foot - s * 0.58), s * 0.56, Glyphs.AMBER)
		Glyphs.paint(self, &"flame", Vector2(c.x, foot - s * 0.3), s * 0.28, Glyphs.CREAM)
	var font := get_theme_default_font()
	draw_string(font, Vector2(204, 80), "%d" % ceili(fuel), HORIZONTAL_ALIGNMENT_LEFT, -1, 60, Glyphs.CREAM if beat else Glyphs.AMBER)
	draw_string(font, Vector2(350, 78), "HEARTH" if hearth else "FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Glyphs.CREAM)
	# The keeper's health.
	var shake := Vector2(sin(_t * 60.0) * 6.0 * _hit, 0)
	Glyphs.paint(self, &"heart", Vector2(222, 127) + shake, 21.0 + _hit * 5.0, Glyphs.ORANGE if health_ratio < 0.35 else Glyphs.CREAM)
	_slant(Vector2(254, 112) + shake, 270, 30, Glyphs.NIGHT)
	_slant(Vector2(254, 112) + shake, 270 * _ghost, 30, Glyphs.MAGENTA)
	_slant(Vector2(254, 112) + shake, 270 * health_ratio, 30, Glyphs.ORANGE if health_ratio < 0.35 else Glyphs.CREAM)
	# The brand in hand.
	if brand_ratio > 0.0:
		_slant(Vector2(150, 172), 270, 48, Color(Glyphs.PLUM, 0.82))
		Glyphs.paint(self, &"brand", Vector2(222, 196), 20.0, Glyphs.AMBER, Glyphs.CREAM)
		_slant(Vector2(254, 186), 150, 20, Glyphs.NIGHT)
		_slant(Vector2(254, 186), 150 * brand_ratio, 20, Glyphs.AMBER)
