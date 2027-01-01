extends ToonBoss
## An old clockmaker who has replaced half of himself with clockwork: a dial for an eye, a brass arm
## and a winding key in his head. Signature move: the key spins and the hands of all clocks race.

const SKIN := Color("#E2BC9A")
const SHADE := Color("#AF8062")
const HAIR := Color("#EDEAE2")
const HAIR_SHADE := Color("#B9B6BC")
const BRASS := Color("#D09A3E")
const BRASS_SHADE := Color("#8F6126")
const SHIRT := Color("#D8CDB8")
const SHIRT_SHADE := Color("#A79A84")
const APRON := Color("#6E4630")
const APRON_SHADE := Color("#482C20")
const IRON := Color("#525D6B")
const GLOW := Color("#7FE3D2")

var _face := mirrored([Vector2(0, -154), Vector2(30, -151), Vector2(47, -132), Vector2(49, -106), Vector2(40, -80), Vector2(22, -62), Vector2(0, -55)], Vector2(-7, -4))
var _whisker := shape([Vector2(39, -116), Vector2(54, -124), Vector2(70, -110), Vector2(74, -86), Vector2(66, -84), Vector2(68, -62), Vector2(54, -66), Vector2(44, -46), Vector2(28, -56), Vector2(37, -78)], Vector2(-4, -4))
var _moustache := mirrored([Vector2(0, -88), Vector2(12, -90), Vector2(27, -82), Vector2(35, -68), Vector2(26, -66), Vector2(20, -58), Vector2(9, -66), Vector2(0, -70)], Vector2(-3, -4))
var _shoulders := mirrored([Vector2(0, -50), Vector2(36, -48), Vector2(60, -34), Vector2(68, 12), Vector2(70, HEM), Vector2(0, HEM)], Vector2(-8, -5))
var _arm: ToonHose
var _watch_arm: ToonHose
var _wind := 0.0
## The clocks run on their own; the move winds them up.
var _clock := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/clocktower_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -106)
	head_radius = 60.0
	gag_duration = 2.4
	gag_pause = Vector2(1.8, 3.6)
	_arm = add_hose([Vector2(-50, -32), Vector2(-84, -6), Vector2(-108, -28), Vector2(-104, -62)], 15.0, 12.0, SHIRT, SHIRT_SHADE, 1.0)
	add_layer(_paint_body, true, true)
	add_layer(_paint_face, true, true)
	_watch_arm = add_hose([Vector2(50, -32), Vector2(84, -8), Vector2(106, -34), Vector2(98, -72)], 14.0, 11.0, BRASS, BRASS_SHADE, 1.0)
	add_layer(_paint_front)


func _animate() -> void:
	_wind = gag_wave() * (1.0 - 0.7 * sorrow)
	_clock += frame_time * (0.5 + 11.0 * _wind + 3.0 * anger) * (0.25 if sorrow > 0.5 else 1.0) * (1.0 - droop)
	for limb: ToonHose in [_arm, _watch_arm]:
		limb.sway = 0.04
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


func _gear(c: Node2D, at: Vector2, radius: float, teeth: int, turn: float, fill: Color) -> void:
	var ring := PackedVector2Array()
	for i in range(teeth * 4):
		var a := turn + TAU * i / (teeth * 4.0)
		ring.append(at + Vector2.from_angle(a) * radius * (1.0 if i % 4 < 2 else 0.80))
	inked(c, ring, fill, 2.6)
	inked(c, ellipse(at, Vector2.ONE * radius * 0.36), INK, 1.0)


## A dial with running hands.
func _dial(c: Node2D, at: Vector2, radius: float, glow: float) -> void:
	inked(c, ellipse(at, Vector2.ONE * (radius + 4.5)), BRASS, 3.2)
	inked(c, ellipse(at, Vector2.ONE * radius), Color("#FBF3DB").lerp(GLOW, 0.6 * glow).lerp(Color("#FFB07A"), 0.6 * anger), 2.0)
	for i in range(12):
		var d := Vector2.from_angle(TAU * i / 12.0)
		c.draw_line(at + d * radius * 0.92, at + d * radius * (0.68 if i % 3 == 0 else 0.80), INK, 2.0 if i % 3 == 0 else 1.3)
	for hand_def: Array in [[_clock * 0.35 - 1.2, 0.48, 3.4], [_clock * 2.2 + 0.9, 0.74, 2.4]]:
		c.draw_line(at, at + Vector2.from_angle(hand_def[0]) * radius * float(hand_def[1]), INK, hand_def[2], true)
	c.draw_circle(at, 2.4, Color("#B3261A"))


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, SHIRT, SHIRT_SHADE)
	# A leather apron with straps and tools in the pocket
	inked(c, PackedVector2Array([Vector2(-30, -26), Vector2(30, -26), Vector2(40, 12), Vector2(42, HEM), Vector2(-42, HEM), Vector2(-40, 12)]), APRON, 3.2)
	c.draw_colored_polygon(PackedVector2Array([Vector2(16, -24), Vector2(29, -24), Vector2(39, 12), Vector2(40, HEM), Vector2(26, HEM), Vector2(26, 6)]), APRON_SHADE)
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(side * 21, -28), Vector2(side * 30, -28), Vector2(side * 36, -49), Vector2(side * 26, -51)]), APRON, 2.8)
		inked(c, ellipse(Vector2(side * 26, -26), Vector2(4, 4)), BRASS, 2.0)
	for tool: Array in [[-14.0, IRON], [-5.0, BRASS], [5.0, IRON]]:
		inked(c, PackedVector2Array([Vector2(tool[0] - 2.4, -4), Vector2(tool[0] - 2.4, -21), Vector2(tool[0] + 2.4, -21), Vector2(tool[0] + 2.4, -4)]), tool[1], 2.0)
	inked(c, PackedVector2Array([Vector2(-22, -9), Vector2(14, -9), Vector2(16, 12), Vector2(-24, 12)]), APRON.lightened(0.10), 2.6)
	_gear(c, Vector2(56, -36), 17.0, 9, _clock * 0.9, BRASS) # the joint of the brass arm
	_gear(c, Vector2(74, -22), 11.0, 7, -_clock * 1.3, IRON.lightened(0.25))
	steam(c, Vector2(60, -128))


func _paint_face(c: Node2D) -> void:
	# The winding key behind the head
	c.draw_set_transform(Vector2(50, -138), 0.5, Vector2.ONE)
	inked(c, PackedVector2Array([Vector2(-6, -4), Vector2(17, -4), Vector2(17, 4), Vector2(-6, 4)]), BRASS_SHADE, 2.8)
	var flat_turn := cos(_clock * 1.6)
	for side: float in [-1.0, 1.0]:
		var wing := ellipse(Vector2(24, side * 10.0 * absf(flat_turn)), Vector2(8.5, maxf(3.0, 9.5 * absf(flat_turn))))
		inked(c, wing, BRASS if flat_turn > 0.0 else BRASS_SHADE, 3.0)
		if absf(flat_turn) > 0.45:
			c.draw_circle(Vector2(24, side * 10.0 * absf(flat_turn)), 3.0, INK)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO))
		paint(c, _whisker, HAIR, HAIR_SHADE, 3.4)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint(c, _face, SKIN, SHADE, 4.0)
	# A brass plate on the skull
	inked(c, shape([Vector2(4, -153), Vector2(30, -150), Vector2(46, -133), Vector2(47, -122), Vector2(34, -132), Vector2(14, -137), Vector2(2, -140)], Vector2.ZERO).points, BRASS, 2.8)
	for rivet: Vector2 in [Vector2(9, -147), Vector2(26, -143), Vector2(41, -130)]:
		c.draw_circle(rivet, 2.0, BRASS_SHADE.darkened(0.4))
	for k in range(3): # the last hairs
		ink_line(c, PackedVector2Array([Vector2(-14 + k * 6, -152), Vector2(-20 + k * 7, -165), Vector2(-16 + k * 9 + sin(time * 4.0 + k) * 2.0, -174)]), 4.4)
		ink_line(c, PackedVector2Array([Vector2(-14 + k * 6, -152), Vector2(-20 + k * 7, -165), Vector2(-16 + k * 9 + sin(time * 4.0 + k) * 2.0, -174)]), 2.0, false, HAIR)
	for y: float in [-140.0, -134.0]: # wrinkles
		ink_line(c, PackedVector2Array([Vector2(-30, y), Vector2(-16, y - 3), Vector2(-4, y - 1)]), 1.8, false, SHADE.darkened(0.25))
	var is_hurt := pain > 0.3 or is_defeated
	c.draw_colored_polygon(ellipse(Vector2(-20, -104), Vector2(15, 15)), Color(SHADE, 0.75))
	eye(c, Vector2(-20, -109), Vector2(12, 13), -1.0, SHADE, 0.34, 0.40)
	if is_defeated:
		inked(c, ellipse(Vector2(21, -109), Vector2(22, 22)), BRASS, 3.2)
		eye(c, Vector2(21, -109), Vector2(12, 12), 1.0, SHADE)
	else:
		_dial(c, Vector2(21, -109), 17.0 + 1.5 * _wind, _wind)
		if pain > 0.3: # cracked glass
			ink_line(c, PackedVector2Array([Vector2(10, -118), Vector2(20, -110), Vector2(18, -102), Vector2(30, -97)]), 2.4)
	if not is_hurt: # bushy brows
		for side: float in [-1.0, 1.0]:
			var calm := [Vector2(5, -124), Vector2(21, -131), Vector2(40, -128)]
			var brow := Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, -4.0 if side > 0.0 else 0.0)) * feel_line(calm, [Vector2(3, -119), Vector2(20, -130), Vector2(42, -136)], [Vector2(8, -138), Vector2(22, -133), Vector2(40, -121)], calm)
			ink_line(c, brow, 11.0)
			ink_line(c, brow, 6.4, false, HAIR)
	tear(c, Vector2(-24, -94), 0.2)
	inked(c, shape([Vector2(-6, -108), Vector2(5, -108), Vector2(9, -94), Vector2(12, -84), Vector2(0, -78), Vector2(-12, -84), Vector2(-9, -94)], Vector2.ZERO).points, SKIN.lerp(Color("#D07A62"), 0.35), 3.0)
	glint(c, Vector2(-4, -90), Vector2(3, 2))
	var gape := maxf(0.0, feel(0.0, 9.0, 0.0, 9.0) + 8.0 * _wind + 10.0 * pain + 13.0 * ha())
	mouth(c, Vector2(0, -68), 14.0, feel(-2.0, -3.0, -5.0, 4.0), gape, 11.0, 5)
	var puffed := Transform2D(0.0, Vector2(1.0 + 0.05 * ha(), 1.0), 0.0, Vector2(0, -2.0 * _wind + 3.0 * sorrow))
	var beard := Shape.new()
	beard.points = puffed * _moustache.points
	for part in _moustache.shade:
		beard.shade.append(puffed * part)
	paint(c, beard, HAIR, HAIR_SHADE, 3.0)
	plaster(c, Vector2(-32, -138), 0.3)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if size > 0.05:
		var fist := _arm.tip()
		# The hour hand of a tower clock serves him as a staff
		c.draw_set_transform_matrix(Transform2D(-0.14 + 0.08 * sin(beat * PI) - 0.7 * sorrow - 0.4 * pain + 0.25 * _wind * sin(time * 12.0) * 0.3, Vector2.ONE * size, 0.0, fist * Vector2(18, 0)))
		inked(c, PackedVector2Array([Vector2(-4, 50), Vector2(-4, -56), Vector2(4, -56), Vector2(4, 50)]), IRON, 3.0)
		for side: float in [-1.0, 1.0]:
			c.draw_arc(Vector2(side * 11, -62), 9.0, 0.0, TAU, 20, INK, 7.6)
			c.draw_arc(Vector2(side * 11, -62), 9.0, 0.0, TAU, 20, IRON.lightened(0.15), 3.4)
		inked(c, PackedVector2Array([Vector2(0, -112), Vector2(13, -80), Vector2(4, -74), Vector2(4, -56), Vector2(-4, -56), Vector2(-4, -74), Vector2(-13, -80)]), IRON, 3.2)
		c.draw_line(Vector2(-2, -98), Vector2(-7, -82), Color(1, 1, 1, 0.5), 2.4)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_cuff(c, _arm)
		hand(c, fist, "grip", SKIN, size, 1.0)
	size = smoothstep(0.15, 0.6, _watch_arm.reach)
	if size < 0.05:
		return
	for i: int in [9, 16, 23, 30]: # rings of the brass arm
		var half := _watch_arm.normal(i) * _watch_arm.width_at(i) * 0.62
		c.draw_line(_watch_arm.point(i) + half, _watch_arm.point(i) - half, INK, 6.0)
		c.draw_line(_watch_arm.point(i) + half * 0.86, _watch_arm.point(i) - half * 0.86, BRASS.lightened(0.25), 2.6)
	var palm := _watch_arm.tip()
	var root := palm * Vector2(20, 0)
	var swing := 0.42 * sin(time * (2.4 + 5.0 * _wind)) * (1.0 - 0.6 * sorrow)
	var watch := root + Vector2.DOWN.rotated(swing) * 50.0 * size
	c.draw_line(root, watch, INK, 5.0, true)
	c.draw_line(root, watch, GOLD, 2.2, true)
	if _wind > 0.05:
		c.draw_circle(watch, 34.0 * _wind, Color(GLOW, 0.30))
	inked(c, ellipse(watch + Vector2.UP.rotated(swing) * 22.0, Vector2(5, 5)), GOLD, 2.4)
	_dial(c, watch, 15.0 * size, _wind)
	hand(c, palm, "grip", BRASS, size, -1.0)
	if _wind > 0.3: # the tick of time spreads from the watch
		for i in range(2):
			var age := fmod(time * 1.4 + i * 0.5, 1.0)
			c.draw_arc(watch, 24.0 + 40.0 * age, 0.0, TAU, 36, Color(GLOW, 0.7 * (1.0 - age) * _wind), 3.0, true)


func _cuff(c: Node2D, limb: ToonHose) -> void:
	var at := limb.point(34)
	var across := limb.normal(34) * 11.0
	var along := limb.normal(34).orthogonal() * 6.0
	inked(c, PackedVector2Array([at + across - along, at + across + along, at - across + along, at - across - along]), SHIRT.lightened(0.2), 2.8)
