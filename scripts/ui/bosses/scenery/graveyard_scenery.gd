extends BossScenery
## Ghost: an old graveyard under a full moon, with an open grave.

func _init() -> void:
	wood_tint = Color(0.50, 0.56, 0.72)
	felt_tint = Color(0.48, 0.60, 0.80)
	dust_color = Color(0.62, 0.85, 1.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, GROUND), Color("#1C2A4C"), Color("#5A6C96"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in range(70):
		c.draw_circle(Vector2(rng.randf() * 1152.0, rng.randf() * 330.0), rng.randf_range(0.6, 1.6), Color(1, 1, 0.9, rng.randf_range(0.3, 0.8)))
	glow(c, Vector2(1086, 300), 120.0, Color(0.9, 0.93, 0.8, 0.45))
	c.draw_circle(Vector2(1086, 300), 36.0, Color("#F1ECCB"))
	for crater: Vector3 in [Vector3(1074, 290, 7), Vector3(1098, 306, 9), Vector3(1080, 316, 4)]:
		c.draw_circle(Vector2(crater.x, crater.y), crater.z, Color("#D9D3AE"))
	# Hills and a chapel.
	blob(c, [Vector2(-40, 380), Vector2(150, 350), Vector2(330, 372), Vector2(800, 366), Vector2(930, 346), Vector2(1060, 372), Vector2(1200, 356), Vector2(1200, 470), Vector2(-40, 470)], Color("#33446A"))
	fill(c, [Vector2(938, 362), Vector2(938, 322), Vector2(952, 304), Vector2(966, 322), Vector2(966, 362)], Color("#26355A"))
	fill(c, [Vector2(945, 312), Vector2(952, 278), Vector2(959, 312)], Color("#26355A"))
	stroke(c, [Vector2(952, 280), Vector2(952, 268)], 2.4, Color("#26355A"))
	stroke(c, [Vector2(947, 273), Vector2(957, 273)], 2.4, Color("#26355A"))
	box(c, 949, 330, 6, 11, Color("#F0C35E"))
	# A bare crooked tree.
	var bark := Color("#1B2440")
	fill(c, [Vector2(836, 424), Vector2(848, 380), Vector2(842, 330), Vector2(856, 326), Vector2(862, 380), Vector2(874, 424)], bark)
	for branch: Array in [
		[Vector2(850, 336), Vector2(836, 300), Vector2(842, 270), Vector2(832, 246)], [Vector2(842, 290), Vector2(822, 276)],
		[Vector2(852, 334), Vector2(872, 296), Vector2(868, 262), Vector2(880, 240)], [Vector2(870, 290), Vector2(896, 280), Vector2(914, 288)], [Vector2(869, 268), Vector2(856, 250)],
	]:
		stroke(c, branch, 6.0, bark)
	# The iron fence.
	for x in range(-6, 1160, 17):
		stroke(c, [Vector2(x, 414), Vector2(x, 366)], 2.6, Color("#202B4A"))
		fill(c, [Vector2(x - 4, 368), Vector2(x, 356), Vector2(x + 4, 368)], Color("#202B4A"))
	for y: float in [376.0, 404.0]:
		stroke(c, [Vector2(0, y), Vector2(1152, y)], 2.6, Color("#202B4A"))
	# Grass.
	blob(c, [Vector2(-40, 424), Vector2(300, 412), Vector2(840, 414), Vector2(1200, 408), Vector2(1200, 700), Vector2(-40, 700)], Color("#3A5560"))
	blob(c, [Vector2(-40, 590), Vector2(300, 580), Vector2(800, 596), Vector2(1200, 584), Vector2(1200, 720), Vector2(-40, 720)], Color("#2C434F"))
	_stone(c, Vector2(866, 420), 1.0, "R.I.P.", -0.05)
	_cross(c, Vector2(1120, 418), 1.0)
	_stone(c, Vector2(1040, 408), 0.55, "", 0.08)
	_stone(c, Vector2(300, 600), 0.8, "", 0.06)
	# The open grave with a heap of soil and a spade.
	blob(c, [Vector2(894, 416), Vector2(912, 396), Vector2(934, 400), Vector2(952, 418)], Color("#5B4636"))
	oval(c, Vector2(924, 424), Vector2(42, 8), Color("#141A2A"))
	stroke(c, [Vector2(924, 398), Vector2(934, 354)], 4.0, Color("#8A6A44"))
	stroke(c, [Vector2(928, 353), Vector2(941, 356)], 4.0, Color("#8A6A44"))


func _stone(c: CanvasItem, at: Vector2, size: float, text: String, tilt: float) -> void:
	c.draw_set_transform(at, tilt, Vector2.ONE * size)
	var body: Array = [Vector2(-25, 4), Vector2(-25, -44)]
	for i in range(9):
		body.append(Vector2(0, -44) + Vector2.from_angle(PI + PI * i / 8.0) * Vector2(25, 24))
	body.append(Vector2(25, 4))
	var side: Array = []
	for p: Vector2 in body:
		side.append(p + Vector2(6, -2))
	fill(c, side, Color("#4F5B73"))
	fill(c, body, Color("#8E9BB0"))
	stroke(c, [Vector2(-14, -8), Vector2(-6, -16), Vector2(-9, -24)], 1.8, Color("#5F6B82"))
	oval(c, Vector2(-14, 2), Vector2(15, 5), Color("#4E7364"))
	if text != "":
		c.draw_string(VintageTheme.PIXEL_BOLD, Vector2(-22, -38), text, HORIZONTAL_ALIGNMENT_CENTER, 44, 12, Color("#3C4760"))
	c.draw_set_transform(Vector2.ZERO)


func _cross(c: CanvasItem, at: Vector2, size: float) -> void:
	c.draw_set_transform(at, 0.09, Vector2.ONE * size)
	for shift: Array in [[4.0, "#4F5B73"], [0.0, "#8E9BB0"]]:
		box(c, -6 + shift[0], -66, 12, 70, Color(String(shift[1])))
		box(c, -22 + shift[0], -50, 44, 12, Color(String(shift[1])))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#24345C"), Color("#5A6C96"))
	glow(c, Vector2(34, 26), 50.0, Color(0.9, 0.93, 0.8, 0.5))
	c.draw_circle(Vector2(34, 26), 14.0, Color("#F1ECCB"))
	blob(c, [Vector2(-20, 74), Vector2(60, 64), Vector2(150, 70), Vector2(240, 62), Vector2(240, 120), Vector2(-20, 120)], Color("#3A5560"))
	_cross(c, Vector2(24, 84), 0.7)
	_stone(c, Vector2(188, 84), 0.72, "", 0.05)


func paint_live(c: CanvasItem, time: float) -> void:
	for i in range(7): # fog
		var x := fmod(time * (7.0 + i % 3 * 3.0) + i * 210.0, 1500.0) - 180.0
		c.draw_set_transform(Vector2(x, 416 + (i % 3) * 14.0), 0.0, Vector2(1.0, 0.18))
		glow(c, Vector2.ZERO, 170.0, Color(0.78, 0.88, 1.0, 0.34))
	c.draw_set_transform(Vector2.ZERO)
	for i in range(3): # will-o'-the-wisps
		var at := Vector2(900 + i * 88 + sin(time * 0.7 + i * 2.0) * 26.0, 352 + sin(time * 1.1 + i * 1.7) * 20.0)
		glow(c, at, 22.0 + 3.0 * sin(time * 5.0 + i), Color(0.55, 0.95, 1.0, 0.75))
		c.draw_circle(at, 2.8, Color(0.9, 1.0, 1.0))
	for i in range(2): # bats
		var at := Vector2(1010 + cos(time * 0.55 + i * 2.6) * 96.0, 286 + sin(time * 1.1 + i * 2.6) * 22.0)
		var flap := sin(time * 13.0 + i) * 6.0
		for side: float in [-1.0, 1.0]: # each wing on its own: a folded outline would cross itself
			fill(c, [at + Vector2(0, -2), at + Vector2(side * 8, -4 - flap), at + Vector2(side * 17, -1 - flap * 0.4), at + Vector2(side * 8, 3 - flap * 0.5), at + Vector2(0, 3)], Color("#141B33"))
		oval(c, at, Vector2(3.4, 5.0), Color("#141B33"))
