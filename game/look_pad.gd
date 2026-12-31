class_name LookPad
extends Control
## The right half of the screen behind the buttons: dragging a finger here turns the camera.

signal dragged(delta: Vector2)

var _finger := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1:
			_finger = t.index
		elif not t.pressed and t.index == _finger:
			_finger = -1
		accept_event()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _finger:
			dragged.emit(d.relative)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_finger = -1
