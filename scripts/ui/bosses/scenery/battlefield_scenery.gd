extends BossScenery
## Skeleton: an old battlefield at dawn. Swords stand in the grass between broken columns.

func _init() -> void:
	wood_tint = Color(0.66, 0.64, 0.56)
	felt_tint = Color(0.62, 0.72, 0.60)
	dust_color = Color(0.95, 0.92, 0.70)
	dust_drift = Vector2(5.0, -0.6)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 260), Color("#6F9A9B"), Color("#D9D8A4"))
	wash(c, Rect2(0, 260, 1152, 160), Color("#D9D8A4"), Color("#F5DE9C"))
	glow(c, Vector2(866, 372), 170.0, Color(1.0, 0.96, 0.75, 0.8))
	c.draw_circle(Vector2(866, 376), 26.0, Color("#FFF8DA"))
	for cloud: Array in [[330, 250, 46], [930, 300, 62], [1090, 276, 54]]:
		oval(c, Vector2(cloud[0], cloud[1]), Vector2(cloud[2], 8), Color("#FBF3CF", 0.8))
		oval(c, Vector2(cloud[0] + 18, cloud[1] - 8), Vector2(cloud[2] * 0.5, 9), Color("#FBF3CF", 0.8))
	# Far hills and a ruined keep.
	blob(c, [Vector2(-40, 396), Vector2(120, 356), Vector2(300, 382), Vector2(700, 372), Vector2(900, 384), Vector2(1040, 350), Vector2(1200, 374), Vector2(1200, 470), Vector2(-40, 470)], Color("#93AE8C"))
	var keep := Color("#7C9484")
	fill(c, [Vector2(1050, 362), Vector2(1050, 308), Vector2(1058, 308), Vector2(1058, 316), Vector2(1066, 316), Vector2(1066, 306), Vector2(1076, 306), Vector2(1084, 326), Vector2(1096, 334), Vector2(1100, 362)], keep)
	box(c, 1062, 328, 6, 12, Color("#5E7568"))
	blob(c, [Vector2(-40, 428), Vector2(260, 400), Vector2(820, 412), Vector2(1000, 398), Vector2(1200, 412), Vector2(1200, 720), Vector2(-40, 720)], Color("#6E9160"))
	blob(c, [Vector2(-40, 560), Vector2(300, 540), Vector2(840, 566), Vector2(1200, 548), Vector2(1200, 740), Vector2(-40, 740)], Color("#527849"))
	_column(c, Vector2(912, 420), 92.0)
	_column(c, Vector2(1128, 426), 58.0)
	_column(c, Vector2(306, 440), 74.0)
	# A fallen column.
	c.draw_set_transform(Vector2(1010, 428), 0.06)
	box(c, -34, -20, 68, 20, Color("#D8D1B4"))
	for y: float in [-15.0, -9.0, -4.0]:
		stroke(c, [Vector2(-32, y), Vector2(32, y)], 1.8, Color("#A79F82"))
	oval(c, Vector2(34, -10), Vector2(5, 10), Color("#B9B193"))
	c.draw_set_transform(Vector2.ZERO)
	for s: Array in [[Vector2(958, 412), -0.18, 1.0], [Vector2(1072, 414), 0.14, 0.9], [Vector2(866, 430), 0.10, 0.8], [Vector2(330, 604), -0.12, 1.1], [Vector2(836, 600), 0.2, 1.1]]:
		_sword(c, s[0], s[1], s[2])
	_shield(c, Vector2(984, 408), 0.25)
	# A ragged banner of a forgotten army.
	stroke(c, [Vector2(1100, 424), Vector2(1108, 330)], 4.0, Color("#6E4A2C"))
	for t in range(26): # tufts of grass
		var x := fmod(t * 83.0, 1152.0)
		var y := 426.0 + fmod(t * 37.0, 150.0)
		for k in range(3):
			stroke(c, [Vector2(x + k * 4.0, y), Vector2(x + k * 6.0 - 3.0, y - 9.0 - k % 2 * 4.0)], 2.0, Color("#3F6340"))


func _column(c: CanvasItem, at: Vector2, tall: float) -> void:
	var stone := Color("#D8D1B4")
	fill(c, [at + Vector2(-15, 0), at + Vector2(-15, -tall), at + Vector2(-6, -tall - 9), at + Vector2(2, -tall + 2), at + Vector2(9, -tall - 5), at + Vector2(15, -tall + 4), at + Vector2(15, 0)], stone)
	fill(c, [at + Vector2(6, 0), at + Vector2(6, -tall - 2), at + Vector2(9, -tall - 5), at + Vector2(15, -tall + 4), at + Vector2(15, 0)], Color("#A79F82"))
	for x: float in [-9.0, -2.0]:
		stroke(c, [at + Vector2(x, -4), at + Vector2(x, -tall + 6)], 2.0, Color("#A79F82"))
	box(c, at.x - 21, at.y - 7, 42, 9, Color("#C4BC9C"))
	oval(c, at + Vector2(-12, 1), Vector2(16, 5), Color("#5B7F50"))


func _sword(c: CanvasItem, at: Vector2, tilt: float, size: float) -> void:
	c.draw_set_transform(at, tilt, Vector2.ONE * size)
	box(c, -3, -46, 6, 48, Color("#B9C6CC"))
	box(c, 0, -46, 3, 48, Color("#84949E"))
	box(c, -13, -50, 26, 5, Color("#A9803A"))
	box(c, -2, -64, 4, 15, Color("#6E4A2C"))
	c.draw_circle(Vector2(0, -66), 3.6, Color("#A9803A"))
	oval(c, Vector2(0, 2), Vector2(9, 4), Color("#4B6E45"))
	c.draw_set_transform(Vector2.ZERO)


func _shield(c: CanvasItem, at: Vector2, tilt: float) -> void:
	c.draw_set_transform(at, tilt)
	fill(c, [Vector2(-15, -20), Vector2(0, -25), Vector2(15, -20), Vector2(13, 0), Vector2(0, 14), Vector2(-13, 0)], Color("#7E8B90"))
	fill(c, [Vector2(-11, -17), Vector2(0, -21), Vector2(11, -17), Vector2(9, -1), Vector2(0, 9), Vector2(-9, -1)], Color("#A9473C"))
	fill(c, [Vector2(0, -21), Vector2(11, -17), Vector2(9, -1), Vector2(0, 9)], Color("#D9C38A"))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#86A9A2"), Color("#EFDDA0"))
	glow(c, Vector2(178, 46), 54.0, Color(1.0, 0.96, 0.75, 0.8))
	blob(c, [Vector2(-20, 74), Vector2(50, 62), Vector2(130, 72), Vector2(240, 60), Vector2(240, 130), Vector2(-20, 130)], Color("#7FA070"))
	_column(c, Vector2(26, 86), 52.0)
	_sword(c, Vector2(58, 88), -0.14, 0.8)
	_sword(c, Vector2(190, 86), 0.16, 0.85)
	blob(c, [Vector2(-20, 90), Vector2(70, 84), Vector2(150, 90), Vector2(240, 84), Vector2(240, 130), Vector2(-20, 130)], Color("#5F8653"))


func paint_live(c: CanvasItem, time: float) -> void:
	var top := Vector2(1108, 332) # the banner
	var upper: Array = []
	var lower: Array = []
	for i in range(8):
		var s := i / 7.0
		var y := sin(time * 4.0 - s * 4.6) * 4.0 * s
		upper.append(top + Vector2(-44.0 * s, y))
		lower.push_front(top + Vector2(-44.0 * s + (3.0 if i % 2 == 0 else -2.0), y + 30.0 - (7.0 if i % 2 == 1 else 0.0)))
	fill(c, upper + lower, Color("#A9473C"))
	for i in range(5): # morning mist
		var x := fmod(time * (6.0 + i % 3 * 3.0) + i * 300.0, 1500.0) - 180.0
		c.draw_set_transform(Vector2(x, 414 + (i % 3) * 12.0), 0.0, Vector2(1.0, 0.16))
		glow(c, Vector2.ZERO, 170.0, Color(1.0, 0.98, 0.86, 0.36))
	c.draw_set_transform(Vector2.ZERO)
	for i in range(3): # crows circle over the field
		var at := Vector2(960 + cos(time * 0.45 + i * 2.1) * 80.0, 296 + sin(time * 0.9 + i * 1.4) * 14.0)
		var flap := sin(time * 9.0 + i * 2.0) * 5.0
		c.draw_polyline(PackedVector2Array([at + Vector2(-9, -flap), at, at + Vector2(9, -flap)]), Color("#3B4A42"), 2.6, true)
