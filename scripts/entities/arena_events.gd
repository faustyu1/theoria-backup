class_name ArenaEventNode
extends Node2D

signal memory_shard_collected(node: ArenaEventNode)
signal pagefile_captured(node: ArenaEventNode)
signal recycle_fed(node: ArenaEventNode, kb_gained: int, jackpot: bool)

enum Kind { MEMORY_SHARD, PAGEFILE_NODE, RECYCLE_BIN }

var kind: Kind = Kind.MEMORY_SHARD
var radius: float = 20.0
var lifetime: float = 35.0
var alive: bool = true
var progress: float = 0.0 # Pagefile capture 0..1
var recycled_count: int = 0
var _time: float = 0.0


func configure(p_kind: Kind, pos: Vector2) -> void:
	kind = p_kind
	position = pos
	alive = true
	progress = 0.0
	recycled_count = 0
	z_index = 4
	match kind:
		Kind.MEMORY_SHARD:
			radius = 18.0
			lifetime = 45.0
		Kind.PAGEFILE_NODE:
			radius = 84.0
			lifetime = 26.0
		Kind.RECYCLE_BIN:
			radius = 56.0
			lifetime = 28.0


func step_event(delta: float, host: BackupUnit, swarm: SwarmManager, magnet_radius: float) -> void:
	if not alive:
		return
	_time += delta
	lifetime -= delta
	if lifetime <= 0.0:
		alive = false
		queue_free()
		return

	match kind:
		Kind.MEMORY_SHARD:
			if host != null and is_instance_valid(host) and host.alive:
				var diff := host.position - position
				var d := diff.length()
				if d < magnet_radius and d > 0.1:
					position += (diff / d) * 280.0 * delta
				if d <= host.radius + radius + 8.0:
					alive = false
					memory_shard_collected.emit(self)
					queue_free()
					return
		Kind.PAGEFILE_NODE:
			var inside_power := 0.0
			for u in swarm.get_alive_units():
				if u.position.distance_to(position) <= radius:
					inside_power += 1.0 if u.is_host else 0.22
			if inside_power > 0.0:
				progress = minf(1.0, progress + delta * minf(0.28 + inside_power * 0.12, 0.55))
				if progress >= 1.0:
					alive = false
					pagefile_captured.emit(self)
					queue_free()
					return
			else:
				progress = maxf(0.0, progress - delta * 0.08)
		Kind.RECYCLE_BIN:
			for u in swarm.get_alive_units():
				if u.is_host or u.is_zip or u.generation < 3:
					continue
				var diff := position - u.position
				var d := diff.length()
				if d < radius * 1.45 and d > 1.0:
					u.position += (diff / d) * 140.0 * delta
				if d <= 32.0:
					swarm.recycle_unit(u)
					recycled_count += 1
					var jackpot := (recycled_count >= 4)
					recycle_fed.emit(self, 18, jackpot)
					if jackpot:
						alive = false
						queue_free()
						return
					break

	queue_redraw()


func _draw() -> void:
	if not alive:
		return
	var fade := clampf(lifetime / 3.0, 0.0, 1.0)
	var font := ThemeDB.fallback_font

	match kind:
		Kind.MEMORY_SHARD:
			var s := radius * (1.0 + 0.12 * sin(_time * 7.0))
			draw_circle(Vector2.ZERO, s * 1.9, Color(1.0, 0.80, 0.15, 0.20 * fade))
			var pts := PackedVector2Array()
			for i in 4:
				var a := float(i) * PI * 0.5 + _time * 1.5
				pts.append(Vector2.from_angle(a) * s)
			draw_colored_polygon(pts, Color(1.0, 0.82, 0.20, 0.90 * fade))
			var cl := pts.duplicate()
			cl.append(pts[0])
			draw_polyline(cl, Color(1.0, 1.0, 1.0, fade), 2.4)
			if font != null:
				draw_string(font, Vector2(-38.0, -s - 8.0), "MEMORY SHARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.90, 0.45, fade))
		Kind.PAGEFILE_NODE:
			draw_circle(Vector2.ZERO, radius, Color(0.0, 0.95, 0.55, (0.10 + progress * 0.16) * fade))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(0.22, 1.0, 0.45, 0.75 * fade), 2.2)
			if progress > 0.01:
				draw_arc(Vector2.ZERO, radius - 6.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 36, GameConstants.COL_CYAN, 4.0)
			if font != null:
				draw_string(font, Vector2(-46.0, 4.0), "SWAP GATE %d%%" % int(progress * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.7, 1.0, 0.85, fade))
		Kind.RECYCLE_BIN:
			draw_circle(Vector2.ZERO, radius, Color(0.65, 0.18, 1.0, 0.14 * fade))
			draw_arc(Vector2.ZERO, radius, _time * 2.2, _time * 2.2 + 4.4, 28, GameConstants.COL_VIOLET, 2.8)
			draw_arc(Vector2.ZERO, radius * 0.6, -_time * 3.0, -_time * 3.0 + 4.0, 22, GameConstants.COL_ORANGE, 2.2)
			if font != null:
				draw_string(font, Vector2(-44.0, 4.0), "RECYCLE %d/4" % recycled_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.75, 1.0, fade))
