shader_type canvas_item;
// Creases on a sheet of parchment. Only light colours are treated as paper:
// the ink outline and the shadow of the sheet pass through unchanged.

uniform float facet_size = 46.0; // pixels between creases
uniform float shade = 0.10; // how much the facets differ in light
uniform float crease = 0.20; // how dark the fold lines are
uniform float sheet_folds = 0.0; // the straight folds of a sheet that was once put in a pocket
uniform float roundness = 0.0; // 1: the squeezed sheet bulges, its lower side is dark
uniform vec2 sheet_size = vec2(200.0);
uniform vec2 seed = vec2(0.0);

const float SOFTNESS = 0.85; // 0: flat facets, 1: rounded waves

varying vec2 at;

void vertex() {
	at = VERTEX;
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// xy: tilt of the facet, z: distance to the nearest crease, w: height inside the facet
vec4 facets(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 near_offset = vec2(0.0);
	vec2 near_cell = vec2(0.0);
	float best = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + hash2(cell + g) - f;
			float d = dot(r, r);
			if (d < best) {
				best = d;
				near_offset = r;
				near_cell = g;
			}
		}
	}
	float edge = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 g = near_cell + vec2(float(x), float(y));
			vec2 r = g + hash2(cell + g) - f;
			if (dot(r - near_offset, r - near_offset) > 0.00001) {
				edge = min(edge, dot(0.5 * (near_offset + r), normalize(r - near_offset)));
			}
		}
	}
	vec2 tilt = hash2(cell + near_cell + 17.0) * 2.0 - 1.0;
	return vec4(tilt, edge, dot(tilt, near_offset));
}

float light_of(vec2 p, float size, float line_px, out float line) {
	vec4 f = facets(p / size + seed);
	float px = f.z * size;
	line = 1.0 - smoothstep(0.0, line_px, px);
	float flat_light = dot(f.xy, normalize(vec2(-0.6, -0.8))) + f.w * 1.1;
	float wave = f.w * 2.0;
	// A lit rim beside every fold makes it read as relief
	float rim = smoothstep(line_px * 0.8, line_px * 1.6, px) * (1.0 - smoothstep(line_px * 1.6, line_px * 3.6, px));
	return mix(flat_light, wave, SOFTNESS) * 0.85 + rim * 0.45;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash2(i).x, hash2(i + vec2(1.0, 0.0)).x, f.x), mix(hash2(i + vec2(0.0, 1.0)).x, hash2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

float fold_line(float d) {
	return exp(-d * d / 1.4) * -1.0 + exp(-(d - 2.4) * (d - 2.4) / 3.0) * 0.8 + sign(d) * 0.14;
}

void fragment() {
	vec4 base = COLOR;
	if (base.g > 0.5) {
		vec2 warp = vec2(sin(at.y * 0.045 + seed.x), cos(at.x * 0.04 + seed.y)) * 4.0;
		float line_a;
		float line_b;
		float big = light_of(at + warp, facet_size, 1.5, line_a);
		float small = light_of(at + warp * 1.7 + 91.0, facet_size * 0.45, 1.1, line_b);
		// The small creases gather in some places only
		float patchy = smoothstep(0.35, 0.75, 0.5 + 0.5 * sin(at.x * 0.031 + seed.x * 3.0) * cos(at.y * 0.037 - seed.y));
		float light = (big + small * (0.25 + 0.5 * patchy)) * shade;
		light -= (line_a + line_b * 0.6 * patchy) * crease;
		if (sheet_folds > 0.0) {
			float folds = fold_line(at.x - sheet_size.x * 0.5 + sin(at.y * 0.06) * 0.7);
			folds += fold_line(at.y - sheet_size.y * 0.34 + sin(at.x * 0.05) * 0.7);
			folds += fold_line(at.y - sheet_size.y * 0.67 - sin(at.x * 0.04) * 0.7);
			light += folds * sheet_folds;
		}
		vec2 c = at / sheet_size * 2.0 - 1.0;
		light -= roundness * (smoothstep(0.2, 1.1, c.y * 0.8 + c.x * 0.25) * 0.24 - smoothstep(0.3, 1.1, -c.y) * 0.06);
		vec3 warm = mix(vec3(0.72, 0.60, 0.42), vec3(1.10, 1.09, 1.05), clamp(0.5 + light * 1.6, 0.0, 1.0));
		vec3 mid = vec3(0.91, 0.845, 0.735);
		base.rgb *= 1.0 + warm - mid;
		// Worn sides: dirt gathers along the edge, and the top layer is rubbed off in patches
		vec2 e = min(at, sheet_size - at) + 3.0;
		float side = min(e.x, e.y);
		float blotch = noise(at * 0.075 + seed) * 0.65 + noise(at * 0.21 - seed) * 0.35;
		float dirt = 1.0 - smoothstep(0.0, 7.0 + 15.0 * blotch, side);
		base.rgb = mix(base.rgb, base.rgb * vec3(0.76, 0.62, 0.43), dirt * 0.85);
		float reach = 12.0 * smoothstep(0.42, 0.72, noise(at * 0.05 + seed * 2.0 + 40.0));
		float scratch = noise(vec2(at.x + at.y, at.y - at.x) * vec2(0.09, 0.62));
		float rubbed = (1.0 - smoothstep(reach * 0.55, reach + 0.01, side)) * smoothstep(0.30, 0.55, scratch) * step(0.5, reach);
		base.rgb = mix(base.rgb, vec3(1.0, 0.975, 0.90), rubbed * 0.85);
	}
	COLOR = base;
}
