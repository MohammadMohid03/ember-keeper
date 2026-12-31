class_name Embers
extends Control
## Flat square embers drifting up across a menu.

@export var count := 34

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for k in count:
		var seed_x := fposmod(k * 0.6180339, 1.0)
		var life := fposmod(_t * (0.05 + 0.05 * fposmod(k * 0.37, 1.0)) + k * 0.271, 1.0)
		var x := size.x * seed_x + sin(_t * 0.6 + k * 1.7) * 40.0 + life * 90.0
		var s := (4.0 + 7.0 * fposmod(k * 0.73, 1.0)) * (1.0 - life * 0.6)
		var tone := Glyphs.AMBER if k % 3 != 0 else Glyphs.ORANGE
		draw_rect(Rect2(x, size.y * (1.05 - life * 1.1), s, s), Color(tone, minf(life * 6.0, 1.0) * (1.0 - life)))
