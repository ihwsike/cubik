extends BossScenery
## Clockmaker: inside the clock tower, behind the huge glass dial.

const BRASS := Color("#B98338")
const IRON := Color("#5A6271")


func _init() -> void:
	wood_tint = Color(0.74, 0.62, 0.48)
	felt_tint = Color(0.62, 0.70, 0.60)
	dust_color = Color(1.0, 0.86, 0.55)


func paint_room(c: CanvasItem) -> void:
	masonry(c, Rect2(0, 0, 1152, 420), Vector2(52, 24), Color("#7A5B48"), Color("#3E2C28"), 14)
	wash(c, Rect2(0, 0, 1152, 420), Color(0.10, 0.06, 0.08, 0.62), Color(0.14, 0.08, 0.06, 0.12))
	# The dial of the tower seen from inside: sunset light comes through
	glow(c, Vector2(924, 330), 190.0, Color(1.0, 0.80, 0.42, 0.55))
	c.draw_circle(Vector2(924, 332), 80.0, Color("#3B2A26"))
	c.draw_circle(Vector2(924, 332), 72.0, Color("#F7DDA0"))
	c.draw_circle(Vector2(924, 332), 64.0, Color("#FBEBC2"))
	for i in range(12):
		var d := Vector2.from_angle(TAU * i / 12.0)
		stroke(c, [Vector2(924, 332) + d * 60.0, Vector2(924, 332) + d * (46.0 if i % 3 == 0 else 52.0)], 5.0 if i % 3 == 0 else 3.0, Color("#4A3430"))
	# Beams
	for x: float in [842.0, 1006.0, 1146.0]:
		box(c, x - 8, 150, 16, 272, Color("#5B3B28"))
		box(c, x + 2, 150, 6, 272, Color("#432A1E"))
	box(c, 836, 236, 320, 14, Color("#5B3B28"))
	fill(c, [Vector2(1014, 330), Vector2(1014, 316), Vector2(1080, 250), Vector2(1096, 250)], Color("#4C3022"))
	# Planks of the floor
	wash(c, Rect2(0, 418, 1152, 230), Color("#8A5A38"), Color("#4C2E22"))
	for i in range(-14, 15):
		stroke(c, [Vector2(576 + i * 62.0, 418), Vector2(576 + i * 146.0, 648)], 2.4, Color("#4C2E22"))
	box(c, 0, 414, 1152, 6, Color("#3C241B"))
	# A workbench with small clocks
	box(c, 1050, 388, 92, 8, Color("#9A6A40"))
	for x: float in [1056.0, 1128.0]:
		box(c, x, 395, 7, 24, Color("#5B3B28"))
	for s: Array in [[1070, 376, 11], [1096, 379, 8]]:
		c.draw_circle(Vector2(s[0], s[1]), s[2], BRASS)
		c.draw_circle(Vector2(s[0], s[1]), s[2] - 3.0, Color("#FBF3DB"))
		stroke(c, [Vector2(s[0], s[1]), Vector2(s[0], s[1] - s[2] * 0.5)], 1.6, Color("#2A1D1A"))
	box(c, 1112, 366, 20, 22, Color("#7A3B2E"))
	fill(c, [Vector2(1108, 367), Vector2(1122, 354), Vector2(1136, 367)], Color("#54261F"))
	# Weights on chains
	for x: float in [872.0, 312.0]:
		stroke(c, [Vector2(x, 150), Vector2(x, 380)], 2.2, IRON)
		box(c, x - 8, 380, 16, 26, BRASS)
		box(c, x + 2, 380, 6, 26, BRASS.darkened(0.3))


func paint_window(c: CanvasItem) -> void:
	masonry(c, Rect2(Vector2.ZERO, WINDOW), Vector2(34, 16), Color("#7A5B48"), Color("#3E2C28"), 5)
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color(0.10, 0.06, 0.08, 0.5), Color(0.14, 0.08, 0.06, 0.3))
	_gear(c, Vector2(26, 34), 30.0, 12, 0.2, BRASS.darkened(0.15))
	_gear(c, Vector2(188, 60), 34.0, 14, 0.0, IRON)
	_gear(c, Vector2(150, 18), 20.0, 10, 0.3, BRASS.darkened(0.3))


static func _gear(c: CanvasItem, at: Vector2, radius: float, teeth: int, turn: float, color: Color) -> void:
	var ring := PackedVector2Array()
	for i in range(teeth * 4):
		ring.append(at + Vector2.from_angle(turn + TAU * i / (teeth * 4.0)) * radius * (1.0 if i % 4 < 2 else 0.84))
	c.draw_colored_polygon(ring, color)
	c.draw_circle(at, radius * 0.62, color.darkened(0.35))
	for i in range(4):
		var d := Vector2.from_angle(turn + TAU * i / 4.0)
		c.draw_line(at - d * radius * 0.7, at + d * radius * 0.7, color, radius * 0.14)
	c.draw_circle(at, radius * 0.20, color.lightened(0.2))


func paint_live(c: CanvasItem, time: float) -> void:
	_gear(c, Vector2(1086, 300), 44.0, 16, time * 0.35, BRASS)
	_gear(c, Vector2(1030, 348), 25.0, 9, -time * 0.62 + 0.2, IRON)
	_gear(c, Vector2(1132, 348), 22.0, 8, -time * 0.70, Color("#8A5A32"))
	_gear(c, Vector2(312, 300), 34.0, 12, time * 0.4, BRASS.darkened(0.15))
	var center := Vector2(924, 332) # the hands of the big dial
	for hand: Array in [[time * 0.10 - 2.2, 34.0, 7.0], [time * 0.55 + 0.6, 52.0, 4.6]]:
		var d := Vector2.from_angle(hand[0])
		c.draw_line(center - d * 12.0, center + d * float(hand[1]), Color("#3B2A26"), hand[2], true)
	c.draw_circle(center, 6.0, Color("#3B2A26"))
	var swing := sin(time * 1.8) * 0.34 # the pendulum
	var bob := Vector2(980, 250) + Vector2.DOWN.rotated(swing) * 132.0
	c.draw_line(Vector2(980, 250), bob, Color("#D9A64A"), 4.0, true)
	c.draw_circle(bob, 15.0, Color("#8F6126"))
	c.draw_circle(bob - Vector2(1.5, 1.5), 12.0, Color("#E3B354"))
