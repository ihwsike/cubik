extends ToonBoss
## The cursed baron: a werewolf in what is left of his velvet coat, with broken shackles on his wrists.
## Signature move: he throws his head back and howls at the moon.

const SKIN := Color("#7D6E6A")
const SHADE := Color("#51464A")
const LIGHT := Color("#C2AF9C")
const LIGHT_SHADE := Color("#96826F")
const COAT := Color("#2F6B5C")
const COAT_SHADE := Color("#1B443E")
const LACE := Color("#EFE6D2")
const IRON := Color("#7F8A96")
const IRON_SHADE := Color("#535D6A")
const CLAW := Color("#EFE3C6")

var _head := mirrored([Vector2(0, -160), Vector2(26, -158), Vector2(47, -144), Vector2(56, -124), Vector2(74, -104), Vector2(58, -98), Vector2(68, -80), Vector2(48, -78), Vector2(50, -62), Vector2(30, -62), Vector2(20, -50), Vector2(0, -50)], Vector2(-8, -5))
var _ear := shape([Vector2(18, -148), Vector2(26, -182), Vector2(40, -204), Vector2(52, -176), Vector2(54, -138), Vector2(38, -132)], Vector2(-5, -4))
var _ear_inside := shape([Vector2(29, -148), Vector2(33, -174), Vector2(40, -188), Vector2(46, -170), Vector2(46, -142)], Vector2.ZERO)
var _snout := mirrored([Vector2(0, -116), Vector2(12, -113), Vector2(20, -100), Vector2(32, -88), Vector2(28, -74), Vector2(12, -70), Vector2(0, -72)], Vector2(-5, -4))
var _shoulders := mirrored([Vector2(0, -56), Vector2(42, -54), Vector2(74, -36), Vector2(84, 12), Vector2(86, HEM), Vector2(0, HEM)], Vector2(-9, -5))
var _arm: ToonHose
var _other_arm: ToonHose
var _skin := SKIN
var _shade := SHADE
var _howl := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/moonwood_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -110)
	head_radius = 64.0
	gag_duration = 2.6
	gag_pause = Vector2(2.0, 3.8)
	_arm = add_hose([Vector2(-60, -34), Vector2(-94, -6), Vector2(-116, -32), Vector2(-104, -70)], 19.0, 15.0, SKIN, SHADE, 1.0)
	_arm.add_pose([Vector2(-60, -34), Vector2(-100, -26), Vector2(-124, -66), Vector2(-112, -112)])
	_other_arm = add_hose([Vector2(60, -34), Vector2(92, -6), Vector2(112, -32), Vector2(100, -70)], 19.0, 15.0, SKIN, SHADE, 1.0)
	_other_arm.add_pose([Vector2(60, -34), Vector2(96, -26), Vector2(114, -66), Vector2(104, -112)])
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	add_layer(_paint_front)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#7C5450"), Color("#79808C"))
	_shade = feel_color(SHADE, Color("#4F2C33"), Color("#4E5564"))
	_howl = gag_wave() * (1.0 - 0.6 * sorrow)
	for limb: ToonHose in [_arm, _other_arm]:
		limb.repaint(_skin, _shade)
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)
		limb.sway = 0.05
		limb.bend = clampf(maxf(_howl * 0.7, feel(0.0, 0.95, -0.3, 0.6)), -0.3, 1.0)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, _skin, _shade)
	# Fur on the chest under a torn lace jabot
	inked(c, PackedVector2Array([Vector2(-20, -50), Vector2(-24, 4), Vector2(-14, 14), Vector2(-14, HEM), Vector2(14, HEM), Vector2(14, 14), Vector2(24, 4), Vector2(20, -50)]), LIGHT_SHADE, 2.6)
	for i in range(3):
		var y := 4.0 - i * 15.0
		var half := 12.0 + i * 3.5
		inked(c, PackedVector2Array([Vector2(-half, y - 15), Vector2(half, y - 15), Vector2(half + 3, y), Vector2(half * 0.45, y - 4), Vector2(half * 0.1, y + 6), Vector2(-half * 0.4, y - 3), Vector2(-half - 2, y + 3)]), LACE, 2.4)
		for x: float in [-0.5, 0.35]:
			ink_line(c, PackedVector2Array([Vector2(half * x, y - 12), Vector2(half * x * 1.2, y - 5)]), 1.6, false, LACE.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		var half := PackedVector2Array()
		for p: Vector2 in [Vector2(16, -54), Vector2(46, -54), Vector2(72, -38), Vector2(83, -20), Vector2(70, -13), Vector2(79, -1), Vector2(70, 8), Vector2(74, HEM), Vector2(16, HEM), Vector2(20, 10), Vector2(27, 2), Vector2(21, -12)]:
			half.append(p * Vector2(side, 1))
		inked(c, half, COAT if side < 0.0 else COAT_SHADE, 3.2)
		# Golden braid along the edge and a wide lapel
		var braid := PackedVector2Array([Vector2(side * 22, HEM), Vector2(side * 26, 10), Vector2(side * 33, 2), Vector2(side * 27, -14)])
		c.draw_polyline(braid, INK, 6.0)
		c.draw_polyline(braid, GOLD, 3.0)
		var lapel := PackedVector2Array([Vector2(side * 14, -56), Vector2(side * 36, -56), Vector2(side * 52, -38), Vector2(side * 38, -33), Vector2(side * 42, -24), Vector2(side * 24, -8)])
		inked(c, lapel, COAT.lightened(0.10) if side < 0.0 else COAT, 2.8)
		c.draw_polyline(PackedVector2Array([Vector2(side * 34, -52), Vector2(side * 46, -39), Vector2(side * 34, -34), Vector2(side * 37, -26), Vector2(side * 25, -13)]), GOLD, 2.2)
		for y: float in [2.0, 18.0]: # buttons, one is gone
			if side < 0.0 or y > 10.0:
				inked(c, ellipse(Vector2(side * 42, y - 8), Vector2(4.6, 4.6)), GOLD, 2.2)
		# An epaulette with a fringe
		for k in range(5):
			ink_line(c, PackedVector2Array([Vector2(side * (54 + k * 6), -38 + k * 3.4), Vector2(side * (57 + k * 6.4), -26 + k * 4.0 + sin(time * 4.0 + k) * 1.2)]), 4.6)
			ink_line(c, PackedVector2Array([Vector2(side * (54 + k * 6), -38 + k * 3.4), Vector2(side * (57 + k * 6.4), -26 + k * 4.0 + sin(time * 4.0 + k) * 1.2)]), 2.2, false, GOLD)
		inked(c, ellipse(Vector2(side * 66, -39), Vector2(17, 6.5), side * 0.5), GOLD, 2.8)
	steam(c, Vector2(62, -118))


func _paint_head(c: Node2D) -> void:
	var up := _howl
	c.draw_set_transform_matrix(Transform2D(0.05 * sin(beat * PI) + 0.10 * sorrow, Vector2(1.0, 1.0 - 0.06 * up), 0.0, Vector2(0, -56 - 6.0 * up)) * Transform2D(0.0, Vector2(0, 56)))
	for side: float in [-1.0, 1.0]:
		var twitch := sin(beat * PI + side) * 0.05 + 0.55 * droop + feel(0.0, 0.32, 0.75, 0.05) + 0.30 * up + 0.3 * pain
		var base := Transform2D(0.0, Vector2(0, -56 - 6.0 * up)) * Transform2D(0.0, Vector2(0, 56))
		c.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(38, -140)) * Transform2D(twitch, Vector2.ZERO) * Transform2D(0.0, Vector2(-38, 140)))
		paint(c, _ear, _skin, _shade, 4.0)
		c.draw_colored_polygon(_ear_inside.points, Color("#C98F86"))
	c.draw_set_transform_matrix(Transform2D(0.05 * sin(beat * PI) + 0.10 * sorrow, Vector2(1.0, 1.0 - 0.06 * up), 0.0, Vector2(0, -56 - 6.0 * up)) * Transform2D(0.0, Vector2(0, 56)))
	paint(c, _head, _skin, _shade, 4.2)
	for k in range(3): # a tuft on the forehead
		ink_line(c, PackedVector2Array([Vector2(-10 + k * 9, -157), Vector2(-7 + k * 8, -148), Vector2(-5 + k * 6, -140 - (k % 2) * 4)]), 2.4)
	var rise_eye := -9.0 * up
	for side: float in [-1.0, 1.0]:
		c.draw_colored_polygon(ellipse(Vector2(side * 24, -122 + rise_eye), Vector2(18, 17), side * 0.3), Color(_shade, 0.8))
		if up > 0.5 and pain < 0.3 and not is_defeated: # the eyes are shut while he howls
			ink_line(c, PackedVector2Array([Vector2(side * 12, -120 + rise_eye), Vector2(side * 23, -128 + rise_eye), Vector2(side * 36, -124 + rise_eye)]), 4.4)
		else:
			eye(c, Vector2(side * 23, -122 + rise_eye), Vector2(12.5, 13), side, _shade, 0.28, 0.5, Color("#FFE27A"))
		var calm := [Vector2(6, -128), Vector2(24, -142), Vector2(42, -143)]
		ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, rise_eye)) * feel_line(calm, [Vector2(3, -122), Vector2(23, -138), Vector2(45, -148)], [Vector2(8, -145), Vector2(25, -141), Vector2(43, -129)], calm), 6.4)
		tear(c, Vector2(side * 30, -108), 0.25 + side * 0.25)
	var gape := maxf(3.0, feel(9.0, 15.0, 3.0, 14.0) + 20.0 * up + 10.0 * pain + 13.0 * ha())
	_paint_maw(c, gape, up)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if up > 0.4: # the sound of the howl
		for i in range(3):
			var age := fmod(time * 0.8 + i / 3.0, 1.0)
			for side: float in [-1.0, 1.0]:
				var from := -PI * 0.5 + side * 0.65
				c.draw_arc(head_position() + Vector2(0, 10), 78.0 + 34.0 * age, from - 0.20, from + 0.20, 10, Color(CREAM, 0.8 * sin(PI * age) * up), 4.0, true)


## The snout with a jaw that drops open.
func _paint_maw(c: Node2D, gape: float, up: float) -> void:
	var lift := -13.0 * up
	var narrow := 1.0 - 0.35 * up
	var jaw := shape([Vector2(-25 * narrow, -84 + lift), Vector2(25 * narrow, -84 + lift), Vector2(20 * narrow, -70 + gape + lift * 0.6), Vector2(0, -62 + gape + lift * 0.6), Vector2(-20 * narrow, -70 + gape + lift * 0.6)], Vector2.ZERO).points
	inked(c, jaw, LIGHT_SHADE, 3.4)
	var inside := shape([Vector2(-21 * narrow, -84 + lift), Vector2(21 * narrow, -84 + lift), Vector2(15 * narrow, -75 + gape + lift * 0.6), Vector2(0, -70 + gape + lift * 0.6), Vector2(-15 * narrow, -75 + gape + lift * 0.6)], Vector2.ZERO).points
	c.draw_colored_polygon(inside, MOUTH)
	if gape > 11.0:
		for part in Geometry2D.intersect_polygons(inside, ellipse(Vector2(0, -70 + gape + lift * 0.6), Vector2(11, 9))):
			c.draw_colored_polygon(part, TONGUE)
	for side: float in [-1.0, 1.0]: # lower fangs
		inked(c, PackedVector2Array([Vector2(side * 13 * narrow - 4, -73 + gape + lift * 0.6), Vector2(side * 13 * narrow + 4, -73 + gape + lift * 0.6), Vector2(side * 13 * narrow, -84 + gape + lift * 0.6)]), Color.WHITE, 1.8)
	var on := Transform2D(0.0, Vector2(narrow, 1.0), 0.0, Vector2(0, lift))
	var top := Shape.new()
	top.points = on * _snout.points
	for part in _snout.shade:
		top.shade.append(on * part)
	for side: float in [-1.0, 1.0]: # upper fangs
		for x: float in [9.0, 20.0]:
			inked(c, on * PackedVector2Array([Vector2(side * x - 4, -76), Vector2(side * x + 4, -76), Vector2(side * x, -63 if x > 10.0 else -68)]), Color.WHITE, 1.8)
	paint(c, top, LIGHT, LIGHT_SHADE, 3.2)
	inked(c, on * ellipse(Vector2(0, -109), Vector2(12, 8.5)), INK, 1.0)
	glint(c, on * Vector2(-4, -112), Vector2(3.4, 2))
	ink_line(c, on * PackedVector2Array([Vector2(0, -101), Vector2(0, -84)]), 2.4)
	for side: float in [-1.0, 1.0]:
		for i in range(3):
			c.draw_circle(on * Vector2(side * (13 + i * 5), -90 + (i % 2) * 5), 1.5, INK)


func _paint_front(c: Node2D) -> void:
	for limb: ToonHose in [_arm, _other_arm]:
		var side := -1.0 if limb == _arm else 1.0
		var size := smoothstep(0.15, 0.5, limb.reach)
		if size < 0.05:
			continue
		var cuff := PackedVector2Array() # what is left of the sleeve
		for i: int in [1, 6, 11]:
			cuff.append(limb.point(i) + limb.normal(i) * 12.5)
		cuff.append(limb.point(17) + limb.normal(17) * 8.0)
		cuff.append(limb.point(13))
		cuff.append(limb.point(18) - limb.normal(18) * 7.0)
		for i: int in [11, 6, 1]:
			cuff.append(limb.point(i) - limb.normal(i) * 12.5)
		inked(c, cuff, COAT if side < 0.0 else COAT_SHADE, 3.0)
		c.draw_line(limb.point(9) + limb.normal(9) * 11.0, limb.point(9) - limb.normal(9) * 11.0, GOLD, 2.6)
		_paint_shackle(c, limb)
		hand(c, limb.tip(), "open", _skin, size * 1.35, -side, CLAW)


## An iron ring around the wrist with a few links of the broken chain.
func _paint_shackle(c: Node2D, limb: ToonHose) -> void:
	var at := limb.point(35)
	var across := limb.normal(35)
	var along := across.orthogonal()
	inked(c, PackedVector2Array([at + across * 13.0 - along * 6.5, at + across * 13.0 + along * 6.5, at - across * 13.0 + along * 6.5, at - across * 13.0 - along * 6.5]), IRON, 3.2)
	c.draw_line(at - across * 9.0 - along * 5.0, at - across * 9.0 + along * 5.0, IRON_SHADE, 5.0)
	c.draw_circle(at, 2.4, INK)
	var hang := at + Vector2(0, 9)
	for i in range(3):
		var link := hang + Vector2(sin(time * 3.2 + i * 0.5) * (1.5 + i * 2.2), 3.0 + i * 9.5)
		var ring := ellipse(link, Vector2(3.0 if i % 2 == 1 else 4.8, 6.6), sin(time * 3.2 + i * 0.5) * 0.2)
		ring.append(ring[0])
		c.draw_polyline(ring, INK, 5.4)
		c.draw_polyline(ring, IRON.lightened(0.2), 2.2)
