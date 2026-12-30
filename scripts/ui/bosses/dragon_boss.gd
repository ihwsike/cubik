extends ToonBoss
## "Красная грань": a red dragon. Its long neck leans out of the card towards the cube and its
## tail lies on the mat. Signature move: breathes fire over the table.

const SKIN := Color("#D2503C")
const SHADE := Color("#9C3230")
const BELLY := Color("#F3CB77")
const BELLY_SHADE := Color("#D29C49")
const WING := Color("#E08A3C")
const WING_SHADE := Color("#B25F28")
const HORN := Color("#F4E5C2")
const HORN_SHADE := Color("#CDB586")

var _chest := mirrored([Vector2(0, -84), Vector2(36, -78), Vector2(66, -46), Vector2(80, 12), Vector2(84, HEM), Vector2(0, HEM)], Vector2(-9, -5))
var _plates := mirrored([Vector2(0, -80), Vector2(18, -72), Vector2(34, -36), Vector2(40, 12), Vector2(40, HEM), Vector2(0, HEM)], Vector2(-4, -2))
var _wing := shape([Vector2(26, -50), Vector2(56, -120), Vector2(82, -168), Vector2(128, -190), Vector2(118, -152), Vector2(128, -120), Vector2(106, -112), Vector2(104, -80), Vector2(84, -80), Vector2(70, -44)], Vector2.ZERO, false)
# The head looks to the left; its origin is where the neck ends.
var _skull := shape([Vector2(26, 4), Vector2(28, -20), Vector2(10, -36), Vector2(-14, -34), Vector2(-32, -18), Vector2(-54, -18), Vector2(-76, -20), Vector2(-86, -6), Vector2(-80, 10), Vector2(-50, 14), Vector2(-16, 18), Vector2(10, 20)], Vector2(-4, -8))
var _jaw := shape([Vector2(12, -4), Vector2(-20, 2), Vector2(-52, 0), Vector2(-72, 0), Vector2(-74, 10), Vector2(-56, 17), Vector2(-20, 18), Vector2(8, 12)], Vector2(-3, -6))
var _horn := shape([Vector2(-8, 0), Vector2(6, -24), Vector2(32, -40), Vector2(24, -18), Vector2(10, 4)], Vector2(-3, -5))
var _spade := shape([Vector2(-4, 0), Vector2(4, -15), Vector2(30, 0), Vector2(4, 15)], Vector2(-2, -5), false)
var _neck: ToonHose
var _tail: ToonHose
var _skin := SKIN
var _shade := SHADE


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/castle_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(-92, -146)
	head_radius = 60.0
	gag_duration = 1.8
	gag_pause = Vector2(2.6, 4.6)
	defeated_height = 0.8
	add_layer(_paint_wings, true, true)
	_tail = add_hose([Vector2(-44, -10), Vector2(-112, -22), Vector2(-160, 8), Vector2(-216, 20), Vector2(-282, 12), Vector2(-338, 14), Vector2(-380, 0), Vector2(-394, -24)], 22.0, 7.0, SKIN, SHADE, 1.0, true)
	add_layer(_paint_tail_tip)
	add_layer(_paint_chest, true, true)
	add_layer(_paint_spikes, false, true)
	_neck = add_hose([Vector2(4, -44), Vector2(36, -88), Vector2(34, -138), Vector2(-6, -164), Vector2(-52, -152), Vector2(-76, -140)], 44.0, 34.0, SKIN, SHADE, 1.0, false, true)
	_neck.set_belly(BELLY, 0.42)
	_neck.rolls_up = false
	_neck.add_pose([Vector2(4, -44), Vector2(30, -80), Vector2(16, -124), Vector2(-34, -146), Vector2(-84, -148), Vector2(-122, -132)])
	add_layer(_paint_head, false, true)
	add_layer(_paint_hands)


## The neck folds into the card on defeat, but the head stays on it.
func _full_reach(hose: ToonHose) -> float:
	if hose == _neck:
		return 0.74 if is_defeated else (0.8 if mat_needed else (0.88 if mood == Mood.SAD else 1.0))
	return super(hose) * (0.7 if mood == Mood.SAD else 1.0)


func _animate() -> void:
	_skin = feel_color(SKIN, Color("#DB2E22"), Color("#C2705F"))
	_shade = feel_color(SHADE, Color("#94151D"), Color("#8E4A46"))
	for hose: ToonHose in [_neck, _tail]:
		hose.repaint(_skin, _shade)
	_neck.sway = 0.13 if gag == 0.0 else 0.04
	_neck.speed = PI / BEAT * feel(1.0, 1.5, 0.6, 1.3)
	_neck.root_shift = body_pose().origin + Vector2(0, 10.0 * pain + 14.0 * sorrow)
	# Leans back to take a breath, then lunges forward.
	_neck.bend = gag_wave(0.3, 0.95) - 0.35 * gag_wave(0.0, 0.34) - 0.5 * pain + feel(0.0, 0.25, 0.0, -0.45)
	_tail.sway = feel(0.2, 0.36, 0.08, 0.32)
	_tail.speed = feel(1.8, 5.0, 1.0, 5.0)
	_tail.root_shift = body_pose().origin * Vector2(1, 0.3)
	head_center = head_position()
	_neck.visible = rise > 0.3


func head_position() -> Vector2:
	return _neck.tip().origin + Vector2(-26, -8)


func _paint_wings(c: Node2D) -> void:
	var spread := maxf(0.02, smoothstep(0.4, 0.62, rise))
	var flap := sin(beat * PI) * feel(0.11, 0.18, 0.04, 0.16) - pain * 0.2 - 0.10 * anger + 0.34 * sorrow
	for side: float in [-1.0, 1.0]:
		c.draw_set_transform_matrix(Transform2D(0.0, Vector2(side * spread, 1.0), 0.0, Vector2.ZERO) * Transform2D(flap, Vector2.ZERO))
		paint(c, _wing, WING, WING_SHADE, 4.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(34, -54), Vector2(60, -116), Vector2(82, -160), Vector2(78, -100), Vector2(70, -48)]), WING_SHADE)
		for finger: Vector2 in [Vector2(117, -152), Vector2(105, -112), Vector2(84, -80)]:
			ink_line(c, PackedVector2Array([Vector2(82, -166), finger]), 2.6)
		ink_line(c, PackedVector2Array([Vector2(28, -52), Vector2(56, -120), Vector2(82, -168), Vector2(126, -189)]), 9.0)
		ink_line(c, PackedVector2Array([Vector2(28, -52), Vector2(56, -120), Vector2(82, -168), Vector2(124, -188)]), 4.4, false, _skin)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_tail_tip(c: Node2D) -> void:
	var size := smoothstep(0.1, 0.4, _tail.reach)
	if size > 0.05:
		c.draw_set_transform_matrix(_tail.tip() * Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO))
		paint(c, _spade, WING, WING_SHADE, 3.4)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_chest(c: Node2D) -> void:
	paint(c, _chest, _skin, _shade, 4.2)
	paint(c, _plates, BELLY, BELLY_SHADE, 2.8)
	for i in range(4):
		var y := -58.0 + i * 17.0
		var half := 17.0 + i * 5.5
		ink_line(c, PackedVector2Array([Vector2(-half, y - 3), Vector2(0, y + 3), Vector2(half, y - 3)]), 2.4)


func _paint_spikes(c: Node2D) -> void:
	if _neck.reach < 0.3:
		return
	for i in range(7, ToonHose.SEGMENTS - 1, 6):
		var out := -_neck.normal(i)
		var along := out.orthogonal()
		var at := _neck.point(i) + out * _neck.width_at(i) * 0.42
		inked(c, PackedVector2Array([at - along * 9.0, at + out * 17.0 - along * 2.0, at + along * 9.0]), WING, 3.0)


func _paint_head(c: Node2D) -> void:
	if rise < 0.3:
		return
	var fire := gag_wave(0.40, 0.86) if gag > 0.40 and not mat_needed else 0.0
	fire *= 1.0 - 0.95 * sorrow # a sad dragon only coughs smoke
	var breath_in := gag_wave(0.0, 0.40) if gag < 0.40 else 0.0
	var tip := _neck.tip()
	# The head hangs level, whatever the neck does.
	var nod := sin(beat * PI) * 0.06 - 0.22 * breath_in + 0.10 * fire + 0.35 * droop + feel(0.0, 0.05, 0.20, -0.34 + 0.12 * ha()) + sin(time * 50.0) * 0.08 * pain
	var at := Transform2D(nod, tip.origin)
	c.draw_set_transform_matrix(at)
	var open := 0.10 + 0.5 * fire + 0.4 * pain + lerpf(0.03 * sin(time * 3.0), 0.22, droop) + 0.16 * anger + 0.12 * mirth + 0.42 * ha()
	paint(c, _horn, HORN_SHADE, HORN_SHADE, 3.4) # the far horn
	if fire > 0.05:
		c.draw_set_transform_matrix(at)
		_paint_fire(c, fire)
	elif anger > 0.3 and not is_defeated: # it can hardly hold the fire
		_paint_fire(c, anger * (0.26 + 0.07 * sin(time * 9.0)))
	c.draw_set_transform_matrix(at * Transform2D(-open, Vector2(8, 12)))
	paint(c, _jaw, _skin, _shade, 3.6)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(-66, 0), Vector2(-60, 7), Vector2(-10, 8)]), MOUTH)
	if is_defeated or fire > 0.3 or mirth > 0.3:
		strokes(c, [[Vector2(-20, 4), Vector2(-66, 6), 5.0], [Vector2(-66, 6), Vector2(-74, 16), 5.0]] if is_defeated else [[Vector2(-20, 4), Vector2(-54, 2), 5.0]], TONGUE, 2.2)
	for x: float in [-64.0, -48.0, -32.0]:
		inked(c, PackedVector2Array([Vector2(x - 5, 1), Vector2(x, -9), Vector2(x + 5, 1)]), CREAM, 2.0)
	c.draw_set_transform_matrix(at)
	for x: float in [-72.0, -56.0, -40.0, -24.0]:
		inked(c, PackedVector2Array([Vector2(x - 6, 10), Vector2(x, 23), Vector2(x + 6, 10)]), CREAM, 2.2)
	paint(c, _skull, _skin, _shade, 4.2)
	# Nostrils with a wisp of smoke.
	for x: float in [-78.0, -66.0]:
		inked(c, ellipse(Vector2(x, -18), Vector2(6.5, 5.5)), _skin, 2.8)
		c.draw_circle(Vector2(x - 1, -18), 2.4, INK)
	# Eye sockets stick out of the skull.
	inked(c, ellipse(Vector2(-23, -34), Vector2(16, 23)), _skin, 3.2)
	inked(c, ellipse(Vector2(2, -36), Vector2(18, 25)), _skin, 3.2)
	c.draw_colored_polygon(ellipse(Vector2(-10, -18), Vector2(26, 11)), _skin)
	eye(c, Vector2(-23, -36), Vector2(12, 18), -1.0, _shade, 0.24 - 0.15 * fire, 0.24)
	eye(c, Vector2(2, -38), Vector2(13.5, 20), 1.0, _shade, 0.24 - 0.15 * fire, 0.24)
	plaster(c, Vector2(-52, -6), -0.2, 1.1)
	tear(c, Vector2(-25, -12), 0.0, 40.0)
	tear(c, Vector2(4, -12), 0.5, 44.0)
	c.draw_set_transform_matrix(at * Transform2D(0.0, Vector2(16, -24)))
	paint(c, _horn, HORN, HORN_SHADE, 3.4)
	ink_line(c, PackedVector2Array([Vector2(3, -12), Vector2(12, -8)]), 2.0)
	ink_line(c, PackedVector2Array([Vector2(11, -24), Vector2(20, -18)]), 2.0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	if anger > 0.2 and fire < 0.05 and not is_defeated: # snorts without a pause
		for i in range(3):
			var age := fmod(time * 1.2 + i / 3.0, 1.0)
			puff(c, at * Vector2(-88 - 26.0 * age, -24 - 46.0 * age), 11.0 * anger, age, Color("#B9ADA3"))
	var smoke := fmod(time * 0.8, 2.0)
	if smoke < 1.0 and anger < 0.2 and fire < 0.05 and not is_defeated and _neck.reach > 0.95:
		puff(c, at * Vector2(-84 - smoke * 18.0, -26 - smoke * 40.0), 9.0, smoke, Color("#CFC6B8"))
	if gag > 0.84:
		puff(c, at * Vector2(-104, -6 - 60.0 * (gag - 0.84)), 13.0, (gag - 0.84) / 0.16, Color("#CFC6B8"))


func _paint_fire(c: Node2D, power: float) -> void:
	var colors := [Color("#E2572B"), Color("#F59A36"), Color("#FFE58A")]
	for k in range(3):
		var share := 1.0 - 0.27 * k
		var length := 132.0 * power * share
		var fat := 35.0 * power * share
		var upper: Array[Vector2] = []
		var lower: Array[Vector2] = []
		for i in range(8):
			var s := i / 7.0
			var lick := sin(time * 34.0 - s * 7.0 + k) * 7.0 * s * share
			var half := fat * sin(PI * clampf(s * 0.78 + 0.12, 0.0, 1.0)) * (1.0 + 0.25 * sin(i * 2.6 + time * 40.0))
			var x := -62.0 - length * s
			upper.append(Vector2(x, 14 + lick - half))
			lower.append(Vector2(x + 5.0, 14 + lick + half))
		lower.reverse()
		var flame := PackedVector2Array(upper + ([Vector2(-66 - length * 1.12, 14 + sin(time * 34.0 - 7.0) * 8.0)] as Array[Vector2]) + lower)
		if Geometry2D.triangulate_polygon(flame).is_empty():
			continue
		if k == 0:
			ink_line(c, flame, 6.0, true)
		c.draw_colored_polygon(flame, colors[k])


func _paint_hands(c: Node2D) -> void:
	sill_hand(c, -66.0, _skin, HORN)
	sill_hand(c, 72.0, _skin, HORN)
