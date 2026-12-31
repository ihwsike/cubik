extends BossScenery
## Ice queen: the throne hall of an ice palace under the northern lights.

func _init() -> void:
	wood_tint = Color(0.62, 0.76, 0.92)
	felt_tint = Color(0.56, 0.78, 0.98)
	dust_color = Color(0.95, 0.99, 1.0)
	dust_drift = Vector2(-2.0, 7.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 420), Color("#16275A"), Color("#6FA6DA"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in range(60):
		c.draw_circle(Vector2(rng.randf() * 1152.0, rng.randf() * 330.0), rng.randf_range(0.6, 1.7), Color(1, 1, 1, rng.randf_range(0.3, 0.9)))
	# Frozen peaks
	fill(c, [Vector2(0, 420), Vector2(0, 360), Vector2(80, 300), Vector2(160, 372), Vector2(300, 306), Vector2(420, 400), Vector2(780, 400), Vector2(860, 318), Vector2(930, 380), Vector2(1010, 296), Vector2(1090, 372), Vector2(1152, 320), Vector2(1152, 420)], Color("#8FBFE6"))
	for peak: Vector2 in [Vector2(860, 318), Vector2(1010, 296), Vector2(300, 306), Vector2(80, 300)]:
		fill(c, [peak, peak + Vector2(-26, 24), peak + Vector2(-10, 20), peak + Vector2(0, 30), peak + Vector2(12, 19), peak + Vector2(28, 24)], Color("#EAF6FF"))
	# Columns of ice with arches
	for x: float in [856.0, 966.0, 1076.0, 306.0]:
		_column(c, x)
	# The throne
	fill(c, [Vector2(1098, 420), Vector2(1098, 330), Vector2(1108, 296), Vector2(1118, 322), Vector2(1126, 280), Vector2(1134, 322), Vector2(1144, 296), Vector2(1152, 330), Vector2(1152, 420)], Color("#9FD8F2"))
	fill(c, [Vector2(1108, 420), Vector2(1108, 346), Vector2(1126, 326), Vector2(1144, 346), Vector2(1144, 420)], Color("#5E97D2"))
	# A mirror of ice for the floor
	wash(c, Rect2(0, 416, 1152, 232), Color("#A8D9F2"), Color("#4C7FBE"))
	for i in range(-9, 10):
		stroke(c, [Vector2(576 + i * 92.0, 416), Vector2(576 + i * 210.0, 648)], 2.0, Color(1, 1, 1, 0.30))
	for y: float in [446.0, 496.0, 570.0]:
		stroke(c, [Vector2(0, y), Vector2(1152, y)], 2.0, Color(1, 1, 1, 0.26))
	for crack: Array in [[Vector2(850, 450), Vector2(890, 462), Vector2(910, 452), Vector2(950, 470)], [Vector2(290, 590), Vector2(330, 604), Vector2(350, 594)], [Vector2(890, 462), Vector2(896, 482)]]:
		stroke(c, crack, 2.4, Color("#3F6FAE"))
	# Icicles from the ceiling
	for i in range(24):
		var x := 836.0 + i * 14.0
		var tall := 22.0 + fmod(i * 37.0, 40.0)
		fill(c, [Vector2(x - 7, 236), Vector2(x + 7, 236), Vector2(x + 1, 236 + tall)], Color("#CBEBFA") if i % 2 == 0 else Color("#8CC5EA"))
	box(c, 830, 226, 330, 12, Color("#DDF2FC"))
	# Frozen crystals on the floor
	for s: Array in [[886, 424, 1.0], [1050, 426, 0.8], [318, 610, 1.0]]:
		_crystals(c, Vector2(s[0], s[1]), s[2])


func _column(c: CanvasItem, x: float) -> void:
	box(c, x - 13, 236, 26, 184, Color("#B5E0F6"))
	box(c, x + 3, 236, 10, 184, Color("#7DB6E2"))
	box(c, x - 9, 236, 4, 184, Color("#F2FBFF"))
	box(c, x - 19, 406, 38, 14, Color("#D6EFFB"))
	box(c, x - 19, 236, 38, 12, Color("#D6EFFB"))


func _crystals(c: CanvasItem, at: Vector2, size: float) -> void:
	for s: Array in [[-14.0, 26.0, -0.35], [0.0, 44.0, 0.0], [13.0, 30.0, 0.3]]:
		c.draw_set_transform(at + Vector2(s[0], 0) * size, s[2], Vector2.ONE * size)
		fill(c, [Vector2(-7, 0), Vector2(-8, -float(s[1]) * 0.7), Vector2(0, -float(s[1])), Vector2(8, -float(s[1]) * 0.7), Vector2(7, 0)], Color("#C6ECFB"))
		fill(c, [Vector2(0, 0), Vector2(0, -float(s[1])), Vector2(8, -float(s[1]) * 0.7), Vector2(7, 0)], Color("#6FB2E0"))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#24407E"), Color("#8CC0E8"))
	fill(c, [Vector2(0, 98), Vector2(0, 70), Vector2(40, 40), Vector2(76, 78), Vector2(130, 50), Vector2(170, 80), Vector2(216, 44), Vector2(216, 98)], Color("#A9D3F0"))
	for x: float in [16.0, 200.0]:
		box(c, x - 11, 0, 22, 98, Color("#B5E0F6"))
		box(c, x + 2, 0, 9, 98, Color("#7DB6E2"))
	for i in range(16):
		var x := i * 14.0
		fill(c, [Vector2(x - 6, 0), Vector2(x + 6, 0), Vector2(x, 12 + fmod(i * 17.0, 18.0))], Color("#DDF2FC"))


func paint_live(c: CanvasItem, time: float) -> void:
	for band in range(3): # the northern lights
		var color: Color = [Color(0.35, 1.0, 0.75, 0.16), Color(0.45, 0.80, 1.0, 0.16), Color(0.75, 0.50, 1.0, 0.13)][band]
		for i in range(20):
			var x := 834.0 + i * 16.6
			var top := 246.0 + band * 14.0 + sin(time * 0.8 + i * 0.42 + band) * 10.0
			c.draw_rect(Rect2(x, top, 17.0, 46.0 + 10.0 * sin(time * 1.1 + i * 0.7)), color)
	for i in range(26): # snow
		var age := fmod(time * (0.10 + 0.02 * (i % 4)) + i * 0.0777, 1.0)
		var at := Vector2(836 + fmod(i * 59.0 + time * 7.0, 316.0) + sin(time * 1.4 + i) * 9.0, 240 + 190.0 * age)
		c.draw_circle(at, 1.4 + (i % 3) * 0.6, Color(1, 1, 1, 0.9))
	for i in range(3): # glints on the ice
		var shine := maxf(0.0, sin(time * 1.5 + i * 2.1))
		c.draw_colored_polygon(ToonBoss.star(Vector2([862, 972, 1126][i], [300, 340, 318][i]), 1.0 + 8.0 * shine, 0.0, 4, 0.22), Color(1, 1, 1, 0.9 * shine + 0.02))
