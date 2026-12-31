extends BossScenery
## Imp: his office in the underworld: lava, chains and a pile of contracts.

func _init() -> void:
	wood_tint = Color(0.70, 0.44, 0.42)
	felt_tint = Color(0.72, 0.42, 0.40)
	dust_color = Color(1.0, 0.55, 0.20)
	dust_drift = Vector2(0.5, -5.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 430), Color("#2A0E1E"), Color("#8A2A22"))
	glow(c, Vector2(1000, 420), 260.0, Color(1.0, 0.45, 0.12, 0.55))
	# Far rocks
	blob(c, [Vector2(-40, 430), Vector2(120, 340), Vector2(300, 380), Vector2(780, 380), Vector2(860, 318), Vector2(940, 366), Vector2(1030, 322), Vector2(1100, 360), Vector2(1200, 310), Vector2(1200, 470), Vector2(-40, 470)], Color("#5A1D24"))
	# Stalactites
	for s: Array in [[850, 44, 300], [892, 30, 268], [930, 52, 318], [986, 34, 286], [1034, 48, 306], [1082, 30, 276], [1124, 50, 326], [300, 44, 290], [336, 26, 250]]:
		var x: float = s[0]
		var w: float = s[1]
		fill(c, [Vector2(x - w * 0.5, 150), Vector2(x + w * 0.5, 150), Vector2(x + w * 0.2, s[2] - 40), Vector2(x, s[2])], Color("#3A1420"))
		fill(c, [Vector2(x, 150), Vector2(x + w * 0.5, 150), Vector2(x + w * 0.2, s[2] - 40), Vector2(x, s[2])], Color("#2A0E1A"))
	# The lava falls
	for x: float in [1058.0]:
		fill(c, [Vector2(x - 14, 330), Vector2(x + 14, 330), Vector2(x + 20, 424), Vector2(x - 20, 424)], Color("#E2562A"))
		fill(c, [Vector2(x - 6, 330), Vector2(x + 7, 330), Vector2(x + 10, 424), Vector2(x - 9, 424)], Color("#F9B23F"))
	# Ground with glowing cracks
	blob(c, [Vector2(-40, 424), Vector2(300, 408), Vector2(850, 416), Vector2(1200, 404), Vector2(1200, 720), Vector2(-40, 720)], Color("#3B1720"))
	for crack: Array in [
		[Vector2(840, 470), Vector2(880, 452), Vector2(930, 462), Vector2(980, 440), Vector2(1040, 448)], [Vector2(930, 462), Vector2(950, 492)],
		[Vector2(280, 600), Vector2(330, 580), Vector2(420, 610), Vector2(520, 600)], [Vector2(20, 610), Vector2(90, 640)], [Vector2(780, 610), Vector2(840, 590), Vector2(900, 630)],
	]:
		stroke(c, crack, 7.0, Color("#C23F22"))
		stroke(c, crack, 3.0, Color("#FBC04A"))
	# The desk of the clerk with a pile of contracts
	box(c, 872, 392, 84, 9, Color("#7A4A2C"))
	for x: float in [878.0, 942.0]:
		box(c, x, 400, 8, 24, Color("#54301D"))
	for i in range(6):
		c.draw_set_transform(Vector2(898 + (i % 2) * 3, 389 - i * 4.4), 0.05 * (i % 3 - 1))
		box(c, -19, -4, 38, 5, Color("#EAD9AE") if i % 2 == 0 else Color("#D3BD8B"))
	c.draw_set_transform(Vector2.ZERO)
	oval(c, Vector2(938, 386), Vector2(8, 6), Color("#1D1018"))
	stroke(c, [Vector2(938, 382), Vector2(950, 356)], 2.4, Color("#F0E3C2"))
	# A signpost
	stroke(c, [Vector2(1006, 424), Vector2(1006, 352)], 5.0, Color("#54301D"))
	fill(c, [Vector2(984, 354), Vector2(1030, 350), Vector2(1040, 360), Vector2(1030, 371), Vector2(984, 373)], Color("#8A5A34"))
	c.draw_string(VintageTheme.PIXEL_BOLD, Vector2(989, 367), "666", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#3A1420"))


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#3A1222"), Color("#C2452A"))
	for s: Array in [[18, 34, 46], [60, 26, 30], [160, 30, 40], [200, 34, 56]]:
		fill(c, [Vector2(s[0] - s[1] * 0.5, 0), Vector2(s[0] + s[1] * 0.5, 0), Vector2(s[0], s[2])], Color("#2A0E1A"))
	blob(c, [Vector2(-20, 80), Vector2(40, 66), Vector2(110, 78), Vector2(180, 64), Vector2(240, 78), Vector2(240, 130), Vector2(-20, 130)], Color("#3B1720"))
	oval(c, Vector2(180, 88), Vector2(34, 6), Color("#F9B23F"))
	oval(c, Vector2(30, 90), Vector2(26, 5), Color("#F9B23F"))


func paint_live(c: CanvasItem, time: float) -> void:
	for i in range(5): # drops run down the lava fall
		var age := fmod(time * 0.6 + i * 0.21, 1.0)
		oval(c, Vector2(1058 + sin(i * 3.0) * 9.0, 332 + 90.0 * age), Vector2(2.6, 9), Color(1.0, 0.92, 0.6, 0.8))
	glow(c, Vector2(1058, 424), 54.0 + 5.0 * sin(time * 3.0), Color(1.0, 0.6, 0.2, 0.55))
	for i in range(3):
		flame(c, Vector2([868, 1112, 312][i], 422), 15.0, time, i * 2.1)
	for i in range(14): # sparks
		var age := fmod(time * (0.20 + 0.03 * (i % 4)) + i * 0.137, 1.0)
		c.draw_circle(Vector2(846 + fmod(i * 67.0, 300.0) + sin(time * 2.0 + i) * 9.0, 420 - 150.0 * age), 2.4 * (1.0 - age) + 0.6, Color(1.0, 0.72, 0.25, sin(PI * age)))
	for i in range(2): # chains
		for k in range(8):
			var s := k / 7.0
			c.draw_arc(Vector2(960 + i * 128.0 + sin(time * 1.1 + i) * 7.0 * s, 262 + k * 9.0), 4.0, 0.0, TAU, 10, Color("#6B4A4C"), 2.2, true)
