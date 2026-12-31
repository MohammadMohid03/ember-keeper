class_name StormView
extends Control
## What the storm shows on the HUD: under the gauges, a dial with the wind blowing across the fire and the walls that
## shelter it; and as lightning strikes, the eyes of every creature, held at the screen's edge when one is out of view.

var storm: Storm
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if storm == null or storm.night == null:
		return
	if storm.is_near():
		_draw_dial()
	if storm.reveal > 0.0 and not storm.night.ended:
		_draw_eyes()


func _draw_dial() -> void:
	var c := Vector2(92, 292)
	var rising := storm.phase == Storm.Phase.RISING
	var safe_now := storm.shelter_walls >= Storm.PADS
	draw_rect(Rect2(92, 246, 356, 92), Color(Glyphs.PLUM, 0.82))
	draw_circle(c, 58.0, Glyphs.NIGHT)
	draw_arc(c, 53.0, 0.0, TAU, 48, Glyphs.AMBER if safe_now else Glyphs.MAGENTA, 6.0)
	Glyphs.paint(self, &"flame", c, 17.0, Glyphs.ORANGE)
	# The wind as the camera sees it: up on the dial is away from the player.
	var to := storm.wind.rotated(storm.night.camera_rig.yaw)
	for k in 3:
		var side := to.orthogonal() * (k - 1) * 19.0
		var slide := fmod(_t * 1.6 + k * 0.33, 1.0) * 10.0
		var a := c - to * (46.0 - slide) + side
		var b := c - to * (24.0 - slide) + side
		var tone := Color(0.75, 0.73, 0.88)
		draw_line(a, b, tone, 6.0)
		draw_line(b, b - to.rotated(0.6) * 11.0, tone, 6.0)
		draw_line(b, b - to.rotated(-0.6) * 11.0, tone, 6.0)
	var font := get_theme_default_font()
	var word := "SHELTERED" if safe_now else ("WIND RISING" if rising else "STORM")
	var beat := not safe_now and fmod(_t * 2.0, 1.0) < 0.5
	draw_string(font, Vector2(164, 284), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Glyphs.AMBER if safe_now or beat else Glyphs.CREAM)
	for k in Storm.PADS:
		Glyphs.paint(self, &"wall", Vector2(184 + k * 52, 313), 18.0, Glyphs.AMBER if k < storm.shelter_walls else Color(0.36, 0.27, 0.4))


func _draw_eyes() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var edge := Rect2(Vector2(70, 170), size - Vector2(140, 260))
	for node in get_tree().get_nodes_in_group("shades"):
		var s := node as Shade
		var at := s.global_position + Vector3.UP * 1.5
		var p := get_global_transform().affine_inverse() * cam.unproject_position(at)
		var behind := cam.is_position_behind(at)
		var out := behind or not Rect2(Vector2.ZERO, size).has_point(p)
		if out:
			var d := p - size * 0.5
			if behind:
				d = -d
			if d.length() < 1.0:
				d = Vector2.DOWN
			var reach := minf(edge.size.x * 0.5 / maxf(absf(d.x), 0.001), edge.size.y * 0.5 / maxf(absf(d.y), 0.001))
			p = edge.get_center() + d * reach
			# Clear of the dial on the left, and of the buttons on the right.
			if p.x < size.x * 0.5:
				p.y = maxf(p.y, 400.0) if p.x < 480.0 else p.y
			elif p.y > size.y - 520.0:
				p = Vector2(minf(p.x, size.x - 540.0), p.y)
		var a := minf(storm.reveal * 1.6, 1.0)
		var r := 9.0 if out else 6.0
		if out:
			draw_circle(p, 34.0, Color(Glyphs.NIGHT, 0.8 * a))
			draw_arc(p, 34.0, 0.0, TAU, 32, Color(Glyphs.ORANGE, a), 5.0)
		else:
			draw_arc(p, 30.0, 0.0, TAU, 32, Color(Glyphs.CREAM, a), 4.0)
		draw_circle(p - Vector2(r * 1.4, 0), r, Color(Glyphs.CREAM, a))
		draw_circle(p + Vector2(r * 1.4, 0), r, Color(Glyphs.CREAM, a))
