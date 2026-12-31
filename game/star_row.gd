class_name StarRow
extends Control
## A row of flat five-pointed stars: filled amber for each star earned, a dark outline for the rest. Each earned star
## pops in, one after another.

@export var count := 3
@export var earned := 0:
	set(v):
		earned = v
		queue_redraw()

var _pop: Array[float] = [1.0, 1.0, 1.0]


func pop_in() -> void:
	for k in count:
		_pop[k] = 0.0
		var tw := create_tween()
		tw.tween_interval(0.25 * k)
		# An earned star chimes as it lands, each a little higher.
		if k < earned:
			tw.tween_callback(func() -> void: Sfx.ui_pitched(Sfx.STAR, 1.0 + 0.12 * k))
		tw.tween_method(func(v: float) -> void:
			_pop[k] = v
			queue_redraw(), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _star(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


func _draw() -> void:
	var w := size.x / count
	var r := minf(w, size.y) * 0.42
	for k in count:
		var c := Vector2(w * (k + 0.5), size.y * 0.5)
		var s := _star(c, r * maxf(_pop[k], 0.01))
		if k < earned:
			draw_colored_polygon(_star(c, r * maxf(_pop[k], 0.01) * 1.28), Color(0.169, 0.118, 0.247))
			draw_colored_polygon(s, Color(0.969, 0.647, 0.192))
		else:
			var closed := s.duplicate()
			closed.append(s[0])
			draw_polyline(closed, Color(0.976, 0.851, 0.627, 0.45), 4.0)
