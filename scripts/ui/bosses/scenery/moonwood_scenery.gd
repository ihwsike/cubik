extends BossScenery
## Werewolf: a clearing in a pine forest under a huge full moon.

func _init() -> void:
	wood_tint = Color(0.50, 0.58, 0.62)
	felt_tint = Color(0.44, 0.62, 0.62)
	dust_color = Color(0.72, 1.0, 0.86)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 430), Color("#0E2536"), Color("#3E7C80"))
	glow(c, Vector2(898, 340), 170.0, Color(0.95, 1.0, 0.85, 0.65))
	c.draw_circle(Vector2(898, 340), 48.0, Color("#F3F1D2"))
	for crater: Vector3 in [Vector3(882, 326, 8), Vector3(912, 350, 10), Vector3(892, 360, 6), Vector3(916, 322, 5)]:
		c.draw_circle(Vector2(crater.x, crater.y), crater.z, Color("#DCDBB6"))
	# Three rows of pines
	for row in range(3):
		var tone: Color = [Color("#2B5F66"), Color("#1C4650"), Color("#12323C")][row]
		var step: float = [46.0, 62.0, 96.0][row]
		for i in range(int(1300.0 / step)):
			var x := i * step - 30.0 + fmod(i * 17.0 + row * 23.0, 20.0)
			if row > 0 and x > 832.0 and x < 968.0: # the clearing with the moon
				continue
			_pine(c, Vector2(x, 414.0 + row * 5.0), 70.0 + row * 34.0 + fmod(i * 29.0, 26.0), tone)
	blob(c, [Vector2(-40, 424), Vector2(300, 406), Vector2(840, 416), Vector2(1000, 402), Vector2(1200, 414), Vector2(1200, 720), Vector2(-40, 720)], Color("#1F4A48"))
	blob(c, [Vector2(-40, 590), Vector2(300, 576), Vector2(840, 594), Vector2(1200, 580), Vector2(1200, 740), Vector2(-40, 740)], Color("#143633"))
	# A stump with claw marks, bones and a path
	oval(c, Vector2(1010, 430), Vector2(92, 11), Color("#3C6A5C"))
	fill(c, [Vector2(1062, 424), Vector2(1068, 386), Vector2(1104, 384), Vector2(1112, 424)], Color("#5B4438"))
	oval(c, Vector2(1086, 385), Vector2(18, 6), Color("#B49670"))
	c.draw_arc(Vector2(1086, 385), 8.0, 0.0, TAU, 16, Color("#8A6B4C"), 1.6)
	for i in range(3):
		stroke(c, [Vector2(1078 + i * 8, 394), Vector2(1074 + i * 8, 412)], 2.4, Color("#2A1C18"))
	for s: Array in [[960, 424, 0.3], [984, 432, -0.4]]:
		c.draw_set_transform(Vector2(s[0], s[1]), s[2])
		stroke(c, [Vector2(-10, 0), Vector2(10, 0)], 4.0, Color("#DCD3B8"))
		for x: float in [-11.0, 11.0]:
			c.draw_circle(Vector2(x, -2.4), 3.0, Color("#DCD3B8"))
			c.draw_circle(Vector2(x, 2.4), 3.0, Color("#DCD3B8"))
	c.draw_set_transform(Vector2.ZERO)


func _pine(c: CanvasItem, at: Vector2, tall: float, tone: Color) -> void:
	box(c, at.x - 3, at.y - tall * 0.2, 6, tall * 0.2 + 4, tone.darkened(0.35))
	for k in range(4):
		var y := at.y - tall * (0.12 + 0.21 * k)
		var w := tall * (0.27 - 0.052 * k)
		fill(c, [Vector2(at.x - w, y), Vector2(at.x, y - tall * 0.34), Vector2(at.x + w, y), Vector2(at.x + w * 0.4, y - 3), Vector2(at.x, y + 2), Vector2(at.x - w * 0.4, y - 3)], tone)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#143246"), Color("#4C8C8C"))
	for i in range(9):
		_pine(c, Vector2(i * 27.0, 92), 58.0 + (i % 3) * 14.0, Color("#1C4650") if i % 2 == 0 else Color("#2B5F66"))
	box(c, 0, 86, 216, 14, Color("#1F4A48"))


func paint_live(c: CanvasItem, time: float) -> void:
	for i in range(6): # fog
		var x := fmod(time * (8.0 + i % 3 * 4.0) + i * 250.0, 1500.0) - 180.0
		c.draw_set_transform(Vector2(x, 408 + (i % 3) * 12.0), 0.0, Vector2(1.0, 0.17))
		glow(c, Vector2.ZERO, 170.0, Color(0.72, 0.95, 0.90, 0.36))
	c.draw_set_transform(Vector2.ZERO)
	for i in range(3): # eyes in the dark
		var wink := 1.0 if fmod(time * 0.5 + i * 0.37, 1.0) > 0.09 else 0.12
		var at := Vector2([1122, 868, 306][i], [368, 396, 400][i])
		for side: float in [-1.0, 1.0]:
			oval(c, at + Vector2(side * 5.5, 0), Vector2(3.4, 2.8 * wink), Color("#F7DB5E"))
	for i in range(9): # fireflies
		var at := Vector2(850 + fmod(i * 73.0, 290.0) + sin(time * 0.9 + i * 2.0) * 14.0, 330 + fmod(i * 37.0, 86.0) + sin(time * 1.3 + i) * 8.0)
		glow(c, at, 9.0, Color(0.75, 1.0, 0.5, 0.35 + 0.35 * sin(time * 3.0 + i * 1.8)))
		c.draw_circle(at, 1.4, Color(0.9, 1.0, 0.7))
	for i in range(2): # clouds over the moon
		var x := 850.0 + fmod(time * 6.0 + i * 170.0, 330.0)
		oval(c, Vector2(x, 322 + i * 26.0), Vector2(46, 6), Color(0.20, 0.42, 0.48, 0.6))
