extends ToonBoss
## "Оранжевая грань": a beautiful and haughty witch in purple with long orange hair, a wand and a potion.
## Anger turns her into an old hag behind a puff of smoke. A beaten hag has no strength to change back.
## Signature move: she waves the wand, stars fly over her hat into the flask and the potion changes colour.

const SKIN := Color("#F3D3BC")
const SHADE := Color("#D2A08F")
const LIPS := Color("#8E1F3C")
const EYESHADOW := Color("#7B52A6")
const DRESS := Color("#7446A6")
const DRESS_SHADE := Color("#4D2C75")
const HAIR := Color("#EE8F35")
const HAIR_SHADE := Color("#BF621F")
const WOOD := Color("#8A5A34")
const POTION := Color("#F2923A")
const POTION_MAGIC := Color("#A86BE0")
const HAG_SKIN := Color("#B7A0CC")
const HAG_SHADE := Color("#80659F")
const HAG_HAIR := Color("#B4652A")
const HAG_HAIR_SHADE := Color("#7A3D1C")
const HAG_POTION := Color("#86D64A")
const SMOKE := Color("#8E68B4")
const MORPH_TIME := 0.62

var _hat := shape([Vector2(-46, -4), Vector2(-34, -32), Vector2(-20, -58), Vector2(4, -74), Vector2(36, -72), Vector2(62, -54), Vector2(66, -40), Vector2(48, -46), Vector2(28, -44), Vector2(36, -24), Vector2(46, -4), Vector2(0, 6)], Vector2(-7, -5))
var _brim := shape([Vector2(-82, -4), Vector2(-50, -9), Vector2(0, -2), Vector2(50, -9), Vector2(82, -4), Vector2(58, 9), Vector2(0, 15), Vector2(-58, 9)], Vector2(-2, -6))
var _face := mirrored([Vector2(0, -154), Vector2(34, -149), Vector2(47, -124), Vector2(48, -101), Vector2(39, -79), Vector2(20, -62), Vector2(0, -56)], Vector2(-6, -4))
var _hag_face := mirrored([Vector2(0, -150), Vector2(34, -146), Vector2(45, -122), Vector2(40, -98), Vector2(32, -76), Vector2(17, -50), Vector2(0, -36)], Vector2(-7, -5))
var _hag_nose := shape([Vector2(-5, -114), Vector2(8, -112), Vector2(13, -96), Vector2(5, -85), Vector2(-14, -80), Vector2(-33, -66), Vector2(-46, -58), Vector2(-41, -76), Vector2(-24, -94), Vector2(-11, -101)], Vector2(-3, -5))
var _neck := shape([Vector2(-10, -66), Vector2(10, -66), Vector2(11, -46), Vector2(20, -38), Vector2(0, -26), Vector2(-20, -38), Vector2(-11, -46)], Vector2.ZERO)
var _shoulders := mirrored([Vector2(0, -44), Vector2(20, -46), Vector2(48, -40), Vector2(60, -22), Vector2(56, 12), Vector2(58, HEM), Vector2(0, HEM)], Vector2(-7, -4))
var _back_hair := mirrored([Vector2(0, -160), Vector2(42, -152), Vector2(62, -120), Vector2(60, -90), Vector2(74, -66), Vector2(66, -40), Vector2(78, -14), Vector2(58, 8), Vector2(0, 14)], Vector2(-8, -4))
var _hag_hair := mirrored([Vector2(0, -156), Vector2(40, -150), Vector2(66, -132), Vector2(56, -114), Vector2(84, -98), Vector2(64, -88), Vector2(92, -62), Vector2(66, -62), Vector2(90, -30), Vector2(62, -38), Vector2(76, 2), Vector2(50, -8), Vector2(0, 10)], Vector2(-7, -4))
# Long curls in front of the shoulders.
var _curl_right := shape([Vector2(45, -114), Vector2(56, -104), Vector2(58, -80), Vector2(50, -60), Vector2(58, -40), Vector2(55, -18), Vector2(42, -6), Vector2(33, -14), Vector2(43, -24), Vector2(44, -38), Vector2(37, -58), Vector2(46, -82)], Vector2(-4, -3))
var _curl_left := shape([Vector2(-45, -114), Vector2(-46, -82), Vector2(-37, -58), Vector2(-44, -38), Vector2(-43, -24), Vector2(-33, -14), Vector2(-42, -6), Vector2(-55, -18), Vector2(-58, -40), Vector2(-50, -60), Vector2(-58, -80), Vector2(-56, -104)], Vector2(-4, -3))
var _fringe := shape([Vector2(16, -156), Vector2(-28, -157), Vector2(-54, -132), Vector2(-55, -104), Vector2(-47, -92), Vector2(-42, -110), Vector2(-24, -121), Vector2(0, -129), Vector2(17, -145), Vector2(29, -129), Vector2(42, -112), Vector2(47, -93), Vector2(55, -104), Vector2(54, -132), Vector2(36, -155)], Vector2(-4, -6))
var _flask := shape([Vector2(-5, -30), Vector2(5, -30), Vector2(6, -14), Vector2(18, 0), Vector2(17, 16), Vector2(0, 24), Vector2(-17, 16), Vector2(-18, 0), Vector2(-6, -14)], Vector2.ZERO)
var _arm: ToonHose
var _flask_arm: ToonHose
var _magic := 0.0
var _is_hag := false
var _morph := 1.0 # 0 -> 1 while the smoke covers the change
var _skin := SKIN
var _shade := SHADE
var _hair := HAIR
var _hair_shade := HAIR_SHADE
var _dress := DRESS
var _dress_shade := DRESS_SHADE


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/hut_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -112)
	head_radius = 60.0
	gag_duration = 2.4
	gag_pause = Vector2(1.8, 3.6)
	add_layer(_paint_back, true, true)
	add_layer(_paint_body, true, true)
	_arm = add_hose([Vector2(-44, -30), Vector2(-78, -6), Vector2(-104, -26), Vector2(-102, -58)], 15.0, 13.0, DRESS, DRESS_SHADE, 1.0)
	_arm.add_pose([Vector2(-44, -30), Vector2(-84, -8), Vector2(-116, -40), Vector2(-112, -86)])
	_flask_arm = add_hose([Vector2(44, -30), Vector2(78, -6), Vector2(104, -28), Vector2(100, -58)], 15.0, 13.0, DRESS, DRESS_SHADE, 1.0)
	add_layer(_paint_face, true, true)
	add_layer(_paint_front)
	add_layer(_paint_smoke)


func enter() -> void:
	super()
	_is_hag = false
	_morph = 1.0


## She stays a hag if she wins or falls as a hag.
func _wants_hag() -> bool:
	return mood in [Mood.ANGRY, Mood.SAD] or (_is_hag and (mood == Mood.LAUGHING or is_defeated))


func _animate() -> void:
	if _morph >= 1.0 and _wants_hag() != _is_hag and pain < 0.45:
		_morph = 0.0
	if _morph < 1.0:
		var before := _morph
		_morph = minf(1.0, _morph + frame_time / MORPH_TIME)
		if before < 0.5 and _morph >= 0.5:
			_is_hag = _wants_hag()
	_skin = HAG_SKIN if _is_hag else SKIN
	_shade = HAG_SHADE if _is_hag else SHADE
	_hair = HAG_HAIR if _is_hag else HAIR
	_hair_shade = HAG_HAIR_SHADE if _is_hag else HAIR_SHADE
	_dress = Color("#55307C") if _is_hag else DRESS
	_dress_shade = Color("#33194F") if _is_hag else DRESS_SHADE
	for limb: ToonHose in [_arm, _flask_arm]:
		limb.repaint(_dress, _dress_shade)
	_magic = gag_wave()
	_arm.sway = 0.06 + 0.12 * _magic
	_arm.speed = feel(2.0, 4.0, 1.2, 6.0) + 5.0 * _magic
	_arm.bend = clampf(maxf(_magic * (1.0 - 0.6 * sorrow), 0.8 * anger) - 0.3 * sorrow, -0.3, 1.0)
	_flask_arm.sway = 0.05
	for limb: ToonHose in [_arm, _flask_arm]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _paint_back(c: Node2D) -> void:
	var swing := sin(beat * PI - 0.7) * 0.022
	c.draw_set_transform_matrix(Transform2D(0.0, Vector2(0, -140)) * Transform2D(swing + 0.06 * sin(time * 40.0) * pain, Vector2.ZERO) * Transform2D(0.0, Vector2(0, 140)))
	if _is_hag:
		paint(c, _hag_hair, _hair, _hair_shade, 4.0)
		for side: float in [-1.0, 1.0]: # grey strands
			for i in range(3):
				ink_line(c, PackedVector2Array([Vector2(side * (46 - i * 2), -126 + i * 16), Vector2(side * (58 - i), -104 + i * 22), Vector2(side * (64 + i * 3), -88 + i * 26)]), 2.6, false, Color("#A79A97"))
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	paint(c, _back_hair, _hair, _hair_shade, 4.0)
	for side: float in [-1.0, 1.0]:
		ink_line(c, PackedVector2Array([Vector2(side * 54, -104), Vector2(side * 52, -80), Vector2(side * 62, -58), Vector2(side * 56, -34), Vector2(side * 64, -14)]), 1.8, false, HAIR_SHADE.darkened(0.25))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, _dress, _dress_shade)
	paint(c, _neck, _skin, _shade, 3.2)
	c.draw_colored_polygon(ellipse(Vector2(1, -54), Vector2(10, 5)), _shade) # the shadow of the chin
	if _is_hag: # a ragged collar
		inked(c, PackedVector2Array([Vector2(-34, -50), Vector2(34, -50), Vector2(42, -28), Vector2(25, -36), Vector2(15, -18), Vector2(0, -34), Vector2(-15, -18), Vector2(-25, -36), Vector2(-42, -28)]), _hair_shade, 3.0)
		return
	# A tall sharp collar with a brooch.
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(0, -26), Vector2(side * 13, -48), Vector2(side * 36, -72), Vector2(side * 42, -38), Vector2(side * 24, -22)]), DRESS_SHADE, 3.2)
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 5, -29), Vector2(side * 16, -47), Vector2(side * 32, -63), Vector2(side * 31, -40)]), LIPS)
	inked(c, ellipse(Vector2(0, -24), Vector2(6.5, 7.5)), HAIR, 2.4)
	glint(c, Vector2(-2, -27), Vector2(2, 1.4))


func _paint_face(c: Node2D) -> void:
	if _is_hag:
		_paint_hag(c)
	else:
		_paint_beauty(c)
	_paint_hat(c)


func _paint_beauty(c: Node2D) -> void:
	paint(c, _face, SKIN, SHADE, 3.8)
	var is_hurt := pain > 0.3 or is_defeated
	for side: float in [-1.0, 1.0]:
		# High cheekbones
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 45, -92), Vector2(side * 36, -86), Vector2(side * 24, -76), Vector2(side * 33, -78), Vector2(side * 42, -84)]), Color(SHADE, 0.75))
		var at := Vector2(side * 20, -103)
		if not is_hurt:
			c.draw_colored_polygon(ellipse(at + Vector2(side * 2, -4), Vector2(15.5, 17), side * 0.25), Color(EYESHADOW, 0.55))
		eye(c, at, Vector2(12.5, 16), side, EYESHADOW, 0.36 - 0.10 * _magic, 0.34)
		if not is_hurt:
			# A sharp wing of eyeliner and a thin, high brow
			var root := at + Vector2(side * 10, -4)
			inked(c, PackedVector2Array([root + Vector2(-side * 3, -3), root + Vector2(side * 13, -13), root + Vector2(side * 3, 3)]), INK, 1.4)
			var arch := [Vector2(6, -20), Vector2(24, -34 - 3.0 * _magic), Vector2(37, -27)]
			var frown := [Vector2(4, -13), Vector2(22, -28), Vector2(37, -28)]
			ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, -101 - (3.0 if side > 0.0 else 0.0))) * feel_line(arch, frown, arch, arch), 3.6, false, HAIR_SHADE.darkened(0.45))
	ink_line(c, PackedVector2Array([Vector2(-3, -87), Vector2(0, -83.5), Vector2(4, -86)]), 2.4, false, SHADE.darkened(0.35))
	c.draw_circle(Vector2(-15, -68), 1.8, INK) # a beauty spot
	if is_hurt:
		mouth(c, Vector2(0, -75), 13.0, 3.0, 13.0 * pain, 5.0)
	elif mirth > 0.4:
		mouth(c, Vector2(0, -79), 17.0, 5.0, 10.0 + 11.0 * ha(), 5.0)
	else:
		_paint_smirk(c)
	# The curls and the fringe frame the face.
	for curl: Shape in [_curl_left, _curl_right]:
		paint(c, curl, HAIR, HAIR_SHADE, 3.2)
	paint(c, _fringe, HAIR, HAIR_SHADE, 3.4)
	for strand: Array in [[Vector2(-46, -116), Vector2(-34, -132), Vector2(-4, -146)], [Vector2(28, -146), Vector2(41, -131), Vector2(48, -114)]]:
		ink_line(c, PackedVector2Array(strand), 1.8, false, HAIR_SHADE.darkened(0.2))
	for side: float in [-1.0, 1.0]: # earrings
		inked(c, star(Vector2(side * 50, -74 + sin(beat * PI + side) * 1.5), 7.0, sin(beat * PI) * 0.3 - PI * 0.5), GOLD, 2.0)


## Dark lips with one corner up: she looks down on the player. Magic makes her bare her teeth.
func _paint_smirk(c: Node2D) -> void:
	var at := Transform2D(0.0, Vector2.ONE * (1.0 + 0.2 * _magic), 0.0, Vector2(1, -71))
	inked(c, at * shape([Vector2(-12, -1), Vector2(-6, -5), Vector2(-1, -3), Vector2(5, -6), Vector2(16, -12), Vector2(10, 0), Vector2(1, 5), Vector2(-7, 3)], Vector2.ZERO).points, LIPS, 2.2)
	if _magic > 0.3:
		inked(c, at * PackedVector2Array([Vector2(-8, -1.5), Vector2(-1, -0.6), Vector2(6, -2.6), Vector2(13, -8.5), Vector2(8, 0), Vector2(1, 2.2)]), Color.WHITE, 1.4)
	else:
		ink_line(c, at * PackedVector2Array([Vector2(-11, -1), Vector2(-1, 0), Vector2(7, -3), Vector2(16, -11.5)]), 1.9)


func _paint_hag(c: Node2D) -> void:
	paint(c, _hag_face, HAG_SKIN, HAG_SHADE, 4.0)
	for side: float in [-1.0, 1.0]: # hollow cheeks and wrinkles
		ink_line(c, PackedVector2Array([Vector2(side * 36, -98), Vector2(side * 29, -86), Vector2(side * 30, -72)]), 2.2, false, HAG_SHADE.darkened(0.25))
		ink_line(c, PackedVector2Array([Vector2(side * 13, -90), Vector2(side * 24, -87), Vector2(side * 31, -91)]), 2.0, false, HAG_SHADE.darkened(0.25))
		c.draw_colored_polygon(ellipse(Vector2(side * 19, -108), Vector2(17, 18)), Color(HAG_SHADE, 0.75))
		eye(c, Vector2(side * 19, -110), Vector2(13.5, 16), side, HAG_SHADE.darkened(0.2), 0.34, 0.6, Color("#F3EE7C"))
		c.draw_colored_polygon(ellipse(Vector2(side * 21, -90), Vector2(12, 5), side * 0.3), Color(HAG_SHADE.darkened(0.3), 0.7 * sorrow)) # bags under the wet eyes
	var cackle := maxf(_magic * (1.0 - sorrow), mirth)
	var sob := absf(sin(time * 7.0)) * sorrow
	var grin := 1.0 - sorrow
	mouth(c, Vector2(5, lerpf(-61, -76, grin)), lerpf(19.0, 27.0, grin), lerpf(-9.0 - 2.0 * sob, 11.0, grin), lerpf(6.0 + 3.0 * sob, 12.0, grin) + 7.0 * cackle + 13.0 * ha() + 10.0 * pain, 12.5, 6)
	if not is_defeated and grin > 0.7: # two of the teeth are gone
		c.draw_rect(Rect2(12, -65, 5, 7), INK)
		c.draw_rect(Rect2(-9, -65, 4, 6), INK)
	if pain < 0.3 and mirth < 0.5 and not is_defeated: # bushy brows
		for side: float in [-1.0, 1.0]:
			var fierce := [Vector2(38, -138), Vector2(22, -130), Vector2(4, -116)]
			var brow := Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(fierce, fierce, [Vector2(38, -120), Vector2(24, -132), Vector2(8, -141)], fierce)
			ink_line(c, brow, 7.5)
			for i in range(3):
				var from := brow[0].lerp(brow[2], 0.06 + 0.32 * i)
				ink_line(c, PackedVector2Array([from, from + Vector2(side * 5, -8)]), 2.6)
	paint(c, _hag_nose, HAG_SKIN, HAG_SHADE, 3.6)
	for wart: Array in [[Vector2(-26, -84), 4.6], [Vector2(11, -46), 3.6], [Vector2(34, -84), 3.0]]:
		inked(c, ellipse(wart[0], Vector2(wart[1], wart[1] * 0.9)), HAG_SHADE, 1.8)
	ink_line(c, PackedVector2Array([Vector2(-27, -88), Vector2(-31, -95)]), 1.6) # a hair on the wart
	ink_line(c, PackedVector2Array([Vector2(12, -43), Vector2(15, -37)]), 1.6)
	for side: float in [-1.0, 1.0]:
		tear(c, Vector2(side * 23, -92), 0.25 + side * 0.25, 58.0)
	for i in range(4): # thin strands over the forehead
		var x := -38.0 + i * 24.0
		ink_line(c, PackedVector2Array([Vector2(x, -148), Vector2(x - 4 + i * 3, -132), Vector2(x - 8 + i * 6, -121 - (i % 2) * 5)]), 4.4)
		ink_line(c, PackedVector2Array([Vector2(x, -148), Vector2(x - 4 + i * 3, -132), Vector2(x - 8 + i * 6, -122 - (i % 2) * 5)]), 2.0, false, HAG_HAIR)


func _paint_hat(c: Node2D) -> void:
	# The hat lags behind the head.
	var hop := -absf(sin((beat - 0.2) * PI)) * 4.0 - 20.0 * pain
	c.draw_set_transform(Vector2(0, -143 + hop), sin(time * 2.4) * 0.03 - 0.12 * pain + 0.09 * bruises + (0.07 if _is_hag else 0.0) + 0.05 * sorrow, Vector2.ONE)
	paint(c, _hat, _dress, _dress_shade, 4.0)
	ink_line(c, PackedVector2Array([Vector2(-12, -50), Vector2(2, -46), Vector2(10, -50)]), 2.2)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-44, -10), Vector2(-39, -24), Vector2(0, -15), Vector2(38, -24), Vector2(44, -10), Vector2(0, 0)]), _hair)
	ink_line(c, PackedVector2Array([Vector2(-39, -24), Vector2(0, -15), Vector2(38, -24)]), 2.4)
	paint(c, _brim, _dress, _dress_shade, 3.8)
	inked(c, PackedVector2Array([Vector2(-9, -19), Vector2(9, -19), Vector2(9, -3), Vector2(-9, -3)]), GOLD, 2.6)
	c.draw_rect(Rect2(-4, -14, 8, 6), _dress_shade)
	plaster(c, Vector2(20, -52), 0.3, 1.1)
	inked(c, star(Vector2(68, -32 + sin(time * 5.0) * 2.0), 11.0, sin(time * 2.0) * 0.4 - PI * 0.5), GOLD, 2.4)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## The smoke of the change bursts out of the hat and hides her for a blink.
func _paint_smoke(c: Node2D) -> void:
	if _morph >= 1.0:
		return
	var center := head_position()
	for i in range(13):
		var a := i * 2.4
		var far := sqrt(i / 13.0) * 66.0 * smoothstep(0.0, 0.4, _morph) + 26.0 * smoothstep(0.5, 1.0, _morph)
		var age := clampf(_morph * 1.25 - (i % 4) * 0.05, 0.0, 1.0)
		var r := 34.0 * sin(PI * age)
		if r < 2.0:
			continue
		var at := center + Vector2(cos(a) * far, sin(a) * far * 0.95 - 22.0 * _morph)
		strokes(c, [[at, at, r], [at + Vector2(r * 0.7, r * 0.3), at + Vector2(r * 0.7, r * 0.3), r * 0.6]], SMOKE.lightened(0.10 * (i % 3)), 2.6)
	for i in range(6):
		var a := i * TAU / 6.0 + _morph
		inked(c, star(center + Vector2.from_angle(a) * (40.0 + 80.0 * _morph), 11.0 * sin(PI * _morph) + 0.5, time * 6.0 + i), GOLD, 1.8)


func _paint_front(c: Node2D) -> void:
	var claw := Color("#3A2648") if _is_hag else Color.TRANSPARENT
	var size := smoothstep(0.15, 0.6, _flask_arm.reach)
	if size > 0.05:
		var grip := _flask_arm.tip()
		_paint_cuff(c, grip, size)
		var at := grip.origin + Vector2.from_angle(grip.get_rotation()) * 16.0 + Vector2(-2, -25)
		_paint_flask(c, at, size)
		hand(c, grip, "grip", _skin, size * (1.05 if _is_hag else 0.92), 1.0, claw)
	size = smoothstep(0.15, 0.6, _arm.reach)
	if size < 0.05:
		return
	var grip := _arm.tip()
	var aim := Transform2D(-PI * 0.5 - 0.45 + 0.55 * _arm_bend() + sin(time * 8.0) * 0.35 * _arm_bend(), grip * Vector2(17 * size, 0))
	c.draw_set_transform_matrix(aim * Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO))
	inked(c, PackedVector2Array([Vector2(-14, 2.6), Vector2(-14, -2.6), Vector2(40, -1.8), Vector2(40, 1.8)]), WOOD, 2.6)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_paint_cuff(c, grip, size)
	hand(c, grip, "grip", _skin, size * (1.05 if _is_hag else 0.92), -1.0, claw)
	var tip := aim * Vector2(46 * size, 0)
	inked(c, star(tip, (15.0 + 2.5 * sin(time * 9.0) + 4.0 * _magic) * size, time * (1.5 + _magic)), HAG_POTION if _is_hag else GOLD, 2.6)
	_paint_sparks(c, tip)


func _arm_bend() -> float:
	return _arm.shown_bend()


func _paint_flask(c: Node2D, at: Vector2, size: float) -> void:
	var slosh := sin(time * 5.0) * (0.10 + 0.12 * _magic)
	c.draw_set_transform(at, slosh * 0.6, Vector2.ONE * size)
	c.draw_colored_polygon(_flask.points, Color("#E9F2EE"))
	var level := PackedVector2Array([Vector2(-30, 1 - slosh * 40.0), Vector2(30, 1 + slosh * 40.0), Vector2(30, 40), Vector2(-30, 40)])
	var liquid := (HAG_POTION if _is_hag else POTION).lerp(POTION_MAGIC, _magic)
	for part in Geometry2D.intersect_polygons(_flask.points, level):
		c.draw_colored_polygon(part, liquid)
	ink_line(c, _flask.points, 3.2, true)
	inked(c, PackedVector2Array([Vector2(-7, -34), Vector2(7, -34), Vector2(6, -27), Vector2(-6, -27)]), CREAM, 2.4)
	glint(c, Vector2(-9, 2), Vector2(2.4, 6), 0.4)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in range(4): # bubbles
		var age := fmod(time * (0.9 if _is_hag else 0.5) + i / 4.0, 1.0)
		var bubble := at + Vector2(sin(age * 7.0 + i * 2.0) * 9.0, -38.0 - 66.0 * age)
		inked(c, ellipse(bubble, Vector2.ONE * (2.0 + 4.5 * sin(PI * age)) * size), liquid, 1.8)


## Stars drip from the wand all the time, and pour while she conjures.
func _paint_sparks(c: Node2D, from: Vector2) -> void:
	var colors := [HAG_POTION, SMOKE, Color("#D8F28A"), HAG_POTION] if _is_hag else [GOLD, HAIR, Color("#D9B8F5"), CREAM]
	var into := _flask_arm.tip().origin + Vector2(2, -72)
	for i in range(11): # over the hat into the flask
		var s := gag * 2.1 - 0.35 - i * 0.075
		if gag == 0.0 or s <= 0.0 or s >= 1.0:
			continue
		var at := from.lerp(into, s) + Vector2(0, -118.0 * 4.0 * s * (1.0 - s))
		inked(c, star(at, 4.0 + 7.0 * sin(PI * s), time * 5.0 + i, 5 if i % 2 == 0 else 4, 0.42), colors[i % 4], 1.8)
	for i in range(3):
		var strength := 1.0
		var age := fmod(time * 0.9 + i * 0.37, 1.0)
		var radius := 8.5 * sin(PI * age) * strength
		if radius < 1.2:
			continue
		var at := from + Vector2(sin(i * 4.1) * 26.0 * age, -10.0 * sin(PI * age) + 46.0 * age * age)
		inked(c, star(at, radius, time * 3.0 + i, 4 if i % 2 == 0 else 5, 0.42), colors[i % 4], 1.8)


func _paint_cuff(c: Node2D, at: Transform2D, size: float) -> void:
	c.draw_set_transform_matrix(at * Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO))
	inked(c, PackedVector2Array([Vector2(-10, -8), Vector2(4, -13), Vector2(4, 13), Vector2(-10, 8)]), _dress, 3.0)
	c.draw_line(Vector2(3, -11), Vector2(3, 11), _hair, 3.0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
