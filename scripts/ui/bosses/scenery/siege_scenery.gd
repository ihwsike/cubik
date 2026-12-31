extends BossScenery
## Black knight: a fortress that burns in the night after his assault.

func _init() -> void:
	wood_tint = Color(0.58, 0.48, 0.58)
	felt_tint = Color(0.52, 0.46, 0.62)
	dust_color = Color(1.0, 0.60, 0.30)
	dust_drift = Vector2(2.0, -4.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 300), Color("#0F1024"), Color("#33234A"))
	wash(c, Rect2(0, 300, 1152, 124), Color("#33234A"), Color("#B4492F"))
	glow(c, Vector2(960, 410), 230.0, Color(1.0, 0.45, 0.16, 0.6))
	glow(c, Vector2(310, 420), 140.0, Color(1.0, 0.45, 0.16, 0.4))
	# The fortress against the fire
	var wall := Color("#231B33")
	var lit := Color("#4A2F42")
	box(c, 846, 330, 306, 96, wall)
	for x in range(846, 1152, 18):
		box(c, x, 320, 11, 12, wall)
	for t: Array in [[866, 268, 36], [950, 244, 44], [1048, 258, 40], [1118, 282, 34]]:
		box(c, t[0], t[1], t[2], 424 - int(t[1]), wall)
		box(c, t[0], t[1], 6, 424 - int(t[1]), lit)
		for k in range(3):
			box(c, t[0] - 4 + k * (float(t[2]) + 8) / 3.0, t[1] - 10, float(t[2]) / 4.4, 11, wall)
	# A breach in the wall
	fill(c, [Vector2(1000, 426), Vector2(1004, 372), Vector2(1014, 346), Vector2(1024, 356), Vector2(1036, 334), Vector2(1044, 366), Vector2(1052, 426)], Color("#F2873A"))
	fill(c, [Vector2(1010, 426), Vector2(1016, 384), Vector2(1026, 366), Vector2(1036, 380), Vector2(1042, 426)], Color("#FFD37A"))
	for w: Vector2 in [Vector2(880, 290), Vector2(968, 270), Vector2(968, 300), Vector2(1064, 284), Vector2(1132, 306), Vector2(896, 350), Vector2(1088, 352)]:
		box(c, w.x, w.y, 7, 13, Color("#FFB04D"))
	# The scorched ground
	blob(c, [Vector2(-40, 428), Vector2(280, 410), Vector2(840, 420), Vector2(1200, 408), Vector2(1200, 720), Vector2(-40, 720)], Color("#2C2030"))
	blob(c, [Vector2(-40, 590), Vector2(320, 576), Vector2(840, 596), Vector2(1200, 580), Vector2(1200, 740), Vector2(-40, 740)], Color("#1E1624"))
	# Spears, arrows and a torn banner
	for s: Array in [[884, 430, -0.2, 58.0], [908, 434, 0.12, 48.0], [1120, 432, 0.22, 62.0], [300, 608, -0.15, 56.0]]:
		c.draw_set_transform(Vector2(s[0], s[1]), s[2])
		stroke(c, [Vector2(0, 0), Vector2(0, -float(s[3]))], 3.4, Color("#6B4A34"))
		fill(c, [Vector2(-5, -float(s[3])), Vector2(0, -float(s[3]) - 15), Vector2(5, -float(s[3]))], Color("#9AA3B4"))
	for i in range(7):
		c.draw_set_transform(Vector2(940 + i * 26, 430 + (i % 3) * 7), 0.35 - (i % 4) * 0.2)
		stroke(c, [Vector2(0, 0), Vector2(0, -19)], 1.8, Color("#8A6A50"))
		fill(c, [Vector2(-4, -22), Vector2(0, -16), Vector2(4, -22)], Color("#C9B99A"))
	c.draw_set_transform(Vector2.ZERO)
	# A ruined cart wheel
	c.draw_arc(Vector2(1084, 424), 19.0, PI * 0.95, TAU + 0.15, 20, Color("#6B4A34"), 5.0)
	for i in range(4):
		stroke(c, [Vector2(1084, 424), Vector2(1084, 424) + Vector2.from_angle(PI + 0.25 + i * 0.85) * 18.0], 2.6, Color("#6B4A34"))


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#1C1734"), Color("#C2552F"))
	glow(c, Vector2(108, 92), 90.0, Color(1.0, 0.6, 0.25, 0.5))
	for t: Array in [[0, 34, 30], [36, 50, 24], [156, 44, 26], [186, 26, 34]]:
		box(c, t[0], t[1], t[2], 98, Color("#231B33"))
		for k in range(3):
			box(c, t[0] + k * float(t[2]) / 2.6, t[1] - 7, float(t[2]) / 4.6, 8, Color("#231B33"))
	box(c, 0, 82, 216, 18, Color("#2C2030"))


func paint_live(c: CanvasItem, time: float) -> void:
	for f: Array in [[884, 262, 17.0], [972, 236, 22.0], [1068, 250, 19.0], [916, 424, 14.0], [1136, 276, 14.0], [312, 424, 17.0]]:
		flame(c, Vector2(f[0], f[1]), f[2], time, f[0] * 0.1)
	for s: Array in [[972, 214], [1068, 230], [884, 244]]:
		smoke(c, Vector2(s[0], s[1]), time, Color(0.10, 0.08, 0.14, 0.55), 80.0, 34.0)
	for i in range(18): # embers
		var age := fmod(time * (0.17 + 0.03 * (i % 4)) + i * 0.113, 1.0)
		c.draw_circle(Vector2(846 + fmod(i * 73.0, 300.0) + 26.0 * age + sin(time * 2.0 + i) * 7.0, 424 - 160.0 * age), 2.3 * (1.0 - age) + 0.6, Color(1.0, 0.68, 0.26, sin(PI * age)))
	var top := Vector2(1118, 372) # a torn banner on the spear
	var upper: Array = []
	var lower: Array = []
	for i in range(7):
		var s := i / 6.0
		var y := sin(time * 4.4 - s * 4.4) * 4.0 * s
		upper.append(top + Vector2(-36.0 * s, y))
		lower.push_front(top + Vector2(-36.0 * s + (3.0 if i % 2 == 0 else -2.0), y + 24.0 - (8.0 if i % 2 == 1 else 0.0)))
	fill(c, upper + lower, Color("#5B2F7A"))
