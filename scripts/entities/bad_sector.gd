class_name BadSector
extends Node2D

signal cleansed(sector: BadSector)

var half_size: Vector2 = Vector2(62.0, 56.0)
var hp: float = 48.0
var max_hp: float = 48.0
var dps: float = 11.0
var corrupt_rate: float = 0.55 # ~1.8s exposure forces +1 generation bitrot
var lifetime: float = 28.0
var alive: bool = true
var _time: float = 0.0
var _hit_flash: float = 0.0


func configure(pos: Vector2, difficulty: float) -> void:
	position = pos
	var s := 56.0 + minf(difficulty * 4.0, 22.0)
	half_size = Vector2(s, s * 0.88)
	max_hp = 44.0 + difficulty * 8.0
	hp = max_hp
	dps = 10.0 + difficulty * 1.8
	lifetime = 28.0
	alive = true
	z_index = 2


func take_cleanse_damage(amount: float) -> bool:
	if not alive:
		return false
	hp -= amount
	_hit_flash = 1.0
	if hp <= 0.0:
		alive = false
		cleansed.emit(self)
		queue_free()
		return true
	return false


func step_sector(delta: float, units: Array[BackupUnit], upgrades: UpgradeSystem) -> void:
	if not alive:
		return
	_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta * 6.0)
	lifetime -= delta
	if lifetime <= 0.0:
		alive = false
		queue_free()
		return

	var rect := Rect2(position - half_size, half_size * 2.0)
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		if rect.has_point(u.position):
			var dmg_mult := 0.35 if u.is_zip else 1.0
			u.take_damage(dps * dmg_mult * delta)
			if u.alive and not u.is_zip:
				u.corruption_meter += corrupt_rate * delta
				if u.corruption_meter >= 1.0:
					u.corruption_meter = 0.0
					u.corrupt_generation(upgrades)

	queue_redraw()


func _draw() -> void:
	if not alive:
		return
	var fade := clampf(lifetime / 3.0, 0.0, 1.0)
	var rect := Rect2(-half_size, half_size * 2.0)
	var base_col := Color(0.95, 0.05, 0.35, 0.22 * fade)
	if _hit_flash > 0.1:
		base_col = base_col.lerp(Color(0.0, 0.96, 1.0, 0.55), _hit_flash)
	draw_rect(rect, base_col)
	draw_rect(rect, Color(1.0, 0.08, 0.48, 0.85 * fade), false, 2.0)

	# Animated glitch static bars inside the bad sector
	for i in 6:
		var seed_v := sin(_time * 17.0 + float(i) * 4.31)
		var by := lerpf(-half_size.y + 6.0, half_size.y - 10.0, fmod(absf(seed_v * 13.7), 1.0))
		var bx := lerpf(-half_size.x + 4.0, 0.0, fmod(absf(cos(_time * 11.0 + float(i) * 2.1)), 1.0))
		var bw := half_size.x * (0.45 + 0.45 * absf(seed_v))
		var bcol := GameConstants.COL_MAGENTA if i % 2 == 0 else GameConstants.COL_CRIMSON
		draw_rect(Rect2(bx, by, minf(bw, half_size.x - bx - 4.0), 4.0), Color(bcol.r, bcol.g, bcol.b, 0.55 * fade))

	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(-38.0, 4.0), "BAD_SECTOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.65, 0.78, 0.85 * fade))
