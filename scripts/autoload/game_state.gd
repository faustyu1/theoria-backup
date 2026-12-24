extends Node

const SAVE_PATH := "user://theoria_backup_save.cfg"

var best_time_sec: float = 0.0
var best_peak_swarm: int = 0
var best_total_backups: int = 0
var best_partition_idx: int = 0
var total_victories: int = 0
var muted: bool = false

# Meta-progression (v1.0)
var saved_bytes_kb: int = 0
var bios_levels: Dictionary = {}
var selected_class: String = "theoria_bak"
var unlocked_classes: Array[String] = ["theoria_bak"]
var discovered_logs: Array[String] = []
var unlocked_endings: Array[String] = []

signal mute_changed(is_muted: bool)
signal meta_changed


func _ready() -> void:
	_ensure_input_map()
	_load_save()


func _ensure_input_map() -> void:
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("move_up", [KEY_W, KEY_UP])
	_bind_keys("move_down", [KEY_S, KEY_DOWN])
	_bind_keys("backup", [KEY_SPACE])
	_bind_mouse("backup", MOUSE_BUTTON_LEFT)
	_bind_keys("compress", [KEY_Q])
	_bind_mouse("compress", MOUSE_BUTTON_RIGHT)
	_bind_keys("purge", [KEY_E, KEY_SHIFT])
	_bind_keys("restore", [KEY_R, KEY_TAB])
	_bind_keys("pause", [KEY_ESCAPE, KEY_P])


func _bind_keys(action: StringName, keys: Array[Key]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)


func _bind_mouse(action: StringName, btn: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = btn
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


func set_muted(value: bool) -> void:
	muted = value
	mute_changed.emit(muted)
	_save()


func toggle_mute() -> void:
	set_muted(not muted)


func get_bios_level(id: String) -> int:
	return int(bios_levels.get(id, 0))


func get_bios_cost(item: Dictionary) -> int:
	var lvl := get_bios_level(String(item["id"]))
	return int(item["cost_base"]) + lvl * int(item["cost_step"])


func buy_bios_upgrade(id: String) -> bool:
	for item_v in GameConstants.BIOS_UPGRADES:
		var item: Dictionary = item_v
		if String(item["id"]) != id:
			continue
		var lvl := get_bios_level(id)
		if lvl >= int(item["max_level"]):
			return false
		var cost := get_bios_cost(item)
		if saved_bytes_kb < cost:
			return false
		saved_bytes_kb -= cost
		bios_levels[id] = lvl + 1
		_save()
		meta_changed.emit()
		return true
	return false


func is_class_unlocked(class_id: String) -> bool:
	return class_id == "theoria_bak" or unlocked_classes.has(class_id)


func unlock_class(class_id: String) -> bool:
	if is_class_unlocked(class_id):
		return true
	var cfg := GameConstants.get_class_config(class_id)
	var cost := int(cfg["cost_kb"])
	if saved_bytes_kb < cost:
		return false
	saved_bytes_kb -= cost
	unlocked_classes.append(class_id)
	selected_class = class_id
	_save()
	meta_changed.emit()
	return true


func select_class(class_id: String) -> bool:
	if not is_class_unlocked(class_id):
		return false
	selected_class = class_id
	_save()
	meta_changed.emit()
	return true


func unlock_lore_log(log_id: String) -> bool:
	if discovered_logs.has(log_id):
		return false
	discovered_logs.append(log_id)
	_save()
	meta_changed.emit()
	return true


func unlock_next_lore_log() -> Dictionary:
	for item_v in GameConstants.LORE_LOGS:
		var item: Dictionary = item_v
		var lid := String(item["id"])
		if not discovered_logs.has(lid):
			discovered_logs.append(lid)
			_save()
			meta_changed.emit()
			return item
	return {}


func add_saved_bytes(amount: int) -> void:
	if amount <= 0:
		return
	saved_bytes_kb += amount
	_save()
	meta_changed.emit()


func record_run(stats: Dictionary, victory: bool, ending_code: String = "") -> int:
	best_time_sec = maxf(best_time_sec, float(stats.get("time_sec", 0.0)))
	best_peak_swarm = maxi(best_peak_swarm, int(stats.get("peak_swarm", 0)))
	best_total_backups = maxi(best_total_backups, int(stats.get("total_backups", 0)))
	best_partition_idx = maxi(best_partition_idx, int(stats.get("partition_idx", 0)))
	if victory:
		total_victories += 1
		if ending_code != "" and not unlocked_endings.has(ending_code):
			unlocked_endings.append(ending_code)

	# Compute Saved Bytes (KB) payout for BIOS meta-progression
	var base_kb := 18
	base_kb += int(stats.get("enemies_killed", 0)) * 3
	base_kb += int(stats.get("bosses_defeated", 0)) * 55
	base_kb += int(stats.get("shards_collected", 0)) * 25
	base_kb += int(stats.get("recycle_bonus_kb", 0))
	base_kb += int(float(stats.get("time_sec", 0.0)) * 0.35)
	if victory:
		base_kb += 120
	if selected_class == "corrupt_0xdead":
		base_kb = int(round(float(base_kb) * 1.4))

	saved_bytes_kb += base_kb
	_save()
	meta_changed.emit()
	return base_kb


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_time_sec = float(cfg.get_value("records", "best_time_sec", 0.0))
	best_peak_swarm = int(cfg.get_value("records", "best_peak_swarm", 0))
	best_total_backups = int(cfg.get_value("records", "best_total_backups", 0))
	best_partition_idx = int(cfg.get_value("records", "best_partition_idx", 0))
	total_victories = int(cfg.get_value("records", "total_victories", 0))
	muted = bool(cfg.get_value("settings", "muted", false))

	saved_bytes_kb = int(cfg.get_value("meta", "saved_bytes_kb", 0))
	selected_class = String(cfg.get_value("meta", "selected_class", "theoria_bak"))
	var saved_bios: Variant = cfg.get_value("meta", "bios_levels", {})
	if saved_bios is Dictionary:
		bios_levels = saved_bios
	unlocked_classes.clear()
	unlocked_classes.append("theoria_bak")
	var uc: Variant = cfg.get_value("meta", "unlocked_classes", ["theoria_bak"])
	if uc is Array:
		for x in uc:
			var s := String(x)
			if not unlocked_classes.has(s):
				unlocked_classes.append(s)
	if not is_class_unlocked(selected_class):
		selected_class = "theoria_bak"

	discovered_logs.clear()
	var dl: Variant = cfg.get_value("meta", "discovered_logs", [])
	if dl is Array:
		for x in dl:
			discovered_logs.append(String(x))

	unlocked_endings.clear()
	var ue: Variant = cfg.get_value("meta", "unlocked_endings", [])
	if ue is Array:
		for x in ue:
			unlocked_endings.append(String(x))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_time_sec", best_time_sec)
	cfg.set_value("records", "best_peak_swarm", best_peak_swarm)
	cfg.set_value("records", "best_total_backups", best_total_backups)
	cfg.set_value("records", "best_partition_idx", best_partition_idx)
	cfg.set_value("records", "total_victories", total_victories)
	cfg.set_value("settings", "muted", muted)

	cfg.set_value("meta", "saved_bytes_kb", saved_bytes_kb)
	cfg.set_value("meta", "selected_class", selected_class)
	cfg.set_value("meta", "bios_levels", bios_levels)
	cfg.set_value("meta", "unlocked_classes", unlocked_classes)
	cfg.set_value("meta", "discovered_logs", discovered_logs)
	cfg.set_value("meta", "unlocked_endings", unlocked_endings)
	cfg.save(SAVE_PATH)
