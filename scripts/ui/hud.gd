class_name GameHUD
extends Control

class DiskSegmentBar extends Control:
	var breakdown: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var quota_mb: float = 64.0
	var used_mb: float = 0.0
	var oom_active: bool = false
	var overclock: bool = false

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.03, 0.035, 0.07, 0.92))
		var colors := [
			GameConstants.COL_CYAN,
			GameConstants.COL_LIME,
			GameConstants.COL_YELLOW,
			GameConstants.COL_MAGENTA,
			GameConstants.COL_CRIMSON,
			GameConstants.COL_WHITE,
			GameConstants.COL_ZIP,
		]
		var x := 2.0
		var inner_w := maxf(1.0, size.x - 4.0)
		var inner_h := maxf(1.0, size.y - 4.0)
		var q := maxf(1.0, quota_mb)
		for i in mini(breakdown.size(), colors.size()):
			var w := (breakdown[i] / q) * inner_w
			if w > 0.5:
				var seg_w := minf(w, size.x - 2.0 - x)
				if seg_w > 0.0:
					draw_rect(Rect2(x, 2.0, seg_w, inner_h), colors[i])
					x += seg_w

		# 72% overclock threshold tick
		var oc_x := 2.0 + inner_w * 0.72
		draw_line(Vector2(oc_x, 0.0), Vector2(oc_x, size.y), Color(1.0, 0.75, 0.0, 0.75), 2.0)

		var border_col := GameConstants.COL_CRIMSON if oom_active else (GameConstants.COL_ORANGE if overclock else GameConstants.COL_CYAN)
		draw_rect(r, border_col, false, 2.0)

var _disk_bar: DiskSegmentBar
var _disk_lbl: Label
var _partition_lbl: Label
var _sync_bar: ProgressBar
var _sync_lbl: Label
var _swarm_lbl: Label
var _time_lbl: Label
var _oom_alert_lbl: Label
var _banner_lbl: Label
var _host_lbl: Label
var _host_hp_bar: ProgressBar
var _upgrades_lbl: Label
var _mute_btn: Button
var _boss_panel: PanelContainer
var _boss_lbl: Label
var _boss_hp_bar: ProgressBar
var terminal_chat: TerminalChat

var _cd_labels: Dictionary = {}
var _cd_panels: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layout()


func _build_layout() -> void:
	# Top HUD bar
	var top_panel := PanelContainer.new()
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.anchor_top = 0.0
	top_panel.anchor_bottom = 0.0
	top_panel.offset_left = 14
	top_panel.offset_right = -14
	top_panel.offset_top = 10
	top_panel.offset_bottom = 86
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(GameConstants.COL_CYAN))
	add_child(top_panel)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 18)
	top_panel.add_child(top_hb)

	# Left column: Partition + Sync progress
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(260, 0)
	left_vb.add_theme_constant_override("separation", 4)
	top_hb.add_child(left_vb)

	_partition_lbl = _make_label("PARTITION 0 // C:\\", 14, GameConstants.COL_CYAN)
	left_vb.add_child(_partition_lbl)

	_sync_bar = ProgressBar.new()
	_sync_bar.custom_minimum_size = Vector2(0, 14)
	_sync_bar.show_percentage = false
	_sync_bar.max_value = 100.0
	_style_progress_bar(_sync_bar, GameConstants.COL_LIME)
	left_vb.add_child(_sync_bar)

	_sync_lbl = _make_label("SYNC: 0 / 100", 12, Color(0.75, 0.95, 0.8))
	left_vb.add_child(_sync_lbl)

	# Center column: Segmented Disk Quota bar (Hero HUD element!)
	var mid_vb := VBoxContainer.new()
	mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_vb.add_theme_constant_override("separation", 4)
	top_hb.add_child(mid_vb)

	var disk_hdr := HBoxContainer.new()
	mid_vb.add_child(disk_hdr)

	_disk_lbl = _make_label("DISK: 10.0 / 64.0 MB (16%)", 14, GameConstants.COL_WHITE)
	_disk_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	disk_hdr.add_child(_disk_lbl)

	_oom_alert_lbl = _make_label("", 14, GameConstants.COL_CRIMSON)
	disk_hdr.add_child(_oom_alert_lbl)

	_disk_bar = DiskSegmentBar.new()
	_disk_bar.custom_minimum_size = Vector2(0, 22)
	_disk_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_vb.add_child(_disk_bar)

	var gen_hint := _make_label("G0 CYAN | G1 LIME | G2 YEL | G3 MAG | G4 RED | G5 GLITCH | .ZIP ICE", 10, Color(0.62, 0.72, 0.82))
	mid_vb.add_child(gen_hint)

	# Right column: Swarm count + Timer + Mute
	var right_vb := VBoxContainer.new()
	right_vb.custom_minimum_size = Vector2(215, 0)
	right_vb.add_theme_constant_override("separation", 3)
	top_hb.add_child(right_vb)

	var right_top := HBoxContainer.new()
	right_vb.add_child(right_top)

	_swarm_lbl = _make_label("BACKUPS: 1", 15, GameConstants.COL_LIME)
	_swarm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_top.add_child(_swarm_lbl)

	_mute_btn = Button.new()
	_mute_btn.custom_minimum_size = Vector2(72, 26)
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.add_theme_font_size_override("font_size", 11)
	var mst := StyleBoxFlat.new()
	mst.bg_color = Color(0.06, 0.07, 0.14, 0.95)
	mst.border_color = GameConstants.COL_MAGENTA
	mst.set_border_width_all(1)
	var msth := mst.duplicate()
	msth.bg_color = Color(0.28, 0.05, 0.22, 0.98)
	_mute_btn.add_theme_stylebox_override("normal", mst)
	_mute_btn.add_theme_stylebox_override("hover", msth)
	_mute_btn.add_theme_stylebox_override("pressed", msth)
	_mute_btn.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	_mute_btn.pressed.connect(_on_mute_pressed)
	_refresh_mute_label()
	right_top.add_child(_mute_btn)

	_time_lbl = _make_label("TIME: 00:00  |  SHARDS: 0", 12, Color(0.76, 0.84, 0.94))
	right_vb.add_child(_time_lbl)

	# Boss HP bar (visible only during Act Boss fights!)
	_boss_panel = PanelContainer.new()
	_boss_panel.visible = false
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.anchor_top = 0.0
	_boss_panel.anchor_bottom = 0.0
	_boss_panel.offset_left = -310
	_boss_panel.offset_right = 310
	_boss_panel.offset_top = 92
	_boss_panel.offset_bottom = 138
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_theme_stylebox_override("panel", _make_panel_style(GameConstants.COL_CRIMSON))
	add_child(_boss_panel)

	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(bvb)

	_boss_lbl = _make_label("BOSS // DEFRAG_BULLDOZER.EXE", 13, GameConstants.COL_CRIMSON)
	_boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bvb.add_child(_boss_lbl)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(0, 14)
	_boss_hp_bar.show_percentage = false
	_style_progress_bar(_boss_hp_bar, GameConstants.COL_CRIMSON)
	bvb.add_child(_boss_hp_bar)

	# Center dynamic alert banner
	_banner_lbl = _make_label("", 17, GameConstants.COL_CYAN)
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.anchor_left = 0.0
	_banner_lbl.anchor_right = 1.0
	_banner_lbl.anchor_top = 0.0
	_banner_lbl.anchor_bottom = 0.0
	_banner_lbl.offset_top = 142
	_banner_lbl.offset_bottom = 172
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_banner_lbl.add_theme_constant_override("outline_size", 4)
	add_child(_banner_lbl)

	# Live story Terminal Chat strip (just above bottom HUD bar)
	terminal_chat = TerminalChat.new()
	add_child(terminal_chat)

	# Bottom bar: Host Status + Ability Cooldowns + Upgrades
	var bot_hb := HBoxContainer.new()
	bot_hb.anchor_left = 0.0
	bot_hb.anchor_right = 1.0
	bot_hb.anchor_top = 1.0
	bot_hb.anchor_bottom = 1.0
	bot_hb.offset_left = 14
	bot_hb.offset_right = -14
	bot_hb.offset_top = -80
	bot_hb.offset_bottom = -12
	bot_hb.custom_minimum_size = Vector2(0, 68)
	bot_hb.add_theme_constant_override("separation", 10)
	bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_hb)

	# Host card
	var host_panel := PanelContainer.new()
	host_panel.custom_minimum_size = Vector2(215, 68)
	host_panel.size_flags_vertical = Control.SIZE_FILL
	host_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host_panel.add_theme_stylebox_override("panel", _make_panel_style(GameConstants.COL_CYAN))
	bot_hb.add_child(host_panel)

	var host_vb := VBoxContainer.new()
	host_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	host_vb.add_theme_constant_override("separation", 5)
	host_panel.add_child(host_vb)

	_host_lbl = _make_label("[HOST] GEN 0 // orig.bak", 13, GameConstants.COL_CYAN)
	host_vb.add_child(_host_lbl)

	_host_hp_bar = ProgressBar.new()
	_host_hp_bar.custom_minimum_size = Vector2(0, 16)
	_host_hp_bar.show_percentage = false
	_style_progress_bar(_host_hp_bar, GameConstants.COL_CYAN)
	host_vb.add_child(_host_hp_bar)

	# Ability slots
	var abilities := [
		{"id": "backup", "key": "SPACE / LMB", "name": "BACKUP", "col": GameConstants.COL_CYAN},
		{"id": "compress", "key": "Q / RMB", "name": ".ZIP COMPRESS", "col": GameConstants.COL_ZIP},
		{"id": "purge", "key": "E / SHIFT", "name": "PURGE EMP", "col": GameConstants.COL_MAGENTA},
		{"id": "restore", "key": "R / TAB", "name": "RESTORE", "col": GameConstants.COL_YELLOW},
	]
	for ab in abilities:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(134, 68)
		p.size_flags_vertical = Control.SIZE_FILL
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", _make_panel_style(ab["col"]))
		bot_hb.add_child(p)
		_cd_panels[ab["id"]] = p

		var avb := VBoxContainer.new()
		avb.alignment = BoxContainer.ALIGNMENT_CENTER
		avb.add_theme_constant_override("separation", 1)
		p.add_child(avb)

		var kl := _make_label("[%s]" % ab["key"], 10, ab["col"])
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		avb.add_child(kl)

		var nl := _make_label(ab["name"], 12, GameConstants.COL_WHITE)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		avb.add_child(nl)

		var cl := _make_label("READY", 11, GameConstants.COL_LIME)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		avb.add_child(cl)
		_cd_labels[ab["id"]] = cl

	# Active system patches readout (strictly clipped single-row height so it NEVER expands vertically!)
	var up_panel := PanelContainer.new()
	up_panel.custom_minimum_size = Vector2(160, 68)
	up_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_panel.size_flags_vertical = Control.SIZE_FILL
	up_panel.clip_contents = true
	up_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	up_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.35, 0.55, 0.80, 0.75)))
	bot_hb.add_child(up_panel)

	var up_vb := VBoxContainer.new()
	up_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	up_vb.add_theme_constant_override("separation", 2)
	up_panel.add_child(up_vb)

	var up_title := _make_label("ACTIVE PATCHES", 10, GameConstants.COL_CYAN)
	up_vb.add_child(up_title)

	_upgrades_lbl = _make_label("NONE — FILL SYNC TO MOUNT NEXT PARTITION", 12, Color(0.84, 0.92, 1.0))
	_upgrades_lbl.clip_text = true
	_upgrades_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	up_vb.add_child(_upgrades_lbl)


func update_state(data: Dictionary) -> void:
	var disk: DiskManager = data["disk"]
	var host: BackupUnit = data["host"]
	var usage_pct := int(round(disk.get_usage_ratio() * 100.0))

	_partition_lbl.text = disk.get_partition_label()
	var active_boss: BossUnit = data.get("boss", null)
	if active_boss != null and is_instance_valid(active_boss) and active_boss.alive:
		_boss_panel.visible = true
		var ph := "  [PHASE 2 // ENRAGED]" if active_boss.phase_2 else ""
		_boss_lbl.text = "BOSS // %s%s" % [active_boss.boss_title, ph]
		_boss_hp_bar.max_value = maxf(1.0, active_boss.max_hp)
		_boss_hp_bar.value = active_boss.hp
		_sync_bar.max_value = 100.0
		_sync_bar.value = 100.0
		_style_progress_bar(_sync_bar, GameConstants.COL_CRIMSON)
		_sync_lbl.text = "BOSS ACTIVE — DEFEAT TO ADVANCE!"
		_sync_lbl.add_theme_color_override("font_color", GameConstants.COL_CRIMSON)
	else:
		_boss_panel.visible = false
		if disk.final_wipe_active:
			_sync_bar.max_value = GameConstants.FINAL_WIPE_DURATION_SEC
			_sync_bar.value = GameConstants.FINAL_WIPE_DURATION_SEC - disk.final_wipe_timer
			_style_progress_bar(_sync_bar, GameConstants.COL_CRIMSON)
			_sync_lbl.text = "TOTAL FORMAT WIPE: %.1fs LEFT!" % maxf(0.0, disk.final_wipe_timer)
			_sync_lbl.add_theme_color_override("font_color", GameConstants.COL_CRIMSON)
		else:
			_sync_bar.max_value = maxf(1.0, disk.sync_target)
			_sync_bar.value = disk.sync_progress
			_style_progress_bar(_sync_bar, GameConstants.COL_LIME)
			_sync_lbl.text = "BOSS SUMMON: %.0f / %.0f" % [disk.sync_progress, disk.sync_target]
			_sync_lbl.add_theme_color_override("font_color", GameConstants.COL_LIME)

	_disk_lbl.text = "DISK: %.1f / %.0f MB (%d%%)" % [disk.used_mb, disk.quota_mb, usage_pct]
	_disk_bar.breakdown = disk.gen_mb_breakdown.duplicate()
	_disk_bar.quota_mb = disk.quota_mb
	_disk_bar.used_mb = disk.used_mb
	_disk_bar.oom_active = disk.oom_active
	_disk_bar.overclock = disk.is_overclock_zone()
	_disk_bar.queue_redraw()

	if disk.oom_active:
		_oom_alert_lbl.text = "!!! OOM CRASH IN %.1fs !!!" % maxf(0.0, disk.oom_timer)
		_oom_alert_lbl.add_theme_color_override("font_color", GameConstants.COL_CRIMSON)
	elif disk.is_overclock_zone():
		_oom_alert_lbl.text = "OVERCLOCK ZONE (+FIRE/SPD)"
		_oom_alert_lbl.add_theme_color_override("font_color", GameConstants.COL_ORANGE)
	else:
		_oom_alert_lbl.text = "DISK OK"
		_oom_alert_lbl.add_theme_color_override("font_color", GameConstants.COL_LIME)

	var alive_n := int(data["swarm_alive"])
	var logical_n := int(data["swarm_logical"])
	_swarm_lbl.text = "BACKUPS: %d" % logical_n if logical_n == alive_n else "BACKUPS: %d (%d NODES)" % [logical_n, alive_n]
	var elapsed := float(data["elapsed"])
	var mins := int(elapsed) / 60
	var secs := int(elapsed) % 60
	var shards := int(data.get("shards", 0))
	_time_lbl.text = "TIME: %02d:%02d  |  SHARDS: %d" % [mins, secs, shards]

	_banner_lbl.text = String(data["banner_text"])
	_banner_lbl.add_theme_color_override("font_color", data["banner_color"])

	if host != null and is_instance_valid(host) and host.alive:
		if host.is_zip:
			_host_lbl.text = "[HOST] ARCHIVE.ZIP (ARMORED)"
			_host_lbl.add_theme_color_override("font_color", GameConstants.COL_ZIP)
		else:
			var cfg := GameConstants.get_gen_data(host.generation)
			_host_lbl.text = "[HOST] GEN %d // %s" % [host.generation, String(cfg["tag"])]
			_host_lbl.add_theme_color_override("font_color", Color(cfg["color"]))
		_host_hp_bar.max_value = maxf(1.0, host.max_hp)
		_host_hp_bar.value = host.hp
		var hp_frac := host.hp / maxf(1.0, host.max_hp)
		_style_progress_bar(_host_hp_bar, GameConstants.COL_CYAN if hp_frac > 0.4 else GameConstants.COL_CRIMSON)
	else:
		_host_lbl.text = "[HOST] NO SIGNAL"
		_host_hp_bar.value = 0.0

	_update_cd("backup", float(data["backup_cd"]))
	_update_cd("compress", float(data["compress_cd"]))
	_update_cd("purge", float(data["purge_cd"]))
	_update_cd("restore", float(data["restore_cd"]))

	var tags: Array = data["upgrade_tags"]
	if tags.is_empty():
		_upgrades_lbl.text = "NONE — FILL SYNC TO MOUNT NEXT PARTITION"
	else:
		_upgrades_lbl.text = "  |  ".join(tags)


func _update_cd(id: String, cd: float) -> void:
	var lbl: Label = _cd_labels[id]
	var panel: PanelContainer = _cd_panels[id]
	if cd <= 0.01:
		lbl.text = "READY"
		lbl.add_theme_color_override("font_color", GameConstants.COL_LIME)
		panel.modulate = Color(1, 1, 1, 1)
	else:
		lbl.text = "%.1fs" % cd
		lbl.add_theme_color_override("font_color", GameConstants.COL_ORANGE)
		panel.modulate = Color(0.65, 0.65, 0.72, 0.85)


func _on_mute_pressed() -> void:
	if GameState:
		GameState.toggle_mute()
	_refresh_mute_label()


func _refresh_mute_label() -> void:
	var muted := GameState != null and GameState.muted
	_mute_btn.text = "SFX: OFF" if muted else "SFX: ON"


func _make_label(txt: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l


func _make_panel_style(border_col: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = GameConstants.COL_PANEL
	st.border_color = border_col
	st.set_border_width_all(2)
	st.set_content_margin_all(8)
	return st


func _style_progress_bar(bar: ProgressBar, fill_col: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.11, 0.95)
	bg.border_color = Color(fill_col.r, fill_col.g, fill_col.b, 0.5)
	bg.set_border_width_all(1)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
