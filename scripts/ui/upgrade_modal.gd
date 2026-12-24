class_name UpgradeModal
extends Control

signal upgrade_selected(upgrade_id: String)

var _choices: Array[Dictionary] = []
var _title_lbl: Label
var _cards_hb: HBoxContainer


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.80)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var root_panel := PanelContainer.new()
	root_panel.custom_minimum_size = Vector2(960, 410)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.035, 0.075, 0.96)
	st.border_color = GameConstants.COL_LIME
	st.set_border_width_all(2)
	st.set_content_margin_all(22)
	root_panel.add_theme_stylebox_override("panel", st)
	center.add_child(root_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	root_panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", GameConstants.COL_LIME)
	vb.add_child(_title_lbl)

	var sub := Label.new()
	sub.text = "ВЫБЕРИ СИСТЕМНЫЙ ПАТЧ (КЛИК ИЛИ КЛАВИШИ [1] / [2] / [3] / [4]):"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
	vb.add_child(sub)

	_cards_hb = HBoxContainer.new()
	_cards_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_hb.add_theme_constant_override("separation", 16)
	vb.add_child(_cards_hb)


func open_choices(choices: Array[Dictionary], next_partition_label: String) -> void:
	_choices = choices
	_title_lbl.text = ">>> MOUNTING %s <<<" % next_partition_label

	for child in _cards_hb.get_children():
		child.queue_free()

	for i in choices.size():
		var item := choices[i]
		var card := _build_card(i, item)
		_cards_hb.add_child(card)

	visible = true


func pick_index(idx: int) -> void:
	if not visible or idx < 0 or idx >= _choices.size():
		return
	var chosen_id := String(_choices[idx]["id"])
	visible = false
	upgrade_selected.emit(chosen_id)


func _build_card(idx: int, item: Dictionary) -> Button:
	var accent: Color = item["accent"]
	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = Color(0.055, 0.06, 0.12, 0.96)
	st_norm.border_color = accent
	st_norm.set_border_width_all(2)
	st_norm.set_content_margin_all(14)

	var st_hover := st_norm.duplicate()
	st_hover.bg_color = Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.28, 0.98)
	st_hover.set_border_width_all(3)

	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("pressed", st_hover)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 14
	vb.offset_right = -14
	vb.offset_top = 14
	vb.offset_bottom = -14
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var key_lbl := Label.new()
	key_lbl.text = "[%d]  %s  (LVL %d)" % [idx + 1, String(item["code"]), int(item["next_level"])]
	key_lbl.add_theme_font_size_override("font_size", 12)
	key_lbl.add_theme_color_override("font_color", accent)
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(key_lbl)

	var title_lbl := Label.new()
	title_lbl.text = String(item["title"])
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = String(item["desc"])
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.97))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(desc_lbl)

	var syn_hint := String(item.get("synergy_hint", ""))
	if syn_hint != "":
		var syn_lbl := Label.new()
		syn_lbl.text = syn_hint
		syn_lbl.add_theme_font_size_override("font_size", 12)
		syn_lbl.add_theme_color_override("font_color", GameConstants.COL_GOLD)
		syn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		syn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(syn_lbl)

	btn.pressed.connect(func() -> void: pick_index(idx))
	return btn
