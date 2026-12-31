class_name CostTag
extends Control
## What a build or a craft costs, as counts beside a log and a stone; or a word once it is owned.

var wood := 0
var stone := 0
var note := ""


func show_cost(w: int, s: int, word := "") -> void:
	if w == wood and s == stone and word == note:
		return
	wood = w
	stone = s
	note = word
	queue_redraw()


func _draw() -> void:
	var mid := size * 0.5
	if note != "":
		Glyphs.words(self, note, mid, 26, Glyphs.AMBER)
		return
	var parts: Array = []
	if wood > 0:
		parts.append([wood, &"log", Glyphs.AMBER, Glyphs.CREAM])
	if stone > 0:
		parts.append([stone, &"stone", Color(0.75, 0.73, 0.88), Color(0.5, 0.47, 0.63)])
	var x := mid.x - (parts.size() - 1) * 38.0
	for p: Array in parts:
		Glyphs.words(self, str(p[0]), Vector2(x - 17.0, mid.y), 32, Glyphs.CREAM)
		Glyphs.paint(self, p[1], Vector2(x + 17.0, mid.y), 17.0, p[2], p[3])
		x += 76.0
