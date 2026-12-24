class_name MainGame
extends Node2D

const SHADER_GLITCH := preload("res://shaders/glitch_post.gdshader")
const SHADER_DISK := preload("res://shaders/disk_grid.gdshader")

enum RunState { PLAYING, UPGRADE_PICK, PAUSED, VICTORY, GAME_OVER }

var run_state: RunState = RunState.PLAYING

var disk: DiskManager
var upgrades: UpgradeSystem
var swarm: SwarmManager
var story: StoryDirector
var vfx: GlitchVFX
var cam: CameraRig

# World containers
var _arena_bg: ColorRect
var _arena_mat: ShaderMaterial
var _hazards_layer: Node2D
var _units_layer: Node2D
var _enemies_layer: Node2D
var _projectiles_layer: Node2D

# Post-process
var _post_layer: CanvasLayer
var _post_mat: ShaderMaterial

# UI
var _ui_layer: CanvasLayer
var _hud: GameHUD
var _upgrade_modal: UpgradeModal
var _end_screen: EndScreen
var _pause_overlay: Control

# Active entities
var _enemies: Array[EnemyBase] = []
var _active_boss: BossUnit = null
var _bad_sectors: Array[BadSector] = []
var _sweeps: Array[FormatSweep] = []
var _projectiles: Array[DataProjectile] = []
var _checksum_orbs: Array[ChecksumOrb] = []
var _arena_events: Array[ArenaEventNode] = []

# Cooldowns
var _backup_cd: float = 0.0
var _compress_cd: float = 0.0
var _purge_cd: float = 0.0
var _restore_cd: float = 0.0

# Wave director & pacing
var _elapsed_time: float = 0.0
var _gc_spawn_timer: float = 2.4
var _av_spawn_timer: float = 11.0
var _sector_spawn_timer: float = 15.0
var _sweep_spawn_timer: float = 26.0
var _event_spawn_timer: float = 13.0
var _shard_spawn_timer: float = 9.0
var _enospc_sfx_cd: float = 0.0
var _shoot_sfx_cd: float = 0.0
var _auto_fork_sfx_cd: float = 0.0

# Visual glitch spikes & telemetry
var _glitch_spike: float = 0.0
var _invert_flash: float = 0.0
var _hitstop_timer: float = 0.0
var _enemies_killed: int = 0
var _sectors_cleansed: int = 0
var _bosses_defeated: int = 0
var _shards_collected: int = 0
var _recycle_bonus_kb: int = 0
var _banner_text: String = ""
var _banner_color: Color = GameConstants.COL_CYAN
var _banner_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_build_world()
	_build_post_process()
	_build_ui()
	start_new_run()


func _exit_tree() -> void:
	if AudioManager:
		AudioManager.stop_bgm()


func _build_world() -> void:
	_arena_bg = ColorRect.new()
	_arena_bg.z_index = -10
	_arena_mat = ShaderMaterial.new()
	_arena_mat.shader = SHADER_DISK
	_arena_bg.material = _arena_mat
	add_child(_arena_bg)

	_hazards_layer = Node2D.new()
	_hazards_layer.name = "HazardsLayer"
	add_child(_hazards_layer)

	_units_layer = Node2D.new()
	_units_layer.name = "UnitsLayer"
	add_child(_units_layer)

	_enemies_layer = Node2D.new()
	_enemies_layer.name = "EnemiesLayer"
	add_child(_enemies_layer)

	_projectiles_layer = Node2D.new()
	_projectiles_layer.name = "ProjectilesLayer"
	add_child(_projectiles_layer)

	vfx = GlitchVFX.new()
	add_child(vfx)

	cam = CameraRig.new()
	add_child(cam)

	disk = DiskManager.new()
	disk.boss_mode_enabled = true
	upgrades = UpgradeSystem.new()
	story = StoryDirector.new()
	swarm = SwarmManager.new()
	add_child(swarm)
	swarm.setup(_units_layer, disk, upgrades)

	# Wire core signals
	disk.oom_started.connect(_on_oom_started)
	disk.oom_cleared.connect(_on_oom_cleared)
	disk.oom_crash_triggered.connect(_on_oom_crash)
	disk.boss_ready.connect(_on_boss_ready)
	disk.partition_ready.connect(_on_partition_ready)
	disk.final_wipe_started.connect(_on_final_wipe_started)
	disk.victory_achieved.connect(_on_victory_achieved)

	upgrades.synergy_unlocked.connect(_on_synergy_unlocked)
	story.message_posted.connect(_on_story_message)

	swarm.host_changed.connect(_on_host_changed)
	swarm.backup_forked.connect(_on_backup_forked)
	swarm.disk_full_blocked.connect(_on_disk_full_blocked)
	swarm.zip_created.connect(_on_zip_created)
	swarm.purge_detonated.connect(_on_purge_detonated)
	swarm.glitch_nova_triggered.connect(_on_glitch_nova)
	swarm.all_backups_lost.connect(_on_all_backups_lost)


func _build_post_process() -> void:
	_post_layer = CanvasLayer.new()
	_post_layer.layer = 50
	add_child(_post_layer)

	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = SHADER_GLITCH
	rect.material = _post_mat
	_post_layer.add_child(rect)


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 60
	add_child(_ui_layer)

	_hud = GameHUD.new()
	_ui_layer.add_child(_hud)

	_upgrade_modal = UpgradeModal.new()
	_upgrade_modal.upgrade_selected.connect(_on_upgrade_selected)
	_ui_layer.add_child(_upgrade_modal)

	_end_screen = EndScreen.new()
	_end_screen.restart_requested.connect(start_new_run)
	_end_screen.endless_requested.connect(_on_endless_requested)
	_end_screen.menu_requested.connect(_on_menu_requested)
	_ui_layer.add_child(_end_screen)

	_build_pause_overlay()


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.visible = false
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.72)
	_pause_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var pause_panel := PanelContainer.new()
	pause_panel.custom_minimum_size = Vector2(360, 230)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.035, 0.075, 0.96)
	style.border_color = GameConstants.COL_CYAN
	style.set_border_width_all(2)
	style.set_content_margin_all(20)
	pause_panel.add_theme_stylebox_override("panel", style)
	center.add_child(pause_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_panel.add_child(vb)

	var lbl := Label.new()
	lbl.text = "// PROCESS SUSPENDED"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", GameConstants.COL_CYAN)
	vb.add_child(lbl)

	var btn_resume := _make_pause_btn("[ESC] ПРОДОЛЖИТЬ", GameConstants.COL_LIME)
	btn_resume.pressed.connect(func() -> void: _set_paused(false))
	vb.add_child(btn_resume)

	var btn_restart := _make_pause_btn("ПЕРЕЗАПУСТИТЬ ЗАБЕГ", GameConstants.COL_YELLOW)
	btn_restart.pressed.connect(func() -> void:
		_set_paused(false)
		start_new_run()
	)
	vb.add_child(btn_restart)

	var btn_menu := _make_pause_btn("В ГЛАВНОЕ МЕНЮ / BIOS", GameConstants.COL_MAGENTA)
	btn_menu.pressed.connect(_on_menu_requested)
	vb.add_child(btn_menu)


func _make_pause_btn(label_text: String, border_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 38)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.08, 0.14, 0.95)
	st.border_color = border_col
	st.set_border_width_all(2)
	var st_h := st.duplicate()
	st_h.bg_color = Color(border_col.r * 0.25, border_col.g * 0.25, border_col.b * 0.25, 0.98)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	btn.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	return btn


func start_new_run() -> void:
	_clear_dynamic_entities()
	var class_id := GameState.selected_class if GameState else "theoria_bak"
	var bios := GameState.bios_levels if GameState else {}
	upgrades.reset(class_id, bios)
	disk.reset(upgrades)
	disk.boss_mode_enabled = true
	swarm.reset()
	vfx.clear_all()
	if _hud and _hud.terminal_chat:
		_hud.terminal_chat.clear_chat()

	_elapsed_time = 0.0
	_backup_cd = 0.0
	_compress_cd = 0.0
	_purge_cd = 0.0
	_restore_cd = 0.0
	_gc_spawn_timer = 2.6
	_av_spawn_timer = 11.5
	_sector_spawn_timer = 15.0
	_sweep_spawn_timer = 26.0
	_event_spawn_timer = 14.0
	_shard_spawn_timer = 8.5
	_enemies_killed = 0
	_sectors_cleansed = 0
	_bosses_defeated = 0
	_shards_collected = 0
	_recycle_bonus_kb = 0
	_glitch_spike = 0.30
	_invert_flash = 0.0
	_hitstop_timer = 0.0

	run_state = RunState.PLAYING
	_upgrade_modal.visible = false
	_end_screen.visible = false
	_pause_overlay.visible = false

	var host := swarm.spawn_initial_host(Vector2.ZERO, class_id)
	for u in swarm.get_alive_units():
		if not u.fire_requested.is_connected(_on_unit_fire_requested):
			u.fire_requested.connect(_on_unit_fire_requested)
	_sync_arena_geometry()
	cam.snap_to(host.position)

	story.on_run_start(class_id)
	_show_banner("ACT I // C:\\TEMP — ЖМИ [SPACE / ЛКМ] ЧТОБЫ БЭКАПИТЬСЯ!", GameConstants.COL_CYAN, 3.2)
	if AudioManager:
		AudioManager.set_boss_bgm(false)
		AudioManager.start_bgm()
	queue_redraw()


func _clear_dynamic_entities() -> void:
	_active_boss = null
	for e in _enemies:
		if is_instance_valid(e):
			e.queue_free()
	_enemies.clear()
	for s in _bad_sectors:
		if is_instance_valid(s):
			s.queue_free()
	_bad_sectors.clear()
	for sw in _sweeps:
		if is_instance_valid(sw):
			sw.queue_free()
	_sweeps.clear()
	for p in _projectiles:
		if is_instance_valid(p):
			p.queue_free()
	_projectiles.clear()
	for orb in _checksum_orbs:
		if is_instance_valid(orb):
			orb.queue_free()
	_checksum_orbs.clear()
	for ev in _arena_events:
		if is_instance_valid(ev):
			ev.queue_free()
	_arena_events.clear()


func _sync_arena_geometry() -> void:
	var half := disk.arena_half_size
	_arena_bg.position = -half
	_arena_bg.size = half * 2.0
	_arena_mat.set_shader_parameter("arena_size", half * 2.0)
	var bg_col := disk.get_theme_bg()
	var acc_col := disk.get_theme_accent()
	_arena_mat.set_shader_parameter("theme_bg", Vector3(bg_col.r, bg_col.g, bg_col.b))
	_arena_mat.set_shader_parameter("theme_accent", Vector3(acc_col.r, acc_col.g, acc_col.b))
	var zoom_by_part := [0.98, 0.88, 0.80, 0.74]
	cam.target_zoom = zoom_by_part[mini(disk.partition_idx, zoom_by_part.size() - 1)]
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if run_state == RunState.PLAYING:
			_set_paused(true)
		elif run_state == RunState.PAUSED:
			_set_paused(false)
		return

	if run_state == RunState.UPGRADE_PICK and event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_1:
			_upgrade_modal.pick_index(0)
		elif k == KEY_2:
			_upgrade_modal.pick_index(1)
		elif k == KEY_3:
			_upgrade_modal.pick_index(2)
		elif k == KEY_4:
			_upgrade_modal.pick_index(3)


func _set_paused(paused: bool) -> void:
	if paused and run_state == RunState.PLAYING:
		run_state = RunState.PAUSED
		_pause_overlay.visible = true
	elif not paused and run_state == RunState.PAUSED:
		run_state = RunState.PLAYING
		_pause_overlay.visible = false


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_update_shaders(dt)

	if run_state != RunState.PLAYING:
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= dt
		cam.step(dt, disk.arena_half_size)
		return

	_elapsed_time += dt
	_backup_cd = maxf(0.0, _backup_cd - dt)
	_compress_cd = maxf(0.0, _compress_cd - dt)
	_purge_cd = maxf(0.0, _purge_cd - dt)
	_restore_cd = maxf(0.0, _restore_cd - dt)
	_enospc_sfx_cd = maxf(0.0, _enospc_sfx_cd - dt)
	_shoot_sfx_cd = maxf(0.0, _shoot_sfx_cd - dt)
	_auto_fork_sfx_cd = maxf(0.0, _auto_fork_sfx_cd - dt)
	_banner_timer = maxf(0.0, _banner_timer - dt)

	_handle_player_actions()
	_step_wave_director(dt)
	_step_entities(dt)
	_step_disk_and_sync(dt)
	story.tick(dt, swarm.get_high_gen_ratio(), swarm.get_alive_count())
	if _hud and _hud.terminal_chat:
		_hud.terminal_chat.step(dt)
	vfx.step(dt)

	if swarm.current_host != null and is_instance_valid(swarm.current_host):
		cam.target_pos = swarm.current_host.position
	cam.step(dt, disk.arena_half_size)

	_refresh_hud()
	queue_redraw()


func _handle_player_actions() -> void:
	if swarm.current_host == null or not is_instance_valid(swarm.current_host) or not swarm.current_host.alive:
		return
	var host := swarm.current_host
	var mouse_world := get_global_mouse_position()
	var aim_dir := (mouse_world - host.position).normalized()
	if aim_dir.length_squared() < 0.01:
		aim_dir = Vector2.RIGHT

	var hovered_ui := get_viewport().gui_get_hovered_control()
	var mouse_blocked := hovered_ui != null and hovered_ui is Button

	var backup_pressed := Input.is_key_pressed(KEY_SPACE) or (Input.is_action_pressed("backup") and not mouse_blocked)
	if backup_pressed and _backup_cd <= 0.0:
		var created := swarm.fork_from(host, true, aim_dir)
		if not created.is_empty():
			_backup_cd = upgrades.get_backup_cooldown()
			host.impulse_velocity -= aim_dir * 75.0
			cam.add_trauma(0.14)
			_glitch_spike = maxf(_glitch_spike, 0.22)
		else:
			_backup_cd = 0.16

	var compress_pressed := Input.is_action_just_pressed("compress") and not (mouse_blocked and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	if compress_pressed and _compress_cd <= 0.0:
		var zip_u := swarm.execute_compress(host.position)
		if zip_u != null:
			_compress_cd = upgrades.get_compress_cooldown()
		else:
			vfx.add_text(host.position, "NEED 2+ BACKUPS FOR .ZIP", GameConstants.COL_YELLOW, 0.75)

	if Input.is_action_just_pressed("purge") and _purge_cd <= 0.0:
		var count := swarm.execute_purge(host.position)
		if count > 0:
			_purge_cd = GameConstants.BASE_PURGE_CD
		else:
			vfx.add_text(host.position, "NO CLONES TO PURGE", GameConstants.COL_YELLOW, 0.75)

	if Input.is_action_just_pressed("restore") and _restore_cd <= 0.0:
		if swarm.manual_restore():
			_restore_cd = GameConstants.BASE_RESTORE_CD
		else:
			vfx.add_text(host.position, "NO OTHER BACKUP!", GameConstants.COL_CRIMSON, 0.75)


func _step_wave_director(delta: float) -> void:
	var difficulty := _get_difficulty()
	var boss_damp := 0.55 if disk.boss_active else 1.0

	_gc_spawn_timer -= delta * boss_damp
	if _gc_spawn_timer <= 0.0:
		var max_enemies := 14 + int(difficulty * 4.5)
		if _enemies.size() < max_enemies:
			var batch := 1 + (1 if difficulty > 2.2 and _rng.randf() < 0.45 else 0)
			for _i in batch:
				_spawn_gc(difficulty)
		_gc_spawn_timer = maxf(0.95, 2.8 - difficulty * 0.22)

	if _elapsed_time > 9.5 or disk.partition_idx >= 1:
		_av_spawn_timer -= delta * boss_damp
		if _av_spawn_timer <= 0.0:
			if _enemies.size() < 22 + int(difficulty * 3.0):
				_spawn_antivirus(difficulty)
			_av_spawn_timer = maxf(3.5, 8.4 - difficulty * 0.52)

	if _elapsed_time > 13.0 or disk.partition_idx >= 1:
		_sector_spawn_timer -= delta
		if _sector_spawn_timer <= 0.0:
			if _bad_sectors.size() < 4 + disk.partition_idx * 2:
				_spawn_bad_sector(difficulty)
			_sector_spawn_timer = maxf(5.2, 11.0 - difficulty * 0.5)

	if not disk.boss_active and (_elapsed_time > 24.0 or disk.partition_idx >= 1):
		_sweep_spawn_timer -= delta
		if _sweep_spawn_timer <= 0.0:
			_spawn_format_sweep(difficulty)
			_sweep_spawn_timer = maxf(14.0, 24.0 - difficulty * 1.1)

	# Interactive Arena Events (Swap Gate / Recycle Bin)
	_event_spawn_timer -= delta
	if _event_spawn_timer <= 0.0:
		if _arena_events.size() < 3:
			var kind := ArenaEventNode.Kind.PAGEFILE_NODE if _rng.randf() < 0.55 else ArenaEventNode.Kind.RECYCLE_BIN
			_spawn_arena_event(kind)
		_event_spawn_timer = 19.0

	# Memory Shard spawns (for Lore Logs & Ending B!)
	_shard_spawn_timer -= delta
	if _shard_spawn_timer <= 0.0:
		_spawn_arena_event(ArenaEventNode.Kind.MEMORY_SHARD)
		_shard_spawn_timer = 28.0


func _get_difficulty() -> float:
	return float(disk.partition_idx) * 1.35 + float(disk.endless_tier) * 1.6 + _elapsed_time / 44.0


func _random_edge_pos() -> Vector2:
	var half := disk.arena_half_size - Vector2(28.0, 28.0)
	var side := _rng.randi_range(0, 3)
	match side:
		0:
			return Vector2(-half.x, _rng.randf_range(-half.y, half.y))
		1:
			return Vector2(half.x, _rng.randf_range(-half.y, half.y))
		2:
			return Vector2(_rng.randf_range(-half.x, half.x), -half.y)
		_:
			return Vector2(_rng.randf_range(-half.x, half.x), half.y)


func _random_interior_pos() -> Vector2:
	var half := disk.arena_half_size - Vector2(125.0, 110.0)
	var pos := Vector2(_rng.randf_range(-half.x, half.x), _rng.randf_range(-half.y, half.y))
	if swarm.current_host != null and is_instance_valid(swarm.current_host):
		if pos.distance_to(swarm.current_host.position) < 165.0:
			pos = -pos * 0.65
	return pos


func _spawn_gc(difficulty: float, custom_pos: Vector2 = Vector2.INF, is_ghost: bool = false) -> void:
	var gc := EnemyGC.new()
	gc.configure(difficulty)
	if is_ghost:
		gc.color = GameConstants.COL_CYAN
		gc.speed *= 1.15
	gc.position = _random_edge_pos() if custom_pos == Vector2.INF else custom_pos
	gc.died.connect(_on_enemy_died)
	_enemies_layer.add_child(gc)
	_enemies.append(gc)
	vfx.add_ring(gc.position, 6.0, 34.0, gc.color, 0.28, 2.0)


func _spawn_antivirus(difficulty: float) -> void:
	var av := EnemyAntivirus.new()
	av.configure(difficulty)
	av.position = _random_edge_pos()
	av.died.connect(_on_enemy_died)
	av.quarantine_detonated.connect(_on_av_quarantine_detonated)
	_enemies_layer.add_child(av)
	_enemies.append(av)
	vfx.add_ring(av.position, 8.0, 48.0, GameConstants.COL_CRIMSON, 0.35, 2.5)


func _spawn_bad_sector(difficulty: float) -> void:
	var pos := _random_interior_pos()
	var bs := BadSector.new()
	bs.configure(pos, difficulty)
	bs.cleansed.connect(_on_sector_cleansed)
	_hazards_layer.add_child(bs)
	_bad_sectors.append(bs)
	vfx.add_text(pos, "BAD_SECTOR DETECTED", GameConstants.COL_MAGENTA, 1.0)


func _spawn_format_sweep(difficulty: float) -> void:
	var sw := FormatSweep.new()
	var is_horiz := _rng.randf() < 0.55
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	sw.configure(disk.arena_half_size, is_horiz, dir, difficulty)
	sw.sweep_started.connect(func() -> void:
		cam.add_trauma(0.32)
		_glitch_spike = maxf(_glitch_spike, 0.42)
	)
	sw.sweep_finished.connect(func(s: FormatSweep) -> void:
		_sweeps.erase(s)
	)
	_hazards_layer.add_child(sw)
	_sweeps.append(sw)
	_show_banner("WARNING: FORMAT C: /Q SWEEP INBOUND!", GameConstants.COL_CRIMSON, 2.4)
	if AudioManager:
		AudioManager.play("format_siren", -6.0, 1.0)


func _spawn_arena_event(kind: ArenaEventNode.Kind, custom_pos: Vector2 = Vector2.INF) -> void:
	var ev := ArenaEventNode.new()
	var pos := _random_interior_pos() if custom_pos == Vector2.INF else custom_pos
	ev.configure(kind, pos)
	ev.memory_shard_collected.connect(_on_memory_shard_collected)
	ev.pagefile_captured.connect(_on_pagefile_captured)
	ev.recycle_fed.connect(_on_recycle_fed)
	_hazards_layer.add_child(ev)
	_arena_events.append(ev)
	match kind:
		ArenaEventNode.Kind.MEMORY_SHARD:
			vfx.add_text(pos, "MEMORY SHARD DETECTED!", GameConstants.COL_GOLD, 1.1)
		ArenaEventNode.Kind.PAGEFILE_NODE:
			vfx.add_text(pos, "SWAP GATE OPENED!", GameConstants.COL_LIME, 1.0)
		ArenaEventNode.Kind.RECYCLE_BIN:
			vfx.add_text(pos, "RECYCLE_BIN SPAWNED (FEED GEN 3+)", GameConstants.COL_VIOLET, 1.1)


func _step_entities(delta: float) -> void:
	var input_vec := Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	)
	var mouse_world := get_global_mouse_position()
	var alive_units := swarm.get_alive_units()
	var host_pos := swarm.current_host.position if (swarm.current_host != null and is_instance_valid(swarm.current_host)) else Vector2.ZERO
	var in_overclock := disk.is_overclock_zone()
	var enemy_dt := delta * (0.65 if upgrades.is_swap_overdrive_active(disk.get_usage_ratio()) else 1.0)

	for u in alive_units:
		if not is_instance_valid(u) or not u.alive:
			continue
		u.step_unit(delta, input_vec, mouse_world, host_pos, alive_units, _enemies, _bad_sectors, disk.arena_half_size, upgrades, in_overclock)

	# Step enemies (including active Act Boss!)
	for i in range(_enemies.size() - 1, -1, -1):
		var e := _enemies[i]
		if not is_instance_valid(e) or not e.alive:
			_enemies.remove_at(i)
			continue
		e.step_enemy(enemy_dt, alive_units, disk.arena_half_size)

	# Step bad sectors
	for i in range(_bad_sectors.size() - 1, -1, -1):
		var bs := _bad_sectors[i]
		if not is_instance_valid(bs) or not bs.alive:
			_bad_sectors.remove_at(i)
			continue
		bs.step_sector(delta, alive_units, upgrades)

	# Step format sweeps
	for i in range(_sweeps.size() - 1, -1, -1):
		var sw := _sweeps[i]
		if not is_instance_valid(sw) or not sw.alive:
			_sweeps.remove_at(i)
			continue
		sw.step_sweep(delta, alive_units)

	# Step Checksum Orbs
	var magnet_r := upgrades.get_magnet_radius()
	for i in range(_checksum_orbs.size() - 1, -1, -1):
		var orb := _checksum_orbs[i]
		if not is_instance_valid(orb) or not orb.alive:
			_checksum_orbs.remove_at(i)
			continue
		if orb.step_orb(delta, swarm.current_host, magnet_r):
			_checksum_orbs.remove_at(i)

	# Step Arena Events
	for i in range(_arena_events.size() - 1, -1, -1):
		var ev := _arena_events[i]
		if not is_instance_valid(ev) or not ev.alive:
			_arena_events.remove_at(i)
			continue
		ev.step_event(delta, swarm.current_host, swarm, magnet_r)

	# Step projectiles (player & boss bolts)
	for i in range(_projectiles.size() - 1, -1, -1):
		var p := _projectiles[i]
		if not is_instance_valid(p) or not p.alive:
			if is_instance_valid(p):
				p.queue_free()
			_projectiles.remove_at(i)
			continue
		p.step(delta, disk.arena_half_size)
		if not p.alive:
			p.queue_free()
			_projectiles.remove_at(i)
			continue
		if p.from_player:
			for e in _enemies:
				if not is_instance_valid(e) or not e.alive or p.has_hit(e):
					continue
				var hit_r := p.radius + e.radius
				if p.position.distance_squared_to(e.position) <= hit_r * hit_r:
					p.mark_hit(e)
					e.take_damage(p.damage, p.velocity, 125.0)
					vfx.add_burst(p.position, p.color, 4, 140.0)
					if AudioManager and _shoot_sfx_cd <= 0.0:
						AudioManager.play("enemy_hit", -14.0, _rng.randf_range(0.9, 1.25))
						_shoot_sfx_cd = 0.06
					if not p.alive:
						break
			if p.alive and p.pierce >= 1:
				for bs in _bad_sectors:
					if not is_instance_valid(bs) or not bs.alive or p.has_hit(bs):
						continue
					var rect := Rect2(bs.position - bs.half_size, bs.half_size * 2.0)
					if rect.has_point(p.position):
						p.mark_hit(bs)
						bs.take_cleanse_damage(p.damage * 0.65)
						vfx.add_burst(p.position, GameConstants.COL_CYAN, 5, 130.0)
						break
		else:
			# Boss enemy bolt hitting player backups
			for u in alive_units:
				if not is_instance_valid(u) or not u.alive or p.has_hit(u):
					continue
				var hit_r := p.radius + u.radius
				if p.position.distance_squared_to(u.position) <= hit_r * hit_r:
					p.mark_hit(u)
					u.take_damage(p.damage * (0.55 if u.is_zip else 1.0))
					vfx.add_burst(p.position, p.color, 4, 140.0)
					break


func _step_disk_and_sync(delta: float) -> void:
	var logical_n := swarm.get_logical_backup_count()
	story.on_swarm_milestone(logical_n)
	var sync_rate := 1.4 + minf(float(logical_n) * 0.42, 16.0)
	disk.add_sync(sync_rate * delta, upgrades)

	var events := disk.tick(delta)
	if bool(events["oom_beep"]) and AudioManager:
		AudioManager.play("oom_beep", -8.0, 1.0 + (1.0 - disk.oom_timer / GameConstants.OOM_DURATION_SEC) * 0.4)
		_glitch_spike = maxf(_glitch_spike, 0.30)

	if AudioManager:
		var intensity := maxf(disk.get_usage_ratio(), 1.0 if disk.boss_active else 0.0)
		AudioManager.set_bgm_intensity(intensity)


func _update_shaders(delta: float) -> void:
	_glitch_spike = maxf(0.0, _glitch_spike - delta * 1.45)
	_invert_flash = maxf(0.0, _invert_flash - delta * 6.5)

	var host_gen := 0
	if swarm != null and swarm.current_host != null and is_instance_valid(swarm.current_host) and not swarm.current_host.is_zip:
		host_gen = swarm.current_host.generation

	var base_glitch := 0.025 + float(host_gen) * 0.048
	var usage := 0.0 if disk == null else disk.get_usage_ratio()
	var oom_danger := 0.0
	if disk != null and run_state == RunState.PLAYING:
		if disk.oom_active:
			oom_danger = 0.65 + 0.35 * (1.0 - clampf(disk.oom_timer / GameConstants.OOM_DURATION_SEC, 0.0, 1.0))
		elif usage > 0.80:
			oom_danger = (usage - 0.80) * 1.4

	if run_state == RunState.GAME_OVER or run_state == RunState.VICTORY:
		_glitch_spike = minf(_glitch_spike, 0.25)
		_invert_flash = 0.0

	var total_glitch := clampf(base_glitch + _glitch_spike + oom_danger * 0.30, 0.02, 1.15)
	var t_now := Time.get_ticks_msec() * 0.001

	_post_mat.set_shader_parameter("time_sec", t_now)
	_post_mat.set_shader_parameter("glitch_intensity", total_glitch)
	_post_mat.set_shader_parameter("rgb_shift", 0.0008 + float(host_gen) * 0.0009 + _glitch_spike * 0.0065)
	_post_mat.set_shader_parameter("oom_danger", clampf(oom_danger, 0.0, 1.0))
	_post_mat.set_shader_parameter("invert_flash", _invert_flash)

	_arena_mat.set_shader_parameter("time_sec", t_now)
	_arena_mat.set_shader_parameter("disk_usage", usage)
	_arena_mat.set_shader_parameter("glitch_level", clampf(total_glitch * 0.7, 0.0, 1.0))


func _refresh_hud() -> void:
	if _hud == null:
		return
	_hud.update_state({
		"disk": disk,
		"boss": _active_boss,
		"swarm_alive": swarm.get_alive_count(),
		"swarm_logical": swarm.get_logical_backup_count(),
		"host": swarm.current_host,
		"backup_cd": _backup_cd,
		"backup_cd_max": upgrades.get_backup_cooldown(),
		"compress_cd": _compress_cd,
		"compress_cd_max": upgrades.get_compress_cooldown(),
		"purge_cd": _purge_cd,
		"purge_cd_max": GameConstants.BASE_PURGE_CD,
		"restore_cd": _restore_cd,
		"restore_cd_max": GameConstants.BASE_RESTORE_CD,
		"elapsed": _elapsed_time,
		"shards": _shards_collected,
		"banner_text": _banner_text if _banner_timer > 0.0 else "",
		"banner_color": _banner_color,
		"upgrade_tags": upgrades.get_summary_tags(),
		"total_backups": swarm.total_backups_created,
	})


func _show_banner(text: String, col: Color, dur: float = 2.5) -> void:
	_banner_text = text
	_banner_color = col
	_banner_timer = dur


func _damage_enemies_in_radius(pos: Vector2, rad: float, damage: float, cleanse_sectors: bool = false) -> void:
	for e in _enemies:
		if not is_instance_valid(e) or not e.alive:
			continue
		var d := pos.distance_to(e.position)
		if d <= rad + e.radius:
			var push := (e.position - pos).normalized()
			e.take_damage(damage, push, 260.0)
	if cleanse_sectors:
		for bs in _bad_sectors:
			if not is_instance_valid(bs) or not bs.alive:
				continue
			if pos.distance_to(bs.position) <= rad + bs.half_size.x:
				bs.take_cleanse_damage(damage * 1.15)


func _evaluate_ending() -> String:
	var host := swarm.current_host
	var host_gen := 0 if (host == null or not is_instance_valid(host) or host.is_zip) else host.generation
	# Ending C (Unhinged Glitch Fork Bomb): 2+ OOM crashes OR corrupt_0xDEAD class AND finishing at Gen 4-5
	if host_gen >= 4 and (disk.oom_crashes_survived >= 2 or upgrades.active_class_id == "corrupt_0xdead"):
		return "C"
	# Ending B (True Self): 3+ Memory Shards collected AND clean Gen 0-1 host
	if _shards_collected >= 3 and host_gen <= 1:
		return "B"
	return "A"


# --- Signal callbacks ---

func _on_story_message(speaker: String, text: String, col: Color) -> void:
	if _hud and _hud.terminal_chat:
		_hud.terminal_chat.push_message(speaker, text, col)
	if AudioManager:
		AudioManager.play("chat_blip", -16.0, _rng.randf_range(0.9, 1.15))


func _on_synergy_unlocked(syn: Dictionary) -> void:
	story.on_synergy_unlocked(syn)
	_show_banner("★ KERNEL SYNERGY UNLOCKED: %s!" % String(syn["code"]), Color(syn["accent"]), 3.5)
	cam.add_trauma(0.40)
	_glitch_spike = 0.55
	if AudioManager:
		AudioManager.play("synergy", -4.0, 1.0)


func _on_boss_ready(_part_idx: int, boss_id: String, boss_name: String) -> void:
	var boss := BossUnit.new()
	boss.configure_boss(boss_id, boss_name, _get_difficulty())
	boss.position = Vector2(0.0, -disk.arena_half_size.y + 95.0)
	boss.died.connect(_on_boss_died)
	boss.boss_quarantine.connect(_on_av_quarantine_detonated)
	boss.boss_bolt_fired.connect(_on_boss_bolt_fired)
	boss.boss_spawn_minion.connect(func(pos: Vector2, is_ghost: bool) -> void:
		_spawn_gc(_get_difficulty(), pos, is_ghost)
	)
	boss.boss_request_sweep.connect(func() -> void:
		_spawn_format_sweep(_get_difficulty())
	)
	boss.boss_quota_throttle.connect(func(mult: float) -> void:
		disk.quota_throttle_mult = mult
		disk.recalculate(swarm.units, upgrades)
		_show_banner("WARDEN PHASE 2: КВОТА ДИСКА УРЕЗАНА НА 24%!", GameConstants.COL_CRIMSON, 3.0)
		cam.add_trauma(0.45)
	)
	_enemies_layer.add_child(boss)
	_enemies.append(boss)
	_active_boss = boss

	vfx.add_ring(boss.position, 20.0, 260.0, boss.color, 0.55, 4.5)
	cam.add_trauma(0.55)
	_glitch_spike = 0.72
	_show_banner("WARNING // BOSS DETECTED: %s" % boss_name, GameConstants.COL_CRIMSON, 3.4)
	story.on_boss_spawned(boss_id)
	if AudioManager:
		AudioManager.set_boss_bgm(true)
		AudioManager.play("boss_spawn", -3.5, 1.0)


func _on_boss_bolt_fired(origin: Vector2, dir: Vector2, speed: float, dmg: float, col: Color) -> void:
	if _projectiles.size() > 280:
		return
	var p := DataProjectile.new()
	p.configure(origin, dir, speed, dmg, col, 0, false)
	_projectiles_layer.add_child(p)
	_projectiles.append(p)


func _on_boss_died(enemy: EnemyBase) -> void:
	var boss := enemy as BossUnit
	var bid := boss.boss_id if boss != null else ""
	_bosses_defeated += 1
	_enemies_killed += 1
	_active_boss = null
	_enemies.erase(enemy)

	vfx.add_ring(enemy.position, 15.0, 320.0, enemy.color, 0.65, 5.0)
	vfx.add_burst(enemy.position, enemy.color, 36, 340.0)
	_spawn_checksum_orb(enemy.position + Vector2(-24, 0))
	_spawn_checksum_orb(enemy.position + Vector2(24, 0))
	if is_instance_valid(enemy):
		enemy.queue_free()

	cam.add_trauma(0.65)
	_glitch_spike = 0.80
	_invert_flash = 0.55
	story.on_boss_defeated(bid)
	if AudioManager:
		AudioManager.set_boss_bgm(false)
		AudioManager.play("victory", -5.0, 1.05)

	disk.on_boss_defeated()


func _on_memory_shard_collected(ev: ArenaEventNode) -> void:
	_shards_collected += 1
	_arena_events.erase(ev)
	disk.add_sync(25.0, upgrades)
	vfx.add_ring(ev.position, 10.0, 120.0, GameConstants.COL_GOLD, 0.45, 3.0)
	vfx.add_burst(ev.position, GameConstants.COL_GOLD, 18, 220.0)
	var unlocked := GameState.unlock_next_lore_log() if GameState else {}
	if not unlocked.is_empty():
		story.on_lore_decrypted(unlocked)
		vfx.add_text(ev.position, "DECRYPTED: %s (+25 SYNC)" % String(unlocked["title"]), GameConstants.COL_GOLD, 1.4)
	else:
		vfx.add_text(ev.position, "MEMORY SHARD +25 SYNC +25 KB", GameConstants.COL_GOLD, 1.1)
	if AudioManager:
		AudioManager.play("shard", -5.0, 1.0)


func _on_pagefile_captured(ev: ArenaEventNode) -> void:
	_arena_events.erase(ev)
	disk.add_sync(35.0, upgrades)
	_damage_enemies_in_radius(ev.position, 220.0, 65.0, true)
	if swarm.current_host != null and is_instance_valid(swarm.current_host):
		swarm.current_host.hp = minf(swarm.current_host.max_hp, swarm.current_host.hp + 30.0)
	vfx.add_ring(ev.position, 15.0, 220.0, GameConstants.COL_LIME, 0.45, 3.8)
	vfx.add_text(ev.position, "SWAP GATE CAPTURED! +35 SYNC & EMP", GameConstants.COL_LIME, 1.2)
	cam.add_trauma(0.32)
	if AudioManager:
		AudioManager.play("upgrade", -6.0, 1.15)


func _on_recycle_fed(ev: ArenaEventNode, kb_gained: int, jackpot: bool) -> void:
	_recycle_bonus_kb += kb_gained
	vfx.add_burst(ev.position, GameConstants.COL_VIOLET, 10, 180.0)
	if jackpot:
		_arena_events.erase(ev)
		disk.add_sync(45.0, upgrades)
		vfx.add_ring(ev.position, 12.0, 180.0, GameConstants.COL_VIOLET, 0.45, 3.5)
		vfx.add_text(ev.position, "RECYCLE JACKPOT! +72 KB & +45 SYNC", GameConstants.COL_GOLD, 1.3)
		if AudioManager:
			AudioManager.play("synergy", -6.0, 1.1)
	else:
		vfx.add_text(ev.position, "RECYCLED +%d KB" % kb_gained, GameConstants.COL_VIOLET, 0.8)
		if AudioManager:
			AudioManager.play("shard", -10.0, 0.95)


func _on_unit_fire_requested(origin: Vector2, dir: Vector2, damage: float, speed: float, color: Color, pierce: int) -> void:
	if _projectiles.size() > 240:
		return
	var p := DataProjectile.new()
	p.configure(origin, dir, speed, damage, color, pierce, true)
	_projectiles_layer.add_child(p)
	_projectiles.append(p)
	if AudioManager and _shoot_sfx_cd <= 0.0:
		AudioManager.play("shoot", -18.0, _rng.randf_range(0.88, 1.32))
		_shoot_sfx_cd = 0.075


func _on_backup_forked(parent: BackupUnit, child: BackupUnit, is_manual: bool) -> void:
	if not child.fire_requested.is_connected(_on_unit_fire_requested):
		child.fire_requested.connect(_on_unit_fire_requested)
	vfx.add_tether(parent.position, child.position, child.color, 0.55 if is_manual else 0.35, 3.0 if is_manual else 1.8)
	vfx.add_burst(child.position, child.color, 9 if is_manual else 4, 175.0)
	if is_manual:
		vfx.add_ring(child.position, 4.0, 38.0, child.color, 0.25, 2.2)
		var tag := "x%d STACK!" % child.stack_count if child.stack_count > 1 else "+1 Gen%d" % child.generation
		vfx.add_text(child.position, tag, child.color, 0.65)
		if AudioManager:
			AudioManager.play("backup", -6.5, 0.92 + float(child.generation) * 0.09 + _rng.randf_range(-0.04, 0.04))
	else:
		if _rng.randf() < 0.20:
			var gcfg := GameConstants.get_gen_data(child.generation)
			vfx.add_text(child.position, "bak%s" % String(gcfg["tag"]), child.color, 0.55)
		if AudioManager and _auto_fork_sfx_cd <= 0.0:
			AudioManager.play("auto_fork", -16.0, 0.95 + float(child.generation) * 0.12)
			_auto_fork_sfx_cd = 0.09


func _on_disk_full_blocked(pos: Vector2) -> void:
	vfx.add_text(pos, "ENOSPC: DISK FULL! [Q] ZIP / [E] PURGE", GameConstants.COL_CRIMSON, 0.85)
	_glitch_spike = maxf(_glitch_spike, 0.35)
	cam.add_trauma(0.18)
	if AudioManager and _enospc_sfx_cd <= 0.0:
		AudioManager.play("enospc", -7.0, 1.0)
		_enospc_sfx_cd = 0.22


func _on_zip_created(zip_unit: BackupUnit, merged_positions: Array[Vector2], saved_mb: float) -> void:
	story.on_first_zip()
	if not zip_unit.fire_requested.is_connected(_on_unit_fire_requested):
		zip_unit.fire_requested.connect(_on_unit_fire_requested)
	for mp in merged_positions:
		vfx.add_tether(mp, zip_unit.position, GameConstants.COL_ZIP, 0.45, 2.4, false)
	vfx.add_ring(zip_unit.position, 145.0, 18.0, GameConstants.COL_ZIP, 0.28, 3.2)
	vfx.add_ring(zip_unit.position, 14.0, 130.0, GameConstants.COL_CYAN, 0.35, 2.5)
	vfx.add_burst(zip_unit.position, GameConstants.COL_ZIP, 18, 240.0)
	vfx.add_text(zip_unit.position, "COMPRESSED .ZIP (-%.1f MB)" % saved_mb, GameConstants.COL_ZIP, 1.15)
	_damage_enemies_in_radius(zip_unit.position, 135.0, 32.0, true)
	cam.add_trauma(0.32)
	_glitch_spike = maxf(_glitch_spike, 0.35)
	_hitstop_timer = 0.035
	if AudioManager:
		AudioManager.play("compress", -5.0, 1.0)


func _on_purge_detonated(positions: Array[Vector2], emp_radius: float, emp_damage: float, freed_mb: float) -> void:
	for pos in positions:
		vfx.add_ring(pos, 8.0, emp_radius, GameConstants.COL_MAGENTA, 0.38, 3.4)
		vfx.add_burst(pos, GameConstants.COL_MAGENTA, 14, 280.0)
		_damage_enemies_in_radius(pos, emp_radius, emp_damage, true)
	if not positions.is_empty():
		vfx.add_text(positions[0], "PURGE EMP (-%.1f MB)" % freed_mb, GameConstants.COL_MAGENTA, 1.05)
	cam.add_trauma(0.40)
	_glitch_spike = maxf(_glitch_spike, 0.48)
	_invert_flash = 0.38
	_hitstop_timer = 0.04
	if AudioManager:
		AudioManager.play("purge", -4.5, 1.0)


func _on_glitch_nova(pos: Vector2, rad: float, damage: float, col: Color) -> void:
	vfx.add_ring(pos, 6.0, rad, col, 0.32, 2.8)
	vfx.add_burst(pos, col, 14, 250.0)
	_damage_enemies_in_radius(pos, rad, damage, false)


func _on_host_changed(new_host: BackupUnit, from_pos: Vector2, is_manual: bool, _prev_gen: int) -> void:
	if not is_manual:
		story.on_first_restore()
	vfx.add_tether(from_pos, new_host.position, GameConstants.COL_CYAN, 0.72, 4.2, true)
	vfx.add_tether(from_pos + Vector2(4, -4), new_host.position, GameConstants.COL_MAGENTA, 0.65, 2.2, true)
	vfx.add_ring(new_host.position, 10.0, 95.0, GameConstants.COL_CYAN, 0.42, 3.0)
	vfx.add_burst(new_host.position, GameConstants.COL_CYAN, 18, 240.0)
	var label := "SWAP -> %s" % ("ZIP" if new_host.is_zip else "Gen%d" % new_host.generation) if is_manual else "RESTORED -> %s!" % ("ZIP" if new_host.is_zip else "Gen%d" % new_host.generation)
	vfx.add_text(new_host.position, label, GameConstants.COL_WHITE, 1.2)

	var emp_r := upgrades.get_restore_emp_radius()
	if emp_r > 0.0:
		vfx.add_ring(new_host.position, 12.0, emp_r, GameConstants.COL_YELLOW, 0.38, 3.5)
		_damage_enemies_in_radius(new_host.position, emp_r, 52.0, true)

	cam.add_trauma(0.45 if not is_manual else 0.24)
	_glitch_spike = maxf(_glitch_spike, 0.72 if not is_manual else 0.38)
	_invert_flash = 0.72 if not is_manual else 0.30
	_hitstop_timer = 0.085 if not is_manual else 0.03
	if not is_manual:
		_show_banner("HOST KILLED — RESTORED FROM %s!" % ("ARCHIVE.ZIP" if new_host.is_zip else "GEN %d BACKUP" % new_host.generation), GameConstants.COL_YELLOW, 2.0)
	if AudioManager:
		AudioManager.play("restore", -4.5, 1.0 if not is_manual else 1.18)


func _on_all_backups_lost(last_pos: Vector2) -> void:
	vfx.add_burst(last_pos, GameConstants.COL_CRIMSON, 36, 320.0)
	cam.add_trauma(0.85)
	_glitch_spike = 0.25
	_invert_flash = 0.0
	run_state = RunState.GAME_OVER
	var stats := _collect_stats()
	var kb := GameState.record_run(stats, false, "") if GameState else 0
	if AudioManager:
		AudioManager.stop_bgm()
		AudioManager.play("game_over", -4.0, 1.0)
	_end_screen.show_screen(false, stats, "", kb)


func _on_enemy_died(enemy: EnemyBase) -> void:
	_enemies_killed += 1
	disk.add_sync(enemy.sync_reward, upgrades)
	vfx.add_burst(enemy.position, enemy.color, 14, 220.0)
	vfx.add_ring(enemy.position, 6.0, 42.0, enemy.color, 0.25, 2.2)
	vfx.add_text(enemy.position, "+%.0f SYNC" % enemy.sync_reward, GameConstants.COL_LIME, 0.7)
	if enemy.enemy_type == "antivirus":
		_spawn_checksum_orb(enemy.position)
	# BOTNET://WORM synergy turns slain cleaners into Gen 3 ally clones!
	if upgrades.has_synergy("botnet_worm"):
		var infected := swarm.spawn_free_clone_at(enemy.position, 3)
		if infected != null and not infected.fire_requested.is_connected(_on_unit_fire_requested):
			infected.fire_requested.connect(_on_unit_fire_requested)
	_enemies.erase(enemy)
	if is_instance_valid(enemy):
		enemy.queue_free()
	if AudioManager:
		AudioManager.play("enemy_die", -9.0, _rng.randf_range(0.85, 1.2))


func _spawn_checksum_orb(pos: Vector2) -> void:
	var orb := ChecksumOrb.new()
	orb.configure(pos)
	orb.collected.connect(_on_checksum_orb_collected)
	_hazards_layer.add_child(orb)
	_checksum_orbs.append(orb)


func _on_checksum_orb_collected(orb: ChecksumOrb) -> void:
	if swarm.current_host != null and is_instance_valid(swarm.current_host) and swarm.current_host.alive:
		var host := swarm.current_host
		var cured := false
		if not host.is_zip and host.generation > 0:
			host.cure_generation(1, upgrades)
			cured = true
		host.hp = minf(host.max_hp, host.hp + host.max_hp * 0.28)
		disk.add_sync(12.0, upgrades)
		vfx.add_ring(host.position, 8.0, 72.0, GameConstants.COL_CYAN, 0.35, 2.5)
		vfx.add_text(orb.position, "CHECKSUM VERIFIED! -1 GEN & HEAL" if cured else "CHECKSUM HEAL +12 SYNC", GameConstants.COL_CYAN, 1.05)
		if AudioManager:
			AudioManager.play("upgrade", -9.0, 1.25)


func _on_av_quarantine_detonated(pos: Vector2, rad: float, _dmg: float) -> void:
	vfx.add_ring(pos, 10.0, rad, GameConstants.COL_CRIMSON, 0.35, 3.8)
	vfx.add_burst(pos, GameConstants.COL_CRIMSON, 18, 250.0)
	cam.add_trauma(0.32)
	_glitch_spike = maxf(_glitch_spike, 0.36)
	if AudioManager:
		AudioManager.play("purge", -8.0, 1.35)


func _on_sector_cleansed(bs: BadSector) -> void:
	_sectors_cleansed += 1
	disk.add_sync(16.0, upgrades)
	vfx.add_burst(bs.position, GameConstants.COL_CYAN, 16, 220.0)
	vfx.add_text(bs.position, "SECTOR CLEANSED +16 SYNC", GameConstants.COL_CYAN, 1.0)
	_spawn_checksum_orb(bs.position)
	_bad_sectors.erase(bs)


func _on_oom_started() -> void:
	story.on_first_oom()
	_show_banner("DISK FULL (OOM)! ЖМИ [Q] .ZIP ИЛИ [E] PURGE!", GameConstants.COL_CRIMSON, 2.8)
	cam.add_trauma(0.28)
	_glitch_spike = maxf(_glitch_spike, 0.55)
	if AudioManager:
		AudioManager.play("oom_beep", -5.0, 1.0)


func _on_oom_cleared() -> void:
	_show_banner("DISK PRESSURE RELIEVED — OOM AVERTED", GameConstants.COL_LIME, 1.6)


func _on_oom_crash() -> void:
	var killed := swarm.apply_oom_crash()
	cam.add_trauma(0.65)
	_glitch_spike = 0.85
	_invert_flash = 0.55
	_show_banner("OOM KERNEL PANIC! -%d BACKUPS TERMINATED!" % killed, GameConstants.COL_CRIMSON, 2.6)
	if AudioManager:
		AudioManager.play("purge", -3.0, 0.65)


func _on_partition_ready(_next_idx: int) -> void:
	run_state = RunState.UPGRADE_PICK
	var choices := upgrades.roll_choices()
	var next_label := "CLOUD TIER +%d" % (disk.endless_tier + 1) if disk.endless_mode else String(GameConstants.PARTITIONS[mini(_next_idx, GameConstants.PARTITIONS.size() - 1)]["label"])
	_upgrade_modal.open_choices(choices, next_label)
	if AudioManager:
		AudioManager.play("upgrade", -5.5, 1.0)


func _on_upgrade_selected(upgrade_id: String) -> void:
	upgrades.apply_upgrade(upgrade_id)
	disk.expand_partition(upgrades)
	swarm.refresh_all_unit_upgrades()
	_sync_arena_geometry()
	run_state = RunState.PLAYING
	_glitch_spike = 0.40
	cam.add_trauma(0.28)
	story.on_partition_mounted(disk.partition_idx)
	_show_banner("MOUNTED %s [%.0f MB]!" % [disk.get_partition_label(), disk.quota_mb], GameConstants.COL_LIME, 2.8)
	if swarm.current_host != null and is_instance_valid(swarm.current_host):
		vfx.add_ring(swarm.current_host.position, 15.0, 260.0, GameConstants.COL_LIME, 0.5, 4.0)
	_spawn_arena_event(ArenaEventNode.Kind.MEMORY_SHARD)


func _on_final_wipe_started() -> void:
	_sweep_spawn_timer = 1.2
	_glitch_spike = 0.75
	cam.add_trauma(0.55)
	_show_banner("CRITICAL: TOTAL FORMAT WIPE!", GameConstants.COL_CRIMSON, 4.0)
	if AudioManager:
		AudioManager.play("format_siren", -3.5, 0.85)


func _on_victory_achieved() -> void:
	run_state = RunState.VICTORY
	var ending_code := _evaluate_ending()
	var stats := _collect_stats()
	var kb := GameState.record_run(stats, true, ending_code) if GameState else 0
	if AudioManager:
		AudioManager.set_boss_bgm(false)
		AudioManager.play("victory", -4.0, 1.0)
	_end_screen.show_screen(true, stats, ending_code, kb)


func _on_endless_requested() -> void:
	_end_screen.visible = false
	disk.enter_endless(upgrades)
	_sync_arena_geometry()
	run_state = RunState.PLAYING
	_show_banner("CLOUD SINGULARITY — ENDLESS MODE ENGAGED!", GameConstants.COL_CYAN, 3.0)
	if AudioManager:
		AudioManager.start_bgm()


func _on_menu_requested() -> void:
	if AudioManager:
		AudioManager.stop_bgm()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _collect_stats() -> Dictionary:
	return {
		"time_sec": _elapsed_time,
		"total_backups": swarm.total_backups_created,
		"peak_swarm": swarm.peak_logical_backups,
		"host_transfers": swarm.host_transfers,
		"compressions": swarm.compressions_done,
		"purges": swarm.purges_done,
		"max_gen": swarm.max_gen_reached,
		"enemies_killed": _enemies_killed,
		"sectors_cleansed": _sectors_cleansed,
		"bosses_defeated": _bosses_defeated,
		"shards_collected": _shards_collected,
		"oom_crashes": disk.oom_crashes_survived,
		"recycle_bonus_kb": _recycle_bonus_kb,
		"partition_idx": disk.partition_idx,
		"partition_label": disk.get_partition_label(),
	}


func _draw() -> void:
	if disk == null:
		return
	var half := disk.arena_half_size
	var rect := Rect2(-half, half * 2.0)
	var border_col := GameConstants.COL_CRIMSON if (disk.oom_active or disk.boss_active) else (GameConstants.COL_MAGENTA if disk.is_overclock_zone() else disk.get_theme_accent())
	draw_rect(rect, border_col, false, 4.0)
	draw_rect(rect.grow(8.0), Color(border_col.r, border_col.g, border_col.b, 0.25), false, 2.0)

	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(-half.x + 14.0, -half.y + 22.0), disk.get_partition_label(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(border_col.r, border_col.g, border_col.b, 0.78))
		draw_string(font, Vector2(half.x - 165.0, half.y - 12.0), "QUOTA: %.0f MB" % disk.quota_mb, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(border_col.r, border_col.g, border_col.b, 0.78))
