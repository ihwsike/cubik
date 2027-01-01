extends BossScenery
## Harlequin: a travelling fair at midnight. The rides turn, but nobody rides them.

func _init() -> void:
	wood_tint = Color(0.60, 0.48, 0.68)
	felt_tint = Color(0.56, 0.48, 0.76)
	dust_color = Color(1.0, 0.86, 0.60)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 420), Color("#130F2E"), Color("#5B2F6E"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(70):
		c.draw_circle(Vector2(rng.randf() * 1152.0, rng.randf() * 340.0), rng.randf_range(0.6, 1.6), Color(1, 1, 0.92, rng.randf_range(0.3, 0.9)))
	glow(c, Vector2(980, 420), 220.0, Color(1.0, 0.55, 0.35, 0.4))
	# Roofs of far tents
	for t: Array in [[0, 380, 90], [120, 390, 80], [700, 386, 90]]:
		_tent(c, Vector2(t[0], 420), t[2], 420 - int(t[1]) + 40, Color("#4A2A5E"), Color("#33204A"))
	_tent(c, Vector2(1086, 424), 132.0, 118.0, Color("#C23A46"), Color("#EFE3CC"))
	_tent(c, Vector2(306, 440), 96.0, 100.0, Color("#3F5FA8"), Color("#EFE3CC"))
	# The ground and a fence with bulbs
	wash(c, Rect2(0, 414, 1152, 234), Color("#4A3350"), Color("#241A30"))
	blob(c, [Vector2(-40, 430), Vector2(400, 418), Vector2(840, 426), Vector2(1200, 414), Vector2(1200, 470), Vector2(-40, 470)], Color("#5B4060"))
	# A box office with a clown's mouth for a window
	box(c, 966, 364, 46, 60, Color("#D9A13C"))
	fill(c, [Vector2(958, 366), Vector2(989, 344), Vector2(1020, 366)], Color("#B32638"))
	box(c, 973, 380, 32, 18, Color("#1D1428"))
	for i in range(5):
		fill(c, [Vector2(974 + i * 6.2, 380), Vector2(980 + i * 6.2, 380), Vector2(977 + i * 6.2, 387)], Color("#F4EEE2"))
	# Popcorn, confetti and a lost balloon string
	for i in range(34):
		var at := Vector2(840 + fmod(i * 53.0, 312.0), 432 + fmod(i * 31.0, 66.0))
		c.draw_set_transform(at, i * 0.9)
		box(c, -3, -1.6, 6, 3.2, [Color("#E3B54B"), Color("#D6453A"), Color("#5FC7C9"), Color("#F4EEE2")][i % 4])
	c.draw_set_transform(Vector2.ZERO)


func _tent(c: CanvasItem, at: Vector2, wide: float, tall: float, one: Color, two: Color) -> void:
	var top := at + Vector2(0, -tall)
	for i in range(8):
		var a := lerpf(-0.5, 0.5, i / 8.0) * wide
		var b := lerpf(-0.5, 0.5, (i + 1) / 8.0) * wide
		var color := one if i % 2 == 0 else two
		fill(c, [top, at + Vector2(a * 1.10, -tall * 0.46), at + Vector2(b * 1.10, -tall * 0.46)], color)
		fill(c, [at + Vector2(a, -tall * 0.46), at + Vector2(b, -tall * 0.46), at + Vector2(b, 0), at + Vector2(a, 0)], color.darkened(0.15))
	fill(c, [at + Vector2(-wide * 0.10, 0), at + Vector2(-wide * 0.05, -tall * 0.34), at + Vector2(wide * 0.05, -tall * 0.34), at + Vector2(wide * 0.10, 0)], Color("#140E22"))
	c.draw_line(top, top + Vector2(0, -16), Color("#2A1D3A"), 2.4)


func paint_window(c: CanvasItem) -> void:
	for i in range(11):
		fill(c, [Vector2(108, -40), Vector2(i * 24.0 - 24, 98), Vector2(i * 24.0, 98)], Color("#C23A46") if i % 2 == 0 else Color("#EFE3CC"))
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color(0.10, 0.05, 0.16, 0.65), Color(0.10, 0.05, 0.16, 0.25))


func paint_live(c: CanvasItem, time: float) -> void:
	var hub := Vector2(902, 338) # the big wheel
	for side: float in [-1.0, 1.0]:
		c.draw_line(hub, hub + Vector2(side * 34, 88), Color("#2A1D3A"), 5.0, true)
	c.draw_arc(hub, 62.0, 0.0, TAU, 48, Color("#8A5A9E"), 4.0, true)
	c.draw_arc(hub, 52.0, 0.0, TAU, 44, Color("#6B4582"), 2.4, true)
	for i in range(10):
		var d := Vector2.from_angle(time * 0.22 + TAU * i / 10.0)
		c.draw_line(hub, hub + d * 62.0, Color("#6B4582"), 2.4, true)
		var seat := hub + d * 62.0
		var is_lit := int(time * 3.0 + i) % 3 == 0
		glow(c, seat, 13.0, Color(1.0, 0.85, 0.45, 0.75 if is_lit else 0.25))
		c.draw_circle(seat, 3.0, Color("#FFF1B8") if is_lit else Color("#C9942E"))
		box(c, seat.x - 6, seat.y + 4, 12, 8, [Color("#D6453A"), Color("#5FC7C9"), Color("#E3B54B")][i % 3])
	c.draw_circle(hub, 7.0, Color("#E3B54B"))
	var string := PackedVector2Array() # a garland
	for i in range(17):
		string.append(Vector2(836 + i * 20.0, 262 + 15.0 * sin(PI * fmod(i / 4.0, 1.0)) + 2.0 * sin(time * 1.4 + i)))
	c.draw_polyline(string, Color("#1D1428"), 2.0, true)
	for i in range(1, 17):
		var on := int(time * 4.0 + i) % 2 == 0
		var color: Color = [Color("#FFD75E"), Color("#FF7A6B"), Color("#7FE3D2")][i % 3]
		glow(c, string[i] + Vector2(0, 5), 12.0, Color(color, 0.6 if on else 0.2))
		c.draw_circle(string[i] + Vector2(0, 5), 3.4, color if on else color.darkened(0.4))
	for i in range(3): # balloons
		var at := Vector2(1044 + i * 26.0 + sin(time * 0.9 + i) * 8.0, 312 - i % 2 * 16.0 + sin(time * 1.3 + i * 2.0) * 8.0)
		c.draw_line(at + Vector2(0, 12), at + Vector2(sin(time + i) * 5.0, 44), Color("#D9C9EC", 0.7), 1.4, true)
		oval(c, at, Vector2(9.5, 12), [Color("#D6453A"), Color("#E3B54B"), Color("#5FC7C9")][i])
		oval(c, at + Vector2(-3, -4), Vector2(2.4, 3.6), Color(1, 1, 1, 0.55))
