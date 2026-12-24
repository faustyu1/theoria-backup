shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float glitch_intensity : hint_range(0.0, 1.5) = 0.03;
uniform float rgb_shift : hint_range(0.0, 0.05) = 0.0009;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.08;
uniform float oom_danger : hint_range(0.0, 1.0) = 0.0;
uniform float invert_flash : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = floor(time_sec * 18.0);
	float t_fast = floor(time_sec * 42.0);

	// Horizontal glitch slice tearing
	float band = floor(uv.y * 28.0);
	float band_noise = hash12(vec2(band, t));
	float tear_mask = step(1.0 - clamp(glitch_intensity * 0.42, 0.0, 0.72), band_noise);
	float tear_offset = (hash12(vec2(band * 3.7, t_fast)) - 0.5) * 0.075 * glitch_intensity * tear_mask;

	// Micro jitter on severe glitch or OOM
	float fine_band = floor(uv.y * 140.0);
	float fine_noise = hash12(vec2(fine_band, t_fast));
	float micro_tear = (fine_noise - 0.5) * 0.012 * max(glitch_intensity - 0.2, 0.0);

	vec2 displaced_uv = vec2(clamp(uv.x + tear_offset + micro_tear, 0.001, 0.999), uv.y);

	// Chromatic aberration (subtle normally, sharp split on glitch hits)
	float shift = rgb_shift + max(glitch_intensity - 0.06, 0.0) * 0.0085 + oom_danger * 0.005;
	vec2 r_uv = vec2(clamp(displaced_uv.x + shift, 0.001, 0.999), displaced_uv.y);
	vec2 b_uv = vec2(clamp(displaced_uv.x - shift, 0.001, 0.999), displaced_uv.y);

	float r = texture(screen_texture, r_uv).r;
	float g = texture(screen_texture, displaced_uv).g;
	float b = texture(screen_texture, b_uv).b;
	vec3 col = vec3(r, g, b);

	// Occasional corrupted magenta/cyan glitch block tint on torn bands
	if (tear_mask > 0.5 && glitch_intensity > 0.28) {
		float block_hue = hash12(vec2(floor(uv.x * 16.0), band + t));
		if (block_hue > 0.78) {
			col = mix(col, vec3(1.0, 0.05, 0.65), 0.35 * clamp(glitch_intensity, 0.0, 1.0));
		} else if (block_hue < 0.14) {
			col = mix(col, vec3(0.0, 0.96, 1.0), 0.32 * clamp(glitch_intensity, 0.0, 1.0));
		}
	}

	// Digital static snow
	float grain = hash12(uv * vec2(640.0, 360.0) + vec2(time_sec * 97.0, time_sec * 53.0));
	float snow_strength = 0.014 + glitch_intensity * 0.055 + oom_danger * 0.07;
	col += (grain - 0.5) * snow_strength;

	// CRT scanlines
	float scan = sin(uv.y * 720.0 * 3.14159) * 0.5 + 0.5;
	col *= 1.0 - scanline_strength * (1.0 - scan);

	// Vignette + OOM red danger pulse
	vec2 centered = uv * 2.0 - 1.0;
	float dist = dot(centered, centered);
	float vignette = 1.0 - clamp(dist * 0.14, 0.0, 0.28);
	col *= vignette;

	if (oom_danger > 0.01) {
		float pulse = 0.5 + 0.5 * sin(time_sec * 16.0);
		float edge = smoothstep(0.35, 1.35, dist);
		col = mix(col, vec3(1.0, 0.06, 0.22), edge * oom_danger * (0.28 + 0.32 * pulse));
	}

	// Host transfer / EMP brief flash invert
	if (invert_flash > 0.01) {
		vec3 inv_col = vec3(1.0) - col;
		col = mix(col, mix(inv_col, vec3(0.0, 0.96, 1.0), 0.25), clamp(invert_flash, 0.0, 1.0));
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
