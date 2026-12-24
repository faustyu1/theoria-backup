class_name DiskManager
extends RefCounted

signal oom_started
signal oom_cleared
signal oom_crash_triggered
signal boss_ready(partition_idx: int, boss_id: String, boss_name: String)
signal partition_ready(next_partition_idx: int)
signal final_wipe_started
signal victory_achieved

var partition_idx: int = 0
var base_quota_mb: float = 64.0
var quota_mb: float = 64.0
var quota_throttle_mult: float = 1.0 # Reduced temporarily by WARDEN boss Phase 2
var used_mb: float = 0.0
var gen_mb_breakdown: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

var oom_active: bool = false
var oom_timer: float = GameConstants.OOM_DURATION_SEC
var oom_crashes_survived: int = 0
var _oom_beep_accum: float = 0.0

var sync_progress: float = 0.0
var sync_target: float = 100.0
var boss_mode_enabled: bool = false # Set true by MainGame for Act Boss flow
var boss_active: bool = false
var _pending_partition_prompt: bool = false

var final_wipe_active: bool = false
var final_wipe_timer: float = GameConstants.FINAL_WIPE_DURATION_SEC
var endless_mode: bool = false
var endless_tier: int = 0

var arena_half_size: Vector2 = Vector2(640.0, 430.0)


func reset(upgrades: UpgradeSystem = null) -> void:
	partition_idx = 0
	endless_mode = false
	endless_tier = 0
	final_wipe_active = false
	final_wipe_timer = GameConstants.FINAL_WIPE_DURATION_SEC
	boss_active = false
	quota_throttle_mult = 1.0
	_pending_partition_prompt = false
	oom_active = false
	oom_timer = GameConstants.OOM_DURATION_SEC
	oom_crashes_survived = 0
	_oom_beep_accum = 0.0
	sync_progress = 0.0
	_apply_partition_config(0, upgrades)


func _apply_partition_config(idx: int, upgrades: UpgradeSystem) -> void:
	var clamped := mini(idx, GameConstants.PARTITIONS.size() - 1)
	var cfg: Dictionary = GameConstants.PARTITIONS[clamped]
	if endless_mode:
		base_quota_mb = float(cfg["quota_mb"]) * pow(1.45, float(endless_tier))
		sync_target = float(cfg["sync_target"]) * pow(1.35, float(endless_tier))
		arena_half_size = Vector2(cfg["arena_half"]) + Vector2(60.0, 40.0) * minf(float(endless_tier), 4.0)
	else:
		base_quota_mb = float(cfg["quota_mb"])
		sync_target = float(cfg["sync_target"])
		arena_half_size = Vector2(cfg["arena_half"])
	sync_quota_from_upgrades(upgrades)


func sync_quota_from_upgrades(upgrades: UpgradeSystem) -> void:
	var mult := 1.0 if upgrades == null else upgrades.get_quota_multiplier()
	quota_mb = maxf(24.0, base_quota_mb * mult * quota_throttle_mult)


func get_partition_cfg() -> Dictionary:
	return GameConstants.PARTITIONS[mini(partition_idx, GameConstants.PARTITIONS.size() - 1)]


func get_partition_label() -> String:
	if endless_mode:
		return "CLOUD://SINGULARITY +%d" % endless_tier
	return String(get_partition_cfg()["label"])


func get_partition_short_name() -> String:
	if endless_mode:
		return "CLOUD+%d" % endless_tier
	return String(get_partition_cfg()["name"])


func get_theme_bg() -> Color:
	return Color(get_partition_cfg()["theme_bg"])


func get_theme_accent() -> Color:
	return Color(get_partition_cfg()["theme_accent"])


func recalculate(units: Array, upgrades: UpgradeSystem = null) -> void:
	sync_quota_from_upgrades(upgrades)
	for i in gen_mb_breakdown.size():
		gen_mb_breakdown[i] = 0.0
	var total := 0.0
	for u in units:
		if not is_instance_valid(u) or not u.alive:
			continue
		var w: float = u.disk_mb
		total += w
		if u.is_zip:
			gen_mb_breakdown[6] += w
		else:
			gen_mb_breakdown[clampi(u.generation, 0, GameConstants.MAX_GENERATION)] += w
	used_mb = total
	_evaluate_oom_state()


func _evaluate_oom_state() -> void:
	if used_mb >= quota_mb * 0.995:
		if not oom_active:
			oom_active = true
			oom_timer = GameConstants.OOM_DURATION_SEC
			_oom_beep_accum = 0.0
			oom_started.emit()
	else:
		if oom_active:
			oom_active = false
			oom_timer = GameConstants.OOM_DURATION_SEC
			oom_cleared.emit()


func can_allocate(mb: float) -> bool:
	return (used_mb + mb) <= quota_mb * 1.005


func get_usage_ratio() -> float:
	if quota_mb <= 0.01:
		return 1.0
	return clampf(used_mb / quota_mb, 0.0, 1.0)


func is_overclock_zone() -> bool:
	return get_usage_ratio() >= 0.72


func add_sync(amount: float, upgrades: UpgradeSystem = null) -> void:
	if final_wipe_active or _pending_partition_prompt or boss_active:
		return
	var mult := 1.0 if upgrades == null else upgrades.get_sync_multiplier()
	sync_progress += amount * mult
	if sync_progress >= sync_target:
		sync_progress = sync_target
		if boss_mode_enabled:
			boss_active = true
			var cfg := get_partition_cfg()
			var b_id := String(cfg["boss_id"])
			var b_name := String(cfg["boss_name"])
			if endless_mode:
				var cycle: Dictionary = GameConstants.PARTITIONS[endless_tier % GameConstants.PARTITIONS.size()]
				b_id = String(cycle["boss_id"])
				b_name = String(cycle["boss_name"]) + " MK.%d" % (endless_tier + 1)
			boss_ready.emit(partition_idx, b_id, b_name)
		else:
			if not endless_mode and partition_idx >= GameConstants.PARTITIONS.size() - 1:
				final_wipe_active = true
				final_wipe_timer = GameConstants.FINAL_WIPE_DURATION_SEC
				final_wipe_started.emit()
			else:
				_pending_partition_prompt = true
				partition_ready.emit(partition_idx + 1)


func on_boss_defeated() -> void:
	boss_active = false
	quota_throttle_mult = 1.0
	if not endless_mode and partition_idx >= GameConstants.PARTITIONS.size() - 1:
		victory_achieved.emit()
	else:
		_pending_partition_prompt = true
		partition_ready.emit(partition_idx + 1)


func expand_partition(upgrades: UpgradeSystem = null) -> void:
	_pending_partition_prompt = false
	boss_active = false
	quota_throttle_mult = 1.0
	sync_progress = 0.0
	if endless_mode:
		endless_tier += 1
	else:
		partition_idx = mini(partition_idx + 1, GameConstants.PARTITIONS.size() - 1)
	_apply_partition_config(partition_idx, upgrades)
	_evaluate_oom_state()


func enter_endless(upgrades: UpgradeSystem = null) -> void:
	final_wipe_active = false
	boss_active = false
	quota_throttle_mult = 1.0
	endless_mode = true
	endless_tier = 1
	sync_progress = 0.0
	_pending_partition_prompt = false
	_apply_partition_config(partition_idx, upgrades)
	_evaluate_oom_state()


func tick(delta: float) -> Dictionary:
	var events := {"oom_beep": false}
	if oom_active:
		oom_timer -= delta
		_oom_beep_accum += delta
		var beep_period := 0.35 if oom_timer < 2.2 else 0.75
		if _oom_beep_accum >= beep_period:
			_oom_beep_accum = 0.0
			events["oom_beep"] = true
		if oom_timer <= 0.0:
			oom_timer = GameConstants.OOM_DURATION_SEC
			oom_crashes_survived += 1
			oom_crash_triggered.emit()

	if final_wipe_active:
		final_wipe_timer -= delta
		if final_wipe_timer <= 0.0:
			final_wipe_active = false
			victory_achieved.emit()

	return events
