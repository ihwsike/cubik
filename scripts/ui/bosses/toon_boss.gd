class_name ToonBoss
extends BossActor
## A boss in the style of 1930s cartoons: thick ink, flat paint, pie-cut eyes, rubber-hose limbs
## and a bounce that never stops. A character builds its layers in _build() and moves in _animate().
## It is redrawn on every frame of the screen, so the motion is as smooth as the monitor allows.

## Seconds per bounce.
const BEAT := 0.62
const LAUGH := 11.0
## Bodies go on this far below the window sill: a jump must not lift the lower end into sight.
const HEM := 70.0
## Everything a boss may cover, relative to its origin.
const AREA := Rect2(-432, -396, 576, 492)

const INK := ToonHose.INK
const CREAM := Color("#F8EDD3")
const GLOVE := Color("#FBF4E2")
const GLOVE_SHADE := Color("#D9CDB4")
const MOUTH := Color("#5A1A1C")
const TONGUE := Color("#D9685F")
const GOLD := Color("#F2C14A")
const STEAM := Color("#FBF6EA")
const TEAR := Color("#8FD0EE")
const BRUISE := Color("#6B3F86")

## An outline with the part of it that lies in the shade.
class Shape:
	var points: PackedVector2Array
	var shade: Array[PackedVector2Array] = []


var time := 0.0
var frame_time := 0.0
## 0 = below the window sill, 1 = at full height.
var rise := 0.0
## 1 right after a hit, then down to 0.
var pain := 0.0
## The signature move: runs from 0 to 1 every few seconds, 0 between the moves.
var gag := 0.0
var look := Vector2.ZERO
var is_defeated := false
## Goes softly from 0 to 1 on defeat: ears and other loose parts sag.
var droop := 0.0
var mat_needed := false

var mood := Mood.CALM
## How much of each mood is on the face right now. The rest up to 1 is calm.
var anger := 0.0
var sorrow := 0.0
var mirth := 0.0
## 0 -> 1 when the boss gets its black eye and plasters. They stay until the next fight.
var bruises := 0.0
## The bounce, counted in beats. Moods change its tempo.
var beat := 0.0

## Set by a character.
var head_center := Vector2(0, -105)
var head_radius := 58.0
var gag_duration := 1.2
var gag_pause := Vector2(2.4, 4.5)
var defeated_height := 0.87

var _blink := 0.0
var _next_blink := 2.0
var _next_gag := 3.0
var _gag_time := -1.0
var _impact := 0.0
var _is_battered := false
var _outburst := 0.0 # 1 when the temper snaps, then down to 0
var _dizzy := 0.0
var _last_rise := 0.0
var _stretch := 0.0

var _view: SubViewport
var _picture: Sprite2D
var _shadows: Node2D
var _followers: Array[Node2D] = []
var _painted: Array[Node2D] = []
var _hoses: Array[ToonHose] = []
var _limb_tween: Tween
var _rise_tween: Tween
var _pain_tween: Tween


## Adds the layers from back to front.
func _build() -> void:
	pass


## Called before every drawing.
func _animate() -> void:
	pass


func _ready() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.msaa_2d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_picture = Sprite2D.new()
	_picture.centered = false
	_picture.position = AREA.position
	_picture.texture = _view.get_texture()
	# Colours in a transparent viewport are already multiplied by their alpha: without this
	# everything see-through (smoke, glow, the trace of a sword) would turn grey.
	var premultiplied := CanvasItemMaterial.new()
	premultiplied.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture.material = premultiplied
	add_child(_picture)
	get_viewport().size_changed.connect(_match_screen)
	_match_screen()

	_shadows = Node2D.new()
	_view.add_child(_shadows)
	add_layer(_paint_impact)
	_build()
	add_layer(_paint_dizzy)
	_draw_frame(0.0)


## The picture is drawn at the real screen resolution, so the ink stays sharp in any window.
func _match_screen() -> void:
	var zoom := maxf(1.0, get_viewport().get_screen_transform().get_scale().x)
	_view.size = Vector2i((AREA.size * zoom).ceil())
	_view.canvas_transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, -AREA.position * zoom)
	_picture.scale = Vector2.ONE / zoom


# ---------------------------------------------------------------------------------------------
# Life of a boss
# ---------------------------------------------------------------------------------------------

func enter() -> void:
	is_defeated = false
	mood = Mood.CALM
	anger = 0.0
	sorrow = 0.0
	mirth = 0.0
	bruises = 0.0
	_is_battered = false
	_outburst = 0.0
	pain = 0.0
	_dizzy = 0.0
	_next_gag = randf_range(3.0, 4.0)
	_picture.modulate = Color.WHITE
	rise = 0.0
	_last_rise = 0.0
	for hose in _hoses:
		hose.reach = 0.0
	_move_body(1.0, 0.75, 0.35, Tween.TRANS_BACK)
	_move_limbs(0.75, 1.0)


func hit(power: float) -> void:
	var strength := minf(power * 2.0, 1.0)
	_gag_time = -1.0
	_next_gag = randf_range(1.6, 3.0)
	if _pain_tween != null:
		_pain_tween.kill()
	pain = 1.0
	_impact = 1.0
	_pain_tween = create_tween().set_parallel(true)
	_pain_tween.tween_property(self, "pain", 0.0, 0.45 + strength * 0.3).set_delay(0.2)
	_pain_tween.tween_property(self, "_impact", 0.0, 0.38)
	_picture.modulate = Color(1.45, 1.3, 1.2)
	_pain_tween.tween_property(_picture, "modulate", Color.WHITE, 0.2)
	# The limbs jerk back and creep out again.
	if _limb_tween != null:
		_limb_tween.kill()
	_limb_tween = create_tween().set_parallel(true)
	for i in range(_hoses.size()):
		var full := _full_reach(_hoses[i])
		_limb_tween.tween_property(_hoses[i], "reach", full * lerpf(0.88, 0.6, strength), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_limb_tween.tween_property(_hoses[i], "reach", full, 0.8).set_delay(0.25 + 0.05 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func act() -> void:
	if not is_defeated and rise > 0.6:
		_gag_time = 0.0


func set_mood(new_mood: Mood) -> void:
	if mood == new_mood or is_defeated:
		return
	mood = new_mood
	if mood == Mood.SAD:
		_is_battered = true
	elif mood == Mood.CALM:
		_is_battered = false
	_move_limbs(0.2, 0.7)


func defeat() -> void:
	is_defeated = true
	_is_battered = true
	mood = Mood.CALM
	_gag_time = -1.0
	_move_limbs(0.35, 0.6)
	_move_body(defeated_height, 0.8, 0.45, Tween.TRANS_BOUNCE)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_dizzy", 1.0, 0.4).set_delay(0.7)
	tw.tween_property(_picture, "modulate", Color(0.84, 0.82, 0.82), 0.6).set_delay(0.5)


func set_mat_needed(needed: bool) -> void:
	if mat_needed != needed:
		mat_needed = needed
		_move_limbs(0.0, 0.45)


func _full_reach(hose: ToonHose) -> float:
	if is_defeated:
		return 0.0
	return 0.36 if mat_needed and hose.is_on_mat else 1.0


func _move_limbs(delay: float, duration: float) -> void:
	if _limb_tween != null:
		_limb_tween.kill()
	_limb_tween = create_tween().set_parallel(true)
	for i in range(_hoses.size()):
		_limb_tween.tween_property(_hoses[i], "reach", _full_reach(_hoses[i]), duration).set_delay(delay + 0.09 * i).set_trans(Tween.TRANS_BACK if not is_defeated else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _move_body(height: float, duration: float, delay: float, trans: Tween.TransitionType) -> void:
	if _rise_tween != null:
		_rise_tween.kill()
	_rise_tween = create_tween()
	_rise_tween.tween_property(self, "rise", height, duration).set_delay(delay).set_trans(trans).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_draw_frame(minf(delta, 0.1))


func _draw_frame(delta: float) -> void:
	time += delta
	frame_time = delta
	_feel(delta)
	droop = move_toward(droop, 1.0 if is_defeated else 0.0, delta * 2.2)

	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(1.8, 4.5)
	_blink = clampf(1.0 - absf(_next_blink - 0.1) / 0.1, 0.0, 1.0)

	_next_gag -= delta / feel(1.0, 0.6, 1.7, 1.0)
	if _next_gag <= 0.0 and _gag_time < 0.0 and not is_defeated and rise > 0.98 and mood != Mood.LAUGHING:
		_gag_time = 0.0
	if _gag_time >= 0.0:
		_gag_time += delta
		if _gag_time >= gag_duration:
			_gag_time = -1.0
			_next_gag = randf_range(gag_pause.x, gag_pause.y)
	gag = maxf(0.0, _gag_time) / gag_duration

	var to_mouse := (get_global_mouse_position() - to_global(head_center)) / 160.0
	var gaze := to_mouse.limit_length(1.0).lerp(Vector2(-0.25, 0.85), 0.75 * sorrow)
	look = look.lerp(gaze, 1.0 - exp(-7.0 * delta))
	# Fast moves stretch the body, a landing squashes it.
	var speed := (rise - _last_rise) / maxf(delta, 0.001)
	_last_rise = rise
	_stretch = lerpf(_stretch, clampf(speed * 0.07, -0.16, 0.24), 1.0 - exp(-22.0 * delta))

	var body := body_pose()
	for layer in _followers:
		layer.transform = body
	_animate()
	for hose in _hoses:
		hose.pose(delta)
	for layer in _painted:
		if not layer.has_meta("turn") or Engine.get_process_frames() % 2 == int(layer.get_meta("turn")):
			layer.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## The bounce of the whole body. A part with a [param lag] in seconds follows a little later.
func body_pose(lag: float = 0.0) -> Transform2D:
	var energy := lerpf(1.0, 0.35, droop) * feel(1.0, 1.35, 0.5, 1.2)
	var phase := (beat - lag / BEAT) * PI
	var up := absf(sin(phase))
	var squash := cos(phase * 2.0) * 0.030 * energy - _stretch
	squash += (absf(sin((time - lag) * LAUGH)) - 0.5) * 0.045 * mirth # ha-ha-ha
	squash += pain * 0.16 * absf(cos(time * 22.0))
	var shake := sin(time * 61.0) * (7.0 * pain + 5.0 * _outburst + 0.7 * anger)
	var size := 1.0 + 0.10 * _outburst
	return Transform2D(
		sin(phase) * 0.018 * energy + sin((time - lag) * 3.1) * 0.035 * mirth,
		Vector2(1.0 + squash, 1.0 - squash) * size,
		0.0,
		Vector2(shake, (1.0 - rise) * 215.0 - up * 5.0 * energy + 4.0 + 9.0 * sorrow - absf(sin((time - lag) * LAUGH)) * 5.0 * mirth)
	)


func _feel(delta: float) -> void:
	_outburst = move_toward(_outburst, 0.0, delta * 1.6)
	beat += delta / BEAT * feel(1.0, 1.5, 0.6, 1.3)
	bruises = lerpf(bruises, 1.0 if _is_battered else 0.0, 1.0 - exp(-9.0 * delta))
	if pain > 0.45 and not is_defeated: # first "ouch", then the feelings
		return
	var was_calm := anger < 0.02
	# All three are eased alike, so together they never exceed 1.
	var step := 1.0 - exp(-7.0 * delta)
	anger = lerpf(anger, 1.0 if mood == Mood.ANGRY else 0.0, step)
	sorrow = lerpf(sorrow, 1.0 if mood == Mood.SAD else 0.0, step)
	mirth = lerpf(mirth, 1.0 if mood == Mood.LAUGHING else 0.0, step)
	if was_calm and anger >= 0.02 and mood == Mood.ANGRY:
		_outburst = 1.0


## A value that depends on the mood.
func feel(calm: float, angry: float, sad: float, glad: float) -> float:
	return calm + (angry - calm) * anger + (sad - calm) * sorrow + (glad - calm) * mirth


func feel_color(calm: Color, angry: Color, sad: Color) -> Color:
	return calm.lerp(angry, anger).lerp(sad, sorrow)


## A line (a brow, lips) that bends with the mood.
func feel_line(calm: Array, angry: Array, sad: Array, glad: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(calm.size()):
		out.append(calm[i] + (angry[i] - calm[i]) * anger + (sad[i] - calm[i]) * sorrow + (glad[i] - calm[i]) * mirth)
	return out


## Opens and shuts the mouth of a laughing boss: ha-ha-ha.
func ha() -> float:
	return absf(sin(time * LAUGH + 0.6)) * mirth


## The middle of the head right now.
func head_position() -> Vector2:
	return body_pose() * head_center


## A smooth 0 -> 1 -> 0 inside a gag, from [param from] to [param to] of its time.
func gag_wave(from: float = 0.0, to: float = 1.0) -> float:
	var s := clampf(inverse_lerp(from, to, gag), 0.0, 1.0)
	return smoothstep(0.0, 0.34, s) * (1.0 - smoothstep(0.66, 1.0, s))


# ---------------------------------------------------------------------------------------------
# Building
# ---------------------------------------------------------------------------------------------

## A layer painted by [param paint]. With [param behind_sill] the window hides what is below it.
func add_layer(paint: Callable, follows_body: bool = false, behind_sill: bool = false) -> Node2D:
	var layer := Node2D.new()
	layer.draw.connect(paint.bind(layer))
	if behind_sill:
		_add_sill().add_child(layer)
	else:
		_view.add_child(layer)
	_painted.append(layer)
	if follows_body:
		_followers.append(layer)
	return layer


## A parent whose children are cut off at the window sill.
func _add_sill() -> Node2D:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = AREA.position
	clip.size = Vector2(AREA.size.x, -AREA.position.y)
	_view.add_child(clip)
	var origin := Node2D.new()
	origin.position = -AREA.position
	clip.add_child(origin)
	return origin


func add_hose(path: Array, width: float, tip_width: float, skin: Color, shade: Color, side: float = 1.0, on_mat: bool = false, behind_sill: bool = false) -> ToonHose:
	var hose := ToonHose.new()
	(_add_sill() if behind_sill else _view).add_child(hose)
	hose.setup(path, width, tip_width, skin, shade, side, null if behind_sill else _shadows)
	hose.speed = randf_range(1.5, 2.1)
	hose.is_on_mat = on_mat
	_hoses.append(hose)
	return hose


## A smooth closed outline. [param light] is the shift towards the lamp: the bigger, the wider the shade.
static func shape(ring: Array, light: Vector2 = Vector2(-6, -6), smooth: bool = true) -> Shape:
	var out := Shape.new()
	var n := ring.size()
	for i in range(n):
		if not smooth:
			out.points.append(ring[i])
			continue
		for k in range(6):
			out.points.append((ring[i] as Vector2).cubic_interpolate(ring[(i + 1) % n], ring[(i - 1 + n) % n], ring[(i + 2) % n], k / 6.0))
	if light != Vector2.ZERO:
		for part in Geometry2D.clip_polygons(out.points, Transform2D(0.0, light) * out.points):
			if part.size() > 3 and not Geometry2D.is_polygon_clockwise(part):
				out.shade.append(part)
	return out


## The same from the right half only, listed from top to bottom.
static func mirrored(half: Array, light: Vector2 = Vector2(-6, -6)) -> Shape:
	var ring := half.duplicate()
	for i in range(half.size() - 2, 0, -1):
		ring.append((half[i] as Vector2) * Vector2(-1, 1))
	return shape(ring, light)


# ---------------------------------------------------------------------------------------------
# Ink and paint
# ---------------------------------------------------------------------------------------------

## The line is thicker below and on the right, as drawn with a brush.
func paint(c: Node2D, s: Shape, fill: Color, shade: Color, line: float = 3.6) -> void:
	ink_line(c, Transform2D(0.0, Vector2(0.9, 1.5)) * s.points, line, true)
	c.draw_colored_polygon(s.points, fill)
	for part in s.shade:
		c.draw_colored_polygon(part, shade)
	ink_line(c, s.points, line * 0.8, true)


func ink_line(c: Node2D, points: PackedVector2Array, width: float, closed: bool = false, color: Color = INK) -> void:
	if closed:
		points = points.duplicate()
		points.append(points[0])
		points.append(points[1])
	c.draw_polyline(points, color, width)
	if not closed:
		c.draw_circle(points[0], width * 0.5, color)
		c.draw_circle(points[-1], width * 0.5, color)


## A smooth band along a line that gets thinner or wider. One draw call, without gaps at the bends.
func ribbon(c: Node2D, line: PackedVector2Array, from_width: float, to_width: float, color: Color) -> void:
	var count := line.size()
	if count < 2:
		return
	var points := PackedVector2Array()
	var order := PackedInt32Array()
	for i in range(count):
		var side := (line[mini(i + 1, count - 1)] - line[maxi(i - 1, 0)]).orthogonal().normalized() * lerpf(from_width, to_width, i / (count - 1.0)) * 0.5
		points.append(line[i] + side)
		points.append(line[i] - side)
		if i > 0:
			order.append_array([i * 2 - 2, i * 2 - 1, i * 2, i * 2 - 1, i * 2 + 1, i * 2])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), order, points, PackedColorArray([color]))
	c.draw_circle(line[0], from_width * 0.5, color)
	c.draw_circle(line[-1], to_width * 0.5, color)


static func ellipse(center: Vector2, radius: Vector2, tilt: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(28):
		out.append(center + (Vector2.from_angle(TAU * i / 28.0) * radius).rotated(tilt))
	return out


static func star(center: Vector2, radius: float, tilt: float, tips: int = 5, inner: float = 0.45) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(tips * 2):
		out.append(center + Vector2.from_angle(tilt + PI * i / tips) * radius * (1.0 if i % 2 == 0 else inner))
	return out


func inked(c: Node2D, points: PackedVector2Array, fill: Color, line: float = 3.0) -> void:
	c.draw_colored_polygon(points, fill)
	ink_line(c, points, line, true)


## A glossy spot on ink-black things and wet noses.
func glint(c: Node2D, center: Vector2, radius: Vector2, tilt: float = -0.6) -> void:
	c.draw_colored_polygon(ellipse(center, radius, tilt), Color(1, 1, 1, 0.85))


## Fused round strokes: fingers, claws, a fist. Each stroke is [from, to, radius].
func strokes(c: Node2D, list: Array, fill: Color, line: float = 2.8) -> void:
	for pass_nr in range(2):
		var color := INK if pass_nr == 0 else fill
		var grow := line if pass_nr == 0 else 0.0
		for s: Array in list:
			c.draw_line(s[0], s[1], color, (s[2] + grow) * 2.0)
			c.draw_circle(s[0], s[2] + grow, color)
			c.draw_circle(s[1], s[2] + grow, color)


## The pie-cut eye. [param lid] is how much of it is covered, [param tilt] > 0 looks angry.
func eye(c: Node2D, at: Vector2, radius: Vector2, side: float, lid_color: Color, lid: float = 0.0, tilt: float = 0.0, white: Color = CREAM) -> void:
	if side > 0.0 and bruises > 0.02: # the black eye
		c.draw_colored_polygon(ellipse(at + Vector2(2, radius.y * 0.24), radius * Vector2(1.26, 1.14) * lerpf(0.8, 1.0, bruises), 0.2), Color(BRUISE, 0.55 * bruises))
	if is_defeated:
		var d := radius * Vector2(0.75, 0.6)
		ink_line(c, PackedVector2Array([at - d, at + d]), 4.6)
		ink_line(c, PackedVector2Array([at + d * Vector2(1, -1), at + d * Vector2(-1, 1)]), 4.6)
		return
	if pain > 0.3: # > <
		ink_line(c, PackedVector2Array([at + Vector2(side * radius.x, -radius.y * 0.6), at + Vector2(-side * radius.x * 0.7, 0), at + Vector2(side * radius.x, radius.y * 0.6)]), 4.6)
		return
	if mirth > 0.5: # ^ ^
		var arc := PackedVector2Array()
		for i in range(9):
			var x := lerpf(-1.0, 1.0, i / 8.0)
			arc.append(at + Vector2(x * radius.x, radius.y * (0.32 - 0.72 * sqrt(maxf(0.0, 1.0 - x * x)))))
		ink_line(c, arc, 4.6)
		return
	lid = feel(lid, maxf(lid, 0.34), 0.32, lid)
	tilt = feel(tilt, 0.72, -0.62, tilt)
	white = white.lerp(Color("#FFB48E"), 0.75 * anger)
	var open := 1.0 - _blink
	if open < 0.2:
		ink_line(c, PackedVector2Array([at + Vector2(-radius.x, 1), at + Vector2(0, 5), at + Vector2(radius.x, 1)]), 4.0)
		return
	var ball := ellipse(at, Vector2(radius.x * (1.0 + _blink * 0.12), radius.y * open))
	c.draw_colored_polygon(ball, white)
	var pupil := at + look * radius * Vector2(0.34, 0.26 * open) + Vector2(0, radius.y * 0.08)
	var size := radius * Vector2(0.56, 0.62 * open) * (1.0 - 0.24 * anger)
	var pie := PackedVector2Array([pupil + Vector2(1, 0)])
	for i in range(21): # the slice is cut out towards the lamp
		var a := lerpf(-0.35, TAU - 1.15, i / 20.0)
		pie.append(pupil + Vector2.from_angle(a) * size)
	for part in Geometry2D.intersect_polygons(pie, ball):
		c.draw_colored_polygon(part, INK)
	if lid > 0.0:
		var y := lerpf(-radius.y, radius.y, lid) * open
		var slope := side * tilt * -radius.x
		var a := at + Vector2(-radius.x * 1.4, y + slope * -1.4)
		var b := at + Vector2(radius.x * 1.4, y + slope * 1.4)
		var cover := PackedVector2Array([a, b, b - Vector2(0, radius.y * 4), a - Vector2(0, radius.y * 4)])
		for part in Geometry2D.intersect_polygons(ball, cover):
			if part.size() > 2:
				c.draw_colored_polygon(part, lid_color)
		for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), ball):
			ink_line(c, part, 3.4)
	ink_line(c, ball, 3.2, true)


## A wide cartoon mouth. [param smile] bends it, [param open] is its height in the middle.
## Below 4 px it is a line, up to [param clench] the teeth are clenched, above it shows the tongue.
func mouth(c: Node2D, at: Vector2, half_width: float, smile: float, open: float, clench: float = 15.0, teeth: int = 6) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in range(15):
		var x := lerpf(-1.0, 1.0, i / 14.0)
		var arch := 1.0 - x * x
		var y := smile * arch
		if is_defeated:
			y = sin(x * 9.0 + time * 5.0) * 2.5
		top.append(at + Vector2(x * half_width, y))
		bottom.append(at + Vector2(x * half_width, y + open * pow(arch, 0.55)))
	for side in [0, 14]: # cheek folds
		var end: Vector2 = top[side]
		var out := -1.0 if side == 0 else 1.0
		if smile > 0.0 and not is_defeated:
			ink_line(c, PackedVector2Array([end + Vector2(out * 1, -6), end + Vector2(out * 4, 0), end + Vector2(out * 1, 5)]), 2.8)
	if open < 4.0 or is_defeated:
		ink_line(c, top, 3.6)
		return
	var ring := top.duplicate()
	var back := bottom.duplicate()
	back.reverse()
	ring.append_array(back.slice(1, 14))
	if open <= clench:
		c.draw_colored_polygon(ring, CREAM)
		for i in range(1, teeth):
			var k := roundi(14.0 * i / teeth)
			ink_line(c, PackedVector2Array([top[k], bottom[k]]), 1.8)
		var middle := PackedVector2Array()
		for i in range(1, 14):
			middle.append(top[i].lerp(bottom[i], 0.55))
		ink_line(c, middle, 1.8)
	else:
		c.draw_colored_polygon(ring, MOUTH)
		for part in Geometry2D.intersect_polygons(ring, ellipse(at + Vector2(0, smile + open * 1.02), Vector2(half_width * 0.55, open * 0.42))):
			c.draw_colored_polygon(part, TONGUE)
		var bite := top.duplicate()
		for i in range(13, 0, -1):
			bite.append(top[i].lerp(bottom[i], minf(0.34, 9.0 / open)))
		c.draw_colored_polygon(bite, CREAM)
		ink_line(c, bite, 1.6, true)
	ink_line(c, ring, 3.4, true)


## A hand at the end of a hose, x along the arm. Kinds: "open", "grip", "point".
## [param flip] puts the thumb on the other side.
func hand(c: Node2D, at: Transform2D, kind: String, fill: Color, size: float = 1.0, flip: float = 1.0, claw: Color = Color.TRANSPARENT) -> void:
	c.draw_set_transform_matrix(at * Transform2D(0.0, Vector2(size, size * flip), 0.0, Vector2.ZERO))
	var list: Array = [[Vector2(9, 0), Vector2(14, 0), 10.0]]
	var tips: Array[Vector2] = []
	for i in range(3):
		var side := i - 1.0
		var base := Vector2(18, side * 7.6)
		if kind == "grip" or (kind == "point" and i != 1):
			list.append([base, base + Vector2(5, side), 5.0])
			if claw.a > 0.0:
				inked(c, PackedVector2Array([base + Vector2(7, side - 3.6), base + Vector2(19, side * 1.6), base + Vector2(7, side + 3.6)]), claw, 1.8)
			continue
		var angle := side * 0.42 + sin(time * 5.0 - i * 1.1) * 0.16
		tips.append(base + Vector2.from_angle(angle) * (21.0 if i == 1 else 18.0))
		list.append([base, tips[-1], 4.3])
	var thumb := Vector2(12, -20) if kind != "grip" else Vector2(24, -13)
	list.append([Vector2(8, -8), thumb, 4.6])
	if claw.a > 0.0:
		for tip in tips:
			var ahead := (tip - Vector2(14, tip.y * 0.6)).normalized()
			inked(c, PackedVector2Array([tip + ahead.orthogonal() * 5.0, tip + ahead * 15.0, tip - ahead.orthogonal() * 5.0]), claw, 1.8)
	strokes(c, list, fill)
	if fill == GLOVE:
		for y: float in [-5.0, 0.0, 5.0]:
			c.draw_line(Vector2(7, y * 0.8), Vector2(14, y), INK, 1.8)
		inked(c, ellipse(Vector2(-1, 0), Vector2(5.5, 11)), fill, 2.8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Fingers over the window sill: the boss is climbing out.
func sill_hand(c: Node2D, x: float, fill: Color, claw: Color = Color.TRANSPARENT) -> void:
	if rise < 0.45:
		return
	# The fingers drum on the wood, one after another.
	var list: Array = [[Vector2(x - 12, -15), Vector2(x + 12, -15), 8.0]]
	for i in range(4):
		var lift := maxf(0.0, sin(time * 7.0 - i * 0.8 + x)) * feel(4.0, 7.0, 0.0, 6.0) * smoothstep(feel(0.35, -0.6, 0.35, -0.6), 0.9, sin(time * 1.9 + x))
		var at := Vector2(x - 16.5 + i * 11.0, (1.0 if claw.a == 0.0 else -2.0) - lift + (2.0 if i in [1, 2] else 0.0))
		list.append([at - Vector2(0, 13), at, 4.8])
		if claw.a > 0.0:
			inked(c, PackedVector2Array([at + Vector2(-4, 3), at + Vector2(0, 10), at + Vector2(4, 3)]), claw, 1.8)
	strokes(c, list, fill)


## A short puff of round smoke; [param age] goes from 0 to 1.
func puff(c: Node2D, at: Vector2, radius: float, age: float, fill: Color = CREAM) -> void:
	var r := radius * sin(PI * clampf(age * 0.8 + 0.2, 0.0, 1.0))
	if r < 1.0:
		return
	strokes(c, [[at, at, r], [at + Vector2(-r * 0.9, r * 0.3), at + Vector2(-r * 0.9, r * 0.3), r * 0.65], [at + Vector2(r * 0.9, r * 0.2), at + Vector2(r * 0.9, r * 0.2), r * 0.7]], fill, 2.4)


# ---------------------------------------------------------------------------------------------
# Signs of the mood
# ---------------------------------------------------------------------------------------------

## Jets of steam out of the ears of an angry boss.
func steam(c: Node2D, right: Vector2, left: Vector2 = Vector2.INF) -> void:
	if anger < 0.15 or is_defeated:
		return
	if left == Vector2.INF:
		left = right * Vector2(-1, 1)
	for side: float in [-1.0, 1.0]:
		var from := right if side > 0.0 else left
		for i in range(3):
			var age := fmod(time * 1.25 + i / 3.0 + side * 0.13, 1.0)
			puff(c, from + Vector2(side * 38.0 * age, -20.0 * age * age), (5.0 + 8.0 * age) * anger, age, STEAM)


## A tear wells up under the eye and rolls down.
func tear(c: Node2D, at: Vector2, delay: float = 0.0, fall: float = 56.0) -> void:
	if sorrow < 0.1 or is_defeated or pain > 0.3:
		return
	var age := fmod(time * 0.55 + delay, 1.0)
	var well := smoothstep(0.0, 0.4, age)
	var drop := maxf(0.0, (age - 0.4) / 0.6)
	var r := 5.4 * well * (1.0 - smoothstep(0.8, 1.0, drop)) * sorrow
	if r < 1.0:
		return
	at.y += fall * drop * drop
	var outline := PackedVector2Array([at + Vector2(0, -r * 2.2)])
	for i in range(13):
		outline.append(at + Vector2.from_angle(lerpf(-0.5, PI + 0.5, i / 12.0)) * r)
	inked(c, outline, TEAR, 2.0)
	glint(c, at + Vector2(-r * 0.35, r * 0.1), Vector2(r * 0.22, r * 0.4), 0.2)


## Two crossed strips of sticking plaster.
func plaster(c: Node2D, at: Vector2, angle: float, size: float = 1.0) -> void:
	size *= bruises
	if size < 0.08:
		return
	for turn: float in [-0.75, 0.75]:
		var on := Transform2D(angle + turn, Vector2.ONE * size, 0.0, at)
		var strip := PackedVector2Array()
		for i in range(16):
			var a := TAU * i / 16.0
			strip.append(Vector2(signf(cos(a)) * 9.0, 0) + Vector2.from_angle(a) * 5.4)
		inked(c, on * strip, Color("#F0C99A"), 2.2)
		for hole: Vector2 in [Vector2(-10, -1.6), Vector2(-10, 1.8), Vector2(10, -1.6), Vector2(10, 1.8)]:
			c.draw_circle(on * hole, 0.9 * size, Color("#A9764C"))
	inked(c, Transform2D(angle, Vector2.ONE * size, 0.0, at) * PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)]), CREAM, 1.4)


func _paint_impact(c: Node2D) -> void:
	if _impact <= 0.02:
		return
	var center := head_position()
	var size := head_radius * (1.25 + 0.75 * (1.0 - _impact))
	inked(c, star(center, size * 1.25, time * 9.0, 11, 0.66), CREAM, 4.0)
	inked(c, star(center, size * 0.98, -time * 9.0, 11, 0.66), GOLD, 3.0)


func _paint_dizzy(c: Node2D) -> void:
	if _dizzy < 0.05:
		return
	var center := head_position() - Vector2(0, head_radius * 0.95)
	for i in range(4):
		var a := time * 3.4 + TAU * i / 4.0
		var at := center + Vector2(cos(a) * head_radius * 0.95, sin(a) * 13.0)
		inked(c, star(at, (12.0 + 3.0 * sin(a)) * _dizzy, time * 2.0 + i), GOLD, 2.4)
