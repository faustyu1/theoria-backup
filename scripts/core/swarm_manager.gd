class_name SwarmManager
extends Node

signal host_changed(new_host: BackupUnit, from_pos: Vector2, is_manual: bool, prev_gen: int)
signal backup_forked(parent: BackupUnit, child: BackupUnit, is_manual: bool)
signal disk_full_blocked(pos: Vector2)
signal zip_created(zip_unit: BackupUnit, merged_positions: Array[Vector2], saved_mb: float)
signal purge_detonated(positions: Array[Vector2], emp_radius: float, emp_damage: float, freed_mb: float)
signal glitch_nova_triggered(pos: Vector2, radius: float, damage: float, color: Color)
signal all_backups_lost(last_pos: Vector2)

var units_container: Node2D
var disk: DiskManager
var upgrades: UpgradeSystem

var units: Array[BackupUnit] = []
var current_host: BackupUnit = null

# Telemetry
var total_backups_created: int = 0
var peak_swarm_count: int = 0
var peak_logical_backups: int = 0
var host_transfers: int = 0
var compressions_done: int = 0
var purges_done: int = 0
var max_gen_reached: int = 0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func setup(container: Node2D, disk_mgr: DiskManager, upgrade_sys: UpgradeSystem) -> void:
	units_container = container
	disk = disk_mgr
	upgrades = upgrade_sys


func reset() -> void:
	for u in units:
		if is_instance_valid(u):
			u.queue_free()
	units.clear()
	current_host = null
	total_backups_created = 0
	peak_swarm_count = 0
	peak_logical_backups = 0
	host_transfers = 0
	compressions_done = 0
	purges_done = 0
	max_gen_reached = 0


func spawn_initial_host(pos: Vector2, class_id: String = "theoria_bak") -> BackupUnit:
	var ccfg := GameConstants.get_class_config(class_id)
	var start_gen := int(ccfg["start_gen"])
	var start_zip := bool(ccfg["start_zip"])
	var host := BackupUnit.new()
	host.configure(start_gen, start_zip, upgrades, 2 if start_zip else 1, 14.0 if start_zip else -1.0)
	host.position = pos
	host.set_host(true)
	_register_unit(host)
	current_host = host
	total_backups_created = 1
	max_gen_reached = start_gen

	# Optional starter clones for specialized classes (42.zip, forkbomb.sh, corrupt_0xDEAD)
	var extra_clones := int(ccfg["start_clones"])
	for i in extra_clones:
		var ang := float(i) * TAU / maxf(1.0, float(extra_clones))
		var clone := BackupUnit.new()
		var cgen := mini(start_gen + (1 if not start_zip else 1), GameConstants.MAX_GENERATION)
		clone.configure(cgen, false, upgrades)
		clone.position = pos + Vector2.from_angle(ang) * 62.0
		_register_unit(clone)
		total_backups_created += 1
		max_gen_reached = maxi(max_gen_reached, cgen)

	_update_telemetry_and_disk()
	return host


func _register_unit(unit: BackupUnit) -> void:
	units_container.add_child(unit)
	units.append(unit)
	unit.died.connect(_on_unit_died)
	unit.auto_fork_requested.connect(_on_auto_fork_requested)
	unit.generation_mutated.connect(_on_unit_mutated)


func get_alive_units() -> Array[BackupUnit]:
	var alive: Array[BackupUnit] = []
	for u in units:
		if is_instance_valid(u) and u.alive:
			alive.append(u)
	return alive


func get_logical_backup_count() -> int:
	var total := 0
	for u in units:
		if is_instance_valid(u) and u.alive:
			total += u.stack_count
	return total


func get_alive_count() -> int:
	var c := 0
	for u in units:
		if is_instance_valid(u) and u.alive:
			c += 1
	return c


func get_high_gen_ratio() -> float:
	var alive_n := 0
	var high_n := 0
	for u in units:
		if is_instance_valid(u) and u.alive:
			alive_n += 1
			if not u.is_zip and u.generation >= 4:
				high_n += 1
	return 0.0 if alive_n == 0 else float(high_n) / float(alive_n)


func spawn_free_clone_at(pos: Vector2, gen: int) -> BackupUnit:
	var clamped_gen := clampi(gen, 0, GameConstants.MAX_GENERATION)
	var cfg := GameConstants.get_gen_data(clamped_gen)
	var mb := float(cfg["mb"])
	if not disk.can_allocate(mb):
		return null
	if get_alive_count() >= GameConstants.MAX_ACTIVE_UNITS:
		var target := _find_stack_target(pos, clamped_gen)
		if target != null:
			target.add_stack(mb)
			total_backups_created += 1
			_update_telemetry_and_disk()
			return target
		return null
	var child := BackupUnit.new()
	child.configure(clamped_gen, false, upgrades)
	child.position = _clamp_to_arena(pos, child.radius + 8.0)
	child.impulse_velocity = Vector2.from_angle(_rng.randf_range(0.0, TAU)) * 180.0
	child.spawn_flash = 1.0
	_register_unit(child)
	total_backups_created += 1
	max_gen_reached = maxi(max_gen_reached, clamped_gen)
	_update_telemetry_and_disk()
	if current_host != null and is_instance_valid(current_host):
		backup_forked.emit(current_host, child, false)
	return child


func fork_from(parent: BackupUnit, is_manual: bool, aim_dir: Vector2 = Vector2.ZERO) -> Array[BackupUnit]:
	var spawned: Array[BackupUnit] = []
	if parent == null or not is_instance_valid(parent) or not parent.alive:
		return spawned

	var child_gen := mini(parent.generation + 1, GameConstants.MAX_GENERATION)
	if parent.is_zip:
		child_gen = 1

	var child_cfg := GameConstants.get_gen_data(child_gen)
	var child_mb := float(child_cfg["mb"])
	var count := upgrades.get_manual_fork_count() if is_manual else 1
	if is_manual and upgrades.has_synergy("botnet_worm"):
		count += 1

	for i in count:
		if not disk.can_allocate(child_mb):
			if is_manual:
				disk_full_blocked.emit(parent.position)
			break

		var alive_list := get_alive_units()
		if alive_list.size() >= GameConstants.MAX_ACTIVE_UNITS:
			var target := _find_stack_target(parent.position, child_gen)
			if target != null:
				target.add_stack(child_mb)
				total_backups_created += 1
				max_gen_reached = maxi(max_gen_reached, child_gen)
				backup_forked.emit(parent, target, is_manual)
				spawned.append(target)
				_update_telemetry_and_disk()
				continue

		var child := BackupUnit.new()
		child.configure(child_gen, false, upgrades)
		var base_angle := aim_dir.angle() if aim_dir.length_squared() > 0.01 else _rng.randf_range(0.0, TAU)
		var spread := (float(i) - float(count - 1) * 0.5) * 0.85 + _rng.randf_range(-0.35, 0.35)
		var spawn_dir := Vector2.from_angle(base_angle + spread)
		var dist := parent.radius + child.radius + 14.0
		var raw_pos := parent.position + spawn_dir * dist
		child.position = _clamp_to_arena(raw_pos, child.radius + 8.0)
		child.impulse_velocity = spawn_dir * (260.0 if is_manual else 160.0)
		child.spawn_flash = 1.0
		_register_unit(child)
		spawned.append(child)
		total_backups_created += 1
		max_gen_reached = maxi(max_gen_reached, child_gen)
		backup_forked.emit(parent, child, is_manual)
		_update_telemetry_and_disk()

	return spawned


func _find_stack_target(near_pos: Vector2, gen: int) -> BackupUnit:
	var best: BackupUnit = null
	var best_d := INF
	for u in units:
		if not is_instance_valid(u) or not u.alive or u.is_host or u.is_zip:
			continue
		if u.generation != gen:
			continue
		var d := u.position.distance_squared_to(near_pos)
		if d < best_d:
			best_d = d
			best = u
	if best == null:
		for u in units:
			if is_instance_valid(u) and u.alive and not u.is_host and not u.is_zip:
				return u
	return best


func execute_compress(origin: Vector2) -> BackupUnit:
	var radius := upgrades.get_compress_radius()
	var candidates: Array[BackupUnit] = []
	for u in units:
		if not is_instance_valid(u) or not u.alive or u.is_host or u.is_zip:
			continue
		if u.position.distance_to(origin) <= radius:
			candidates.append(u)

	if candidates.size() < 2:
		var all_other: Array[BackupUnit] = []
		for u in units:
			if is_instance_valid(u) and u.alive and not u.is_host and not u.is_zip:
				all_other.append(u)
		all_other.sort_custom(func(a: BackupUnit, b: BackupUnit) -> bool:
			return a.position.distance_squared_to(origin) < b.position.distance_squared_to(origin)
		)
		candidates = all_other.slice(0, mini(6, all_other.size()))

	if candidates.size() < 2:
		return null

	if candidates.size() > 12:
		candidates.sort_custom(func(a: BackupUnit, b: BackupUnit) -> bool:
			return a.position.distance_squared_to(origin) < b.position.distance_squared_to(origin)
		)
		candidates = candidates.slice(0, 12)

	var total_mb := 0.0
	var total_stacks := 0
	var center := Vector2.ZERO
	var merged_positions: Array[Vector2] = []
	for c in candidates:
		total_mb += c.disk_mb
		total_stacks += c.stack_count
		center += c.position
		merged_positions.append(c.position)
		c.silent_remove()
		units.erase(c)

	center /= float(candidates.size())
	var kept_mb := maxf(4.0, total_mb * upgrades.get_zip_keep_ratio())
	var saved_mb := maxf(0.0, total_mb - kept_mb)

	var zip_unit := BackupUnit.new()
	zip_unit.configure(0, true, upgrades, total_stacks, kept_mb)
	zip_unit.position = _clamp_to_arena(center, zip_unit.radius + 10.0)
	zip_unit.spawn_flash = 1.0
	_register_unit(zip_unit)
	compressions_done += 1
	_update_telemetry_and_disk()
	zip_created.emit(zip_unit, merged_positions, saved_mb)
	return zip_unit


func execute_purge(_origin: Vector2) -> int:
	var candidates: Array[BackupUnit] = []
	for u in units:
		if not is_instance_valid(u) or not u.alive or u.is_host or u.is_zip:
			continue
		candidates.append(u)
	if candidates.is_empty():
		return 0

	candidates.sort_custom(func(a: BackupUnit, b: BackupUnit) -> bool:
		if a.generation != b.generation:
			return a.generation > b.generation
		return a.hp < b.hp
	)

	var limit := mini(upgrades.get_purge_max_count(), candidates.size())
	var positions: Array[Vector2] = []
	var freed_mb := 0.0
	for i in limit:
		var u := candidates[i]
		positions.append(u.position)
		freed_mb += u.disk_mb
		u.silent_remove()
		units.erase(u)

	var emp_radius := GameConstants.BASE_PURGE_EMP_RADIUS * sqrt(upgrades.get_payload_mult())
	var emp_damage := GameConstants.BASE_PURGE_EMP_DAMAGE * upgrades.get_payload_mult()
	purges_done += 1
	_update_telemetry_and_disk()
	purge_detonated.emit(positions, emp_radius, emp_damage, freed_mb)
	return limit


func recycle_unit(unit: BackupUnit) -> float:
	if unit == null or not is_instance_valid(unit) or not unit.alive or unit.is_host or unit.is_zip:
		return 0.0
	var freed := unit.disk_mb
	unit.silent_remove()
	units.erase(unit)
	_update_telemetry_and_disk()
	return freed


func manual_restore() -> bool:
	if current_host == null or not is_instance_valid(current_host) or not current_host.alive:
		return false
	var candidate := _pick_best_restore_target(current_host)
	if candidate == null:
		return false
	var from_pos := current_host.position
	var prev_gen := current_host.generation
	current_host.set_host(false)
	_activate_new_host(candidate, from_pos, true, prev_gen)
	return true


func apply_oom_crash() -> int:
	var victims: Array[BackupUnit] = []
	for u in units:
		if is_instance_valid(u) and u.alive and not u.is_host:
			victims.append(u)
	victims.sort_custom(func(a: BackupUnit, b: BackupUnit) -> bool:
		if a.is_zip != b.is_zip:
			return not a.is_zip
		return a.generation > b.generation
	)
	var kill_count := maxi(1, int(ceil(float(victims.size()) * 0.42))) if not victims.is_empty() else 0
	var killed := 0
	for i in mini(kill_count, victims.size()):
		var v := victims[i]
		glitch_nova_triggered.emit(v.position, 65.0, 12.0, GameConstants.COL_CRIMSON)
		v.silent_remove()
		units.erase(v)
		killed += 1
	if current_host != null and is_instance_valid(current_host) and current_host.alive:
		current_host.take_damage(current_host.max_hp * 0.35, true)
	_update_telemetry_and_disk()
	return killed


func refresh_all_unit_upgrades() -> void:
	for u in units:
		if is_instance_valid(u) and u.alive:
			u.refresh_modifiers(upgrades)
	_update_telemetry_and_disk()


func _pick_best_restore_target(exclude: BackupUnit) -> BackupUnit:
	var best: BackupUnit = null
	var best_score := -INF
	var origin := exclude.position if is_instance_valid(exclude) else Vector2.ZERO
	for u in units:
		if not is_instance_valid(u) or not u.alive or u == exclude:
			continue
		var gen_bonus := float(GameConstants.MAX_GENERATION - u.generation) * 140.0
		if u.is_zip:
			gen_bonus += 220.0
		var hp_bonus := (u.hp / maxf(1.0, u.max_hp)) * 75.0
		var dist_penalty := u.position.distance_to(origin) * 0.14
		var score := gen_bonus + hp_bonus - dist_penalty
		if score > best_score:
			best_score = score
			best = u
	return best


func _activate_new_host(target: BackupUnit, from_pos: Vector2, is_manual: bool, prev_gen: int) -> void:
	var cure := upgrades.get_restore_gen_cure()
	if cure > 0 and not target.is_zip and target.generation > 0:
		target.cure_generation(cure, upgrades)
	if upgrades.has_synergy("raid5_immortal"):
		target.hp = target.max_hp
	target.set_host(true)
	target.invuln_timer = maxf(target.invuln_timer, upgrades.get_restore_iframes())
	target.spawn_flash = 1.0
	current_host = target
	host_transfers += 1
	_update_telemetry_and_disk()
	host_changed.emit(target, from_pos, is_manual, prev_gen)


func _on_unit_died(unit: BackupUnit) -> void:
	var pos := unit.position
	var was_host := (unit == current_host)
	var prev_gen := unit.generation

	# 42.ZIP BOMB synergy or 42.zip class: huge blast + scatter volatile Gen 3 clones!
	if unit.is_zip and upgrades.has_zip_bomb():
		var pm := upgrades.get_payload_mult()
		glitch_nova_triggered.emit(pos, 220.0 * sqrt(pm), 120.0 * pm, GameConstants.COL_ZIP)
		for i in 5:
			spawn_free_clone_at(pos + Vector2.from_angle(float(i) * TAU / 5.0) * 32.0, 3)
	elif not unit.is_zip:
		var cfg := GameConstants.get_gen_data(unit.generation)
		var exp_rad := float(cfg["explode_radius"])
		var exp_dmg := float(cfg["explode_dmg"])
		if exp_rad <= 0.0 and upgrades.active_class_id == "corrupt_0xdead" and unit.generation >= 1:
			exp_rad = 86.0
			exp_dmg = 30.0
		if exp_rad > 0.0:
			var pm := upgrades.get_payload_mult()
			glitch_nova_triggered.emit(pos, exp_rad * sqrt(pm), exp_dmg * pm, Color(cfg["color"]))

	units.erase(unit)
	if is_instance_valid(unit):
		unit.queue_free()

	if was_host:
		current_host = null
		var next_host := _pick_best_restore_target(unit)
		if next_host != null:
			_activate_new_host(next_host, pos, false, prev_gen)
		else:
			_update_telemetry_and_disk()
			all_backups_lost.emit(pos)
			return

	_update_telemetry_and_disk()


func _on_auto_fork_requested(unit: BackupUnit) -> void:
	if not is_instance_valid(unit) or not unit.alive or unit.is_zip:
		return
	if unit.generation >= upgrades.get_max_auto_gen():
		return
	fork_from(unit, false)


func _on_unit_mutated(_unit: BackupUnit, new_gen: int) -> void:
	max_gen_reached = maxi(max_gen_reached, new_gen)
	_update_telemetry_and_disk()


func _update_telemetry_and_disk() -> void:
	var alive_n := get_alive_count()
	var logical_n := get_logical_backup_count()
	peak_swarm_count = maxi(peak_swarm_count, alive_n)
	peak_logical_backups = maxi(peak_logical_backups, logical_n)
	if disk != null:
		disk.recalculate(units, upgrades)


func _clamp_to_arena(pos: Vector2, margin: float) -> Vector2:
	if disk == null:
		return pos
	var half := disk.arena_half_size - Vector2(margin, margin)
	return Vector2(clampf(pos.x, -half.x, half.x), clampf(pos.y, -half.y, half.y))
