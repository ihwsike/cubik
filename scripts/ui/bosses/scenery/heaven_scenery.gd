extends BossScenery
## Archangel: the gates of heaven in a storm of his wrath.

func _init() -> void:
	wood_tint = Color(0.82, 0.74, 0.62)
	felt_tint = Color(0.72, 0.72, 0.86)
	dust_color = Color(1.0, 0.95, 0.70)
	dust_drift = Vector2(0.0, -3.0)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 300), Color("#3A3F6E"), Color("#B98AA0"))
	wash(c, Rect2(0, 300, 1152, 130), Color("#B98AA0"), Color("#FFE2A0"))
	glow(c, Vector2(1000, 400), 260.0, Color(1.0, 0.92, 0.60, 0.8))
	# Rays of light
	for i in range(9):
		var a := lerpf(PI + 0.25, TAU - 0.25, i / 8.0)
		var d := Vector2.from_angle(a)
		var n := d.orthogonal() * 24.0
		c.draw_polygon(PackedVector2Array([Vector2(1000, 420), Vector2(1000, 420) + d * 330.0 + n, Vector2(1000, 420) + d * 330.0 - n]), PackedColorArray([Color(1, 0.96, 0.72, 0.42), Color(1, 0.96, 0.72, 0.0), Color(1, 0.96, 0.72, 0.0)]))
	# The golden gates, thrown open
	var gold := Color("#E3AE42")
	var dark := Color("#9C6A25")
	for x: float in [868.0, 1126.0]:
		box(c, x - 15, 268, 30, 160, Color("#F1E8D4"))
		box(c, x + 5, 268, 10, 160, Color("#C9BBA0"))
		for dx: float in [-8.0, 0.0]:
			stroke(c, [Vector2(x + dx, 284), Vector2(x + dx, 414)], 2.0, Color("#C9BBA0"))
		box(c, x - 21, 262, 42, 12, gold)
		box(c, x - 21, 416, 42, 12, gold)
		c.draw_circle(Vector2(x, 248), 12.0, gold)
		c.draw_circle(Vector2(x - 3, 245), 4.0, Color("#FFF1B8"))
	for side: Array in [[884.0, 1.0], [1110.0, -1.0]]:
		var x: float = side[0]
		var s: float = side[1]
		for k in range(5):
			var px := x + s * (5.0 + k * 8.6)
			var top := 300.0 - 13.0 * sin(k * 0.6)
			stroke(c, [Vector2(px, top), Vector2(px, 424 - k * 2.0)], 3.4, gold if k % 2 == 0 else dark)
			fill(c, [Vector2(px - 5, top), Vector2(px, top - 14), Vector2(px + 5, top)], gold)
		for y: float in [330.0, 392.0]:
			stroke(c, [Vector2(x + s * 2, y), Vector2(x + s * 42, y - 3)], 3.4, gold)
		c.draw_arc(Vector2(x + s * 22, 361), 12.0, 0.0, TAU, 22, gold, 3.4)
	# Clouds instead of a floor
	for row in range(4):
		var y := 430.0 + row * 46.0
		var tone: Color = [Color("#FFF3D6"), Color("#EADBE0"), Color("#CDBFD6"), Color("#A99CC0")][row]
		for i in range(-1, 15):
			var x := i * 88.0 + row * 37.0
			oval(c, Vector2(x, y + 12), Vector2(66, 34), tone)
			oval(c, Vector2(x + 30, y - 8), Vector2(42, 28), tone.lightened(0.12))
	box(c, 0, 600, 1152, 48, Color("#A99CC0"))
	# Storm clouds above
	for cloud: Array in [[840, 236, 70], [930, 222, 82], [1030, 234, 78], [1124, 224, 76], [310, 236, 90]]:
		oval(c, Vector2(cloud[0], cloud[1]), Vector2(cloud[2], 24), Color("#3B3558"))
		oval(c, Vector2(cloud[0] + 14, cloud[1] + 9), Vector2(cloud[2] * 0.7, 17), Color("#524870"))


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#8E7FA6"), Color("#FFE6AE"))
	glow(c, Vector2(108, 60), 110.0, Color(1.0, 0.95, 0.70, 0.7))
	for i in range(6):
		oval(c, Vector2(i * 44.0, 90), Vector2(34, 20), Color("#FFF3D6") if i % 2 == 0 else Color("#EADBE0"))


func paint_live(c: CanvasItem, time: float) -> void:
	var beat := fmod(time, 2.6) # lightning in the clouds
	if beat < 0.22:
		var nr := floorf(time / 2.6)
		var x := 850.0 + fmod(nr * 97.0, 280.0)
		var points := PackedVector2Array([Vector2(x, 240)])
		for i in range(1, 7):
			points.append(Vector2(x + sin(nr * 5.0 + i * 2.6) * 17.0, 240 + i * 23.0))
		glow(c, Vector2(x, 262), 120.0, Color(0.9, 0.92, 1.0, 0.55 * (1.0 - beat / 0.22)))
		c.draw_polyline(points, Color(0.85, 0.88, 1.0, 0.6), 9.0, true)
		c.draw_polyline(points, Color.WHITE, 3.4, true)
	for i in range(7): # feathers fall
		var age := fmod(time * (0.07 + 0.01 * (i % 3)) + i * 0.143, 1.0)
		var at := Vector2(850 + fmod(i * 71.0, 290.0) + sin(time * 1.2 + i * 1.8) * 20.0, 256 + 176.0 * age)
		var turn := sin(time * 1.2 + i * 1.8) * 0.9
		oval(c, at, Vector2(9, 3.2), Color(1.0, 0.99, 0.94, sin(PI * age)), turn)
		c.draw_line(at - Vector2.from_angle(turn) * 11.0, at + Vector2.from_angle(turn) * 8.0, Color(0.80, 0.72, 0.60, sin(PI * age)), 1.2, true)
	for i in range(5): # mist
		var x := fmod(time * (9.0 + i % 3 * 4.0) + i * 280.0, 1500.0) - 180.0
		c.draw_set_transform(Vector2(x, 424 + (i % 3) * 13.0), 0.0, Vector2(1.0, 0.18))
		glow(c, Vector2.ZERO, 170.0, Color(1.0, 0.97, 0.86, 0.45))
	c.draw_set_transform(Vector2.ZERO)
