extends BossScenery
## Magician: the stage of an old variety theatre.

func _init() -> void:
	wood_tint = Color(0.70, 0.54, 0.58)
	felt_tint = Color(0.60, 0.50, 0.66)
	dust_color = Color(1.0, 0.93, 0.70)


func paint_room(c: CanvasItem) -> void:
	# The back curtain in folds
	for i in range(37):
		var x := i * 32.0
		wash(c, Rect2(x, 0, 16.5, 430), Color("#4A1230"), Color("#8E2440"))
		wash(c, Rect2(x + 16, 0, 16.5, 430), Color("#380C26"), Color("#6A1833"))
	# Golden border
	for i in range(20):
		var x := i * 60.0
		blob(c, [Vector2(x - 6, 160), Vector2(x + 66, 160), Vector2(x + 58, 192), Vector2(x + 30, 206), Vector2(x + 2, 192)], Color("#A3263C"))
		c.draw_arc(Vector2(x + 30, 168), 32.0, 0.25, PI - 0.25, 16, Color("#E3B54B"), 4.0, true)
		stroke(c, [Vector2(x, 176), Vector2(x, 204)], 4.0, Color("#E3B54B"))
	# Planks of the stage
	wash(c, Rect2(0, 418, 1152, 230), Color("#A5683C"), Color("#5A3324"))
	for i in range(-14, 15):
		stroke(c, [Vector2(576 + i * 66.0, 418), Vector2(576 + i * 150.0, 648)], 2.4, Color("#5A3324"))
	box(c, 0, 414, 1152, 6, Color("#4A281C"))
	# A box for sawing people
	box(c, 868, 356, 104, 44, Color("#3C5F8C"))
	box(c, 868, 356, 104, 8, Color("#4F79AD"))
	for x: float in [868.0, 918.0, 966.0]:
		box(c, x, 356, 6, 44, Color("#E3B54B"))
	for s: Array in [[894, -0.15], [944, 0.12]]:
		c.draw_set_transform(Vector2(s[0], 356), s[1])
		box(c, -2.5, -34, 5, 40, Color("#C9D3DA"))
		box(c, -9, -38, 18, 5, Color("#E3B54B"))
		box(c, -2, -50, 4, 13, Color("#5A3324"))
	c.draw_set_transform(Vector2.ZERO)
	for x: float in [880.0, 958.0]:
		stroke(c, [Vector2(x, 400), Vector2(x, 416)], 4.0, Color("#3A2A2E"))
		c.draw_circle(Vector2(x, 418), 5.0, Color("#3A2A2E"))
	# A round table with a hat for the doves
	oval(c, Vector2(1090, 384), Vector2(40, 9), Color("#E8DFCB"))
	fill(c, [Vector2(1050, 384), Vector2(1130, 384), Vector2(1122, 420), Vector2(1106, 412), Vector2(1090, 422), Vector2(1074, 412), Vector2(1058, 420)], Color("#7E2140"))
	# Playing cards on the floor
	for s: Array in [[1010, 430, 0.5], [1034, 422, -0.3], [846, 434, 0.2], [310, 600, -0.4], [330, 616, 0.3]]:
		c.draw_set_transform(Vector2(s[0], s[1]), s[2], Vector2(1.0, 0.6))
		box(c, -9, -12, 18, 25, Color("#F4EDDC"))
		fill(c, [Vector2(0, -6), Vector2(5, 1), Vector2(0, 8), Vector2(-5, 1)], Color("#B52E3C"))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	for i in range(12):
		box(c, i * 20.0, 0, 10.5, 98, Color("#8E2440"))
		box(c, i * 20.0 + 10, 0, 10.5, 98, Color("#6A1833"))
	c.draw_set_transform(Vector2(108, 20), 0.0, Vector2.ONE)
	fill(c, [Vector2(-16, -30), Vector2(16, -30), Vector2(90, 80), Vector2(-90, 80)], Color(1.0, 0.92, 0.65, 0.20))
	c.draw_set_transform(Vector2.ZERO)
	box(c, 0, 82, 216, 18, Color("#8A5432"))


func paint_live(c: CanvasItem, time: float) -> void:
	for i in range(2): # spotlights search the stage
		var top := Vector2(930 + i * 190.0, 150)
		var to := Vector2(1000 + sin(time * 0.7 + i * 2.6) * 100.0, 424)
		var side := (to - top).normalized().orthogonal() * 40.0
		c.draw_colored_polygon(PackedVector2Array([top + side * 0.12, top - side * 0.12, to - side, to + side]), Color(1.0, 0.93, 0.68, 0.14))
		c.draw_set_transform(to, 0.0, Vector2(1.0, 0.24))
		glow(c, Vector2.ZERO, 62.0, Color(1.0, 0.93, 0.68, 0.5))
		c.draw_set_transform(Vector2.ZERO)
	for i in range(2): # doves
		var at := Vector2(1070 + i * 34.0, 366 + absf(sin(time * 2.0 + i * 1.4)) * -5.0)
		oval(c, at, Vector2(11, 7.5), Color("#F7F3EA"))
		oval(c, at + Vector2(-9 + i * 18, -8), Vector2(5.4, 5), Color("#F7F3EA"))
		fill(c, [at + Vector2(-14 + i * 28, -8), at + Vector2(-19 + i * 38, -6), at + Vector2(-14 + i * 28, -5)], Color("#E3A23C"))
		c.draw_circle(at + Vector2(-10 + i * 20, -9), 1.2, Color("#2A2130"))
		fill(c, [at + Vector2(-4, -2), at + Vector2(6, -4 - sin(time * 6.0 + i) * 4.0), at + Vector2(9, 3)], Color("#D9D2C4"))
	for i in range(9): # footlights
		var x := 846.0 + i * 36.0
		glow(c, Vector2(x, 414), 17.0 + 2.0 * sin(time * 4.0 + i), Color(1.0, 0.86, 0.45, 0.6))
		c.draw_circle(Vector2(x, 415), 4.0, Color("#FFF1C4"))
