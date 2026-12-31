extends ToonBoss
## A siren: sea-green hair, a coral crown and far too many teeth. Sailors do not come back from her rocks.
## Signature move: she plays the harp and sings, and the song drifts over the table to the cube.

const SKIN := Color("#A8DBCB")
const SHADE := Color("#6CAEA8")
const HAIR := Color("#1F7A78")
const HAIR_SHADE := Color("#124F56")
const HAIR_LIGHT := Color("#4FBFB0")
const SCALE := Color("#2E6F9A")
const SCALE_SHADE := Color("#1D4A70")
const FIN := Color("#5FC7C9")
const CORAL := Color("#E8705E")
const PEARL := Color("#FBF3EA")
const LIPS := Color("#C23A52")
const SHADOW := Color("#2D5F7E")
const BONE := Color("#EADFC6")
const SHELL := Color("#A06BC0")
const SHELL_SHADE := Color("#6B3F90")

var _face := mirrored([Vector2(0, -154), Vector2(29, -150), Vector2(43, -128), Vector2(44, -105), Vector2(35, -82), Vector2(17, -62), Vector2(0, -53)], Vector2(-6, -4))
var _ear := shape([Vector2(40, -116), Vector2(60, -136), Vector2(76, -138), Vector2(68, -122), Vector2(76, -112), Vector2(62, -106), Vector2(62, -94), Vector2(42, -96)], Vector2(-3, -3), false)
var _back_hair := mirrored([Vector2(0, -178), Vector2(36, -172), Vector2(62, -146), Vector2(66, -108), Vector2(80, -78), Vector2(72, -48), Vector2(88, -16), Vector2(78, 14), Vector2(0, 16)], Vector2(-8, -5))
var _fringe := shape([
	Vector2(18, -150), Vector2(34, -134), Vector2(44, -110), Vector2(46, -88), Vector2(56, -98), Vector2(60, -128), Vector2(50, -158), Vector2(26, -176), Vector2(-4, -180),
	Vector2(-32, -174), Vector2(-54, -154), Vector2(-60, -122), Vector2(-56, -90), Vector2(-46, -72), Vector2(-46, -98), Vector2(-36, -122), Vector2(-14, -142),
], Vector2(-5, -6))
var _shoulders := mirrored([Vector2(0, -46), Vector2(24, -47), Vector2(52, -38), Vector2(62, -18), Vector2(58, 12), Vector2(62, HEM), Vector2(0, HEM)], Vector2(-7, -4))
var _neck := shape([Vector2(-10, -66), Vector2(10, -66), Vector2(11, -46), Vector2(18, -36), Vector2(0, -28), Vector2(-18, -36), Vector2(-11, -46)], Vector2.ZERO)
var _arm: ToonHose
var _harp_arm: ToonHose
var _tail: ToonHose
var _song := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/lagoon_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -108)
	head_radius = 60.0
	gag_duration = 3.0
	gag_pause = Vector2(1.8, 3.8)
	add_layer(_paint_back, true, true)
	_tail = add_hose([Vector2(-36, -16), Vector2(-86, -6), Vector2(-134, -14), Vector2(-156, -52), Vector2(-140, -90)], 28.0, 11.0, SCALE, SCALE_SHADE, 1.0)
	add_layer(_paint_tail)
	add_layer(_paint_body, true, true)
	add_layer(_paint_face, true, true)
	_harp_arm = add_hose([Vector2(48, -30), Vector2(80, -4), Vector2(104, -18), Vector2(106, -46)], 12.0, 10.0, SKIN, SHADE, 1.0)
	_arm = add_hose([Vector2(-48, -30), Vector2(-78, -8), Vector2(-94, -34), Vector2(-88, -66)], 12.0, 10.0, SKIN, SHADE, 1.0)
	_arm.add_pose([Vector2(-48, -30), Vector2(-62, -10), Vector2(-14, -8), Vector2(40, -40)])
	add_layer(_paint_front)


func _animate() -> void:
	_song = gag_wave(0.05, 0.95) * (1.0 - 0.75 * sorrow)
	_arm.sway = 0.05
	_arm.bend = clampf(_song * 1.1, 0.0, 1.0)
	_harp_arm.sway = 0.03
	_tail.sway = feel(0.16, 0.30, 0.05, 0.26)
	_tail.speed = feel(1.8, 5.0, 0.9, 4.0)
	for limb: ToonHose in [_arm, _harp_arm, _tail]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_back(c: Node2D) -> void:
	var drift := 0.025 * sin(beat * PI - 0.7)
	c.draw_set_transform_matrix(Transform2D(drift, Vector2(0, -150)) * Transform2D(0.0, Vector2(0, 150)))
	paint(c, _back_hair, HAIR, HAIR_SHADE, 4.2)
	for side: float in [-1.0, 1.0]:
		ink_line(c, PackedVector2Array([Vector2(side * 56, -122), Vector2(side * 60, -92), Vector2(side * 70, -66), Vector2(side * 64, -36), Vector2(side * 76, -6)]), 2.8, false, HAIR_LIGHT)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_tail(c: Node2D) -> void:
	if _tail.reach < 0.3:
		return
	for i in range(4, ToonHose.SEGMENTS - 5, 4): # scales across the tail
		var half := _tail.normal(i) * _tail.width_at(i) * 0.40
		var along := _tail.normal(i).orthogonal() * -5.0
		c.draw_polyline(PackedVector2Array([_tail.point(i) + half, _tail.point(i) + half * 0.5 + along, _tail.point(i), _tail.point(i) - half * 0.5 + along, _tail.point(i) - half]), SCALE_SHADE.darkened(0.2), 2.0, true)
	c.draw_set_transform_matrix(_tail.tip())
	for side: float in [-1.0, 1.0]:
		inked(c, shape([Vector2(-4, 0), Vector2(6, side * 10), Vector2(22, side * 28), Vector2(42, side * 32), Vector2(34, side * 18), Vector2(38, side * 8), Vector2(22, side * 5), Vector2(8, 0)], Vector2.ZERO).points, FIN, 3.2)
		for k in range(3):
			ink_line(c, PackedVector2Array([Vector2(6, side * 4), Vector2(22 + k * 4, side * (22 - k * 6))]), 1.8, false, SCALE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, SKIN, SHADE)
	# A top of two scallop shells on a cord of pearls
	for side: float in [-1.0, 1.0]:
		c.draw_polyline(PackedVector2Array([Vector2(side * 24, -18), Vector2(side * 33, -34), Vector2(side * 30, -46)]), INK, 5.4)
		c.draw_polyline(PackedVector2Array([Vector2(side * 24, -18), Vector2(side * 33, -34), Vector2(side * 30, -46)]), SHELL_SHADE, 2.6)
		c.draw_polyline(PackedVector2Array([Vector2(side * 38, -2), Vector2(side * 60, 2)]), INK, 5.4)
		c.draw_polyline(PackedVector2Array([Vector2(side * 38, -2), Vector2(side * 60, 2)]), SHELL_SHADE, 2.6)
		var hinge := Vector2(side * 21, 15)
		var shell := PackedVector2Array([hinge + Vector2(-6, 0), hinge + Vector2(6, 0)] if side > 0.0 else [hinge + Vector2(-6, 0), hinge + Vector2(6, 0)])
		for i in range(11):
			var a := lerpf(-0.30, -PI + 0.30, i / 10.0)
			shell.append(hinge + Vector2(cos(a) * 24.0, sin(a) * 34.0) * (1.0 if i % 2 == 0 else 0.92))
		inked(c, shell, SHELL, 3.2)
		for i in range(1, 10, 2):
			var a := lerpf(-0.30, -PI + 0.30, i / 10.0)
			ink_line(c, PackedVector2Array([hinge, hinge + Vector2(cos(a) * 21.0, sin(a) * 30.0)]), 1.9, false, SHELL_SHADE)
		c.draw_arc(hinge, 26.0, -2.3, -1.6, 8, Color(1, 1, 1, 0.45), 3.0, true)
	inked(c, ellipse(Vector2(0, 4), Vector2(5.4, 5.4)), PEARL, 2.2)
	for side: float in [-1.0, 1.0]: # a few scales on the arms and the collarbones
		for spot: Vector2 in [Vector2(44, -34), Vector2(50, -27), Vector2(41, -26), Vector2(52, -17)]:
			c.draw_arc(Vector2(side * spot.x, spot.y), 4.2, 0.2, PI - 0.2, 7, SCALE, 1.9)
	paint(c, _neck, SKIN, SHADE, 3.0)
	c.draw_colored_polygon(ellipse(Vector2(1, -55), Vector2(10, 5)), SHADE)
	for side: float in [-1.0, 1.0]:
		for k in range(3): # gills
			ink_line(c, PackedVector2Array([Vector2(side * 9, -58 + k * 5), Vector2(side * 4, -56 + k * 5)]), 1.8, false, SHADE.darkened(0.35))
	for i in range(9): # pearls
		var a := lerpf(0.10, PI - 0.10, i / 8.0)
		inked(c, ellipse(Vector2(0, -46) + Vector2(cos(a) * 25.0, sin(a) * 15.0), Vector2(4.4, 4.4)), PEARL, 2.0)


func _paint_face(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(42, -108)) * Transform2D(0.06 * sin(time * 3.0 + side) + 0.4 * sorrow, Vector2.ZERO) * Transform2D(0.0, Vector2(-42, 108)))
		paint(c, _ear, FIN, SCALE, 3.2)
		for tip: Vector2 in [Vector2(72, -134), Vector2(72, -112), Vector2(60, -98)]:
			ink_line(c, PackedVector2Array([Vector2(44, -106), tip]), 1.8, false, SCALE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint(c, _face, SKIN, SHADE, 3.9)
	var is_hurt := pain > 0.3 or is_defeated
	for spot: Vector2 in [Vector2(-37, -92), Vector2(-32, -84), Vector2(-26, -77), Vector2(38, -92), Vector2(33, -84), Vector2(27, -77)]:
		c.draw_arc(spot, 4.0, 0.2, PI - 0.2, 8, SCALE, 1.9)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(side * 19, -107)
		if not is_hurt:
			c.draw_colored_polygon(ellipse(at + Vector2(side * 2, -2), Vector2(16, 17), side * 0.25), Color(SHADOW, 0.60))
		if _song > 0.4 and not is_hurt: # she sings with half-closed eyes that glow
			c.draw_circle(at, 19.0, Color(FIN, 0.30 * _song))
		eye(c, at, Vector2(12.5, 15), side, SHADOW, 0.34 + 0.14 * _song, 0.36, Color("#F4F3A8").lerp(FIN.lightened(0.4), 0.7 * _song))
		if not is_hurt:
			var root := at + Vector2(side * 9, -3)
			inked(c, PackedVector2Array([root + Vector2(-side * 3, -3), root + Vector2(side * 15, -13), root + Vector2(side * 3, 3)]), INK, 1.4)
			var calm := [Vector2(5, -121), Vector2(20, -132), Vector2(37, -135)]
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(calm, [Vector2(3, -115), Vector2(20, -128), Vector2(39, -139)], [Vector2(8, -134), Vector2(21, -131), Vector2(36, -121)], calm), 3.8, false, HAIR_SHADE.darkened(0.3))
		tear(c, Vector2(side * 23, -90), 0.25 + side * 0.25)
		c.draw_line(Vector2(side * 2.6, -88), Vector2(side * 3.4, -84.5), SHADE.darkened(0.45), 2.2)
	if is_hurt or mirth > 0.4 or anger > 0.5 or _song > 0.25: # a mouth full of needles
		var open := maxf(6.5, 10.0 * anger + 11.0 * pain + 13.0 * ha() + 5.0 * mirth + (13.0 + 4.0 * sin(time * 7.0)) * _song)
		var wide: float = lerpf(17.0, 12.0, _song * (1.0 - anger))
		var y := -76.0
		var ring := shape([Vector2(-wide, y), Vector2(-wide * 0.4, y - 3 + 4.0 * mirth), Vector2(wide * 0.4, y - 3 + 4.0 * mirth), Vector2(wide, y), Vector2(wide * 0.7, y + open * 0.75), Vector2(0, y + open), Vector2(-wide * 0.7, y + open * 0.75)], Vector2.ZERO).points
		inked(c, ring, LIPS, 6.0)
		c.draw_colored_polygon(ring, MOUTH if not is_defeated else INK)
		for i in range(5):
			var x := lerpf(-0.72, 0.72, i / 4.0) * wide
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - 2.6, y - 1 + 2.0 * mirth), Vector2(x + 2.6, y - 1 + 2.0 * mirth), Vector2(x, y + open * 0.42)]), Color.WHITE)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x * 0.75 - 2.2, y + open * 0.90), Vector2(x * 0.75 + 2.2, y + open * 0.90), Vector2(x * 0.75, y + open * 0.55)]), Color.WHITE)
	else:
		var sly := [Vector2(-14, -7), Vector2(-6, -6), Vector2(0, -4), Vector2(6, -6), Vector2(14, -7), Vector2(9, 1), Vector2(0, 5), Vector2(-9, 1)]
		var pout := [Vector2(-11, 4), Vector2(-5, -4), Vector2(0, -2.5), Vector2(5, -4), Vector2(11, 4), Vector2(6, 4), Vector2(0, 5.5), Vector2(-6, 4)]
		inked(c, Transform2D(0.0, Vector2(0, -70)) * shape(Array(feel_line(sly, sly, pout, sly)), Vector2.ZERO).points, LIPS, 2.2)
		ink_line(c, Transform2D(0.0, Vector2(0, -70)) * feel_line([Vector2(-13, -6), Vector2(0, -1), Vector2(13, -6)], [Vector2(-13, -6), Vector2(0, -1), Vector2(13, -6)], [Vector2(-10, 4), Vector2(0, 1), Vector2(10, 4)], [Vector2(-13, -6), Vector2(0, -1), Vector2(13, -6)]), 1.8)
		if sorrow < 0.5:
			for side: float in [-1.0, 1.0]:
				inked(c, PackedVector2Array([Vector2(side * 6 - 2.2, -71.5), Vector2(side * 6 + 2.2, -71.5), Vector2(side * 6, -65)]), Color.WHITE, 1.4)
	paint(c, _fringe, HAIR, HAIR_SHADE, 3.6)
	for strand: Array in [[Vector2(-50, -116), Vector2(-46, -140), Vector2(-28, -158), Vector2(-4, -166)], [Vector2(18, -166), Vector2(38, -154), Vector2(50, -132)]]:
		ink_line(c, PackedVector2Array(strand), 2.8, false, HAIR_LIGHT)
	# The crown of coral and pearls
	for spike: Array in [[-34.0, -164.0, -50.0, -196.0], [-14.0, -174.0, -20.0, -212.0], [10.0, -175.0, 14.0, -218.0], [32.0, -166.0, 50.0, -198.0]]:
		var root := Vector2(spike[0], spike[1])
		var tip := Vector2(spike[2], spike[3])
		var twig := root.lerp(tip, 0.55)
		for layer: Array in [[INK, 5.0], [CORAL, 0.0]]:
			c.draw_line(root, tip, layer[0], 7.0 + float(layer[1]), true)
			c.draw_circle(tip, 3.6 + float(layer[1]) * 0.5, layer[0])
			for bend: float in [-0.7, 0.7]:
				var end := twig + (tip - root).normalized().rotated(bend) * 14.0
				c.draw_line(twig, end, layer[0], 5.4 + float(layer[1]), true)
				c.draw_circle(end, 2.7 + float(layer[1]) * 0.5, layer[0])
	for i in range(7):
		var x := lerpf(-44.0, 44.0, i / 6.0)
		inked(c, ellipse(Vector2(x, -160.0 - 14.0 * (1.0 - pow(x / 44.0, 2.0))), Vector2(5.4, 5.4)), PEARL, 2.2)
	plaster(c, Vector2(-40, -140), 0.3)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _harp_arm.reach)
	if size > 0.05: # a harp of fish bones
		var fist := _harp_arm.tip()
		var on := Transform2D(0.06 * sin(beat * PI) + 0.3 * sorrow, Vector2.ONE * size, 0.0, fist * Vector2(16, 0) + Vector2(-6, -8))
		c.draw_set_transform_matrix(on)
		for x in range(6):
			var pluck := sin(time * 34.0 + x) * 2.4 * _song
			c.draw_polyline(PackedVector2Array([Vector2(-22 + x * 7, -50 + x * 1.5), Vector2(-20 + x * 6 + pluck, -22), Vector2(-17 + x * 5, 8 - x * 1.0)]), Color("#FFF3C4"), 1.8, true)
		var frame := PackedVector2Array([Vector2(-14, 14), Vector2(-28, -10), Vector2(-32, -40), Vector2(-26, -58), Vector2(-12, -54), Vector2(4, -46), Vector2(20, -52), Vector2(26, -44), Vector2(18, -10), Vector2(10, 12), Vector2(-14, 14)])
		c.draw_polyline(frame, INK, 11.0)
		c.draw_polyline(frame, BONE, 6.0)
		inked(c, ellipse(Vector2(-27, -58), Vector2(6, 6)), PEARL, 2.4)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", SKIN, size * 0.96, -1.0, CORAL)
	size = smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		hand(c, _arm.tip(), "open", SKIN, size * 0.96, 1.0, CORAL)
	if _song > 0.05 and not mat_needed:
		_paint_song(c)


## Notes on the waves of the song drift over the table.
func _paint_song(c: Node2D) -> void:
	var from := head_position() + Vector2(-20, 40)
	for k in range(3):
		var wave := PackedVector2Array()
		for i in range(26):
			var s := i / 25.0
			wave.append(from + Vector2(-310.0 * s, (k - 1) * 20.0 * s * 2.2 + sin(s * 13.0 - time * 7.0 + k) * 13.0 * s))
		c.draw_polyline(wave, Color(FIN.lightened(0.35), 0.50 * _song), 4.0, true)
	for i in range(7):
		var s := fmod(time * 0.42 + i / 7.0, 1.0)
		var at := from + Vector2(-310.0 * s, (i % 3 - 1) * 44.0 * s + sin(s * 13.0 - time * 7.0) * 13.0 * s - 10.0)
		var r := 1.25 * sin(PI * s) * _song
		if r < 0.15:
			continue
		c.draw_set_transform(at, 0.2 * sin(time * 4.0 + i), Vector2.ONE * r)
		var color: Color = [GOLD, FIN.lightened(0.3), CORAL][i % 3]
		for layer: Array in [[INK, 3.4], [color, 0.0]]:
			c.draw_line(Vector2(6, 2), Vector2(6, -24), layer[0], 3.4 + float(layer[1]))
			c.draw_line(Vector2(6, -24), Vector2(17, -16), layer[0], 4.4 + float(layer[1]))
			c.draw_colored_polygon(ellipse(Vector2(0, 3), Vector2(7.5, 5.6) + Vector2.ONE * float(layer[1]) * 0.6, -0.4), layer[0])
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
