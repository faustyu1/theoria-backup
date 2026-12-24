class_name BackupUnit
extends Node2D

signal died(unit: BackupUnit)
signal auto_fork_requested(unit: BackupUnit)
signal fire_requested(origin: Vector2, dir: Vector2, damage: float, speed: float, color: Color, pierce: int)
signal generation_mutated(unit: BackupUnit, new_gen: int)

var generation: int = 0
var is_zip: bool = false
var is_host: bool = false
var alive: bool = true

var stack_count: int = 1
var disk_mb: float = 10.0
var hp: float = 110.0
var max_hp: float = 110.0
var radius: float = 17.0
var move_speed: float = 265.0
var fire_cd: float = 0.56
var bullet_damage: float = 16.0
var color: Color = GameConstants.COL_CYAN
var jitter_amount: float = 0.0
var bitrot_dps: float = 0.0
var contact_dps: float = 0.0

var velocity: Vector2 = Vector2.ZERO
var impulse_velocity: Vector2 = Vector2.ZERO
var facing_angle: float = 0.0
var invuln_timer: float = 0.0
var hit_flash: float = 0.0
var spawn_flash: float = 0.0

var fork_timer: float = 0.0
var fork_interval: float = 4.5
var fire_timer: float = 0.0
var corruption_meter: float = 0.0

var _time: float = 0.0
var _orbit_angle: float = 0.0
var _orbit_dist: float = 78.0
var _blink_timer: float = 1.4
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	_orbit_angle = _rng.randf_range(0.0, TAU)
	_orbit_dist = _rng.randf_range(58.0, 145.0)
	fire_timer = _rng.randf_range(0.1, 0.45)


func configure(gen: int, zip_mode: bool, upgrades: UpgradeSystem, initial_stacks: int = 1, custom_mb: float = -1.0) -> void:
	generation = clampi(gen, 0, GameConstants.MAX_GENERATION)
	is_zip = zip_mode
	stack_count = maxi(1, initial_stacks)
	alive = true
	corruption_meter = 0.0

	if is_zip:
		var zc := GameConstants.ZIP_CONFIG
		color = Color(zc["color"])
		radius = float(zc["radius"]) + minf(float(stack_count) * 0.9, 10.0)
		var base_hp := float(zc["base_hp"]) + float(stack_count) * float(zc["hp_per_merged"])
		max_hp = base_hp * (1.0 if upgrades == null else upgrades.get_hp_multiplier())
		hp = max_hp
		move_speed = float(zc["speed"])
		fire_cd = float(zc["fire_cd"])
		bullet_damage = float(zc["damage"]) * (1.0 if upgrades == null else upgrades.get_zip_damage_mult())
		disk_mb = custom_mb if custom_mb > 0.0 else 10.0
		jitter_amount = 0.0
		bitrot_dps = 0.0
		contact_dps = 22.0
		fork_interval = 999.0
	else:
		_apply_gen_stats(upgrades, true)
		if custom_mb > 0.0:
			disk_mb = custom_mb

	fork_timer = _rng.randf_range(0.0, fork_interval * 0.35)
	queue_redraw()


func _apply_gen_stats(upgrades: UpgradeSystem, full_heal: bool) -> void:
	var cfg := GameConstants.get_gen_data(generation)
	var gen0_hp := float(GameConstants.get_gen_data(0)["hp"])
	var raw_hp := float(cfg["hp"])
	var rescue := 0.0 if upgrades == null else upgrades.get_gen_hp_rescue()
	var rescued_hp := lerpf(raw_hp, gen0_hp, rescue)
	var hp_mult := 1.0 if upgrades == null else upgrades.get_hp_multiplier()
	var stack_hp_bonus := 1.0 + float(stack_count - 1) * 0.55

	var old_ratio := 1.0 if max_hp <= 0.0 else clampf(hp / max_hp, 0.1, 1.0)
	max_hp = rescued_hp * hp_mult * stack_hp_bonus
	hp = max_hp if full_heal else minf(max_hp, max_hp * old_ratio)

	color = Color(cfg["color"])
	radius = float(cfg["radius"]) + minf(float(stack_count - 1) * 1.4, 7.0)
	move_speed = float(cfg["speed"])
	fire_cd = float(cfg["fire_cd"])
	bullet_damage = float(cfg["damage"]) * (1.0 + float(stack_count - 1) * 0.45)
	disk_mb = float(cfg["mb"]) * float(stack_count)
	jitter_amount = float(cfg["jitter"])
	var bitrot_mult := 1.0 if upgrades == null else upgrades.get_bitrot_mult()
	bitrot_dps = float(cfg["bitrot_dps"]) * bitrot_mult
	if upgrades != null and upgrades.get_stacks("ecc_memory") > 0 and generation <= 4:
		bitrot_dps = 0.0
	contact_dps = float(cfg["contact_dps"])
	if contact_dps <= 0.0 and upgrades != null and upgrades.active_class_id == "corrupt_0xdead" and generation >= 1:
		contact_dps = 22.0 + float(generation) * 6.0
	var fork_speed := 1.0 if upgrades == null else upgrades.get_auto_fork_speed_mult()
	fork_interval = float(cfg["fork_cd"]) / fork_speed


func refresh_modifiers(upgrades: UpgradeSystem) -> void:
	if not alive:
		return
	if is_zip:
		var zc := GameConstants.ZIP_CONFIG
		var old_ratio := clampf(hp / maxf(1.0, max_hp), 0.1, 1.0)
		var base_hp := float(zc["base_hp"]) + float(stack_count) * float(zc["hp_per_merged"])
		max_hp = base_hp * upgrades.get_hp_multiplier()
		hp = minf(max_hp, max_hp * old_ratio + 20.0)
		bullet_damage = float(zc["damage"]) * upgrades.get_zip_damage_mult()
	else:
		_apply_gen_stats(upgrades, false)
	queue_redraw()


func add_stack(extra_mb: float) -> void:
	stack_count += 1
	disk_mb += extra_mb
	var old_max := max_hp
	max_hp *= 1.24
	hp = minf(max_hp, hp + (max_hp - old_max) + 12.0)
	bullet_damage *= 1.18
	radius = minf(radius + 1.1, 26.0)
	spawn_flash = 0.85
	queue_redraw()


func cure_generation(levels: int, upgrades: UpgradeSystem) -> void:
	if is_zip or generation <= 0:
		return
	generation = maxi(0, generation - levels)
	_apply_gen_stats(upgrades, false)
	hp = minf(max_hp, hp + max_hp * 0.25)
	spawn_flash = 1.0
	queue_redraw()


func corrupt_generation(upgrades: UpgradeSystem) -> bool:
	if is_zip or generation >= GameConstants.MAX_GENERATION or invuln_timer > 0.0:
		return false
	generation += 1
	_apply_gen_stats(upgrades, false)
	hit_flash = 0.9
	generation_mutated.emit(self, generation)
	queue_redraw()
	return true


func set_host(flag: bool) -> void:
	is_host = flag
	z_index = 20 if is_host else (12 if is_zip else 8)
	queue_redraw()


func take_damage(amount: float, ignore_invuln: bool = false) -> bool:
	if not alive:
		return false
	if invuln_timer > 0.0 and not ignore_invuln:
		return false
	hp -= amount
	hit_flash = 1.0
	if hp <= 0.0:
		hp = 0.0
		alive = false
		died.emit(self)
		return true
	return false


func silent_remove() -> void:
	alive = false
	queue_free()


func step_unit(
	delta: float,
	input_vec: Vector2,
	mouse_world: Vector2,
	host_pos: Vector2,
	neighbors: Array[BackupUnit],
	enemies: Array,
	bad_sectors: Array,
	arena_half: Vector2,
	upgrades: UpgradeSystem,
	in_overclock: bool
) -> void:
	if not alive:
		return

	_time += delta
	invuln_timer = maxf(0.0, invuln_timer - delta)
	hit_flash = maxf(0.0, hit_flash - delta * 5.0)
	spawn_flash = maxf(0.0, spawn_flash - delta * 3.8)

	# Generational bitrot drain (Gen 4/5 unless cured by ECC)
	if bitrot_dps > 0.0 and not is_host:
		take_damage(bitrot_dps * delta, true)
		if not alive:
			return
	elif bitrot_dps > 0.0 and is_host:
		# Host degrades slower and won't silently die from bitrot alone below 1 HP
		hp = maxf(1.0, hp - bitrot_dps * 0.45 * delta)

	var speed_mult := upgrades.get_overclock_speed_mult(in_overclock)
	var fire_mult := upgrades.get_overclock_fire_mult(in_overclock)

	# Movement
	if is_host:
		var target_vel := input_vec.normalized() * move_speed * speed_mult
		velocity = velocity.lerp(target_vel, clampf(delta * 16.0, 0.0, 1.0))
		var to_mouse := mouse_world - position
		if to_mouse.length_squared() > 4.0:
			facing_angle = to_mouse.angle()
		elif velocity.length_squared() > 25.0:
			facing_angle = velocity.angle()
	else:
		_step_clone_ai(delta, host_pos, neighbors, enemies, bad_sectors, speed_mult)

	# Decay spawn/knockback impulse
	impulse_velocity = impulse_velocity.lerp(Vector2.ZERO, clampf(delta * 7.5, 0.0, 1.0))
	position += (velocity + impulse_velocity) * delta

	# Keep inside disk partition bounds
	var margin := radius + 10.0
	position.x = clampf(position.x, -arena_half.x + margin, arena_half.x - margin)
	position.y = clampf(position.y, -arena_half.y + margin, arena_half.y - margin)

	# Auto-forking (recursive backups!)
	if not is_zip and not is_host and generation < upgrades.get_max_auto_gen():
		fork_timer += delta
		if fork_timer >= fork_interval:
			fork_timer = 0.0
			auto_fork_requested.emit(self)

	# Auto-fire at nearest enemy
	fire_timer -= delta * fire_mult
	if fire_timer <= 0.0 and not enemies.is_empty():
		var target_enemy := _find_nearest_enemy(enemies, 540.0 if is_host or is_zip else 410.0)
		if target_enemy != null:
			fire_timer = fire_cd * _rng.randf_range(0.92, 1.08)
			var dir := (target_enemy.position - position).normalized()
			if not is_host:
				facing_angle = dir.angle()
			var swap_od := upgrades != null and upgrades.is_swap_overdrive_active(0.85 if in_overclock else 0.0)
			var pierce := (2 if is_zip else (1 if stack_count >= 3 else 0)) + (2 if swap_od else 0)
			var b_speed := (690.0 if swap_od else 590.0) if is_zip else (540.0 + float(generation) * 28.0 + (120.0 if swap_od else 0.0))
			var b_col := GameConstants.COL_GOLD if swap_od else color
			fire_requested.emit(position + dir * (radius + 4.0), dir, bullet_damage * (1.25 if swap_od else 1.0), b_speed, b_col, pierce)

	queue_redraw()


func _step_clone_ai(
	delta: float,
	host_pos: Vector2,
	neighbors: Array[BackupUnit],
	enemies: Array,
	bad_sectors: Array,
	speed_mult: float
) -> void:
	_orbit_angle += delta * (0.45 if is_zip else (0.75 + float(generation) * 0.22))
	var desired_spot := host_pos + Vector2.from_angle(_orbit_angle) * (_orbit_dist * (0.85 if is_zip else 1.0))
	var steer := (desired_spot - position) * 1.45

	# Soft separation from nearby backups (sampled cheaply)
	var sep := Vector2.ZERO
	var checked := 0
	for other in neighbors:
		if other == self or not is_instance_valid(other) or not other.alive:
			continue
		var diff := position - other.position
		var min_d := radius + other.radius + 10.0
		var d2 := diff.length_squared()
		if d2 > 0.01 and d2 < min_d * min_d:
			var d := sqrt(d2)
			sep += (diff / d) * ((min_d - d) / min_d) * 240.0
			checked += 1
			if checked >= 8:
				break
	steer += sep

	# Avoid bad sectors gently
	for bs_v in bad_sectors:
		var bs: BadSector = bs_v as BadSector
		if bs == null or not is_instance_valid(bs) or not bs.alive:
			continue
		var diff: Vector2 = position - bs.position
		var avoid_r: float = bs.half_size.x + 55.0
		var d2: float = diff.length_squared()
		if d2 > 0.1 and d2 < avoid_r * avoid_r:
			steer += diff.normalized() * 280.0

	# Gen 4/5 glitch-kamikaze nudge toward close enemies + micro blink jitter
	if contact_dps > 0.0 and not enemies.is_empty():
		var near_e := _find_nearest_enemy(enemies, 210.0)
		if near_e != null:
			steer += (near_e.position - position).normalized() * 220.0
		if generation >= 4:
			_blink_timer -= delta
			if _blink_timer <= 0.0:
				_blink_timer = _rng.randf_range(0.9, 1.8)
				position += Vector2.from_angle(_rng.randf_range(0.0, TAU)) * 22.0

	var max_s := move_speed * speed_mult
	var target_vel := steer.limit_length(max_s)
	velocity = velocity.lerp(target_vel, clampf(delta * 6.5, 0.0, 1.0))


func _find_nearest_enemy(enemies: Array, max_range: float) -> Node2D:
	var best: Node2D = null
	var best_d2 := max_range * max_range
	for e_v in enemies:
		var e: EnemyBase = e_v as EnemyBase
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		var d2: float = position.distance_squared_to(e.position)
		if d2 < best_d2:
			best_d2 = d2
			best = e
	return best


func get_fork_progress() -> float:
	if is_zip or is_host or fork_interval <= 0.01:
		return 0.0
	return clampf(fork_timer / fork_interval, 0.0, 1.0)


func _draw() -> void:
	if not alive:
		return

	var draw_col := color
	if generation >= 5 and not is_zip:
		# Glitch rainbow/static flicker for Gen 5
		var phase := int(_time * 16.0) % 3
		draw_col = [GameConstants.COL_WHITE, GameConstants.COL_MAGENTA, GameConstants.COL_CYAN][phase]
	if hit_flash > 0.1:
		draw_col = draw_col.lerp(GameConstants.COL_WHITE, hit_flash)
	elif spawn_flash > 0.1:
		draw_col = draw_col.lerp(GameConstants.COL_WHITE, spawn_flash * 0.75)

	# Invulnerability blink
	if invuln_timer > 0.0 and int(_time * 22.0) % 2 == 0:
		draw_col.a = 0.52

	var jit := Vector2.ZERO
	if jitter_amount > 0.0 and not is_zip:
		jit = Vector2(
			sin(_time * 47.0 + position.x) * jitter_amount * 0.5,
			cos(_time * 53.0 + position.y) * jitter_amount * 0.5
		)

	# Soft neon glow halo
	draw_circle(jit, radius * 1.48, Color(draw_col.r, draw_col.g, draw_col.b, 0.13))

	# RGB chromatic split ghost silhouettes for Gen 2+
	if not is_zip and generation >= 2:
		var split := 2.2 + float(generation - 1) * 1.3
		_draw_file_poly(jit + Vector2(-split, 0.0), radius, Color(1.0, 0.05, 0.55, 0.35), false)
		_draw_file_poly(jit + Vector2(split, 0.0), radius, Color(0.0, 0.96, 1.0, 0.35), false)

	if is_zip:
		_draw_zip_body(jit, draw_col)
	else:
		_draw_file_poly(jit, radius, draw_col, true)

	# Auto-fork progress arc for replicating clones
	if not is_host and not is_zip and fork_timer > 0.05 and fork_interval < 100.0:
		var p := get_fork_progress()
		draw_arc(jit, radius + 4.5, -PI * 0.5, -PI * 0.5 + TAU * p, 18, Color(draw_col.r, draw_col.g, draw_col.b, 0.55), 1.8)

	# Host targeting brackets & aim chevron
	if is_host:
		var br := radius + 9.0 + sin(_time * 9.0) * 2.0
		var bracket_col := GameConstants.COL_WHITE if int(_time * 10.0) % 2 == 0 else GameConstants.COL_CYAN
		var seg := 7.0
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner := Vector2(sx * br, sy * br)
				draw_line(corner, corner + Vector2(-sx * seg, 0.0), bracket_col, 2.2)
				draw_line(corner, corner + Vector2(0.0, -sy * seg), bracket_col, 2.2)
		var tip := Vector2.from_angle(facing_angle) * (radius + 17.0)
		var left_v := Vector2.from_angle(facing_angle + 2.45) * 7.0 + tip
		var right_v := Vector2.from_angle(facing_angle - 2.45) * 7.0 + tip
		draw_colored_polygon(PackedVector2Array([tip, left_v, right_v]), GameConstants.COL_CYAN)

	# ASCII Emotion face inside every backup file + badges
	var font := ThemeDB.fallback_font
	if font != null:
		var face := String(GameConstants.ZIP_CONFIG["face"]) if is_zip else String(GameConstants.get_gen_data(generation)["face"])
		var face_col := GameConstants.COL_BG if is_zip else GameConstants.COL_WHITE
		draw_string(font, jit + Vector2(-10.0, 4.5), face, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, face_col)
		if is_host:
			var tag := "HOST//ZIP" if is_zip else "HOST//G%d" % generation
			draw_string(font, Vector2(-30.0, -radius - 13.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GameConstants.COL_WHITE)
		elif stack_count > 1:
			draw_string(font, Vector2(-10.0, -radius - 6.0), "x%d" % stack_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GameConstants.COL_WHITE)

	# Compact HP bar when damaged
	if hp < max_hp * 0.99:
		var bw := radius * 2.1
		var by := radius + 7.0
		var frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, by, bw, 3.5), Color(0.05, 0.05, 0.09, 0.85))
		var bar_col := GameConstants.COL_LIME if frac > 0.45 else GameConstants.COL_CRIMSON
		draw_rect(Rect2(-bw * 0.5, by, bw * frac, 3.5), bar_col)


func _draw_file_poly(offset: Vector2, r: float, col: Color, filled: bool) -> void:
	# Stylized cyber-file / memory block with folded top-right corner
	var w := r * 0.88
	var h := r * 1.05
	var fold := r * 0.42
	var pts := PackedVector2Array([
		offset + Vector2(-w, -h),
		offset + Vector2(w - fold, -h),
		offset + Vector2(w, -h + fold),
		offset + Vector2(w, h),
		offset + Vector2(-w, h),
	])
	if filled:
		draw_colored_polygon(pts, Color(col.r * 0.22, col.g * 0.22, col.b * 0.28, col.a * 0.92))
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, col, 2.2)
		# Fold crease only (center kept clear for ASCII face)
		draw_line(offset + Vector2(w - fold, -h), offset + Vector2(w - fold, -h + fold), col, 1.5)
		draw_line(offset + Vector2(w - fold, -h + fold), offset + Vector2(w, -h + fold), col, 1.5)
	else:
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, col, 1.6)


func _draw_zip_body(offset: Vector2, col: Color) -> void:
	# Armored octagonal .ZIP archive container
	var pts := PackedVector2Array()
	for i in 8:
		var a := float(i) * TAU / 8.0 + PI / 8.0
		pts.append(offset + Vector2.from_angle(a) * radius)
	draw_colored_polygon(pts, Color(col.r * 0.85, col.g * 0.92, col.b, 0.92))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, GameConstants.COL_CYAN, 2.8)
	# Outer shield ring
	draw_arc(offset, radius + 5.0, 0.0, TAU, 24, Color(0.0, 0.96, 1.0, 0.55), 2.0)
