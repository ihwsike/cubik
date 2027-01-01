extends ToonBoss
## A bluish ghost in a bowler hat. It never touches the window sill, and its
## iron ball swings on a short chain over the edge of the card. Signature move: BOO!
## Angry, it turns into a real horror: hollow burning eyes, fangs, claws and a cold flame.

const SKIN := Color("#BFDDF0")
const SHADE := Color("#86B2D6")
const PALE := Color("#EAF6FB")
const HAT := Color("#2E3F63")
const HAT_SHADE := Color("#1D2844")
const IRON := Color("#5C6470")
const IRON_SHADE := Color("#3B414B")
const BAND := Color("#C4493D")

var _hat := shape([Vector2(-32, -4), Vector2(-33, -26), Vector2(-20, -44), Vector2(6, -47), Vector2(28, -36), Vector2(33, -14), Vector2(32, -2), Vector2(0, 3)], Vector2(-7, -5))
var _brim := shape([Vector2(-48, -6), Vector2(-38, 3), Vector2(0, 8), Vector2(38, 3), Vector2(48, -6), Vector2(34, -4), Vector2(0, 0), Vector2(-34, -4)], Vector2(-2, -4))
var _arm: ToonHose
var _other_arm: ToonHose
var _chain: ToonHose
var _skin := SKIN
var _shade := SHADE
var _boo := 0.0


func make_scenery() -> BossScenery:
	return preload("res://scripts/ui/bosses/scenery/graveyard_scenery.gd").new()


func _build() -> void:
	head_center = Vector2(0, -118)
	head_radius = 64.0
	gag_duration = 1.5
	_chain = add_hose([Vector2(-34, -30), Vector2(-78, -10), Vector2(-122, -20), Vector2(-146, 6), Vector2(-148, 46)], 2.0, 2.0, Color.TRANSPARENT, Color.TRANSPARENT, 1.0)
	_chain.modulate.a = 0.0 # only its shape is used: the links are painted on it
	add_layer(_paint_aura)
	add_layer(_paint_chain)
	_arm = add_hose([Vector2(-48, -80), Vector2(-82, -56), Vector2(-108, -84), Vector2(-104, -122)], 17.0, 13.0, SKIN, SHADE, 1.0)
	_arm.add_pose([Vector2(-48, -80), Vector2(-84, -86), Vector2(-112, -124), Vector2(-112, -166)])
	_other_arm = add_hose([Vector2(48, -80), Vector2(82, -56), Vector2(108, -84), Vector2(104, -122)], 17.0, 13.0, SKIN, SHADE, 1.0)
	_other_arm.add_pose([Vector2(48, -80), Vector2(84, -86), Vector2(112, -124), Vector2(112, -166)])
	add_layer(_paint_body, true, true)
	add_layer(_paint_hands)


## Floats in a slow figure of eight on top of the usual bounce.
func _float() -> Vector2:
	return Vector2(sin(time * 1.3) * 9.0, sin(time * 2.6) * 7.0 - 4.0) * lerpf(1.0, 0.2, droop)


func _animate() -> void:
	_boo = gag_wave(0.15, 0.85) * (1.0 - 0.7 * sorrow)
	_skin = feel_color(SKIN, Color("#8295BE"), Color("#B9CBD8"))
	_shade = feel_color(SHADE, Color("#45527F"), Color("#8AA3B8"))
	for limb: ToonHose in [_arm, _other_arm]:
		limb.repaint(_skin, _shade)
	for limb: ToonHose in [_arm, _other_arm]:
		limb.root_shift = _float() + body_pose().origin
	_arm.sway = 0.1
	_arm.bend = clampf(maxf(_boo, feel(0.0, 0.95, -0.25, 0.5)), -0.25, 1.0)
	_other_arm.sway = 0.1
	_other_arm.bend = _arm.bend
	_chain.sway = 0.22
	_chain.speed = 2.2
	_chain.root_shift = _float() + body_pose().origin
	# After the "boo" it fades and comes back.
	_picture.self_modulate = Color.WHITE * (0.94 - 0.55 * gag_wave(0.72, 1.0)) # all channels: see ToonBoss._ready()


## A cold flame around the angry ghost.
func _paint_aura(c: Node2D) -> void:
	if anger < 0.05 or is_defeated:
		return
	var center := _float() + body_pose().origin + Vector2(0, -98)
	for k in range(3):
		var ring: Array[Vector2] = []
		for i in range(22):
			var a := TAU * i / 22.0
			var lick := (15.0 + 9.0 * sin(time * 9.0 + i * 2.4 + k)) if i % 2 == 0 else 0.0
			var up := maxf(0.0, -sin(a))
			ring.append(center + Vector2(cos(a) * (74.0 + lick * 0.6), sin(a) * (92.0 + lick * (1.0 + 1.2 * up))) * (1.12 - 0.13 * k) * lerpf(0.7, 1.0, anger))
		c.draw_colored_polygon(shape(ring, Vector2.ZERO).points, Color([Color("#2E6FD0"), Color("#3FC0FF"), Color("#B6F5FF")][k], 0.55 * anger))


## A hollow slanting eye with a burning point deep inside.
func _hollow_eye(c: Node2D, side: float) -> void:
	var at := Vector2(side * 21, -126)
	var hole := shape([
		at + Vector2(-side * 17, 2), at + Vector2(-side * 6, -10), at + Vector2(side * 10, -26), at + Vector2(side * 21, -29),
		at + Vector2(side * 21, -6), at + Vector2(side * 10, 17), at + Vector2(-side * 6, 19),
	], Vector2.ZERO).points
	inked(c, hole, Color("#0E0A1C"), 3.4)
	var ember := at + Vector2(side * 3, -1) + look * Vector2(6, 5)
	for ring: Array in [[13.0, 0.25], [9.0, 0.4], [6.0, 0.7]]:
		c.draw_circle(ember, ring[0] + sin(time * 14.0 + side) * 1.2, Color(1.0, 0.30, 0.16, ring[1]))
	c.draw_circle(ember, 3.0, Color("#FFF3B8"))


## A crooked maw full of fangs.
func _maw(c: Node2D, at: Vector2, half: float, gape: float) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var steps := 12
	for i in range(steps + 1):
		var x := lerpf(-1.0, 1.0, float(i) / steps)
		var arch := sqrt(maxf(0.0, 1.0 - x * x))
		top.append(at + Vector2(x * half, -gape * 0.35 * arch + 5.0 * x * x))
		bottom.append(at + Vector2(x * half, gape * 0.75 * arch + 5.0 * x * x))
	var ring := top.duplicate()
	for i in range(steps - 1, 0, -1):
		ring.append(bottom[i])
	c.draw_colored_polygon(ring, Color("#160B22"))
	for i in range(1, steps - 1, 2):
		var long := gape * (0.42 if i in [3, 7] else 0.28)
		inked(c, PackedVector2Array([top[i], top[i + 2] if i + 2 <= steps else top[steps], (top[i] + top[mini(i + 2, steps)]) * 0.5 + Vector2(0, long)]), CREAM, 1.6)
	for i in range(2, steps - 2, 2):
		inked(c, PackedVector2Array([bottom[i], bottom[i + 2], (bottom[i] + bottom[i + 2]) * 0.5 - Vector2(0, gape * 0.26)]), CREAM, 1.6)
	ink_line(c, ring, 3.6, true)


func _paint_chain(c: Node2D) -> void:
	if _chain.reach < 0.1:
		return
	for i in range(1, ToonHose.SEGMENTS, 3):
		var at := _chain.point(i)
		var angle := (_chain.point(i + 1) - _chain.point(i - 1)).angle()
		var link := ellipse(at, Vector2(8.0, 4.8 if i % 6 == 1 else 2.6), angle)
		link.append(link[0])
		c.draw_polyline(link, INK, 6.0)
		c.draw_polyline(link, IRON.lightened(0.25), 2.4)
	var ball := _chain.tip() * Vector2(14, 0)
	var size := smoothstep(0.1, 0.4, _chain.reach)
	if size < 0.05:
		return
	paint(c, shape(Array(ellipse(ball, Vector2(17, 17) * size)), Vector2(-5, -5), false), IRON, IRON_SHADE, 3.8)
	glint(c, ball + Vector2(-6, -7) * size, Vector2(4.5, 2.6) * size)


func _paint_body(c: Node2D) -> void:
	var boo := _boo
	var is_horror := anger > 0.45 and pain < 0.3 and not is_defeated
	var grow := 1.0 + 0.16 * boo + 0.12 * anger
	c.draw_set_transform(_float() + Vector2(0, -100) * (1.0 - grow), 0.0, Vector2.ONE * grow)
	# The sheet: a dome with a hem that flutters.
	var ring: Array[Vector2] = [Vector2(-54, -70), Vector2(-60, -110), Vector2(-52, -148), Vector2(-28, -172), Vector2(0, -178), Vector2(28, -172), Vector2(52, -148), Vector2(60, -110), Vector2(54, -70)]
	for i in range(9):
		var x := 58.0 - i * 14.5
		var flutter := sin(time * 6.5 - i * 0.9) * 4.0
		ring.append(Vector2(x + flutter * 0.6, (-14.0 + 12.0 * anger if i % 2 == 0 else -36.0 - 12.0 * anger) + flutter * (1.0 + anger) - absf(x) * 0.12))
	paint(c, shape(ring, Vector2(-9, -6)), _skin, _shade, 4.2)
	c.draw_colored_polygon(ellipse(Vector2(-34, -146), Vector2(13, 6), -0.8), PALE.lerp(_skin, 0.7 * anger))
	if bruises > 0.1: # a patch on the sheet
		var patch := Transform2D(0.2, Vector2.ONE * bruises, 0.0, Vector2(33, -66)) * PackedVector2Array([Vector2(-13, -11), Vector2(13, -11), Vector2(13, 11), Vector2(-13, 11)])
		inked(c, patch, Color("#C9B2A0"), 2.4)
		for i in range(4):
			for s: float in [0.25, 0.75]:
				var on := patch[i].lerp(patch[(i + 1) % 4], s)
				var out := (patch[(i + 1) % 4] - patch[i]).orthogonal().normalized() * 4.0
				ink_line(c, PackedVector2Array([on - out, on + out]), 1.8)
	for side: float in [-1.0, 1.0]:
		c.draw_colored_polygon(ellipse(Vector2(side * 41, -98), Vector2(9, 6)), Color("#F0A6A0", 0.7 * (1.0 - anger)))
		if is_horror:
			_hollow_eye(c, side)
			continue
		eye(c, Vector2(side * 19, -128), Vector2(14.5, 22 + 4.0 * boo), side, _shade, 0.0, 0.0)
		var brow := [Vector2(9, -157), Vector2(20, -161), Vector2(31, -155)]
		ink_line(c, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2(0, -7.5 * boo)) * feel_line(brow, brow, [Vector2(7, -161), Vector2(20, -155), Vector2(33, -145)], brow), 3.8)
		tear(c, Vector2(side * 23, -102), 0.25 + side * 0.25, 60.0)
	if is_horror:
		_maw(c, Vector2(0, -84), 34.0 + 6.0 * boo, 27.0 + 20.0 * boo + 3.0 * sin(time * 6.0))
	else:
		var gape := maxf(0.0, feel(16.0, 16.0, 0.0, 18.0) + 26.0 * boo + 12.0 * pain + 20.0 * ha())
		mouth(c, Vector2(0, -98 + 2.0 * boo + 12.0 * sorrow), feel(26.0, 26.0, 18.0, 28.0) + 6.0 * boo, feel(9.0, 9.0, -9.0 + 1.5 * sin(time * 9.0), 9.0), gape, 5.0)
	# Bow tie.
	for side: float in [-1.0, 1.0]:
		inked(c, PackedVector2Array([Vector2(0, -52 + 9.0 * boo), Vector2(side * 19, -61 + 9.0 * boo), Vector2(side * 18, -42 + 9.0 * boo)]), BAND, 2.8)
	inked(c, ellipse(Vector2(0, -52 + 9.0 * boo), Vector2(5, 5)), BAND.darkened(0.3), 2.4)
	# The bowler hops off the head for a moment.
	var hop := -4.0 * absf(sin((beat - 0.22) * PI)) - 24.0 * gag_wave(0.15, 0.6) * (1.0 - sorrow) - 22.0 * pain - 10.0 * anger
	c.draw_set_transform(_float() + Vector2(4, -170 - 12.0 * boo + hop), 0.10 + sin(time * 2.6) * 0.05 + 0.3 * boo - 0.24 * anger + 0.16 * bruises, Vector2.ONE)
	paint(c, _hat, HAT, HAT_SHADE, 3.8)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-32, -12), Vector2(32, -10), Vector2(32, -3), Vector2(0, 2), Vector2(-32, -4)]), BAND)
	paint(c, _brim, HAT, HAT_SHADE, 3.6)
	glint(c, Vector2(-15, -33), Vector2(6, 2.6), -0.6)
	plaster(c, Vector2(13, -28), 0.2)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_hands(c: Node2D) -> void:
	for limb: ToonHose in [_arm, _other_arm]:
		var size := smoothstep(0.15, 0.5, limb.reach)
		if size > 0.05:
			var flip := 1.0 if limb == _arm else -1.0
			if anger > 0.45 and not is_defeated: # the gloves are off
				hand(c, limb.tip(), "open", _skin, size * 1.35, flip, Color("#E9F6FF"))
			else:
				hand(c, limb.tip(), "open", GLOVE, size * 1.15, flip)
