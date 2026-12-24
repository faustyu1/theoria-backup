class_name GlitchVFX
extends Node2D

var _tethers: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _texts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	z_index = 30


func clear_all() -> void:
	_tethers.clear()
	_rings.clear()
	_sparks.clear()
	_texts.clear()
	queue_redraw()


func add_tether(from_pos: Vector2, to_pos: Vector2, color: Color, duration: float = 0.42, width: float = 2.5, jagged: bool = true) -> void:
	if _tethers.size() > 90:
		_tethers.pop_front()
	_tethers.append({
		"from": from_pos,
		"to": to_pos,
		"color": color,
		"time": 0.0,
		"dur": duration,
		"width": width,
		"jagged": jagged,
		"seed": _rng.randf_range(0.0, 100.0),
	})


func add_ring(pos: Vector2, start_r: float, end_r: float, color: Color, duration: float = 0.35, width: float = 3.0) -> void:
	if _rings.size() > 48:
		_rings.pop_front()
	_rings.append({
		"pos": pos,
		"start_r": start_r,
		"end_r": end_r,
		"color": color,
		"time": 0.0,
		"dur": duration,
		"width": width,
	})


func add_burst(pos: Vector2, color: Color, count: int = 12, speed: float = 210.0) -> void:
	for i in count:
		if _sparks.size() > 260:
			_sparks.pop_front()
		var angle := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(speed * 0.35, speed * 1.15)
		_sparks.append({
			"pos": pos,
			"vel": Vector2.from_angle(angle) * spd,
			"size": Vector2(_rng.randf_range(3.0, 10.0), _rng.randf_range(2.0, 5.5)),
			"color": color if i % 4 != 0 else GameConstants.COL_WHITE,
			"time": 0.0,
			"dur": _rng.randf_range(0.22, 0.52),
		})


func add_text(pos: Vector2, text: String, color: Color, duration: float = 0.85) -> void:
	if _texts.size() > 36:
		_texts.pop_front()
	_texts.append({
		"pos": pos + Vector2(_rng.randf_range(-14.0, 14.0), -14.0),
		"text": text,
		"color": color,
		"time": 0.0,
		"dur": duration,
	})


func step(delta: float) -> void:
	for i in range(_tethers.size() - 1, -1, -1):
		_tethers[i]["time"] += delta
		if _tethers[i]["time"] >= _tethers[i]["dur"]:
			_tethers.remove_at(i)

	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["time"] += delta
		if _rings[i]["time"] >= _rings[i]["dur"]:
			_rings.remove_at(i)

	for i in range(_sparks.size() - 1, -1, -1):
		var sp := _sparks[i]
		sp["time"] += delta
		if sp["time"] >= sp["dur"]:
			_sparks.remove_at(i)
			continue
		sp["pos"] += sp["vel"] * delta
		sp["vel"] *= pow(0.08, delta)

	for i in range(_texts.size() - 1, -1, -1):
		var tx := _texts[i]
		tx["time"] += delta
		if tx["time"] >= tx["dur"]:
			_texts.remove_at(i)
			continue
		tx["pos"] += Vector2(0.0, -34.0 * delta)

	queue_redraw()


func _draw() -> void:
	# Tethers (parent->child fork cables & host transfer lightning)
	for t in _tethers:
		var u := clampf(float(t["time"]) / float(t["dur"]), 0.0, 1.0)
		var alpha := (1.0 - u) * 0.92
		var col: Color = t["color"]
		var draw_col := Color(col.r, col.g, col.b, alpha)
		var a: Vector2 = t["from"]
		var b: Vector2 = t["to"]
		var w := float(t["width"]) * (1.0 - u * 0.5)
		if bool(t["jagged"]):
			var pts := PackedVector2Array([a])
			var segs := 5
			var perp := (b - a).orthogonal().normalized()
			var seed_v := float(t["seed"])
			for s in range(1, segs):
				var frac := float(s) / float(segs)
				var mid := a.lerp(b, frac)
				var disp := sin(seed_v + float(s) * 7.3 + u * 26.0) * 10.0 * (1.0 - u)
				pts.append(mid + perp * disp)
			pts.append(b)
			draw_polyline(pts, draw_col, w)
		else:
			draw_line(a, b, draw_col, w)

	# Rings
	for r in _rings:
		var u := clampf(float(r["time"]) / float(r["dur"]), 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - u, 2.2)
		var rad := lerpf(float(r["start_r"]), float(r["end_r"]), eased)
		var col: Color = r["color"]
		var draw_col := Color(col.r, col.g, col.b, (1.0 - u) * 0.88)
		draw_arc(r["pos"], maxf(2.0, rad), 0.0, TAU, 36, draw_col, float(r["width"]) * (1.0 - u * 0.45))

	# Glitch pixel debris
	for sp in _sparks:
		var u := clampf(float(sp["time"]) / float(sp["dur"]), 0.0, 1.0)
		var col: Color = sp["color"]
		var sz: Vector2 = sp["size"] * (1.0 - u * 0.4)
		var p: Vector2 = sp["pos"]
		draw_rect(Rect2(p - sz * 0.5, sz), Color(col.r, col.g, col.b, (1.0 - u)))

	# Floating logs
	var font := ThemeDB.fallback_font
	if font != null:
		for tx in _texts:
			var u := clampf(float(tx["time"]) / float(tx["dur"]), 0.0, 1.0)
			var col: Color = tx["color"]
			var p: Vector2 = tx["pos"]
			var text_s: String = tx["text"]
			draw_string(font, p + Vector2(1.0, 1.0), text_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.0, 0.0, 0.0, (1.0 - u) * 0.85))
			draw_string(font, p, text_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col.r, col.g, col.b, 1.0 - u))
