extends BossScenery
## Mummy: the burial chamber of a pyramid.

const SAND := Color("#D9B06A")
const GLYPH := Color("#7A4A2A")


func _init() -> void:
	wood_tint = Color(0.80, 0.66, 0.44)
	felt_tint = Color(0.66, 0.72, 0.54)
	dust_color = Color(1.0, 0.85, 0.50)


func paint_room(c: CanvasItem) -> void:
	masonry(c, Rect2(0, 0, 1152, 416), Vector2(74, 34), Color("#C2935A"), Color("#74502F"), 17)
	wash(c, Rect2(0, 0, 1152, 416), Color(0.12, 0.06, 0.04, 0.70), Color(0.20, 0.10, 0.04, 0.10))
	# A frieze of hieroglyphs
	box(c, 0, 288, 1152, 40, Color("#D8AE70"))
	box(c, 0, 284, 1152, 5, Color("#2F6F8E"))
	box(c, 0, 327, 1152, 5, Color("#A8402E"))
	for i in range(40):
		_glyph(c, Vector2(14 + i * 29.0, 308), i % 6)
	# Columns with lotus tops
	for x: float in [858.0, 1002.0, 1140.0, 306.0]:
		_column(c, x)
	# The golden sarcophagus against the wall
	c.draw_set_transform(Vector2(1072, 414), 0.05)
	fill(c, [Vector2(-28, 0), Vector2(-34, -66), Vector2(-26, -98), Vector2(-14, -112), Vector2(14, -112), Vector2(26, -98), Vector2(34, -66), Vector2(28, 0)], Color("#8A5A22"))
	fill(c, [Vector2(-22, -4), Vector2(-28, -64), Vector2(-20, -94), Vector2(-11, -105), Vector2(11, -105), Vector2(20, -94), Vector2(28, -64), Vector2(22, -4)], Color("#E3AE42"))
	oval(c, Vector2(0, -88), Vector2(11, 13), Color("#F3CF86"))
	for i in range(5):
		box(c, -20 + i, -66 + i * 12.0, 40 - i * 2, 6, Color("#2F5F9E") if i % 2 == 0 else Color("#A8402E"))
	for side: float in [-1.0, 1.0]:
		c.draw_circle(Vector2(side * 4, -89), 1.8, Color("#2A1D14"))
	c.draw_set_transform(Vector2.ZERO)
	# Sand on the floor
	wash(c, Rect2(0, 412, 1152, 236), Color("#D3A560"), Color("#8A5E34"))
	blob(c, [Vector2(-40, 440), Vector2(180, 420), Vector2(420, 440), Vector2(800, 432), Vector2(930, 412), Vector2(1040, 430), Vector2(1200, 414), Vector2(1200, 520), Vector2(-40, 520)], SAND)
	blob(c, [Vector2(-40, 600), Vector2(300, 582), Vector2(840, 604), Vector2(1200, 588), Vector2(1200, 740), Vector2(-40, 740)], Color("#B98A4C"))
	# Jars and gold
	for s: Array in [[886, 422, 1.0], [912, 428, 0.8], [318, 606, 1.0]]:
		_jar(c, Vector2(s[0], s[1]), s[2])
	for i in range(9):
		oval(c, Vector2(944 + (i * 17) % 46, 424 + (i % 3) * 4), Vector2(5, 3.4), Color("#F6CF5A") if i % 2 == 0 else Color("#C9942E"))
	# Torch holders
	for x: float in [930.0, 344.0]:
		fill(c, [Vector2(x - 5, 344), Vector2(x + 5, 344), Vector2(x + 3, 374), Vector2(x - 3, 374)], Color("#5C3A20"))


func _glyph(c: CanvasItem, at: Vector2, kind: int) -> void:
	match kind:
		0: # an eye
			oval(c, at, Vector2(9, 5), GLYPH)
			oval(c, at, Vector2(6, 3), Color("#D8AE70"))
			c.draw_circle(at, 2.2, GLYPH)
			stroke(c, [at + Vector2(-2, 5), at + Vector2(-4, 11)], 2.0, GLYPH)
		1: # an ankh
			c.draw_arc(at + Vector2(0, -6), 4.4, 0.0, TAU, 14, GLYPH, 2.6)
			stroke(c, [at + Vector2(0, -2), at + Vector2(0, 11)], 2.8, GLYPH)
			stroke(c, [at + Vector2(-6, 1), at + Vector2(6, 1)], 2.8, GLYPH)
		2: # a bird
			fill(c, [at + Vector2(-8, 8), at + Vector2(-5, -4), at + Vector2(0, -10), at + Vector2(7, -9), at + Vector2(3, -5), at + Vector2(6, 4), at + Vector2(1, 8)], GLYPH)
		3: # water
			for k in range(3):
				stroke(c, [at + Vector2(-9, -6 + k * 6), at + Vector2(-5, -9 + k * 6), at + Vector2(0, -6 + k * 6), at + Vector2(5, -9 + k * 6), at + Vector2(9, -6 + k * 6)], 2.0, GLYPH)
		4: # the sun
			c.draw_circle(at, 6.0, Color("#A8402E"))
			c.draw_arc(at, 10.0, 0.0, TAU, 18, GLYPH, 2.0)
		5: # a snake
			stroke(c, [at + Vector2(-9, 9), at + Vector2(-3, 3), at + Vector2(3, 9), at + Vector2(8, 1), at + Vector2(3, -7), at + Vector2(9, -10)], 2.8, GLYPH)


func _column(c: CanvasItem, x: float) -> void:
	box(c, x - 15, 170, 30, 246, Color("#CF9F62"))
	box(c, x + 5, 170, 10, 246, Color("#9A6D3C"))
	for y: float in [236.0, 262.0, 350.0, 384.0]:
		box(c, x - 16, y, 32, 7, Color("#2F6F8E") if int(y) % 4 == 0 else Color("#A8402E"))
	fill(c, [Vector2(x - 15, 236), Vector2(x - 27, 206), Vector2(x + 27, 206), Vector2(x + 15, 236)], Color("#4E8E6A"))
	box(c, x - 22, 404, 44, 13, Color("#B98A52"))


func _jar(c: CanvasItem, at: Vector2, size: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2.ONE * size)
	blob(c, [Vector2(-10, 0), Vector2(-15, -18), Vector2(-9, -34), Vector2(9, -34), Vector2(15, -18), Vector2(10, 0)], Color("#B8643A"))
	box(c, -14, -22, 28, 5, Color("#2F6F8E"))
	oval(c, Vector2(0, -38), Vector2(9, 7), Color("#E3AE42"))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	masonry(c, Rect2(Vector2.ZERO, WINDOW), Vector2(44, 20), Color("#C2935A"), Color("#74502F"), 6)
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color(0.12, 0.06, 0.04, 0.55), Color(0.2, 0.1, 0.04, 0.30))
	box(c, 0, 18, 216, 34, Color("#D8AE70"))
	for i in range(8):
		_glyph(c, Vector2(14 + i * 27.0, 35), (i * 5 + 1) % 6)
	blob(c, [Vector2(-20, 90), Vector2(60, 78), Vector2(150, 88), Vector2(240, 76), Vector2(240, 130), Vector2(-20, 130)], SAND)


func paint_live(c: CanvasItem, time: float) -> void:
	flame(c, Vector2(930, 344), 14.0, time, 0.4)
	flame(c, Vector2(344, 344), 14.0, time, 2.2)
	for i in range(3): # sand pours from the ceiling
		var x: float = [974.0, 1112.0, 880.0][i]
		c.draw_line(Vector2(x, 240), Vector2(x, 424), Color(0.95, 0.80, 0.50, 0.5 + 0.2 * sin(time * 3.0 + i)), 3.0 + sin(time * 5.0 + i), true)
		oval(c, Vector2(x, 426), Vector2(15 + 2.0 * sin(time * 2.0 + i), 5), Color("#EBCB88"))
	var walk := fmod(time * 0.05, 1.0) # a scarab crosses the sand
	var at := Vector2(lerpf(860.0, 1150.0, walk), 440.0 + sin(walk * 30.0) * 3.0)
	oval(c, at, Vector2(8, 5.4), Color("#1D3A34"))
	c.draw_line(at + Vector2(-7, 0), at + Vector2(7, 0), Color("#4FA88A"), 1.4)
	for k in range(3):
		var step := sin(time * 16.0 + k * 2.0) * 2.4
		c.draw_line(at + Vector2(-4 + k * 4, 4), at + Vector2(-6 + k * 5 + step, 8), Color("#1D3A34"), 1.6)
