class_name GloveCursor
extends CanvasLayer
## Procedural 1930s Rubber Hose cartoon white-glove cursor with 3 states:
## POINT (default), OPEN_HAND (hovering cube/buttons/slots), GRAB_FIST (LMB/RMB drag/press).

enum State {
	POINT,
	OPEN_HAND,
	GRAB_FIST,
}

const TEX_SIZE := 96
const DISPLAY_SCALE := 0.48
const INK_COL := Color("#18100A")
const GLOVE_WHITE := Color("#FFFDF4")
const GLOVE_SHADE := Color("#E6DCC2")
const CUFF_WHITE := Color("#F7F0DC")
const CUFF_SHADE := Color("#D6C7A8")

const HOTSPOTS: Dictionary = {
	State.POINT: Vector2(0.31, 0.06),
	State.OPEN_HAND: Vector2(0.49, 0.44),
	State.GRAB_FIST: Vector2(0.50, 0.48),
}

var _sprite: Sprite2D
var _textures: Dictionary = {}
var _current_state: int = State.POINT
var _mouse_inside_window: bool = true
var _scale_tween: Tween = null
var _state_scale: Vector2 = Vector2.ONE
var _target_rot: float = 0.0
var _query_callback: Callable = Callable()
var _tracked_pos: Vector2 = Vector2(-1, -1)


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_generate_all_textures()

	_sprite = Sprite2D.new()
	_sprite.name = "GloveSprite"
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)

	if get_viewport() != null:
		_tracked_pos = get_viewport().get_mouse_position()
	_apply_state(State.POINT, false)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_tracked_pos = (event as InputEventMouse).position
		if event is InputEventMouseMotion:
			_mouse_inside_window = true


func _exit_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func set_cursor_query(cb: Callable) -> void:
	_query_callback = cb


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_inside_window = false
		if _sprite != null:
			_sprite.visible = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif what == NOTIFICATION_WM_MOUSE_ENTER or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_mouse_inside_window = true
		if _sprite != null:
			_sprite.visible = true
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var mpos := _tracked_pos if _tracked_pos.x >= 0.0 else vp.get_mouse_position()
	var vp_rect := vp.get_visible_rect()
	var inside := _mouse_inside_window and vp_rect.has_point(mpos)
	if inside and Input.get_mouse_mode() != Input.MOUSE_MODE_HIDDEN:
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	_sprite.visible = inside
	if not inside:
		return

	var next_state: int = State.POINT
	if _query_callback.is_valid():
		next_state = int(_query_callback.call(mpos))
	if next_state != _current_state:
		_apply_state(next_state as State, true)

	var hs_norm: Vector2 = HOTSPOTS.get(_current_state, Vector2(0.23, 0.12))
	var hs_px := hs_norm * float(TEX_SIZE)
	var cur_scale := _state_scale * DISPLAY_SCALE
	_sprite.scale = cur_scale
	_sprite.offset = -hs_px
	_sprite.position = mpos
	_sprite.rotation = lerpf(_sprite.rotation, _target_rot, minf(1.0, delta * 22.0))


func _apply_state(new_state: int, animate: bool) -> void:
	_current_state = new_state
	if _sprite != null and _textures.has(new_state):
		_sprite.texture = _textures[new_state]

	match new_state:
		State.POINT:
			_target_rot = 0.0
		State.OPEN_HAND:
			_target_rot = -0.04
		State.GRAB_FIST:
			_target_rot = 0.05

	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	if not animate or not is_inside_tree():
		_state_scale = Vector2.ONE
		return

	var peak := Vector2(1.14, 0.90) if new_state == State.GRAB_FIST else Vector2(1.12, 1.12)
	_state_scale = peak
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "_state_scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _generate_all_textures() -> void:
	_textures[State.POINT] = _build_glove_texture(State.POINT)
	_textures[State.OPEN_HAND] = _build_glove_texture(State.OPEN_HAND)
	_textures[State.GRAB_FIST] = _build_glove_texture(State.GRAB_FIST)


func _build_glove_texture(pose: int) -> ImageTexture:
	var img := Image.create(TEX_SIZE, TEX_SIZE, true, Image.FORMAT_RGBA8)
	var px_size := 1.0 / float(TEX_SIZE)
	var outline_w := 0.036
	var aa := px_size * 1.35

	for y in range(TEX_SIZE):
		var v := (float(y) + 0.5) * px_size
		for x in range(TEX_SIZE):
			var u := (float(x) + 0.5) * px_size
			var p := Vector2(u, v)
			var sample := _sample_pose_pixel(p, pose, outline_w, aa)
			if sample.a > 0.001:
				img.set_pixel(x, y, sample)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _sample_pose_pixel(p: Vector2, pose: int, outline_w: float, aa: float) -> Color:
	var body_d := 1.0
	var cuff_d := 1.0
	var inner_ink_d := 1.0
	var crease_d := 1.0
	var shade_dir := (p.x - 0.5) * 0.45 + (p.y - 0.5) * 0.55

	match pose:
		State.POINT:
			# Pose from reference (angled pointing index, plump left thumb, 3 stepped curled knuckles)
			# matched 1:1 to OPEN_HAND / GRAB_FIST palm mass, dorsal strokes, and bottom cuff pill.
			var palm := _smin(_sd_capsule(p, Vector2(0.47, 0.48), Vector2(0.51, 0.62), 0.160), _sd_circle(p, Vector2(0.50, 0.56), 0.168), 0.04)
			var idx_f := _sd_capsule(p, Vector2(0.32, 0.14), Vector2(0.41, 0.44), 0.055)
			var th := _sd_capsule(p, Vector2(0.18, 0.45), Vector2(0.36, 0.56), 0.056)
			var curl1 := _sd_capsule(p, Vector2(0.495, 0.365), Vector2(0.495, 0.44), 0.052)
			var curl2 := _sd_capsule(p, Vector2(0.59, 0.385), Vector2(0.585, 0.45), 0.050)
			var curl3 := _sd_capsule(p, Vector2(0.675, 0.435), Vector2(0.665, 0.51), 0.047)

			body_d = _smin(palm, th, 0.028)
			body_d = _smin(body_d, idx_f, 0.022)
			body_d = _smin(body_d, curl1, 0.012)
			body_d = _smin(body_d, curl2, 0.012)
			body_d = _smin(body_d, curl3, 0.012)

			# Exact same creamy cuff pill style & position as OPEN_HAND / GRAB_FIST
			cuff_d = _sd_capsule(p, Vector2(0.36, 0.78), Vector2(0.64, 0.78), 0.066)

			# Three characteristic dorsal black strokes matching OPEN_HAND styling
			var s1 := _sd_capsule(p, Vector2(0.42, 0.52), Vector2(0.43, 0.63), 0.015)
			var s2 := _sd_capsule(p, Vector2(0.50, 0.50), Vector2(0.50, 0.62), 0.015)
			var s3 := _sd_capsule(p, Vector2(0.58, 0.52), Vector2(0.57, 0.63), 0.015)
			inner_ink_d = minf(s1, minf(s2, s3))

			# Short finger-valley & thumb-crotch separation ticks in the same ink style
			var cr_idx1 := _sd_capsule(p, Vector2(0.445, 0.375), Vector2(0.45, 0.435), 0.013)
			var cr_12 := _sd_capsule(p, Vector2(0.54, 0.385), Vector2(0.54, 0.44), 0.013)
			var cr_23 := _sd_capsule(p, Vector2(0.63, 0.425), Vector2(0.62, 0.475), 0.013)
			var cr_th := _sd_capsule(p, Vector2(0.285, 0.50), Vector2(0.355, 0.56), 0.013)
			crease_d = minf(minf(cr_idx1, cr_12), minf(cr_23, cr_th))

		State.OPEN_HAND:
			var palm := _smin(_sd_capsule(p, Vector2(0.49, 0.47), Vector2(0.50, 0.62), 0.165), _sd_circle(p, Vector2(0.50, 0.55), 0.172), 0.04)
			var th := _sd_capsule(p, Vector2(0.36, 0.57), Vector2(0.19, 0.44), 0.056)
			var f1 := _sd_capsule(p, Vector2(0.39, 0.43), Vector2(0.30, 0.18), 0.054)
			var f2 := _sd_capsule(p, Vector2(0.49, 0.40), Vector2(0.49, 0.12), 0.056)
			var f3 := _sd_capsule(p, Vector2(0.59, 0.43), Vector2(0.67, 0.19), 0.054)
			var f4 := _sd_capsule(p, Vector2(0.65, 0.51), Vector2(0.79, 0.35), 0.048)
			body_d = _smin(palm, th, 0.03)
			body_d = _smin(body_d, f1, 0.025)
			body_d = _smin(body_d, f2, 0.025)
			body_d = _smin(body_d, f3, 0.025)
			body_d = _smin(body_d, f4, 0.025)

			cuff_d = _sd_capsule(p, Vector2(0.36, 0.78), Vector2(0.64, 0.78), 0.066)

			var s1 := _sd_capsule(p, Vector2(0.42, 0.50), Vector2(0.43, 0.62), 0.015)
			var s2 := _sd_capsule(p, Vector2(0.50, 0.48), Vector2(0.50, 0.61), 0.015)
			var s3 := _sd_capsule(p, Vector2(0.58, 0.50), Vector2(0.57, 0.62), 0.015)
			inner_ink_d = minf(s1, minf(s2, s3))

			var cr_f12 := _sd_capsule(p, Vector2(0.43, 0.39), Vector2(0.44, 0.44), 0.013)
			var cr_f23 := _sd_capsule(p, Vector2(0.55, 0.39), Vector2(0.54, 0.44), 0.013)
			crease_d = minf(cr_f12, cr_f23)

		State.GRAB_FIST:
			var palm := _smin(_sd_capsule(p, Vector2(0.42, 0.53), Vector2(0.58, 0.53), 0.175), _sd_circle(p, Vector2(0.50, 0.55), 0.180), 0.04)
			var k1 := _sd_circle(p, Vector2(0.32, 0.37), 0.070)
			var k2 := _sd_circle(p, Vector2(0.44, 0.34), 0.074)
			var k3 := _sd_circle(p, Vector2(0.56, 0.35), 0.072)
			var k4 := _sd_circle(p, Vector2(0.67, 0.39), 0.064)
			var th_wrap := _sd_capsule(p, Vector2(0.31, 0.54), Vector2(0.46, 0.47), 0.062)
			body_d = minf(palm, minf(minf(k1, k2), minf(k3, k4)))
			body_d = _smin(body_d, th_wrap, 0.02)

			cuff_d = _sd_capsule(p, Vector2(0.35, 0.76), Vector2(0.65, 0.76), 0.066)

			var s1 := _sd_capsule(p, Vector2(0.42, 0.55), Vector2(0.43, 0.64), 0.015)
			var s2 := _sd_capsule(p, Vector2(0.50, 0.54), Vector2(0.50, 0.63), 0.015)
			var s3 := _sd_capsule(p, Vector2(0.58, 0.55), Vector2(0.57, 0.64), 0.015)
			inner_ink_d = minf(s1, minf(s2, s3))

			# Separation ink lines between curled knuckles & thumb wrap
			var cr1 := _sd_capsule(p, Vector2(0.38, 0.32), Vector2(0.38, 0.42), 0.014)
			var cr2 := _sd_capsule(p, Vector2(0.50, 0.31), Vector2(0.50, 0.42), 0.014)
			var cr3 := _sd_capsule(p, Vector2(0.62, 0.34), Vector2(0.61, 0.44), 0.014)
			var cr_th := _sd_capsule(p, Vector2(0.33, 0.48), Vector2(0.47, 0.45), 0.014)
			crease_d = minf(minf(cr1, cr2), minf(cr3, cr_th))

	var all_d := minf(body_d, cuff_d)
	var outer_alpha := 1.0 - smoothstep(outline_w - aa, outline_w + aa, all_d)
	if outer_alpha <= 0.001:
		return Color(0, 0, 0, 0)

	# Determine fill vs bold outer ink border
	var shade_t := clampf(shade_dir + 0.35, 0.0, 1.0)
	var body_col := GLOVE_WHITE.lerp(GLOVE_SHADE, shade_t * 0.65)
	var cuff_col := CUFF_WHITE.lerp(CUFF_SHADE, shade_t * 0.85)

	# Cuff sits in front/overlap with its own ink border against the palm
	var is_cuff_fill := smoothstep(aa, -aa, cuff_d)
	var is_cuff_outline := smoothstep(outline_w * 0.85 + aa, outline_w * 0.85 - aa, cuff_d) * smoothstep(-aa, aa, cuff_d)
	var is_body_fill := smoothstep(aa, -aa, body_d)

	var col := INK_COL
	if is_cuff_fill > 0.01:
		col = INK_COL.lerp(cuff_col, is_cuff_fill)
	elif is_body_fill > 0.01:
		col = INK_COL.lerp(body_col, is_body_fill)

	if is_cuff_outline > 0.01:
		col = col.lerp(INK_COL, is_cuff_outline)

	# Paint dorsal 3 strokes and knuckle/thumb creases inside glove fill
	var stroke_mask := 1.0 - smoothstep(-aa * 0.7, aa * 0.7, minf(inner_ink_d, crease_d))
	if stroke_mask > 0.01 and is_cuff_fill < 0.5:
		col = col.lerp(INK_COL, stroke_mask * is_body_fill)

	col.a = outer_alpha
	return col


static func _sd_circle(p: Vector2, c: Vector2, r: float) -> float:
	return p.distance_to(c) - r


static func _sd_capsule(p: Vector2, a: Vector2, b: Vector2, r: float) -> float:
	var pa := p - a
	var ba := b - a
	var denom := ba.dot(ba)
	var h := clampf(pa.dot(ba) / maxf(0.00001, denom), 0.0, 1.0)
	return (pa - ba * h).length() - r


static func _smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / maxf(0.0001, k), 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)
