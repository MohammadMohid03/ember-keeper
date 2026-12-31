class_name NightClock
extends Control
## The way to dawn, at the top of the HUD: the time left, and a track from the moon to the sun that fills as the night
## passes. The last half minute glows.

var time_left := 240.0:
	set(v):
		if ceili(v) != ceili(time_left):
			queue_redraw()
		time_left = v
var night_seconds := 240.0


func _draw() -> void:
	var w := size.x
	var near := time_left <= 30.0
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - 50, 124), Vector2(50, 124)]), Color(Glyphs.PLUM, 0.5))
	var t := ceili(time_left)
	Glyphs.words(self, "DAWN %d:%02d" % [t / 60, t % 60], Vector2(w * 0.5, 42), 54, Glyphs.CREAM if near else Glyphs.AMBER)
	var a := Vector2(120, 94)
	var b := Vector2(w - 120, 94)
	var u := clampf(1.0 - time_left / maxf(night_seconds, 1.0), 0.0, 1.0)
	draw_line(a, b, Glyphs.NIGHT, 12.0)
	draw_line(a, a.lerp(b, u), Glyphs.ORANGE, 12.0)
	Glyphs.paint(self, &"moon", a - Vector2(34, 0), 19.0, Glyphs.CREAM)
	Glyphs.paint(self, &"sun", b + Vector2(36, 0), 24.0 if near else 21.0, Glyphs.AMBER if near else Glyphs.MAGENTA.lightened(0.15))
	draw_circle(a.lerp(b, u), 13.0, Glyphs.CREAM)
