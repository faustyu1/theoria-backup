class_name CameraRig
extends Camera2D

var target_pos: Vector2 = Vector2.ZERO
var target_zoom: float = 1.0
var trauma: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	make_current()
	position_smoothing_enabled = false


func add_trauma(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)


func snap_to(pos: Vector2) -> void:
	target_pos = pos
	position = pos


func step(delta: float, arena_half: Vector2) -> void:
	var clamped_target := Vector2(
		clampf(target_pos.x, -arena_half.x * 0.72, arena_half.x * 0.72),
		clampf(target_pos.y, -arena_half.y * 0.72, arena_half.y * 0.72)
	)
	position = position.lerp(clamped_target, clampf(delta * 9.5, 0.0, 1.0))

	var cur_z := zoom.x
	var next_z := lerpf(cur_z, target_zoom, clampf(delta * 3.5, 0.0, 1.0))
	zoom = Vector2(next_z, next_z)

	if trauma > 0.0:
		var shake := trauma * trauma * 22.0
		offset = Vector2(
			_rng.randf_range(-shake, shake),
			_rng.randf_range(-shake, shake)
		)
		trauma = maxf(0.0, trauma - delta * 2.1)
	else:
		offset = Vector2.ZERO
