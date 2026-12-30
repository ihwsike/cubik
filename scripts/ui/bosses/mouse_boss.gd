extends ToonBoss
## "Жёлтая грань": a cheeky grey mouse in a yellow cap that has come to the kitchen for cheese.
## One hand drums on the window sill, the other one holds the prey. Signature move: takes a bite.

const SKIN := Color("#A9A6A2")
const SHADE := Color("#7D7977")
const FACE := Color("#F3E4CC")
const PINK := Color("#E3A296")
const PINK_SHADE := Color("#BE7A72")
const CAP := Color("#EDBB3C")
const CAP_SHADE := Color("#BF8A22")
const VEST := Color("#A93A32")
const VEST_SHADE := Color("#7C2524")
const CHEESE := Color("#F7CE55")
const CHEESE_SHADE := Color("#D99C2E")

var _ear := shape([Vector2(0, 4), Vector2(-26, -8), Vector2(-34, -38), Vector2(-14, -62), Vector2(16, -62), Vector2(34, -38), Vector2(26, -8)], Vector2(-7, -5))
var _ear_inside := shape([Vector2(0, -4), Vector2(-17, -14), Vector2(-22, -37), Vector2(-9, -52), Vector2(11, -52), Vector2(22, -37), Vector2(17, -14)], Vector2(4, 5))
var _head := mirrored([Vector2(0, -156), Vector2(34, -150), Vector2(50, -124), Vector2(60, -92), Vector2(50, -66), Vector2(26, -52), Vector2(0, -50)], Vector2(-8, -6))
var _muzzle := mirrored([Vector2(0, -96), Vector2(20, -98), Vector2(44, -86), Vector2(42, -66), Vector2(22, -54), Vector2(0, -52)], Vector2(-5, -5))
var _shoulders := mirrored([Vector2(0, -56), Vector2(34, -52), Vector2(58, -36), Vector2(66, 12), Vector2(68, HEM), Vector2(0, HEM)], Vector2(-8, -5))
var _cap := shape([Vector2(-48, -132), Vector2(-52, -156), Vector2(-22, -178), Vector2(20, -180), Vector2(52, -160), Vector2(48, -134), Vector2(0, -142)], Vector2(-6, -7))
var _visor := shape([Vector2(-50, -134), Vector2(-80, -134), Vector2(-88, -122), Vector2(-54, -119), Vector2(-14, -132), Vector2(-16, -142)], Vector2(-3, -5))
var _cheese := shape([Vector2(-26, 8), Vector2(20, -16), Vector2(28, -2), Vector2(28, 16), Vector2(-26, 22)], Vector2(-2, -7), false)
var _bitten := shape([Vector2(-10, 0), Vector2(20, -16), Vector2(28, -2), Vector2(28, 16), Vector2(-8, 20), Vector2(-3, 14), Vector2(-10, 10), Vector2(-3, 5)], Vector2(-2, -7), false)
var _arm: ToonHose
var _cheese_arm: ToonHose
var _tail: ToonHose
var _skin := SKIN
var _shade := SHADE


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/kitchen_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -108)
	gag_duration = 1.7
	_tail = add_hose([Vector2(-40, -14), Vector2(-100, -30), Vector2(-146, -12), Vector2(-172, -44), Vector2(-150, -84), Vector2(-128, -76), Vector2(-134, -58)], 9.0, 4.0, PINK, PINK_SHADE, 1.0)
	_arm = add_hose([Vector2(-42, -38), Vector2(-76, -52), Vector2(-90, -34), Vector2(-74, -16)], 10.0, 10.0, SHADE, SHADE.darkened(0.25), 1.0)
	add_layer(_paint_body, true, true)
	add_layer(_paint_face, true, true)
	_cheese_arm = add_hose([Vector2(48, -36), Vector2(84, -14), Vector2(112, -34), Vector2(106, -62)], 10.0, 10.0, SHADE, SHADE.darkened(0.25), 1.0)
	_cheese_arm.add_pose([Vector2(48, -36), Vector2(88, -22), Vector2(92, -52), Vector2(66, -64)])
	add_layer(_paint_front)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#C49A8E"), Color("#A3A6AC"))
	_shade = feel_color(SHADE, Color("#93635B"), Color("#777B84"))
	_tail.sway = feel(0.24, 0.42, 0.08, 0.40)
	_tail.speed = feel(3.0, 8.0, 1.4, 7.0)
	_arm.sway = 0.0
	_cheese_arm.bend = gag_wave(0.05, 0.95)
	_cheese_arm.sway = 0.08
	for limb: ToonHose in [_arm, _cheese_arm]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_body(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		var twitch := side * (0.42 + sin(beat * PI + side) * 0.07 - pain * 0.5 + 0.5 * droop + feel(0.0, -0.20, 0.62, sin(time * LAUGH) * 0.10))
		c.draw_set_transform(Vector2(side * 42, -126), twitch, Vector2.ONE)
		paint(c, _ear, _skin, _shade, 4.0)
		paint(c, _ear_inside, PINK, PINK_SHADE, 2.4)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint(c, _shoulders, VEST, VEST_SHADE)
	inked(c, PackedVector2Array([Vector2(-18, -52), Vector2(18, -52), Vector2(0, -8)]), CREAM, 2.8)
	steam(c, Vector2(66, -118))
	paint(c, _head, _skin, _shade, 4.2)
	# Bow tie.
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(0, -42), Vector2(side * 21, -52), Vector2(side * 19, -31)]), CAP, 2.8)
	inked(c, ellipse(Vector2(0, -42), Vector2(5, 5)), CAP_SHADE, 2.6)


func _paint_face(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(3):
			var from := Vector2(side * 34, -76 + i * 5.0)
			ink_line(c, PackedVector2Array([from, from + Vector2(side * 22, -5 + i * 5.0 + sin(time * 9.0 + i) * 1.5), from + Vector2(side * 42, -6 + i * 9.0)]), 1.7)
	var chew := gag_wave(0.25, 0.45) + (absf(sin(time * 16.0)) * 0.45 if gag > 0.5 and gag < 0.95 else 0.0)
	for side: float in [-1.0, 1.0]:
		eye(c, Vector2(side * 16.0, -118.0), Vector2(14.5, 23), side, _shade, 0.08, 0.10)
	var frown := clampf((maxf(anger, sorrow) - 0.2) / 0.8, 0.0, 1.0)
	if frown > 0.05 and not is_defeated:
		for side: float in [-1.0, 1.0]:
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(
				[Vector2(30, -140), Vector2(18, -146), Vector2(6, -144)],
				[Vector2(35, -144), Vector2(20, -134), Vector2(3, -121)],
				[Vector2(36, -127), Vector2(22, -140), Vector2(8, -147)],
				[Vector2(30, -140), Vector2(18, -146), Vector2(6, -144)]
			), 5.6 * frown)
	paint(c, _muzzle, FACE, FACE.darkened(0.14), 3.2)
	var jaw := 17.0 * maxf(chew, pain)
	if mirth > 0.3 and pain < 0.3:
		mouth(c, Vector2(0, -78), 27.0, 7.0, 13.0 + 17.0 * ha(), 5.0)
	elif anger > 0.5 and jaw <= 3.0:
		mouth(c, Vector2(0, -73), 27.0, -4.0, 14.0, 16.0, 6)
	elif jaw > 3.0 or is_defeated:
		mouth(c, Vector2(0, -73), 24.0, 5.0, jaw + 8.0, 5.0)
	else:
		inked(c, PackedVector2Array([Vector2(-9, -66), Vector2(9, -66), Vector2(8, -47), Vector2(-8, -47)]), CREAM, 2.6) # buck teeth
		ink_line(c, PackedVector2Array([Vector2(0, -64), Vector2(0, -48)]), 1.8)
		var lips := [Vector2(-28, -75), Vector2(-15, -64), Vector2(0, -71), Vector2(15, -64), Vector2(28, -75)]
		ink_line(c, feel_line(lips, lips, [Vector2(-27, -58), Vector2(-14, -70), Vector2(0, -73), Vector2(14, -70), Vector2(27, -58)], lips), 3.2)
	for side: float in [-1.0, 1.0]:
		tear(c, Vector2(side * 21.0, -92.0), 0.25 + side * 0.25, 46.0)
	plaster(c, Vector2(-45, -106), 0.3)
	inked(c, ellipse(Vector2(0, -95), Vector2(13, 9.5)), INK, 2.0)
	glint(c, Vector2(-4, -98), Vector2(4, 2.4), -0.3)
	# The cap jumps a little later than the head.
	c.draw_set_transform(Vector2(0, -absf(sin((beat - 0.2) * PI)) * 4.0 - pain * 14.0), sin(time * 3.0) * 0.02 - pain * 0.15 + 0.13 * bruises, Vector2.ONE)
	paint(c, _cap, CAP, CAP_SHADE, 3.8)
	ink_line(c, PackedVector2Array([Vector2(-8, -178), Vector2(-14, -160), Vector2(-14, -142)]), 2.2)
	ink_line(c, PackedVector2Array([Vector2(12, -179), Vector2(20, -160), Vector2(18, -142)]), 2.2)
	paint(c, _visor, CAP, CAP_SHADE, 3.6)
	inked(c, ellipse(Vector2(2, -181), Vector2(7, 4)), CAP_SHADE, 2.6)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_front(c: Node2D) -> void:
	sill_hand(c, -66.0, GLOVE)
	var size := smoothstep(0.15, 0.6, _cheese_arm.reach)
	if size < 0.05:
		return
	var grip := _cheese_arm.tip()
	var at := grip * Vector2(36, 2)
	var is_bitten := gag > 0.36
	c.draw_set_transform(at, -0.12 + 0.2 * _cheese_arm.bend + sin(time * 4.0) * 0.05, Vector2.ONE * size * 1.3)
	paint(c, _bitten if is_bitten else _cheese, CHEESE, CHEESE_SHADE, 3.2)
	for hole: Vector3 in [Vector3(12, 8, 4.5), Vector3(20, -4, 3), Vector3(0, 13, 3)]:
		c.draw_circle(Vector2(hole.x, hole.y), hole.z + 1.4, INK)
		c.draw_circle(Vector2(hole.x, hole.y), hole.z, CHEESE_SHADE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	hand(c, grip, "grip", GLOVE, size * 1.05, 1.0)
	if is_bitten: # crumbs
		var age := (gag - 0.36) / 0.4
		for i in range(5):
			var drop := Vector2(18 + i * 7 - 14, -66) + Vector2((i - 2) * 22.0 * age, 70.0 * age * age - 30.0 * age)
			if age < 1.0:
				inked(c, ellipse(drop, Vector2(3, 2.4)), CHEESE, 1.8)
