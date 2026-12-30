extends BossScenery
## Dragon: a castle on a rock at a fiery sunset.

func _init() -> void:
	wood_tint = Color(0.72, 0.52, 0.48)
	felt_tint = Color(0.78, 0.56, 0.48)
	dust_color = Color(1.0, 0.62, 0.30)
	dust_drift = Vector2(1.5, -3.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 250), Color("#7A2E4A"), Color("#D9603E"))
	wash(c, Rect2(0, 250, 1152, 170), Color("#D9603E"), Color("#F8C06A"))
	glow(c, Vector2(900, 380), 190.0, Color(1.0, 0.9, 0.55, 0.65))
	c.draw_circle(Vector2(900, 384), 34.0, Color("#FFF0B8"))
	for cloud: Array in [[870, 214, 60], [1090, 262, 74], [980, 280, 50], [310, 240, 40]]:
		oval(c, Vector2(cloud[0], cloud[1]), Vector2(cloud[2], 7), Color("#F2A06A", 0.75))
		oval(c, Vector2(cloud[0] + 22, cloud[1] + 9), Vector2(cloud[2] * 0.7, 5), Color("#B84A4A", 0.6))
	# Far mountains.
	fill(c, [Vector2(0, 420), Vector2(60, 340), Vector2(140, 400), Vector2(300, 330), Vector2(420, 420), Vector2(780, 420), Vector2(850, 352), Vector2(900, 398), Vector2(960, 350), Vector2(1060, 410), Vector2(1152, 340), Vector2(1152, 430), Vector2(0, 430)], Color("#A9474A"))
	# The rock with the castle, higher than the head of the dragon.
	var rock := Color("#5B2B3C")
	fill(c, [Vector2(930, 430), Vector2(962, 380), Vector2(976, 352), Vector2(1000, 340), Vector2(1130, 340), Vector2(1152, 366), Vector2(1152, 430)], rock)
	fill(c, [Vector2(1040, 430), Vector2(1056, 384), Vector2(1080, 352), Vector2(1152, 366), Vector2(1152, 430)], Color("#472031"))
	var wall := Color("#8C5560")
	var dark := Color("#6C3D4C")
	var roof := Color("#3D2140")
	box(c, 994, 296, 144, 48, wall)
	box(c, 1072, 296, 66, 48, dark)
	for x in range(994, 1138, 14):
		box(c, x, 288, 8, 9, wall if x < 1072 else dark)
	for t: Array in [[982, 270, 24, 76], [1034, 246, 30, 98], [1092, 262, 24, 82], [1128, 276, 22, 70]]:
		box(c, t[0], t[1], t[2], t[3], wall)
		box(c, t[0] + t[2] * 0.6, t[1], t[2] * 0.4, t[3], dark)
		box(c, t[0] - 3, t[1], t[2] + 6, 6, wall.lightened(0.12))
		fill(c, [Vector2(t[0] - 6, t[1]), Vector2(t[0] + t[2] * 0.5, t[1] - 34), Vector2(t[0] + t[2] + 6, t[1])], roof)
	for w: Vector2 in [Vector2(990, 288), Vector2(1045, 268), Vector2(1045, 296), Vector2(1100, 284), Vector2(1016, 312), Vector2(1080, 312), Vector2(1134, 296)]:
		box(c, w.x, w.y, 6, 11, Color("#FFD873"))
	fill(c, [Vector2(1040, 344), Vector2(1040, 326), Vector2(1049, 316), Vector2(1058, 326), Vector2(1058, 344)], Color("#2C1626"))
	# The battlement in front.
	masonry(c, Rect2(0, 420, 1152, 240), Vector2(58, 26), Color("#8A5C58"), Color("#4B2C33"), 12)
	for x in range(-10, 1160, 62):
		masonry(c, Rect2(x, 396, 38, 26), Vector2(38, 26), Color("#9A6A62"), Color("#4B2C33"), x + 50)
	wash(c, Rect2(0, 396, 1152, 252), Color(0.3, 0.05, 0.1, 0.0), Color(0.12, 0.02, 0.08, 0.6))


func paint_window(c: CanvasItem) -> void:
	masonry(c, Rect2(Vector2.ZERO, WINDOW), Vector2(38, 18), Color("#7A4A50"), Color("#3D232B"), 4)
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color(0.1, 0.02, 0.08, 0.45), Color(0.4, 0.1, 0.05, 0.25))
	for x: float in [20.0, 170.0]: # royal banners
		fill(c, [Vector2(x, 0), Vector2(x + 28, 0), Vector2(x + 28, 54), Vector2(x + 14, 44), Vector2(x, 54)], Color("#B8923A"))
		fill(c, [Vector2(x + 3, 0), Vector2(x + 25, 0), Vector2(x + 25, 47), Vector2(x + 14, 39), Vector2(x + 3, 47)], Color("#5A2A66"))
		c.draw_colored_polygon(ToonBoss.star(Vector2(x + 14, 20), 8.0, -PI * 0.5), Color("#E9C45A"))
	blob(c, [Vector2(-10, 104), Vector2(4, 82), Vector2(30, 74), Vector2(56, 84), Vector2(80, 104)], Color("#E9B03E"))
	blob(c, [Vector2(136, 104), Vector2(160, 84), Vector2(190, 76), Vector2(224, 84), Vector2(226, 104)], Color("#E9B03E"))
	for p: Vector2 in [Vector2(14, 84), Vector2(32, 79), Vector2(50, 88), Vector2(172, 84), Vector2(194, 81), Vector2(208, 88)]:
		oval(c, p, Vector2(6, 4), Color("#FBE08A"))


func paint_live(c: CanvasItem, time: float) -> void:
	for t: Array in [[994, 236, 0.0], [1049, 212, 1.4], [1104, 228, 2.6]]: # flags on the towers
		var top := Vector2(t[0], t[1] - 16)
		c.draw_line(top + Vector2(0, 18), top, Color("#2C1626"), 2.4, true)
		var upper: Array = []
		var lower: Array = []
		for i in range(6):
			var s := i / 5.0
			var y := sin(time * 5.0 - s * 4.0 + t[2]) * 3.4 * s
			upper.append(top + Vector2(-24.0 * s, y))
			lower.push_front(top + Vector2(-24.0 * s, y + 11.0 - 6.0 * s))
		fill(c, upper + lower, Color("#E24B34"))
	for i in range(16): # sparks
		var age := fmod(time * (0.16 + 0.03 * (i % 4)) + i * 0.119, 1.0)
		var at := Vector2(840 + fmod(i * 71.0, 310.0) + sin(time * 1.6 + i) * 12.0, 420 - 190.0 * age)
		c.draw_circle(at, 1.0 + 1.6 * (1.0 - age), Color(1.0, 0.75, 0.3, 0.9 * sin(PI * age)))
	for i in range(3): # crows
		var at := Vector2(900 + cos(time * 0.4 + i * 1.9) * 60.0, 300 + sin(time * 0.8 + i * 1.3) * 16.0)
		var flap := sin(time * 8.0 + i * 2.0) * 5.0
		c.draw_polyline(PackedVector2Array([at + Vector2(-9, -flap), at, at + Vector2(9, -flap)]), Color("#43203A"), 2.4, true)
