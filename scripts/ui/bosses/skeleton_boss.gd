extends ToonBoss
## A dead knight in a torn cloak, with a long sword and a battered shield.
## His eye sockets are empty: the bones around them show the mood.
## Signature move: he raises the sword and cuts towards the cube.

const SKIN := Color("#EDE3CB")
const SHADE := Color("#BBA985")
const HOLLOW := Color("#1F1722")
const EMBER := Color("#7E2016")
const CLOAK := Color("#6B2B34")
const CLOAK_SHADE := Color("#451B27")
const IRON := Color("#7F8A96")
const IRON_SHADE := Color("#535D6A")
const STEEL := Color("#C9D5DC")
const STEEL_SHADE := Color("#8797A4")
const BRONZE := Color("#B98A3E")
const WOOD := Color("#7C4F2E")
const WOOD_SHADE := Color("#57351F")

var _skull := mirrored([Vector2(0, -171), Vector2(35, -166), Vector2(56, -143), Vector2(56, -120), Vector2(49, -106), Vector2(48, -96), Vector2(37, -88), Vector2(31, -76), Vector2(14, -72), Vector2(0, -72)], Vector2(-9, -6))
var _jaw := mirrored([Vector2(0, -66), Vector2(20, -67), Vector2(38, -82), Vector2(37, -64), Vector2(23, -48), Vector2(0, -44)], Vector2(-6, -4))
var _torso := mirrored([Vector2(0, -42), Vector2(30, -42), Vector2(47, -28), Vector2(50, 12), Vector2(46, HEM), Vector2(0, HEM)], Vector2.ZERO)
var _cloak := mirrored([Vector2(0, -58), Vector2(36, -58), Vector2(62, -42), Vector2(74, -10), Vector2(80, HEM), Vector2(0, HEM)], Vector2(-10, -4))
var _mantle := shape([
	Vector2(-60, -32), Vector2(-50, -52), Vector2(-24, -58), Vector2(0, -50), Vector2(24, -58), Vector2(50, -52), Vector2(60, -32),
	Vector2(52, -20), Vector2(44, -30), Vector2(35, -14), Vector2(24, -30), Vector2(12, -22), Vector2(0, -34), Vector2(-14, -20), Vector2(-24, -31), Vector2(-37, -12), Vector2(-44, -29), Vector2(-53, -18),
], Vector2(-5, -5), false)
var _blade := shape([
	Vector2(-9, -16), Vector2(-10, -52), Vector2(-6, -56), Vector2(-10, -61), Vector2(-9, -112), Vector2(0, -134), Vector2(9, -112), Vector2(9, -90), Vector2(5, -86), Vector2(9, -81), Vector2(9, -16),
], Vector2(-8, 0), false)
var _shield := shape(Array(ellipse(Vector2.ZERO, Vector2(34, 34))), Vector2(-7, -6), false)
var _arm: ToonHose
var _shield_arm: ToonHose
var _skin := SKIN
var _shade := SHADE
var _swing := 0.0
var _roar := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/battlefield_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -114)
	head_radius = 60.0
	gag_duration = 1.7
	gag_pause = Vector2(2.0, 4.0)
	add_layer(_paint_cloak, true, true)
	_arm = add_hose([Vector2(-48, -30), Vector2(-80, -4), Vector2(-108, -22), Vector2(-108, -56)], 9.0, 8.0, SKIN, SHADE, 1.0)
	_arm.add_pose([Vector2(-48, -30), Vector2(-84, -18), Vector2(-120, -50), Vector2(-124, -92)])
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	_shield_arm = add_hose([Vector2(48, -30), Vector2(76, -2), Vector2(98, -12), Vector2(102, -32)], 9.0, 8.0, SKIN, SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#EBCDAE"), Color("#D3D6D3"))
	_shade = feel_color(SHADE, Color("#A8765A"), Color("#97A2A8"))
	for limb: ToonHose in [_arm, _shield_arm]:
		limb.repaint(_skin, _shade)
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)
	var strength := 1.0 - 0.8 * sorrow
	var strike := smoothstep(0.42, 0.52, gag)
	_swing = (smoothstep(0.0, 0.34, gag) * (1.0 - strike) * 0.40 - strike * (1.0 - smoothstep(0.70, 1.0, gag)) * 1.40) * strength
	_roar = gag_wave(0.36, 0.86) * strength
	_arm.sway = 0.04
	_arm.bend = clampf(feel(0.0, 0.85, -0.3, 0.5) + gag_wave(0.0, 0.62) * strength, -0.3, 1.0)
	_shield_arm.sway = 0.04


func _bone(c: Node2D, points: PackedVector2Array, width: float, color: Color) -> void:
	c.draw_polyline(points, INK, width + 5.0)
	for end in [points[0], points[-1]]:
		c.draw_circle(end, width * 0.5 + 2.5, INK)
		c.draw_circle(end, width * 0.5, color)
	c.draw_polyline(points, color, width)


func _paint_cloak(c: Node2D) -> void:
	paint(c, _cloak, CLOAK_SHADE, CLOAK_SHADE.darkened(0.3), 4.0)
	for x: float in [-64.0, -56.0, 57.0, 66.0]: # folds
		ink_line(c, PackedVector2Array([Vector2(x * 0.86, -34), Vector2(x, 4)]), 2.0, false, CLOAK_SHADE.darkened(0.45))


func _paint_body(c: Node2D) -> void:
	paint(c, _torso, HOLLOW, HOLLOW, 4.0)
	for i in range(9): # the spine
		inked(c, ellipse(Vector2(0, 40.0 - i * 13.0), Vector2(7.5, 5.2)), _shade, 2.6)
	for i in range(6):
		var y := -29.0 + i * 13.5
		var breath := 1.0 + 0.02 * sin(beat * PI + i * 0.4)
		for side: float in [-1.0, 1.0]:
			var rib := PackedVector2Array()
			for k in range(7):
				var s := k / 6.0
				rib.append(Vector2(side * 42.0 * breath * sin(s * PI * 0.5) + side * 3.0, y + 10.0 * (1.0 - cos(s * PI * 0.62)) - 3.0 * s))
			_bone(c, rib, 4.4, _skin if i != 2 or side < 0.0 else _shade)
	inked(c, PackedVector2Array([Vector2(-6, -38), Vector2(6, -38), Vector2(5, 14), Vector2(0, 22), Vector2(-5, 14)]), _skin, 2.8)
	# The torn collar of the cloak with an iron clasp
	paint(c, _mantle, CLOAK, CLOAK_SHADE, 3.6)
	inked(c, ellipse(Vector2(0, -41), Vector2(7.5, 7.5)), BRONZE, 2.8)
	c.draw_circle(Vector2(0, -41), 2.6, INK)


func _paint_head(c: Node2D) -> void:
	var pivot := Vector2(0, -80)
	var tilt := 0.035 * sin(beat * PI * 0.5) + 0.05 * mirth * sin(time * LAUGH) + 0.12 * sorrow - 0.10 * _roar + 0.16 * droop
	c.draw_set_transform_matrix(Transform2D(tilt, pivot + Vector2(0, -5.0 * pain * absf(cos(time * 17.0)))) * Transform2D(0.0, -pivot))
	_paint_skull(c)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_skull(c: Node2D) -> void:
	var gape := maxf(0.0, feel(0.0, 5.0, 2.5 + 1.5 * sin(time * 5.0), 3.0) + 13.0 * ha() + 12.0 * pain + 17.0 * _roar + 6.0 * droop)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-33, -84), Vector2(33, -84), Vector2(29, -60 + gape), Vector2(-29, -60 + gape)]), HOLLOW)
	var hang := Transform2D(0.08 * droop, Vector2(0, gape))
	var jaw := Shape.new()
	jaw.points = hang * _jaw.points
	for part in _jaw.shade:
		jaw.shade.append(hang * part)
	paint(c, jaw, _skin, _shade, 3.6)
	_teeth(c, hang, -64.0, -9.0, 5)
	paint(c, _skull, _skin, _shade, 4.2)
	_teeth(c, Transform2D.IDENTITY, -77.0, 10.0, 6)
	var dark := _shade.darkened(0.35)
	for side: float in [-1.0, 1.0]:
		# Temples and hollow cheeks
		ink_line(c, PackedVector2Array([Vector2(side * 52, -140), Vector2(side * 46, -131), Vector2(side * 48, -121)]), 2.2, false, dark)
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 44, -95), Vector2(side * 30, -91), Vector2(side * 26, -80), Vector2(side * 32, -80), Vector2(side * 37, -89)]), Color(dark, 0.55))
		_socket(c, side)
		tear(c, Vector2(side * 25, -93), 0.25 + side * 0.25, 46.0)
	# The hole of the nose
	for side: float in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 0.8, -101), Vector2(side * 6.5, -89), Vector2(side * 4.5, -86), Vector2(side * 0.8, -89)]), HOLLOW)
	# An old wound on the forehead
	ink_line(c, PackedVector2Array([Vector2(20, -168), Vector2(15, -157), Vector2(22, -150), Vector2(17, -142)]), 2.6)
	ink_line(c, PackedVector2Array([Vector2(15, -157), Vector2(7, -154)]), 2.0)
	c.draw_colored_polygon(ellipse(Vector2(-29, -151), Vector2(12, 5.5), -0.7), _skin.lightened(0.45))
	if bruises > 0.05: # fresh cracks instead of a black eye
		var fresh := Color(INK, bruises)
		ink_line(c, PackedVector2Array([Vector2(-50, -146), Vector2(-39, -141), Vector2(-42, -133), Vector2(-31, -134)]), 2.8, false, fresh)
		ink_line(c, PackedVector2Array([Vector2(-39, -141), Vector2(-33, -148)]), 2.2, false, fresh)
		ink_line(c, PackedVector2Array([Vector2(47, -101), Vector2(41, -96), Vector2(43, -91)]), 2.4, false, fresh)


## An empty eye socket. There is no eye in it: only its outline changes with the mood.
func _socket(c: Node2D, side: float) -> void:
	var rim := feel_line(
		[Vector2(6, -111), Vector2(9, -121), Vector2(22, -130), Vector2(36, -129), Vector2(42, -115), Vector2(36, -101), Vector2(22, -97), Vector2(9, -101)],
		[Vector2(6, -108), Vector2(8, -114), Vector2(22, -124), Vector2(39, -134), Vector2(44, -118), Vector2(37, -102), Vector2(22, -97), Vector2(9, -100)],
		[Vector2(6, -114), Vector2(10, -129), Vector2(23, -128), Vector2(36, -119), Vector2(42, -108), Vector2(36, -99), Vector2(22, -96), Vector2(9, -101)],
		[Vector2(6, -108), Vector2(10, -121), Vector2(22, -129), Vector2(36, -124), Vector2(43, -108), Vector2(34, -108), Vector2(22, -111), Vector2(13, -107)]
	)
	# He has nothing to blink or squint with, so the whole socket narrows
	var narrow := 1.0 - 0.55 * clampf(pain * 1.6, 0.0, 1.0) - 0.16 * _blink - 0.45 * droop
	var turned := look * Vector2(2.4, 1.6) # the skull follows the mouse a little
	var on := Transform2D(0.0, Vector2(side, narrow), 0.0, Vector2(turned.x, -113.0 * (1.0 - narrow) + turned.y))
	var hole := shape(Array(on * rim), Vector2.ZERO).points
	if not Geometry2D.triangulate_polygon(hole).is_empty(): # the cut can leave a sliver
		c.draw_colored_polygon(hole, HOLLOW.lerp(EMBER, 0.75 * anger))
	# It is darker in the depth
	for part in Geometry2D.intersect_polygons(hole, Transform2D(0.0, Vector2(side * 2.0, -5.0)) * hole):
		c.draw_colored_polygon(part, HOLLOW)
	ink_line(c, hole, 3.4, true)
	# The ridge of the brow
	var ridge := PackedVector2Array([on * (rim[1] + Vector2(-2, -5)), on * (rim[2] + Vector2(0, -7)), on * (rim[3] + Vector2(4, -5))])
	ink_line(c, ridge, 3.0, false, _shade.darkened(0.45))


func _teeth(c: Node2D, on: Transform2D, y: float, height: float, count: int) -> void:
	for i in range(count):
		var x := (i - (count - 1) * 0.5) * 9.0
		inked(c, on * PackedVector2Array([Vector2(x - 4.3, y), Vector2(x + 4.3, y), Vector2(x + 3.6, y + height), Vector2(x - 3.6, y + height)]), Color("#F7F0DC").lerp(_skin, 0.35), 1.9)


func _paint_front(c: Node2D) -> void:
	for limb: ToonHose in [_arm, _shield_arm]: # elbows
		if limb.reach > 0.5:
			inked(c, ellipse(limb.point(ToonHose.SEGMENTS >> 1), Vector2(8, 7)), _skin, 2.8)
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		_paint_sword(c, size)
	size = smoothstep(0.15, 0.6, _shield_arm.reach)
	if size < 0.05:
		return
	# A round wooden shield with an iron rim and a notch from an old blow
	c.draw_set_transform(_shield_arm.tip() * Vector2(10, 0), 0.12 + 0.04 * sin(beat * PI) + 0.35 * sorrow, Vector2(0.88, 1.0) * size)
	paint(c, _shield, IRON, IRON_SHADE, 4.0)
	inked(c, ellipse(Vector2.ZERO, Vector2(26, 26)), WOOD, 2.6)
	for x: float in [-13.0, 0.0, 13.0]: # planks
		var half := sqrt(26.0 * 26.0 - x * x) - 1.5
		ink_line(c, PackedVector2Array([Vector2(x, -half), Vector2(x, half)]), 1.8, false, WOOD_SHADE)
	inked(c, ellipse(Vector2.ZERO, Vector2(9, 9)), IRON, 3.0)
	glint(c, Vector2(-3, -3), Vector2(3, 1.8))
	for i in range(8):
		c.draw_circle(Vector2.from_angle(TAU * i / 8.0 + 0.3) * 30.0, 1.8, INK)
	ink_line(c, PackedVector2Array([Vector2(8, -24), Vector2(15, -12), Vector2(12, -6)]), 2.6)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_sword(c: Node2D, size: float) -> void:
	var fist := _arm.tip()
	var angle := feel(-0.20, -0.05, -1.75, -0.12) + feel(0.05, 0.12, 0.02, 0.10) * sin(beat * PI) + _swing - 0.4 * pain
	var hold := Transform2D(angle, Vector2.ONE * size, 0.0, fist * Vector2(18, 0))
	if gag > 0.44 and gag < 0.64 and sorrow < 0.5: # the trace of the cut
		var from := angle + 1.6
		var trace := PackedVector2Array()
		for i in range(13):
			trace.append(hold.origin + Vector2.UP.rotated(lerpf(from, angle, i / 12.0)) * 132.0)
		for i in range(12, -1, -1):
			trace.append(hold.origin + Vector2.UP.rotated(lerpf(from, angle, i / 12.0)) * lerpf(130.0, 74.0, i / 12.0))
		c.draw_colored_polygon(trace, Color(1, 1, 1, 0.6 * (1.0 - smoothstep(0.50, 0.64, gag))))
	c.draw_set_transform_matrix(hold)
	inked(c, PackedVector2Array([Vector2(-4, 18), Vector2(-4, -14), Vector2(4, -14), Vector2(4, 18)]), WOOD_SHADE, 2.8)
	inked(c, ellipse(Vector2(0, 21), Vector2(6, 6)), BRONZE, 2.6)
	paint(c, _blade, STEEL, STEEL_SHADE, 3.6)
	ink_line(c, PackedVector2Array([Vector2(-1, -24), Vector2(-1, -108)]), 2.0, false, STEEL_SHADE.darkened(0.2))
	inked(c, PackedVector2Array([Vector2(-26, -23), Vector2(-20, -22), Vector2(20, -22), Vector2(26, -23), Vector2(26, -14), Vector2(18, -13), Vector2(-18, -13), Vector2(-26, -14)]), BRONZE, 3.0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	hand(c, fist, "grip", _skin, size, 1.0)
