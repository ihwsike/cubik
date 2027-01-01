extends ToonBoss
## The black knight: nobody knows what is inside the armour, only two lights burn behind the visor.
## Signature move: he brings his axe down and sparks fly from the steel.

const STEEL := Color("#454C5E")
const STEEL_SHADE := Color("#262B38")
const EDGE := Color("#8C97AC")
const DARK := Color("#14131C")
const CLOAK := Color("#47275E")
const CLOAK_SHADE := Color("#2A1540")
const TRIM := Color("#A5803C")
const FLAME := Color("#A463F2")
const FIRE := Color("#FF5A36")
const SORROW := Color("#6CA8E8")

var _helm := mirrored([Vector2(0, -166), Vector2(28, -163), Vector2(46, -146), Vector2(51, -116), Vector2(48, -86), Vector2(32, -62), Vector2(12, -48), Vector2(0, -42)], Vector2(-9, -5))
var _cloak := mirrored([Vector2(0, -60), Vector2(44, -64), Vector2(82, -46), Vector2(94, 0), Vector2(100, HEM), Vector2(0, HEM)], Vector2(-8, -4))
var _chest := mirrored([Vector2(0, -50), Vector2(34, -50), Vector2(58, -36), Vector2(62, 12), Vector2(56, HEM), Vector2(0, HEM)], Vector2(-10, -5))
var _pauldron := shape([Vector2(34, -42), Vector2(46, -62), Vector2(70, -64), Vector2(90, -46), Vector2(94, -22), Vector2(76, -14), Vector2(54, -22)], Vector2(-7, -6))
var _axe := shape([Vector2(4, -98), Vector2(18, -104), Vector2(38, -116), Vector2(46, -88), Vector2(44, -62), Vector2(34, -44), Vector2(18, -60), Vector2(4, -66)], Vector2(-6, -4), false)
var _shield := mirrored([Vector2(0, -40), Vector2(14, -37), Vector2(31, -40), Vector2(33, -12), Vector2(24, 18), Vector2(0, 40)], Vector2(-7, -5))
var _arm: ToonHose
var _shield_arm: ToonHose
var _glow := FLAME
var _blow := 0.0
var _swing := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/siege_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -108)
	head_radius = 60.0
	gag_duration = 1.9
	gag_pause = Vector2(1.8, 3.6)
	add_layer(_paint_cloak, true, true)
	_arm = add_hose([Vector2(-62, -34), Vector2(-92, -8), Vector2(-114, -28), Vector2(-110, -62)], 18.0, 15.0, STEEL, STEEL_SHADE, 1.0)
	_arm.add_pose([Vector2(-62, -34), Vector2(-98, -24), Vector2(-124, -60), Vector2(-114, -104)])
	add_layer(_paint_body, true, true)
	add_layer(_paint_head, true, true)
	_shield_arm = add_hose([Vector2(62, -34), Vector2(88, -8), Vector2(104, -18), Vector2(102, -40)], 18.0, 15.0, STEEL, STEEL_SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_glow = feel_color(FLAME, FIRE, SORROW)
	var strength := 1.0 - 0.8 * sorrow
	var strike := smoothstep(0.42, 0.50, gag)
	_swing = (smoothstep(0.0, 0.34, gag) * (1.0 - strike) * 0.5 - strike * (1.0 - smoothstep(0.72, 1.0, gag)) * 1.25) * strength
	_blow = strike * (1.0 - smoothstep(0.52, 0.80, gag)) * strength
	_arm.sway = 0.03
	_arm.bend = clampf(feel(0.0, 0.8, -0.3, 0.4) + gag_wave(0.0, 0.6) * strength, -0.3, 1.0)
	_shield_arm.sway = 0.03
	for limb: ToonHose in [_arm, _shield_arm]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_cloak(c: Node2D) -> void:
	paint(c, _cloak, CLOAK, CLOAK_SHADE, 4.2)
	for x: float in [-78.0, -66.0, 68.0, 80.0]:
		ink_line(c, PackedVector2Array([Vector2(x * 0.8, -40), Vector2(x, 4)]), 2.2, false, CLOAK_SHADE.darkened(0.4))


func _paint_body(c: Node2D) -> void:
	paint(c, _chest, STEEL, STEEL_SHADE, 4.0)
	ink_line(c, PackedVector2Array([Vector2(0, -44), Vector2(0, 14)]), 3.0)
	ink_line(c, PackedVector2Array([Vector2(-3, -40), Vector2(-3, 12)]), 1.8, false, EDGE)
	for side: float in [-1.0, 1.0]:
		ink_line(c, PackedVector2Array([Vector2(side * 4, 2), Vector2(side * 28, -4), Vector2(side * 56, -14)]), 2.6)
		c.draw_polyline(PackedVector2Array([Vector2(side * 6, -44), Vector2(side * 30, -44), Vector2(side * 48, -32)]), TRIM, 2.6)
	# A broken crown on the breastplate
	inked(c, PackedVector2Array([Vector2(-15, -12), Vector2(-18, -28), Vector2(-9, -20), Vector2(0, -32), Vector2(9, -20), Vector2(18, -28), Vector2(15, -12)]), TRIM, 2.4)
	ink_line(c, PackedVector2Array([Vector2(3, -30), Vector2(-2, -22), Vector2(4, -17), Vector2(0, -11)]), 2.4)
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, -2.0 * sin(beat * PI + side))))
		for spike: Array in [[Vector2(48, -58), Vector2(46, -84), 6.0], [Vector2(66, -62), Vector2(74, -92), 7.0], [Vector2(84, -50), Vector2(104, -70), 6.0]]:
			var along := ((spike[1] as Vector2) - (spike[0] as Vector2)).normalized().orthogonal() * float(spike[2])
			inked(c, PackedVector2Array([(spike[0] as Vector2) - along, spike[1], (spike[0] as Vector2) + along]), EDGE, 2.8)
		paint(c, _pauldron, STEEL, STEEL_SHADE, 3.8)
		c.draw_polyline(PackedVector2Array([Vector2(56, -25), Vector2(75, -18), Vector2(91, -26)]), TRIM, 2.8)
		for rivet: Vector2 in [Vector2(52, -40), Vector2(68, -46), Vector2(83, -38)]:
			c.draw_circle(rivet, 2.2, EDGE)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _flame(c: Node2D, at: Vector2, size: float, lean: float) -> void:
	for k in range(3):
		var s := size * (1.0 - 0.27 * k)
		var tip := lean + sin(time * 8.0 + k) * s * 0.18
		var ring := shape([at + Vector2(-s * 0.36, 0), at + Vector2(-s * 0.46, -s * 0.5), at + Vector2(-s * 0.10 + tip * 0.4, -s * 0.95), at + Vector2(tip, -s * (1.65 + 0.18 * sin(time * 11.0 + k))), at + Vector2(s * 0.34 + tip * 0.4, -s * 0.8), at + Vector2(s * 0.44, -s * 0.4), at + Vector2(s * 0.34, 0)], Vector2.ZERO).points
		c.draw_colored_polygon(ring, [_glow.darkened(0.35), _glow, _glow.lerp(Color.WHITE, 0.6)][k])
		if k == 0:
			ink_line(c, ring, 3.2, true)


func _paint_head(c: Node2D) -> void:
	var nod := 0.05 * sin(beat * PI * 0.5) + 0.10 * sorrow + 0.05 * mirth * sin(time * LAUGH) + 0.14 * droop
	c.draw_set_transform_matrix(Transform2D(nod, Vector2(0, -60)) * Transform2D(0.0, Vector2(0, 60)))
	# A ghostly flame instead of a plume
	_flame(c, Vector2(0, -160), feel(24.0, 34.0, 11.0, 28.0) * (1.0 - 0.85 * droop) * (1.0 + 0.3 * _blow), 10.0)
	for side: float in [-1.0, 1.0]: # steel wings of the helmet
		var wing := PackedVector2Array()
		for p: Vector2 in [Vector2(40, -140), Vector2(60, -166), Vector2(82, -182), Vector2(76, -160), Vector2(80, -148), Vector2(68, -142), Vector2(68, -128), Vector2(50, -120)]:
			wing.append(p * Vector2(side, 1))
		inked(c, wing, STEEL if side < 0.0 else STEEL_SHADE, 3.6)
		ink_line(c, PackedVector2Array([Vector2(side * 50, -134), Vector2(side * 74, -166)]), 2.0, false, EDGE)
	paint(c, _helm, STEEL, STEEL_SHADE, 4.4)
	inked(c, PackedVector2Array([Vector2(-5, -168), Vector2(5, -168), Vector2(6, -124), Vector2(0, -116), Vector2(-6, -124)]), EDGE, 2.8)
	c.draw_colored_polygon(ellipse(Vector2(-27, -147), Vector2(12, 5), -0.75), Color(1, 1, 1, 0.28))
	_paint_visor(c)
	c.draw_polyline(PackedVector2Array([Vector2(-49, -96), Vector2(-20, -84), Vector2(0, -80), Vector2(20, -84), Vector2(49, -96)]), INK, 6.2)
	c.draw_polyline(PackedVector2Array([Vector2(-48, -96), Vector2(-20, -84), Vector2(0, -80), Vector2(20, -84), Vector2(48, -96)]), TRIM, 2.8)
	# Breathing slits: they part when he roars or laughs
	var gape := feel(0.0, 2.5, 0.0, 2.0) + 5.0 * _blow + 4.0 * ha() + 4.0 * pain
	for i in range(3):
		for side: float in [-1.0, 1.0]:
			var x := side * (7.0 + i * 9.0)
			var slit := PackedVector2Array([Vector2(x - 2.4, -74 + i * 2.6), Vector2(x + 2.4, -74 + i * 2.6), Vector2(x * 0.86 + 2.0, -59 - i * 2.0 + gape), Vector2(x * 0.86 - 2.0, -59 - i * 2.0 + gape)])
			c.draw_colored_polygon(slit, DARK)
			if gape > 1.5:
				c.draw_colored_polygon(Transform2D(0.0, Vector2(0.6, 0.8), 0.0, Vector2(x * 0.38, -13.0)) * slit, Color(_glow, 0.8))
	if bruises > 0.05: # dents and a crack in the steel
		ink_line(c, PackedVector2Array([Vector2(38, -152), Vector2(28, -140), Vector2(36, -132), Vector2(27, -122)]), 3.0, false, Color(INK, bruises))
		ink_line(c, PackedVector2Array([Vector2(28, -140), Vector2(19, -143)]), 2.4, false, Color(INK, bruises))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Darkness behind the visor and two lights in it: their shape is his whole face.
func _paint_visor(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		var hole := PackedVector2Array()
		for p: Vector2 in [Vector2(6, -110), Vector2(22, -120), Vector2(45, -128), Vector2(47, -112), Vector2(38, -99), Vector2(18, -94), Vector2(7, -99)]:
			hole.append(p * Vector2(side, 1))
		inked(c, hole, DARK, 3.6)
		if is_defeated:
			continue
		var narrow := 1.0 - 0.7 * clampf(pain * 1.6, 0.0, 1.0) - 0.5 * _blink
		var light := feel_line(
			[Vector2(-12, 2), Vector2(-2, -4), Vector2(12, -8), Vector2(11, 1), Vector2(2, 6), Vector2(-8, 6)],
			[Vector2(-13, 5), Vector2(-3, -5), Vector2(15, -13), Vector2(13, 0), Vector2(3, 7), Vector2(-8, 8)],
			[Vector2(-11, -5), Vector2(0, -4), Vector2(11, 1), Vector2(9, 7), Vector2(0, 7), Vector2(-9, 3)],
			[Vector2(-12, 5), Vector2(-5, -5), Vector2(5, -8), Vector2(13, 1), Vector2(5, -1), Vector2(-5, 1)]
		)
		var at := Vector2(side * 27, -109) + look * Vector2(5, 2.5)
		var on := Transform2D(0.0, Vector2(side, maxf(0.1, narrow)), 0.0, at)
		var ring := shape(Array(on * light), Vector2.ZERO).points
		for halo: Array in [[2.1, 0.16], [1.55, 0.26]]:
			c.draw_colored_polygon(Transform2D(0.0, Vector2.ONE * float(halo[0]), 0.0, at - at * float(halo[0])) * ring, Color(_glow, float(halo[1]) + 0.10 * sin(time * 9.0 + side)))
		c.draw_colored_polygon(ring, _glow.lerp(Color.WHITE, 0.25))
		c.draw_colored_polygon(Transform2D(0.0, Vector2.ONE * 0.5, 0.0, at * 0.5) * ring, Color(1, 1, 1, 0.92))
		if sorrow > 0.2: # sparks drip instead of tears
			var age := fmod(time * 0.6 + side * 0.25 + 0.25, 1.0)
			c.draw_circle(at + Vector2(side * 4, 10 + 48.0 * age * age), 3.6 * sin(PI * age) * sorrow, _glow.lerp(Color.WHITE, 0.4))


func _paint_front(c: Node2D) -> void:
	for limb: ToonHose in [_arm, _shield_arm]: # plates of the sleeves
		if limb.reach > 0.5:
			for i: int in [14, 21, 28]:
				var half := limb.normal(i) * limb.width_at(i) * 0.62
				c.draw_line(limb.point(i) + half, limb.point(i) - half, INK, 6.4)
				c.draw_line(limb.point(i) + half * 0.88, limb.point(i) - half * 0.88, EDGE, 2.8)
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var fist := _arm.tip()
		var angle := feel(-0.10, 0.02, -1.5, -0.05) + feel(0.04, 0.12, 0.02, 0.10) * sin(beat * PI) + _swing - 0.4 * pain
		var hold := Transform2D(angle, Vector2.ONE * size, 0.0, fist * Vector2(18, 0))
		if gag > 0.42 and gag < 0.62 and sorrow < 0.5: # the trace of the blow
			var trace := PackedVector2Array()
			for i in range(13):
				trace.append(hold.origin + Vector2.UP.rotated(lerpf(angle + 1.5, angle, i / 12.0)) * 118.0)
			for i in range(12, -1, -1):
				trace.append(hold.origin + Vector2.UP.rotated(lerpf(angle + 1.5, angle, i / 12.0)) * lerpf(116.0, 60.0, i / 12.0))
			c.draw_colored_polygon(trace, Color(_glow.lerp(Color.WHITE, 0.5), 0.55 * (1.0 - smoothstep(0.50, 0.62, gag))))
		c.draw_set_transform_matrix(hold)
		inked(c, PackedVector2Array([Vector2(-4, 48), Vector2(-4, -112), Vector2(4, -112), Vector2(4, 48)]), Color("#4A3226"), 3.2)
		for side: float in [-1.0, 1.0]:
			c.draw_set_transform_matrix(hold * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO))
			paint(c, _axe, EDGE, STEEL, 3.6)
			c.draw_line(Vector2(41, -106), Vector2(45, -78), Color(1, 1, 1, 0.75), 2.6, true)
		c.draw_set_transform_matrix(hold)
		inked(c, PackedVector2Array([Vector2(-7, -122), Vector2(0, -136), Vector2(7, -122), Vector2(6, -110), Vector2(-6, -110)]), EDGE, 3.0)
		inked(c, ellipse(Vector2(0, -82), Vector2(6.5, 6.5)), _glow, 2.6)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", STEEL, size * 1.12, 1.0)
		if _blow > 0.05: # sparks
			var tip := hold * Vector2(0, -100)
			for i in range(9):
				var age := clampf((gag - 0.48) * 3.6 - i * 0.03, 0.0, 1.0)
				var fly := Vector2.from_angle(PI * 0.62 + i * 0.36) * (18.0 + 62.0 * age)
				inked(c, star(tip + fly + Vector2(0, 40.0 * age * age), 8.0 * sin(PI * age) + 0.4, i + time * 5.0, 4, 0.35), Color("#FFD97A") if i % 2 == 0 else _glow, 1.6)
	size = smoothstep(0.15, 0.6, _shield_arm.reach)
	if size < 0.05:
		return
	c.draw_set_transform(_shield_arm.tip() * Vector2(8, 0) + Vector2(2, 2), 0.10 + 0.04 * sin(beat * PI) + 0.3 * sorrow, Vector2(0.95, 1.0) * size)
	paint(c, _shield, STEEL, STEEL_SHADE, 4.0)
	c.draw_polyline(Transform2D(0.0, Vector2(0.80, 0.82), 0.0, Vector2.ZERO) * _shield.points, TRIM, 2.6)
	inked(c, star(Vector2(0, -8), 15.0, PI * 0.25, 4, 0.34), _glow, 2.4)
	ink_line(c, PackedVector2Array([Vector2(30, -26), Vector2(18, -18), Vector2(22, -10), Vector2(13, -4)]), 2.8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
