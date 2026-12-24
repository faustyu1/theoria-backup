class_name MainMenu
extends Control

const SHADER_GLITCH := preload("res://shaders/glitch_post.gdshader")

var _post_mat: ShaderMaterial
var _title_lbl: Label
var _title_ghost_r: Label
var _title_ghost_c: Label
var _mute_btn: Button
var _meta_lbl: Label
var _class_desc_lbl: Label
var _class_btns: Dictionary = {}
var _bios_modal: BiosModal
var _archive_modal: ArchiveModal

var _nodes: Array[Dictionary] = []
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_init_bg_swarm()
	_build_post_fx()
	_build_ui()
	_refresh_meta_ui()


func _init_bg_swarm() -> void:
	var cols := [
		GameConstants.COL_CYAN,
		GameConstants.COL_LIME,
		GameConstants.COL_YELLOW,
		GameConstants.COL_MAGENTA,
		GameConstants.COL_CRIMSON,
	]
	for i in 26:
		_nodes.append({
			"pos": Vector2(_rng.randf_range(60, 1220), _rng.randf_range(60, 660)),
			"vel": Vector2.from_angle(_rng.randf_range(0, TAU)) * _rng.randf_range(35, 95),
			"gen": i % 5,
			"col": cols[i % 5],
			"size": 18.0 - float(i % 5) * 1.8,
		})


func _build_ui() -> void:
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 60
	add_child(ui_layer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 580)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.028, 0.032, 0.07, 0.92)
	st.border_color = GameConstants.COL_CYAN
	st.set_border_width_all(2)
	st.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)

	var badge := Label.new()
	badge.text = "[ RECURSIVE GLITCHCORE SURVIVAL // v1.0 — 4 ACTS, 4 BOSSES, 3 ENDINGS ]"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", GameConstants.COL_MAGENTA)
	vb.add_child(badge)

	var title_holder := Control.new()
	title_holder.custom_minimum_size = Vector2(0, 58)
	vb.add_child(title_holder)

	_title_ghost_r = _make_title_label(GameConstants.COL_MAGENTA)
	_title_ghost_r.modulate.a = 0.65
	title_holder.add_child(_title_ghost_r)

	_title_ghost_c = _make_title_label(GameConstants.COL_CYAN)
	_title_ghost_c.modulate.a = 0.65
	title_holder.add_child(_title_ghost_c)

	_title_lbl = _make_title_label(GameConstants.COL_WHITE)
	title_holder.add_child(_title_lbl)

	var sub := Label.new()
	sub.text = "Ты — забытый бэкап сознания THEORIA. Плоди копии, побеждай боссов SYS://WARDEN,\nоткрывай синергии ядра, расшифровывай память и выбери одну из 3 концовок."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.80, 0.90, 0.98))
	vb.add_child(sub)

	# Starter File Class Selector
	var cls_box := PanelContainer.new()
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.04, 0.05, 0.11, 0.94)
	cst.border_color = Color(1.0, 0.0, 0.67, 0.45)
	cst.set_border_width_all(1)
	cst.set_content_margin_all(10)
	cls_box.add_theme_stylebox_override("panel", cst)
	vb.add_child(cls_box)

	var cls_vb := VBoxContainer.new()
	cls_vb.add_theme_constant_override("separation", 6)
	cls_box.add_child(cls_vb)

	var cls_hb := HBoxContainer.new()
	cls_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cls_hb.add_theme_constant_override("separation", 8)
	cls_vb.add_child(cls_hb)

	for c_v in GameConstants.STARTER_CLASSES:
		var c: Dictionary = c_v
		var cid := String(c["id"])
		var b := _make_menu_btn(String(c["name"]), Color(c["color"]), 170, 34, 13)
		b.pressed.connect(func() -> void: _on_class_clicked(cid))
		cls_hb.add_child(b)
		_class_btns[cid] = b

	_class_desc_lbl = Label.new()
	_class_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_class_desc_lbl.add_theme_font_size_override("font_size", 12)
	_class_desc_lbl.add_theme_color_override("font_color", Color(0.85, 0.93, 1.0))
	cls_vb.add_child(_class_desc_lbl)

	# Controls cheat-sheet
	var info_panel := PanelContainer.new()
	var ist := StyleBoxFlat.new()
	ist.bg_color = Color(0.045, 0.052, 0.11, 0.92)
	ist.border_color = Color(0.0, 0.96, 1.0, 0.45)
	ist.set_border_width_all(1)
	ist.set_content_margin_all(12)
	info_panel.add_theme_stylebox_override("panel", ist)
	vb.add_child(info_panel)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 4)
	info_panel.add_child(grid)

	var rows := [
		["[WASD / Стрелки]", "Движение активного [HOST]"],
		["[SPACE / ЛКМ] (зажми!)", "HARD BACKUP — плоди копии себя"],
		["[Q / ПКМ]", ".ZIP COMPRESS — сжать рой в танк (-60% MB)"],
		["[E / SHIFT]", "PURGE EMP — сжечь глючные копии и взорвать врагов"],
		["[R / TAB]", "RESTORE — прыгнуть в лучший живой бэкап"],
		["[СОБЫТИЯ & БОССЫ]", "Собирай MEMORY SHARDS, бей боссов актов, не сдохни от OOM!"],
	]
	for r in rows:
		var k := Label.new()
		k.text = r[0]
		k.add_theme_font_size_override("font_size", 12)
		k.add_theme_color_override("font_color", GameConstants.COL_CYAN)
		grid.add_child(k)

		var v := Label.new()
		v.text = r[1]
		v.add_theme_font_size_override("font_size", 12)
		v.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
		grid.add_child(v)

	# Meta status bar
	_meta_lbl = Label.new()
	_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_meta_lbl.add_theme_font_size_override("font_size", 13)
	_meta_lbl.add_theme_color_override("font_color", GameConstants.COL_GOLD)
	vb.add_child(_meta_lbl)

	# Buttons row
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var play_btn := _make_menu_btn(">>> INITIATE BACKUP <<<", GameConstants.COL_LIME, 250, 46, 15)
	play_btn.pressed.connect(_on_play_pressed)
	btn_row.add_child(play_btn)

	var bios_btn := _make_menu_btn("BIOS SETUP", GameConstants.COL_CYAN, 145, 46, 14)
	bios_btn.pressed.connect(func() -> void: _bios_modal.open_modal())
	btn_row.add_child(bios_btn)

	var arch_btn := _make_menu_btn("ARCHIVE LOGS", GameConstants.COL_GOLD, 155, 46, 14)
	arch_btn.pressed.connect(func() -> void: _archive_modal.open_modal())
	btn_row.add_child(arch_btn)

	_mute_btn = _make_menu_btn("SFX: ON", GameConstants.COL_MAGENTA, 110, 46, 14)
	_mute_btn.pressed.connect(_on_mute_pressed)
	_refresh_mute()
	btn_row.add_child(_mute_btn)

	# Modals on top of UI layer
	_bios_modal = BiosModal.new()
	_bios_modal.closed.connect(_refresh_meta_ui)
	ui_layer.add_child(_bios_modal)

	_archive_modal = ArchiveModal.new()
	_archive_modal.closed.connect(_refresh_meta_ui)
	ui_layer.add_child(_archive_modal)


func _refresh_meta_ui() -> void:
	var kb := GameState.saved_bytes_kb if GameState else 0
	var endings := GameState.unlocked_endings.size() if GameState else 0
	var logs := GameState.discovered_logs.size() if GameState else 0
	var sel := GameState.selected_class if GameState else "theoria_bak"
	_meta_lbl.text = "BIOS BANK: %d KB   |   КОНЦОВКИ: %d/3   |   ЛОГИ ПАМЯТИ: %d/8   |   ПОБЕД: %d" % [
		kb, endings, logs, GameState.total_victories if GameState else 0
	]

	for c_v in GameConstants.STARTER_CLASSES:
		var c: Dictionary = c_v
		var cid := String(c["id"])
		var btn: Button = _class_btns[cid]
		var unlocked := GameState.is_class_unlocked(cid) if GameState else (cid == "theoria_bak")
		var is_sel := (cid == sel)
		btn.text = ("★ " if is_sel else ("" if unlocked else "🔒 ")) + String(c["name"])
		btn.modulate = Color(1, 1, 1, 1) if is_sel else (Color(0.82, 0.86, 0.94, 0.92) if unlocked else Color(0.55, 0.55, 0.65, 0.8))

	var sel_cfg := GameConstants.get_class_config(sel)
	_class_desc_lbl.text = "[%s] %s" % [String(sel_cfg["role"]), String(sel_cfg["desc"])]


func _on_class_clicked(cid: String) -> void:
	if not GameState:
		return
	if GameState.is_class_unlocked(cid):
		GameState.select_class(cid)
		if AudioManager:
			AudioManager.play("backup", -8.0, 1.1)
		_refresh_meta_ui()
	else:
		_bios_modal.open_modal()


func _build_post_fx() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = SHADER_GLITCH
	_post_mat.set_shader_parameter("glitch_intensity", 0.12)
	_post_mat.set_shader_parameter("rgb_shift", 0.0022)
	rect.material = _post_mat
	layer.add_child(rect)


func _make_title_label(col: Color) -> Label:
	var l := Label.new()
	l.text = "THEORIA://BACKUP"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_color", col)
	return l


func _make_menu_btn(txt: String, border_col: Color, min_w: float, min_h: float = 48.0, font_sz: int = 15) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(min_w, min_h)
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.075, 0.14, 0.96)
	st.border_color = border_col
	st.set_border_width_all(2)
	st.content_margin_left = 10
	st.content_margin_right = 10
	var sth := st.duplicate()
	sth.bg_color = Color(border_col.r * 0.25, border_col.g * 0.25, border_col.b * 0.25, 0.98)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", sth)
	btn.add_theme_stylebox_override("pressed", sth)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	return btn


func _process(delta: float) -> void:
	_time += delta
	var sz := get_viewport_rect().size
	for n in _nodes:
		n["pos"] += n["vel"] * delta
		var p: Vector2 = n["pos"]
		if p.x < 20.0 or p.x > sz.x - 20.0:
			n["vel"].x = -n["vel"].x
		if p.y < 20.0 or p.y > sz.y - 20.0:
			n["vel"].y = -n["vel"].y

	var burst := 1.0 if fmod(_time, 2.7) > 2.42 else 0.25
	_title_ghost_r.position = Vector2(-3.5 * burst * sin(_time * 43.0), 1.5 * burst * cos(_time * 31.0))
	_title_ghost_c.position = Vector2(3.5 * burst * cos(_time * 37.0), -1.5 * burst * sin(_time * 29.0))

	if _post_mat:
		_post_mat.set_shader_parameter("time_sec", _time)
		_post_mat.set_shader_parameter("glitch_intensity", 0.10 + 0.16 * burst)

	queue_redraw()


func _draw() -> void:
	var sz := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, sz), GameConstants.COL_BG)

	var step_g := 64.0
	for gx in range(0, int(sz.x) + 64, int(step_g)):
		draw_line(Vector2(gx, 0), Vector2(gx, sz.y), Color(0.0, 0.96, 1.0, 0.05), 1.0)
	for gy in range(0, int(sz.y) + 64, int(step_g)):
		draw_line(Vector2(0, gy), Vector2(sz.x, gy), Color(0.0, 0.96, 1.0, 0.05), 1.0)

	for i in _nodes.size():
		var a: Vector2 = _nodes[i]["pos"]
		var col: Color = _nodes[i]["col"]
		for j in range(i + 1, _nodes.size()):
			var b: Vector2 = _nodes[j]["pos"]
			var d := a.distance_to(b)
			if d < 170.0:
				var alpha := (1.0 - d / 170.0) * 0.26
				draw_line(a, b, Color(col.r, col.g, col.b, alpha), 1.5)

	for n in _nodes:
		var p: Vector2 = n["pos"]
		var r := float(n["size"])
		var col: Color = n["col"]
		var rect := Rect2(p - Vector2(r * 0.8, r), Vector2(r * 1.6, r * 2.0))
		draw_rect(rect, Color(col.r * 0.15, col.g * 0.15, col.b * 0.2, 0.8))
		draw_rect(rect, col, false, 2.0)


func _on_play_pressed() -> void:
	if AudioManager:
		AudioManager.play("backup", -5.0, 1.1)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_mute_pressed() -> void:
	if GameState:
		GameState.toggle_mute()
	_refresh_mute()


func _refresh_mute() -> void:
	var muted := GameState != null and GameState.muted
	_mute_btn.text = "SFX: OFF" if muted else "SFX: ON"
