class_name FormatSweep
extends Node2D

signal sweep_started
signal sweep_finished(sweep: FormatSweep)

enum Phase { TELEGRAPH, SWEEPING, DONE }

var phase: Phase = Phase.TELEGRAPH
var horizontal: bool = true # true = sweeps along X (vertical beam), false = sweeps along Y (horizontal beam)
var direction: float = 1.0  # +1 or -1
var telegraph_timer: float = 2.0
var beam_pos: float = 0.0
var beam_speed: float = 340.0
var beam_half_width: float = 28.0
var arena_half: Vector2 = Vector2(640.0, 430.0)
var alive: bool = true
var _time: float = 0.0
var _damaged_ids: Dictionary = {}


func configure(p_arena_half: Vector2, is_horizontal: bool, dir: float, difficulty: float) -> void:
	arena_half = p_arena_half
	horizontal = is_horizontal
	direction = 1.0 if dir >= 0.0 else -1.0
	telegraph_timer = maxf(1.45, 2.05 - difficulty * 0.08)
	beam_speed = 325.0 + minf(difficulty * 24.0, 140.0)
	beam_pos = (-arena_half.x if horizontal else -arena_half.y) * direction
	phase = Phase.TELEGRAPH
	alive = true
	_damaged_ids.clear()
	z_index = 25


func step_sweep(delta: float, units: Array[BackupUnit]) -> void:
	if not alive:
		return
	_time += delta

	if phase == Phase.TELEGRAPH:
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			phase = Phase.SWEEPING
			sweep_started.emit()
	elif phase == Phase.SWEEPING:
		beam_pos += direction * beam_speed * delta
		var limit := (arena_half.x if horizontal else arena_half.y) + 60.0
		# Damage non-ZIP backups caught in the format beam
		for u in units:
			if not is_instance_valid(u) or not u.alive:
				continue
			var uid := u.get_instance_id()
			if _damaged_ids.has(uid):
				continue
			var coord := u.position.x if horizontal else u.position.y
			if absf(coord - beam_pos) <= beam_half_width + u.radius * 0.7:
				_damaged_ids[uid] = true
				if u.is_zip:
					# ZIP archives resist Format Sweep!
					u.take_damage(24.0)
				else:
					u.take_damage(86.0)
		if (direction > 0.0 and beam_pos > limit) or (direction < 0.0 and beam_pos < -limit):
			phase = Phase.DONE
			alive = false
			sweep_finished.emit(self)
			queue_free()
			return

	queue_redraw()


func _draw() -> void:
	if not alive:
		return
	var pulse := 0.55 + 0.45 * sin(_time * 24.0)

	if phase == Phase.TELEGRAPH:
		var band_w := 76.0
		var rect: Rect2
		if horizontal:
			var edge_x := -arena_half.x if direction > 0.0 else arena_half.x - band_w
			rect = Rect2(edge_x, -arena_half.y, band_w, arena_half.y * 2.0)
		else:
			var edge_y := -arena_half.y if direction > 0.0 else arena_half.y - band_w
			rect = Rect2(-arena_half.x, edge_y, arena_half.x * 2.0, band_w)
		draw_rect(rect, Color(1.0, 0.08, 0.22, 0.24 * pulse))
		draw_rect(rect, Color(1.0, 0.14, 0.28, 0.9 * pulse), false, 3.0)
		var font := ThemeDB.fallback_font
		if font != null:
			var label_pos := rect.get_center() + Vector2(-72.0, 4.0)
			draw_string(font, label_pos, "FORMAT C: /Q >>", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GameConstants.COL_WHITE)
	elif phase == Phase.SWEEPING:
		var rect: Rect2
		var core_rect: Rect2
		if horizontal:
			rect = Rect2(beam_pos - beam_half_width, -arena_half.y, beam_half_width * 2.0, arena_half.y * 2.0)
			core_rect = Rect2(beam_pos - 6.0, -arena_half.y, 12.0, arena_half.y * 2.0)
		else:
			rect = Rect2(-arena_half.x, beam_pos - beam_half_width, arena_half.x * 2.0, beam_half_width * 2.0)
			core_rect = Rect2(-arena_half.x, beam_pos - 6.0, arena_half.x * 2.0, 12.0)
		draw_rect(rect, Color(1.0, 0.08, 0.25, 0.42))
		draw_rect(core_rect, Color(1.0, 0.85, 0.92, 0.95))
		draw_rect(rect, GameConstants.COL_CRIMSON, false, 2.5)
