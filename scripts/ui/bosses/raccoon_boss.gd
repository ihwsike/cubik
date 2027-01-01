extends ToonBoss
## A raccoon burglar in a knitted cap and a striped jersey, with a sack of loot over his shoulder.
## Signature move: his arm shoots over the table to the cube and comes back with something shiny.

const SKIN := Color("#918C93")
const SHADE := Color("#625D69")
const LIGHT := Color("#EDE4D6")
const MASK := Color("#2F2A35")
const CAP := Color("#34505E")
const CAP_SHADE := Color("#213641")
const SACK := Color("#B98C57")
const SACK_SHADE := Color("#8A6239")

var _head := mirrored([Vector2(0, -152), Vector2(30, -149), Vector2(52, -132), Vector2(60, -112), Vector2(72, -94), Vector2(56, -88), Vector2(46, -73), Vector2(24, -61), Vector2(0, -57)], Vector2(-8, -5))
var _ear := shape([Vector2(32, -136), Vector2(41, -164), Vector2(56, -173), Vector2(69, -161), Vector2(66, -134), Vector2(52, -124)], Vector2(-5, -4))
var _ear_inside := shape([Vector2(43, -138), Vector2(48, -157), Vector2(57, -163), Vector2(62, -154), Vector2(59, -137)], Vector2.ZERO)
var _mask := mirrored([Vector2(0, -110), Vector2(8, -124), Vector2(26, -131), Vector2(46, -125), Vector2(57, -107), Vector2(50, -93), Vector2(32, -89), Vector2(14, -93), Vector2(0, -101)], Vector2.ZERO)
var _muzzle := mirrored([Vector2(0, -106), Vector2(13, -99), Vector2(25, -86), Vector2(21, -70), Vector2(8, -62), Vector2(0, -61)], Vector2(-3, -3))
var _cap := shape([Vector2(-41, -140), Vector2(-39, -163), Vector2(-23, -182), Vector2(2, -187), Vector2(25, -181), Vector2(39, -163), Vector2(41, -140), Vector2(0, -149)], Vector2(-7, -5))
var _shoulders := mirrored([Vector2(0, -52), Vector2(38, -49), Vector2(62, -32), Vector2(70, 12), Vector2(72, HEM), Vector2(0, HEM)], Vector2(-8, -5))
var _sack := shape([Vector2(58, -100), Vector2(70, -92), Vector2(84, -101), Vector2(80, -84), Vector2(112, -72), Vector2(128, -42), Vector2(118, -12), Vector2(84, -3), Vector2(52, -12), Vector2(48, -44), Vector2(64, -82)], Vector2(-9, -6))
var _arm: ToonHose
var _sack_arm: ToonHose
var _tail: ToonHose
var _skin := SKIN
var _shade := SHADE
var _grab := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/rooftops_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -108)
	head_radius = 62.0
	gag_duration = 1.9
	gag_pause = Vector2(1.6, 3.4)
	_tail = add_hose([Vector2(-40, -8), Vector2(-92, 0), Vector2(-134, -14), Vector2(-146, -54), Vector2(-124, -84)], 25.0, 14.0, SKIN, SHADE, 1.0)
	add_layer(_paint_tail)
	add_layer(_paint_sack)
	add_layer(_paint_body, true, true)
	_sack_arm = add_hose([Vector2(46, -34), Vector2(84, -18), Vector2(98, -56), Vector2(74, -86)], 14.0, 12.0, MASK, MASK.darkened(0.3), 1.0)
	add_layer(_paint_face, true, true)
	_arm = add_hose([Vector2(-46, -34), Vector2(-80, -10), Vector2(-104, -34), Vector2(-100, -72)], 14.0, 12.0, MASK, MASK.darkened(0.3), 1.0)
	_arm.add_pose([Vector2(-46, -34), Vector2(-118, -58), Vector2(-196, -66), Vector2(-268, -52)])
	add_layer(_paint_front)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#A58784"), Color("#8E99A6"))
	_shade = feel_color(SHADE, Color("#74524F"), Color("#606D7B"))
	_tail.repaint(_skin, _shade)
	_grab = gag_wave(0.30, 0.80) if not mat_needed else 0.0
	_arm.sway = 0.05
	_arm.bend = _grab * (1.0 - 0.6 * sorrow)
	_tail.sway = feel(0.12, 0.2, 0.04, 0.2)
	_tail.speed = feel(2.0, 6.0, 1.0, 5.0)
	for limb: ToonHose in [_arm, _sack_arm, _tail]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_tail(c: Node2D) -> void:
	if _tail.reach < 0.25:
		return
	for i in range(8, ToonHose.SEGMENTS - 3, 8): # dark rings
		for k in range(i, i + 4):
			var half := _tail.normal(k) * _tail.width_at(k) * 0.5
			c.draw_line(_tail.point(k) + half, _tail.point(k) - half, MASK, _tail.point(k).distance_to(_tail.point(k + 1)) + 1.6)


func _paint_sack(c: Node2D) -> void:
	var size := smoothstep(0.3, 0.8, _sack_arm.reach)
	if size < 0.05:
		return
	c.draw_set_transform(body_pose().origin * Vector2(1, 0.8) + Vector2(74, -86) * (1.0 - size), 0.03 * sin(beat * PI - 0.6), Vector2.ONE * size)
	paint(c, _sack, SACK, SACK_SHADE, 3.8)
	ink_line(c, PackedVector2Array([Vector2(62, -83), Vector2(72, -80), Vector2(83, -84)]), 5.0)
	ink_line(c, PackedVector2Array([Vector2(62, -83), Vector2(72, -80), Vector2(83, -84)]), 2.0, false, CAP)
	inked(c, PackedVector2Array([Vector2(84, -56), Vector2(108, -52), Vector2(106, -30), Vector2(82, -33)]), Color("#C7564A"), 2.4)
	for k in range(4):
		ink_line(c, PackedVector2Array([Vector2(86 + k * 6, -59 + k), Vector2(85.5 + k * 6, -52 + k)]), 1.6)
	inked(c, star(Vector2(64, -103), 7.0, time, 4, 0.4), GOLD, 2.0) # something glitters inside
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, LIGHT, LIGHT.darkened(0.18))
	for i in range(6): # stripes
		var y := -40.0 + i * 15.0
		var band := PackedVector2Array([Vector2(-90, y + 4), Vector2(0, y + 9), Vector2(90, y + 4), Vector2(90, y + 11.5), Vector2(0, y + 16.5), Vector2(-90, y + 11.5)])
		for part in Geometry2D.intersect_polygons(_shoulders.points, band):
			c.draw_colored_polygon(part, MASK)
	ink_line(c, _shoulders.points, 3.0, true)
	for side: float in [-1.0, 1.0]:
		var twitch := side * (sin(beat * PI + side) * 0.06 + 0.35 * droop + feel(0.0, -0.18, 0.45, 0.0) - 0.4 * pain)
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(48, -132)) * Transform2D(twitch * side, Vector2.ZERO) * Transform2D(0.0, Vector2(-48, 132)))
		paint(c, _ear, _skin, _shade, 3.8)
		c.draw_colored_polygon(_ear_inside.points, LIGHT)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_face(c: Node2D) -> void:
	var sly := gag_wave(0.0, 0.34)
	if sly > 0.05:
		look = look.lerp(Vector2(sin(gag * 34.0), 0.0), 0.6) # looks around before he steals
	paint(c, _head, _skin, _shade, 4.2)
	for side: float in [-1.0, 1.0]: # white cheeks
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 57, -100), Vector2(side * 68, -94), Vector2(side * 55, -90), Vector2(side * 45, -76), Vector2(side * 30, -72), Vector2(side * 34, -88)]), LIGHT)
	c.draw_colored_polygon(_mask.points, MASK)
	for side: float in [-1.0, 1.0]: # white fur stands for the brows
		var calm := [Vector2(5, -130), Vector2(22, -139), Vector2(44, -134)]
		var brow := Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, 4.0 * pain)) * feel_line(calm, [Vector2(5, -121), Vector2(23, -135), Vector2(47, -139)], [Vector2(8, -138), Vector2(24, -135), Vector2(46, -124)], calm)
		c.draw_polyline(brow, LIGHT, 7.0)
		for end in [brow[0], brow[2]]:
			c.draw_circle(end, 3.5, LIGHT)
		eye(c, Vector2(side * 24, -111), Vector2(12.5, 14.5), side, _shade, 0.24 - 0.2 * sly, 0.16)
		tear(c, Vector2(side * 27, -95), 0.25 + side * 0.25)
	paint(c, _muzzle, LIGHT, LIGHT.darkened(0.16), 2.8)
	inked(c, ellipse(Vector2(0, -98), Vector2(9.5, 7)), INK, 1.0)
	glint(c, Vector2(-3, -100.5), Vector2(2.8, 1.6))
	var gape := maxf(0.0, feel(2.0, 9.0, 0.0, 8.0) + 7.0 * _grab + 10.0 * pain + 12.0 * ha())
	mouth(c, Vector2(0, feel(-81.0, -80.0, -74.0, -82.0)), feel(15.0, 16.0, 12.0, 17.0), feel(7.0, -3.0, -6.0, 7.0), gape, 11.0, 5)
	if not is_defeated and sorrow < 0.5: # one tooth sticks out
		inked(c, PackedVector2Array([Vector2(5, -76), Vector2(10.5, -77.5), Vector2(8.5, -69)]), Color.WHITE, 1.8)
	for side: float in [-1.0, 1.0]:
		for i in range(2):
			ink_line(c, PackedVector2Array([Vector2(side * 22, -82 + i * 5), Vector2(side * 44, -84 + i * 9 + sin(time * 8.0 + i) * 1.2)]), 1.6)
	var hop := -3.0 * absf(sin((beat - 0.2) * PI)) - 14.0 * pain
	c.draw_set_transform(Vector2(0, hop), 0.05 * sin(time * 2.0) * 0.4 + 0.10 * bruises, Vector2.ONE)
	paint(c, _cap, CAP, CAP_SHADE, 3.8)
	for x: float in [-22.0, -7.0, 8.0, 23.0]:
		ink_line(c, PackedVector2Array([Vector2(x, -152), Vector2(x * 0.72, -178)]), 1.8, false, CAP_SHADE.darkened(0.2))
	inked(c, PackedVector2Array([Vector2(-45, -152), Vector2(-22, -158), Vector2(0, -160), Vector2(22, -158), Vector2(45, -152), Vector2(44, -137), Vector2(22, -143), Vector2(0, -145), Vector2(-22, -143), Vector2(-44, -137)]), CAP.lightened(0.14), 3.2)
	plaster(c, Vector2(17, -168), 0.3)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _sack_arm.reach)
	if size > 0.05:
		hand(c, _sack_arm.tip(), "grip", GLOVE, size, -1.0)
	size = smoothstep(0.15, 0.6, _arm.reach)
	if size < 0.05:
		return
	var tip := _arm.tip()
	var has_loot := gag > 0.56 or gag == 0.0
	if has_loot: # a stolen tile with a star
		var at := tip * Vector2(32, 0) + Vector2(0, -10)
		c.draw_set_transform(at, 0.2 + 0.25 * sin(time * 3.0), Vector2.ONE * size)
		inked(c, PackedVector2Array([Vector2(-13, -13), Vector2(13, -13), Vector2(13, 13), Vector2(-13, 13)]), Color("#2E9E68"), 3.2)
		inked(c, star(Vector2.ZERO, 8.5, -PI * 0.5), GOLD, 2.0)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	hand(c, tip, "grip" if has_loot else "open", GLOVE, size, 1.0)
