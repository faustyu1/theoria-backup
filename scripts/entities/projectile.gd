class_name DataProjectile
extends Node2D

var velocity: Vector2 = Vector2.ZERO
var damage: float = 15.0
var radius: float = 5.0
var color: Color = GameConstants.COL_CYAN
var pierce: int = 0
var from_player: bool = true
var lifetime: float = 1.35
var alive: bool = true
var _hit_ids: Dictionary = {}


func configure(origin: Vector2, dir: Vector2, spd: float, dmg: float, col: Color, p_pierce: int = 0, player_owned: bool = true) -> void:
	position = origin
	velocity = dir.normalized() * spd
	damage = dmg
	color = col
	pierce = p_pierce
	from_player = player_owned
	radius = 7.5 if p_pierce >= 2 else 4.8
	rotation = velocity.angle()
	alive = true
	lifetime = 1.35
	_hit_ids.clear()


func has_hit(obj: Object) -> bool:
	return _hit_ids.has(obj.get_instance_id())


func mark_hit(obj: Object) -> void:
	_hit_ids[obj.get_instance_id()] = true
	if pierce > 0:
		pierce -= 1
	else:
		alive = false


func step(delta: float, arena_half: Vector2) -> void:
	if not alive:
		return
	position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0 or absf(position.x) > arena_half.x + 80.0 or absf(position.y) > arena_half.y + 80.0:
		alive = false
		return
	queue_redraw()


func _draw() -> void:
	if not alive:
		return
	# Glowing data packet streak
	draw_line(Vector2(-14.0, 0.0), Vector2(6.0, 0.0), Color(color.r, color.g, color.b, 0.45), radius * 1.1)
	draw_rect(Rect2(-radius, -radius * 0.65, radius * 2.1, radius * 1.3), color)
	draw_rect(Rect2(-radius * 0.45, -radius * 0.3, radius * 1.1, radius * 0.6), GameConstants.COL_WHITE)
