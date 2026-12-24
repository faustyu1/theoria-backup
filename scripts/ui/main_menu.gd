class_name MainMenu
extends Control

const SHADER_GLITCH := preload("res://shaders/glitch_post.gdshader")

var _post_mat: ShaderMaterial
var _title_lbl: Label
var _title_ghost_r: Label
var _title_ghost_c: Label
var _mute_btn: Button
var _nodes: Array[Dictionary] = []
var _time: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_init_bg_swarm()
	_build_post_fx()
	_build_ui()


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
	card.custom_minimum_size = Vector2(760, 520)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.028, 0.032, 0.07, 0.90)
	st.border_color = GameConstants.COL_CYAN
	st.set_border_width_all(2)
	st.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", st)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)

	var badge := Label.new()
	badge.text = "[ RECURSIVE GLITCHCORE SURVIVAL // GODOT 4.7 ]"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", GameConstants.COL_MAGENTA)
	vb.add_child(badge)

	# Glitching stacked title container
	var title_holder := Control.new()
	title_holder.custom_minimum_size = Vector2(0, 64)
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
	sub.text = "Ты — живой бэкап. Бэкапься жёстко, смотри как бэкапы делают бэкапы бэкапов,\nпереселяйся при смерти, сжимай рой в .ZIP и не дай системе отформатировать диск."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.80, 0.90, 0.98))
	vb.add_child(sub)

	# Controls & mechanics cheat-sheet
	var info_panel := PanelContainer.new()
	var ist := StyleBoxFlat.new()
	ist.bg_color = Color(0.045, 0.052, 0.11, 0.92)
	ist.border_color = Color(0.0, 0.96, 1.0, 0.45)
	ist.set_border_width_all(1)
	ist.set_content_margin_all(14)
	info_panel.add_theme_stylebox_override("panel", ist)
	vb.add_child(info_panel)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	info_panel.add_child(grid)

	var rows := [
		["[WASD / Стрелки]", "Движение активного [HOST]"],
		["[SPACE / ЛКМ] (зажми!)", "HARD BACKUP — плоди копии себя"],
		["[Q / ПКМ]", ".ZIP COMPRESS — сжать рой в танк (-60% MB)"],
		["[E / SHIFT]", "PURGE EMP — сжечь глючные копии и взорвать врагов"],
		["[R / TAB]", "RESTORE — прыгнуть в лучший живой бэкап"],
		["[ПОКОЛЕНИЯ & OOM]", "Gen 0..5 мутируют; не доводи диск до 100% OOM!"],
	]
	for r in rows:
		var k := Label.new()
		k.text = r[0]
		k.add_theme_font_size_override("font_size", 13)
		k.add_theme_color_override("font_color", GameConstants.COL_CYAN)
		grid.add_child(k)

		var v := Label.new()
		v.text = r[1]
		v.add_theme_font_size_override("font_size", 13)
		v.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
		grid.add_child(v)

	# Best records bar
	var rec := Label.new()
	rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rec.add_theme_font_size_override("font_size", 12)
	rec.add_theme_color_override("font_color", GameConstants.COL_LIME)
	if GameState and GameState.best_total_backups > 0:
		var m := int(GameState.best_time_sec) / 60
		var s := int(GameState.best_time_sec) % 60
		rec.text = "РЕКОРД: %02d:%02d  |  МАКС. РОЙ: %d  |  ВСЕГО БЭКАПОВ: %d  |  ПОБЕД: %d" % [
			m, s, GameState.best_peak_swarm, GameState.best_total_backups, GameState.total_victories
		]
	else:
		rec.text = "СИСТЕМА ГОТОВА // ЗАХВАТИ 4 РАЗДЕЛА И ПЕРЕЖИВИ TOTAL FORMAT WIPE"
	vb.add_child(rec)

	# Buttons row
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	var play_btn := _make_menu_btn(">>> INITIATE BACKUP <<<", GameConstants.COL_LIME, 310)
	play_btn.pressed.connect(_on_play_pressed)
	btn_row.add_child(play_btn)

	_mute_btn = _make_menu_btn("SFX: ON", GameConstants.COL_MAGENTA, 140)
	_mute_btn.pressed.connect(_on_mute_pressed)
	_refresh_mute()
	btn_row.add_child(_mute_btn)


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
	l.add_theme_font_size_override("font_size", 46)
	l.add_theme_color_override("font_color", col)
	return l


func _make_menu_btn(txt: String, border_col: Color, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(min_w, 48)
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.075, 0.14, 0.96)
	st.border_color = border_col
	st.set_border_width_all(2)
	var sth := st.duplicate()
	sth.bg_color = Color(border_col.r * 0.25, border_col.g * 0.25, border_col.b * 0.25, 0.98)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", sth)
	btn.add_theme_stylebox_override("pressed", sth)
	btn.add_theme_font_size_override("font_size", 16)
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

	# Glitch jitter on title ghost layers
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

	# Background grid
	var step_g := 64.0
	for gx in range(0, int(sz.x) + 64, int(step_g)):
		draw_line(Vector2(gx, 0), Vector2(gx, sz.y), Color(0.0, 0.96, 1.0, 0.05), 1.0)
	for gy in range(0, int(sz.y) + 64, int(step_g)):
		draw_line(Vector2(0, gy), Vector2(sz.x, gy), Color(0.0, 0.96, 1.0, 0.05), 1.0)

	# Recursive tethers between nearby floating backup icons
	for i in _nodes.size():
		var a: Vector2 = _nodes[i]["pos"]
		var col: Color = _nodes[i]["col"]
		for j in range(i + 1, _nodes.size()):
			var b: Vector2 = _nodes[j]["pos"]
			var d := a.distance_to(b)
			if d < 170.0:
				var alpha := (1.0 - d / 170.0) * 0.26
				draw_line(a, b, Color(col.r, col.g, col.b, alpha), 1.5)

	# Floating backup file nodes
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
