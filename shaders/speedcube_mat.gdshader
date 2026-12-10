shader_type canvas_item;

uniform vec2 view_size = vec2(1152.0, 648.0);

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float sd_hexagon(vec2 p, float r) {
	const vec3 k = vec3(-0.866025404, 0.5, 0.577350269);
	p = abs(p);
	p -= 2.0 * min(dot(k.xy, p), 0.0) * k.xy;
	p -= vec2(clamp(p.x, -k.z * r, k.z * r), r);
	return length(p) * sign(p.y);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 rotate2d(vec2 p, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void fragment() {
	vec2 px = UV * view_size;
	vec2 center = view_size * 0.5;

	// Table desk outside mat
	vec3 desk_col = vec3(0.025, 0.039, 0.062);

	// Rounded competition speedcubing mat bounds
	vec2 mat_half = view_size * 0.5 - vec2(16.0, 14.0);
	float d_mat = sd_rounded_box(px - center, mat_half, 26.0);

	// Soft drop shadow around mat edges on table
	float mat_shadow = exp(-max(d_mat, 0.0) * 0.16) * 0.55;
	vec3 col = mix(desk_col, vec3(0.008, 0.014, 0.024), mat_shadow);

	if (d_mat <= 1.5) {
		// Neoprene base gradient + micro-weave rubber texture
		vec2 cube_center = vec2(view_size.x * 0.5, view_size.y * 0.56);
		float radial = clamp(length((px - cube_center) / (view_size * 0.62)), 0.0, 1.0);
		vec3 mat_inner = vec3(0.062, 0.106, 0.156);
		vec3 mat_outer = vec3(0.039, 0.068, 0.106);
		vec3 mat_col = mix(mat_inner, mat_outer, smoothstep(0.0, 1.0, radial));

		// Fine neoprene cross-weave grain
		float weave = sin(px.x * 1.57) * cos(px.y * 1.57) * 0.0045;
		float grain = (hash21(floor(px * 0.75)) - 0.5) * 0.015;
		mat_col += vec3(weave + grain);

		// Subtle geometric background grid on mat
		vec2 grid_p = abs(fract((px - cube_center) / 48.0) - 0.5);
		float grid_line = 1.0 - smoothstep(0.0, 0.025, min(grid_p.x, grid_p.y));
		mat_col = mix(mat_col, vec3(0.11, 0.19, 0.28), grid_line * 0.09);

		// Central isometric hexagon landing zone under the 3D cube
		vec2 rel_cube = px - cube_center;
		vec2 hex_rot = vec2(rel_cube.y, rel_cube.x);
		float d_hex_outer = abs(sd_hexagon(hex_rot, 142.0));
		float d_hex_inner = abs(sd_hexagon(hex_rot, 126.0));
		float hex_ring = smoothstep(2.2, 0.4, d_hex_outer) * 0.24 + smoothstep(1.6, 0.3, d_hex_inner) * 0.14;
		mat_col = mix(mat_col, vec3(0.18, 0.38, 0.56), hex_ring);

		// Angled palm / hand placement pads on lower-left and lower-right mat area around the cube
		vec2 palm_offset = vec2(view_size.x * 0.145, view_size.y * 0.22);
		vec2 lp = rotate2d(px - (cube_center + vec2(-palm_offset.x, palm_offset.y)), -0.20);
		vec2 rp = rotate2d(px - (cube_center + vec2(palm_offset.x, palm_offset.y)), 0.20);
		float d_left_palm = sd_rounded_box(lp, vec2(46.0, 26.0), 14.0);
		float d_right_palm = sd_rounded_box(rp, vec2(46.0, 26.0), 14.0);
		float d_palm = min(d_left_palm, d_right_palm);

		float palm_fill = smoothstep(1.0, -2.0, d_palm) * 0.16;
		float palm_stroke = smoothstep(1.8, 0.3, abs(d_palm)) * 0.26;
		mat_col = mix(mat_col, vec3(0.10, 0.18, 0.28), palm_fill);
		mat_col = mix(mat_col, vec3(0.20, 0.42, 0.62), palm_stroke);

		// Subtle horizontal speedcubing axis line & timer calibration strip above/below cube
		float horiz_ticks = smoothstep(1.4, 0.2, abs(rel_cube.y)) * step(152.0, abs(rel_cube.x)) * step(abs(rel_cube.x), 215.0);
		mat_col = mix(mat_col, vec3(0.20, 0.40, 0.58), horiz_ticks * 0.18);

		// Timer zone outline below the cube (subtle rounded strip above BottomBar)
		vec2 timer_pos = px - vec2(view_size.x * 0.5, view_size.y * 0.855);
		float d_timer = sd_rounded_box(timer_pos, vec2(118.0, 14.0), 7.0);
		float timer_stroke = smoothstep(1.5, 0.3, abs(d_timer)) * 0.20;
		mat_col = mix(mat_col, vec3(0.22, 0.44, 0.64), timer_stroke);

		// Stitched/molded neoprene mat border
		float inner_seam = smoothstep(2.0, 0.4, abs(d_mat + 7.5)) * 0.36;
		float outer_rim = smoothstep(2.2, 0.4, abs(d_mat + 1.5)) * 0.52;
		mat_col = mix(mat_col, vec3(0.16, 0.32, 0.48), inner_seam);
		mat_col = mix(mat_col, vec3(0.02, 0.03, 0.05), outer_rim);

		float edge_aa = smoothstep(1.2, -1.0, d_mat);
		col = mix(col, mat_col, edge_aa);
	}

	COLOR = vec4(col, 1.0);
}
