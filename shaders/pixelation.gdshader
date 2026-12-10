shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_scale : hint_range(0.25, 1.0) = 0.6;

void fragment() {
	vec2 tex_size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 virtual_res = max(vec2(1.0), tex_size * clamp(pixel_scale, 0.25, 1.0));
	vec2 grid_uv = (floor(SCREEN_UV * virtual_res) + 0.5) / virtual_res;
	grid_uv = clamp(grid_uv, SCREEN_PIXEL_SIZE * 0.5, vec2(1.0) - SCREEN_PIXEL_SIZE * 0.5);
	COLOR = textureLod(screen_texture, grid_uv, 0.0);
}
