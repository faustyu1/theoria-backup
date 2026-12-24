class_name EnemyAntivirus
extends EnemyBase

signal quarantine_detonated(pos: Vector2, blast_radius: float, damage: float)

enum State { APPROACH, SCANNING, COOLDOWN }

var state: State = State.APPROACH
var scan_timer: float = 0.0
var scan_duration: float = 1.45
var cooldown_timer: float = 0.0
var quarantine_radius: float = 108.0
var quarantine_damage: float = 72.0
var quarantine_pos: Vector2 = Vector2.ZERO


func configure(difficulty: float) -> void:
	enemy_type = "antivirus"
	max_hp = 120.0 * (1.0 + difficulty * 0.28)
	hp = max_hp
	radius = 24.0
	speed = 92.0 + minf(difficulty * 7.0, 52.0)
	quarantine_damage = 68.0 * (1.0 + difficulty * 0.16)
	color = GameConstants.COL_CRIMSON
	sync_reward = 22.0
	alive = true
	state = State.APPROACH
	z_index = 11


func step_enemy(delta: float, units: Array[BackupUnit], arena_half: Vector2) -> void:
	if not alive:
		return
	_time += delta
	hit_flash = maxf(0.0, hit_flash - delta * 6.0)
	knockback_vel = knockback_vel.lerp(Vector2.ZERO, clampf(delta * 7.0, 0.0, 1.0))

	match state:
		State.APPROACH:
			var target := _find_cluster_center(units)
			if target != null:
				var diff := target.position - position
				var dist := diff.length()
				if dist <= 135.0:
					state = State.SCANNING
					scan_timer = scan_duration
					quarantine_pos = target.position
					velocity = Vector2.ZERO
				elif dist > 1.0:
					velocity = velocity.lerp((diff / dist) * speed, clampf(delta * 5.0, 0.0, 1.0))
		State.SCANNING:
			velocity = velocity.lerp(Vector2.ZERO, clampf(delta * 10.0, 0.0, 1.0))
			scan_timer -= delta
			if scan_timer <= 0.0:
				_trigger_quarantine(units)
				state = State.COOLDOWN
				cooldown_timer = 1.65
		State.COOLDOWN:
			cooldown_timer -= delta
			if cooldown_timer <= 0.0:
				state = State.APPROACH

	position += (velocity + knockback_vel) * delta
	position.x = clampf(position.x, -arena_half.x + radius, arena_half.x - radius)
	position.y = clampf(position.y, -arena_half.y + radius, arena_half.y - radius)

	# Contact check for corrupted clones
	for u in units:
		if is_instance_valid(u) and u.alive and position.distance_to(u.position) < radius + u.radius:
			if u.contact_dps > 0.0:
				take_damage(u.contact_dps * delta)
				if not alive:
					return

	queue_redraw()


func _trigger_quarantine(units: Array[BackupUnit]) -> void:
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		if u.position.distance_to(quarantine_pos) <= quarantine_radius + u.radius * 0.5:
			var dmg := quarantine_damage * (0.45 if u.is_zip else 1.0)
			u.take_damage(dmg)
	quarantine_detonated.emit(quarantine_pos, quarantine_radius, quarantine_damage)


func _find_cluster_center(units: Array[BackupUnit]) -> BackupUnit:
	var best: BackupUnit = null
	var best_d2 := INF
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		var d2 := position.distance_squared_to(u.position)
		if d2 < best_d2:
			best_d2 = d2
			best = u
	return best


func _draw() -> void:
	if not alive:
		return
	var col := color.lerp(GameConstants.COL_WHITE, hit_flash)

	# Draw telegraphing red Quarantine zone in world offset
	if state == State.SCANNING:
		var rel := quarantine_pos - position
		var progress := 1.0 - clampf(scan_timer / scan_duration, 0.0, 1.0)
		var fill_alpha := 0.10 + progress * 0.24
		draw_circle(rel, quarantine_radius, Color(1.0, 0.08, 0.22, fill_alpha))
		draw_arc(rel, quarantine_radius, 0.0, TAU, 36, Color(1.0, 0.14, 0.28, 0.9), 2.4)
		# Contracting lock-on ring
		var inner_r := lerpf(quarantine_radius, 8.0, progress)
		draw_arc(rel, inner_r, 0.0, TAU, 28, GameConstants.COL_WHITE, 2.0)
		# Scanner tether beam
		draw_line(Vector2.ZERO, rel, Color(1.0, 0.12, 0.26, 0.65), 2.0)
		var font_q := ThemeDB.fallback_font
		if font_q != null:
			draw_string(font_q, rel + Vector2(-42.0, 4.0), "QUARANTINE!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GameConstants.COL_WHITE)

	# Hexagonal heavy shield drone body
	draw_circle(Vector2.ZERO, radius * 1.45, Color(col.r, col.g, col.b, 0.14))
	var pts := PackedVector2Array()
	for i in 6:
		var a := float(i) * TAU / 6.0 + _time * 0.6
		pts.append(Vector2.from_angle(a) * radius)
	draw_colored_polygon(pts, Color(0.24, 0.03, 0.07, 0.95))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col, 2.8)
	# Inner shield cross
	draw_line(Vector2(-8, 0), Vector2(8, 0), GameConstants.COL_WHITE, 2.0)
	draw_line(Vector2(0, -8), Vector2(0, 8), GameConstants.COL_WHITE, 2.0)

	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(-10.0, -radius - 7.0), "AV", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	_draw_hp_bar()
