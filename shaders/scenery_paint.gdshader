shader_type canvas_item;
// Turns flat shapes into a painted backdrop: wobbly edges, soft blur, paper and pigment.

uniform vec2 area = vec2(1152.0, 648.0); // size of the picture in interface pixels
uniform float corner = 0.0; // rounded corners, in interface pixels

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * area;
	vec2 wobble = vec2(noise(px * 0.11), noise(px * 0.11 + 70.0)) - 0.5;
	wobble += (vec2(noise(px * 0.4 + 11.0), noise(px * 0.4 + 90.0)) - 0.5) * 0.5;
	vec2 at = UV + wobble * 2.2 / area;
	vec2 blur = 0.75 / area;
	vec3 paint = texture(TEXTURE, at).rgb * 0.4;
	paint += texture(TEXTURE, at + vec2(blur.x, blur.y)).rgb * 0.15;
	paint += texture(TEXTURE, at + vec2(-blur.x, blur.y)).rgb * 0.15;
	paint += texture(TEXTURE, at + vec2(blur.x, -blur.y)).rgb * 0.15;
	paint += texture(TEXTURE, at + vec2(-blur.x, -blur.y)).rgb * 0.15;
	float pigment = noise(px * 0.035) * 0.6 + noise(px * 0.13 + 30.0) * 0.4;
	paint *= 0.88 + 0.24 * pigment;
	paint *= 0.97 + 0.06 * hash(floor(px * 1.6));
	vec2 q = abs(px - area * 0.5) - area * 0.5 + corner;
	float edge = length(max(q, 0.0)) - corner;
	COLOR = vec4(paint, 1.0 - smoothstep(-0.7, 0.3, edge) * step(0.001, corner));
}
