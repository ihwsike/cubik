extends ToonBoss
## A vampire countess in a high collar, with a goblet of something red.
## Signature move: she takes a sip while her bats fly around her.

const SKIN := Color("#E7DDEB")
const SHADE := Color("#B4A3C4")
const HAIR := Color("#2B2338")
const HAIR_SHADE := Color("#18121F")
const HAIR_LIGHT := Color("#574672")
const DRESS := Color("#6E1F3A")
const DRESS_SHADE := Color("#430F27")
const CAPE := Color("#2A2032")
const LINING := Color("#B22A3A")
const GLOVES := Color("#3A2B49")
const GLOVES_SHADE := Color("#221730")
const LIPS := Color("#A3142B")
const WINE := Color("#C21F2F")

var _face := mirrored([Vector2(0, -156), Vector2(30, -152), Vector2(44, -128), Vector2(44, -105), Vector2(35, -82), Vector2(18, -64), Vector2(0, -55)], Vector2(-6, -4))
var _ear := shape([Vector2(40, -112), Vector2(54, -128), Vector2(68, -138), Vector2(60, -112), Vector2(48, -96), Vector2(40, -96)], Vector2(-3, -3))
var _back_hair := mirrored([Vector2(0, -176), Vector2(36, -170), Vector2(60, -142), Vector2(62, -100), Vector2(70, -56), Vector2(66, -8), Vector2(56, 16), Vector2(0, 16)], Vector2(-8, -4))
var _fringe := shape([
	Vector2(0, -134), Vector2(9, -146), Vector2(26, -150), Vector2(40, -136), Vector2(45, -112), Vector2(44, -92), Vector2(52, -96), Vector2(58, -122), Vector2(52, -154), Vector2(30, -174), Vector2(0, -180),
	Vector2(-30, -174), Vector2(-52, -154), Vector2(-58, -122), Vector2(-52, -96), Vector2(-44, -92), Vector2(-45, -112), Vector2(-40, -136), Vector2(-26, -150), Vector2(-9, -146),
], Vector2(-5, -6))
var _collar := mirrored([Vector2(0, -34), Vector2(22, -46), Vector2(52, -88), Vector2(78, -120), Vector2(76, -76), Vector2(74, -40), Vector2(92, -12), Vector2(98, HEM), Vector2(0, HEM)], Vector2.ZERO, )
var _shoulders := mirrored([Vector2(0, -44), Vector2(22, -46), Vector2(50, -38), Vector2(60, -18), Vector2(56, 12), Vector2(60, HEM), Vector2(0, HEM)], Vector2(-7, -4))
var _neck := shape([Vector2(-10, -66), Vector2(10, -66), Vector2(11, -46), Vector2(18, -36), Vector2(0, -28), Vector2(-18, -36), Vector2(-11, -46)], Vector2.ZERO)
var _arm: ToonHose
var _other_arm: ToonHose
var _sip := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/ballroom_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -110)
	head_radius = 58.0
	gag_duration = 2.8
	gag_pause = Vector2(2.0, 4.0)
	add_layer(_paint_back, true, true)
	add_layer(_paint_body, true, true)
	_other_arm = add_hose([Vector2(46, -30), Vector2(80, -4), Vector2(104, -26), Vector2(98, -60)], 12.0, 10.0, GLOVES, GLOVES_SHADE, 1.0)
	add_layer(_paint_face, true, true)
	_arm = add_hose([Vector2(-46, -30), Vector2(-80, -4), Vector2(-106, -26), Vector2(-104, -58)], 12.0, 10.0, GLOVES, GLOVES_SHADE, 1.0)
	_arm.add_pose([Vector2(-46, -30), Vector2(-92, -8), Vector2(-86, -46), Vector2(-52, -56)])
	add_layer(_paint_front)


func _animate() -> void:
	_sip = gag_wave() * (1.0 - 0.7 * sorrow)
	_arm.sway = 0.04
	_arm.bend = clampf(_sip - 0.3 * sorrow, -0.3, 1.0)
	_other_arm.sway = 0.06
	for limb: ToonHose in [_arm, _other_arm]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_back(c: Node2D) -> void:
	paint(c, _collar, CAPE, CAPE.darkened(0.3), 4.2)
	for side: float in [-1.0, 1.0]: # the red inside of the collar
		inked(c, PackedVector2Array([Vector2(side * 24, -40), Vector2(side * 53, -80), Vector2(side * 71, -106), Vector2(side * 69, -74), Vector2(side * 66, -42), Vector2(side * 50, -28)]), LINING, 2.4)
		ink_line(c, PackedVector2Array([Vector2(side * 68, -96), Vector2(side * 56, -64), Vector2(side * 46, -36)]), 1.8, false, LINING.darkened(0.35))
	paint(c, _back_hair, HAIR, HAIR_SHADE, 4.0)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, DRESS, DRESS_SHADE)
	paint(c, _neck, SKIN, SHADE, 3.0)
	c.draw_colored_polygon(ellipse(Vector2(1, -55), Vector2(10, 5)), SHADE)
	# A black lace collar with a ruby
	var lace := PackedVector2Array()
	for i in range(9):
		var a := lerpf(-0.10, PI + 0.10, i / 8.0)
		lace.append(Vector2(0, -44) + Vector2(cos(a) * 26.0, sin(a) * (17.0 if i % 2 == 0 else 12.0)))
	for i in range(8, -1, -1):
		var a := lerpf(-0.10, PI + 0.10, i / 8.0)
		lace.append(Vector2(0, -46) + Vector2(cos(a) * 17.0, sin(a) * 6.0))
	inked(c, lace, CAPE, 2.4)
	inked(c, ellipse(Vector2(0, -28), Vector2(6, 7.5)), WINE, 2.6)
	glint(c, Vector2(-2, -31), Vector2(1.8, 1.4))
	for side: float in [-1.0, 1.0]: # lacing
		ink_line(c, PackedVector2Array([Vector2(side * 20, -28), Vector2(side * 14, 12)]), 2.2, false, DRESS_SHADE.darkened(0.4))
	for i in range(3):
		ink_line(c, PackedVector2Array([Vector2(-15 + i, -14 + i * 9), Vector2(15 - i, -10 + i * 9)]), 1.8, false, HAIR)


func _paint_face(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO))
		paint(c, _ear, SKIN, SHADE, 3.2)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint(c, _face, SKIN, SHADE, 3.9)
	var is_hurt := pain > 0.3 or is_defeated
	for side: float in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 43, -94), Vector2(side * 34, -88), Vector2(side * 22, -76), Vector2(side * 32, -79), Vector2(side * 40, -86)]), Color(SHADE, 0.8))
		var at := Vector2(side * 20, -106)
		if not is_hurt:
			c.draw_colored_polygon(ellipse(at + Vector2(side * 2, -3), Vector2(16, 17), side * 0.25), Color("#7A3357", 0.6))
		eye(c, at, Vector2(12.5, 15.5), side, Color("#7A3357"), 0.40 + 0.25 * _sip, 0.22, Color("#FFE3DC").lerp(Color("#FF6A55"), 0.8 * anger))
		if not is_hurt:
			var root := at + Vector2(side * 10, -3)
			inked(c, PackedVector2Array([root + Vector2(-side * 3, -3), root + Vector2(side * 13, -11), root + Vector2(side * 3, 3)]), INK, 1.4)
			var calm := [Vector2(7, -124), Vector2(23, -136), Vector2(37, -130)]
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(calm, [Vector2(4, -117), Vector2(22, -130), Vector2(39, -136)], [Vector2(8, -135), Vector2(22, -131), Vector2(37, -121)], calm), 3.6)
		tear(c, Vector2(side * 23, -88), 0.25 + side * 0.25)
	ink_line(c, PackedVector2Array([Vector2(-3, -88), Vector2(0, -84.5), Vector2(4, -87)]), 2.4, false, SHADE.darkened(0.35))
	_paint_lips(c, is_hurt)
	paint(c, _fringe, HAIR, HAIR_SHADE, 3.6)
	for strand: Array in [[Vector2(-46, -146), Vector2(-32, -164), Vector2(-12, -170)], [Vector2(-52, -124), Vector2(-49, -142), Vector2(-40, -152)], [Vector2(18, -168), Vector2(36, -160), Vector2(48, -142)]]:
		ink_line(c, PackedVector2Array(strand), 2.6, false, HAIR_LIGHT)
	# A silver tiara
	inked(c, PackedVector2Array([Vector2(-30, -158), Vector2(-16, -166), Vector2(-9, -176), Vector2(0, -190), Vector2(9, -176), Vector2(16, -166), Vector2(30, -158), Vector2(14, -157), Vector2(0, -154), Vector2(-14, -157)]), Color("#CBD2DC"), 2.8)
	inked(c, ellipse(Vector2(0, -169), Vector2(5, 7)), WINE, 2.2)
	for side: float in [-1.0, 1.0]: # earrings
		inked(c, ellipse(Vector2(side * 50, -84 + sin(beat * PI + side) * 1.5), Vector2(3.6, 7)), WINE, 2.2)
	plaster(c, Vector2(33, -150), 0.3)


func _paint_lips(c: Node2D, is_hurt: bool) -> void:
	if is_hurt or mirth > 0.4 or anger > 0.5:
		var open := 9.0 * anger + 12.0 * pain + 12.0 * ha() + 4.0 * mirth
		mouth(c, Vector2(0, -76), 17.0, 3.0 - 5.0 * anger + 3.0 * mirth, open, 5.0, 5)
		if not is_defeated and open > 5.0:
			for side: float in [-1.0, 1.0]:
				inked(c, PackedVector2Array([Vector2(side * 11 - 3.4, -75), Vector2(side * 11 + 3.4, -75), Vector2(side * 11, -64)]), Color.WHITE, 1.8)
		return
	var smile := [Vector2(-14, -5), Vector2(-6, -6), Vector2(0, -4), Vector2(6, -6), Vector2(15, -8), Vector2(9, 1), Vector2(0, 5), Vector2(-8, 2)]
	var pout := [Vector2(-11, 3), Vector2(-5, -4), Vector2(0, -2.5), Vector2(5, -4), Vector2(11, 3), Vector2(6, 4), Vector2(0, 5.5), Vector2(-6, 4)]
	inked(c, Transform2D(0.0, Vector2(0, -71)) * shape(Array(feel_line(smile, smile, pout, smile)), Vector2.ZERO).points, LIPS, 2.2)
	ink_line(c, Transform2D(0.0, Vector2(0, -71)) * feel_line([Vector2(-12, -4), Vector2(0, -1), Vector2(14, -7)], [Vector2(-12, -4), Vector2(0, -1), Vector2(14, -7)], [Vector2(-10, 3), Vector2(0, 1), Vector2(10, 3)], [Vector2(-12, -4), Vector2(0, -1), Vector2(14, -7)]), 1.8)
	if sorrow < 0.5: # two small fangs over the lip
		for side: float in [-1.0, 1.0]:
			inked(c, PackedVector2Array([Vector2(side * 7 - 2.6, -72.5), Vector2(side * 7 + 2.6, -72.5), Vector2(side * 7, -65)]), Color.WHITE, 1.5)


func _bat(c: Node2D, at: Vector2, size: float, phase: float) -> void:
	var flap := sin(time * 14.0 + phase) * 8.0
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([at, at + Vector2(side * 9, -7 - flap) * size, at + Vector2(side * 24, -5 - flap * 1.3) * size, at + Vector2(side * 18, 3 - flap * 0.7) * size, at + Vector2(side * 13, 1 - flap * 0.4) * size, at + Vector2(side * 8, 5) * size]), CAPE, 2.0)
	inked(c, ellipse(at, Vector2(6, 7) * size), CAPE, 2.0)
	for side: float in [-1.0, 1.0]:
		c.draw_circle(at + Vector2(side * 2.4, -1.5) * size, 1.4 * size, Color("#FFD35C"))


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _other_arm.reach)
	if size > 0.05:
		hand(c, _other_arm.tip(), "open", GLOVES, size * 1.02, -1.0, LIPS)
		_bat(c, _other_arm.tip() * Vector2(30, 0) + Vector2(4, -34 + 5.0 * sin(time * 2.4)), size * 1.05, 0.0)
	if _sip > 0.05 or anger > 0.3:
		var strength := maxf(_sip, anger * 0.8)
		for i in range(4): # more bats circle around the head
			var a := time * 1.5 + i * TAU / 4.0
			_bat(c, head_position() + Vector2(cos(a) * 104.0, -26.0 + sin(a) * 34.0), 0.8 * strength, i * 1.7)
	size = smoothstep(0.15, 0.6, _arm.reach)
	if size < 0.05:
		return
	var fist := _arm.tip()
	var cup := Transform2D(0.10 * sin(time * 2.0) + 0.75 * _sip + 0.35 * sorrow, Vector2.ONE * size, 0.0, fist * Vector2(18, 0))
	c.draw_set_transform_matrix(cup)
	inked(c, PackedVector2Array([Vector2(-3, 4), Vector2(3, 4), Vector2(3, 22), Vector2(13, 28), Vector2(-13, 28), Vector2(-3, 22)]), GOLD, 2.6)
	inked(c, shape([Vector2(-18, -34), Vector2(18, -34), Vector2(17, -14), Vector2(8, 0), Vector2(0, 4), Vector2(-8, 0), Vector2(-17, -14)], Vector2.ZERO).points, GOLD, 3.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(8, -30), Vector2(15, -31), Vector2(14, -14), Vector2(6, -1)]), GOLD.darkened(0.25))
	inked(c, ellipse(Vector2(0, -34), Vector2(18, 5.5)), WINE, 2.6)
	inked(c, ellipse(Vector2(-2, -16), Vector2(4, 5)), WINE, 1.8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	hand(c, fist, "grip", GLOVES, size, 1.0, LIPS)
