class_name ToonHose
extends Node2D
## A rubber-hose limb: an arm, a tail, a neck or a tentacle. It is a smooth curve that sways,
## stretches out of its root and can bend from its first pose into a second one.

const INK := Color("#1B1210")
const OUTLINE := 3.2
const SHADOW := Color(0.02, 0.01, 0.02, 0.38)
const SEGMENTS := 42

## 0 = hidden in the root, 1 = the full drawn curve.
var reach := 0.0
## 0 = the first pose, 1 = the second one.
var bend := 0.0
var sway := 0.12
var speed := 1.5
## Moves the root together with the body it grows from.
var root_shift := Vector2.ZERO
## Pulled back, a tentacle rolls up. A neck only gets shorter.
var rolls_up := true
## Lies on the cube mat and has to leave it when the mat is needed.
var is_on_mat := false

var _poses: Array[PackedFloat32Array] = []
var _steps: Array[float] = []
var _root: Vector2
var _curl := 0.0
var _phase := randf() * TAU
var _shown_bend := 0.0
var _shown_sway := 0.0
var _width := 0.0
var _tip_width := 0.0
var _side := 1.0
var _suckers_color := Color.TRANSPARENT
var _points := PackedVector2Array()
var _shadow: Line2D
var _ink: Line2D
var _skin: Line2D
var _shade: Line2D
var _shade_width := 0.36
var _has_belly := false
var _suckers: Node2D


## [param side] is 1 or -1: which side of the hose is in the shade.
func setup(path: Array, width: float, tip_width: float, skin: Color, shade: Color, side: float, shadow_parent: Node2D = null, outline: float = OUTLINE) -> void:
	_width = width
	_tip_width = tip_width
	_side = side
	_points.resize(SEGMENTS + 1)
	add_pose(path)
	if shadow_parent != null:
		_shadow = _add_line(SHADOW, 1.0, outline, shadow_parent)
		_shadow.position = Vector2(4, 8)
	_ink = _add_line(INK, 1.0, outline, self)
	_skin = _add_line(skin, 1.0, 0.0, self)
	_shade = _add_line(shade, _shade_width, 0.0, self)
	_shade.begin_cap_mode = Line2D.LINE_CAP_NONE
	_suckers = Node2D.new()
	_suckers.draw.connect(_draw_suckers)
	add_child(_suckers)


## A path is a rough list of points, the hose is a smooth curve through them.
func add_pose(path: Array) -> void:
	var curve := Curve2D.new()
	for i in range(path.size()):
		var tangent: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) / 6.0
		curve.add_point(path[i], -tangent, tangent)
	var length := curve.get_baked_length()
	var headings := PackedFloat32Array()
	var from: Vector2 = path[0]
	for i in range(1, SEGMENTS + 1):
		var to := curve.sample_baked(length * i / SEGMENTS)
		headings.append((to - from).angle())
		from = to
	if _poses.is_empty():
		_root = path[0]
		# While it is pulled back, the hose rolls up the same way its drawn tip curls.
		_curl = signf(angle_difference(headings[SEGMENTS - 5], headings[SEGMENTS - 1]))
	_poses.append(headings)
	_steps.append(length / SEGMENTS)


func add_suckers(color: Color) -> void:
	_suckers_color = color


## A wide pale band instead of a thin shade, like the belly of a snake.
func set_belly(color: Color, share: float) -> void:
	_has_belly = true
	_shade.default_color = color
	_shade_width = share
	_shade.width = _width * share


func _add_line(color: Color, share: float, grow: float, parent: Node2D) -> Line2D:
	var line := Line2D.new()
	line.width = _width * share + grow * 2.0
	var taper := Curve.new()
	taper.add_point(Vector2(0, 1))
	taper.add_point(Vector2(1, clampf((_tip_width * share + grow * 2.0) / line.width, 0.02, 1.0)))
	line.width_curve = taper
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	parent.add_child(line)
	return line


## Every change of pose, sway or speed is eased, so the hose never jumps.
func pose(delta: float) -> void:
	_phase += speed * delta
	var ease_in := 1.0 - exp(-16.0 * delta)
	_shown_bend = lerpf(_shown_bend, bend, ease_in)
	_shown_sway = lerpf(_shown_sway, sway, ease_in)
	visible = reach > 0.03
	if _shadow != null:
		_shadow.visible = visible
	if not visible:
		return
	var step := _steps[0]
	if _poses.size() > 1:
		step = lerpf(step, _steps[1], _shown_bend)
	var at := _root + root_shift
	_points[0] = at
	for i in range(SEGMENTS):
		var s := float(i + 1) / SEGMENTS
		var heading := _poses[0][i]
		if _poses.size() > 1:
			heading = lerp_angle(heading, _poses[1][i], _shown_bend)
		heading += sin(_phase - s * 4.5) * _shown_sway * s
		if rolls_up:
			heading += _curl * (1.0 - reach) * 3.2 * s * s
		at += Vector2.from_angle(heading) * step * reach
		_points[i + 1] = at
	_ink.points = _points
	_skin.points = _points
	if _shadow != null:
		_shadow.points = _points
	var band := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		band.append(_points[i] + normal(i) * _side * width_at(i) * (0.5 - _shade_width * 0.5))
	_shade.points = band
	if _suckers_color.a > 0.0:
		_suckers.queue_redraw()


func repaint(skin: Color, shade: Color) -> void:
	_skin.default_color = skin
	if not _has_belly:
		_shade.default_color = shade


## Where the hand goes: the end of the hose, x along it.
func tip() -> Transform2D:
	return Transform2D((_points[SEGMENTS] - _points[SEGMENTS - 2]).angle(), _points[SEGMENTS])


func point(i: int) -> Vector2:
	return _points[i]


func width_at(i: int) -> float:
	return lerpf(_width, _tip_width, float(i) / SEGMENTS)


func normal(i: int) -> Vector2:
	var k := maxi(i, 1)
	return (_points[k] - _points[k - 1]).orthogonal().normalized()


func _draw_suckers() -> void:
	if reach < 0.3 or _suckers_color.a == 0.0:
		return
	for i in range(5, SEGMENTS, 3):
		var r := width_at(i) * 0.19
		if r < 1.3:
			break
		var at := _points[i] + normal(i) * _side * width_at(i) * 0.24
		_suckers.draw_circle(at, r + 1.4, INK)
		_suckers.draw_circle(at, r, _suckers_color)


## The bend that is drawn right now, after easing.
func shown_bend() -> float:
	return _shown_bend
