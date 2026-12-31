class_name Lighthouse
extends Node3D
## The lighthouse on the islet across the water. Its lamp burns all night and sweeps a flat beam; every so often its
## keeper flashes a signal to the island, three bright flashes with a distant bell: he has seen her fire.

signal signalled

## Seconds between signals, and the first one after the night starts.
@export var signal_every := 24.0
@export var first_signal := 6.0

var flashes_left := 0
var _next := 6.0
var _flash_t := 0.0

@onready var _beam: Node3D = $Tower/Lamp/Beam
@onready var _flash: Node3D = $Tower/Lamp/Flash
@onready var _bell: AudioStreamPlayer = $Bell


func _ready() -> void:
	_next = first_signal
	_flash.visible = false


func _process(delta: float) -> void:
	_beam.rotate_y(delta * 0.6)
	_next -= delta
	if _next <= 0.0:
		_next = signal_every
		flashes_left = 3
		_flash_t = 0.0
		if _bell.stream != null:
			_bell.play()
		signalled.emit()
	if flashes_left > 0:
		_flash_t += delta
		# Each flash: 0.35 s on, 0.35 s off.
		var on := fmod(_flash_t, 0.7) < 0.35
		_flash.visible = on
		if _flash_t >= 0.7:
			_flash_t -= 0.7
			flashes_left -= 1
			if flashes_left == 0:
				_flash.visible = false
