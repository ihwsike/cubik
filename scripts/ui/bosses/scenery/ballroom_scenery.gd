extends BossScenery
## Vampiress: the ballroom of a gothic castle.

func _init() -> void:
	wood_tint = Color(0.60, 0.46, 0.56)
	felt_tint = Color(0.60, 0.44, 0.56)
	dust_color = Color(1.0, 0.82, 0.70)


func paint_room(c: CanvasItem) -> void:
	masonry(c, Rect2(0, 0, 1152, 414), Vector2(64, 30), Color("#4A3A54"), Color("#2A2034"), 8)
	wash(c, Rect2(0, 0, 1152, 414), Color(0.06, 0.02, 0.10, 0.70), Color(0.10, 0.03, 0.10, 0.12))
	_window(c, 906.0)
	_window(c, 1096.0)
	_window(c, 304.0)
	# Heavy curtains
	for x: float in [862.0, 1001.0, 1142.0]:
		fill(c, [Vector2(x - 20, 230), Vector2(x + 20, 230), Vector2(x + 11, 330), Vector2(x + 24, 414), Vector2(x - 24, 414), Vector2(x - 11, 330)], Color("#7A1C34"))
		for dx: float in [-8.0, 4.0]:
			stroke(c, [Vector2(x + dx, 234), Vector2(x + dx * 0.6, 330), Vector2(x + dx * 1.7, 412)], 2.4, Color("#4E0F24"))
		box(c, x - 14, 324, 28, 8, Color("#D9A942"))
	# The portrait of an ancestor
	box(c, 978, 270, 46, 56, Color("#C6963C"))
	box(c, 983, 275, 36, 46, Color("#2B2233"))
	oval(c, Vector2(1001, 294), Vector2(8, 10), Color("#D9CEDF"))
	fill(c, [Vector2(988, 321), Vector2(992, 306), Vector2(1001, 311), Vector2(1010, 306), Vector2(1014, 321)], Color("#8E2036"))
	fill(c, [Vector2(993, 288), Vector2(1001, 280), Vector2(1009, 288), Vector2(1005, 286), Vector2(1001, 290), Vector2(997, 286)], Color("#100B16"))
	# A checkered marble floor with a carpet
	for row in range(6):
		var y := 414.0 + 234.0 * pow(row / 6.0, 1.5)
		var y2 := 414.0 + 234.0 * pow((row + 1) / 6.0, 1.5)
		for i in range(-12, 13):
			var w0 := 70.0 + row * 26.0
			var w1 := 70.0 + (row + 1) * 26.0
			fill(c, [Vector2(576 + i * w0, y), Vector2(576 + (i + 1) * w0, y), Vector2(576 + (i + 1) * w1, y2), Vector2(576 + i * w1, y2)], Color("#7C6C86") if posmod(i + row, 2) == 0 else Color("#2C2236"))
	wash(c, Rect2(0, 414, 1152, 234), Color(0.12, 0.03, 0.12, 0.25), Color(0.06, 0.02, 0.08, 0.6))
	fill(c, [Vector2(1010, 414), Vector2(1070, 414), Vector2(1200, 648), Vector2(980, 648)], Color("#8E2036"))
	_candelabrum(c, Vector2(866, 424))
	_candelabrum(c, Vector2(1050, 420))


func _window(c: CanvasItem, x: float) -> void:
	var arch: Array = [Vector2(x - 26, 408), Vector2(x - 26, 306), Vector2(x - 16, 276), Vector2(x, 254), Vector2(x + 16, 276), Vector2(x + 26, 306), Vector2(x + 26, 408)]
	var frame: Array = []
	for p: Vector2 in arch:
		frame.append(Vector2(x, 340) + (p - Vector2(x, 340)) * Vector2(1.26, 1.10))
	fill(c, frame, Color("#6B5A76"))
	c.draw_polygon(PackedVector2Array(arch), PackedColorArray([Color("#8A4A6E"), Color("#3B3A72"), Color("#2A2A5C"), Color("#20204C"), Color("#2A2A5C"), Color("#3B3A72"), Color("#8A4A6E")]))
	c.draw_circle(Vector2(x + 8, 304), 11.0, Color("#F2DDB4"))
	for dx: float in [-9.0, 9.0]:
		stroke(c, [Vector2(x + dx, 274), Vector2(x + dx, 408)], 2.6, Color("#241B30"))
	for y: float in [316.0, 346.0, 376.0]:
		stroke(c, [Vector2(x - 26, y), Vector2(x + 26, y)], 2.6, Color("#241B30"))


func _candelabrum(c: CanvasItem, at: Vector2) -> void:
	var iron := Color("#C6963C")
	stroke(c, [at, at + Vector2(0, -60)], 4.0, iron)
	stroke(c, [at + Vector2(-13, 0), at + Vector2(13, 0)], 5.0, iron)
	stroke(c, [at + Vector2(-18, -62), at + Vector2(-12, -52), at + Vector2(0, -48), at + Vector2(12, -52), at + Vector2(18, -62)], 3.4, iron)
	for dx: float in [-18.0, 0.0, 18.0]:
		box(c, at.x + dx - 3, at.y - 76, 6, 15, Color("#F1E6D0"))


func paint_window(c: CanvasItem) -> void:
	masonry(c, Rect2(Vector2.ZERO, WINDOW), Vector2(40, 18), Color("#4A3A54"), Color("#2A2034"), 3)
	for x: float in [30.0, 186.0]:
		fill(c, [Vector2(x - 18, 98), Vector2(x - 18, 40), Vector2(x, 10), Vector2(x + 18, 40), Vector2(x + 18, 98)], Color("#33336A"))
		stroke(c, [Vector2(x, 14), Vector2(x, 98)], 2.4, Color("#1C1528"))
		stroke(c, [Vector2(x - 18, 56), Vector2(x + 18, 56)], 2.4, Color("#1C1528"))
	for x: float in [66.0, 150.0]:
		fill(c, [Vector2(x - 12, 0), Vector2(x + 12, 0), Vector2(x + 7, 52), Vector2(x + 13, 98), Vector2(x - 13, 98), Vector2(x - 7, 52)], Color("#7A1C34"))


func paint_live(c: CanvasItem, time: float) -> void:
	for at: Vector2 in [Vector2(866, 424), Vector2(1050, 420)]:
		for k in range(3):
			flame(c, at + Vector2(-18.0 + k * 18.0, -77), 6.0, time, k * 1.9 + at.x)
	for i in range(3): # bats
		var at := Vector2(990 + cos(time * 0.6 + i * 2.1) * 120.0, 292 + sin(time * 1.2 + i * 1.5) * 20.0)
		var flap := sin(time * 13.0 + i) * 6.0
		for side: float in [-1.0, 1.0]:
			fill(c, [at + Vector2(0, -2), at + Vector2(side * 8, -4 - flap), at + Vector2(side * 17, -1 - flap * 0.4), at + Vector2(side * 8, 3 - flap * 0.5), at + Vector2(0, 3)], Color("#120B18"))
		oval(c, at, Vector2(3.4, 5.0), Color("#120B18"))
