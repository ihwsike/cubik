extends BossScenery
## Raccoon: the roofs of a sleeping town at night.

func _init() -> void:
	wood_tint = Color(0.52, 0.52, 0.66)
	felt_tint = Color(0.50, 0.58, 0.72)
	dust_color = Color(0.85, 0.88, 1.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 430), Color("#141B3C"), Color("#4A4F86"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(80):
		c.draw_circle(Vector2(rng.randf() * 1152.0, rng.randf() * 360.0), rng.randf_range(0.6, 1.7), Color(1, 1, 0.92, rng.randf_range(0.3, 0.9)))
	glow(c, Vector2(1080, 312), 110.0, Color(1.0, 0.95, 0.75, 0.5))
	c.draw_circle(Vector2(1080, 312), 32.0, Color("#F6EBC1"))
	c.draw_circle(Vector2(1093, 304), 29.0, Color("#34396B"))
	# Far houses
	for h: Array in [[836, 372, 60], [892, 346, 52], [946, 380, 66], [1010, 356, 50], [1058, 384, 58], [1114, 350, 54], [280, 360, 60]]:
		var x: float = h[0]
		var y: float = h[1]
		var w: float = h[2]
		box(c, x, y, w, 120, Color("#2C2F5A"))
		fill(c, [Vector2(x - 6, y), Vector2(x + w * 0.5, y - 24), Vector2(x + w + 6, y)], Color("#20234A"))
		for k in range(2):
			var lit := int(x + k * 7) % 3 != 0
			box(c, x + 10 + k * (w - 32), y + 12, 11, 15, Color("#F6C766") if lit else Color("#1B1E40"))
	# The clock tower
	box(c, 966, 300, 30, 100, Color("#3A3D6E"))
	fill(c, [Vector2(960, 300), Vector2(981, 264), Vector2(1002, 300)], Color("#20234A"))
	c.draw_circle(Vector2(981, 318), 11.0, Color("#F6E6B0"))
	stroke(c, [Vector2(981, 318), Vector2(981, 310)], 2.0, Color("#20234A"))
	stroke(c, [Vector2(981, 318), Vector2(987, 321)], 2.0, Color("#20234A"))
	# The roof we stand on
	fill(c, [Vector2(0, 430), Vector2(1152, 412), Vector2(1152, 648), Vector2(0, 648)], Color("#6B3A48"))
	for row in range(9):
		var y := 424.0 + row * 25.0
		for i in range(-1, 40):
			var x := i * 30.0 + (row % 2) * 15.0
			var tone := Color("#7C4450") if (i * 5 + row * 3) % 4 != 0 else Color("#8F5257")
			fill(c, [Vector2(x + 1, y), Vector2(x + 29, y), Vector2(x + 28, y + 17), Vector2(x + 15, y + 23), Vector2(x + 2, y + 17)], tone)
	wash(c, Rect2(0, 412, 1152, 236), Color(0.06, 0.05, 0.16, 0.25), Color(0.04, 0.03, 0.12, 0.65))
	_chimney(c, Vector2(900, 424), 1.0)
	_chimney(c, Vector2(304, 440), 0.9)
	# A line with washing
	stroke(c, [Vector2(912, 352), Vector2(980, 366), Vector2(1060, 368), Vector2(1140, 350)], 1.6, Color("#C9C6DC"))
	for s: Array in [[962, 363, "#C9574E"], [1010, 368, "#E8E0CF"], [1046, 368, "#5D8FB0"]]:
		fill(c, [Vector2(s[0], s[1]), Vector2(s[0] + 26, s[1] + 1), Vector2(s[0] + 24, s[1] + 26), Vector2(s[0] + 2, s[1] + 27)], Color(String(s[2])))


func _chimney(c: CanvasItem, at: Vector2, size: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2.ONE * size)
	masonry(c, Rect2(-20, -62, 40, 66), Vector2(14, 9), Color("#8F5A52"), Color("#4A2C38"), 6)
	box(c, -25, -70, 50, 11, Color("#A56B5E"))
	box(c, -10, -82, 20, 13, Color("#5B3642"))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#1C2450"), Color("#565B95"))
	for i in range(14):
		c.draw_circle(Vector2(fmod(i * 47.0, 216.0), fmod(i * 23.0, 56.0)), 1.2, Color(1, 1, 0.9, 0.7))
	for x: float in [4.0, 150.0]:
		box(c, x, 48, 54, 60, Color("#2C2F5A"))
		fill(c, [Vector2(x - 6, 48), Vector2(x + 27, 28), Vector2(x + 60, 48)], Color("#20234A"))
		box(c, x + 10, 58, 11, 15, Color("#F6C766"))
		box(c, x + 32, 58, 11, 15, Color("#F6C766"))
	box(c, 0, 84, 216, 20, Color("#6B3A48"))


func paint_live(c: CanvasItem, time: float) -> void:
	smoke(c, Vector2(900, 340), time, Color(0.75, 0.75, 0.9, 0.35), 74.0, 26.0)
	# A cat walks along the ridge
	var walk := fmod(time * 0.06, 1.0)
	var at := Vector2(lerpf(1150.0, 930.0, walk), 412.0)
	var night := Color("#15162E")
	oval(c, at + Vector2(0, -9), Vector2(11, 5), night)
	oval(c, at + Vector2(-11, -15), Vector2(5, 4.6), night)
	fill(c, [at + Vector2(-15, -17), at + Vector2(-14, -23), at + Vector2(-10, -19)], night)
	fill(c, [at + Vector2(-10, -19), at + Vector2(-7, -23), at + Vector2(-7, -16)], night)
	for k in range(4):
		stroke(c, [at + Vector2(-8 + k * 5, -7), at + Vector2(-8 + k * 5 + sin(time * 7.0 + k * 1.6) * 3.0, 1)], 2.2, night)
	stroke(c, [at + Vector2(10, -10), at + Vector2(17, -17 + sin(time * 3.0) * 2.0), at + Vector2(16, -25)], 2.4, night)
	for i in range(4): # stars blink
		var blink := maxf(0.0, sin(time * 1.6 + i * 1.7))
		c.draw_colored_polygon(ToonBoss.star(Vector2(880 + i * 66, 286 + (i % 2) * 18), 1.0 + 5.0 * blink, 0.0, 4, 0.25), Color(1, 1, 0.9, 0.9 * blink + 0.02))
