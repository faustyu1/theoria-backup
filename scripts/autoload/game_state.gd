extends Node

const SAVE_PATH := "user://theoria_backup_save.cfg"

var best_time_sec: float = 0.0
var best_peak_swarm: int = 0
var best_total_backups: int = 0
var best_partition_idx: int = 0
var total_victories: int = 0
var muted: bool = false

signal mute_changed(is_muted: bool)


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


func record_run(stats: Dictionary, victory: bool) -> void:
	best_time_sec = maxf(best_time_sec, float(stats.get("time_sec", 0.0)))
	best_peak_swarm = maxi(best_peak_swarm, int(stats.get("peak_swarm", 0)))
	best_total_backups = maxi(best_total_backups, int(stats.get("total_backups", 0)))
	best_partition_idx = maxi(best_partition_idx, int(stats.get("partition_idx", 0)))
	if victory:
		total_victories += 1
	_save()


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


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_time_sec", best_time_sec)
	cfg.set_value("records", "best_peak_swarm", best_peak_swarm)
	cfg.set_value("records", "best_total_backups", best_total_backups)
	cfg.set_value("records", "best_partition_idx", best_partition_idx)
	cfg.set_value("records", "total_victories", total_victories)
	cfg.set_value("settings", "muted", muted)
	cfg.save(SAVE_PATH)
