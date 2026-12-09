extends Node
class_name Sway
# تمايل ريحي خفيف لعقدة (أقمشة، فوانيس معلقة، لافتات)
var target: Node3D
var amp := 0.05
var speed := 1.2
var phase := 0.0
var axis := Vector3(0, 0, 1)
var base := Vector3.ZERO
var t := 0.0

func _ready() -> void:
	if target != null:
		base = target.rotation
	phase = randf() * TAU

func _process(dt: float) -> void:
	if target == null:
		return
	t += dt
	var gust := 0.6 + 0.4 * sin(t * 0.37 + phase * 0.5)
	var a := sin(t * speed + phase) * amp * gust
	target.rotation = base + axis * a
