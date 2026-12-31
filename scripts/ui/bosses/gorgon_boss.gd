extends ToonBoss
## The gorgon: living snakes lie on her head like a hairdo, and her stare turns everything to stone.
## Signature move: her eyes flash and a grey ray sweeps over the table.

const SKIN := Color("#B7C98B")
const SHADE := Color("#7C955C")
const PALE := Color("#DDE3B0")
const SNAKE := Color("#3F8A5C")
const SNAKE_SHADE := Color("#275A42")
const SNAKE_OTHER := Color("#2F7376")
const BELLY := Color("#D9D98C")
const DRESS := Color("#EDE3CB")
const DRESS_SHADE := Color("#B8A98A")
const LIPS := Color("#7A2A4A")
const SHADOW := Color("#4C3A6B")
const STARE := Color("#F4F08A")

var _face := mirrored([Vector2(0, -150), Vector2(26, -147), Vector2(42, -130), Vector2(48, -108), Vector2(41, -90), Vector2(25, -68), Vector2(11, -52), Vector2(0, -47)], Vector2(-6, -4))
var _shoulders := mirrored([Vector2(0, -44), Vector2(24, -46), Vector2(54, -38), Vector2(66, -18), Vector2(64, 12), Vector2(66, HEM), Vector2(0, HEM)], Vector2(-7, -4))
var _neck := shape([Vector2(-11, -66), Vector2(11, -66), Vector2(12, -46), Vector2(20, -36), Vector2(0, -28), Vector2(-20, -36), Vector2(-12, -46)], Vector2.ZERO)
## Every snake: its path from the scalp to the head, its thickness and colour. Mirrored to both sides.
const BACK_SNAKES: Array[Array] = [
	[[Vector2(20, -166), Vector2(58, -160), Vector2(74, -128), Vector2(64, -98), Vector2(80, -70), Vector2(70, -42)], 15.0, 0],
	[[Vector2(30, -152), Vector2(62, -138), Vector2(66, -104), Vector2(52, -78), Vector2(62, -50), Vector2(50, -26)], 15.0, 1],
	[[Vector2(10, -172), Vector2(48, -180), Vector2(80, -156), Vector2(86, -122), Vector2(98, -100)], 13.0, 1],
]
const TOP_SNAKES: Array[Array] = [
	[[Vector2(6, -168), Vector2(20, -192), Vector2(42, -194), Vector2(52, -178)], 12.0, 0],
	[[Vector2(2, -148), Vector2(20, -160), Vector2(40, -152), Vector2(50, -130), Vector2(48, -108), Vector2(58, -90)], 14.0, 0],
	[[Vector2(2, -158), Vector2(24, -174), Vector2(50, -164), Vector2(62, -140), Vector2(60, -120)], 14.0, 1],
]
var _snake_head := shape([Vector2(-6, -6), Vector2(5, -9), Vector2(17, -5), Vector2(20, 0), Vector2(17, 5), Vector2(5, 9), Vector2(-6, 6)], Vector2.ZERO).points
var _arm: ToonHose
var _other_arm: ToonHose
var _gaze := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/temple_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -108)
	head_radius = 62.0
	gag_duration = 2.4
	gag_pause = Vector2(2.0, 4.0)
	add_layer(_paint_back_snakes, true, true)
	add_layer(_paint_body, true, true)
	add_layer(_paint_face, true, true)
	_arm = add_hose([Vector2(-50, -30), Vector2(-82, -4), Vector2(-106, -22), Vector2(-104, -52)], 12.0, 10.0, SKIN, SHADE, 1.0)
	_other_arm = add_hose([Vector2(50, -30), Vector2(82, -4), Vector2(104, -22), Vector2(102, -52)], 12.0, 10.0, SKIN, SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_gaze = gag_wave(0.14, 0.90) * (1.0 - 0.8 * sorrow)
	for limb: ToonHose in [_arm, _other_arm]:
		limb.sway = 0.05
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


## One lock of the hairdo: a tapering snake with a pale belly line, scales and a head that looks around.
func _snake(c: Node2D, path: Array, width: float, kind: int, side: float, nr: float) -> void:
	var pace := feel(2.2, 5.5, 0.9, 4.5)
	var wave := feel(2.6, 5.0, 1.0, 4.0) + 2.0 * _gaze
	var ring: Array[Vector2] = []
	for i in range(path.size()):
		var at: Vector2 = path[i]
		var free := float(i) / (path.size() - 1) # the root does not move
		at += Vector2(sin(time * pace + nr * 1.7 - i * 0.9), cos(time * pace * 0.8 + nr - i * 0.7) * 0.6) * wave * free
		at.y += 7.0 * sorrow * free + 10.0 * droop * free
		ring.append(Vector2(at.x * side, at.y))
	var line := PackedVector2Array()
	for i in range(ring.size() - 1):
		for k in range(5):
			line.append(ring[i].cubic_interpolate(ring[i + 1], ring[maxi(i - 1, 0)], ring[mini(i + 2, ring.size() - 1)], k / 5.0))
	line.append(ring[-1])
	var skin := SNAKE if kind == 0 else SNAKE_OTHER
	ribbon(c, line, width + 5.0, width * 0.6 + 5.0, INK)
	ribbon(c, line, width, width * 0.6, skin)
	var scales := PackedVector2Array()
	for i in range(0, line.size() - 1, 2):
		var off := (line[i + 1] - line[i]).orthogonal().normalized() * width * 0.16
		scales.append(line[i] + off)
		scales.append(line[i + 1] + off)
	c.draw_multiline(scales, skin.lightened(0.28), width * 0.2)
	# The head
	var angle := (line[-1] - line[-3]).angle() + 0.22 * sin(time * pace * 1.3 + nr * 2.0)
	c.draw_set_transform_matrix(c.get_meta("body") * Transform2D(angle, Vector2.ONE * (0.55 + width / 30.0), 0.0, line[-1]))
	inked(c, _snake_head, skin, 2.8)
	for eye_side: float in [-1.0, 1.0]:
		if is_defeated:
			ink_line(c, PackedVector2Array([Vector2(5, eye_side * 5), Vector2(10, eye_side * 3)]), 2.0)
			continue
		c.draw_circle(Vector2(8, eye_side * 4.6), 3.9, INK)
		c.draw_circle(Vector2(8, eye_side * 4.6), 2.5, STARE)
		c.draw_line(Vector2(7.4, eye_side * 4.6 - 1.6), Vector2(8.6, eye_side * 4.6 + 1.6), INK, 1.4)
	if not is_defeated and (fmod(time * 0.8 + nr * 0.37, 1.0) < 0.28 or anger > 0.5): # the tongue flicks
		for fork: float in [-1.0, 1.0]:
			ink_line(c, PackedVector2Array([Vector2(20, 0), Vector2(27, 0), Vector2(32, fork * 3)]), 1.8, false, Color("#D6453A"))
	c.draw_set_transform_matrix(c.get_meta("body"))


func _paint_back_snakes(c: Node2D) -> void:
	c.set_meta("body", Transform2D.IDENTITY)
	inked(c, mirrored([Vector2(0, -178), Vector2(34, -174), Vector2(56, -152), Vector2(58, -118), Vector2(50, -90), Vector2(0, -90)], Vector2.ZERO).points, SNAKE_SHADE.darkened(0.25), 3.6)
	for k in range(BACK_SNAKES.size()):
		for side: float in [-1.0, 1.0]:
			_snake(c, BACK_SNAKES[k][0], BACK_SNAKES[k][1], BACK_SNAKES[k][2], side, k * 2.0 + side)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, SKIN, SHADE)
	# A greek dress over both shoulders
	inked(c, PackedVector2Array([Vector2(-40, -44), Vector2(-22, -30), Vector2(0, -20), Vector2(22, -30), Vector2(40, -44), Vector2(60, -34), Vector2(66, 12), Vector2(66, HEM), Vector2(-66, HEM), Vector2(-66, 12), Vector2(-60, -34)]), DRESS, 3.2)
	for x: float in [-46.0, -30.0, -12.0, 8.0, 26.0, 44.0]:
		ink_line(c, PackedVector2Array([Vector2(x, -24 if absf(x) < 20 else -34), Vector2(x * 1.08, 14)]), 2.0, false, DRESS_SHADE)
	for side: float in [-1.0, 1.0]:
		inked(c, ellipse(Vector2(side * 46, -38), Vector2(8, 8)), GOLD, 2.8)
	paint(c, _neck, SKIN, SHADE, 3.0)
	c.draw_colored_polygon(ellipse(Vector2(1, -55), Vector2(10, 5)), SHADE)
	c.draw_polyline(PackedVector2Array([Vector2(-15, -44), Vector2(0, -38), Vector2(15, -44)]), INK, 8.0)
	c.draw_polyline(PackedVector2Array([Vector2(-15, -44), Vector2(0, -38), Vector2(15, -44)]), GOLD, 4.0)


## An eye of a snake: no round pupil, only a slit.
func _snake_eye(c: Node2D, at: Vector2, side: float) -> void:
	if is_defeated or pain > 0.3 or mirth > 0.5:
		eye(c, at, Vector2(13, 12), side, SHADE)
		return
	var form := feel_line(
		[Vector2(-15, 5), Vector2(-6, -7), Vector2(7, -11), Vector2(19, -13), Vector2(13, 3), Vector2(2, 9), Vector2(-8, 9)],
		[Vector2(-15, 8), Vector2(-7, -4), Vector2(7, -11), Vector2(21, -17), Vector2(14, 2), Vector2(2, 9), Vector2(-8, 11)],
		[Vector2(-14, -5), Vector2(-4, -10), Vector2(8, -6), Vector2(17, 2), Vector2(9, 8), Vector2(0, 9), Vector2(-9, 5)],
		[Vector2(-15, 5), Vector2(-6, -7), Vector2(7, -11), Vector2(19, -13), Vector2(13, 3), Vector2(2, 9), Vector2(-8, 9)]
	)
	var open := maxf(0.14, 1.0 - _blink) * (1.0 + 0.22 * _gaze + 0.30 * anger)
	var ring := shape(Array(Transform2D(0.0, Vector2(side, open), 0.0, at) * form), Vector2.ZERO).points
	if _gaze > 0.05:
		c.draw_circle(at, 25.0 * _gaze, Color(STARE, 0.35 * _gaze))
	inked(c, ring, STARE.lerp(Color("#FF9A4A"), 0.7 * anger).lerp(Color.WHITE, 0.6 * _gaze), 3.2)
	var center := at + look * Vector2(5, 1.5)
	for part in Geometry2D.intersect_polygons(ring, ellipse(center, Vector2(lerpf(6.4, 7.6, _gaze), 13))):
		c.draw_colored_polygon(part, Color("#C98A2E").lerp(Color("#E8E27A"), _gaze))
	for part in Geometry2D.intersect_polygons(ring, ellipse(center, Vector2(lerpf(2.6, 1.6, maxf(_gaze, anger)), 12))):
		c.draw_colored_polygon(part, INK)
	# A thick lid with a long corner
	ink_line(c, PackedVector2Array([ring[2], ring[8], ring[14], ring[19]]), 5.0 - 1.6 * anger)
	ink_line(c, PackedVector2Array([at + Vector2(side * 17, -11 * open), at + Vector2(side * 27, -19)]), 3.6)


func _paint_face(c: Node2D) -> void:
	c.set_meta("body", Transform2D.IDENTITY)
	paint(c, _face, SKIN, SHADE, 3.9)
	# A paler jaw, high cheekbones and scales on the temples
	c.draw_colored_polygon(shape([Vector2(-17, -76), Vector2(0, -82), Vector2(17, -76), Vector2(10, -55), Vector2(0, -49), Vector2(-10, -55)], Vector2.ZERO).points, Color(PALE, 0.55))
	for side: float in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 46, -103), Vector2(side * 37, -95), Vector2(side * 22, -76), Vector2(side * 30, -76), Vector2(side * 40, -88)]), Color(SHADE, 0.9))
		for spot: Vector2 in [Vector2(39, -118), Vector2(43, -110), Vector2(36, -110), Vector2(40, -102), Vector2(31, -134), Vector2(24, -138), Vector2(33, -126)]:
			c.draw_arc(Vector2(side * spot.x, spot.y), 3.8, 0.2, PI - 0.2, 7, SHADE.darkened(0.25), 1.8)
		_snake_eye(c, Vector2(side * 20, -106), side)
		if pain < 0.3 and not is_defeated:
			var calm := [Vector2(4, -121), Vector2(19, -131), Vector2(40, -139)]
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, -3.0 * _gaze)) * feel_line(calm, [Vector2(3, -115), Vector2(19, -128), Vector2(42, -143)], [Vector2(7, -135), Vector2(21, -132), Vector2(38, -123)], calm), 4.4, false, SNAKE_SHADE.darkened(0.5))
		tear(c, Vector2(side * 23, -92), 0.25 + side * 0.25)
		c.draw_line(Vector2(side * 2.4, -87), Vector2(side * 4.4, -82), SHADE.darkened(0.55), 2.6) # nostrils of a snake
	var open := maxf(0.0, 9.0 * anger + 11.0 * pain + 12.0 * ha() + 4.0 * mirth + 10.0 * _gaze)
	if is_defeated or open > 3.5:
		mouth(c, Vector2(0, -72), 19.0, 3.0 - 6.0 * anger + 4.0 * mirth, open, 3.0, 5)
	else: # full dark lips, a smile longer on one side
		var sly := [Vector2(-17, -4), Vector2(-7, -7), Vector2(0, -4.5), Vector2(7, -7), Vector2(20, -10), Vector2(11, 2), Vector2(0, 6), Vector2(-10, 3)]
		var pout := [Vector2(-13, 5), Vector2(-6, -4), Vector2(0, -2), Vector2(6, -4), Vector2(13, 5), Vector2(7, 5), Vector2(0, 6.5), Vector2(-7, 5)]
		inked(c, Transform2D(0.0, Vector2(0, -66)) * shape(Array(feel_line(sly, sly, pout, sly)), Vector2.ZERO).points, LIPS, 2.4)
		ink_line(c, Transform2D(0.0, Vector2(0, -66)) * feel_line([Vector2(-16, -3), Vector2(0, 0), Vector2(19, -9)], [Vector2(-16, -3), Vector2(0, 0), Vector2(19, -9)], [Vector2(-12, 5), Vector2(0, 1.5), Vector2(12, 5)], [Vector2(-16, -3), Vector2(0, 0), Vector2(19, -9)]), 2.0)
	if not is_defeated and sorrow < 0.6: # the fangs never hide
		for side: float in [-1.0, 1.0]:
			inked(c, PackedVector2Array([Vector2(side * 9 - 3.2, -68), Vector2(side * 9 + 3.2, -68), Vector2(side * 9 - side, -56)]), Color.WHITE, 1.8)
	# The hairdo: snakes lie over the head from a parting and hang down at the temples
	for k in range(TOP_SNAKES.size()):
		for side: float in [-1.0, 1.0]:
			_snake(c, TOP_SNAKES[k][0], TOP_SNAKES[k][1], (int(TOP_SNAKES[k][2]) + (1 if side > 0.0 else 0)) % 2, side, 7.0 + k * 2.0 + side)
	# A golden comb holds them
	inked(c, PackedVector2Array([Vector2(-15, -150), Vector2(-9, -164), Vector2(-4, -158), Vector2(0, -174), Vector2(4, -158), Vector2(9, -164), Vector2(15, -150), Vector2(0, -143)]), GOLD, 2.8)
	inked(c, ellipse(Vector2(0, -153), Vector2(4.6, 5.6)), Color("#C0303A"), 2.2)
	plaster(c, Vector2(-32, -142), 0.3)


func _paint_front(c: Node2D) -> void:
	for limb: ToonHose in [_arm, _other_arm]:
		var side := 1.0 if limb == _arm else -1.0
		var size := smoothstep(0.15, 0.6, limb.reach)
		if size < 0.05:
			continue
		for i: int in [30, 34]: # bracelets
			var half := limb.normal(i) * limb.width_at(i) * 0.7
			c.draw_line(limb.point(i) + half, limb.point(i) - half, INK, 7.0)
			c.draw_line(limb.point(i) + half * 0.88, limb.point(i) - half * 0.88, GOLD, 3.4)
		hand(c, limb.tip(), "open", SKIN, size, side, LIPS)
	if _gaze > 0.1 and not mat_needed: # the ray over the table
		var from := head_position() + Vector2(-10, 0)
		var sweep := lerpf(PI + 0.30, PI - 0.24, smoothstep(0.2, 0.85, gag))
		var far := from + Vector2.from_angle(sweep) * 330.0 * _gaze
		var wide := (far - from).normalized().orthogonal() * 54.0 * _gaze
		c.draw_colored_polygon(PackedVector2Array([from + wide * 0.08, from - wide * 0.08, far - wide, far + wide]), Color(0.86, 0.86, 0.72, 0.30 * _gaze))
		c.draw_colored_polygon(PackedVector2Array([from + wide * 0.04, from - wide * 0.04, far - wide * 0.45, far + wide * 0.45]), Color(1.0, 1.0, 0.80, 0.34 * _gaze))
		for i in range(9): # everything in it turns to stone
			var s := fmod(time * 0.8 + i * 0.113, 1.0)
			var at := from.lerp(far, 0.25 + 0.75 * s) + wide * (fmod(i * 0.618, 1.0) - 0.5) * 1.5 * s
			var r := 7.0 * sin(PI * s) * _gaze
			if r > 1.5:
				inked(c, PackedVector2Array([at + Vector2(-r, -r * 0.4), at + Vector2(-r * 0.2, -r), at + Vector2(r, -r * 0.3), at + Vector2(r * 0.6, r * 0.8), at + Vector2(-r * 0.7, r * 0.7)]), Color("#A9A79E"), 1.8)
