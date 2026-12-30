extends BossScenery
## Mouse: a warm kitchen with a stove, pans and a cheese shelf.

func _init() -> void:
	wood_tint = Color(0.78, 0.66, 0.50)
	felt_tint = Color(0.74, 0.64, 0.50)
	dust_color = Color(1.0, 0.95, 0.85)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, GROUND), Color("#E7C68A"), Color("#CFA062"))
	for x in range(0, 1152, 28): # striped wallpaper
		box(c, x, 0, 12, GROUND, Color(1.0, 0.93, 0.74, 0.22))
	# Blue and white tiles over the stove.
	for ix in range(23):
		for iy in range(3):
			var at := Vector2(ix * 52.0 - 10, 330 + iy * 26.0)
			box(c, at.x, at.y, 50, 24, Color("#EFE6D2") if (ix + iy) % 2 == 0 else Color("#8FB3BC"))
	# Checkered floor in perspective.
	wash(c, Rect2(0, GROUND, 1152, 240), Color("#8E5A3A"), Color("#6B3F28"))
	for row in range(6):
		var y0 := GROUND + 240.0 * pow(row / 6.0, 1.5)
		var y1 := GROUND + 240.0 * pow((row + 1) / 6.0, 1.5)
		for i in range(-14, 15):
			if (i + row) % 2 != 0:
				continue
			var k0 := 62.0 + row * 20.0
			var k1 := 82.0 + row * 20.0
			fill(c, [Vector2(576 + i * k0, y0), Vector2(576 + (i + 1) * k0, y0), Vector2(576 + (i + 1) * k1, y1), Vector2(576 + i * k1, y1)], Color("#D9B78C"))
	# A window with a garden.
	box(c, 846, 176, 34, 104, Color("#7A4A2A"))
	box(c, 850, 180, 30, 96, Color("#A9D8E0"))
	oval(c, Vector2(866, 272), Vector2(30, 18), Color("#7FAE5C"))
	# A shelf with cheese and jars.
	box(c, 906, 302, 238, 8, Color("#7A4A2A"))
	box(c, 906, 310, 238, 4, Color("#52301B"))
	for x: float in [924.0, 1120.0]:
		fill(c, [Vector2(x, 312), Vector2(x + 8, 312), Vector2(x, 330)], Color("#52301B"))
	fill(c, [Vector2(914, 302), Vector2(914, 282), Vector2(956, 270), Vector2(964, 282), Vector2(964, 302)], Color("#F3C44B"))
	fill(c, [Vector2(914, 282), Vector2(956, 270), Vector2(964, 282)], Color("#FADC83"))
	for hole: Vector3 in [Vector3(926, 293, 4), Vector3(944, 290, 5), Vector3(955, 296, 3)]:
		c.draw_circle(Vector2(hole.x, hole.y), hole.z, Color("#D09A2C"))
	for jar: Array in [[1092, "#C4574A"], [1118, "#7FA65A"]]:
		box(c, jar[0], 274, 20, 28, Color(String(jar[1])))
		box(c, jar[0] + 3, 278, 4, 20, Color(1, 1, 1, 0.35))
		box(c, jar[0] - 1, 268, 22, 7, Color("#EFE6D2"))
	# The stove.
	box(c, 836, 352, 78, 72, Color("#4C5560"))
	box(c, 832, 346, 86, 8, Color("#2F363F"))
	box(c, 846, 374, 58, 36, Color("#2F363F"))
	box(c, 850, 378, 50, 28, Color("#E9803A"))
	for x: float in [846.0, 860.0, 874.0, 888.0]:
		c.draw_circle(Vector2(x + 4, 364), 3.4, Color("#E8DCC0"))
	box(c, 852, 322, 46, 25, Color("#B9463C"))
	box(c, 848, 318, 54, 6, Color("#8E2F2A"))
	oval(c, Vector2(875, 314), Vector2(5, 4), Color("#2F363F"))
	# A braid of garlic and the table leg of the far cupboard on the left.
	for i in range(6):
		oval(c, Vector2(301 + (i % 2) * 6, 200 + i * 15), Vector2(8, 7), Color("#F3E9D4"))
	box(c, 0, 300, 20, 130, Color("#7A4A2A"))
	box(c, 1128, 352, 30, 70, Color("#7A4A2A"))


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#DDB476"), Color("#B98549"))
	for ix in range(10):
		for iy in range(2):
			box(c, ix * 24.0 - 6, 56 + iy * 22, 22, 20, Color("#EFE6D2") if (ix + iy) % 2 == 0 else Color("#8FB3BC"))
	box(c, 0, 38, 216, 6, Color("#7A4A2A"))
	for jar: Array in [[6, "#C4574A"], [26, "#7FA65A"], [172, "#E0A33A"], [194, "#6E8FA8"]]:
		box(c, jar[0], 14, 15, 24, Color(String(jar[1])))
		box(c, jar[0] - 1, 9, 17, 6, Color("#EFE6D2"))


func paint_live(c: CanvasItem, time: float) -> void:
	for i in range(4): # pans on hooks
		var x := 986.0 + i * 26.0
		var swing := sin(time * 1.6 + i * 0.8) * 0.13
		c.draw_set_transform(Vector2(x, 314), swing, Vector2.ONE)
		c.draw_line(Vector2.ZERO, Vector2(0, 20), Color("#3A2A20"), 3.0, true)
		var r := 11.0 - i * 1.4
		c.draw_circle(Vector2(0, 20 + r), r, Color("#9C4F2C") if i % 2 == 0 else Color("#59626C"))
		c.draw_circle(Vector2(-r * 0.3, 20 + r * 0.7), r * 0.35, Color(1, 1, 1, 0.22))
	c.draw_set_transform(Vector2.ZERO)
	smoke(c, Vector2(875, 312), time, Color(1.0, 0.98, 0.92, 0.55), 92.0, 14.0)
	glow(c, Vector2(875, 392), 46.0 + 4.0 * sin(time * 8.0), Color(1.0, 0.6, 0.2, 0.35))
