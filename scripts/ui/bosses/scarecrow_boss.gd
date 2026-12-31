extends ToonBoss
## A scarecrow that has scared everybody away: a sack for a head, a stitched grin and embers for eyes.
## Signature move: his crows take off and fly over the table.

const SACK := Color("#C9A56A")
const SACK_SHADE := Color("#96713F")
const STRAW := Color("#EBC65A")
const STRAW_SHADE := Color("#B98E30")
const COAT := Color("#5A4A3C")
const COAT_SHADE := Color("#392E27")
const PATCH := Color("#8C3B32")
const HAT := Color("#4C3A2E")
const HAT_SHADE := Color("#2F231D")
const DARK := Color("#1D1512")
const EMBER := Color("#FF9A2E")
const CROW := Color("#3B3B4C")

var _head := shape([
	Vector2(0, -156), Vector2(30, -152), Vector2(50, -132), Vector2(52, -104), Vector2(44, -80), Vector2(26, -64), Vector2(14, -56), Vector2(18, -44),
	Vector2(-16, -44), Vector2(-13, -57), Vector2(-28, -66), Vector2(-46, -84), Vector2(-52, -108), Vector2(-47, -134), Vector2(-28, -153),
], Vector2(-9, -5))
var _shoulders := mirrored([Vector2(0, -46), Vector2(40, -46), Vector2(72, -36), Vector2(78, 12), Vector2(80, HEM), Vector2(0, HEM)], Vector2(-8, -5))
var _hat := shape([Vector2(-34, -4), Vector2(-32, -34), Vector2(-20, -58), Vector2(-6, -70), Vector2(8, -58), Vector2(26, -62), Vector2(24, -44), Vector2(34, -30), Vector2(36, -4), Vector2(0, 4)], Vector2(-7, -5))
var _brim := shape([Vector2(-78, 2), Vector2(-60, -10), Vector2(-34, -8), Vector2(0, -2), Vector2(34, -8), Vector2(58, -12), Vector2(80, -2), Vector2(62, 6), Vector2(52, 14), Vector2(38, 8), Vector2(0, 14), Vector2(-30, 9), Vector2(-46, 16), Vector2(-58, 7)], Vector2(-2, -6))
var _arm: ToonHose
var _fork_arm: ToonHose
var _caw := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/cornfield_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -106)
	head_radius = 62.0
	gag_duration = 2.8
	gag_pause = Vector2(1.8, 3.6)
	_fork_arm = add_hose([Vector2(-60, -32), Vector2(-90, -14), Vector2(-112, -34), Vector2(-108, -66)], 18.0, 16.0, COAT, COAT_SHADE, 1.0)
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	_arm = add_hose([Vector2(60, -32), Vector2(90, -20), Vector2(110, -44), Vector2(104, -78)], 18.0, 16.0, COAT, COAT_SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_caw = gag_wave(0.05, 0.98) * (1.0 - 0.7 * sorrow)
	for limb: ToonHose in [_arm, _fork_arm]:
		limb.sway = 0.07
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _tuft(c: Node2D, at: Vector2, angle: float, size: float, seed_nr: float = 0.0) -> void:
	for i in range(7):
		var a := angle + (i - 3) * 0.26 + sin(time * 2.6 + i + seed_nr) * 0.05
		var tip := at + Vector2.from_angle(a) * size * (0.78 + 0.32 * fmod(i * 0.618 + seed_nr, 1.0))
		ink_line(c, PackedVector2Array([at, tip]), 6.6)
	for i in range(7):
		var a := angle + (i - 3) * 0.26 + sin(time * 2.6 + i + seed_nr) * 0.05
		var tip := at + Vector2.from_angle(a) * size * (0.78 + 0.32 * fmod(i * 0.618 + seed_nr, 1.0))
		ink_line(c, PackedVector2Array([at, tip]), 3.4, false, STRAW if i % 2 == 0 else STRAW_SHADE)


func _crow(c: Node2D, at: Vector2, size: float, flap: float, flip: float = 1.0) -> void:
	c.draw_set_transform_matrix(Transform2D(0.0, Vector2(flip, 1) * size, 0.0, at))
	for side: float in [-1.0, 1.0]:
		var wing := PackedVector2Array([Vector2(side * 2, -4), Vector2(side * 16, -20 - flap), Vector2(side * 44, -20 - flap * 1.7), Vector2(side * 38, -8 - flap * 1.1), Vector2(side * 30, -4 - flap * 0.8), Vector2(side * 22, 2 - flap * 0.4), Vector2(side * 9, 8)])
		inked(c, wing, CROW, 2.2)
	inked(c, shape([Vector2(-14, 0), Vector2(-4, -8), Vector2(8, -6), Vector2(14, 2), Vector2(6, 9), Vector2(-8, 8)], Vector2.ZERO).points, CROW, 2.4)
	inked(c, ellipse(Vector2(-13, -6), Vector2(8, 7.5)), CROW, 2.4)
	inked(c, PackedVector2Array([Vector2(-20, -8), Vector2(-32, -3), Vector2(-19, -1)]), Color("#D9A13C"), 2.0)
	c.draw_circle(Vector2(-15, -8), 2.6, EMBER)
	c.draw_circle(Vector2(-15.6, -8), 1.2, INK)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## A crow that sits and looks around.
func _sitting_crow(c: Node2D, at: Vector2, size: float) -> void:
	var peck := maxf(0.0, sin(time * 1.7)) * 3.0
	c.draw_set_transform(at, 0.0, Vector2.ONE * size)
	inked(c, PackedVector2Array([Vector2(12, 6), Vector2(27, 18), Vector2(15, 17)]), CROW, 2.4)
	inked(c, shape([Vector2(-10, -4), Vector2(0, -14), Vector2(12, -6), Vector2(16, 8), Vector2(6, 16), Vector2(-7, 12)], Vector2.ZERO).points, CROW, 2.8)
	ink_line(c, PackedVector2Array([Vector2(0, -3), Vector2(8, 3), Vector2(12, 11)]), 2.0, false, CROW.lightened(0.35))
	inked(c, ellipse(Vector2(-6, -16 + peck), Vector2(9.5, 9)), CROW, 2.8)
	inked(c, PackedVector2Array([Vector2(-14, -19 + peck), Vector2(-28, -13 + peck), Vector2(-13, -11 + peck)]), Color("#D9A13C"), 2.2)
	c.draw_circle(Vector2(-8, -18 + peck), 3.0, EMBER)
	c.draw_circle(Vector2(-8.8, -18 + peck), 1.4, INK)
	for x: float in [-1.0, 6.0]:
		ink_line(c, PackedVector2Array([Vector2(x, 15), Vector2(x, 22)]), 2.4, false, Color("#D9A13C"))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_body(c: Node2D) -> void:
	# The pole he hangs on
	inked(c, PackedVector2Array([Vector2(-96, -40), Vector2(96, -44), Vector2(96, -33), Vector2(-96, -29)]), Color("#7A5434"), 3.0)
	paint(c, _shoulders, COAT, COAT_SHADE)
	_tuft(c, Vector2(0, -36), PI * 0.5, 26.0, 0.3)
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(side * 10, -48), Vector2(side * 36, -48), Vector2(side * 44, -24), Vector2(side * 30, -22), Vector2(side * 14, 10)]), COAT.lightened(0.10), 2.8)
	inked(c, PackedVector2Array([Vector2(40, -14), Vector2(62, -18), Vector2(66, 4), Vector2(44, 8)]), PATCH, 2.4)
	for k in range(4):
		ink_line(c, PackedVector2Array([Vector2(43 + k * 6, -20 - k), Vector2(44 + k * 6, -11 - k)]), 1.8)
	# A torn pocket with a cob of corn, mismatched buttons and straw in every hole
	_tuft(c, Vector2(-52, -34), PI * 1.2, 17.0, 0.9)
	_tuft(c, Vector2(56, -36), -0.5, 17.0, 0.4)
	inked(c, shape([Vector2(-46, -12), Vector2(-42, -26), Vector2(-36, -31), Vector2(-30, -25), Vector2(-29, -10)], Vector2.ZERO).points, STRAW, 2.6)
	for k in range(6):
		c.draw_circle(Vector2(-40.5 + (k % 2) * 6.0, -23.0 + floorf(k / 2.0) * 5.0), 1.7, STRAW_SHADE)
	inked(c, PackedVector2Array([Vector2(-48, -20), Vector2(-52, -34), Vector2(-42, -24)]), Color("#7E8F3E"), 2.2)
	inked(c, PackedVector2Array([Vector2(-54, -13), Vector2(-24, -11), Vector2(-26, 13), Vector2(-52, 13)]), COAT.lightened(0.07), 2.6)
	for k in range(4):
		ink_line(c, PackedVector2Array([Vector2(-51 + k * 7, -9), Vector2(-48 + k * 7, -9)]), 1.6, false, STRAW)
	for button: Array in [[Vector2(-7, -8), Color("#B9C2CC")], [Vector2(-5, 8), PATCH.lightened(0.2)]]:
		inked(c, ellipse(button[0], Vector2(5, 5)), button[1], 2.2)
		for dx: float in [-1.6, 1.6]:
			c.draw_circle((button[0] as Vector2) + Vector2(dx, 0), 1.1, INK)
	# A rope for a tie
	c.draw_polyline(PackedVector2Array([Vector2(-20, -46), Vector2(0, -40), Vector2(20, -46)]), INK, 8.4)
	c.draw_polyline(PackedVector2Array([Vector2(-20, -46), Vector2(0, -40), Vector2(20, -46)]), Color("#C4A878"), 4.4)
	ink_line(c, PackedVector2Array([Vector2(2, -40), Vector2(6, -26), Vector2(1, -16 + sin(time * 3.0) * 2.0)]), 7.0)
	ink_line(c, PackedVector2Array([Vector2(2, -40), Vector2(6, -26), Vector2(1, -16 + sin(time * 3.0) * 2.0)]), 3.4, false, Color("#C4A878"))


func _paint_head(c: Node2D) -> void:
	c.draw_set_transform_matrix(Transform2D(0.07 * sin(beat * PI * 0.5) + 0.12 * sorrow + 0.08 * mirth * sin(time * LAUGH) + 0.2 * droop, Vector2(0, -54)) * Transform2D(0.0, Vector2(0, 54)))
	for side: float in [-1.0, 1.0]:
		_tuft(c, Vector2(side * 42, -124), 0.55 if side > 0.0 else PI - 0.55, 34.0, side)
	paint(c, _head, SACK, SACK_SHADE, 4.2)
	for weave: Array in [[Vector2(-40, -92), Vector2(-28, -76)], [Vector2(36, -126), Vector2(46, -112)], [Vector2(30, -78), Vector2(42, -90)]]:
		for k in range(3):
			c.draw_line((weave[0] as Vector2) + Vector2(k * 4, 0), (weave[1] as Vector2) + Vector2(k * 4, 0), Color(SACK_SHADE, 0.7), 1.6)
	# The threads of the sack, its seam and a stain
	for k in range(6):
		var y := -148.0 + k * 17.0
		for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-60, y + 5), Vector2(0, y), Vector2(60, y + 5)]), _head.points):
			c.draw_polyline(part, Color(SACK_SHADE, 0.32), 1.4, true)
		for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-44 + k * 18, -160), Vector2(-48 + k * 19, -50)]), _head.points):
			c.draw_polyline(part, Color(SACK_SHADE, 0.32), 1.4, true)
	ink_line(c, PackedVector2Array([Vector2(-4, -152), Vector2(-2, -138), Vector2(-5, -126)]), 2.4, false, SACK_SHADE.darkened(0.45))
	for k in range(4):
		c.draw_line(Vector2(-8, -150 + k * 7), Vector2(2, -148 + k * 7), SACK_SHADE.darkened(0.55), 2.0)
	c.draw_colored_polygon(ellipse(Vector2(-35, -84), Vector2(9, 6), 0.5), Color(SACK_SHADE, 0.6))
	inked(c, PackedVector2Array([Vector2(20, -148), Vector2(42, -140), Vector2(37, -122), Vector2(17, -130)]), PATCH, 2.4)
	for k in range(3): # a checked rag
		c.draw_line(Vector2(24 + k * 6, -146 + k * 2), Vector2(20 + k * 6, -129 + k * 2), Color(PATCH.lightened(0.3), 0.8), 2.0)
	for k in range(3):
		ink_line(c, PackedVector2Array([Vector2(22 + k * 7, -153 + k * 3), Vector2(20 + k * 7, -143 + k * 3)]), 1.8)
	var lit := feel_color(EMBER, Color("#FF4A24"), Color("#9FC6D6"))
	for side: float in [-1.0, 1.0]:
		var at := Vector2(side * 21, -107)
		var hole := Transform2D(0.0, Vector2(side, 1.0 - 0.6 * clampf(pain * 1.6, 0.0, 1.0)), 0.0, at) * feel_line(
			[Vector2(-15, 6), Vector2(-4, -12), Vector2(16, -15), Vector2(12, 11)],
			[Vector2(-16, 10), Vector2(-7, -6), Vector2(19, -21), Vector2(13, 11)],
			[Vector2(-15, -8), Vector2(-2, -13), Vector2(16, 0), Vector2(5, 13)],
			[Vector2(-16, 9), Vector2(-2, -15), Vector2(16, 9), Vector2(0, 1)]
		)
		inked(c, hole, DARK, 3.6)
		if is_defeated:
			for turn: float in [-1.0, 1.0]: # crossed threads
				c.draw_line(at + Vector2(-10, -10 * turn), at + Vector2(10, 10 * turn), SACK, 3.6)
		elif pain < 0.3:
			var ember := at + look * Vector2(4.5, 3.5)
			for ring: Array in [[10.5, 0.25], [7.0, 0.5]]:
				c.draw_circle(ember, float(ring[0]) + sin(time * 11.0 + side) * 1.0, Color(lit, ring[1]))
			c.draw_circle(ember, 4.0, lit.lerp(Color.WHITE, 0.6))
		tear(c, at + Vector2(side * 4, 14), 0.25 + side * 0.25)
	inked(c, PackedVector2Array([Vector2(0, -98), Vector2(8, -84), Vector2(-8, -84)]), DARK, 2.4)
	# A grin that somebody has sewn up
	var gape := maxf(0.0, feel(5.0, 8.0, 1.0, 7.0) + 9.0 * _caw + 9.0 * pain + 13.0 * ha())
	var bend: float = feel(11.0, -4.0, -10.0, 12.0)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in range(9):
		var x := lerpf(-1.0, 1.0, i / 8.0)
		var arch := 1.0 - x * x
		top.append(Vector2(x * 33.0, -76.0 + bend * arch))
		low.append(Vector2(x * 33.0, -76.0 + bend * arch + gape * pow(arch, 0.6)))
	var ring := top.duplicate()
	for i in range(7, 0, -1):
		ring.append(low[i])
	if gape > 2.0:
		inked(c, ring, DARK, 3.0)
	else:
		ink_line(c, top, 3.6)
	for i in range(9):
		c.draw_line(top[i] + Vector2(-1, -6), low[i] + Vector2(1, 6), INK, 4.2, true)
		c.draw_line(top[i] + Vector2(-1, -5), low[i] + Vector2(1, 5), Color("#C4A878"), 1.6, true)
	c.draw_set_transform_matrix(Transform2D(0.07 * sin(beat * PI * 0.5) + 0.12 * sorrow + 0.2 * droop - 0.08, Vector2(-2, -138 - 12.0 * pain - 3.0 * absf(sin((beat - 0.2) * PI)))))
	paint(c, _hat, HAT, HAT_SHADE, 4.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-34, -6), Vector2(-33, -20), Vector2(0, -13), Vector2(35, -20), Vector2(36, -6), Vector2(0, 2)]), PATCH)
	# A buckle of rope, a hole in the crown with straw in it and a darned dent
	ink_line(c, PackedVector2Array([Vector2(-34, -13), Vector2(0, -6), Vector2(36, -13)]), 2.0, false, Color("#C4A878"))
	inked(c, shape([Vector2(-22, -44), Vector2(-14, -50), Vector2(-6, -45), Vector2(-9, -36), Vector2(-19, -35)], Vector2.ZERO).points, DARK, 2.4)
	_tuft(c, Vector2(-14, -41), -2.2, 13.0, 0.2)
	for k in range(3):
		c.draw_line(Vector2(12 + k * 5, -36 + k), Vector2(15 + k * 5, -28 + k), Color("#C4A878"), 1.8)
	paint(c, _brim, HAT, HAT_SHADE, 3.8)
	for x: float in [-56.0, 47.0]: # the brim is chewed
		inked(c, PackedVector2Array([Vector2(x - 6, 12), Vector2(x, 2), Vector2(x + 7, 11)]), HAT_SHADE.darkened(0.3), 2.0)
	_tuft(c, Vector2(9, -56), -1.2, 17.0, 0.7)
	plaster(c, Vector2(-14, -40), 0.3)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _fork_arm.reach)
	if size > 0.05: # the pitchfork
		var fist := _fork_arm.tip()
		c.draw_set_transform_matrix(Transform2D(-0.12 + 0.08 * sin(beat * PI) - 0.7 * sorrow - 0.4 * pain, Vector2.ONE * size, 0.0, fist * Vector2(14, 0)))
		inked(c, PackedVector2Array([Vector2(-3.4, 56), Vector2(-3.4, -56), Vector2(3.4, -56), Vector2(3.4, 56)]), Color("#8A6038"), 3.0)
		for x: float in [-17.0, 0.0, 17.0]:
			ink_line(c, PackedVector2Array([Vector2(0, -56), Vector2(x, -66), Vector2(x, -102)]), 8.0)
		for x: float in [-17.0, 0.0, 17.0]:
			ink_line(c, PackedVector2Array([Vector2(0, -56), Vector2(x, -66), Vector2(x, -102)]), 3.8, false, Color("#A6B0BA"))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_tuft(c, fist * Vector2(2, 0), fist.get_rotation(), 27.0 * size, 0.1)
	size = smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var palm := _arm.tip()
		_tuft(c, palm * Vector2(0, 0), palm.get_rotation(), 34.0 * size, 0.5)
		if _caw < 0.05:
			_sitting_crow(c, palm * Vector2(28, 0) + Vector2(0, -20), size * 1.05)
	if _caw > 0.02 and not mat_needed: # the crows are off
		var start := _arm.tip() * Vector2(28, 0) + Vector2(0, -20)
		for i in range(4):
			var s := clampf(gag * 1.55 - i * 0.16, 0.0, 1.0)
			if s <= 0.0 or s >= 1.0:
				continue
			var at := start + Vector2(-430.0 * s, -88.0 * sin(PI * s) + (i - 1.5) * 52.0 * smoothstep(0.0, 0.5, s) + sin(time * 5.0 + i) * 5.0)
			_crow(c, at, (0.95 - 0.10 * (i % 2)) * smoothstep(0.0, 0.08, s) * (1.0 - smoothstep(0.90, 1.0, s)), sin(time * 17.0 + i * 1.3) * 10.0)
