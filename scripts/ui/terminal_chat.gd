class_name TerminalChat
extends PanelContainer

var _lines: Array[Dictionary] = [] # {speaker, text, color, age}
var _labels: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 14
	offset_right = -14
	offset_top = -134
	offset_bottom = -86
	custom_minimum_size = Vector2(0, 48)

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.025, 0.03, 0.065, 0.80)
	st.border_color = Color(0.0, 0.95, 1.0, 0.40)
	st.set_border_width_all(1)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	add_theme_stylebox_override("panel", st)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vb)

	for _i in 2:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 12)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(l)
		_labels.append(l)

	visible = false


func clear_chat() -> void:
	_lines.clear()
	visible = false


func push_message(speaker: String, text: String, col: Color) -> void:
	_lines.append({"speaker": speaker, "text": text, "color": col, "age": 0.0})
	while _lines.size() > 2:
		_lines.pop_front()
	_refresh()


func step(delta: float) -> void:
	if _lines.is_empty():
		visible = false
		return
	var changed := false
	for i in range(_lines.size() - 1, -1, -1):
		_lines[i]["age"] = float(_lines[i]["age"]) + delta
		if float(_lines[i]["age"]) >= 9.5:
			_lines.remove_at(i)
			changed = true
	if changed:
		_refresh()


func _refresh() -> void:
	visible = not _lines.is_empty()
	for i in _labels.size():
		if i < _lines.size():
			var item := _lines[i]
			_labels[i].text = "[%s] %s" % [String(item["speaker"]), String(item["text"])]
			_labels[i].add_theme_color_override("font_color", Color(item["color"]))
			_labels[i].modulate.a = 0.72 if (i == 0 and _lines.size() == 2) else 1.0
		else:
			_labels[i].text = ""
