extends BossScenery
## Mermaid: her reef on a moonlit night, with the wrecks of the ships that came to listen.

func _init() -> void:
	wood_tint = Color(0.50, 0.66, 0.74)
	felt_tint = Color(0.44, 0.74, 0.78)
	dust_color = Color(0.80, 1.0, 0.98)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 300), Color("#14203F"), Color("#3E6E8E"))
	wash(c, Rect2(0, 300, 1152, 84), Color("#3E6E8E"), Color("#9FC9C2"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in range(60):
		c.draw_circle(Vector2(rng.randf() * 1152.0, rng.randf() * 320.0), rng.randf_range(0.6, 1.6), Color(1, 1, 1, rng.randf_range(0.3, 0.8)))
	glow(c, Vector2(1090, 316), 130.0, Color(0.92, 1.0, 0.92, 0.6))
	c.draw_circle(Vector2(1090, 316), 36.0, Color("#EFF6DE"))
	for crater: Vector3 in [Vector3(1078, 306, 7), Vector3(1102, 324, 8)]:
		c.draw_circle(Vector2(crater.x, crater.y), crater.z, Color("#D5E2C6"))
	for cloud: Array in [[1040, 338, 60], [900, 290, 66], [320, 300, 50]]:
		oval(c, Vector2(cloud[0], cloud[1]), Vector2(cloud[2], 7), Color("#2A4A6B", 0.75))
	# Far cliffs with a dead lighthouse
	fill(c, [Vector2(0, 390), Vector2(0, 340), Vector2(60, 326), Vector2(130, 356), Vector2(190, 390)], Color("#23405A"))
	fill(c, [Vector2(838, 390), Vector2(846, 356), Vector2(868, 346), Vector2(892, 366), Vector2(906, 390)], Color("#23405A"))
	fill(c, [Vector2(858, 350), Vector2(862, 300), Vector2(876, 300), Vector2(880, 350)], Color("#D7DCD2"))
	for y: float in [310.0, 330.0]:
		box(c, 860, y, 18, 8, Color("#A8402E"))
	box(c, 859, 290, 20, 11, Color("#2A2F3A"))
	# The sea
	wash(c, Rect2(0, 380, 1152, 268), Color("#2F7C8E"), Color("#123A52"))
	# The wreck: a broken ship on the rocks
	c.draw_set_transform(Vector2(976, 398), -0.24)
	fill(c, [Vector2(-52, -4), Vector2(-44, -30), Vector2(40, -30), Vector2(58, -46), Vector2(48, 8), Vector2(-36, 12)], Color("#4A3228"))
	for k in range(3):
		stroke(c, [Vector2(-44, -22 + k * 11), Vector2(46, -24 + k * 11)], 2.0, Color("#2E1E1A"))
	fill(c, [Vector2(-16, -2), Vector2(-6, -16), Vector2(4, -6), Vector2(12, -14), Vector2(10, 6), Vector2(-10, 8)], Color("#14202E"))
	stroke(c, [Vector2(0, -30), Vector2(4, -98)], 5.0, Color("#4A3228"))
	stroke(c, [Vector2(-26, -76), Vector2(30, -80)], 3.6, Color("#4A3228"))
	fill(c, [Vector2(-22, -74), Vector2(2, -76), Vector2(2, -40), Vector2(-6, -50), Vector2(-14, -42), Vector2(-20, -54)], Color("#C9C2AC"))
	fill(c, [Vector2(8, -77), Vector2(28, -78), Vector2(24, -58), Vector2(16, -62), Vector2(8, -52)], Color("#A9A28E"))
	c.draw_set_transform(Vector2.ZERO)
	# Rocks in the foreground with treasure and shells
	for rock: Array in [[1090, 424, 1.1], [886, 432, 0.9], [306, 606, 1.0]]:
		_rock(c, Vector2(rock[0], rock[1]), rock[2])


func _rock(c: CanvasItem, at: Vector2, size: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2.ONE * size)
	fill(c, [Vector2(-58, 12), Vector2(-46, -16), Vector2(-20, -34), Vector2(4, -26), Vector2(24, -42), Vector2(50, -14), Vector2(64, 12)], Color("#3A4E5E"))
	fill(c, [Vector2(4, -26), Vector2(24, -42), Vector2(50, -14), Vector2(64, 12), Vector2(18, 12)], Color("#28394A"))
	for m: Vector2 in [Vector2(-38, -14), Vector2(-14, -28), Vector2(30, -34)]:
		oval(c, m, Vector2(13, 5), Color("#4E8E76"))
	for k in range(5):
		var a := lerpf(-2.7, -0.5, k / 4.0)
		c.draw_line(Vector2(-8, 2), Vector2(-8, 2) + Vector2.from_angle(a) * 13.0, Color("#E8906E"), 5.0, true)
	c.draw_circle(Vector2(-8, 1), 3.4, Color("#FBF3EA"))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#1D3354"), Color("#4E90A0"))
	c.draw_circle(Vector2(180, 26), 14.0, Color("#EFF6DE"))
	box(c, 0, 64, 216, 40, Color("#2F7C8E"))
	fill(c, [Vector2(-4, 98), Vector2(8, 56), Vector2(34, 44), Vector2(56, 70), Vector2(74, 98)], Color("#28394A"))
	fill(c, [Vector2(146, 98), Vector2(164, 66), Vector2(190, 56), Vector2(222, 98)], Color("#3A4E5E"))


func paint_live(c: CanvasItem, time: float) -> void:
	for row in range(5): # waves
		var y := 394.0 + row * 13.0
		var wave := PackedVector2Array()
		for i in range(34):
			wave.append(Vector2(834 + i * 10.0, y + sin(time * (1.5 - row * 0.12) + i * 0.6 + row * 1.7) * (2.0 + row * 0.7)))
		c.draw_polyline(wave, Color(0.75, 0.97, 0.95, 0.34 + 0.07 * row), 2.4, true)
	for i in range(8): # the path of the moon
		var y := 390.0 + i * 8.0
		var half := 9.0 + i * 3.0 + 4.0 * sin(time * 2.4 + i * 1.3)
		c.draw_line(Vector2(1090 - half, y), Vector2(1090 + half, y), Color(0.95, 1.0, 0.88, 0.55), 2.6, true)
	for i in range(2): # fins circle around the wreck
		var a := time * 0.5 + i * PI
		var at := Vector2(996 + cos(a) * 118.0, 424 + sin(a) * 11.0)
		var flip := -signf(sin(a)) if absf(sin(a)) > 0.01 else 1.0
		fill(c, [at + Vector2(-9 * flip, 4), at + Vector2(-2 * flip, -13), at + Vector2(9 * flip, 4)], Color("#1B3448"))
	c.draw_set_transform(Vector2(868, 295), 0.0) # the lighthouse still blinks
	glow(c, Vector2.ZERO, 26.0 * maxf(0.0, sin(time * 1.3)), Color(1.0, 0.9, 0.55, 0.9))
	c.draw_set_transform(Vector2.ZERO)
