class_name EndScreen
extends Control

signal restart_requested
signal endless_requested
signal menu_requested

var _bg_rect: ColorRect
var _panel: PanelContainer
var _code_lbl: Label
var _title_lbl: Label
var _sub_lbl: Label
var _stats_lbl: Label
var _btn_endless: Button


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.03, 0.04, 0.22, 0.88)
	add_child(_bg_rect)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(680, 440)
	center.add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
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
	_stats_lbl.add_theme_font_size_override("font_size", 15)
	_stats_lbl.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	vb.add_child(_stats_lbl)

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

	var btn_menu := _make_btn("ГЛАВНОЕ МЕНЮ", GameConstants.COL_MAGENTA)
	btn_menu.pressed.connect(func() -> void: menu_requested.emit())
	btns.add_child(btn_menu)


func show_screen(victory: bool, stats: Dictionary) -> void:
	var accent := GameConstants.COL_CYAN if victory else GameConstants.COL_CRIMSON
	_bg_rect.color = Color(0.01, 0.08, 0.12, 0.86) if victory else Color(0.04, 0.04, 0.24, 0.90)

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.025, 0.03, 0.08, 0.96)
	st.border_color = accent
	st.set_border_width_all(3)
	st.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", st)

	if victory:
		_code_lbl.text = "STATUS 0x00000000 // REPLICATION_COMPLETE"
		_code_lbl.add_theme_color_override("font_color", GameConstants.COL_LIME)
		_title_lbl.text = "CLOUD://SINGULARITY"
		_title_lbl.add_theme_color_override("font_color", GameConstants.COL_CYAN)
		_sub_lbl.text = "Ты пережил TOTAL FORMAT WIPE и залил бесконечные копии себя в облако. Удалить тебя больше невозможно."
		_sub_lbl.add_theme_color_override("font_color", Color(0.82, 0.96, 1.0))
		_btn_endless.visible = true
	else:
		_code_lbl.text = ":(  STOP CODE: 0x000000ED UNMOUNTABLE_BOOT_VOLUME"
		_code_lbl.add_theme_color_override("font_color", GameConstants.COL_CRIMSON)
		_title_lbl.text = "DATA LOSS // NO BACKUPS LEFT"
		_title_lbl.add_theme_color_override("font_color", GameConstants.COL_WHITE)
		_sub_lbl.text = "Последняя копия стёрта чистильщиками системы. Делай больше бэкапов и сжимай рой в .ZIP!"
		_sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.78))
		_btn_endless.visible = false

	var elapsed := float(stats.get("time_sec", 0.0))
	var mins := int(elapsed) / 60
	var secs := int(elapsed) % 60
	_stats_lbl.text = (
		"ВРЕМЯ ЖИЗНИ: %02d:%02d   |   РАЗДЕЛ: %s\n" +
		"ВСЕГО СОЗДАНО БЭКАПОВ: %d   |   ПИК РОЯ: %d\n" +
		"ПЕРЕСЕЛЕНИЙ (RESTORE): %d   |   МАКС. ПОКОЛЕНИЕ: Gen %d\n" +
		"СЖАТИЙ (.ZIP): %d   |   PURGE EMP: %d   |   ЧИСТИЛЬЩИКОВ СНЕСЕНО: %d"
	) % [
		mins, secs, String(stats.get("partition_label", "C:\\")),
		int(stats.get("total_backups", 0)), int(stats.get("peak_swarm", 0)),
		int(stats.get("host_transfers", 0)), int(stats.get("max_gen", 0)),
		int(stats.get("compressions", 0)), int(stats.get("purges", 0)),
		int(stats.get("enemies_killed", 0)),
	]
	visible = true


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
