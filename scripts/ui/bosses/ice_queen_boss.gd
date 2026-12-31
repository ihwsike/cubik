extends ToonBoss
## The ice queen: a frozen face, a crown of icicles and a snowflake sceptre.
## Signature move: she breathes frost over the table towards the cube.

const SKIN := Color("#D3E8F5")
const SHADE := Color("#92B6DA")
const HAIR := Color("#F3FAFF")
const HAIR_SHADE := Color("#AFC9E6")
const ICE := Color("#A9E4F7")
const ICE_SHADE := Color("#5FA9DA")
const DRESS := Color("#3B6FB3")
const DRESS_SHADE := Color("#26487F")
const CLOAK := Color("#27406F")
const LIPS := Color("#3F63AE")
const SHADOW := Color("#5E7FC4")

var _face := mirrored([Vector2(0, -156), Vector2(28, -152), Vector2(42, -130), Vector2(43, -107), Vector2(34, -84), Vector2(16, -63), Vector2(0, -53)], Vector2(-6, -4))
var _back_hair := mirrored([Vector2(0, -190), Vector2(30, -186), Vector2(56, -164), Vector2(62, -132), Vector2(56, -98), Vector2(48, -76), Vector2(0, -70)], Vector2(-8, -5))
var _fringe := shape([
	Vector2(4, -138), Vector2(25, -139), Vector2(39, -122), Vector2(43, -98), Vector2(52, -104), Vector2(56, -132), Vector2(46, -158), Vector2(22, -174), Vector2(-4, -176),
	Vector2(-28, -172), Vector2(-48, -156), Vector2(-56, -130), Vector2(-52, -102), Vector2(-43, -96), Vector2(-41, -118), Vector2(-30, -134), Vector2(-10, -142),
], Vector2(-5, -5))
var _shoulders := mirrored([Vector2(0, -46), Vector2(24, -47), Vector2(52, -38), Vector2(62, -18), Vector2(58, 12), Vector2(62, HEM), Vector2(0, HEM)], Vector2(-7, -4))
var _cloak := mirrored([Vector2(0, -50), Vector2(40, -54), Vector2(72, -36), Vector2(86, 4), Vector2(94, HEM), Vector2(0, HEM)], Vector2(-8, -4))
var _neck := shape([Vector2(-10, -66), Vector2(10, -66), Vector2(11, -46), Vector2(18, -36), Vector2(0, -28), Vector2(-18, -36), Vector2(-11, -46)], Vector2.ZERO)
var _arm: ToonHose
var _spell_arm: ToonHose
var _breath := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/icehall_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -112)
	head_radius = 60.0
	gag_duration = 2.4
	gag_pause = Vector2(2.0, 4.0)
	add_layer(_paint_back, true, true)
	_spell_arm = add_hose([Vector2(-48, -30), Vector2(-80, -4), Vector2(-104, -24), Vector2(-106, -54)], 12.0, 10.0, DRESS, DRESS_SHADE, 1.0)
	add_layer(_paint_body, true, true)
	add_layer(_paint_face, true, true)
	_arm = add_hose([Vector2(48, -30), Vector2(80, -6), Vector2(102, -28), Vector2(98, -60)], 12.0, 10.0, DRESS, DRESS_SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_breath = gag_wave(0.12, 0.92) * (1.0 - 0.8 * sorrow)
	for limb: ToonHose in [_arm, _spell_arm]:
		limb.sway = 0.04
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


## A crystal: a light and a dark half with a white edge.
func _crystal(c: Node2D, root: Vector2, tip: Vector2, width: float, line: float = 2.8) -> void:
	var along := (tip - root).normalized()
	var side := along.orthogonal() * width
	var waist := root.lerp(tip, 0.55)
	inked(c, PackedVector2Array([root - side * 0.65, waist - side, tip, waist + side, root + side * 0.65]), ICE, line)
	c.draw_colored_polygon(PackedVector2Array([root + side * 0.5, waist + side * 0.8, tip.lerp(waist, 0.12), root.lerp(tip, 0.1)]), ICE_SHADE)
	c.draw_line(root.lerp(tip, 0.18) - side * 0.35, waist.lerp(tip, 0.45) - side * 0.35, Color(1, 1, 1, 0.9), 2.0, true)


func _snowflake(c: Node2D, at: Vector2, radius: float, turn: float, color: Color, width: float) -> void:
	for pass_nr in range(2):
		var paint_color := INK if pass_nr == 0 else color
		var w := width + (3.6 if pass_nr == 0 else 0.0)
		for i in range(6):
			var d := Vector2.from_angle(turn + TAU * i / 6.0)
			c.draw_line(at, at + d * radius, paint_color, w, true)
			for side: float in [-1.0, 1.0]:
				c.draw_line(at + d * radius * 0.56, at + d * radius * 0.56 + d.rotated(side * 0.9) * radius * 0.36, paint_color, w * 0.85, true)


func _paint_back(c: Node2D) -> void:
	paint(c, _cloak, CLOAK, CLOAK.darkened(0.3), 4.0)
	paint(c, _back_hair, HAIR, HAIR_SHADE, 4.0)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, DRESS, DRESS_SHADE)
	paint(c, _neck, SKIN, SHADE, 3.0)
	c.draw_colored_polygon(ellipse(Vector2(1, -55), Vector2(10, 5)), SHADE)
	for side: float in [-1.0, 1.0]: # frost patterns on the dress
		ink_line(c, PackedVector2Array([Vector2(side * 8, -16), Vector2(side * 22, 0), Vector2(side * 30, 14)]), 2.0, false, ICE)
		ink_line(c, PackedVector2Array([Vector2(side * 22, 0), Vector2(side * 34, -6)]), 2.0, false, ICE)
	# A collar of white fur
	for i in range(9):
		var a := lerpf(-0.24, PI + 0.24, i / 8.0)
		inked(c, ellipse(Vector2(0, -46) + Vector2(cos(a) * 45.0, sin(a) * 21.0 - 2.0), Vector2(12.5, 11.5)), HAIR, 2.8)
	for i in range(9):
		var a := lerpf(-0.24, PI + 0.24, i / 8.0)
		c.draw_circle(Vector2(0, -46) + Vector2(cos(a) * 41.0, sin(a) * 17.0 - 2.0), 9.5, HAIR)
	paint(c, _neck, SKIN, SHADE, 2.6)
	_crystal(c, Vector2(0, -34), Vector2(0, -8), 7.0)


func _paint_face(c: Node2D) -> void:
	paint(c, _face, SKIN, SHADE, 3.9)
	var is_hurt := pain > 0.3 or is_defeated
	for side: float in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 42, -95), Vector2(side * 33, -89), Vector2(side * 20, -75), Vector2(side * 30, -78), Vector2(side * 39, -86)]), Color(SHADE, 0.85))
		var at := Vector2(side * 19, -107)
		if not is_hurt:
			c.draw_colored_polygon(ellipse(at + Vector2(side * 2, -3), Vector2(15.5, 16), side * 0.25), Color(SHADOW, 0.65))
		eye(c, at, Vector2(12, 14.5), side, SHADOW, 0.42, 0.30, Color("#EFFBFF"))
		if not is_hurt:
			var root := at + Vector2(side * 9, -3)
			inked(c, PackedVector2Array([root + Vector2(-side * 3, -3), root + Vector2(side * 15, -14), root + Vector2(side * 3, 3)]), INK, 1.4)
			var calm := [Vector2(5, -121), Vector2(20, -132), Vector2(37, -135)]
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(calm, [Vector2(3, -116), Vector2(20, -129), Vector2(39, -139)], [Vector2(8, -134), Vector2(21, -131), Vector2(36, -121)], calm), 3.6, false, Color("#33538F"))
		tear(c, Vector2(side * 23, -90), 0.25 + side * 0.25)
	ink_line(c, PackedVector2Array([Vector2(-3, -89), Vector2(0, -84.5), Vector2(4, -87)]), 2.4, false, SHADE.darkened(0.35))
	if bruises > 0.05: # the ice of her face cracks
		var crack := Color("#2F4D86", bruises)
		ink_line(c, PackedVector2Array([Vector2(40, -118), Vector2(30, -112), Vector2(34, -100), Vector2(25, -92), Vector2(28, -82)]), 2.4, false, crack)
		ink_line(c, PackedVector2Array([Vector2(34, -100), Vector2(41, -96)]), 2.0, false, crack)
	if is_hurt or mirth > 0.4 or anger > 0.5:
		mouth(c, Vector2(0, -75), 15.0, 3.0 - 6.0 * anger + 3.0 * mirth, 8.0 * anger + 11.0 * pain + 12.0 * ha() + 4.0 * mirth + 5.0 * _breath, 6.0, 5)
	elif _breath > 0.2: # she blows
		inked(c, ellipse(Vector2(-4, -71), Vector2(7, 7.5)), LIPS, 2.4)
		c.draw_colored_polygon(ellipse(Vector2(-4, -71), Vector2(3.6, 4.2)), INK)
	else:
		var stern := [Vector2(-13, -1), Vector2(-6, -5), Vector2(0, -3), Vector2(6, -5), Vector2(13, -1), Vector2(7, 2.5), Vector2(0, 4), Vector2(-7, 2.5)]
		var pout := [Vector2(-11, 4), Vector2(-5, -4), Vector2(0, -2.5), Vector2(5, -4), Vector2(11, 4), Vector2(6, 4), Vector2(0, 5.5), Vector2(-6, 4)]
		inked(c, Transform2D(0.0, Vector2(0, -70)) * shape(Array(feel_line(stern, stern, pout, stern)), Vector2.ZERO).points, LIPS, 2.2)
		ink_line(c, Transform2D(0.0, Vector2(0, -70)) * feel_line([Vector2(-12, -0.5), Vector2(0, -0.5), Vector2(12, -0.5)], [Vector2(-12, 0), Vector2(0, -1), Vector2(12, 0)], [Vector2(-10, 4), Vector2(0, 1), Vector2(10, 4)], [Vector2(-12, 0), Vector2(0, 0), Vector2(12, 0)]), 1.8)
	paint(c, _fringe, HAIR, HAIR_SHADE, 3.6)
	for strand: Array in [[Vector2(-46, -140), Vector2(-30, -158), Vector2(-6, -164)], [Vector2(16, -164), Vector2(36, -152), Vector2(48, -134)], [Vector2(-52, -118), Vector2(-49, -136), Vector2(-38, -150), Vector2(-20, -157)], [Vector2(50, -112), Vector2(49, -130), Vector2(40, -144), Vector2(20, -154), Vector2(2, -155)], [Vector2(-22, -141), Vector2(-4, -151), Vector2(10, -168)]]:
		ink_line(c, PackedVector2Array(strand), 2.8, false, HAIR_SHADE.darkened(0.16))
	# The braid over the shoulder
	for i in range(6):
		var at := Vector2(45 + sin(i * 1.1) * 3.0 + i * 1.5, -86 + i * 15.0) + Vector2(sin(beat * PI - i * 0.4) * i * 0.7, 0)
		inked(c, ellipse(at, Vector2(9.5 - i * 0.5, 9.5), 0.5 if i % 2 == 0 else -0.5), HAIR if i % 2 == 0 else HAIR_SHADE.lightened(0.35), 2.8)
	# The crown
	for spike: Array in [[-40.0, -152.0, -60.0, -188.0, 6.5], [40.0, -152.0, 60.0, -188.0, 6.5], [-23.0, -164.0, -32.0, -210.0, 7.5], [23.0, -164.0, 32.0, -210.0, 7.5], [0.0, -168.0, 0.0, -224.0, 9.0]]:
		var shiver := Vector2(sin(time * 40.0 + float(spike[0])) * 1.2 * anger, 0)
		_crystal(c, Vector2(spike[0], spike[1]), Vector2(spike[2], spike[3]) + shiver, spike[4])
	inked(c, PackedVector2Array([Vector2(-48, -152), Vector2(-24, -168), Vector2(0, -173), Vector2(24, -168), Vector2(48, -152), Vector2(45, -143), Vector2(23, -158), Vector2(0, -163), Vector2(-23, -158), Vector2(-45, -143)]), Color("#DDEBF4"), 2.8)
	inked(c, ellipse(Vector2(0, -167), Vector2(5, 6)), LIPS, 2.2)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05: # the sceptre
		var fist := _arm.tip()
		var aim := Transform2D(0.16 + 0.06 * sin(beat * PI) + 0.6 * sorrow, Vector2.ONE * size, 0.0, fist * Vector2(18, 0))
		c.draw_set_transform_matrix(aim)
		inked(c, PackedVector2Array([Vector2(-3, 44), Vector2(-3, -50), Vector2(3, -50), Vector2(3, 44)]), Color("#DDEBF4"), 2.8)
		_crystal(c, Vector2(0, 40), Vector2(0, 58), 5.0, 2.4)
		_snowflake(c, Vector2(0, -66), 21.0 + 2.0 * _breath, time * 0.5, ICE.lerp(Color.WHITE, 0.5), 3.4)
		inked(c, ellipse(Vector2(0, -66), Vector2(5, 5)), LIPS, 2.0)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", SKIN, size * 0.96, -1.0, ICE)
	size = smoothstep(0.15, 0.6, _spell_arm.reach)
	if size > 0.05: # a crystal hovers over her palm
		var palm := _spell_arm.tip()
		hand(c, palm, "open", SKIN, size * 0.96, 1.0, ICE)
		var at := palm * Vector2(30, 0) + Vector2(-2, -28 + 4.0 * sin(time * 2.2))
		c.draw_circle(at, 25.0, Color(ICE, 0.20 + 0.06 * sin(time * 5.0)))
		var wide := 9.0 * (0.55 + 0.45 * absf(cos(time * 1.6)))
		inked(c, PackedVector2Array([at + Vector2(0, -21), at + Vector2(wide, -4), at + Vector2(0, 17), at + Vector2(-wide, -4)]), ICE, 2.8)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -18), at + Vector2(wide * 0.8, -4), at + Vector2(0, 14)]), ICE_SHADE)
	if _breath > 0.05 and not mat_needed:
		_paint_breath(c)


## Frost flies from her lips over the table.
func _paint_breath(c: Node2D) -> void:
	var from := head_position() + Vector2(-12, 42)
	for i in range(26):
		var age := fmod(time * (0.85 + 0.07 * (i % 5)) + i * 0.137, 1.0)
		var spread := (fmod(i * 0.618, 1.0) - 0.5) * 2.0
		var at := from + Vector2(-20.0 - 285.0 * age, 26.0 * age + spread * 78.0 * age + sin(time * 5.0 + i) * 4.0)
		var fade := sin(PI * clampf(age * 1.1, 0.0, 1.0)) * _breath
		if i % 3 == 0:
			var r := (6.0 + 8.0 * age) * fade
			for k in range(3):
				var d := Vector2.from_angle(time * 2.0 + i + PI * k / 3.0) * r
				c.draw_line(at - d, at + d, Color(1, 1, 1, 0.95 * fade), 2.4, true)
		else:
			c.draw_circle(at, (6.0 + 19.0 * age) * fade, Color(0.84, 0.95, 1.0, 0.34 * fade))
