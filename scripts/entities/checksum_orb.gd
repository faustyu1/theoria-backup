class_name ChecksumOrb
extends Node2D

signal collected(orb: ChecksumOrb)

var radius: float = 11.0
var lifetime: float = 16.0
var alive: bool = true
var _time: float = 0.0


func configure(pos: Vector2) -> void:
	position = pos
	lifetime = 16.0
	alive = true
	z_index = 9


func step_orb(delta: float, host: BackupUnit, magnet_radius: float = 175.0) -> bool:
	if not alive:
		return false
	_time += delta
	lifetime -= delta
	if lifetime <= 0.0:
		alive = false
		queue_free()
		return false

	if host != null and is_instance_valid(host) and host.alive:
		var diff := host.position - position
		var dist := diff.length()
		if dist < magnet_radius and dist > 0.1:
			var pull := lerpf(440.0, 140.0, dist / magnet_radius)
			position += (diff / dist) * pull * delta
		if dist <= host.radius + radius + 6.0:
			alive = false
			collected.emit(self)
			queue_free()
			return true

	queue_redraw()
	return false


func _draw() -> void:
	if not alive:
		return
	var fade := clampf(lifetime / 2.5, 0.0, 1.0)
	var pulse := 1.0 + 0.14 * sin(_time * 8.0)
	var r := radius * pulse
	draw_circle(Vector2.ZERO, r * 1.8, Color(0.0, 0.96, 1.0, 0.18 * fade))
	var pts := PackedVector2Array([
		Vector2(0.0, -r),
		Vector2(r, 0.0),
		Vector2(0.0, r),
		Vector2(-r, 0.0),
	])
	draw_colored_polygon(pts, Color(0.0, 0.96, 1.0, 0.85 * fade))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(1.0, 1.0, 1.0, fade), 2.0)
	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(-18.0, -r - 5.0), "SHA256", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.75, 1.0, 1.0, fade))
