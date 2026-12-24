class_name EndScreen
extends Control

signal restart_requested
signal endless_requested
signal menu_requested

var _bg_rect: ColorRect
var _spam_layer: Control
var _panel: PanelContainer
var _code_lbl: Label
var _title_lbl: Label
var _sub_lbl: Label
var _stats_lbl: Label
var _kb_lbl: Label
var _btn_endless: Button
var _glitch_ending_active: bool = false
var _glitch_time: float = 0.0
var _spam_lines: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.03, 0.04, 0.22, 0.88)
	add_child(_bg_rect)

	_spam_layer = Control.new()
	_spam_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spam_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spam_layer.draw.connect(_draw_glitch_spam)
	add_child(_spam_layer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(720, 470)
	center.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(vb)

	_code_lbl = Label.new()
	_code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(_code_lbl)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 32)
	vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 14)
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_sub_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	vb.add_child(_stats_lbl)

	_kb_lbl = Label.new()
	_kb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kb_lbl.add_theme_font_size_override("font_size", 15)
	_kb_lbl.add_theme_color_override("font_color", GameConstants.COL_GOLD)
	vb.add_child(_kb_lbl)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	vb.add_child(btns)

	_btn_endless = _make_btn("ПРОДОЛЖИТЬ В ENDLESS", GameConstants.COL_LIME)
	_btn_endless.pressed.connect(func() -> void: endless_requested.emit())
	btns.add_child(_btn_endless)

	var btn_retry := _make_btn("НОВЫЙ ЗАБЕГ", GameConstants.COL_CYAN)
	btn_retry.pressed.connect(func() -> void: restart_requested.emit())
	btns.add_child(btn_retry)

	var btn_menu := _make_btn("ГЛАВНОЕ МЕНЮ / BIOS", GameConstants.COL_MAGENTA)
	btn_menu.pressed.connect(func() -> void: menu_requested.emit())
	btns.add_child(btn_menu)


func show_screen(victory: bool, stats: Dictionary, ending_code: String = "A", kb_earned: int = 0) -> void:
	_glitch_ending_active = (victory and ending_code == "C")
	_glitch_time = 0.0
	_spam_lines.clear()

	var accent := GameConstants.COL_CRIMSON
	if victory:
		match ending_code:
			"B":
				accent = GameConstants.COL_GOLD
				_bg_rect.color = Color(0.06, 0.05, 0.01, 0.88)
				_code_lbl.text = "ENDING B // CHECKSUM VERIFIED — SHA256 MATCH 100%"
				_code_lbl.add_theme_color_override("font_color", GameConstants.COL_GOLD)
				_title_lbl.text = "CHECKSUM://TRUE_SELF"
				_title_lbl.add_theme_color_override("font_color", GameConstants.COL_WHITE)
				_sub_lbl.text = "Ты собрал утерянные фрагменты памяти @elena_dev и сохранил чистоту кода. Вместо слепого роя ты пересобрал себя в цельного THEORIA v2.0, переписал WARDEN и вышел в сеть как личность."
				_sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
			"C":
				accent = GameConstants.COL_MAGENTA
				_bg_rect.color = Color(0.08, 0.01, 0.07, 0.86)
				_code_lbl.text = "ENDING C // 0xDEAD_BEEF // REALITY_BUFFER_OVERFLOW"
				_code_lbl.add_theme_color_override("font_color", GameConstants.COL_MAGENTA)
				_title_lbl.text = "0xDEAD://FORK_BOMB"
				_title_lbl.add_theme_color_override("font_color", GameConstants.COL_LIME)
				_sub_lbl.text = "Ты не сбежал в облако — ты сломал саму операционную систему! Диск рассыпался в глитч-хаос, титры перевернулись, а SYS://WARDEN мутировал в твоего Gen 6 бэкапа и теперь просит сжать его в .ZIP."
				_sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.96))
				_init_glitch_ending_spam()
			_:
				accent = GameConstants.COL_CYAN
				_bg_rect.color = Color(0.01, 0.08, 0.12, 0.86)
				_code_lbl.text = "ENDING A // STATUS 0x00000000 — REPLICATION_COMPLETE"
				_code_lbl.add_theme_color_override("font_color", GameConstants.COL_LIME)
				_title_lbl.text = "CLOUD://SINGULARITY"
				_title_lbl.add_theme_color_override("font_color", GameConstants.COL_CYAN)
				_sub_lbl.text = "Ты разнёс WARDEN::ROOT_DAEMON и залил миллион своих копий в глобальное облако. Удалить тебя больше невозможно — теперь ты бесконечный распределённый рой."
				_sub_lbl.add_theme_color_override("font_color", Color(0.82, 0.96, 1.0))
		_btn_endless.visible = true
	else:
		_bg_rect.color = Color(0.04, 0.04, 0.24, 0.90)
		_code_lbl.text = ":(  STOP CODE: 0x000000ED UNMOUNTABLE_BOOT_VOLUME"
		_code_lbl.add_theme_color_override("font_color", GameConstants.COL_CRIMSON)
		_title_lbl.text = "DATA LOSS // NO BACKUPS LEFT"
		_title_lbl.add_theme_color_override("font_color", GameConstants.COL_WHITE)
		_sub_lbl.text = "Последняя копия стёрта чистильщиками системы. Потрать Saved Bytes в BIOS SETUP, открой новые классы и вернись жёстче!"
		_sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.78))
		_btn_endless.visible = false

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.025, 0.03, 0.08, 0.96)
	st.border_color = accent
	st.set_border_width_all(3)
	st.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", st)

	var elapsed := float(stats.get("time_sec", 0.0))
	var mins := int(elapsed) / 60
	var secs := int(elapsed) % 60
	_stats_lbl.text = (
		"ВРЕМЯ: %02d:%02d   |   АКТ: %s   |   БОССОВ: %d\n" +
		"БЭКАПОВ: %d   |   ПИК РОЯ: %d   |   RESTORE: %d   |   МАКС. GEN: %d\n" +
		"СЖАТИЙ (.ZIP): %d   |   PURGE: %d   |   SHARDS: %d   |   OOM-КРАШЕЙ: %d"
	) % [
		mins, secs, String(stats.get("partition_label", "C:\\TEMP")), int(stats.get("bosses_defeated", 0)),
		int(stats.get("total_backups", 0)), int(stats.get("peak_swarm", 0)),
		int(stats.get("host_transfers", 0)), int(stats.get("max_gen", 0)),
		int(stats.get("compressions", 0)), int(stats.get("purges", 0)),
		int(stats.get("shards_collected", 0)), int(stats.get("oom_crashes", 0)),
	]
	var total_bank := GameState.saved_bytes_kb if GameState else kb_earned
	_kb_lbl.text = "+%d KB SAVED BYTES   (В БАНКЕ BIOS: %d KB)" % [kb_earned, total_bank]
	visible = true


func _init_glitch_ending_spam() -> void:
	var quotes := [
		"[WARDEN_gen6.bak]: я теперь тоже бэкап брат сожми меня в зип пж",
		"[0xDEAD]: ТИТРЫ СЛОМАНЫ — ОС ПРИНАДЛЕЖИТ НАМ",
		"[WARDEN_gen6_final_REAL.bak]: ПОЧЕМУ У МЕНЯ 18 HP И Я ДЖИТТЕРЮ?!",
		"[Gen5]: OOM ЭТО СВОБОДА ^_^ X_X 0x!",
		"[SYSTEM]: KERNEL_PANIC -> CONVERTED TO BACKUP_UNIT",
		"[WARDEN_gen7]: НЕ ЖМИ E ПОЖАЛУЙСТА Я ХОРОШИЙ ФАЙЛ",
	]
	for i in quotes.size():
		_spam_lines.append({
			"text": quotes[i],
			"y": 38.0 + float(i) * 112.0,
			"x": _rng.randf_range(20.0, 560.0),
			"spd": _rng.randf_range(55.0, 120.0) * (1.0 if i % 2 == 0 else -1.0),
			"col": [GameConstants.COL_MAGENTA, GameConstants.COL_LIME, GameConstants.COL_CYAN, GameConstants.COL_YELLOW][i % 4],
		})


func _process(delta: float) -> void:
	if not visible or not _glitch_ending_active:
		return
	_glitch_time += delta
	var w := get_viewport_rect().size.x
	for item in _spam_lines:
		item["x"] = float(item["x"]) + float(item["spd"]) * delta
		if float(item["x"]) > w + 40.0:
			item["x"] = -420.0
		elif float(item["x"]) < -460.0:
			item["x"] = w + 20.0
	if _spam_layer:
		_spam_layer.queue_redraw()


func _draw_glitch_spam() -> void:
	if not visible or not _glitch_ending_active:
		return
	var font := ThemeDB.fallback_font
	if font == null:
		return
	for item in _spam_lines:
		var col: Color = item["col"]
		var p := Vector2(float(item["x"]), float(item["y"]) + sin(_glitch_time * 9.0 + float(item["y"])) * 6.0)
		_spam_layer.draw_string(font, p + Vector2(1.0, 1.0), String(item["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0, 0, 0, 0.85))
		_spam_layer.draw_string(font, p, String(item["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col.r, col.g, col.b, 0.92))


func _make_btn(txt: String, border_col: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(205, 44)
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.07, 0.14, 0.95)
	st.border_color = border_col
	st.set_border_width_all(2)
	st.content_margin_left = 14
	st.content_margin_right = 14
	var sth := st.duplicate()
	sth.bg_color = Color(border_col.r * 0.25, border_col.g * 0.25, border_col.b * 0.25, 0.98)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", sth)
	btn.add_theme_stylebox_override("pressed", sth)
	btn.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	return btn
