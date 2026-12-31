class_name ActionButton
extends Button
## A play button for the thumb: it reads the touches themselves, for any finger (a plain Button's `pressed` only ever
## sees the first finger, which is usually on the stick). It acts on touch-down, bounces, and plays its sound; when
## it cannot act it stays on screen dimmed and gives a dull tap instead. Drawn as a round token (or a tile, on the
## BUILD card) with its icon above its caption; it pops when it becomes usable and throws a ring when pressed.

signal activated

@export var glyph: StringName = &"hand":
	set(v):
		if v != glyph:
			glyph = v
			queue_redraw()
@export var round_token := true
## A hot button fills with fire colour while it can act.
@export var hot := false

## Whether a tap does something right now.
var usable := true:
	set(v):
		if v == usable:
			return
		usable = v
		queue_redraw()
		if v and is_inside_tree():
			_bounce(1.12)

var _fingers := {}
var _tween: Tween
var _ring := 0.0


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	clip_text = true
	# The caption and the shape are drawn below; the button's own drawing stays empty.
	for s: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	pivot_offset = size * 0.5


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_fingers[t.index] = true
			_press()
		else:
			_fingers.erase(t.index)
		accept_event()


func _bounce(from: float) -> void:
	if _tween != null:
		_tween.kill()
	scale = Vector2.ONE * from
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _press() -> void:
	_bounce(0.86)
	Sfx.ui(Sfx.TAP if usable else Sfx.DULL)
	if usable:
		_ring = 1.0
		activated.emit()


func _process(delta: float) -> void:
	if _ring > 0.0:
		_ring = maxf(_ring - delta * 3.2, 0.0)
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	var lit := usable and hot
	var back := Glyphs.ORANGE if lit else Color(Glyphs.PLUM, 0.9 if usable else 0.62)
	var ink := Glyphs.CREAM if usable else Color(0.52, 0.42, 0.45)
	var second := Glyphs.PLUM if lit else (Glyphs.AMBER if usable else Color(0.36, 0.27, 0.36))
	var caption := get_theme_font_size(&"font_size")
	if round_token:
		if usable:
			draw_circle(c + Vector2(0, 7), r - 2.0, Color(Glyphs.NIGHT, 0.75))
		draw_circle(c, r - 4.0, back)
		if usable:
			draw_arc(c, r - 9.0, 0.0, TAU, 56, Glyphs.AMBER if lit else Glyphs.MAGENTA, 7.0)
		var lines := text.split(" ")
		Glyphs.paint(self, glyph, c - Vector2(0, r * (0.3 if lines.size() == 1 else 0.38)), r * (0.4 if lines.size() == 1 else 0.33), ink, second)
		for k in lines.size():
			Glyphs.words(self, lines[k], c + Vector2(0, r * (0.42 if lines.size() == 1 else 0.24) + k * caption * 1.05), caption, ink)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Glyphs.MAGENTA if usable else Color(Glyphs.NIGHT, 0.7))
		draw_rect(Rect2(0, size.y - 8.0, size.x, 8.0), Glyphs.ORANGE if usable else Color(Glyphs.CREAM, 0.12))
		Glyphs.paint(self, glyph, Vector2(c.x, size.y * 0.38), size.y * 0.25, ink, second)
		Glyphs.words(self, text, Vector2(c.x, size.y * 0.78), caption, ink)
	if _ring > 0.0:
		draw_arc(c, r * (1.0 + (1.0 - _ring) * 0.35), 0.0, TAU, 56, Color(Glyphs.AMBER, _ring), 10.0 * _ring + 1.0)
