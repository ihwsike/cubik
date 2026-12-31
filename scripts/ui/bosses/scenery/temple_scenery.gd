extends BossScenery
## Gorgon: a ruined temple by the sea, full of people who have looked at her.

const MARBLE := Color("#E3DCCB")
const MARBLE_SHADE := Color("#A79E90")
const STONE := Color("#A5A29A")
const STONE_SHADE := Color("#76736E")


func _init() -> void:
	wood_tint = Color(0.70, 0.72, 0.60)
	felt_tint = Color(0.58, 0.76, 0.62)
	dust_color = Color(0.92, 1.0, 0.75)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, 260), Color("#5B7FA8"), Color("#E8B98A"))
	wash(c, Rect2(0, 260, 1152, 130), Color("#E8B98A"), Color("#F8DCA0"))
	glow(c, Vector2(1060, 372), 150.0, Color(1.0, 0.92, 0.62, 0.8))
	c.draw_circle(Vector2(1060, 376), 27.0, Color("#FFF3C8"))
	for cloud: Array in [[880, 300, 50], [990, 276, 60], [310, 290, 40]]:
		oval(c, Vector2(cloud[0], cloud[1]), Vector2(cloud[2], 6), Color("#FBE3BE", 0.8))
	# The sea and an island
	wash(c, Rect2(0, 384, 1152, 40), Color("#5E9FB0"), Color("#3F7C94"))
	fill(c, [Vector2(850, 388), Vector2(884, 366), Vector2(918, 374), Vector2(944, 388)], Color("#7F9A92"))
	# The temple: a row of columns under a broken roof
	box(c, 0, 230, 700, 16, MARBLE_SHADE)
	fill(c, [Vector2(820, 262), Vector2(956, 214), Vector2(1090, 262), Vector2(1074, 270), Vector2(1010, 262), Vector2(1000, 274), Vector2(836, 274)], MARBLE)
	box(c, 826, 270, 178, 13, MARBLE_SHADE)
	for s: Array in [[850, 282, 138], [908, 282, 138], [966, 282, 138], [1024, 344, 76], [1130, 318, 102], [306, 250, 170]]:
		_column(c, s[0], s[1], s[2])
	# Flagstones with grass in the cracks
	wash(c, Rect2(0, 416, 1152, 232), Color("#D2C7AF"), Color("#8E8674"))
	for i in range(-10, 11):
		stroke(c, [Vector2(576 + i * 88.0, 416), Vector2(576 + i * 200.0, 648)], 2.4, Color("#8E8674"))
	for y: float in [440.0, 486.0, 560.0]:
		stroke(c, [Vector2(0, y), Vector2(1152, y)], 2.4, Color("#8E8674"))
	for i in range(16):
		var at := Vector2(840 + fmod(i * 61.0, 312.0), 432 + fmod(i * 29.0, 60.0))
		for k in range(3):
			stroke(c, [at + Vector2(k * 3, 0), at + Vector2(k * 5 - 3, -8 - k % 2 * 3)], 1.8, Color("#5E8A4E"))
	# The victims
	_soldier(c, Vector2(1080, 428), 1.0)
	_runner(c, Vector2(886, 430), 0.92)
	_soldier(c, Vector2(316, 612), 0.95)


func _column(c: CanvasItem, x: float, y: float, tall: float) -> void:
	box(c, x - 13, y, 26, tall, MARBLE)
	for dx: float in [-6.0, 0.0, 6.0]:
		stroke(c, [Vector2(x + dx, y + 8), Vector2(x + dx, y + tall - 8)], 2.0, MARBLE_SHADE)
	box(c, x + 6, y, 7, tall, Color(MARBLE_SHADE, 0.7))
	if y > 300.0: # broken off
		fill(c, [Vector2(x - 13, y), Vector2(x - 6, y - 10), Vector2(x, y + 1), Vector2(x + 7, y - 7), Vector2(x + 13, y + 2), Vector2(x + 13, y + 8), Vector2(x - 13, y + 8)], MARBLE)
	else:
		box(c, x - 18, y - 6, 36, 9, MARBLE)
	box(c, x - 18, y + tall - 6, 36, 9, MARBLE)


## A stone warrior with a raised shield.
func _soldier(c: CanvasItem, at: Vector2, size: float) -> void:
	c.draw_set_transform(at, 0.04, Vector2.ONE * size)
	fill(c, [Vector2(-10, 0), Vector2(-11, -30), Vector2(-13, -56), Vector2(-6, -66), Vector2(9, -66), Vector2(14, -54), Vector2(12, -30), Vector2(13, 0), Vector2(4, 0), Vector2(2, -26), Vector2(-2, 0)], STONE)
	fill(c, [Vector2(3, -64), Vector2(9, -66), Vector2(14, -54), Vector2(12, -30), Vector2(13, 0), Vector2(7, 0)], STONE_SHADE)
	oval(c, Vector2(0, -76), Vector2(9, 11), STONE)
	fill(c, [Vector2(-10, -76), Vector2(-8, -90), Vector2(2, -96), Vector2(12, -88), Vector2(10, -74), Vector2(5, -80), Vector2(-5, -80)], STONE_SHADE)
	stroke(c, [Vector2(-2, -96), Vector2(8, -100), Vector2(16, -90)], 4.4, STONE_SHADE)
	oval(c, Vector2(-15, -48), Vector2(12, 16), STONE_SHADE)
	oval(c, Vector2(-16, -48), Vector2(8, 11), STONE)
	stroke(c, [Vector2(13, -54), Vector2(24, -66), Vector2(26, -100)], 5.0, STONE)
	stroke(c, [Vector2(26, -20), Vector2(26, -112)], 3.0, STONE_SHADE)
	c.draw_set_transform(Vector2.ZERO)


## Somebody who tried to run away.
func _runner(c: CanvasItem, at: Vector2, size: float) -> void:
	c.draw_set_transform(at, 0.10, Vector2.ONE * size)
	stroke(c, [Vector2(-2, -34), Vector2(-14, -18), Vector2(-20, 0)], 8.0, STONE)
	stroke(c, [Vector2(2, -34), Vector2(14, -20), Vector2(8, 0)], 8.0, STONE_SHADE)
	fill(c, [Vector2(-9, -32), Vector2(-6, -62), Vector2(8, -62), Vector2(11, -32)], STONE)
	oval(c, Vector2(4, -73), Vector2(9, 10), STONE)
	stroke(c, [Vector2(6, -58), Vector2(20, -66), Vector2(28, -80)], 6.0, STONE)
	stroke(c, [Vector2(-5, -58), Vector2(-17, -48), Vector2(-24, -58)], 6.0, STONE_SHADE)
	c.draw_circle(Vector2(8, -71), 2.6, STONE_SHADE.darkened(0.3))
	c.draw_set_transform(Vector2.ZERO)


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#7D9AB4"), Color("#F3D29E"))
	box(c, 0, 70, 216, 30, Color("#5E9FB0"))
	for x: float in [18.0, 66.0, 152.0, 198.0]:
		box(c, x - 11, 0, 22, 90, MARBLE)
		for dx: float in [-5.0, 0.0, 5.0]:
			stroke(c, [Vector2(x + dx, 2), Vector2(x + dx, 88)], 1.8, MARBLE_SHADE)
	box(c, 0, 86, 216, 14, Color("#C6BBA4"))


func paint_live(c: CanvasItem, time: float) -> void:
	for i in range(9): # light on the water
		var x := 846.0 + fmod(i * 47.0 + time * 9.0, 306.0)
		c.draw_line(Vector2(x, 394 + (i % 3) * 7), Vector2(x + 14 + 5 * sin(time * 2.0 + i), 394 + (i % 3) * 7), Color(1, 1, 0.9, 0.6), 2.0, true)
	for i in range(2): # snakes crawl between the stones
		var walk := fmod(time * 0.045 + i * 0.5, 1.0)
		var body := PackedVector2Array()
		for k in range(12):
			body.append(Vector2(lerpf(1160.0, 830.0, walk) + k * 4.0, 446.0 + i * 22.0 + sin(time * 5.0 + k * 0.7) * 3.4))
		c.draw_polyline(body, Color("#2F6B48"), 5.0, true)
		c.draw_circle(body[0], 3.8, Color("#2F6B48"))
	for i in range(3): # gulls
		var at := Vector2(960 + cos(time * 0.4 + i * 2.0) * 100.0, 296 + sin(time * 0.9 + i * 1.6) * 14.0)
		var flap := sin(time * 6.0 + i * 2.0) * 4.0
		c.draw_polyline(PackedVector2Array([at + Vector2(-10, -flap), at, at + Vector2(10, -flap)]), Color("#F8F4EA"), 2.6, true)
