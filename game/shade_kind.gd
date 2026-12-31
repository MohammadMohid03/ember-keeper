class_name ShadeKind
extends Resource
## One kind of shadow creature (tuning/shades/<kind>.tres): how it moves, how hard it hits, how it looks.

@export_enum("walker", "snuffer", "brute") var kind := "walker"
## Multiplies the night's creature speed.
@export var speed_scale := 1.0
## Multiplies the night's creature damage.
@export var damage_scale := 1.0
## The figure's size.
@export var body_scale := Vector3.ONE
## Body and rim colours of its flat silhouette, and its eyes.
@export var body_color := Color(0.07, 0.04, 0.11)
@export var rim_color := Color(0.36, 0.2, 0.46)
@export var eye_color := Color(0.98, 0.9, 0.7)
