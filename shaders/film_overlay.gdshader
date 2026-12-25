shader_type canvas_item;

uniform vec2 view_size = vec2(1152.0, 648.0);
uniform float grain_alpha = 0.036;
uniform float vignette_strength = 0.21;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = uv * view_size;

	// Animated 24fps-style gentle 1930s film grain (~38% softer so side cards stay bright & airy)
	float frame_tick = floor(TIME * 18.0);
	float n = hash12(floor(px * 0.85) + vec2(frame_tick * 17.3, frame_tick * 31.7));
	float speck = step(0.9975, hash12(floor(px * 0.45) + vec2(frame_tick * 7.1, frame_tick * 13.9))) * 0.06;

	// Gentle warm sepia vignette only at far screen corners
	vec2 d_uv = uv - vec2(0.5);
	float radial = length(d_uv * vec2(0.95, 1.08));
	float vig = smoothstep(0.55, 0.99, radial) * vignette_strength;

	vec3 grain_col = (n > 0.5) ? vec3(0.96, 0.88, 0.72) : vec3(0.10, 0.06, 0.04);
	float grain_w = grain_alpha * abs(n - 0.5) * 1.65 + speck;

	vec3 vig_col = vec3(0.10, 0.065, 0.038);
	vec3 out_col = mix(grain_col, vig_col, clamp(vig / max(vig + grain_w, 0.001), 0.0, 1.0));
	float out_alpha = clamp(max(vig, grain_w), 0.0, 0.26);

	COLOR = vec4(out_col, out_alpha);
}
