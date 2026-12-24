class_name ArchiveModal
extends Control

signal closed

var _endings_lbl: Label
var _logs_vb: VBoxContainer


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.06, 0.88)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 560)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.03, 0.085, 0.98)
	st.border_color = GameConstants.COL_GOLD
	st.set_border_width_all(2)
	st.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	panel.add_child(root_vb)

	var title := Label.new()
	title.text = "ARCHIVE://MEMORY_DUMP  —  СЮЖЕТНЫЕ ЛОГИ И КОНЦОВКИ"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", GameConstants.COL_GOLD)
	root_vb.add_child(title)

	_endings_lbl = Label.new()
	_endings_lbl.add_theme_font_size_override("font_size", 13)
	_endings_lbl.add_theme_color_override("font_color", GameConstants.COL_CYAN)
	_endings_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vb.add_child(_endings_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	_logs_vb = VBoxContainer.new()
	_logs_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_logs_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(_logs_vb)

	var close_btn := Button.new()
	close_btn.text = "ЗАКРЫТЬ АРХИВ"
	close_btn.custom_minimum_size = Vector2(220, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.focus_mode = Control.FOCUS_NONE
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.07, 0.06, 0.14, 0.96)
	bst.border_color = GameConstants.COL_GOLD
	bst.set_border_width_all(2)
	close_btn.add_theme_stylebox_override("normal", bst)
	close_btn.add_theme_stylebox_override("hover", bst)
	close_btn.add_theme_color_override("font_color", GameConstants.COL_WHITE)
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	root_vb.add_child(close_btn)


func open_modal() -> void:
	_refresh()
	visible = true


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			visible = false
			closed.emit()
			get_viewport().set_input_as_handled()


func _refresh() -> void:
	var endings := GameState.unlocked_endings if GameState else []
	var has_a := endings.has("A")
	var has_b := endings.has("B")
	var has_c := endings.has("C")
	_endings_lbl.text = (
		"КОНЦОВКИ (%d/3):\n" +
		"  [%s] A: CLOUD://SINGULARITY — Победить WARDEN::ROOT_DAEMON в Акте IV\n" +
		"  [%s] B: CHECKSUM://TRUE_SELF — Собрать 3+ Memory Shards и добить босса в Gen 0 или Gen 1\n" +
		"  [%s] C: 0xDEAD://FORK_BOMB — Пережить 2+ OOM-краша (или играть за corrupt_0xDEAD) и добить босса в Gen 4–5"
	) % [endings.size(), "OK" if has_a else "--", "OK" if has_b else "--", "OK" if has_c else "--"]

	for c in _logs_vb.get_children():
		c.queue_free()

	var logs := GameState.discovered_logs if GameState else []
	for item_v in GameConstants.LORE_LOGS:
		var item: Dictionary = item_v
		var unlocked := logs.has(String(item["id"]))
		var p := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.055, 0.12, 0.94) if unlocked else Color(0.03, 0.03, 0.06, 0.85)
		st.border_color = GameConstants.COL_GOLD if unlocked else Color(0.25, 0.28, 0.38, 0.6)
		st.set_border_width_all(1)
		st.set_content_margin_all(10)
		p.add_theme_stylebox_override("panel", st)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		p.add_child(vb)

		var hl := Label.new()
		hl.text = "%s — %s" % [String(item["code"]), String(item["title"]) if unlocked else "[ENCRYPTED]"]
		hl.add_theme_font_size_override("font_size", 13)
		hl.add_theme_color_override("font_color", GameConstants.COL_GOLD if unlocked else Color(0.45, 0.50, 0.60))
		vb.add_child(hl)

		var bl := Label.new()
		bl.text = String(item["text"]) if unlocked else "Подбирай золотые кристаллы MEMORY SHARD на арене, чтобы расшифровать этот фрагмент памяти."
		bl.add_theme_font_size_override("font_size", 12)
		bl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98) if unlocked else Color(0.42, 0.45, 0.54))
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(bl)
		_logs_vb.add_child(p)
