extends ToonBoss
## "Зелёная грань": a greedy goblin, the guard of a dungeon. One hand taps the shoulder with a
## club, the other one flips a coin.

const SKIN := Color("#8DB25A")
const SHADE := Color("#5F8440")
const DARK := Color("#40602F")
const EAR_INSIDE := Color("#D79A78")
const VEST := Color("#8A5A34")
const VEST_SHADE := Color("#5F3A21")
const WOOD := Color("#A06C3C")
const WOOD_SHADE := Color("#6E4524")
const IRON := Color("#C9CCD0")
const CLAW := Color("#EFDDB2")

var _ear := shape([Vector2(38, -88), Vector2(56, -116), Vector2(92, -138), Vector2(136, -150), Vector2(118, -116), Vector2(90, -86), Vector2(50, -70)], Vector2(-4, -7))
var _ear_inside := shape([Vector2(54, -92), Vector2(74, -114), Vector2(116, -136), Vector2(98, -106), Vector2(72, -86)], Vector2(3, 5))
var _head := mirrored([Vector2(0, -156), Vector2(30, -152), Vector2(52, -130), Vector2(58, -100), Vector2(62, -76), Vector2(46, -52), Vector2(20, -40), Vector2(0, -38)], Vector2(-9, -6))
var _nose := shape([Vector2(-7, -112), Vector2(9, -112), Vector2(17, -92), Vector2(20, -76), Vector2(4, -66), Vector2(-16, -70), Vector2(-19, -84), Vector2(-9, -94)], Vector2(-5, -5))
var _shoulders := mirrored([Vector2(0, -52), Vector2(44, -48), Vector2(76, -30), Vector2(86, 12), Vector2(88, HEM), Vector2(0, HEM)], Vector2(-8, -5))
var _club := shape([Vector2(-6, 18), Vector2(-7, -10), Vector2(-14, -50), Vector2(-18, -88), Vector2(-9, -108), Vector2(9, -109), Vector2(20, -90), Vector2(15, -50), Vector2(7, -10), Vector2(6, 18)], Vector2(-6, -3))
var _arm: ToonHose
var _coin_arm: ToonHose
var _skin := SKIN
var _shade := SHADE


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/dungeon_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -100)
	head_radius = 62.0
	gag_duration = 1.1
	gag_pause = Vector2(0.9, 2.6)
	_arm = add_hose([Vector2(-62, -30), Vector2(-98, -4), Vector2(-122, -28), Vector2(-114, -58)], 15.0, 12.0, SKIN, SHADE, -1.0)
	add_layer(_paint_body, true, true)
	add_layer(_paint_face, true, true)
	_coin_arm = add_hose([Vector2(62, -30), Vector2(98, -4), Vector2(122, -30), Vector2(112, -66)], 15.0, 12.0, SKIN, SHADE, 1.0)
	_coin_arm.add_pose([Vector2(62, -30), Vector2(98, 2), Vector2(120, -14), Vector2(112, -44)])
	add_layer(_paint_front)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#ABA340"), Color("#94AE78"))
	_shade = feel_color(SHADE, Color("#7C6428"), Color("#66805A"))
	for limb: ToonHose in [_arm, _coin_arm]:
		limb.repaint(_skin, _shade)
	_arm.sway = 0.05
	_coin_arm.sway = 0.05
	_coin_arm.bend = gag_wave(0.0, 0.25) + gag_wave(0.85, 1.0) * 0.7
	for limb: ToonHose in [_arm, _coin_arm]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_body(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		var flap := sin(beat * PI + 0.8) * 0.07 + pain * 0.35 * sin(time * 40.0) + 0.45 * droop + feel(0.0, -0.22, 0.60, sin(time * LAUGH) * 0.08)
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(44, -90)) * Transform2D(flap, Vector2.ZERO) * Transform2D(0.0, Vector2(-44, 90)))
		paint(c, _ear, _skin, _shade, 4.0)
		paint(c, _ear_inside, EAR_INSIDE, EAR_INSIDE.darkened(0.2), 2.2)
		if side > 0.0: # earring
			c.draw_arc(Vector2(78, -74), 8.0, 0.0, TAU, 20, INK, 6.4)
			c.draw_arc(Vector2(78, -74), 8.0, 0.0, TAU, 20, GOLD, 2.6)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint(c, _shoulders, _skin, _shade)
	steam(c, Vector2(66, -96))
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(side * 14, -46), Vector2(side * 50, -44), Vector2(side * 62, 12), Vector2(side * 62, HEM), Vector2(side * 8, HEM), Vector2(side * 8, 12)]), VEST if side < 0.0 else VEST_SHADE, 3.2)
		for i in range(3): # stitches
			ink_line(c, PackedVector2Array([Vector2(side * (15 - i * 2), -34 + i * 13), Vector2(side * (23 - i * 2), -36 + i * 13)]), 2.4)
	if bruises > 0.05: # a lump
		inked(c, ellipse(Vector2(27, -146), Vector2(14, 19) * bruises, 0.35), Color("#D98A72"), 3.2)
	paint(c, _head, _skin, _shade, 4.2)
	plaster(c, Vector2(-44, -122), -0.3)
	for i in range(3): # the last hairs
		var x := -8.0 + i * 8.0
		ink_line(c, PackedVector2Array([Vector2(x, -154), Vector2(x * 1.6 + sin(time * 5.0 + i) * 2.0, -168), Vector2(x * 2.6 + 5.0, -174 - (i % 2) * 5)]), 2.8)
	c.draw_colored_polygon(ellipse(Vector2(-28, -140), Vector2(11, 5), -0.6), _skin.lightened(0.35))
	for wart: Vector2 in [Vector2(40, -68), Vector2(-46, -84), Vector2(30, -142)]:
		inked(c, ellipse(wart, Vector2(3.6, 3.2)), _shade, 1.8)


func _paint_face(c: Node2D) -> void:
	var greed := gag_wave()
	if greed > 0.1:
		look = look.lerp(Vector2(0.9, -0.7), 0.5) # watches the coin
	eye(c, Vector2(-24, -114), Vector2(18, 20), -1.0, _shade, 0.22 - 0.16 * greed, 0.22, Color("#FFF2B8"))
	eye(c, Vector2(24, -113), Vector2(14, 15), 1.0, _shade, 0.30 - 0.2 * greed, 0.22, Color("#FFF2B8"))
	var y := -138.0 - 5.0 * greed + 6.0 * pain
	var calm_brow := [Vector2(-48, -1), Vector2(-26, 0), Vector2(-6, 9), Vector2(0, 7), Vector2(6, 9), Vector2(24, 1), Vector2(44, 2)]
	ink_line(c, Transform2D(0.0, Vector2(0, y)) * feel_line(
		calm_brow,
		[Vector2(-52, -7), Vector2(-28, 4), Vector2(-7, 24), Vector2(0, 21), Vector2(7, 24), Vector2(26, 5), Vector2(48, -5)],
		[Vector2(-50, 14), Vector2(-28, 2), Vector2(-9, -9), Vector2(0, -7), Vector2(9, -9), Vector2(26, 2), Vector2(46, 15)],
		calm_brow
	), feel(6.4, 8.0, 5.6, 6.0))
	var smile := feel(13.0, -5.0, -12.0, 13.0)
	var gape := maxf(0.0, feel(13.0, 17.0, 0.0, 17.0) + 14.0 * pain + 7.0 * greed * (1.0 - anger - sorrow) + 18.0 * ha())
	mouth(c, Vector2(0, feel(-66.0, -62.0, -52.0, -68.0)), feel(43.0, 43.0, 30.0, 43.0), smile, gape, 17.5, 7)
	if not is_defeated:
		for side: float in [-1.0, 1.0]: # tusks
			var root := Vector2(side * feel(29.0, 29.0, 20.0, 29.0), feel(-66.0, -62.0, -52.0, -68.0) + smile * 0.55 + gape * 0.72 + 2.0)
			inked(c, PackedVector2Array([root + Vector2(-6, 2), root + Vector2(side * 3, -16), root + Vector2(6, 2)]), CREAM, 2.6)
	paint(c, _nose, _skin, _shade, 3.4)
	for side: float in [-1.0, 1.0]:
		tear(c, Vector2(side * 29.0, -90.0), 0.25 + side * 0.25)
	ink_line(c, PackedVector2Array([Vector2(8, -74), Vector2(12, -71)]), 2.8)
	ink_line(c, PackedVector2Array([Vector2(-10, -75), Vector2(-7, -72)]), 2.8)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var fist := _arm.tip()
		# The club swings to the beat.
		var swing := feel(-0.42, -0.30, -1.15, -0.42) + feel(0.13, 0.62, 0.03, 0.2) * sin(beat * PI) - 0.5 * pain
		c.draw_set_transform_matrix(Transform2D(swing, Vector2.ONE * size, 0.0, fist * Vector2(20, 0)))
		paint(c, _club, WOOD, WOOD_SHADE, 3.8)
		for knot: Vector2 in [Vector2(-5, -62), Vector2(6, -84)]:
			c.draw_arc(knot, 4.5, 0.4, 5.6, 12, WOOD_SHADE, 2.4)
		for nail: Array in [[Vector2(-15, -70), -1.0], [Vector2(16, -60), 1.0], [Vector2(18, -86), 1.0], [Vector2(-15, -94), -1.0]]:
			var at: Vector2 = nail[0]
			inked(c, PackedVector2Array([at + Vector2(0, -5), at + Vector2(12.0 * nail[1], -2), at + Vector2(0, 5)]), IRON, 2.2)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", _skin, size * 1.1, -1.0)
	size = smoothstep(0.15, 0.6, _coin_arm.reach)
	if size < 0.05:
		return
	var palm := _coin_arm.tip()
	hand(c, palm, "open", _skin, size, 1.0, CLAW)
	# The coin flies up, spins and lands in the palm.
	var flight := clampf(inverse_lerp(0.2, 0.88, gag), 0.0, 1.0)
	if gag == 0.0:
		flight = 0.0
	var at := palm * Vector2(27, 0) + Vector2(0, -128.0 * 4.0 * flight * (1.0 - flight) * 0.75 - 4.0)
	var turn := cos(flight * TAU * 3.0)
	c.draw_set_transform(at, 0.15, Vector2(size, size * maxf(0.18, absf(turn))))
	inked(c, ellipse(Vector2(0, 2), Vector2(14, 14)), Color("#B9822A"), 3.0)
	inked(c, ellipse(Vector2.ZERO, Vector2(14, 13)), GOLD, 2.4)
	c.draw_polyline(ellipse(Vector2.ZERO, Vector2(9, 8.5)), Color("#B9822A"), 2.0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if flight > 0.35 and flight < 0.65:
		inked(c, star(at + Vector2(12, -12), 15.0, time * 6.0, 4, 0.3), Color.WHITE, 1.8)
