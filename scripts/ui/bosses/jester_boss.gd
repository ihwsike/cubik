extends ToonBoss
## An evil harlequin: a white mask that never stops grinning, bells on the cap and knives in the air.
## Signature move: he juggles the knives over his head, faster and faster.

const MASK := Color("#F4EEE2")
const MASK_SHADE := Color("#BFB6BC")
const RED := Color("#B32638")
const RED_SHADE := Color("#751628")
const VIOLET := Color("#3A2A5E")
const VIOLET_SHADE := Color("#22183C")
const STEEL := Color("#CCD6DE")
const LIPS := Color("#A3142B")

var _face := mirrored([Vector2(0, -152), Vector2(29, -148), Vector2(44, -126), Vector2(45, -102), Vector2(35, -76), Vector2(16, -56), Vector2(0, -46)], Vector2(-7, -4))
var _horn := shape([Vector2(0, -136), Vector2(4, -160), Vector2(28, -184), Vector2(62, -190), Vector2(90, -168), Vector2(98, -140), Vector2(88, -138), Vector2(76, -156), Vector2(58, -160), Vector2(50, -146), Vector2(47, -122), Vector2(30, -140)], Vector2(-5, -6))
var _shoulders := mirrored([Vector2(0, -48), Vector2(34, -46), Vector2(58, -34), Vector2(66, 12), Vector2(68, HEM), Vector2(0, HEM)], Vector2.ZERO)
var _arm: ToonHose
var _other_arm: ToonHose
var _frenzy := 0.0
var _toss := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/carnival_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -104)
	head_radius = 58.0
	gag_duration = 2.8
	gag_pause = Vector2(1.6, 3.2)
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	_arm = add_hose([Vector2(-48, -32), Vector2(-80, -6), Vector2(-104, -22), Vector2(-106, -54)], 14.0, 12.0, RED, RED_SHADE, 1.0)
	_other_arm = add_hose([Vector2(48, -32), Vector2(80, -6), Vector2(102, -22), Vector2(100, -54)], 14.0, 12.0, VIOLET, VIOLET_SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_frenzy = gag_wave(0.05, 0.96) * (1.0 - 0.8 * sorrow)
	_toss += frame_time * feel(1.05, 1.7, 0.35, 1.6) * (1.0 + 0.9 * _frenzy) * (1.0 - droop)
	for limb: ToonHose in [_arm, _other_arm]:
		limb.sway = 0.07 + 0.05 * _frenzy
		limb.speed = 3.0 + 4.0 * _frenzy
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _bell(c: Node2D, at: Vector2, size: float, phase: float) -> void:
	var swing := 0.35 * sin(time * 6.0 + phase) + 0.6 * pain * sin(time * 40.0)
	c.draw_set_transform_matrix(Transform2D(swing, Vector2.ONE * size, 0.0, at))
	inked(c, ellipse(Vector2(0, 5), Vector2(8, 8)), GOLD, 2.8)
	ink_line(c, PackedVector2Array([Vector2(-5, 7), Vector2(5, 7)]), 2.2)
	c.draw_circle(Vector2(0, 10), 1.9, INK)
	glint(c, Vector2(-3, 2), Vector2(2.4, 1.4))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, RED, RED_SHADE, 4.0)
	var half := PackedVector2Array([Vector2(0, -90), Vector2(120, -90), Vector2(120, 120), Vector2(0, 120)])
	for part in Geometry2D.intersect_polygons(_shoulders.points, half):
		c.draw_colored_polygon(part, VIOLET)
	for row in range(5): # the diamonds of a harlequin
		for k in range(-3, 4):
			var at := Vector2(k * 24.0 + (12.0 if row % 2 == 1 else 0.0), -34.0 + row * 17.0)
			var diamond := PackedVector2Array([at + Vector2(0, -15), at + Vector2(10, 0), at + Vector2(0, 15), at + Vector2(-10, 0)])
			for part in Geometry2D.intersect_polygons(_shoulders.points, diamond):
				c.draw_colored_polygon(part, Color(GOLD, 0.85) if (row + k) % 2 == 0 else (VIOLET_SHADE if at.x < 0 else RED_SHADE))
	ink_line(c, _shoulders.points, 3.2, true)
	# A golden seam between the halves, with buttons in the shape of bells
	c.draw_line(Vector2(0, -20), Vector2(0, 16), INK, 6.0)
	c.draw_line(Vector2(0, -20), Vector2(0, 16), GOLD, 2.8)
	for y: float in [-2.0, 11.0]:
		inked(c, ellipse(Vector2(0, y), Vector2(5, 5)), GOLD, 2.2)
		ink_line(c, PackedVector2Array([Vector2(-3, y + 1), Vector2(3, y + 1)]), 1.6)
	# A pointed collar with bells
	for i in range(7):
		var a := lerpf(-0.12, PI + 0.12, i / 6.0)
		var root := Vector2(0, -48) + Vector2(cos(a) * 22.0, sin(a) * 9.0)
		var tip := Vector2(0, -48) + Vector2(cos(a) * 56.0, sin(a) * 32.0 + 2.0)
		var side := (tip - root).normalized().orthogonal() * 12.0
		inked(c, PackedVector2Array([root - side, root + side, tip]), [RED, GOLD, VIOLET][i % 3], 2.8)
		c.draw_polyline(PackedVector2Array([root - side * 0.45, root.lerp(tip, 0.72), root + side * 0.45]), Color(MASK, 0.75), 1.8, true)
		inked(c, ellipse(tip, Vector2(4.4, 4.4)), GOLD, 2.0)
	inked(c, ellipse(Vector2(0, -48), Vector2(25, 9)), MASK, 2.6)


func _paint_head(c: Node2D) -> void:
	var wobble := Transform2D(0.10 * sin(beat * PI * 0.5) * (1.0 + _frenzy) + 0.12 * sorrow + 0.10 * mirth * sin(time * LAUGH), Vector2(0, -56)) * Transform2D(0.0, Vector2(0, 56))
	c.draw_set_transform_matrix(wobble)
	paint(c, _face, MASK, MASK_SHADE, 4.0)
	# The mask: a crackled glaze, a ribbon at the temples and a painted beauty spot
	for crack: Array in [[Vector2(-8, -146), Vector2(-4, -136), Vector2(-9, -129)], [Vector2(-4, -136), Vector2(3, -133)], [Vector2(41, -112), Vector2(35, -106), Vector2(38, -98)], [Vector2(-12, -58), Vector2(-7, -53), Vector2(-9, -49)]]:
		ink_line(c, PackedVector2Array(crack), 1.6, false, MASK_SHADE.darkened(0.25))
	c.draw_colored_polygon(ellipse(Vector2(-27, -136), Vector2(9, 4.5), -0.7), Color(1, 1, 1, 0.9))
	for side: float in [-1.0, 1.0]:
		var at := Vector2(side * 19, -106)
		inked(c, PackedVector2Array([at + Vector2(0, -33), at + Vector2(14, 0), at + Vector2(0, 36), at + Vector2(-14, 0)]), VIOLET_SHADE if side < 0.0 else RED_SHADE, 2.6)
		eye(c, at, Vector2(12.5, 14), side, MASK_SHADE, 0.22, 0.42, Color("#FFF3A6"))
		var calm := [Vector2(4, -124), Vector2(20, -135), Vector2(38, -139)]
		ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, -4.0 * _frenzy * (1.0 if side > 0.0 else 0.2))) * feel_line(calm, [Vector2(3, -118), Vector2(20, -132), Vector2(40, -145)], [Vector2(7, -141), Vector2(21, -136), Vector2(37, -124)], calm), 4.6)
		c.draw_circle(Vector2(side * 36, -83), 7.4, Color(RED, 0.9)) # rouge in rings
		c.draw_arc(Vector2(side * 36, -83), 4.4, 0.0, TAU, 14, MASK, 1.6)
		for k in range(3): # painted lashes above and below
			var x := at.x + (k - 1) * 6.0
			ink_line(c, PackedVector2Array([Vector2(x, at.y + 17), Vector2(x + (k - 1) * 2.0, at.y + 23)]), 1.8, false, MASK if absf(k - 1.0) < 0.5 else INK)
		tear(c, Vector2(side * 22, -90), 0.25 + side * 0.25)
	inked(c, PackedVector2Array([Vector2(0, -99), Vector2(6, -84), Vector2(-6, -84)]), MASK, 2.6)
	# The grin is part of the mask: only sorrow can bend it down
	var bend: float = feel(15.0, 11.0, -11.0, 17.0)
	var gape := maxf(0.0, feel(9.0, 13.0, 5.0, 12.0) + 6.0 * _frenzy + 8.0 * pain + 12.0 * ha())
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in range(13):
		var x := lerpf(-1.0, 1.0, i / 12.0)
		var arch := 1.0 - x * x
		top.append(Vector2(x * 33.0 * (1.0 - 0.3 * sorrow), -80.0 + bend * arch + 14.0 * sorrow))
		low.append(Vector2(x * 33.0 * (1.0 - 0.3 * sorrow), -80.0 + bend * arch + 14.0 * sorrow + gape * pow(arch, 0.55)))
	var ring := top.duplicate()
	for i in range(11, 0, -1):
		ring.append(low[i])
	inked(c, ring, LIPS, 7.0)
	c.draw_colored_polygon(ring, INK)
	for i in (range(0, 12, 2) if sorrow < 0.6 else []): # sharp teeth, above and below
		c.draw_colored_polygon(PackedVector2Array([top[i], top[i + 2], (top[i] + top[i + 2]) * 0.5 + Vector2(0, minf(gape * 0.62, 11.0))]), CREAM)
	for i in (range(1, 11, 2) if sorrow < 0.6 else []):
		c.draw_colored_polygon(PackedVector2Array([low[i], low[i + 2], (low[i] + low[i + 2]) * 0.5 - Vector2(0, minf(gape * 0.52, 9.0))]), CREAM)
	if bruises > 0.05:
		ink_line(c, PackedVector2Array([Vector2(-42, -112), Vector2(-32, -104), Vector2(-36, -94), Vector2(-26, -86)]), 2.6, false, Color(INK, bruises))
	# The cap: every horn swings on its own
	for side: float in [-1.0, 1.0]:
		var swing := 0.09 * sin(time * 4.2 + side) + 0.10 * sin(beat * PI) + 0.35 * sorrow + 0.4 * droop + 0.3 * pain * sin(time * 30.0)
		var on := wobble * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(14, -146)) * Transform2D(swing, Vector2.ZERO) * Transform2D(0.0, Vector2(-14, 146))
		c.draw_set_transform_matrix(on)
		paint(c, _horn, RED if side < 0.0 else VIOLET, RED_SHADE if side < 0.0 else VIOLET_SHADE, 4.0)
		for spot: Vector2 in [Vector2(34, -166), Vector2(66, -174), Vector2(88, -156)]:
			inked(c, PackedVector2Array([spot + Vector2(0, -8), spot + Vector2(6, 0), spot + Vector2(0, 8), spot + Vector2(-6, 0)]), GOLD, 1.8)
		ink_line(c, PackedVector2Array([Vector2(12, -152), Vector2(32, -174), Vector2(60, -181), Vector2(83, -164)]), 1.8, false, (RED_SHADE if side < 0.0 else VIOLET_SHADE).darkened(0.35)) # a seam
		for k in range(5): # its stitches
			var s := k / 4.0
			var on_seam := Vector2(lerpf(16, 80, s), -158.0 - 23.0 * sin(PI * (0.12 + 0.72 * s)))
			c.draw_line(on_seam + Vector2(-2, -3), on_seam + Vector2(2, 3), Color(MASK, 0.8), 1.6)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_bell(c, on * Vector2(93, -139), 1.15, side)
	c.draw_set_transform_matrix(wobble)
	inked(c, PackedVector2Array([Vector2(-48, -126), Vector2(-24, -143), Vector2(0, -132), Vector2(24, -143), Vector2(48, -126), Vector2(46, -115), Vector2(24, -130), Vector2(0, -119), Vector2(-24, -130), Vector2(-46, -115)]), GOLD, 3.0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _knife(c: Node2D, at: Vector2, turn: float, size: float) -> void:
	c.draw_set_transform(at, turn, Vector2.ONE * size)
	inked(c, PackedVector2Array([Vector2(-5, 2), Vector2(-6, -16), Vector2(0, -32), Vector2(6, -16), Vector2(5, 2)]), STEEL, 2.6)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(0, -29), Vector2(5, -16), Vector2(4, 0)]), STEEL.darkened(0.25))
	inked(c, PackedVector2Array([Vector2(-10, 1), Vector2(10, 1), Vector2(10, 6), Vector2(-10, 6)]), GOLD, 2.2)
	inked(c, PackedVector2Array([Vector2(-3.4, 6), Vector2(3.4, 6), Vector2(3.4, 20), Vector2(-3.4, 20)]), RED, 2.2)
	for y: float in [10.0, 15.0]:
		c.draw_line(Vector2(-3, y), Vector2(3, y + 2), GOLD, 1.6)
	inked(c, ellipse(Vector2(0, 21), Vector2(3.4, 3.4)), GOLD, 1.8)
	c.draw_line(Vector2(-2.4, -4), Vector2(-3, -18), Color.WHITE, 1.8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_front(c: Node2D) -> void:
	var left := _arm.tip()
	var right := _other_arm.tip()
	var size := minf(smoothstep(0.15, 0.6, _arm.reach), smoothstep(0.15, 0.6, _other_arm.reach))
	if size < 0.05:
		return
	for limb: ToonHose in [_arm, _other_arm]: # diamonds down the sleeves
		for i: int in [10, 17, 24]:
			var center := limb.point(i)
			var along := limb.normal(i).orthogonal() * 7.0
			var across := limb.normal(i) * 5.0
			c.draw_colored_polygon(PackedVector2Array([center - along, center + across, center + along, center - across]), GOLD if i != 17 else (VIOLET if limb == _arm else RED))
	for limb: ToonHose in [_arm, _other_arm]: # frilled cuffs
		var at := limb.point(36)
		var side := limb.normal(36)
		for k: float in [-1.0, 0.0, 1.0]:
			inked(c, ellipse(at + side * k * 9.0, Vector2(6.5, 6.5) * size), MASK, 2.4)
	# Knives fly from hand to hand; in his frenzy they go high over the head
	var from := left * Vector2(20, 0) + Vector2(0, -10)
	var to := right * Vector2(20, 0) + Vector2(0, -10)
	var count := 4
	for i in range(count):
		var s := fmod(_toss * 0.55 + float(i) / count, 1.0)
		var way := s * 2.0 if s < 0.5 else 2.0 - s * 2.0
		var high := lerpf(84.0, 150.0, _frenzy) if s < 0.5 else lerpf(54.0, 108.0, _frenzy)
		if sorrow > 0.5: # he only drops them now
			high *= 0.35
		_knife(c, from.lerp(to, way) + Vector2(0, -high * 4.0 * way * (1.0 - way)), _toss * 7.0 + i * 1.7, size * 0.92)
	hand(c, left, "open", GLOVE, size, 1.0)
	hand(c, right, "open", GLOVE, size, -1.0)
