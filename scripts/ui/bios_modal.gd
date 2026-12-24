class_name BiosModal
extends Control

signal closed

var _bank_lbl: Label
var _upgrades_vb: VBoxContainer
var _classes_vb: VBoxContainer


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.03, 0.14, 0.88)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(960, 560)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.02, 0.045, 0.14, 0.98)
	st.border_color = GameConstants.COL_CYAN
	st.set_border_width_all(2)
	st.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	panel.add_child(root_vb)

	# Header
	var hdr := HBoxContainer.new()
	root_vb.add_child(hdr)

	var title := Label.new()
	title.text = "BIOS SETUP UTILITY // PERSISTENT STORAGE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", GameConstants.COL_CYAN)
	hdr.add_child(title)

	_bank_lbl = Label.new()
	_bank_lbl.add_theme_font_size_override("font_size", 18)
	_bank_lbl.add_theme_color_override("font_color", GameConstants.COL_GOLD)
	hdr.add_child(_bank_lbl)

	# Two columns: BIOS upgrades + Starter Classes
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root_vb.add_child(cols)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 8)
	cols.add_child(left_col)

	var l_hdr := Label.new()
	l_hdr.text = "// ПОСТОЯННЫЕ АПГРЕЙДЫ ЯДРА"
	l_hdr.add_theme_font_size_override("font_size", 14)
	l_hdr.add_theme_color_override("font_color", GameConstants.COL_LIME)
	left_col.add_child(l_hdr)

	_upgrades_vb = VBoxContainer.new()
	_upgrades_vb.add_theme_constant_override("separation", 8)
	left_col.add_child(_upgrades_vb)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)
	cols.add_child(right_col)

	var r_hdr := Label.new()
	r_hdr.text = "// СТАРТОВЫЕ ОБРАЗЫ ФАЙЛА (КЛАССЫ)"
	r_hdr.add_theme_font_size_override("font_size", 14)
	r_hdr.add_theme_color_override("font_color", GameConstants.COL_MAGENTA)
	right_col.add_child(r_hdr)

	_classes_vb = VBoxContainer.new()
	_classes_vb.add_theme_constant_override("separation", 8)
	right_col.add_child(_classes_vb)

	# Footer close button
	var close_btn := _make_btn("[ESC / ENTER] СОХРАНИТЬ И ВЫЙТИ ИЗ BIOS", GameConstants.COL_CYAN)
	close_btn.custom_minimum_size = Vector2(320, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_modal)
	root_vb.add_child(close_btn)


func open_modal() -> void:
	_rebuild_rows()
	visible = true


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k == KEY_ESCAPE or k == KEY_ENTER:
			close_modal()
			get_viewport().set_input_as_handled()


func close_modal() -> void:
	visible = false
	closed.emit()


func _rebuild_rows() -> void:
	var kb := GameState.saved_bytes_kb if GameState else 0
	_bank_lbl.text = "SAVED BYTES: %d KB" % kb

	for c in _upgrades_vb.get_children():
		c.queue_free()
	for c in _classes_vb.get_children():
		c.queue_free()

	for item_v in GameConstants.BIOS_UPGRADES:
		var item: Dictionary = item_v
		_upgrades_vb.add_child(_build_upgrade_row(item))

	for cls_v in GameConstants.STARTER_CLASSES:
		var cls: Dictionary = cls_v
		_classes_vb.add_child(_build_class_row(cls))


func _build_upgrade_row(item: Dictionary) -> PanelContainer:
	var id := String(item["id"])
	var col: Color = item["color"]
	var lvl := GameState.get_bios_level(id) if GameState else 0
	var max_l := int(item["max_level"])
	var cost := GameState.get_bios_cost(item) if GameState else int(item["cost_base"])
	var kb := GameState.saved_bytes_kb if GameState else 0

	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.06, 0.16, 0.92)
	st.border_color = Color(col.r, col.g, col.b, 0.65)
	st.set_border_width_all(1)
	st.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", st)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	p.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)

	var tl := Label.new()
	tl.text = "%s  [%d/%d]" % [String(item["title"]), lvl, max_l]
	tl.add_theme_font_size_override("font_size", 13)
	tl.add_theme_color_override("font_color", col)
	vb.add_child(tl)

	var dl := Label.new()
	dl.text = String(item["desc"])
	dl.add_theme_font_size_override("font_size", 11)
	dl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(dl)

	var btn := _make_btn("MAX" if lvl >= max_l else "%d KB" % cost, col)
	btn.custom_minimum_size = Vector2(96, 36)
	btn.disabled = (lvl >= max_l or kb < cost)
	btn.pressed.connect(func() -> void:
		if GameState and GameState.buy_bios_upgrade(id):
			if AudioManager:
				AudioManager.play("upgrade", -6.0, 1.1)
			_rebuild_rows()
	)
	hb.add_child(btn)
	return p


func _build_class_row(cls: Dictionary) -> PanelContainer:
	var cid := String(cls["id"])
	var col: Color = cls["color"]
	var unlocked := GameState.is_class_unlocked(cid) if GameState else (cid == "theoria_bak")
	var selected := GameState != null and GameState.selected_class == cid
	var cost := int(cls["cost_kb"])
	var kb := GameState.saved_bytes_kb if GameState else 0

	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.08, 0.20, 0.95) if selected else Color(0.04, 0.055, 0.14, 0.92)
	st.border_color = GameConstants.COL_LIME if selected else Color(col.r, col.g, col.b, 0.65)
	st.set_border_width_all(2 if selected else 1)
	st.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", st)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	p.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)

	var tl := Label.new()
	tl.text = "%s  (%s)" % [String(cls["name"]), String(cls["role"])]
	tl.add_theme_font_size_override("font_size", 13)
	tl.add_theme_color_override("font_color", col)
	vb.add_child(tl)

	var dl := Label.new()
	dl.text = String(cls["desc"])
	dl.add_theme_font_size_override("font_size", 11)
	dl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(dl)

	var btn_txt := "ВЫБРАН" if selected else ("ВЫБРАТЬ" if unlocked else "КУПИТЬ %d KB" % cost)
	var btn := _make_btn(btn_txt, GameConstants.COL_LIME if selected else col)
	btn.custom_minimum_size = Vector2(118, 36)
	btn.disabled = selected or (not unlocked and kb < cost)
	btn.pressed.connect(func() -> void:
		if not GameState:
			return
		var ok := GameState.select_class(cid) if unlocked else GameState.unlock_class(cid)
		if ok:
			if AudioManager:
				AudioManager.play("upgrade" if not unlocked else "backup", -6.0, 1.1)
			_rebuild_rows()
	)
	hb.add_child(btn)
	return p


func _make_btn(txt: String, border_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.08, 0.18, 0.95)
	st.border_color = border_col
	st.set_border_width_all(1)
	st.content_margin_left = 8
	st.content_margin_right = 8
	var sth := st.duplicate()
	sth.bg_color = Color(border_col.r * 0.25, border_col.g * 0.25, border_col.b * 0.25, 0.98)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", sth)
	b.add_theme_stylebox_override("pressed", sth)
	b.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	return b
