extends ToonBoss
## A little devil in a waistcoat. He always has a contract ready.
## Signature move: the contract unrolls and his finger bursts into flame instead of a pen.

const SKIN := Color("#D2453F")
const SHADE := Color("#96283A")
const HORN := Color("#F0D8A2")
const HORN_SHADE := Color("#C29A5E")
const FIRE := Color("#F79A32")
const VEST := Color("#332838")
const VEST_SHADE := Color("#1F1826")
const PAPER := Color("#F4E6C4")

var _head := mirrored([Vector2(0, -152), Vector2(31, -151), Vector2(54, -130), Vector2(54, -102), Vector2(40, -78), Vector2(20, -62), Vector2(0, -51)], Vector2(-8, -5))
var _ear := shape([Vector2(42, -112), Vector2(68, -134), Vector2(100, -146), Vector2(86, -116), Vector2(62, -94), Vector2(44, -94)], Vector2(-4, -5))
var _horn := shape([Vector2(14, -142), Vector2(18, -166), Vector2(33, -186), Vector2(52, -194), Vector2(46, -176), Vector2(44, -158), Vector2(38, -140)], Vector2(-5, -3))
var _wing := shape([Vector2(30, -40), Vector2(58, -88), Vector2(92, -120), Vector2(122, -128), Vector2(116, -98), Vector2(122, -74), Vector2(100, -72), Vector2(98, -48), Vector2(78, -52), Vector2(66, -28)], Vector2.ZERO, false)
var _shoulders := mirrored([Vector2(0, -50), Vector2(30, -48), Vector2(52, -34), Vector2(60, 12), Vector2(60, HEM), Vector2(0, HEM)], Vector2(-7, -5))
var _arm: ToonHose
var _paper_arm: ToonHose
var _tail: ToonHose
var _skin := SKIN
var _shade := SHADE
var _deal := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/inferno_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -106)
	head_radius = 58.0
	gag_duration = 2.2
	add_layer(_paint_wings, true, true)
	_tail = add_hose([Vector2(-34, -8), Vector2(-88, 6), Vector2(-138, -4), Vector2(-160, -44), Vector2(-138, -76)], 9.0, 6.0, SKIN, SHADE, 1.0)
	add_layer(_paint_tail_tip)
	add_layer(_paint_body, true, true)
	_arm = add_hose([Vector2(-42, -32), Vector2(-74, -8), Vector2(-100, -26), Vector2(-100, -58)], 12.0, 10.0, SKIN, SHADE, 1.0)
	add_layer(_paint_face, true, true)
	_paper_arm = add_hose([Vector2(42, -32), Vector2(74, -10), Vector2(100, -40), Vector2(90, -78)], 12.0, 10.0, SKIN, SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#E8512A"), Color("#B0606A"))
	_shade = feel_color(SHADE, Color("#A5281F"), Color("#7A4154"))
	for limb: ToonHose in [_arm, _paper_arm, _tail]:
		limb.repaint(_skin, _shade)
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)
	_deal = gag_wave() * (1.0 - 0.8 * sorrow)
	_arm.sway = 0.05
	_paper_arm.sway = 0.05
	_tail.sway = feel(0.2, 0.32, 0.05, 0.3)
	_tail.speed = feel(3.0, 8.0, 1.0, 7.0)


func _paint_wings(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		var flap := sin(time * feel(5.0, 11.0, 2.0, 9.0)) * 0.10 + 0.4 * droop + 0.3 * sorrow
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(34, -40)) * Transform2D(flap, Vector2.ZERO) * Transform2D(0.0, Vector2(-34, 40)))
		paint(c, _wing, SHADE.darkened(0.2), SHADE, 3.8)
		for tip: Vector2 in [Vector2(116, -98), Vector2(100, -72), Vector2(78, -52)]:
			ink_line(c, PackedVector2Array([Vector2(60, -84), tip]), 2.2)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_tail_tip(c: Node2D) -> void:
	var size := smoothstep(0.2, 0.5, _tail.reach)
	if size < 0.05:
		return
	c.draw_set_transform_matrix(_tail.tip() * Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO))
	inked(c, PackedVector2Array([Vector2(-2, -4), Vector2(-7, -14), Vector2(22, 0), Vector2(-7, 14), Vector2(-2, 4)]), _skin, 3.4)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, _skin, _shade)
	inked(c, PackedVector2Array([Vector2(-14, -48), Vector2(14, -48), Vector2(9, 0), Vector2(0, 12), Vector2(-9, 0)]), CREAM, 2.8)
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(side * 14, -49), Vector2(side * 34, -46), Vector2(side * 47, 12), Vector2(side * 47, HEM), Vector2(side * 2, HEM), Vector2(side * 2, 4)]), VEST if side < 0.0 else VEST_SHADE, 3.0)
		inked(c, PackedVector2Array([Vector2(0, -41), Vector2(side * 16, -49), Vector2(side * 15, -32)]), FIRE, 2.6)
	inked(c, ellipse(Vector2(0, -41), Vector2(4.4, 4.4)), FIRE.darkened(0.2), 2.2)
	c.draw_arc(Vector2(22, -16), 14.0, 0.3, 2.6, 10, INK, 4.4) # watch chain
	c.draw_arc(Vector2(22, -16), 14.0, 0.3, 2.6, 10, GOLD, 2.0)
	for side: float in [-1.0, 1.0]:
		var twitch := sin(beat * PI + side) * 0.06 + 0.5 * droop + feel(0.0, -0.2, 0.55, 0.0) + 0.3 * pain
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * Transform2D(0.0, Vector2(46, -102)) * Transform2D(twitch, Vector2.ZERO) * Transform2D(0.0, Vector2(-46, 102)))
		paint(c, _ear, _skin, _shade, 3.8)
		ink_line(c, PackedVector2Array([Vector2(54, -108), Vector2(70, -121), Vector2(86, -131)]), 2.2, false, _shade.darkened(0.2))
		if side > 0.0:
			c.draw_arc(Vector2(76, -104), 6.0, 0.0, TAU, 16, INK, 5.4)
			c.draw_arc(Vector2(76, -104), 6.0, 0.0, TAU, 16, GOLD, 2.2)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	steam(c, Vector2(56, -128))


func _flame(c: Node2D, at: Vector2, size: float) -> void:
	for k in range(3):
		var s := size * (1.0 - 0.28 * k)
		var lean := sin(time * 9.0 + k + at.x) * s * 0.22
		var ring := shape([at + Vector2(0, s * 0.2), at + Vector2(-s * 0.5, -s * 0.25), at + Vector2(-s * 0.32 + lean * 0.4, -s * 0.95), at + Vector2(lean, -s * (1.65 + 0.2 * sin(time * 12.0 + k))), at + Vector2(s * 0.32 + lean * 0.4, -s * 0.9), at + Vector2(s * 0.5, -s * 0.25)], Vector2.ZERO).points
		c.draw_colored_polygon(ring, [Color("#E2562A"), FIRE, Color("#FFE58E")][k])
		if k == 0:
			ink_line(c, ring, 3.0, true)


func _paint_face(c: Node2D) -> void:
	_flame(c, Vector2(0, -148), feel(19.0, 30.0, 8.0, 22.0) * (1.0 - 0.7 * droop)) # his hair is a flame
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO))
		paint(c, _horn, HORN, HORN_SHADE, 3.6)
		for i in range(2):
			ink_line(c, PackedVector2Array([Vector2(18 + i * 5, -160 - i * 12), Vector2(30 + i * 5, -159 - i * 9), Vector2(43 + i * 1.5, -164 - i * 6)]), 1.8, false, HORN_SHADE.darkened(0.3))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint(c, _head, _skin, _shade, 4.2)
	c.draw_colored_polygon(ellipse(Vector2(-30, -136), Vector2(11, 5), -0.6), _skin.lightened(0.35))
	for side: float in [-1.0, 1.0]:
		eye(c, Vector2(side * 21, -109), Vector2(15, 18.5), side, _shade, 0.16, 0.24, Color("#FFF1B0"))
		var calm := [Vector2(5, -126 - 3.0 * _deal), Vector2(20, -137 - 5.0 * _deal), Vector2(42, -140 - 3.0 * _deal)]
		ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(calm, [Vector2(3, -119), Vector2(20, -132), Vector2(44, -144)], [Vector2(8, -141), Vector2(22, -136), Vector2(41, -124)], calm), 6.0)
		tear(c, Vector2(side * 24, -88), 0.25 + side * 0.25)
	inked(c, PackedVector2Array([Vector2(0, -100), Vector2(7, -88), Vector2(0, -85), Vector2(-7, -88)]), _shade, 2.4)
	var gape := maxf(0.0, feel(9.0, 13.0, 0.0, 14.0) + 5.0 * _deal + 10.0 * pain + 15.0 * ha())
	var y: float = feel(-79.0, -74.0, -68.0, -80.0)
	mouth(c, Vector2(0, y), feel(27.0, 25.0, 17.0, 28.0), feel(10.0, -5.0, -9.0, 10.0), gape, 14.5, 7)
	if not is_defeated and sorrow < 0.5:
		for side: float in [-1.0, 1.0]:
			inked(c, PackedVector2Array([Vector2(side * 13, y + 7), Vector2(side * 20, y + 5), Vector2(side * 17, y + 16)]), Color.WHITE, 2.0)
	inked(c, PackedVector2Array([Vector2(-7, -55), Vector2(7, -55), Vector2(2 + sin(time * 4.0) * 2.0, -33)]), VEST, 2.8) # goatee
	plaster(c, Vector2(30, -140), 0.3)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var fist := _arm.tip()
		c.draw_set_transform_matrix(Transform2D(-0.16 + 0.10 * sin(beat * PI) + _deal * -0.15 - 0.6 * sorrow - 0.4 * pain, Vector2.ONE * size, 0.0, fist * Vector2(18, 0)))
		inked(c, PackedVector2Array([Vector2(-3, 46), Vector2(-3, -58), Vector2(3, -58), Vector2(3, 46)]), GOLD.darkened(0.1), 2.8)
		var fork := PackedVector2Array([Vector2(-22, -88), Vector2(-15, -80), Vector2(-15, -68), Vector2(-4, -64), Vector2(-4, -86), Vector2(0, -98), Vector2(4, -86), Vector2(4, -64), Vector2(15, -68), Vector2(15, -80), Vector2(22, -88), Vector2(22, -60), Vector2(6, -52), Vector2(-6, -52), Vector2(-22, -60)])
		inked(c, fork, GOLD, 3.2)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", _skin, size, 1.0, HORN)
	size = smoothstep(0.15, 0.6, _paper_arm.reach)
	if size < 0.05:
		return
	var palm := _paper_arm.tip()
	var top := palm * Vector2(19, 0) + Vector2(3, 4)
	var long := (50.0 + 52.0 * _deal) * size
	var wave := sin(time * 3.0) * 2.0
	var sheet := PackedVector2Array([top + Vector2(-19, 0), top + Vector2(19, 0), top + Vector2(19 + wave, long), top + Vector2(-19 + wave, long)])
	inked(c, sheet, PAPER, 3.0)
	for i in range(int(long / 9.0) - 2):
		c.draw_line(top + Vector2(-13 + wave * i * 0.1, 12 + i * 9), top + Vector2((13 if i % 3 != 2 else 4) + wave * i * 0.1, 12 + i * 9), Color("#8A6B4A"), 2.0)
	inked(c, ellipse(top + Vector2(10 + wave, long - 10), Vector2(6.5, 6.5)), Color("#B3261A"), 2.2) # the seal
	for y: float in [0.0, long]:
		inked(c, PackedVector2Array([top + Vector2(-24 + wave * signf(y), y - 4.5), top + Vector2(24 + wave * signf(y), y - 4.5), top + Vector2(24 + wave * signf(y), y + 4.5), top + Vector2(-24 + wave * signf(y), y + 4.5)]), PAPER.darkened(0.12), 2.8)
	hand(c, palm, "grip", _skin, size, -1.0, HORN)
	if _deal > 0.1: # the burning finger
		_flame(c, palm * Vector2(26, 0) + Vector2(20, -14), 15.0 * _deal)
