extends ToonBoss
## A sinister stage magician: a gaunt pale face in the shadow of a top hat, a monocle that glows and a black wand.
## Signature move: a tap with the wand, a puff of smoke, and the cards have become a black rabbit with red eyes.

const SKIN := Color("#D9D3C4")
const SHADE := Color("#9C9590")
const GLOW := Color("#E8402F")
const CLOTH := Color("#2C2A40")
const CLOTH_SHADE := Color("#1A1828")
const LINING := Color("#8E1F33")
const LINING_SHADE := Color("#561226")
const HAIR := Color("#2A2130")
const FUR := Color("#2B2433")

var _face := mirrored([Vector2(0, -156), Vector2(28, -152), Vector2(39, -130), Vector2(40, -112), Vector2(31, -92), Vector2(27, -74), Vector2(13, -55), Vector2(0, -46)], Vector2(-8, -4))
var _ear := shape([Vector2(38, -112), Vector2(48, -118), Vector2(54, -108), Vector2(50, -94), Vector2(39, -92)], Vector2(-3, -3))
var _side_hair := shape([Vector2(36, -148), Vector2(48, -138), Vector2(52, -120), Vector2(46, -110), Vector2(40, -114), Vector2(38, -128)], Vector2(-3, -3))
var _crown := shape([Vector2(-36, 0), Vector2(-36, -26), Vector2(-41, -60), Vector2(-44, -71), Vector2(-20, -75), Vector2(0, -73), Vector2(20, -75), Vector2(44, -71), Vector2(41, -60), Vector2(36, -26), Vector2(36, 0), Vector2(0, 5)], Vector2(-9, -3))
var _brim := shape([Vector2(-64, -8), Vector2(-44, 1), Vector2(0, 7), Vector2(44, 1), Vector2(64, -8), Vector2(50, 8), Vector2(0, 17), Vector2(-50, 8)], Vector2(-2, -5))
var _shoulders := mirrored([Vector2(0, -50), Vector2(30, -48), Vector2(56, -36), Vector2(64, 12), Vector2(64, HEM), Vector2(0, HEM)], Vector2(-8, -5))
var _cape := mirrored([Vector2(0, -46), Vector2(24, -58), Vector2(56, -92), Vector2(66, -58), Vector2(84, -30), Vector2(92, HEM), Vector2(0, HEM)], Vector2.ZERO)
var _arm: ToonHose
var _card_arm: ToonHose
var _trick := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/stage_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -106)
	head_radius = 54.0
	gag_duration = 2.6
	gag_pause = Vector2(1.6, 3.2)
	add_layer(_paint_cape, true, true)
	_arm = add_hose([Vector2(-46, -32), Vector2(-80, -8), Vector2(-104, -26), Vector2(-104, -60)], 14.0, 12.0, CLOTH, CLOTH_SHADE, 1.0)
	_arm.add_pose([Vector2(-46, -32), Vector2(-88, -26), Vector2(-108, -62), Vector2(-98, -104)])
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	_card_arm = add_hose([Vector2(46, -32), Vector2(80, -8), Vector2(102, -26), Vector2(98, -56)], 14.0, 12.0, CLOTH, CLOTH_SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_trick = gag_wave() * (1.0 - 0.5 * sorrow)
	_arm.sway = 0.05
	_arm.bend = clampf(maxf(_trick, 0.7 * anger) - 0.3 * sorrow, -0.3, 1.0)
	_card_arm.sway = 0.05
	for limb: ToonHose in [_arm, _card_arm]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_cape(c: Node2D) -> void:
	paint(c, _cape, LINING, LINING_SHADE, 4.2)
	for side: float in [-1.0, 1.0]:
		ink_line(c, PackedVector2Array([Vector2(side * 54, -84), Vector2(side * 52, -56), Vector2(side * 66, -20)]), 2.0, false, LINING_SHADE.darkened(0.2))


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, CLOTH, CLOTH_SHADE)
	inked(c, PackedVector2Array([Vector2(-13, -50), Vector2(13, -50), Vector2(20, 12), Vector2(20, HEM), Vector2(-20, HEM), Vector2(-20, 12)]), CREAM, 2.8)
	for y: float in [-24.0, -8.0, 8.0]:
		c.draw_circle(Vector2(0, y), 2.4, INK)
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(side * 12, -51), Vector2(side * 32, -46), Vector2(side * 36, -28), Vector2(side * 27, -26), Vector2(side * 18, 8)]), CLOTH.lightened(0.12), 2.6)
		inked(c, PackedVector2Array([Vector2(0, -43), Vector2(side * 18, -52), Vector2(side * 17, -33)]), LINING, 2.8)
	inked(c, ellipse(Vector2(0, -43), Vector2(4.6, 5)), LINING_SHADE, 2.2)


func _paint_head(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO))
		paint(c, _ear, SKIN, SHADE, 3.2)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint(c, _face, SKIN, SHADE, 4.0)
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO))
		paint(c, _side_hair, HAIR, HAIR.darkened(0.3), 2.8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _trick > 0.4: # watches his own trick
		look = look.lerp(Vector2(1.0, -0.1), 0.6)
	var is_hurt := pain > 0.3 or is_defeated
	var dark := SHADE.darkened(0.45)
	for side: float in [-1.0, 1.0]:
		# Hollow cheeks and dark rings under the eyes
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 38, -102), Vector2(side * 29, -92), Vector2(side * 18, -76), Vector2(side * 25, -76), Vector2(side * 31, -89)]), Color(dark, 0.6))
		var at := Vector2(side * 17, -110)
		c.draw_colored_polygon(ellipse(at + Vector2(side * 1.5, 3), Vector2(16.5, 17.5), side * 0.15), Color("#5B4A66", 0.75))
		eye(c, at, Vector2(11.5, 13), side, SHADE.darkened(0.25), 0.40 - 0.10 * _trick, 0.46, Color("#F3E7B4").lerp(Color("#FF8A6A"), 0.7 * anger))
		if not is_hurt:
			var calm := [Vector2(3, -119 + 2.0 * _trick), Vector2(16, -130), Vector2(36, -139 - 4.0 * _trick)]
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(calm, [Vector2(2, -115), Vector2(16, -128), Vector2(38, -143)], [Vector2(6, -136), Vector2(18, -132), Vector2(34, -122)], calm), 4.8, false, HAIR)
		tear(c, Vector2(side * 20, -94), 0.25 + side * 0.25)
	if not is_defeated: # the monocle glows, and brighter during the trick
		var lit := clampf(0.35 + 0.65 * _trick + 0.5 * anger + 0.12 * sin(time * 3.0), 0.0, 1.0) * (1.0 - 0.8 * sorrow)
		c.draw_circle(Vector2(17, -109), 16.0, Color(GLOW, 0.30 * lit))
		c.draw_arc(Vector2(17, -109), 17.0, 0.0, TAU, 28, INK, 5.6)
		c.draw_arc(Vector2(17, -109), 17.0, 0.0, TAU, 28, GOLD, 2.6)
		c.draw_line(Vector2(9, -118), Vector2(16, -123), Color(1, 1, 1, 0.8), 2.6, true)
		var chain := PackedVector2Array([Vector2(32, -100), Vector2(42, -78 + 2.0 * sin(beat * PI)), Vector2(35, -58), Vector2(28, -44)])
		c.draw_polyline(chain, INK, 4.0)
		c.draw_polyline(chain, GOLD, 1.8)
	# A long hooked nose
	inked(c, shape([Vector2(-4, -112), Vector2(4, -112), Vector2(7, -98), Vector2(8, -88), Vector2(1, -82), Vector2(-9, -85), Vector2(-6, -98)], Vector2.ZERO).points, SKIN, 2.8)
	c.draw_colored_polygon(PackedVector2Array([Vector2(3, -108), Vector2(6, -98), Vector2(7, -88), Vector2(2, -84), Vector2(2, -98)]), SHADE)
	# A crooked grin full of small teeth
	var gape := maxf(0.0, feel(7.0, 9.0, 0.0, 9.0) + 4.0 * _trick + 11.0 * pain + 12.0 * ha())
	mouth(c, Vector2(1, feel(-73.0, -69.0, -64.0, -74.0)), feel(18.0, 17.0, 11.0, 19.0), feel(8.0, -3.0, -6.0, 8.0), gape, 13.0, 7)
	var curl := 2.0 * sin(beat * PI) + 5.0 * _trick - 14.0 * sorrow - 8.0 * droop
	for side: float in [-1.0, 1.0]: # a thin moustache with sharp ends
		inked(c, PackedVector2Array([Vector2(side * 1, -82), Vector2(side * 13, -84), Vector2(side * 27, -88 - curl * 0.4), Vector2(side * 45, -103 - curl), Vector2(side * 30, -82 - curl * 0.3), Vector2(side * 14, -78), Vector2(side * 1, -78)]), HAIR, 2.0)
	inked(c, PackedVector2Array([Vector2(-6, -54), Vector2(0, -57), Vector2(6, -54), Vector2(1 + 1.5 * sin(time * 3.0), -27)]), HAIR, 2.6) # goatee
	# The brim throws a shadow over the forehead
	c.draw_colored_polygon(PackedVector2Array([Vector2(-37, -141), Vector2(37, -141), Vector2(39, -128), Vector2(20, -124), Vector2(0, -127), Vector2(-20, -124), Vector2(-39, -128)]), Color(HAIR, 0.42))
	_paint_hat(c)


func _paint_hat(c: Node2D) -> void:
	var hop := -3.0 * absf(sin((beat - 0.2) * PI)) - 18.0 * pain
	c.draw_set_transform(Vector2(1, -143 + hop), 0.06 + 0.02 * sin(time * 2.2) + 0.10 * bruises + 0.05 * sorrow, Vector2.ONE)
	paint(c, _crown, CLOTH, CLOTH_SHADE, 4.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-35.5, -4), Vector2(-36, -22), Vector2(0, -17), Vector2(36, -22), Vector2(35.5, -4), Vector2(0, 2)]), LINING)
	ink_line(c, PackedVector2Array([Vector2(-36, -22), Vector2(0, -17), Vector2(36, -22)]), 2.6)
	glint(c, Vector2(-25, -45), Vector2(3.6, 13), 0.08)
	paint(c, _brim, CLOTH, CLOTH_SHADE, 3.8)
	inked(c, PackedVector2Array([Vector2(16, -44), Vector2(29, -41), Vector2(26, -22), Vector2(13, -25)]), CREAM, 2.2) # a card behind the band
	c.draw_colored_polygon(PackedVector2Array([Vector2(21, -39), Vector2(25, -33), Vector2(20, -28), Vector2(17, -34)]), LINING)
	plaster(c, Vector2(-14, -52), 0.2)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_rabbit(c: Node2D, at: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var tilt := side * (0.16 + 0.10 * sin(time * 7.0 + side))
		var ear := Transform2D(tilt, at + Vector2(side * 9, -30))
		inked(c, ear * ellipse(Vector2(0, -20), Vector2(7.5, 22)), FUR, 3.0)
		c.draw_colored_polygon(ear * ellipse(Vector2(0, -19), Vector2(3.4, 15)), Color("#7C2A3A"))
	inked(c, ellipse(at + Vector2(0, -18), Vector2(23, 20)), FUR, 3.4)
	for side: float in [-1.0, 1.0]:
		c.draw_circle(at + Vector2(side * 9, -21), 6.6, Color(GLOW, 0.35))
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(side * 4, -19), at + Vector2(side * 14, -26), at + Vector2(side * 13, -18), at + Vector2(side * 8, -16)]), GLOW)
		c.draw_circle(at + Vector2(side * 9.5, -20.5), 1.6, Color("#FFE9A8"))
	inked(c, ellipse(at + Vector2(0, -14), Vector2(3.4, 2.6)), Color("#7C2A3A"), 1.6)
	inked(c, PackedVector2Array([at + Vector2(-3.6, -10), at + Vector2(3.6, -10), at + Vector2(3, -3), at + Vector2(-3, -3)]), Color.WHITE, 1.8)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var fist := _arm.tip()
		var aim := Transform2D(-PI * 0.5 - 0.5 + 0.7 * _trick + 0.2 * sin(time * 7.0) * _trick + 0.10 * sin(beat * PI) - 0.7 * sorrow, Vector2.ONE * size, 0.0, fist * Vector2(17, 0))
		c.draw_set_transform_matrix(aim)
		inked(c, PackedVector2Array([Vector2(-16, -3), Vector2(52, -3), Vector2(52, 3), Vector2(-16, 3)]), CLOTH, 2.8)
		for x: float in [-16.0, 42.0]:
			inked(c, PackedVector2Array([Vector2(x, -3.4), Vector2(x + 11, -3.4), Vector2(x + 11, 3.4), Vector2(x, 3.4)]), CREAM, 2.4)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", GLOVE, size, 1.0)
		var tip := aim * Vector2(56, 0)
		for i in range(4): # sparks from the wand
			var age := fmod(time * 0.9 + i * 0.27, 1.0)
			var r := (4.0 + 7.0 * _trick) * sin(PI * age)
			if r > 1.2:
				inked(c, star(tip + Vector2(sin(i * 4.1) * 24.0 * age, 34.0 * age * age - 14.0 * age), r, time * 4.0 + i, 4 if i % 2 == 0 else 5, 0.4), [GLOW, GOLD, Color("#B06BE0"), GLOW][i], 1.8)
	size = smoothstep(0.15, 0.6, _card_arm.reach)
	if size < 0.05:
		return
	var palm := _card_arm.tip()
	var root := palm * Vector2(18, 0) + Vector2(0, 4)
	var smoke := clampf(inverse_lerp(0.24, 0.46, gag), 0.0, 1.0) + clampf(inverse_lerp(0.74, 0.96, gag), 0.0, 1.0)
	if gag > 0.35 and gag < 0.85 and sorrow < 0.5: # abracadabra
		_paint_rabbit(c, root + Vector2(0, -14 - 5.0 * absf(sin(time * 6.0))))
		hand(c, palm, "grip", GLOVE, size, -1.0)
		_paint_puff(c, root, smoke)
		return
	for i in range(4): # the fan of cards
		var spread := lerpf(-0.62, 0.72, i / 3.0) * (0.85 + 0.15 * sin(beat * PI)) * (1.0 - 0.5 * sorrow)
		var card := Transform2D(spread, Vector2.ONE * size, 0.0, root)
		inked(c, card * PackedVector2Array([Vector2(-12, -46), Vector2(12, -46), Vector2(12, -8), Vector2(-12, -8)]), CREAM, 2.6)
		var red := i % 2 == 0
		var pip := card * Vector2(-4, -36)
		if red:
			c.draw_colored_polygon(card * PackedVector2Array([Vector2(-4, -42), Vector2(1, -35), Vector2(-4, -28), Vector2(-9, -35)]), LINING)
		else:
			c.draw_circle(pip + Vector2(-2.6, 1), 3.2, INK)
			c.draw_circle(pip + Vector2(2.6, 1), 3.2, INK)
			c.draw_circle(pip + Vector2(0, -3), 3.2, INK)
	hand(c, palm, "grip", GLOVE, size, -1.0)
	if sorrow < 0.5:
		_paint_puff(c, root, smoke)


func _paint_puff(c: Node2D, at: Vector2, step: float) -> void:
	var age := fmod(step, 1.0)
	if gag == 0.0 or age <= 0.0:
		return
	for i in range(7):
		puff(c, at + Vector2.from_angle(i * 0.9) * 34.0 * age + Vector2(0, -26), 21.0 - (i % 3) * 3.0, age, Color("#6B4F85"))
