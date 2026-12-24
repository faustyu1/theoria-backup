class_name EnemyGC
extends EnemyBase

# Garbage Collector: fast hunter that prioritizes high-generation / weak backups
var bite_dps: float = 26.0
var _target: BackupUnit = null
var _facing: float = 0.0


func configure(difficulty: float) -> void:
	enemy_type = "gc"
	max_hp = 46.0 * (1.0 + difficulty * 0.24)
	hp = max_hp
	radius = 17.5
	speed = 152.0 + minf(difficulty * 14.0, 95.0)
	bite_dps = 26.0 * (1.0 + difficulty * 0.15)
	color = GameConstants.COL_ORANGE
	sync_reward = 9.0
	alive = true
	z_index = 10


func step_enemy(delta: float, units: Array[BackupUnit], arena_half: Vector2) -> void:
	if not alive:
		return
	_time += delta
	hit_flash = maxf(0.0, hit_flash - delta * 6.0)
	knockback_vel = knockback_vel.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))

	_target = _pick_target(units)
	if _target != null:
		var to_t := _target.position - position
		var dist := to_t.length()
		if dist > 1.0:
			var dir := to_t / dist
			_facing = dir.angle()
			velocity = velocity.lerp(dir * speed, clampf(delta * 7.0, 0.0, 1.0))
	else:
		velocity = velocity.lerp(Vector2.ZERO, clampf(delta * 4.0, 0.0, 1.0))

	position += (velocity + knockback_vel) * delta
	position.x = clampf(position.x, -arena_half.x + radius, arena_half.x - radius)
	position.y = clampf(position.y, -arena_half.y + radius, arena_half.y - radius)

	# Vacuum contact damage to overlapping backups + take contact damage from Gen 4/5 corrupted units
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		var d := position.distance_to(u.position)
		if d < radius + u.radius + 6.0:
			u.take_damage(bite_dps * delta)
			if u.contact_dps > 0.0:
				take_damage(u.contact_dps * delta)
				if not alive:
					return

	queue_redraw()


func _pick_target(units: Array[BackupUnit]) -> BackupUnit:
	var best: BackupUnit = null
	var best_score := -INF
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		# GC loves sweeping high-generation copies and nearby units
		var dist := position.distance_to(u.position)
		var gen_lure := float(u.generation) * 65.0 if not u.is_zip else -40.0
		var score := gen_lure - dist * 0.45
		if score > best_score:
			best_score = score
			best = u
	return best


func _draw() -> void:
	if not alive:
		return
	var col := color.lerp(GameConstants.COL_WHITE, hit_flash)

	# Suction tether beam when close to target
	if _target != null and is_instance_valid(_target) and _target.alive:
		var rel := _target.position - position
		if rel.length() < 95.0:
			draw_line(Vector2.ZERO, rel, Color(1.0, 0.55, 0.0, 0.55), 2.5)

	# Glow
	draw_circle(Vector2.ZERO, radius * 1.4, Color(col.r, col.g, col.b, 0.14))

	# Chevron / claw vacuum silhouette
	var f := Vector2.from_angle(_facing)
	var r := Vector2.from_angle(_facing + PI * 0.5)
	var pts := PackedVector2Array([
		f * radius * 1.25,
		-f * radius * 0.75 + r * radius * 0.95,
		-f * radius * 0.35,
		-f * radius * 0.75 - r * radius * 0.95,
	])
	draw_colored_polygon(pts, Color(col.r * 0.28, col.g * 0.18, 0.04, 0.95))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col, 2.4)
	draw_circle(f * 3.0, 4.2, GameConstants.COL_YELLOW)

	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(-10.0, -radius - 6.0), "GC", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	_draw_hp_bar()
