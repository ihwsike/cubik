extends ToonBoss
## The archangel in his wrath: white and golden armour, a burning halo and six wings. The breastplate is
## broken, and a dark blight creeps out of the hole over the plates, a wing and his face. A final boss.
## Signature move: his sword bursts into flame and lightning strikes all over the table.

const SKIN := Color("#F3EADB")
const SHADE := Color("#C3B2A6")
const HAIR := Color("#F7C953")
const HAIR_SHADE := Color("#D08A2C")
const FEATHER := Color("#FBF4E4")
const FEATHER_SHADE := Color("#CDBFA6")
const ARMOR := Color("#E2AF45")
const ARMOR_SHADE := Color("#9C6A25")
const PLATE := Color("#FCF8EE")
const PLATE_SHADE := Color("#C6BFC9")
const BLIGHT := Color("#3E1B63")
const BLIGHT_DEEP := Color("#170826")
const BLIGHT_GLOW := Color("#B65CFF")
## The break in the breastplate. The blight spreads from here.
const WOUND := Vector2(-27, -10)
const LIGHT := Color("#FFF6C2")
const WRATH := Color("#FF5B2A")
const STEEL := Color("#E8EEF2")

var _face := mirrored([Vector2(0, -150), Vector2(26, -147), Vector2(38, -128), Vector2(39, -106), Vector2(34, -84), Vector2(19, -62), Vector2(0, -52)], Vector2(-7, -4))
var _back_hair := mirrored([Vector2(0, -172), Vector2(32, -168), Vector2(52, -148), Vector2(56, -118), Vector2(52, -90), Vector2(62, -66), Vector2(56, -44), Vector2(66, -26), Vector2(44, -34), Vector2(30, -48), Vector2(0, -50)], Vector2(-7, -5))
var _fringe := shape([
	Vector2(0, -140), Vector2(14, -147), Vector2(30, -138), Vector2(38, -118), Vector2(38, -92), Vector2(46, -76), Vector2(43, -60), Vector2(56, -78), Vector2(52, -98), Vector2(58, -124), Vector2(48, -152), Vector2(28, -170), Vector2(8, -174),
	Vector2(-14, -174), Vector2(-34, -166), Vector2(-51, -148), Vector2(-58, -122), Vector2(-52, -98), Vector2(-57, -78), Vector2(-44, -60), Vector2(-46, -78), Vector2(-38, -94), Vector2(-38, -118), Vector2(-28, -138), Vector2(-12, -148),
], Vector2(-5, -5))
var _chest := mirrored([Vector2(0, -46), Vector2(28, -47), Vector2(50, -36), Vector2(55, -18), Vector2(47, 12), Vector2(44, HEM), Vector2(0, HEM)], Vector2(-8, -4))
## One slim plate on each shoulder, the arm comes out from under it.
var _pauldron := shape([Vector2(33, -48), Vector2(46, -58), Vector2(63, -58), Vector2(79, -47), Vector2(88, -26), Vector2(82, -14), Vector2(67, -22), Vector2(50, -27)], Vector2(-4, -4))
## A feather along the x axis: 1 long, half as wide as 1, with a tip that bends down.
var _quill := PackedVector2Array([
	Vector2(0.0, -0.30), Vector2(0.18, -0.58), Vector2(0.42, -0.62), Vector2(0.66, -0.40), Vector2(0.84, -0.02), Vector2(0.95, 0.46), Vector2(1.0, 0.95),
	Vector2(0.95, 1.22), Vector2(0.86, 1.32), Vector2(0.70, 1.26), Vector2(0.48, 1.04), Vector2(0.24, 0.74), Vector2(0.0, 0.34),
])
var _shaft := PackedVector2Array([Vector2(0.45, 0.24), Vector2(0.66, 0.44), Vector2(0.86, 0.80)])
var _curves := {}
var _plumes: Array = range(3).map(func(k: int) -> PackedVector2Array: return shape([Vector2(52, -50), Vector2(60 + k * 2, -61 + k * 3), Vector2(88 - k * 7, -74 + k * 8), Vector2(72 - k * 2, -55 + k * 3), Vector2(60, -46)], Vector2.ZERO).points)
var _behind := false
var _rot := 0.4 ## how far the blight has spread, from 0 to 1
var _arm: ToonHose
var _scales_arm: ToonHose
var _light := LIGHT
var _judge := 0.0
var _swing := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/heaven_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -108)
	head_radius = 64.0
	gag_duration = 2.6
	gag_pause = Vector2(1.8, 3.4)
	add_layer(_paint_halo)
	# So many feathers are heavy: the wings are redrawn in turns, one per frame
	for side: float in [-1.0, 1.0]:
		add_layer(_paint_wings.bind(side), true).set_meta("turn", 0 if side < 0.0 else 1)
	add_layer(_paint_back_hair, true, true)
	_arm = add_hose([Vector2(-58, -34), Vector2(-90, -8), Vector2(-112, -28), Vector2(-108, -62)], 15.0, 12.0, PLATE, PLATE_SHADE, 1.0)
	_arm.add_pose([Vector2(-58, -34), Vector2(-98, -26), Vector2(-122, -64), Vector2(-108, -108)])
	add_layer(_paint_body, true, true)
	add_layer(_paint_face, true, true)
	_scales_arm = add_hose([Vector2(58, -34), Vector2(88, -10), Vector2(106, -38), Vector2(98, -78)], 15.0, 12.0, PLATE, PLATE_SHADE, 1.0)
	add_layer(_paint_shoulders, true, true)
	add_layer(_paint_front)


func _animate() -> void:
	# It grows slowly by itself and much faster when he is hurt
	var goal := clampf(0.42 + 0.004 * time + 0.12 * anger, 0.0, 0.62) + 0.38 * bruises
	_rot = lerpf(_rot, goal + 0.02 * sin(time * 1.3), 0.03)
	_light = feel_color(LIGHT, WRATH, Color("#A9C6E0"))
	_judge = gag_wave(0.08, 0.92) * (1.0 - 0.75 * sorrow)
	var strike := smoothstep(0.42, 0.52, gag)
	_swing = (smoothstep(0.0, 0.34, gag) * (1.0 - strike) * 0.45 - strike * (1.0 - smoothstep(0.76, 1.0, gag)) * 1.05) * (1.0 - 0.8 * sorrow)
	_arm.sway = 0.03
	_arm.bend = clampf(maxf(feel(0.15, 0.95, -0.3, 0.5), gag_wave(0.0, 0.7)), -0.3, 1.0)
	_scales_arm.sway = 0.03
	for limb: ToonHose in [_arm, _scales_arm]:
		limb.root_shift = body_pose().origin * Vector2(1, 0.8)


## A thin ring of light with a crown of long and short rays. Sorrow dims it, defeat tips it over.
func _paint_halo(c: Node2D) -> void:
	if rise < 0.5:
		return
	var center := head_position() + Vector2(0, -22 + 50.0 * droop)
	var strong := (1.0 - 0.65 * sorrow) * (1.0 - 0.8 * droop)
	c.draw_set_transform(center, 0.5 * droop, Vector2(1.0, lerpf(1.0, 0.42, droop)))
	for k in range(4):
		c.draw_circle(Vector2.ZERO, 58.0 + k * 17.0 + 3.0 * sin(time * 3.0 + k), Color(_light, 0.13 * strong * (1.0 + 0.7 * _judge)))
	for i in range(24):
		var d := Vector2.from_angle(TAU * i / 24.0 + time * 0.10)
		var long: float = [34.0, 12.0, 20.0, 12.0][i % 4] * (0.4 + 0.6 * strong) + 12.0 * _judge * float(i % 2 == 0)
		var side := d.orthogonal() * (4.6 if i % 4 == 0 else 3.2)
		c.draw_colored_polygon(PackedVector2Array([d * 73.0 - side * 1.7, d * (77.0 + long), d * 73.0 + side * 1.7]), INK)
		c.draw_colored_polygon(PackedVector2Array([d * 73.0 - side * 0.8, d * (71.0 + long), d * 73.0 + side * 0.8]), _light.lerp(GOLD, 0.25))
	c.draw_arc(Vector2.ZERO, 70.0, 0.0, TAU, 60, INK, 10.0, true)
	c.draw_arc(Vector2.ZERO, 70.0, 0.0, TAU, 60, GOLD.lerp(_light, 0.55 * strong), 5.4, true)
	if bruises > 0.1: # the ring is broken
		for a: float in [-2.2, -0.7]:
			var d := Vector2.from_angle(a)
			c.draw_line(d * 63.0, d * 78.0 + d.orthogonal() * 6.0, Color(INK, bruises), 4.0, true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_back_hair(c: Node2D) -> void:
	c.draw_set_transform_matrix(Transform2D(0.02 * sin(beat * PI - 0.6), Vector2(0, -140)) * Transform2D(0.0, Vector2(0, 140)))
	paint(c, _back_hair, HAIR_SHADE, HAIR_SHADE.darkened(0.2), 3.8)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Real wings: a bent arm, long flight feathers behind and two rows of small feathers over them.
func _paint_wings(c: Node2D, side: float) -> void:
	var spread := smoothstep(0.55, 1.0, rise) * (1.0 - 0.45 * droop)
	if spread < 0.05:
		return
	for lower: bool in [true, false]: # a small pair behind the great one
		var beat_of := sin(beat * PI * 0.5 - (0.7 if lower else 0.0))
		var turn := 0.05 * beat_of + 0.05 * anger * sin(time * 6.0) - 0.10 * _judge + 0.30 * sorrow * (0.2 if lower else 1.0) + 0.5 * droop
		var size := spread * (0.84 if lower else 1.0)
		var wide := 1.0 if side < 0.0 else 0.70 # the card stands at the edge of the screen
		var on := Transform2D(0.0, Vector2(side * wide, 1), 0.0, Vector2(side * 36, -40 if lower else -44)) * Transform2D(turn + (0.42 if lower else 0.0), Vector2.ONE * size, 0.0, Vector2.ZERO)
		var fan := clampf(1.0 + 0.05 * beat_of + 0.10 * _judge + 0.06 * anger - 0.22 * sorrow - 0.35 * droop, 0.4, 1.2)
		_wing(c, on, fan, side < 0.0, lower)


## One feather from its root. The colour runs from a shaded root to a light tip.
func _feather(c: Node2D, on: Transform2D, root: Vector2, angle: float, long: float, thick: float, tint: float, sick: float, burns: bool) -> void:
	var d := Vector2.from_angle(angle)
	var base := FEATHER_SHADE.lerp(Color("#A9A3B8"), 0.35).lerp(BLIGHT_DEEP, sick)
	var body := FEATHER.darkened(tint + (0.10 if _behind else 0.0)).lerp(BLIGHT, sick)
	var tip := body
	if burns:
		tip = body.lerp(WRATH, 0.85 * anger).lerp(_light, 0.6 * _judge * (1.0 - sick))
	elif sick < 0.5:
		tip = Color.WHITE.lerp(body, 0.4)
	var ring := on * Transform2D(d * long, d.orthogonal() * -thick, root) * _quill
	c.draw_polygon(ring, PackedColorArray([base, base, body, body, tip, tip, tip, tip, tip, body, body, base, base]))
	ring.append(ring[0])
	c.draw_polyline(ring, INK, 2.6)
	if long > 40.0: # the shaft
		c.draw_polyline(on * Transform2D(d * long, d.orthogonal() * -thick, root) * _shaft, Color(BLIGHT_GLOW, 0.8) if sick > 0.5 else Color(FEATHER_SHADE.darkened(0.12), 0.9), 1.5, true)


func _wing(c: Node2D, on: Transform2D, fan: float, spoiled: bool, lower: bool) -> void:
	_behind = lower
	var shoulder := Vector2(0, 0)
	var elbow := Vector2(28, -62)
	var wrist := Vector2(62, -108)
	var finger := Vector2(84, -112)
	var rot := (_rot * 1.75 - (0.25 if lower else 0.62)) if spoiled else -9.0
	# The long flight feathers fan out from the wrist
	for i in range(8):
		var s := i / 7.0
		var root := finger.lerp(wrist, s) + Vector2(0, 4)
		var angle := lerpf(-1.12, 1.20, pow(s, 0.9)) * fan + 0.12 + 0.02 * sin(time * 2.0 + i)
		_feather(c, on, root, angle, lerpf(70.0, 100.0, sin(PI * minf(s * 1.15, 1.0))), 13.0, 0.05 * (i % 2), clampf((rot - 0.75 + 0.35 * s) * 3.0, 0.0, 1.0), true)
	# The feathers of the arm hang from the wrist to the shoulder
	if lower: # the rest is hidden by the great wing
		return
	for i in range(5):
		var s := i / 5.0
		var root := wrist.lerp(elbow, s * 2.0) if s < 0.5 else elbow.lerp(shoulder, s * 2.0 - 1.0)
		var angle := lerpf(1.20, 1.52, s) * lerpf(fan, 1.0, 0.6) + 0.02 * sin(time * 2.0 + i + 9)
		_feather(c, on, root, angle, lerpf(98.0, 40.0, s), 13.5, 0.05 * (i % 2), clampf((rot - 0.40 + 0.40 * s) * 3.0, 0.0, 1.0), true)
	# Two rows of small feathers cover their roots
	for row in range(2):
		var count := 9 if row == 0 else 8
		for i in range(count):
			var s := i / (count - 1.0)
			var root: Vector2
			var angle: float
			if s < 0.35:
				root = finger.lerp(wrist, s / 0.35)
				angle = lerpf(-0.72, 0.95, s / 0.35) * fan + 0.12
			elif s < 0.68:
				root = wrist.lerp(elbow, (s - 0.35) / 0.33)
				angle = lerpf(1.02, 1.28, (s - 0.35) / 0.33)
			else:
				root = elbow.lerp(shoulder, (s - 0.68) / 0.32)
				angle = lerpf(1.28, 1.45, (s - 0.68) / 0.32)
			_feather(c, on, root, angle, (44.0 if row == 0 else 25.0) * lerpf(1.0, 0.72, s), 11.5 if row == 0 else 9.5, 0.0, clampf((rot - 0.62 + 0.62 * s) * 3.0, 0.0, 1.0), false)
	# The arm itself, smooth and round, with a golden band at the bend
	var bone := PackedVector2Array()
	var path := [shoulder + Vector2(0, 4), Vector2(9, -32), elbow, Vector2(43, -93), wrist + Vector2(0, -2), finger + Vector2(4, 2)]
	for i in range(path.size() - 1):
		for k in range(5):
			bone.append((path[i] as Vector2).cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], k / 5.0))
	bone.append(path[-1])
	bone = on * bone
	ribbon(c, bone, 22.0, 15.0, INK)
	ribbon(c, bone, 17.0, 10.0, FEATHER.lerp(BLIGHT, clampf((rot - 0.35) * 2.0, 0.0, 1.0)))
	for i: int in [10, 20]:
		var n := (bone[i + 1] - bone[i - 1]).orthogonal().normalized() * (9.0 if i == 10 else 7.4)
		_gold(c, PackedVector2Array([bone[i] - n, bone[i] + n]), 4.0)


## The outline of the blight: a ragged star around the hole.
func _blight(grow: float) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in range(16):
		var luck := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var long := (0.80 + 0.50 * luck) if i % 2 == 0 else (0.44 + 0.10 * luck)
		ring.append(WOUND + Vector2.from_angle(TAU * i / 16.0 + 0.15) * lerpf(14.0, 84.0, _rot) * long * grow * (1.0 + 0.05 * sin(time * 1.7 + i)))
	return ring


## The part of a plate that the blight has reached.
func _spoil(c: Node2D, plate: PackedVector2Array) -> void:
	for layer: Array in [[1.12, BLIGHT_GLOW.lerp(PLATE, 0.35)], [1.0, BLIGHT]]:
		for part in Geometry2D.intersect_polygons(_blight(layer[0]), plate):
			if not Geometry2D.triangulate_polygon(part).is_empty():
				c.draw_colored_polygon(part, layer[1])


## A crack with a violet glow in it. It becomes longer together with the blight.
func _vein(c: Node2D, path: Array, start: float, width: float = 2.4) -> void:
	var share := clampf((_rot - start) / 0.3, 0.0, 1.0)
	if share <= 0.0:
		return
	var line := PackedVector2Array([path[0]])
	var left := share * (path.size() - 1)
	for i in range(path.size() - 1):
		if left <= 0.0:
			break
		line.append((path[i] as Vector2).lerp(path[i + 1], minf(left, 1.0)))
		left -= 1.0
	ink_line(c, line, width + 2.6, false, BLIGHT_DEEP)
	ink_line(c, line, width * 0.7, false, Color(BLIGHT_GLOW, 0.75 + 0.25 * sin(time * 3.0 + start * 20.0)))


func _gold(c: Node2D, path: PackedVector2Array, width: float = 2.8) -> void:
	c.draw_polyline(path, INK, width + 2.6)
	c.draw_polyline(path, GOLD, width)


## A smooth line through a few points.
func _curve(path: Array, side: float = 1.0) -> PackedVector2Array:
	var key := hash([path, side])
	if _curves.has(key):
		return _curves[key]
	var line := PackedVector2Array()
	for i in range(path.size() - 1):
		for k in range(6):
			line.append((path[i] as Vector2).cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], k / 6.0))
	line.append(path[-1])
	line = Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * line
	_curves[key] = line
	return line


func _paint_body(c: Node2D) -> void:
	# A slim breastplate: white enamel with thin golden lines
	paint(c, _chest, PLATE, PLATE_SHADE, 3.8)
	for side: float in [-1.0, 1.0]:
		c.draw_colored_polygon(_curve([Vector2(3, -2), Vector2(20, 5), Vector2(44, -3), Vector2(42, 3), Vector2(20, 11), Vector2(3, 4)], side), Color(PLATE_SHADE, 0.8))
		_gold(c, _curve([Vector2(42, -41), Vector2(34, -27), Vector2(17, -19), Vector2(0, -6)], side), 2.8)
		_gold(c, _curve([Vector2(0, 2), Vector2(18, 9), Vector2(46, 1)], side), 2.4)
		var scroll := PackedVector2Array() # an engraved curl
		for i in range(15):
			var a := i * 0.42
			scroll.append(Vector2(side * 33, -10) + Vector2(side * cos(a), sin(a)) * (9.0 - i * 0.5))
		c.draw_polyline(scroll, ARMOR, 1.8, true)
	_gold(c, PackedVector2Array([Vector2(0, -8), Vector2(0, HEM)]), 2.8)
	_spoil(c, _chest.points)
	ink_line(c, _chest.points, 3.2, true)

	# A light collar with an open front
	for side: float in [-1.0, 1.0]:
		var collar := PackedVector2Array([Vector2(side * 4, -34), Vector2(side * 20, -40), Vector2(side * 34, -52), Vector2(side * 38, -68), Vector2(side * 27, -58), Vector2(side * 14, -49)])
		inked(c, collar, PLATE if side > 0.0 else PLATE.darkened(0.05), 2.8)
		_gold(c, PackedVector2Array([Vector2(side * 4, -35), Vector2(side * 14, -48), Vector2(side * 27, -57), Vector2(side * 37, -67)]), 2.2)

	# The break: a long crack with bent edges, dark inside
	var pulse := 0.5 + 0.5 * sin(time * 2.6)
	_vein(c, [WOUND + Vector2(-3, -16), Vector2(-24, -36), Vector2(-29, -48), Vector2(-26, -58)], 0.05, 2.2)
	c.draw_colored_polygon(ellipse(WOUND, Vector2(17, 27) * (1.0 + 0.08 * pulse), -0.42), Color(BLIGHT_GLOW, 0.20 + 0.12 * pulse))
	var tilt := Transform2D(-0.42, WOUND)
	var hole := tilt * PackedVector2Array([Vector2(0, -25), Vector2(4, -14), Vector2(10, -9), Vector2(6, -3), Vector2(10, 4), Vector2(4, 10), Vector2(2, 23), Vector2(-3, 11), Vector2(-9, 6), Vector2(-5, 0), Vector2(-9, -8), Vector2(-3, -13)])
	inked(c, hole, BLIGHT_DEEP, 2.8)
	c.draw_colored_polygon(tilt * PackedVector2Array([Vector2(0, -17), Vector2(3.4, -5), Vector2(4.2, 2), Vector2(1, 15), Vector2(-3.6, 3), Vector2(-3, -7)]), BLIGHT_GLOW.lerp(Color.WHITE, 0.15 + 0.25 * pulse))
	if not is_defeated:
		for i in range(3): # dark smoke
			var age := fmod(time * 0.36 + i / 3.0, 1.0)
			c.draw_circle(WOUND + Vector2(-8.0 * age + 6.0 * sin(time * 1.3 + i * 2.1), -10.0 - 40.0 * age), 5.0 * sin(PI * age), Color(BLIGHT.lerp(BLIGHT_GLOW, 0.4), 0.45 * (1.0 - age)))

	# The sun on the chest still shines
	for i in range(12):
		var d := Vector2.from_angle(TAU * i / 12.0 + time * 0.25)
		var long := 14.0 if i % 2 == 0 else 10.0
		inked(c, PackedVector2Array([Vector2(0, -22) + d * 6.0 + d.orthogonal() * 2.6, Vector2(0, -22) + d * long, Vector2(0, -22) + d * 6.0 - d.orthogonal() * 2.6]), _light.lerp(GOLD, 0.4), 1.6)
	inked(c, ellipse(Vector2(0, -22), Vector2(6.6, 6.6)), GOLD, 2.2)
	c.draw_circle(Vector2(0, -22), 3.6, _light.lerp(Color.WHITE, 0.4))


func _paint_face(c: Node2D) -> void:
	paint(c, _face, SKIN, SHADE, 3.8)
	var is_hurt := pain > 0.3 or is_defeated
	# The marble cracks and the light shines through: the angrier he is, the brighter
	var shine := clampf(0.55 + 0.45 * anger + 0.45 * _judge - 0.35 * sorrow, 0.0, 1.0) * (1.0 - 0.8 * droop)
	for crack: Array in [
		[Vector2(-37, -112), Vector2(-29, -100), Vector2(-32, -90), Vector2(-24, -80), Vector2(-26, -70)], [Vector2(-32, -90), Vector2(-38, -84)],
		[Vector2(30, -134), Vector2(25, -126), Vector2(31, -120), Vector2(28, -118)], [Vector2(34, -92), Vector2(27, -86), Vector2(29, -77), Vector2(21, -68)],
	]:
		ink_line(c, PackedVector2Array(crack), 4.4, false, SHADE.darkened(0.45))
		ink_line(c, PackedVector2Array(crack), 2.0, false, Color(_light.lerp(GOLD, 0.2), shine) if (crack[0] as Vector2).x > 0.0 else Color(BLIGHT_GLOW, maxf(shine, 0.6)))
	# The blight climbs over the jaw to one eye
	var climb := smoothstep(0.35, 1.0, _rot)
	var stain := PackedVector2Array()
	for i in range(18):
		stain.append(Vector2(-34, -66) + Vector2.from_angle(TAU * i / 18.0) * lerpf(8.0, 46.0, climb) * (1.1 if i % 2 == 0 else 0.62) * (1.0 + 0.05 * sin(time * 1.9 + i)))
	for part in Geometry2D.intersect_polygons(stain, _face.points):
		if not Geometry2D.triangulate_polygon(part).is_empty(): # the cut can leave a sliver
			c.draw_colored_polygon(part, Color(BLIGHT, 0.85))
	ink_line(c, _face.points, 3.0, true)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(side * 17, -106)
		if is_hurt:
			eye(c, at, Vector2(11, 11), side, SHADE)
			continue
		c.draw_colored_polygon(ellipse(at + Vector2(side * 1, -2), Vector2(16.5, 14.5), side * 0.2), Color(SHADE.darkened(0.35), 0.55))
		var form := feel_line( # narrow and slanting, without pupils
			[Vector2(-12, 3), Vector2(-4, -4), Vector2(8, -8), Vector2(15, -8), Vector2(10, 1), Vector2(1, 5), Vector2(-7, 5)],
			[Vector2(-13, 6), Vector2(-5, -3), Vector2(8, -10), Vector2(17, -13), Vector2(11, 0), Vector2(1, 6), Vector2(-7, 7)],
			[Vector2(-11, -5), Vector2(-2, -6), Vector2(8, -2), Vector2(13, 3), Vector2(7, 5), Vector2(-1, 5), Vector2(-8, 1)],
			[Vector2(-12, 4), Vector2(-6, -4), Vector2(2, -7), Vector2(10, -4), Vector2(14, 3), Vector2(4, 0), Vector2(-5, 1)]
		)
		var ring := shape(Array(Transform2D(0.0, Vector2(side * 1.04, maxf(0.16, 1.0 - _blink) * 1.28), 0.0, at + Vector2(0, 1.5)) * form), Vector2.ZERO).points
		c.draw_circle(at, 16.0 + 7.0 * _judge, Color(_light, 0.30 + 0.25 * _judge + 0.05 * sin(time * 8.0)))
		inked(c, ring, Color.WHITE.lerp(_light, 0.25 + 0.55 * anger).lerp(Color("#D9A2FF"), smoothstep(0.55, 0.9, _rot) if side < 0.0 else 0.0), 2.8)
		# Light trails from the corners of the eyes
		var trail := maxf(_judge, 0.7 * anger)
		if trail > 0.05:
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(side * 11, -9), at + Vector2(side * (30 + 16 * trail), -20 - 8 * trail + 2.0 * sin(time * 13.0)), at + Vector2(side * 12, 0)]), Color(_light.lerp(Color.WHITE, 0.4), 0.8 * trail))
		var calm := [Vector2(3, -118), Vector2(16, -127), Vector2(34, -133)]
		var brow := Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO) * feel_line(calm, [Vector2(1, -113), Vector2(15, -125), Vector2(36, -139)], [Vector2(6, -130), Vector2(18, -127), Vector2(33, -118)], calm)
		ink_line(c, brow, 7.6)
		ink_line(c, brow, 3.4, false, HAIR_SHADE)
		tear(c, Vector2(side * 20, -92), 0.25 + side * 0.25)
	ink_line(c, PackedVector2Array([Vector2(-2, -108), Vector2(1, -96), Vector2(4, -87), Vector2(-3, -84)]), 2.4, false, SHADE.darkened(0.4))
	var gape := maxf(0.0, feel(0.0, 11.0, 0.0, 9.0) + 13.0 * _judge + 10.0 * pain + 12.0 * ha())
	if gape < 3.0 and not is_defeated: # tight lips
		ink_line(c, feel_line([Vector2(-13, -67), Vector2(-4, -70), Vector2(4, -70), Vector2(13, -67)], [Vector2(-13, -66), Vector2(-4, -71), Vector2(4, -71), Vector2(13, -66)], [Vector2(-11, -63), Vector2(-4, -69), Vector2(4, -69), Vector2(11, -63)], [Vector2(-13, -72), Vector2(-4, -67), Vector2(4, -67), Vector2(13, -72)]), 3.4)
		ink_line(c, PackedVector2Array([Vector2(-5, -61), Vector2(5, -61)]), 2.0, false, SHADE.darkened(0.2))
	else:
		mouth(c, Vector2(0, -73.0 - 2.0 * _judge), feel(13.0, 15.0, 12.0, 16.0), feel(-3.0, -5.0, -5.0, 6.0), gape, 9.0, 5)
		if shine > 0.4 and gape > 9.0 and not is_defeated: # light in the throat
			c.draw_colored_polygon(ellipse(Vector2(0, -71.0 + gape * 0.55), Vector2(8, gape * 0.26)), Color(_light, 0.85 * maxf(_judge, anger)))
	paint(c, _fringe, HAIR, HAIR_SHADE, 3.6)
	for strand: Array in [
		[Vector2(-10, -152), Vector2(-28, -148), Vector2(-42, -132), Vector2(-46, -112)], [Vector2(10, -152), Vector2(28, -148), Vector2(42, -132), Vector2(47, -112)],
		[Vector2(-4, -162), Vector2(-24, -160), Vector2(-42, -146)], [Vector2(6, -162), Vector2(24, -160), Vector2(42, -146)], [Vector2(-46, -96), Vector2(-50, -84), Vector2(-46, -72)], [Vector2(46, -96), Vector2(50, -84), Vector2(46, -72)],
		[Vector2(-20, -166), Vector2(-40, -156), Vector2(-52, -136), Vector2(-53, -116)], [Vector2(20, -166), Vector2(40, -156), Vector2(52, -136), Vector2(53, -116)], [Vector2(-41, -106), Vector2(-46, -98), Vector2(-52, -92)], [Vector2(41, -106), Vector2(46, -98), Vector2(52, -92)],
	]:
		ink_line(c, PackedVector2Array(strand), 2.4, false, HAIR_SHADE)
	# A crown of three flames
	for flame_def: Array in [[-25.0, -165.0, 15.0], [25.0, -165.0, 15.0], [0.0, -172.0, 22.0]]:
		var root := Vector2(flame_def[0], flame_def[1])
		var tall: float = float(flame_def[2]) * (1.0 + 0.5 * _judge + 0.4 * anger - 0.5 * sorrow)
		var lean := sin(time * 7.0 + root.x) * 3.0
		for k in range(2):
			var s := 1.0 - 0.42 * k
			var tongue := shape([root + Vector2(-8 * s, 3), root + Vector2(-9 * s, -tall * 0.45 * s), root + Vector2(lean, -tall * 1.55 * s), root + Vector2(9 * s, -tall * 0.45 * s), root + Vector2(8 * s, 3)], Vector2.ZERO).points
			if k == 0:
				inked(c, tongue, _light.lerp(Color("#F28A2E"), 0.55), 2.8)
			else:
				c.draw_colored_polygon(tongue, _light.lerp(Color.WHITE, 0.4))
	inked(c, PackedVector2Array([Vector2(-45, -146), Vector2(-24, -161), Vector2(0, -167), Vector2(24, -161), Vector2(45, -146), Vector2(43, -138), Vector2(22, -152), Vector2(0, -157), Vector2(-22, -152), Vector2(-43, -138)]), GOLD, 2.8)
	inked(c, PackedVector2Array([Vector2(0, -171), Vector2(6, -161), Vector2(0, -150), Vector2(-6, -161)]), _light, 2.4)
	plaster(c, Vector2(33, -156), 0.3)


func _bolt(c: Node2D, from: Vector2, to: Vector2, seed_nr: float, strength: float) -> void:
	var points := PackedVector2Array([from])
	for i in range(1, 7):
		var s := i / 7.0
		points.append(from.lerp(to, s) + Vector2(sin(seed_nr * 7.3 + i * 2.7 + floorf(time * 18.0)) * 17.0, 0))
	points.append(to)
	c.draw_polyline(points, Color(_light, 0.40 * strength), 17.0, true)
	c.draw_polyline(points, INK, 8.0, true)
	c.draw_polyline(points, Color.WHITE.lerp(_light, 0.3), 4.2, true)
	c.draw_circle(to, 19.0 * strength, Color(_light, 0.5))
	inked(c, star(to, 15.0 * strength, seed_nr + time * 6.0, 7, 0.45), Color.WHITE.lerp(_light, 0.3), 2.2)


## Thin plates with a small golden wing. They cover the roots of the arms.
func _paint_shoulders(c: Node2D) -> void:
	for side: float in [-1.0, 1.0]:
		var flip := Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO)
		var sick := smoothstep(0.46, 0.64, _rot) if side < 0.0 else 0.0
		c.draw_set_transform_matrix(flip)
		paint(c, _pauldron, PLATE.lerp(BLIGHT, sick), PLATE_SHADE.lerp(BLIGHT_DEEP, sick), 3.4)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		_gold(c, _curve([Vector2(50, -31), Vector2(68, -27), Vector2(84, -18)], side), 2.8)
		for k in range(3):
			inked(c, flip * (_plumes[k] as PackedVector2Array), GOLD.lightened(0.10 * (2 - k)), 2.0)
		inked(c, flip * ellipse(Vector2(54, -48), Vector2(4.4, 4.4)), _light.lerp(Color.WHITE, 0.3).lerp(BLIGHT_GLOW, sick), 2.0)


func _paint_front(c: Node2D) -> void:
	var size := smoothstep(0.15, 0.6, _arm.reach)
	if gag > 0.50 and gag < 0.80 and _judge > 0.2 and not mat_needed: # lightning over the table
		for i in range(3):
			var s := clampf((gag - 0.50 - i * 0.05) / 0.16, 0.0, 1.0)
			if s > 0.0 and s < 1.0:
				_bolt(c, Vector2(-190.0 - i * 88.0, -330), Vector2(-206.0 - i * 84.0, -96.0 + (i % 2) * 54.0), i + 1.0, sin(PI * s))
	for limb: ToonHose in [_arm, _scales_arm]: # plates on the arms
		if limb.reach < 0.5:
			continue
		if limb == _arm: # the blight runs down the sword arm
			var sick := smoothstep(0.62, 0.85, _rot) # it stops at the golden elbow
			if sick > 0.0:
				var stain := PackedVector2Array()
				for i in range(8, 20):
					stain.append(limb.point(i))
				ribbon(c, stain, limb.width_at(8), limb.width_at(19), Color(BLIGHT, sick))
		var elbow := limb.point(19) # a small pointed plate on the elbow
		var way := limb.normal(19)
		inked(c, PackedVector2Array([elbow + way * 11.0, elbow + way.orthogonal() * 7.5, elbow - way * 11.0, elbow - way.orthogonal() * 7.5]), GOLD, 2.4)
		inked(c, ellipse(elbow, Vector2(4, 4)), PLATE, 1.8)
		var cuff := PackedVector2Array() # a slim vambrace that opens towards the hand
		for i in range(26, 38):
			cuff.append(limb.point(i))
		ribbon(c, cuff, 22.0, 31.0, INK)
		ribbon(c, cuff, 17.0, 26.0, PLATE)
		c.draw_line(limb.point(28) - limb.normal(28) * 4.0, limb.point(36) - limb.normal(36) * 6.0, PLATE_SHADE, 4.0, true)
		for band: Array in [[26, 9.5], [36, 14.0]]:
			_gold(c, PackedVector2Array([limb.point(band[0]) - limb.normal(band[0]) * float(band[1]), limb.point(band[0]) + limb.normal(band[0]) * float(band[1])]), 3.0)
		c.draw_polyline(PackedVector2Array([limb.point(28), limb.point(31) + limb.normal(31) * 3.0, limb.point(34)]), ARMOR, 1.8, true)
	if size > 0.05:
		var fist := _arm.tip()
		var angle := feel(-0.18, -0.04, -1.5, -0.10) + 0.05 * sin(beat * PI) + _swing - 0.35 * pain
		var hold := Transform2D(angle, Vector2.ONE * size, 0.0, fist * Vector2(18, 0))
		c.draw_set_transform_matrix(hold)
		var burn := maxf(0.35 + 0.65 * _judge, anger) * (1.0 - 0.75 * sorrow)
		if burn > 0.12: # the blade is on fire
			for k in range(3):
				var ring: Array[Vector2] = []
				for i in range(8):
					var s := i / 7.0
					ring.append(Vector2(-(13.0 - 4.0 * k) * (1.0 - 0.55 * s) - 6.0 * absf(sin(time * 9.0 + i * 1.9 + k)) * burn, -18.0 - 112.0 * s))
				ring.append(Vector2(sin(time * 12.0) * 5.0, -150.0 - 16.0 * burn + 10.0 * k))
				for i in range(7, -1, -1):
					var s := i / 7.0
					ring.append(Vector2((13.0 - 4.0 * k) * (1.0 - 0.55 * s) + 6.0 * absf(sin(time * 9.0 + i * 2.3 + k)) * burn, -18.0 - 112.0 * s))
				c.draw_colored_polygon(PackedVector2Array(ring), Color([Color("#E2562A"), Color("#FBA63A"), LIGHT][k], 0.9 * burn))
		inked(c, PackedVector2Array([Vector2(-8, -16), Vector2(-7, -108), Vector2(0, -132), Vector2(7, -108), Vector2(8, -16)]), STEEL, 3.2)
		c.draw_colored_polygon(PackedVector2Array([Vector2(0, -18), Vector2(0, -128), Vector2(5.6, -107), Vector2(6.4, -18)]), Color("#B8C6D2"))
		inked(c, PackedVector2Array([Vector2(-5, 20), Vector2(-4, -14), Vector2(4, -14), Vector2(5, 20)]), ARMOR_SHADE, 2.8)
		for side: float in [-1.0, 1.0]: # a crossguard of two wings
			inked(c, PackedVector2Array([Vector2(0, -12), Vector2(side * 12, -23), Vector2(side * 32, -30), Vector2(side * 25, -20), Vector2(side * 28, -14), Vector2(side * 14, -10), Vector2(0, -7)]), GOLD, 2.8)
		inked(c, ellipse(Vector2(0, 23), Vector2(7, 7)), _light, 2.6)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		hand(c, fist, "grip", PLATE, size * 1.12, 1.0)
	size = smoothstep(0.15, 0.6, _scales_arm.reach)
	if size < 0.05:
		return
	var palm := _scales_arm.tip() # the scales of justice are never level
	var top := palm * Vector2(20, 0) + Vector2(0, 6)
	var lean := 0.22 * sin(time * 1.6) + 0.35 * _judge + 0.3 * anger
	var beam := Vector2.RIGHT.rotated(lean) * 25.0 * size
	for side: float in [-1.0, 1.0]:
		var hook := top + Vector2(0, 7) + beam * side
		var plate := hook + Vector2(0, 27.0 * size)
		for dx: float in [-11.0, 11.0]:
			c.draw_line(hook, plate + Vector2(dx * size, 0), INK, 2.4, true)
		inked(c, shape([plate + Vector2(-14, -1) * size, plate + Vector2(14, -1) * size, plate + Vector2(9, 8) * size, plate + Vector2(-9, 8) * size], Vector2.ZERO).points, GOLD, 2.6)
		if side < 0.0:
			inked(c, ellipse(plate + Vector2(0, -6) * size, Vector2(6, 6) * size), _light, 2.0)
	c.draw_line(top + Vector2(0, 7) - beam, top + Vector2(0, 7) + beam, INK, 8.0, true)
	c.draw_line(top + Vector2(0, 7) - beam, top + Vector2(0, 7) + beam, GOLD, 3.8, true)
	hand(c, palm, "grip", PLATE, size * 1.12, -1.0)
