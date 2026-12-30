extends ToonBoss
## "Великий Скрамбл", the final boss: a grumpy thing from the deep. Its tentacles creep over the table to the cube.
## Signature move: all tentacles do the wave.

const SKIN := Color("#A9D3BD")
const SHADE := Color("#6FA79A")
const DARK := Color("#3C6E6B")
const PALE := Color("#D9EED8")
const SUCKER := Color("#F0BFAE")
const WING := Color("#5E8E94")
const WING_SHADE := Color("#3B626C")

var _head := mirrored([Vector2(0, -186), Vector2(38, -180), Vector2(64, -156), Vector2(69, -124), Vector2(58, -96), Vector2(48, -74), Vector2(34, -56), Vector2(0, -48)], Vector2(-9, -7))
var _shoulders := mirrored([Vector2(0, -58), Vector2(48, -54), Vector2(80, -36), Vector2(92, 12), Vector2(94, HEM), Vector2(0, HEM)], Vector2(-9, -6))
var _wing := shape([Vector2(30, -46), Vector2(56, -112), Vector2(84, -162), Vector2(127, -192), Vector2(119, -152), Vector2(127, -122), Vector2(106, -118), Vector2(103, -86), Vector2(84, -88), Vector2(72, -44)], Vector2.ZERO, false)
var _arms: Array[ToonHose] = []
var _beard: Array[ToonHose] = []
var _skin := SKIN
var _shade := SHADE


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/sea_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -115)
	head_radius = 66.0
	gag_duration = 1.6
	add_layer(_paint_wings, true, true)
	_arms = [
		add_hose([Vector2(-52, -46), Vector2(-104, -122), Vector2(-146, -190), Vector2(-160, -258), Vector2(-186, -312), Vector2(-226, -334), Vector2(-260, -326), Vector2(-272, -300), Vector2(-256, -286), Vector2(-242, -300)], 27.0, 5.0, SKIN, SHADE, -1.0, true),
		add_hose([Vector2(-60, -34), Vector2(-128, -70), Vector2(-178, -112), Vector2(-206, -168), Vector2(-236, -204), Vector2(-262, -192), Vector2(-258, -166), Vector2(-240, -170)], 25.0, 5.0, SKIN, SHADE, -1.0, true),
		add_hose([Vector2(-62, -20), Vector2(-126, -22), Vector2(-172, 8), Vector2(-222, 18), Vector2(-282, 12), Vector2(-344, 14), Vector2(-392, 6), Vector2(-412, -18), Vector2(-398, -36), Vector2(-384, -24)], 23.0, 5.0, SKIN, SHADE, 1.0, true),
		add_hose([Vector2(-66, -14), Vector2(-122, -20), Vector2(-150, 10), Vector2(-152, 50), Vector2(-134, 76), Vector2(-116, 66), Vector2(-124, 52)], 17.0, 5.0, SKIN, SHADE, 1.0),
		add_hose([Vector2(58, -36), Vector2(100, -66), Vector2(124, -112), Vector2(118, -152), Vector2(98, -156), Vector2(96, -138)], 18.0, 5.0, SKIN, SHADE, 1.0),
	]
	for arm in _arms:
		arm.add_suckers(SUCKER)
	var body := add_layer(_paint_body, true, true)
	for x: float in [-34.0, 34.0, -17.0, 17.0, 0.0]:
		var tip := signf(x) if x != 0.0 else 1.0
		var length := 70.0 - absf(x) * 0.6
		var curl := ToonHose.new()
		body.add_child(curl)
		curl.setup([
			Vector2(x, -70), Vector2(x * 1.25, -70 + length * 0.4), Vector2(x * 1.55, -70 + length * 0.8),
			Vector2(x * 1.6 + tip * 5.0, -70 + length), Vector2(x * 1.6 + tip * 11.0, -70 + length * 0.88),
		], 17.0, 8.0, SKIN, SHADE, 1.0, null, 2.0)
		# Moved aside, the beard shows the mouth.
		var out := signf(x) if x != 0.0 else -1.0
		curl.add_pose([
			Vector2(x, -70), Vector2(x * 1.3 + out * 14.0, -72), Vector2(x * 1.4 + out * 28.0, -70 + length * 0.12),
			Vector2(x * 1.4 + out * 38.0, -70 + length * 0.28), Vector2(x * 1.4 + out * 44.0, -70 + length * 0.12),
		])
		curl.speed = randf_range(3.0, 4.2)
		curl.reach = 1.0
		_beard.append(curl)
	add_layer(_paint_face, true, true)
	add_layer(_paint_hands)


func _animate() -> void:
	var wave := gag_wave()
	_skin = feel_color(SKIN, Color("#86C08C"), Color("#B3C9C6"))
	_shade = feel_color(SHADE, Color("#3F8A6B"), Color("#7F9FA0"))
	for i in range(_arms.size()):
		_arms[i].sway = maxf(feel(0.14, 0.27, 0.07, 0.30), 0.44 * wave)
		_arms[i].speed = lerpf(feel(1.8, 4.6, 1.1, 7.0), 5.0, wave)
		_arms[i].repaint(_skin, _shade)
		_arms[i].root_shift = body_pose().origin * Vector2(1, 0.4)
	for curl in _beard:
		curl.sway = feel(0.26, 0.34, 0.12, 0.40) + 0.4 * maxf(wave, pain)
		curl.bend = clampf(mirth + anger, 0.0, 1.0) * (1.0 - droop)
		if curl == _beard[-1]: # the middle one only gets in the way of the mouth
			curl.reach = lerpf(1.0, 0.5, curl.bend)
		curl.repaint(_skin, _shade)
		curl.pose(frame_time)


## Hurt feelings: the tentacles creep back from the cube.
func _full_reach(hose: ToonHose) -> float:
	return super(hose) * (0.66 if mood == Mood.SAD and hose.is_on_mat else 1.0)


func _paint_wings(c: Node2D) -> void:
	# Folded behind the back until the boss is up.
	var spread := maxf(0.02, smoothstep(0.4, 0.72, rise))
	var flap := sin(beat * PI) * feel(0.09, 0.16, 0.04, 0.14) - pain * 0.2 - 0.10 * anger + 0.30 * sorrow
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side * spread, 1.0), 0.0, Vector2.ZERO) * Transform2D(flap, Vector2.ZERO))
		paint(c, _wing, WING, WING_SHADE, 4.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(36, -50), Vector2(60, -110), Vector2(84, -156), Vector2(78, -100), Vector2(70, -50)]), WING_SHADE)
		for finger: Vector2 in [Vector2(118, -152), Vector2(105, -118), Vector2(84, -88)]:
			ink_line(c, PackedVector2Array([Vector2(84, -160), finger]), 2.6)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_body(c: Node2D) -> void:
	paint(c, _shoulders, _skin, _shade)
	paint(c, _head, _skin, _shade, 4.2)
	c.draw_colored_polygon(ellipse(Vector2(-30, -156), Vector2(17, 8), -0.75), PALE)
	c.draw_colored_polygon(ellipse(Vector2(-49, -132), Vector2(4, 7), 0.25), PALE)
	for spot: Vector3 in [Vector3(24, -166, 7), Vector3(41, -150, 5), Vector3(9, -174, 4), Vector3(47, -132, 4)]:
		c.draw_colored_polygon(ellipse(Vector2(spot.x, spot.y), Vector2(spot.z, spot.z * 0.75), 0.6), _shade)
	if mirth > 0.1:
		mouth(c, Vector2(0, -62), 32.0 * mirth, 7.0, 15.0 + 16.0 * ha(), 5.0)
	elif anger > 0.1:
		mouth(c, Vector2(0, -50), 34.0 * anger, -7.0, 17.0, 18.0, 8)
	plaster(c, Vector2(36, -160), 0.5, 1.25)
	steam(c, Vector2(70, -132))


func _paint_face(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		eye(c, Vector2(side * 25.0, -106.0), Vector2(20, 25), side, _shade, 0.24 - 0.14 * gag_wave(), 0.22, Color("#FFF0B4"))
		tear(c, Vector2(side * 27.0, -76.0), 0.25 + side * 0.25)
	# Brows and the wrinkles of a long bad mood.
	var lift := -6.0 * gag_wave() + 5.0 * pain
	for side: float in [-1.0, 1.0]:
		ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, lift)) * feel_line(
			[Vector2(50, -136), Vector2(28, -140), Vector2(8, -132)],
			[Vector2(54, -146), Vector2(28, -132), Vector2(5, -114)],
			[Vector2(52, -124), Vector2(30, -138), Vector2(10, -150)],
			[Vector2(50, -136), Vector2(28, -146), Vector2(8, -138)]
		), feel(5.0, 7.5, 5.0, 5.0))
	ink_line(c, PackedVector2Array([Vector2(-5, -138), Vector2(-3, -146)]), 2.6)
	ink_line(c, PackedVector2Array([Vector2(5, -138), Vector2(3, -146)]), 2.6)


func _paint_hands(c: Node2D) -> void:
	sill_hand(c, -76.0, GLOVE)
	sill_hand(c, 76.0, GLOVE)
