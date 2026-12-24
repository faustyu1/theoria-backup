class_name EnemyBase
extends Node2D

signal died(enemy: EnemyBase)

var enemy_type: String = "base"
var hp: float = 50.0
var max_hp: float = 50.0
var radius: float = 18.0
var speed: float = 140.0
var color: Color = GameConstants.COL_ORANGE
var sync_reward: float = 10.0
var alive: bool = true

var velocity: Vector2 = Vector2.ZERO
var knockback_vel: Vector2 = Vector2.ZERO
var hit_flash: float = 0.0
var _time: float = 0.0


func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_force: float = 110.0) -> bool:
	if not alive:
		return false
	hp -= amount
	hit_flash = 1.0
	if knock_dir.length_squared() > 0.01:
		knockback_vel += knock_dir.normalized() * knock_force
	if hp <= 0.0:
		hp = 0.0
		alive = false
		died.emit(self)
		return true
	return false


func step_enemy(_delta: float, _units: Array[BackupUnit], _arena_half: Vector2) -> void:
	pass


func _draw_hp_bar() -> void:
	if hp >= max_hp * 0.99:
		return
	var bw := radius * 2.2
	var by := radius + 8.0
	var frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	draw_rect(Rect2(-bw * 0.5, by, bw, 4.0), Color(0.05, 0.05, 0.09, 0.85))
	draw_rect(Rect2(-bw * 0.5, by, bw * frac, 4.0), color)
