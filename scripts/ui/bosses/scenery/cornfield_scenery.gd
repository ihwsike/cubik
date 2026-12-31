extends BossScenery
## Scarecrow: a corn field at the end of October, with a windmill and a pale moon.

func _init() -> void:
	wood_tint = Color(0.76, 0.58, 0.42)
	felt_tint = Color(0.62, 0.62, 0.44)
	dust_color = Color(1.0, 0.78, 0.40)
	dust_drift = Vector2(-5.0, 2.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 280), Color("#3A2A4E"), Color("#C4623E"))
	wash(c, Rect2(0, 280, 1152, 140), Color("#C4623E"), Color("#F2AE56"))
	glow(c, Vector2(912, 318), 120.0, Color(1.0, 0.93, 0.70, 0.55))
	c.draw_circle(Vector2(912, 318), 38.0, Color("#F8E3AE"))
	for crater: Vector3 in [Vector3(900, 308, 7), Vector3(924, 326, 9), Vector3(908, 334, 5)]:
		c.draw_circle(Vector2(crater.x, crater.y), crater.z, Color("#E8CB8E"))
	for cloud: Array in [[870, 286, 58], [1010, 306, 66], [1110, 280, 46], [320, 300, 44]]:
		oval(c, Vector2(cloud[0], cloud[1]), Vector2(cloud[2], 6), Color("#7A3A4E", 0.65))
	# Hills, a farm and the windmill
	blob(c, [Vector2(-40, 404), Vector2(200, 372), Vector2(420, 396), Vector2(820, 384), Vector2(980, 366), Vector2(1200, 392), Vector2(1200, 460), Vector2(-40, 460)], Color("#6B3A3A"))
	fill(c, [Vector2(1064, 396), Vector2(1072, 320), Vector2(1096, 320), Vector2(1104, 396)], Color("#4A2A30"))
	fill(c, [Vector2(1066, 322), Vector2(1084, 302), Vector2(1102, 322)], Color("#341C26"))
	box(c, 1080, 346, 8, 13, Color("#FFC45A"))
	box(c, 962, 362, 42, 26, Color("#4A2A30"))
	fill(c, [Vector2(956, 364), Vector2(983, 344), Vector2(1010, 364)], Color("#341C26"))
	box(c, 970, 370, 8, 9, Color("#FFC45A"))
	# Ground and rows of corn
	wash(c, Rect2(0, 410, 1152, 238), Color("#8A5A30"), Color("#4A2E22"))
	for row in range(3):
		var y := 420.0 + row * 14.0
		for i in range(72):
			var x := -8.0 + i * 16.4 + fmod(i * 7.0 + row * 5.0, 9.0)
			_corn(c, Vector2(x, y), 50.0 + row * 9.0 + fmod(i * 13.0, 15.0), [Color("#7A7030"), Color("#95863A"), Color("#B39A42")][row], (i * 3 + row) % 5 == 0)
	for i in range(30):
		_corn(c, Vector2(-8 + i * 40.0 + fmod(i * 11.0, 14.0), 640.0), 74.0, Color("#6B5E2A"), i % 3 == 0)
	# Pumpkins
	for s: Array in [[884, 446, 1.0], [916, 454, 0.75], [1110, 450, 1.1], [322, 622, 1.0]]:
		_pumpkin(c, Vector2(s[0], s[1]), s[2])


func _corn(c: CanvasItem, at: Vector2, tall: float, tone: Color, has_ear: bool) -> void:
	var lean := sin(at.x * 0.7) * 5.0
	var top := at + Vector2(lean, -tall)
	c.draw_line(at, top, tone, 3.0)
	for k in range(3):
		var root := at.lerp(top, 0.3 + k * 0.2)
		var side := 1.0 if (k + int(at.x)) % 2 == 0 else -1.0
		fill(c, [root, root + Vector2(side * 11, -12), root + Vector2(side * 21, -1), root + Vector2(side * 10, -7)], tone.lightened(0.06 * k))
	for dx: float in [-4.0, 0.0, 4.0]:
		c.draw_line(top, top + Vector2(dx, -9), Color("#D9B45A"), 1.8)
	if has_ear:
		oval(c, at.lerp(top, 0.55) + Vector2(4, 0), Vector2(4, 9), Color("#F0C443"), 0.25)


func _pumpkin(c: CanvasItem, at: Vector2, size: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2.ONE * size)
	for s: Array in [[-10.0, "#C2561E"], [10.0, "#A84618"], [0.0, "#E27A2A"]]:
		oval(c, Vector2(s[0], -11), Vector2(12, 14), Color(String(s[1])))
	stroke(c, [Vector2(0, -24), Vector2(3, -32)], 4.0, Color("#5A6B2E"))
	for side: float in [-1.0, 1.0]:
		fill(c, [Vector2(side * 3, -13), Vector2(side * 9, -13), Vector2(side * 6, -19)], Color("#FFD75E"))
	fill(c, [Vector2(-10, -8), Vector2(-4, -6), Vector2(0, -8), Vector2(4, -6), Vector2(10, -8), Vector2(5, -2), Vector2(-5, -2)], Color("#FFD75E"))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#5A3552"), Color("#EFA452"))
	c.draw_circle(Vector2(34, 28), 15.0, Color("#F8E3AE"))
	for i in range(17):
		_corn(c, Vector2(i * 14.0 - 2.0, 104), 50.0 + fmod(i * 17.0, 24.0), Color("#8E8038") if i % 2 == 0 else Color("#A8923E"), i % 4 == 1)


func paint_live(c: CanvasItem, time: float) -> void:
	var hub := Vector2(1084, 322) # the sails turn
	for i in range(4):
		var d := Vector2.from_angle(time * 0.5 + PI * 0.5 * i)
		var n := d.orthogonal()
		c.draw_line(hub, hub + d * 48.0, Color("#2A161E"), 3.0, true)
		fill(c, [hub + d * 12.0, hub + d * 48.0, hub + d * 48.0 + n * 11.0, hub + d * 12.0 + n * 9.0], Color(0.88, 0.74, 0.58, 0.85))
	c.draw_circle(hub, 4.0, Color("#2A161E"))
	for i in range(5): # crows
		var at := Vector2(960 + cos(time * 0.5 + i * 1.3) * (70.0 + i * 12.0), 300 + sin(time * 0.8 + i * 1.7) * 22.0)
		var flap := sin(time * 9.0 + i * 2.0) * 6.0
		for side: float in [-1.0, 1.0]:
			fill(c, [at + Vector2(0, -2), at + Vector2(side * 9, -5 - flap), at + Vector2(side * 17, -flap * 0.5), at + Vector2(side * 7, 3)], Color("#1C1420"))
	for i in range(8): # leaves in the wind
		var age := fmod(time * 0.13 + i * 0.125, 1.0)
		var at := Vector2(1160.0 - 340.0 * age, 316 + fmod(i * 37.0, 90.0) + sin(time * 2.0 + i) * 12.0)
		oval(c, at, Vector2(5, 2.6), Color("#D9702E") if i % 2 == 0 else Color("#E8A93A"), time * 3.0 + i)
