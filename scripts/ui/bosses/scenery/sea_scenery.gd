extends BossScenery
## Cthulhu: a sunken city at the bottom of the sea.

func _init() -> void:
	wood_tint = Color(0.44, 0.62, 0.66)
	felt_tint = Color(0.44, 0.68, 0.74)
	dust_color = Color(0.55, 1.0, 1.0)
	dust_drift = Vector2(0, -2.2)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 330), Color("#2F8A97"), Color("#1D5D70"))
	wash(c, Rect2(0, 330, 1152, 318), Color("#1D5D70"), Color("#0F3346"))
	for x: float in [40.0, 330.0, 860.0, 1010.0]: # light from the surface
		fill(c, [Vector2(x, 0), Vector2(x + 46, 0), Vector2(x - 40, 430), Vector2(x - 150, 430)], Color(0.65, 0.95, 0.92, 0.08))
	# The far city.
	var far := Color("#1F5A6B")
	for t: Array in [[850, 300, 26], [884, 262, 34], [930, 290, 22], [1080, 250, 40], [1126, 286, 30], [290, 280, 30], [4, 300, 24]]:
		fill(c, [Vector2(t[0], GROUND + 10), Vector2(t[0] + 5, t[1]), Vector2(t[0] + t[2] * 0.5, t[1] - 16), Vector2(t[0] + t[2] - 5, t[1]), Vector2(t[0] + t[2], GROUND + 10)], far)
	# A leaning arch with a round eye on top.
	var stone := Color("#2F7280")
	var lit := Color("#4B95A0")
	fill(c, [Vector2(952, GROUND + 14), Vector2(960, 268), Vector2(984, 266), Vector2(984, GROUND + 14)], stone)
	fill(c, [Vector2(1052, GROUND + 14), Vector2(1056, 278), Vector2(1080, 280), Vector2(1084, GROUND + 14)], stone)
	fill(c, [Vector2(944, 270), Vector2(950, 250), Vector2(1088, 262), Vector2(1092, 282)], lit)
	fill(c, [Vector2(960, 268), Vector2(966, 268), Vector2(964, GROUND), Vector2(956, GROUND)], lit)
	oval(c, Vector2(1018, 256), Vector2(17, 15), stone)
	oval(c, Vector2(1018, 256), Vector2(11, 6), Color("#A8E0C4"))
	oval(c, Vector2(1018, 256), Vector2(3, 6), Color("#123A48"))
	# A broken column and its fallen drum.
	fill(c, [Vector2(850, GROUND + 8), Vector2(852, 344), Vector2(860, 336), Vector2(868, 348), Vector2(880, 340), Vector2(882, GROUND + 8)], stone)
	for x: float in [857.0, 866.0, 875.0]:
		stroke(c, [Vector2(x, 350), Vector2(x, GROUND + 4)], 1.6, Color("#235C6B"))
	oval(c, Vector2(908, GROUND + 6), Vector2(22, 13), stone, 0.2)
	oval(c, Vector2(922, GROUND + 7), Vector2(7, 12), lit, 0.2)
	# Sand.
	blob(c, [Vector2(-40, 440), Vector2(180, 410), Vector2(420, 430), Vector2(840, 412), Vector2(1010, 402), Vector2(1200, 416), Vector2(1200, 700), Vector2(-40, 700)], Color("#2C6070"))
	blob(c, [Vector2(-40, 560), Vector2(300, 576), Vector2(700, 610), Vector2(980, 590), Vector2(1200, 566), Vector2(1200, 720), Vector2(-40, 720)], Color("#234F60"))
	for coral: Array in [[862, 424, "#C9675F"], [1118, 420, "#D98A5C"], [304, 600, "#C9675F"], [22, 610, "#D98A5C"]]:
		var at := Vector2(coral[0], coral[1])
		for a: float in [-0.7, -0.25, 0.2, 0.7]:
			stroke(c, [at, at + Vector2(sin(a) * 12, -14), at + Vector2(sin(a) * 26, -28 - 8 * cos(a * 3.0))], 5.0, Color(String(coral[2])).darkened(0.2))


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#2A7C8B"), Color("#0E2F42"))
	for x: float in [30.0, 150.0]:
		fill(c, [Vector2(x, 0), Vector2(x + 26, 0), Vector2(x + 4, 98), Vector2(x - 44, 98)], Color(0.65, 0.95, 0.92, 0.10))
	for x: float in [8.0, 38.0, 166.0, 192.0]:
		fill(c, [Vector2(x, 98), Vector2(x + 1, 34), Vector2(x + 15, 34), Vector2(x + 16, 98)], Color("#1C5265"))
		box(c, x - 3, 27, 22, 8, Color("#2B6B7B"))


func paint_live(c: CanvasItem, time: float) -> void:
	for x: float in [838.0, 896.0, 940.0, 1100.0, 1140.0, 296.0, 6.0]: # seaweed
		var tall := 64.0 + fmod(x * 7.3, 40.0)
		var line: Array = []
		for i in range(9):
			var s := i / 8.0
			line.append(Vector2(x + sin(time * 1.4 + s * 3.4 + x) * 11.0 * s, GROUND + 26 - tall * s))
		c.draw_polyline(PackedVector2Array(line), Color("#2E8A72"), 5.0, true)
		c.draw_polyline(PackedVector2Array(line), Color("#58B58E"), 1.8, true)
	for i in range(3): # fish
		var x := fmod(time * (13.0 + i * 5.0) + i * 130.0, 420.0)
		var at := Vector2(1180.0 - x, 286.0 + i * 33.0 + sin(time * 1.7 + i) * 5.0)
		oval(c, at, Vector2(9, 4.6), Color("#F0A75A") if i != 1 else Color("#E4D7A0"))
		fill(c, [at + Vector2(8, 0), at + Vector2(16, -5 + sin(time * 12.0) * 2.0), at + Vector2(16, 5 + sin(time * 12.0) * 2.0)], Color("#C97B3C"))
	for i in range(14): # bubbles
		var age := fmod(time * (0.10 + 0.02 * (i % 4)) + i * 0.173, 1.0)
		var at := Vector2([850, 915, 1035, 1122, 302][i % 5] + sin(time * 2.0 + i) * 6.0, GROUND + 10 - 260.0 * age)
		c.draw_arc(at, 2.0 + 3.0 * age + (i % 3), 0.0, TAU, 16, Color(0.8, 1.0, 1.0, 0.65 * (1.0 - age)), 1.5, true)
