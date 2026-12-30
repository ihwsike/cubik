extends BossScenery
## Goblin: a dungeon with torches, a barred door and a chest of loot.

func _init() -> void:
	wood_tint = Color(0.58, 0.56, 0.54)
	felt_tint = Color(0.56, 0.62, 0.50)
	dust_color = Color(1.0, 0.72, 0.42)
	dust_drift = Vector2(0, -1.2)


func paint_room(c: CanvasItem) -> void:
	masonry(c, Rect2(0, 0, 1152, GROUND), Vector2(54, 27), Color("#6B675F"), Color("#33312F"), 5)
	wash(c, Rect2(0, 0, 1152, GROUND), Color(0.05, 0.04, 0.07, 0.62), Color(0.05, 0.04, 0.05, 0.12))
	# Flagstones.
	wash(c, Rect2(0, GROUND, 1152, 240), Color("#4B4741"), Color("#2C2A29"))
	for row in range(5):
		var y := GROUND + 240.0 * pow(row / 5.0, 1.5)
		stroke(c, [Vector2(0, y), Vector2(1152, y)], 2.4, Color("#26241F"))
		for i in range(-9, 10):
			var x := 576 + (i + (row % 2) * 0.5) * (84.0 + row * 34.0)
			stroke(c, [Vector2(x, y), Vector2(576 + (x - 576) * 1.22, GROUND + 240.0 * pow((row + 1) / 5.0, 1.5))], 2.4, Color("#26241F"))
	# The barred door.
	var arch: Array = [Vector2(1040, GROUND + 6), Vector2(1040, 318)]
	for i in range(9):
		arch.append(Vector2(1088, 318) + Vector2.from_angle(PI + PI * i / 8.0) * Vector2(48, 50))
	arch.append(Vector2(1136, GROUND + 6))
	var frame: Array = []
	for p: Vector2 in arch:
		frame.append(Vector2(1088, 360) + (p - Vector2(1088, 360)) * Vector2(1.24, 1.14))
	fill(c, frame, Color("#8A8272"))
	fill(c, arch, Color("#14110F"))
	for x: float in [1052.0, 1070.0, 1088.0, 1106.0, 1124.0]:
		stroke(c, [Vector2(x, 272 + absf(x - 1088) * 0.55), Vector2(x, GROUND + 4)], 5.0, Color("#4C4B4C"))
		stroke(c, [Vector2(x - 1, 274 + absf(x - 1088) * 0.55), Vector2(x - 1, GROUND + 4)], 1.4, Color("#8B8A88"))
	stroke(c, [Vector2(1042, 340), Vector2(1134, 340)], 5.0, Color("#4C4B4C"))
	for eye_x: float in [1078.0, 1094.0]: # somebody is in there
		oval(c, Vector2(eye_x, 326), Vector2(3.4, 2.4), Color("#E8D25A"))
	# Torch holders.
	for x: float in [862.0, 1010.0, 300.0]:
		fill(c, [Vector2(x - 5, 306), Vector2(x + 5, 306), Vector2(x + 3, 336), Vector2(x - 3, 336)], Color("#6E4524"))
		box(c, x - 7, 312, 14, 5, Color("#3B3A3A"))
	# The chest of loot.
	box(c, 846, 384, 74, 36, Color("#7E4E28"))
	fill(c, [Vector2(842, 372), Vector2(850, 350), Vector2(916, 350), Vector2(924, 372)], Color("#5F3A1D"))
	blob(c, [Vector2(848, 386), Vector2(862, 372), Vector2(884, 368), Vector2(906, 374), Vector2(918, 386)], Color("#F0BE45"))
	for p: Vector2 in [Vector2(862, 379), Vector2(880, 374), Vector2(896, 380), Vector2(934, 420), Vector2(836, 424), Vector2(948, 414)]:
		oval(c, p, Vector2(6, 4.4), Color("#FBE08A"))
	for x: float in [856.0, 904.0]:
		box(c, x, 384, 6, 36, Color("#C69A3E"))
	box(c, 877, 392, 12, 12, Color("#C69A3E"))
	# Bones.
	oval(c, Vector2(980, 412), Vector2(12, 11), Color("#D8CDB2"))
	box(c, 974, 418, 12, 7, Color("#D8CDB2"))
	for x: float in [976.0, 984.0]:
		c.draw_circle(Vector2(x, 412), 3.0, Color("#2A2622"))
	stroke(c, [Vector2(998, 424), Vector2(1024, 416)], 4.4, Color("#C9BD9F"))


func paint_window(c: CanvasItem) -> void:
	masonry(c, Rect2(Vector2.ZERO, WINDOW), Vector2(34, 17), Color("#6B675F"), Color("#2F2D2B"), 9)
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color(0.05, 0.04, 0.07, 0.35), Color(0.05, 0.04, 0.05, 0.60))
	for x: float in [10.0, 172.0]:
		box(c, x, 16, 34, 40, Color("#8FA7B8"))
		for k in range(4):
			box(c, x + 3 + k * 9.0, 16, 4, 40, Color("#2B2A2B"))
	for x: float in [60.0, 154.0]:
		for i in range(6):
			c.draw_arc(Vector2(x, 6 + i * 9.0), 4.0, 0.0, TAU, 12, Color("#3F3E40"), 2.4)


func paint_live(c: CanvasItem, time: float) -> void:
	flame(c, Vector2(862, 306), 15.0, time, 0.0)
	flame(c, Vector2(1010, 306), 15.0, time, 2.4)
	flame(c, Vector2(300, 306), 15.0, time, 4.1)
	for i in range(2): # hanging chains
		var x := 936.0 + i * 24.0
		for k in range(9):
			var s := k / 8.0
			c.draw_arc(Vector2(x + sin(time * 1.2 + i) * 6.0 * s, 250 + k * (8.0 + i)), 3.8, 0.0, TAU, 10, Color("#5E5C5C"), 2.0, true)
	var twinkle := fmod(time * 0.7, 1.0) # a glint runs over the gold
	var at := Vector2(858 + 50.0 * fmod(floorf(time * 0.7) * 0.37, 1.0), 374)
	c.draw_colored_polygon(ToonBoss.star(at, 1.0 + 9.0 * sin(PI * twinkle), time, 4, 0.22), Color(1, 1, 0.9, 0.9))
