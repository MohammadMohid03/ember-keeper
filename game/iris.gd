class_name Iris
extends ColorRect
## A scene opens like a fire catching: a hard-edged circle of light grows from the middle until it fills the screen.

@export var seconds := 0.8


func _ready() -> void:
	# It finishes opening even when the game is paused at once.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show()
	_fit()
	resized.connect(_fit)
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: (material as ShaderMaterial).set_shader_parameter("reach", v), 0.0, 1.25, seconds) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(hide)


func _fit() -> void:
	(material as ShaderMaterial).set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
