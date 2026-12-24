class_name BossUnit
extends EnemyBase

signal boss_quarantine(pos: Vector2, blast_radius: float, damage: float)
signal boss_bolt_fired(origin: Vector2, dir: Vector2, speed: float, damage: float, col: Color)
signal boss_spawn_minion(pos: Vector2, is_ghost: bool)
signal boss_request_sweep
signal boss_quota_throttle(mult: float)

var boss_id: String = "defrag_bulldozer"
var boss_title: String = "DEFRAG_BULLDOZER.EXE"
var phase_2: bool = false

var _action_timer: float = 1.6
var _sub_state: int = 0
var _charge_dir: Vector2 = Vector2.RIGHT
var _charge_timer: float = 0.0
var _quarantine_zones: Array[Dictionary] = [] # {pos, timer, dur, radius, dmg}
var _sweep_cd: float = 6.5
var _minion_cd: float = 5.5
var _rng := RandomNumberGenerator.new()


func configure_boss(p_boss_id: String, p_title: String, difficulty: float) -> void:
	_rng.randomize()
	enemy_type = "boss"
	boss_id = p_boss_id
	boss_title = p_title
	phase_2 = false
	alive = true
	sync_reward = 0.0
	z_index = 15
	_quarantine_zones.clear()

	match boss_id:
		"defrag_bulldozer":
			max_hp = 540.0 * (1.0 + difficulty * 0.22)
			radius = 44.0
			speed = 115.0
			color = GameConstants.COL_ORANGE
		"av_sentinel":
			max_hp = 880.0 * (1.0 + difficulty * 0.24)
			radius = 46.0
			speed = 88.0
			color = GameConstants.COL_CRIMSON
		"gen0_ghost":
			max_hp = 1220.0 * (1.0 + difficulty * 0.25)
			radius = 36.0
			speed = 175.0
			color = GameConstants.COL_CYAN
		_: # warden_root
			max_hp = 1750.0 * (1.0 + difficulty * 0.25)
			radius = 52.0
			speed = 105.0
			color = GameConstants.COL_CRIMSON

	hp = max_hp
	_action_timer = 1.4
	_sweep_cd = 6.5
	_minion_cd = 5.0


func step_enemy(delta: float, units: Array[BackupUnit], arena_half: Vector2) -> void:
	if not alive:
		return
	_time += delta
	hit_flash = maxf(0.0, hit_flash - delta * 6.0)
	knockback_vel = knockback_vel.lerp(Vector2.ZERO, clampf(delta * 10.0, 0.0, 1.0))

	if not phase_2 and hp <= max_hp * 0.5:
		phase_2 = true
		if boss_id == "warden_root":
			boss_quota_throttle.emit(0.76) # WARDEN squeezes your disk quota by 24% in Phase 2!

	var host := _find_host_or_first(units)
	var target_pos := host.position if host != null else Vector2.ZERO

	# Tick pending quarantine zones
	for i in range(_quarantine_zones.size() - 1, -1, -1):
		var qz := _quarantine_zones[i]
		qz["timer"] = float(qz["timer"]) - delta
		if float(qz["timer"]) <= 0.0:
			var qpos: Vector2 = qz["pos"]
			var qrad := float(qz["radius"])
			var qdmg := float(qz["dmg"])
			for u in units:
				if is_instance_valid(u) and u.alive and u.position.distance_to(qpos) <= qrad + u.radius * 0.5:
					u.take_damage(qdmg * (0.45 if u.is_zip else 1.0))
			boss_quarantine.emit(qpos, qrad, qdmg)
			_quarantine_zones.remove_at(i)

	match boss_id:
		"defrag_bulldozer":
			_step_defrag(delta, target_pos, units, arena_half)
		"av_sentinel":
			_step_av_sentinel(delta, target_pos, units)
		"gen0_ghost":
			_step_gen0_ghost(delta, target_pos, units)
		_:
			_step_warden_root(delta, target_pos, units)

	position += (velocity + knockback_vel * 0.3) * delta
	position.x = clampf(position.x, -arena_half.x + radius + 8.0, arena_half.x - radius - 8.0)
	position.y = clampf(position.y, -arena_half.y + radius + 8.0, arena_half.y - radius - 8.0)

	# Contact damage to colliding backups (and receive contact damage from Gen 4/5)
	var contact_dmg := 55.0 if (_sub_state == 2 and boss_id == "defrag_bulldozer") else 32.0
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		if position.distance_to(u.position) < radius + u.radius + 4.0:
			u.take_damage(contact_dmg * delta)
			if u.contact_dps > 0.0:
				take_damage(u.contact_dps * delta)
				if not alive:
					return

	queue_redraw()


func _step_defrag(delta: float, target_pos: Vector2, _units: Array[BackupUnit], arena_half: Vector2) -> void:
	# State 0: stalk -> State 1: telegraph charge -> State 2: high-speed bulldozer ram!
	if _sub_state == 0:
		var dir := (target_pos - position).normalized()
		velocity = velocity.lerp(dir * speed, clampf(delta * 4.5, 0.0, 1.0))
		_action_timer -= delta
		if _action_timer <= 0.0:
			_sub_state = 1
			_charge_dir = dir if dir.length_squared() > 0.01 else Vector2.RIGHT
			_charge_timer = 0.72 if phase_2 else 0.95
			velocity = Vector2.ZERO
	elif _sub_state == 1:
		velocity = velocity.lerp(Vector2.ZERO, clampf(delta * 10.0, 0.0, 1.0))
		_charge_timer -= delta
		if _charge_timer <= 0.0:
			_sub_state = 2
			_charge_timer = 0.85
			velocity = _charge_dir * (590.0 if phase_2 else 470.0)
	else:
		_charge_timer -= delta
		if _charge_timer <= 0.0 or absf(position.x) >= arena_half.x - radius - 12.0 or absf(position.y) >= arena_half.y - radius - 12.0:
			_sub_state = 0
			_action_timer = 1.35 if phase_2 else 2.0
			# Slam radial burst on stop
			var bolts := 10 if phase_2 else 6
			for i in bolts:
				var a := float(i) * TAU / float(bolts) + _time
				boss_bolt_fired.emit(position, Vector2.from_angle(a), 290.0, 18.0, GameConstants.COL_ORANGE)


func _step_av_sentinel(delta: float, target_pos: Vector2, units: Array[BackupUnit]) -> void:
	var orbit_target := target_pos * 0.45 + Vector2.from_angle(_time * 0.6) * 160.0
	velocity = velocity.lerp((orbit_target - position).limit_length(speed), clampf(delta * 3.5, 0.0, 1.0))
	_action_timer -= delta
	if _action_timer <= 0.0:
		_action_timer = 2.2 if phase_2 else 2.9
		# Place 2-3 Quarantine cages on backups!
		var count := 3 if phase_2 else 2
		for i in count:
			var pick_pos := target_pos + Vector2.from_angle(_rng.randf_range(0, TAU)) * _rng.randf_range(20.0, 140.0)
			if i == 0:
				pick_pos = target_pos
			elif units.size() > 1:
				var ru := units[_rng.randi_range(0, units.size() - 1)]
				if is_instance_valid(ru) and ru.alive:
					pick_pos = ru.position
			_quarantine_zones.append({
				"pos": pick_pos,
				"timer": 1.35,
				"dur": 1.35,
				"radius": 102.0,
				"dmg": 65.0,
			})
		# Radial scanner bolts
		var bolts := 8 if phase_2 else 5
		for j in bolts:
			var d := (target_pos - position).normalized().rotated((float(j) - float(bolts - 1) * 0.5) * 0.28)
			boss_bolt_fired.emit(position, d, 310.0, 16.0, GameConstants.COL_CRIMSON)


func _step_gen0_ghost(delta: float, target_pos: Vector2, _units: Array[BackupUnit]) -> void:
	# Mirror boss: agile dashes + spawns hostile ghost clones + rapid cyan bursts!
	var diff := target_pos - position
	var dist := diff.length()
	var desired := diff.normalized() * speed if dist > 230.0 else diff.normalized().rotated(PI * 0.45) * speed
	velocity = velocity.lerp(desired, clampf(delta * 5.5, 0.0, 1.0))

	_action_timer -= delta
	if _action_timer <= 0.0:
		_action_timer = 1.15 if phase_2 else 1.65
		var base_dir := diff.normalized() if dist > 1.0 else Vector2.RIGHT
		var spread_n := 5 if phase_2 else 3
		for i in spread_n:
			var ang := (float(i) - float(spread_n - 1) * 0.5) * 0.22
			boss_bolt_fired.emit(position, base_dir.rotated(ang), 390.0, 17.0, GameConstants.COL_CYAN)

	_minion_cd -= delta
	if _minion_cd <= 0.0:
		_minion_cd = 4.2 if phase_2 else 5.8
		boss_spawn_minion.emit(position + Vector2.from_angle(_rng.randf_range(0, TAU)) * 55.0, true)


func _step_warden_root(delta: float, target_pos: Vector2, _units: Array[BackupUnit]) -> void:
	var center_orbit := Vector2(cos(_time * 0.7) * 260.0, sin(_time * 0.95) * 165.0)
	velocity = velocity.lerp((center_orbit - position).limit_length(speed * (1.35 if phase_2 else 1.0)), clampf(delta * 3.5, 0.0, 1.0))

	_action_timer -= delta
	if _action_timer <= 0.0:
		_action_timer = 1.65 if phase_2 else 2.25
		# Quarantine + spiral barrage
		_quarantine_zones.append({
			"pos": target_pos,
			"timer": 1.25,
			"dur": 1.25,
			"radius": 115.0,
			"dmg": 72.0,
		})
		var bolts := 12 if phase_2 else 8
		for i in bolts:
			var a := float(i) * TAU / float(bolts) + _time * 1.4
			boss_bolt_fired.emit(position, Vector2.from_angle(a), 320.0, 18.0, GameConstants.COL_CRIMSON)

	_sweep_cd -= delta
	if _sweep_cd <= 0.0:
		_sweep_cd = 5.8 if phase_2 else 8.2
		boss_request_sweep.emit()

	_minion_cd -= delta
	if _minion_cd <= 0.0:
		_minion_cd = 5.5 if phase_2 else 7.5
		boss_spawn_minion.emit(position + Vector2.from_angle(_rng.randf_range(0, TAU)) * 65.0, false)


func _find_host_or_first(units: Array[BackupUnit]) -> BackupUnit:
	for u in units:
		if is_instance_valid(u) and u.alive and u.is_host:
			return u
	for u in units:
		if is_instance_valid(u) and u.alive:
			return u
	return null


func _draw() -> void:
	if not alive:
		return
	var col := color.lerp(GameConstants.COL_WHITE, hit_flash)
	var pulse := 1.0 + 0.06 * sin(_time * (12.0 if phase_2 else 6.0))

	# Draw boss Quarantine Zones
	for qz in _quarantine_zones:
		var rel: Vector2 = Vector2(qz["pos"]) - position
		var qrad := float(qz["radius"])
		var prog := 1.0 - clampf(float(qz["timer"]) / float(qz["dur"]), 0.0, 1.0)
		draw_circle(rel, qrad, Color(1.0, 0.08, 0.22, 0.12 + prog * 0.25))
		draw_arc(rel, qrad, 0.0, TAU, 36, GameConstants.COL_CRIMSON, 2.5)
		draw_arc(rel, lerpf(qrad, 10.0, prog), 0.0, TAU, 24, GameConstants.COL_WHITE, 2.0)

	# Draw charge telegraph arrow for DEFRAG_BULLDOZER
	if boss_id == "defrag_bulldozer" and _sub_state == 1:
		draw_line(Vector2.ZERO, _charge_dir * 320.0, Color(1.0, 0.65, 0.0, 0.75), 5.0)

	# Glow aura
	draw_circle(Vector2.ZERO, radius * 1.55 * pulse, Color(col.r, col.g, col.b, 0.16))

	match boss_id:
		"defrag_bulldozer":
			var rect := Rect2(-radius * 1.15, -radius * 0.85, radius * 2.3, radius * 1.7)
			draw_rect(rect, Color(0.24, 0.12, 0.02, 0.95))
			draw_rect(rect, col, false, 3.6)
			for gx in [-26.0, -8.0, 10.0, 28.0]:
				draw_line(Vector2(gx, -radius * 0.7), Vector2(gx, radius * 0.7), Color(col.r, col.g, col.b, 0.55), 3.0)
		"av_sentinel":
			for ring_scale in [1.0, 0.62]:
				var pts := PackedVector2Array()
				var dir_s := 1.0 if ring_scale > 0.8 else -1.4
				for i in 6:
					var a := float(i) * TAU / 6.0 + _time * dir_s
					pts.append(Vector2.from_angle(a) * radius * ring_scale)
				draw_colored_polygon(pts, Color(0.25, 0.02, 0.06, 0.92))
				var cl := pts.duplicate()
				cl.append(pts[0])
				draw_polyline(cl, col, 3.4)
		"gen0_ghost":
			# Inverted giant file-card with eerie cyan/white aura
			var w := radius * 0.92
			var h := radius * 1.1
			var fold := radius * 0.42
			var pts := PackedVector2Array([
				Vector2(-w, -h), Vector2(w - fold, -h), Vector2(w, -h + fold), Vector2(w, h), Vector2(-w, h)
			])
			draw_colored_polygon(pts, Color(0.92, 0.98, 1.0, 0.90))
			var cl := pts.duplicate()
			cl.append(pts[0])
			draw_polyline(cl, col, 3.6)
			var f := ThemeDB.fallback_font
			if f != null:
				draw_string(f, Vector2(-14.0, 5.0), "-_-", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GameConstants.COL_BG)
		_: # warden_root: fractured crimson eye-core with orbiting firewall arcs
			draw_circle(Vector2.ZERO, radius, Color(0.20, 0.02, 0.06, 0.95))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, col, 3.8)
			draw_arc(Vector2.ZERO, radius + 12.0, _time * 1.8, _time * 1.8 + 1.8, 18, GameConstants.COL_WHITE, 3.0)
			draw_arc(Vector2.ZERO, radius + 12.0, _time * 1.8 + PI, _time * 1.8 + PI + 1.8, 18, GameConstants.COL_MAGENTA, 3.0)
			draw_circle(Vector2.ZERO, radius * 0.42, GameConstants.COL_WHITE if phase_2 else GameConstants.COL_CRIMSON)
			draw_circle(Vector2.ZERO, radius * 0.2, GameConstants.COL_BG)

	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(-radius, -radius - 14.0), boss_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
