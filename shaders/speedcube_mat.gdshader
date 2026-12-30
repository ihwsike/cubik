shader_type canvas_item;

uniform vec2 view_size = vec2(1152.0, 648.0);
// How much of the cafe gives way to the scenery of a boss behind this picture.
uniform float scenery = 0.0;
// Colours of the cafe: they change with every stage.
uniform vec3 tile_light = vec3(0.425, 0.328, 0.225);
uniform vec3 tile_dark = vec3(0.145, 0.095, 0.062);
uniform vec3 wall_tint = vec3(1.0);
uniform vec3 wood_tint : source_color = vec3(1.0);
uniform vec3 felt_tint : source_color = vec3(1.0);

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

float smooth_checker(vec2 uv, float blur_px) {
	vec2 w = fract(uv) - 0.5;
	vec2 s = smoothstep(-blur_px, blur_px, w) - smoothstep(0.5 - blur_px, 0.5 + blur_px, w);
	float gx = abs(sin(uv.x * 3.14159265));
	float gy = abs(sin(uv.y * 3.14159265));
	// Softly anti-aliased checkerboard weight in [0, 1]
	float cx = smoothstep(-blur_px, blur_px, sin(uv.x * 3.14159265));
	float cy = smoothstep(-blur_px, blur_px, sin(uv.y * 3.14159265));
	return mix(cx, 1.0 - cx, cy) * (0.85 + 0.15 * clamp(gx + gy, 0.0, 1.0));
}

void fragment() {
	vec2 px = UV * view_size;
	vec2 uv = UV;

	// -------------------------------------------------------------------------
	// 1. Brighter, High-Contrast 1930s Retro Cafe / Arcade Interior Backdrop
	// -------------------------------------------------------------------------
	vec3 wall_dark = vec3(0.215, 0.140, 0.088) * wall_tint;
	vec3 wall_warm = vec3(0.365, 0.232, 0.138) * wall_tint;
	vec3 col = mix(wall_warm, wall_dark, smoothstep(0.08, 0.72, length(uv - vec2(0.22, 0.14))));

	// Richer vertical wooden wainscoting panels on upper & side walls
	float plank = sin(px.x * 0.085);
	float plank_seam = smoothstep(0.90, 0.99, abs(plank));
	float wood_grain_wall = sin(px.y * 0.045 + sin(px.x * 0.03) * 2.5) * 0.018;
	float horizon_y = 0.36;

	if (uv.y < horizon_y) {
		col = mix(col, vec3(0.14, 0.085, 0.052) * wall_tint, plank_seam * 0.56);
		col += vec3(wood_grain_wall);

		// Sunlit arched cafe window silhouettes (bright warm golden-cream glow)
		vec2 win_l = (px - vec2(view_size.x * 0.17, view_size.y * 0.16)) / vec2(105.0, 128.0);
		float win_glow_l = exp(-dot(win_l, win_l) * 1.35);
		vec2 win_r = (px - vec2(view_size.x * 0.84, view_size.y * 0.18)) / vec2(115.0, 128.0);
		float win_glow_r = exp(-dot(win_r, win_r) * 1.65) * 0.58;
		col += vec3(0.56, 0.38, 0.16) * (win_glow_l + win_glow_r) * 0.68;

		// Warm amber sconce lamps in soft bokeh
		vec2 lamp_pos = (px - vec2(view_size.x * 0.5, view_size.y * 0.12)) / vec2(150.0, 56.0);
		col += vec3(0.42, 0.27, 0.11) * exp(-dot(lamp_pos, lamp_pos) * 1.8) * 0.48;
	} else {
		// Perspective 1930s checkerboard floor (~35% brighter & sharper contrast)
		float depth_t = clamp((uv.y - horizon_y) / (1.0 - horizon_y), 0.03, 1.0);
		vec2 floor_p = vec2((uv.x - 0.5) / mix(0.38, 1.0, depth_t) * 9.5, 2.2 / depth_t);
		float blur_amt = mix(0.40, 0.10, depth_t);
		float chk = smooth_checker(floor_p, blur_amt);
		vec3 floor_col = mix(tile_dark, tile_light, chk);
		// Distance cafe haze blending cleanly into wall dado rail
		float rail = smoothstep(0.018, 0.0, abs(uv.y - horizon_y));
		col = mix(floor_col, wall_dark * 0.92, smoothstep(0.18, 0.0, uv.y - horizon_y));
		col = mix(col, vec3(0.46, 0.31, 0.16), rail * 0.78);
	}

	// Warm golden sunbeams streaming from upper-left window across room
	vec2 beam_p = rotate2d(uv - vec2(0.14, 0.06), -0.58);
	float ray1 = exp(-pow((beam_p.x - 0.06) * 4.5, 2.0));
	float ray2 = exp(-pow((beam_p.x - 0.28) * 5.2, 2.0)) * 0.75;
	float ray3 = exp(-pow((beam_p.x + 0.12) * 6.0, 2.0)) * 0.48;
	float beam_mask = smoothstep(-0.05, 0.25, beam_p.y) * smoothstep(1.35, 0.25, beam_p.y);
	float shimmer = 0.94 + 0.06 * sin(TIME * 0.7 + beam_p.x * 8.0);
	col += vec3(0.48, 0.33, 0.14) * (ray1 + ray2 + ray3) * beam_mask * shimmer * 0.38;

	// Lighter cozy outer vignette so checkerboard floor & panels stay vivid and readable
	float room_vig = smoothstep(0.48, 1.02, length(uv - vec2(0.5, 0.54)));
	col = mix(col, vec3(0.10, 0.065, 0.042), room_vig * 0.28);

	// -------------------------------------------------------------------------
	// 2. Central Polished Mahogany Cafe Table Surface
	// -------------------------------------------------------------------------
	vec2 table_center = vec2(view_size.x * 0.5, view_size.y * 0.56);
	vec2 table_half = mix(vec2(view_size.x * 0.305, view_size.y * 0.405), vec2(262.0, 232.0), smoothstep(0.0, 1.0, scenery));
	float d_table = sd_rounded_box(px - table_center, table_half, 34.0);

	// Soft warm floor shadow under the mahogany tabletop
	float table_shadow = exp(-max(d_table, 0.0) * 0.065) * 0.55;
	col = mix(col, vec3(0.055, 0.032, 0.020), table_shadow);

	if (d_table <= 2.0) {
		float t_rad = clamp(length((px - table_center) / (table_half * 1.15)), 0.0, 1.0);
		vec3 wood_light = vec3(0.365, 0.222, 0.132);
		vec3 wood_dark = vec3(0.220, 0.128, 0.072);
		vec3 wood_col = mix(wood_light, wood_dark, smoothstep(0.0, 1.0, t_rad));

		// Subtle mahogany wood grain lines
		float grain_wave = sin(px.y * 0.055 + sin(px.x * 0.016) * 2.8) * 0.5 + 0.5;
		float grain_fine = sin(px.y * 0.22 + sin(px.x * 0.04) * 1.6) * 0.014;
		wood_col = mix(wood_col, wood_col * 0.82, grain_wave * 0.30) + vec3(grain_fine);

		// Mahogany bevel edge + brighter brass inlay trim around tabletop rim
		float table_rim_dark = smoothstep(3.2, 0.5, abs(d_table + 1.0)) * 0.85;
		float table_brass_trim = smoothstep(2.2, 0.4, abs(d_table + 8.0)) * 0.62;
		wood_col = mix(wood_col, vec3(0.085, 0.048, 0.028), table_rim_dark);
		wood_col = mix(wood_col, vec3(0.82, 0.62, 0.28), table_brass_trim);

		wood_col *= mix(vec3(1.0), wood_tint * 1.6, scenery);
		float table_aa = smoothstep(1.6, -1.0, d_table);
		col = mix(col, wood_col, table_aa);
	}

	// -------------------------------------------------------------------------
	// 3. Vintage Brass-Rimmed Speedcubing Felt Mat on Table Center
	// -------------------------------------------------------------------------
	vec2 mat_half = vec2(238.0, 206.0);
	float d_mat = sd_rounded_box(px - table_center, mat_half, 28.0);

	// Crisp cartoon/vintage drop shadow under mat on wood
	float mat_drop = smoothstep(5.0, -1.0, sd_rounded_box(px - (table_center + vec2(3.0, 4.0)), mat_half, 28.0)) * 0.48;
	col = mix(col, vec3(0.06, 0.035, 0.02), mat_drop * step(0.0, d_mat));

	if (d_mat <= 2.0) {
		float m_rad = clamp(length((px - table_center) / (mat_half * 1.1)), 0.0, 1.0);
		// Deep dark smoky espresso-olive velvet keeps all 6 vintage cube pigments high-contrast
		vec3 felt_inner = vec3(0.105, 0.140, 0.122);
		vec3 felt_outer = vec3(0.068, 0.092, 0.080);
		vec3 mat_col = mix(felt_inner, felt_outer, smoothstep(0.0, 1.0, m_rad));

		// Subtle woven felt texture
		float weave = sin(px.x * 1.57) * cos(px.y * 1.57) * 0.004;
		float noise = (hash21(floor(px * 0.75)) - 0.5) * 0.014;
		mat_col += vec3(weave + noise);

		// Delicate vintage isometric brass hexagon frame under the 3D cube
		vec2 rel_cube = px - table_center;
		vec2 hex_rot = vec2(rel_cube.y, rel_cube.x);
		float d_hex_outer = abs(sd_hexagon(hex_rot, 136.0));
		float d_hex_inner = abs(sd_hexagon(hex_rot, 124.0));
		float hex_ring = smoothstep(2.0, 0.4, d_hex_outer) * 0.34 + smoothstep(1.4, 0.3, d_hex_inner) * 0.18;
		mat_col = mix(mat_col, vec3(0.82, 0.64, 0.28), hex_ring);

		// Twin recessed vintage Stackmat tactile sockets on bottom-left & bottom-right of mat
		vec2 lp = rotate2d(px - (table_center + vec2(-134.0, 136.0)), -0.18);
		vec2 rp = rotate2d(px - (table_center + vec2(134.0, 136.0)), 0.18);
		float d_palm = min(sd_rounded_box(lp, vec2(74.0, 29.0), 14.0), sd_rounded_box(rp, vec2(74.0, 29.0), 14.0));
		mat_col = mix(mat_col, vec3(0.038, 0.048, 0.042), smoothstep(1.5, -2.0, d_palm) * 0.68);
		mat_col = mix(mat_col, vec3(0.76, 0.58, 0.24), smoothstep(1.8, 0.3, abs(d_palm)) * 0.42);

		// Art Deco brass double border + dark ink outline around the cubing mat
		float brass_outer = smoothstep(2.8, 0.5, abs(d_mat + 4.0));
		float brass_inner = smoothstep(1.6, 0.3, abs(d_mat + 11.0)) * 0.65;
		float ink_edge = smoothstep(2.2, 0.4, abs(d_mat + 0.8));
		vec3 brass_tone = mix(vec3(0.68, 0.48, 0.18), vec3(0.92, 0.76, 0.38), smoothstep(0.0, 1.0, 0.5 - uv.y + 0.5));
		mat_col = mix(mat_col, brass_tone, clamp(brass_outer * 0.90 + brass_inner * 0.55, 0.0, 1.0));
		mat_col = mix(mat_col, vec3(0.11, 0.07, 0.045), ink_edge * 0.95);

		mat_col *= mix(vec3(1.0), felt_tint * 1.6, scenery);
		float edge_aa = smoothstep(1.5, -1.0, d_mat);
		col = mix(col, mat_col, edge_aa);
	}

	// Outside the table only its shadow stays.
	float table_mask = smoothstep(1.6, -1.0, d_table);
	COLOR = vec4(mix(col, mix(vec3(0.03, 0.02, 0.02), col, table_mask), scenery), mix(1.0, max(table_mask, exp(-max(d_table, 0.0) * 0.075) * 0.62), scenery));
}
