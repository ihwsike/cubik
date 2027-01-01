extends ToonBoss
## A pharaoh's mummy: green lights burn between the bandages, and their loose ends never hang still.
## Signature move: a bandage shoots out of his sleeve and reaches for the cube.

const SKIN := Color("#E4D6B2")
const SHADE := Color("#B39F76")
const DARK := Color("#2A2318")
const GOLD_DEEP := Color("#D9A33A")
const BLUE := Color("#2F5F9E")
const BLUE_SHADE := Color("#1D3D6B")
const GLOW := Color("#7DF06A")
const FLESH := Color("#5B4A38")

var _head := mirrored([Vector2(0, -154), Vector2(30, -150), Vector2(46, -130), Vector2(47, -104), Vector2(39, -80), Vector2(22, -62), Vector2(0, -56)], Vector2(-8, -5))
var _cloth := mirrored([Vector2(0, -170), Vector2(34, -166), Vector2(56, -148), Vector2(64, -120), Vector2(72, -86), Vector2(78, -46), Vector2(54, -38), Vector2(44, -60), Vector2(42, -110), Vector2(30, -138), Vector2(0, -142)], Vector2(-6, -4))
var _shoulders := mirrored([Vector2(0, -50), Vector2(38, -48), Vector2(66, -32), Vector2(74, 12), Vector2(76, HEM), Vector2(0, HEM)], Vector2(-8, -5))
var _arm: ToonHose
var _staff_arm: ToonHose
var _grab := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/tomb_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -108)
	head_radius = 60.0
	gag_duration = 2.2
	gag_pause = Vector2(1.8, 3.8)
	_arm = add_hose([Vector2(-54, -32), Vector2(-86, -8), Vector2(-108, -30), Vector2(-102, -64)], 16.0, 13.0, SKIN, SHADE, 1.0)
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	_staff_arm = add_hose([Vector2(54, -32), Vector2(86, -8), Vector2(106, -30), Vector2(100, -64)], 16.0, 13.0, SKIN, SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_grab = gag_wave(0.10, 0.92) * (1.0 - 0.75 * sorrow)
	for limb: ToonHose in [_arm, _staff_arm]:
		limb.sway = 0.05
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


## A strip of cloth with a frayed end.
func _strip(c: Node2D, points: PackedVector2Array, width: float) -> void:
	c.draw_polyline(points, INK, width + 5.0)
	c.draw_polyline(points, SKIN, width)
	var tip := points[-1]
	var along := (tip - points[-2]).normalized()
	var side := along.orthogonal() * width * 0.5
	inked(c, PackedVector2Array([tip - side, tip + along * 7.0 - side * 0.5, tip + along * 3.0, tip + along * 8.0 + side * 0.6, tip + side]), SKIN, 2.2)


func _wrap(c: Node2D, shape_points: PackedVector2Array, bands: Array) -> void:
	for band: Array in bands: # the edges of the bandages
		for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([band[0], ((band[0] as Vector2) + (band[1] as Vector2)) * 0.5 + Vector2(0, band[2]), band[1]]), shape_points):
			ink_line(c, part, 2.4, false, SHADE.darkened(0.30))


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, SKIN, SHADE)
	_wrap(c, _shoulders.points, [[Vector2(-80, -34), Vector2(40, -52), 4.0], [Vector2(-80, -14), Vector2(80, -34), 5.0], [Vector2(-80, 6), Vector2(80, -10), 5.0], [Vector2(-80, 22), Vector2(80, 12), 4.0]])
	c.draw_colored_polygon(PackedVector2Array([Vector2(-28, -2), Vector2(-10, -8), Vector2(-14, 2), Vector2(-24, 6)]), DARK)
	# The golden collar of a pharaoh
	for ring: Array in [[50.0, 30.0, GOLD_DEEP], [42.0, 24.0, BLUE], [33.0, 18.0, GOLD_DEEP]]:
		var arc := PackedVector2Array()
		for i in range(13):
			var a := lerpf(-0.05, PI + 0.05, i / 12.0)
			arc.append(Vector2(0, -50) + Vector2(cos(a) * float(ring[0]), sin(a) * float(ring[1])))
		inked(c, arc, ring[2], 2.6)
	inked(c, ellipse(Vector2(0, -30), Vector2(7, 8)), Color("#3FA88A"), 2.6) # a scarab
	ink_line(c, PackedVector2Array([Vector2(0, -36), Vector2(0, -23)]), 1.8)


func _paint_head(c: Node2D) -> void:
	# The striped headdress
	paint(c, _cloth, GOLD_DEEP, GOLD_DEEP.darkened(0.25), 4.0)
	for side: float in [-1.0, 1.0]:
		for i in range(7):
			var y := -140.0 + i * 15.0
			var stripe := PackedVector2Array([Vector2(side * 30, y), Vector2(side * 90, y + 5), Vector2(side * 90, y + 12), Vector2(side * 30, y + 7)])
			for part in Geometry2D.intersect_polygons(_cloth.points, stripe):
				c.draw_colored_polygon(part, BLUE if side < 0.0 else BLUE_SHADE)
	ink_line(c, _cloth.points, 3.2, true)
	paint(c, _head, SKIN, SHADE, 4.0)
	_wrap(c, _head.points, [[Vector2(-60, -132), Vector2(60, -148), -4.0], [Vector2(-60, -84), Vector2(60, -98), 5.0], [Vector2(-60, -72), Vector2(60, -80), 6.0], [Vector2(-60, -146), Vector2(20, -132), -3.0]])
	# The bandages have come off: dried flesh and the bone under it
	inked(c, shape([Vector2(20, -92), Vector2(42, -96), Vector2(40, -78), Vector2(27, -64), Vector2(16, -70), Vector2(22, -80)], Vector2.ZERO).points, FLESH, 2.8)
	for k in range(3):
		ink_line(c, PackedVector2Array([Vector2(24 + k * 5, -90 + k), Vector2(22 + k * 5, -80 + k * 2), Vector2(26 + k * 3, -72)]), 1.8, false, FLESH.darkened(0.45))
	# A torn gap with ragged edges, and only light in it: he has no eyes any more
	var slit := PackedVector2Array([
		Vector2(-44, -116), Vector2(-34, -128), Vector2(-24, -122), Vector2(-14, -131), Vector2(-3, -122), Vector2(8, -127), Vector2(18, -133), Vector2(29, -124), Vector2(44, -121),
		Vector2(41, -103), Vector2(30, -92), Vector2(23, -98), Vector2(11, -92), Vector2(1, -101), Vector2(-9, -95), Vector2(-20, -89), Vector2(-28, -96), Vector2(-42, -98),
	])
	inked(c, slit, DARK, 3.6)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(side * 20, -110)
		if is_defeated:
			for turn: float in [-1.0, 1.0]:
				c.draw_line(at + Vector2(-7, -7 * turn), at + Vector2(7, 7 * turn), GLOW.darkened(0.5), 3.4)
			continue
		var lit := feel_color(GLOW, Color("#FF6A2E"), Color("#86C8D8"))
		var big := 1.0 if side < 0.0 else 0.80 # one socket has sunk deeper
		var form := feel_line(
			[Vector2(-10, 3), Vector2(-4, -4), Vector2(6, -8), Vector2(14, -9), Vector2(8, 1), Vector2(-1, 6), Vector2(-7, 6)],
			[Vector2(-11, 6), Vector2(-5, -3), Vector2(6, -9), Vector2(16, -14), Vector2(9, 0), Vector2(-1, 7), Vector2(-7, 8)],
			[Vector2(-10, -6), Vector2(-2, -6), Vector2(7, -1), Vector2(12, 5), Vector2(5, 6), Vector2(-2, 5), Vector2(-7, 0)],
			[Vector2(-11, 4), Vector2(-5, -4), Vector2(3, -7), Vector2(12, -3), Vector2(13, 3), Vector2(3, 0), Vector2(-5, 1)]
		)
		var narrow := maxf(0.10, (1.0 - _blink) * (1.0 - 0.8 * clampf(pain * 1.6, 0.0, 1.0)))
		var center := at + look * Vector2(4, 2)
		var ring := shape(Array(Transform2D(0.0, Vector2(side, narrow) * big, 0.0, center) * form), Vector2.ZERO).points
		for halo: Array in [[20.0, 0.13], [13.0, 0.22]]:
			c.draw_circle(center, float(halo[0]) * big + 1.5 * sin(time * 7.0 + side), Color(lit, halo[1]))
		c.draw_colored_polygon(ring, lit)
		c.draw_colored_polygon(Transform2D(0.0, Vector2.ONE * 0.55, 0.0, center * 0.45) * ring, lit.lerp(Color.WHITE, 0.75))
		# Light runs out of the sockets like smoke
		for k in range(3):
			var age := fmod(time * 0.7 + k / 3.0 + side * 0.17, 1.0)
			c.draw_circle(center + Vector2(side * (9 + 13 * age), -6 - 25 * age), 3.6 * sin(PI * age) * big, Color(lit, 0.5 * (1.0 - age)))
	# The bandages over the mouth have torn: bare teeth grin through
	var gape := maxf(0.0, feel(5.0, 9.0, 3.0, 8.0) + 11.0 * _grab + 10.0 * pain + 13.0 * ha())
	var smile: float = feel(4.0, -4.0, -7.0, 6.0)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in range(9):
		var x := lerpf(-1.0, 1.0, i / 8.0)
		var arch := 1.0 - x * x
		top.append(Vector2(x * 25.0, -82.0 + smile * arch + (1.5 if i % 2 == 0 else -1.5)))
		low.append(Vector2(x * 23.0, -73.0 + smile * arch * 0.7 + gape * pow(arch, 0.5) + (1.5 if i % 2 == 1 else -1.0)))
	var maw := top.duplicate()
	for i in range(8, -1, -1):
		maw.append(low[i])
	inked(c, maw, DARK, 3.2)
	for i in range(8):
		if i == 5: # one is gone
			continue
		var wide := (top[i + 1] - top[i]).x * 0.42
		var up := (top[i] + top[i + 1]) * 0.5
		var down := (low[i] + low[i + 1]) * 0.5
		inked(c, PackedVector2Array([up + Vector2(-wide, 0), up + Vector2(wide, 0), up + Vector2(wide * 0.8, 6.5), up + Vector2(-wide * 0.8, 6.5)]), Color("#E8DDB8"), 1.6)
		if i > 0 and i < 7 and gape > 2.0:
			inked(c, PackedVector2Array([down + Vector2(-wide, 0), down + Vector2(wide, 0), down + Vector2(wide * 0.8, -5.5), down + Vector2(-wide * 0.8, -5.5)]), Color("#D6C99E"), 1.6)
	for x: float in [-13.0, 12.0]: # the last threads
		c.draw_line(Vector2(x, -84 + smile * 0.6), Vector2(x + 3, -71 + smile * 0.6 + gape), SKIN, 3.4)
		c.draw_line(Vector2(x + 2.4, -84 + smile * 0.6), Vector2(x + 5.4, -71 + smile * 0.6 + gape), SHADE.darkened(0.3), 1.4)
	for spot: Array in [[Vector2(-34, -78), 7.0], [Vector2(-26, -140), 6.0], [Vector2(8, -146), 5.0]]: # old stains
		c.draw_colored_polygon(ellipse(spot[0], Vector2(spot[1], float(spot[1]) * 0.6), 0.4), Color(SHADE.darkened(0.2), 0.55))
	# The cobra over the forehead
	inked(c, PackedVector2Array([Vector2(-46, -140), Vector2(0, -152), Vector2(46, -140), Vector2(44, -131), Vector2(0, -142), Vector2(-44, -131)]), GOLD_DEEP, 3.0)
	inked(c, shape([Vector2(-5, -146), Vector2(-10, -162), Vector2(-6, -174), Vector2(0, -182), Vector2(6, -174), Vector2(10, -162), Vector2(5, -146)], Vector2.ZERO).points, GOLD, 2.8)
	for side: float in [-1.0, 1.0]:
		c.draw_circle(Vector2(side * 3, -174), 1.5, Color("#B3261A"))
	# Loose ends
	for tail: Array in [[Vector2(34, -84), 1.0, 0.0], [Vector2(-30, -148), -1.0, 1.4]]:
		var points := PackedVector2Array()
		for i in range(6):
			points.append((tail[0] as Vector2) + Vector2(float(tail[1]) * i * 8.0, i * 4.0 + sin(time * 3.4 - i * 0.7 + float(tail[2])) * i * 1.8))
		_strip(c, points, 7.0)
	tear(c, Vector2(-24, -94), 0.2)
	plaster(c, Vector2(26, -140), 0.4)


func _paint_front(c: Node2D) -> void:
	for limb: ToonHose in [_arm, _staff_arm]:
		if limb.reach > 0.4:
			for i in range(5, ToonHose.SEGMENTS - 3, 6):
				var half := limb.normal(i) * limb.width_at(i) * 0.5
				c.draw_line(limb.point(i) + half, limb.point(i + 2) - half, SHADE.darkened(0.30), 2.2, true)
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var palm := _arm.tip()
		if _grab > 0.02 and not mat_needed: # the bandage flies over the table
			var points := PackedVector2Array()
			for i in range(24):
				var s := i / 23.0
				points.append(palm.origin + Vector2(-6, -8) + Vector2(-250.0 * s * _grab, -20.0 * sin(s * PI) + sin(time * 10.0 - s * 11.0) * 13.0 * s))
			_strip(c, points, 9.0)
		hand(c, palm, "open", SKIN, size * 1.08, 1.0)
	size = smoothstep(0.15, 0.6, _staff_arm.reach)
	if size < 0.05:
		return
	var fist := _staff_arm.tip()
	c.draw_set_transform_matrix(Transform2D(0.14 + 0.06 * sin(beat * PI) + 0.6 * sorrow, Vector2.ONE * size, 0.0, fist * Vector2(18, 0)))
	inked(c, PackedVector2Array([Vector2(-3.4, 46), Vector2(-3.4, -40), Vector2(3.4, -40), Vector2(3.4, 46)]), BLUE, 2.8)
	for y: float in [-26.0, 8.0, 30.0]:
		inked(c, PackedVector2Array([Vector2(-4.6, y), Vector2(4.6, y), Vector2(4.6, y + 7), Vector2(-4.6, y + 7)]), GOLD_DEEP, 2.0)
	c.draw_arc(Vector2(0, -68), 13.0, 0.0, TAU, 26, INK, 12.0) # an ankh
	inked(c, PackedVector2Array([Vector2(-20, -54), Vector2(20, -54), Vector2(20, -45), Vector2(4.5, -45), Vector2(4.5, -36), Vector2(-4.5, -36), Vector2(-4.5, -45), Vector2(-20, -45)]), GOLD_DEEP, 3.0)
	c.draw_arc(Vector2(0, -68), 13.0, 0.0, TAU, 26, GOLD_DEEP, 6.4)
	c.draw_circle(Vector2(0, -68), 6.0, Color(GLOW, 0.25 + 0.4 * _grab))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	hand(c, fist, "grip", SKIN, size * 1.05, -1.0)
