class_name MoveStick
extends Control
## The left thumb's virtual stick: it appears where the thumb lands inside its area and follows the drag. `vector`
## is x right, y down, length up to 1. Drawn in the flat poster colours.

const RADIUS := 130.0
const KNOB := 58.0

var vector := Vector2.ZERO
var _finger := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func rest_position() -> Vector2:
	return Vector2(minf(size.x * 0.42, 340.0), size.y - minf(size.y * 0.42, 300.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1:
			_finger = t.index
			_origin = t.position
			_knob = t.position
			vector = Vector2.ZERO
			queue_redraw()
		elif not t.pressed and t.index == _finger:
			_release()
		accept_event()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _finger:
			var off := (d.position - _origin).limit_length(RADIUS)
			_knob = _origin + off
			vector = off / RADIUS
			queue_redraw()
			accept_event()


func _release() -> void:
	_finger = -1
	vector = Vector2.ZERO
	queue_redraw()


func is_held() -> bool:
	return _finger != -1


func _notification(what: int) -> void:
	# A finger lifted while the game was paused never reaches us: start clean.
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_UNPAUSED:
		_release()


func _draw() -> void:
	var o := _origin if _finger != -1 else rest_position()
	var k := _knob if _finger != -1 else o
	var a := 1.0 if _finger != -1 else 0.55
	draw_circle(o, RADIUS, Color(0.169, 0.118, 0.247, 0.45 * a))
	draw_arc(o, RADIUS, 0.0, TAU, 48, Color(0.976, 0.851, 0.627, 0.5 * a), 6.0)
	draw_circle(k, KNOB, Color(0.969, 0.647, 0.192, 0.85 * a))
	draw_circle(k, KNOB * 0.45, Color(0.949, 0.361, 0.165, 0.9 * a))
