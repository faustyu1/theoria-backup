shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float disk_usage : hint_range(0.0, 1.0) = 0.0;
uniform float glitch_level : hint_range(0.0, 1.0) = 0.0;
uniform vec2 arena_size = vec2(1500.0, 1000.0);
uniform vec3 theme_bg = vec3(0.032, 0.038, 0.072);
uniform vec3 theme_accent = vec3(0.0, 0.90, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 world_p = (uv - 0.5) * arena_size;

	// Subtle glitch wobble under high disk stress
	float row_id = floor(world_p.y / 32.0);
	float row_rnd = hash21(vec2(row_id, floor(time_sec * 10.0)));
	if (row_rnd > 1.0 - glitch_level * 0.22) {
		world_p.x += (row_rnd - 0.5) * 26.0 * glitch_level;
	}

	// Base act-themed cyber-obsidian background
	vec3 bg = theme_bg;

	// Square sector grid
	vec2 grid_cell = abs(fract(world_p / 80.0 - 0.5) - 0.5) / fwidth(world_p / 80.0);
	float grid_line = 1.0 - min(min(grid_cell.x, grid_cell.y), 1.0);

	// Sub-grid
	vec2 sub_cell = abs(fract(world_p / 20.0 - 0.5) - 0.5) / fwidth(world_p / 20.0);
	float sub_line = 1.0 - min(min(sub_cell.x, sub_cell.y), 1.0);

	// Concentric hard-drive platter tracks
	float r = length(world_p);
	float ring = smoothstep(0.955, 1.0, abs(sin(r * 0.032)));
	float angle = atan(world_p.y, world_p.x);
	float sweep_angle = mod(time_sec * 0.65, 6.2831853) - 3.1415926;
	float ang_diff = mod(angle - sweep_angle + 3.1415926, 6.2831853) - 3.1415926;
	float sweep_glow = exp(-abs(ang_diff) * 7.5) * smoothstep(900.0, 80.0, r);

	// Sector block flicker
	vec2 cell_id = floor(world_p / 80.0);
	float cell_hash = hash21(cell_id + floor(time_sec * 1.5) * 0.01);
	float cell_pulse = step(0.965 - disk_usage * 0.06, cell_hash) * 0.16;

	// Dynamic tint shifts from act theme -> crimson as disk fills
	vec3 accent_cool = theme_accent;
	vec3 accent_hot = vec3(1.0, 0.12, 0.48);
	vec3 accent = mix(accent_cool, accent_hot, smoothstep(0.65, 1.0, disk_usage));

	vec3 col = bg;
	col += accent * sub_line * 0.045;
	col += accent * grid_line * 0.16;
	col += accent * ring * 0.11;
	col += accent * sweep_glow * 0.18;
	col += accent * cell_pulse;

	// Darken softly near platter center emblem
	float center_ring = smoothstep(6.0, 0.0, abs(r - 48.0));
	col += accent * center_ring * 0.25;

	COLOR = vec4(col, 1.0);
}
