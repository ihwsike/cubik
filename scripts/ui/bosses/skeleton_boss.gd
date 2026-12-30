extends ToonBoss
## "Белая грань": a cheerful skeleton knight with a notched sword, a dented helmet and a pot lid for a shield.
## Signature move: a mighty swing. It is so mighty that his own skull pops up and spins around.

const SKIN := Color("#F3E9D0")
const SHADE := Color("#C9B68F")
const HOLLOW := Color("#2C2030")
const IRON := Color("#8C98A6")
const IRON_SHADE := Color("#5C6776")
const STEEL := Color("#D5E1E8")
const STEEL_SHADE := Color("#98ABB8")
const PLUME := Color("#C93F36")
const PLUME_SHADE := Color("#8C2529")
const WOOD := Color("#9A6338")

var _skull := mirrored([Vector2(0, -166), Vector2(34, -160), Vector2(55, -136), Vector2(54, -108), Vector2(44, -93), Vector2(36, -90), Vector2(33, -77), Vector2(16, -73), Vector2(0, -73)], Vector2(-8, -6))
var _jaw := mirrored([Vector2(0, -68), Vector2(20, -69), Vector2(36, -78), Vector2(36, -64), Vector2(24, -50), Vector2(0, -45)], Vector2(-5, -4))
var _torso := mirrored([Vector2(0, -42), Vector2(30, -42), Vector2(47, -28), Vector2(50, 12), Vector2(46, HEM), Vector2(0, HEM)], Vector2.ZERO)
var _helmet := shape([Vector2(-52, 0), Vector2(-50, -20), Vector2(-34, -42), Vector2(-14, -50), Vector2(-4, -44), Vector2(8, -51), Vector2(34, -41), Vector2(50, -20), Vector2(52, 0), Vector2(0, 7)], Vector2(-8, -5))
var _plume := shape([Vector2(0, -46), Vector2(4, -66), Vector2(22, -82), Vector2(46, -82), Vector2(66, -66), Vector2(72, -44), Vector2(56, -54), Vector2(52, -44), Vector2(40, -56), Vector2(32, -46), Vector2(22, -56), Vector2(10, -42)], Vector2(-5, -6))
var _blade := shape([Vector2(-10, -16), Vector2(-11, -44), Vector2(-5, -49), Vector2(-11, -55), Vector2(-12, -92), Vector2(-3, -118), Vector2(8, -96), Vector2(9, -80), Vector2(3, -75), Vector2(10, -69), Vector2(10, -38), Vector2(5, -34), Vector2(10, -29), Vector2(10, -16)], Vector2(-7, 0), false)
var _arm: ToonHose
var _lid_arm: ToonHose
var _skin := SKIN
var _shade := SHADE
## The swing of the sword, and the spin of the skull that follows it.
var _swing := 0.0
var _spin := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/battlefield_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -112)
	head_radius = 60.0
	gag_duration = 1.9
	gag_pause = Vector2(1.6, 3.4)
	_arm = add_hose([Vector2(-46, -30), Vector2(-80, -4), Vector2(-108, -22), Vector2(-108, -56)], 9.0, 8.0, SKIN, SHADE, 1.0)
	_arm.add_pose([Vector2(-46, -30), Vector2(-84, -18), Vector2(-120, -50), Vector2(-124, -92)])
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	_lid_arm = add_hose([Vector2(46, -30), Vector2(76, -2), Vector2(100, -12), Vector2(106, -34)], 9.0, 8.0, SKIN, SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#F2D3B0"), Color("#DDE0DC"))
	_shade = feel_color(SHADE, Color("#C08A63"), Color("#A3AFB4"))
	for limb: ToonHose in [_arm, _lid_arm]:
		limb.repaint(_skin, _shade)
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)
	var strength := 1.0 - 0.75 * sorrow
	_swing = (smoothstep(0.0, 0.22, gag) * (1.0 - smoothstep(0.26, 0.36, gag)) * 0.45 - smoothstep(0.26, 0.36, gag) * (1.0 - smoothstep(0.62, 0.9, gag)) * 1.45) * strength
	_spin = smoothstep(0.32, 0.84, gag) if sorrow < 0.5 else 0.0
	_arm.sway = 0.05
	_arm.bend = clampf(feel(0.0, 0.85, -0.3, 0.6) + gag_wave(0.0, 0.5) * strength, -0.3, 1.0)
	_lid_arm.sway = 0.06


## How high the skull is above its neck right now.
func _hop() -> float:
	return 40.0 * sin(PI * _spin) + 16.0 * pain * absf(cos(time * 17.0)) + 5.0 * ha()


func _bone(c: Node2D, points: PackedVector2Array, width: float, color: Color) -> void:
	c.draw_polyline(points, INK, width + 5.0)
	for end in [points[0], points[-1]]:
		c.draw_circle(end, width * 0.5 + 2.5, INK)
		c.draw_circle(end, width * 0.5, color)
	c.draw_polyline(points, color, width)


func _paint_body(c: Node2D) -> void:
	paint(c, _torso, HOLLOW, HOLLOW, 4.0)
	# The spine shows behind the ribs and stretches when the skull jumps.
	for i in range(6):
		inked(c, ellipse(Vector2(0, 40.0 - i * 13.0), Vector2(7.5, 5.2)), _shade, 2.6)
	var links := 3 + roundi(_hop() / 11.0)
	for i in range(links):
		var up := float(i) / (links - 1)
		inked(c, ellipse(Vector2(sin(time * 9.0 + i) * _hop() * 0.05, lerpf(-40.0, -60.0 - _hop(), up)), Vector2(7.5, 5.2)), _skin, 2.6)
	for i in range(6):
		var y := -29.0 + i * 13.5
		var breath := 1.0 + 0.025 * sin(beat * PI + i * 0.4)
		for side: float in [-1.0, 1.0]:
			var rib := PackedVector2Array()
			for k in range(7):
				var s := k / 6.0
				rib.append(Vector2(side * 43.0 * breath * sin(s * PI * 0.5) + side * 3.0, y + 10.0 * (1.0 - cos(s * PI * 0.62)) - 3.0 * s))
			_bone(c, rib, 4.6, _skin)
	inked(c, PackedVector2Array([Vector2(-6, -38), Vector2(6, -38), Vector2(5, 14), Vector2(0, 22), Vector2(-5, 14)]), _skin, 2.8)
	for side: float in [-1.0, 1.0]: # collar bones and shoulders
		_bone(c, PackedVector2Array([Vector2(side * 5, -39), Vector2(side * 25, -45), Vector2(side * 44, -36)]), 5.0, _skin)
		inked(c, ellipse(Vector2(side * 47, -32), Vector2(9.5, 9)), _skin, 3.2)
	steam(c, Vector2(58, -112) - Vector2(0, _hop()))


func _paint_head(c: Node2D) -> void:
	var lift := _hop()
	var pivot := Vector2(0, -108)
	# The skull turns around its own axis, so it gets narrow and shows the back of the head.
	var turn := cos(_spin * TAU * 2.0)
	var is_back := turn < 0.0
	var wide := maxf(0.16, absf(turn))
	c.draw_set_transform_matrix(Transform2D(0.0, Vector2(0, -lift)) * Transform2D(0.10 * sin(beat * PI) * (0.5 + 0.8 * mirth) - 0.10 * sorrow, Vector2(wide, 1.0), 0.0, pivot) * Transform2D(0.0, -pivot))
	if is_back:
		paint(c, _jaw, _shade, _shade.darkened(0.15), 3.6)
		paint(c, _skull, _skin, _shade, 4.2)
		ink_line(c, PackedVector2Array([Vector2(-20, -128), Vector2(-8, -118), Vector2(-12, -106), Vector2(2, -96)]), 2.2)
	else:
		_paint_face(c)
	_paint_helmet(c)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_face(c: Node2D) -> void:
	var is_hurt := pain > 0.3 or is_defeated
	var chatter := absf(sin(time * 23.0))
	var gape := maxf(0.0, feel(4.0, 3.0 + 5.0 * chatter, 1.0 + 3.5 * absf(sin(time * 8.0)), 6.0) + 15.0 * ha() + 13.0 * pain + 9.0 * _spin * (1.0 - _spin) * 4.0 + 5.0 * droop)
	# The jaw hangs under the skull on nothing at all.
	c.draw_colored_polygon(PackedVector2Array([Vector2(-32, -82), Vector2(32, -82), Vector2(30, -60 + gape), Vector2(-30, -60 + gape)]), HOLLOW)
	var slack := Transform2D(0.06 * sin(time * 5.0) * mirth + 0.16 * droop, Vector2(2.0 * sin(time * 23.0) * anger, gape))
	var jaw := Shape.new()
	jaw.points = slack * _jaw.points
	for part in _jaw.shade:
		jaw.shade.append(slack * part)
	paint(c, jaw, _skin, _shade, 3.6)
	_teeth(c, slack, -69.0, -8.0, 5)
	paint(c, _skull, _skin, _shade, 4.2)
	_teeth(c, Transform2D.IDENTITY, -76.0, 9.0, 6)
	# Cheek bones and a crack
	for side: float in [-1.0, 1.0]:
		ink_line(c, PackedVector2Array([Vector2(side * 47, -99), Vector2(side * 38, -93), Vector2(side * 30, -93)]), 2.4, false, _shade.darkened(0.35))
	ink_line(c, PackedVector2Array([Vector2(47, -132), Vector2(39, -128), Vector2(42, -120), Vector2(35, -115)]), 2.2)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(side * 22, -115)
		c.draw_colored_polygon(ellipse(at + Vector2(side * 1.5, 1), Vector2(18.5, 21), side * 0.18), _shade if is_hurt or mirth > 0.5 else HOLLOW)
		ink_line(c, ellipse(at + Vector2(side * 1.5, 1), Vector2(18.5, 21), side * 0.18), 3.0, true)
		# One eye is bigger than the other: he is a bit silly
		eye(c, at, Vector2(12.5, 15.5) if side < 0.0 else Vector2(10.5, 12.5), side, _shade, 0.06, 0.0, Color("#FFFBEA").lerp(Color("#FFC46B"), anger))
		if not is_hurt:
			var calm := [Vector2(9, -143 - 6.0 * _spin), Vector2(22, -149 - (4.0 if side < 0.0 else 0.0)), Vector2(36, -140)]
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(calm, [Vector2(5, -128), Vector2(22, -140), Vector2(40, -146)], [Vector2(8, -148), Vector2(22, -142), Vector2(38, -130)], calm), feel(4.4, 6.4, 4.4, 4.4))
		tear(c, Vector2(side * 24, -94), 0.25 + side * 0.25, 46.0)
	# The nose is a hole in the shape of a heart turned over
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, -99), Vector2(7, -88), Vector2(4, -84), Vector2(0, -87), Vector2(-4, -84), Vector2(-7, -88)]), HOLLOW)
	ink_line(c, PackedVector2Array([Vector2(0, -99), Vector2(7, -88), Vector2(4, -84), Vector2(0, -87), Vector2(-4, -84), Vector2(-7, -88)]), 1.8, true)


## A row of square teeth: one is golden, one is gone.
func _teeth(c: Node2D, on: Transform2D, y: float, height: float, count: int) -> void:
	for i in range(count):
		if count == 6 and i == 4:
			continue
		var x := (i - (count - 1) * 0.5) * 9.4
		inked(c, on * PackedVector2Array([Vector2(x - 4.4, y), Vector2(x + 4.4, y), Vector2(x + 3.8, y + height), Vector2(x - 3.8, y + height)]), GOLD if count == 6 and i == 1 else Color("#FFFBEF"), 1.9)


func _paint_helmet(c: Node2D) -> void:
	var late := -absf(sin((beat - 0.2) * PI)) * 3.0 - 14.0 * pain - 10.0 * sin(PI * _spin)
	var lift := _hop()
	var wide := maxf(0.3, absf(cos(_spin * TAU * 2.0)))
	c.draw_set_transform(Vector2(4, -139 - lift + late), -0.13 + sin(time * 2.4) * 0.03 + 0.10 * sin(beat * PI) * (0.5 + 0.8 * mirth) + 0.16 * bruises - 0.10 * sorrow, Vector2(wide, 1.0))
	var wave := Transform2D(sin(time * 4.0) * 0.06 + 0.5 * sorrow + 0.3 * droop, Vector2.ZERO)
	var plume := Shape.new()
	plume.points = Transform2D(0.0, Vector2(0, -46)) * wave * Transform2D(0.0, Vector2(0, 46)) * _plume.points
	for part in _plume.shade:
		plume.shade.append(Transform2D(0.0, Vector2(0, -46)) * wave * Transform2D(0.0, Vector2(0, 46)) * part)
	paint(c, plume, PLUME, PLUME_SHADE, 3.4)
	paint(c, _helmet, IRON, IRON_SHADE, 4.0)
	glint(c, Vector2(-30, -28), Vector2(9, 3.6), -0.8)
	inked(c, PackedVector2Array([Vector2(-55, -7), Vector2(0, 0), Vector2(55, -7), Vector2(55, 3), Vector2(0, 11), Vector2(-55, 3)]), GOLD, 3.0)
	for x: float in [-40.0, -20.0, 20.0, 40.0]:
		c.draw_circle(Vector2(x, 3.0 - absf(x) * 0.13), 2.2, INK)
	inked(c, PackedVector2Array([Vector2(-5, 2), Vector2(5, 2), Vector2(4, 25), Vector2(0, 29), Vector2(-4, 25)]), IRON, 2.8)
	plaster(c, Vector2(27, -22), 0.4)


func _paint_front(c: Node2D) -> void:
	for limb: ToonHose in [_arm, _lid_arm]: # elbows
		if limb.reach > 0.5:
			var at := limb.point(ToonHose.SEGMENTS >> 1)
			inked(c, ellipse(at, Vector2(8, 7)), _skin, 2.8)
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var fist := _arm.tip()
		var angle := feel(-0.22, 0.10, -1.35, -0.1) + feel(0.12, 0.45, 0.04, 0.3) * sin(beat * PI) + _swing - 0.5 * pain
		var hold := Transform2D(angle, Vector2.ONE * size, 0.0, fist * Vector2(18, 0))
		if gag > 0.27 and gag < 0.46 and sorrow < 0.5: # the swish
			var from := angle + 1.6
			var fade := 1.0 - smoothstep(0.32, 0.46, gag)
			var swish := PackedVector2Array()
			for i in range(13):
				swish.append(hold.origin + Vector2.UP.rotated(lerpf(from, angle, i / 12.0)) * 116.0)
			for i in range(12, -1, -1):
				swish.append(hold.origin + Vector2.UP.rotated(lerpf(from, angle, i / 12.0)) * lerpf(114.0, 58.0, i / 12.0))
			c.draw_colored_polygon(swish, Color(1, 1, 1, 0.65 * fade))
		c.draw_set_transform_matrix(hold)
		inked(c, PackedVector2Array([Vector2(-4, 18), Vector2(-4, -14), Vector2(4, -14), Vector2(4, 18)]), WOOD, 2.8)
		inked(c, ellipse(Vector2(0, 21), Vector2(6, 6)), GOLD, 2.6)
		paint(c, _blade, STEEL, STEEL_SHADE, 3.6)
		ink_line(c, PackedVector2Array([Vector2(-1, -22), Vector2(-2, -90)]), 2.0, false, STEEL_SHADE.darkened(0.2))
		inked(c, PackedVector2Array([Vector2(-23, -19), Vector2(-19, -23), Vector2(19, -23), Vector2(23, -19), Vector2(19, -12), Vector2(-19, -12)]), GOLD, 3.0)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", _skin, size, 1.0)
	size = smoothstep(0.15, 0.6, _lid_arm.reach)
	if size < 0.05:
		return
	# The lid of a pot, with a dent
	var at := _lid_arm.tip() * Vector2(12, 0)
	c.draw_set_transform(at, 0.18 + 0.08 * sin(beat * PI) + 0.4 * sorrow, Vector2(0.86, 1.0) * size)
	paint(c, _lid(), IRON, IRON_SHADE, 4.0)
	c.draw_polyline(ellipse(Vector2.ZERO, Vector2(23, 23)), IRON_SHADE.darkened(0.2), 2.2)
	inked(c, ellipse(Vector2(1, 1), Vector2(9, 9)), WOOD, 3.0)
	glint(c, Vector2(-2, -2), Vector2(3, 2))
	glint(c, Vector2(-17, -18), Vector2(7, 3), -0.8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


var _lid_shape: Shape


func _lid() -> Shape:
	if _lid_shape == null:
		var ring: Array[Vector2] = []
		for i in range(18):
			var a := TAU * i / 18.0
			ring.append(Vector2.from_angle(a) * (26.0 if i == 1 else 31.0))
		_lid_shape = shape(ring, Vector2(-7, -6))
	return _lid_shape
