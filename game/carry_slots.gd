class_name CarrySlots
extends Control
## Three slots showing what the keeper carries: a log or a stone silhouette in each filled slot.

var items: Array[String] = []:
	set(v):
		items = v.duplicate()
		queue_redraw()
var slots := 3


func _draw() -> void:
	var w := size.x / slots
	for k in slots:
		var r := Rect2(Vector2(k * w + 6.0, 6.0), Vector2(w - 12.0, size.y - 12.0))
		var full := k < items.size()
		draw_rect(r, Color(Glyphs.PLUM, 0.9 if full else 0.6))
		draw_rect(Rect2(r.position.x, r.end.y - 7.0, r.size.x, 7.0), Glyphs.ORANGE if full else Color(Glyphs.CREAM, 0.25))
		var wood := full and items[k] == "wood"
		var glyph: StringName = &"log" if wood or not full else &"stone"
		var tone := Glyphs.AMBER if wood else Color(0.75, 0.73, 0.88)
		if not full:
			tone = Color(0.27, 0.2, 0.34)
		Glyphs.paint(self, glyph, r.get_center() - Vector2(0, 4), r.size.y * 0.34, tone, Glyphs.CREAM if wood else (tone.darkened(0.3) if full else tone))
