class_name PosterPanel
extends PanelContainer
## A menu panel painted like a park poster: flat night, layered ridges along its foot, and a moon, a rising sun or
## nothing in its sky.

enum Mood { NIGHT, DAWN, DARK }

@export var mood := Mood.NIGHT:
	set(v):
		mood = v
		queue_redraw()
## How much of the panel's height the ridges take.
@export var ridges := 0.32


func _init() -> void:
	clip_contents = true


func _draw() -> void:
	var box := Rect2(0, 10, size.x, size.y - 10)
	var foot := size.y
	var h := size.y * ridges
	if mood == Mood.DAWN:
		draw_rect(box, Color(0.36, 0.15, 0.32))
		draw_rect(Rect2(0, size.y * 0.4, size.x, size.y * 0.6), Color(0.55, 0.2, 0.32))
		draw_circle(Vector2(size.x * 0.5, foot - h * 0.95), minf(h * 1.1, size.x * 0.3), Color(0.66, 0.26, 0.29))
		draw_circle(Vector2(size.x * 0.5, foot - h * 0.95), minf(h * 0.8, size.x * 0.22), Color(0.76, 0.33, 0.26))
	elif mood == Mood.NIGHT and ridges > 0.0:
		draw_circle(Vector2(size.x - 70, 64), 28.0, Color(Glyphs.MAGENTA, 0.75))
		draw_circle(Vector2(size.x - 58, 56), 24.0, Glyphs.PLUM)
	if ridges <= 0.0:
		return
	var tones: Array[Color] = [Color(0.25, 0.14, 0.32), Color(0.16, 0.13, 0.27), Color(0.1, 0.075, 0.17)]
	if mood == Mood.DARK:
		tones = [Color(0.12, 0.08, 0.18), Color(0.095, 0.063, 0.145), Color(0.07, 0.045, 0.11)]
	Glyphs.ridge(self, box, foot - h * 0.6, h * 0.4, 7.0, 0.4, tones[0])
	Glyphs.ridge(self, box, foot - h * 0.38, h * 0.34, 9.0, 2.0, tones[1])
	Glyphs.ridge(self, box, foot - h * 0.14, h * 0.28, 6.0, 4.1, tones[2])
