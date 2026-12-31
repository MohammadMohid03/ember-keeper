class_name NightCard
extends Button
## One night on the title's night select, as a small poster: its sky and moon, its hills, and the eyes waiting in them,
## more of them each night. A locked night is dark behind its lock.

@export var number := 1
var open := true:
	set(v):
		open = v
		queue_redraw()


func _ready() -> void:
	clip_text = true
	for s: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	button_down.connect(func() -> void: scale = Vector2.ONE * 0.95)
	button_up.connect(func() -> void:
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var skies: Array[Color] = [Color(0.55, 0.23, 0.38), Color(0.36, 0.17, 0.4), Color(0.17, 0.12, 0.3)]
	var sky := skies[clampi(number - 1, 0, 2)]
	draw_rect(box, sky.darkened(0.25))
	draw_rect(Rect2(0, size.y * 0.3, size.x, size.y * 0.7), sky)
	# The moon wanes night by night.
	var m := Vector2(size.x * 0.74, size.y * 0.27)
	draw_circle(m, 44.0, Glyphs.CREAM)
	if number > 1:
		draw_circle(m + Vector2(46.0 - 16.0 * (number - 1), -6.0), 42.0, sky.darkened(0.25))
	# A bolt for each storm the night brings.
	for k in number - 1:
		Glyphs.paint(self, &"bolt", Vector2(48.0 + k * 46.0, 58.0), 30.0, Glyphs.AMBER)
	Glyphs.ridge(self, box, size.y * 0.62, size.y * 0.16, 6.0, number * 1.3, sky.darkened(0.42))
	Glyphs.ridge(self, box, size.y * 0.78, size.y * 0.15, 8.0, number * 2.1, Glyphs.NIGHT)
	var spots: Array[Vector2] = [Vector2(0.24, 0.72), Vector2(0.62, 0.74), Vector2(0.42, 0.7), Vector2(0.8, 0.73), Vector2(0.1, 0.74), Vector2(0.92, 0.72)]
	for k in number * 2:
		var p := spots[k] * size
		draw_circle(p, 4.5, Glyphs.CREAM)
		draw_circle(p + Vector2(17, 0), 4.5, Glyphs.CREAM)
	draw_rect(Rect2(0, size.y - 78.0, size.x, 78.0), Glyphs.ORANGE if open else Glyphs.NIGHT)
	Glyphs.words(self, text, Vector2(size.x * 0.5, size.y - 40.0), 44, Glyphs.PLUM if open else Color(Glyphs.CREAM, 0.5))
	if not open:
		draw_rect(Rect2(0, 0, size.x, size.y - 78.0), Color(Glyphs.NIGHT, 0.72))
		Glyphs.paint(self, &"lock", Vector2(size.x * 0.5, size.y * 0.38), 52.0, Glyphs.CREAM, Glyphs.PLUM)
