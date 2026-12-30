extends BossScenery
## Witch: a hut on chicken legs in a night forest.

const SIZE := 0.82
const HUT := Vector2(898, 362) ## where the legs meet the floor of the hut


func _init() -> void:
	wood_tint = Color(0.60, 0.52, 0.72)
	felt_tint = Color(0.58, 0.54, 0.74)
	dust_color = Color(0.85, 1.0, 0.45)


func paint_room(c: CanvasItem) -> void:
	wash(c, Rect2(0, 0, 1152, GROUND), Color("#2B2050"), Color("#8A5A8E"))
	glow(c, Vector2(1108, 292), 110.0, Color(1.0, 0.85, 0.6, 0.45))
	c.draw_circle(Vector2(1108, 292), 27.0, Color("#FBE3AE"))
	c.draw_circle(Vector2(1119, 285), 24.0, Color("#6E4C82")) # a crescent
	for layer: Array in [[0.0, 372.0, 128.0, "#5B4279", 46], [22.0, 396.0, 150.0, "#40315F", 62]]: # firs
		for x in range(-20, 1180, int(layer[4])):
			var at := Vector2(x + layer[0], layer[1] + 20)
			var tall: float = layer[2] * (0.72 + 0.28 * absf(sin(x * 1.7)))
			for k in range(3):
				var y := at.y - tall * k * 0.27
				var w := (34.0 - k * 8.0) * tall / 140.0
				fill(c, [Vector2(at.x - w, y), Vector2(at.x, y - tall * 0.46), Vector2(at.x + w, y)], Color(String(layer[3])))
	blob(c, [Vector2(-40, 420), Vector2(300, 408), Vector2(840, 414), Vector2(1000, 404), Vector2(1200, 414), Vector2(1200, 700), Vector2(-40, 700)], Color("#3E4A3F"))
	blob(c, [Vector2(-40, 590), Vector2(300, 578), Vector2(800, 596), Vector2(1200, 580), Vector2(1200, 720), Vector2(-40, 720)], Color("#2E3833"))
	oval(c, HUT + Vector2(0, 58), Vector2(58, 8), Color(0.05, 0.05, 0.1, 0.45))
	for m: Array in [[1006, 414, 1.0], [1022, 419, 0.7], [1124, 416, 1.1], [300, 598, 1.0], [14, 604, 1.0]]: # mushrooms
		c.draw_set_transform(Vector2(m[0], m[1]), 0.0, Vector2.ONE * float(m[2]))
		box(c, -4, -14, 8, 15, Color("#EFE2C6"))
		blob(c, [Vector2(-15, -12), Vector2(-10, -24), Vector2(0, -28), Vector2(10, -24), Vector2(15, -12), Vector2(0, -10)], Color("#C8453B"))
		for d: Vector2 in [Vector2(-7, -18), Vector2(1, -23), Vector2(7, -17)]:
			c.draw_circle(d, 2.2, Color("#F6EAD0"))
		c.draw_set_transform(Vector2.ZERO)
	# A crooked signpost.
	stroke(c, [Vector2(1066, 418), Vector2(1072, 356)], 6.0, Color("#6E4A34"))
	fill(c, [Vector2(1046, 362), Vector2(1088, 356), Vector2(1100, 366), Vector2(1090, 376), Vector2(1048, 380)], Color("#8C6242"))


func paint_window(c: CanvasItem) -> void:
	wash(c, Rect2(Vector2.ZERO, WINDOW), Color("#6B4733"), Color("#3E281F"))
	for y in range(0, 98, 16): # log walls
		box(c, 0, y, 216, 13, Color("#7C543B"))
		box(c, 0, y, 216, 3, Color("#946649"))
	for x: float in [0.0, 158.0]:
		box(c, x, 44, 58, 5, Color("#3E281F"))
	for b: Array in [[8, "#7BC26A"], [24, "#E98A32"], [40, "#A86BE0"], [166, "#5AA7C9"], [184, "#D8534A"], [201, "#7BC26A"]]:
		var tone := Color(String(b[1]))
		box(c, b[0] + 3, 20, 4, 8, Color("#DCE8E4"))
		blob(c, [Vector2(b[0] + 5, 26), Vector2(b[0], 34), Vector2(b[0] + 1, 43), Vector2(b[0] + 9, 43), Vector2(b[0] + 10, 34)], tone)
	for i in range(3): # bunches of herbs
		var x := 14.0 + i * 88.0
		stroke(c, [Vector2(x, 0), Vector2(x, 6)], 1.6, Color("#D9C08A"))
		fill(c, [Vector2(x, 4), Vector2(x - 7, 17), Vector2(x + 7, 17)], Color("#6F8F4E"))
	glow(c, Vector2(26, 90), 46.0, Color(0.6, 1.0, 0.4, 0.45))
	oval(c, Vector2(26, 88), Vector2(22, 15), Color("#23232B"))
	oval(c, Vector2(26, 77), Vector2(19, 5), Color("#9FE07A"))


## The hut shifts from leg to leg.
func paint_live(c: CanvasItem, time: float) -> void:
	var sway := sin(time * 1.7)
	var lift := absf(cos(time * 1.7)) * 5.0
	var floor_at := HUT + Vector2(sway * 5.0, -lift)
	var yellow := Color("#E2A33C")
	for side: float in [-1.0, 1.0]: # chicken legs
		var foot := HUT + Vector2(side * 21.0, 55.0 - maxf(0.0, side * sway - 0.55) * 26.0)
		var hip := floor_at + Vector2(side * 15.0, 0)
		var knee := (hip + foot) * 0.5 + Vector2(side * 10.0, 4.0)
		stroke(c, [hip, knee], 11.0, Color("#B98A5A"))
		stroke(c, [knee, foot], 6.0, yellow)
		for toe: float in [-14.0, 0.0, 14.0]:
			stroke(c, [foot, foot + Vector2(toe, 6)], 4.4, yellow)
	c.draw_set_transform(floor_at, sway * 0.045, Vector2.ONE * SIZE)
	box(c, -44, -5, 88, 9, Color("#4A2F22"))
	for i in range(5): # logs
		var y := -17.0 - i * 13.0
		box(c, -38, y, 76, 12, Color("#8A5D3F"))
		box(c, -38, y, 76, 3, Color("#A87650"))
		for x: float in [-39.0, 39.0]:
			c.draw_circle(Vector2(x, y + 6), 6.2, Color("#6E4730"))
			c.draw_circle(Vector2(x, y + 6), 3.4, Color("#C79A6B"))
	fill(c, [Vector2(-56, -66), Vector2(-6, -122), Vector2(8, -118), Vector2(54, -66), Vector2(30, -72), Vector2(0, -66), Vector2(-30, -72)], Color("#5A3B6E"))
	fill(c, [Vector2(8, -118), Vector2(54, -66), Vector2(30, -72), Vector2(4, -68)], Color("#452B57"))
	for row in range(3):
		var y := -78.0 - row * 13.0
		stroke(c, [Vector2(-42 + row * 11.0, y), Vector2(38 - row * 10.0, y + 1)], 1.8, Color("#3A2349"))
	box(c, 18, -122, 11, 26, Color("#7A6A66"))
	box(c, 15, -126, 17, 6, Color("#94837D"))
	glow(c, Vector2(-14, -42), 44.0 + 3.0 * sin(time * 6.0), Color(1.0, 0.8, 0.3, 0.55))
	box(c, -27, -56, 26, 26, Color("#4A2F22"))
	box(c, -24, -53, 20, 20, Color("#FFD565"))
	box(c, -15.5, -53, 3, 20, Color("#4A2F22"))
	box(c, -24, -44.5, 20, 3, Color("#4A2F22"))
	fill(c, [Vector2(8, -5), Vector2(8, -38), Vector2(18, -46), Vector2(28, -38), Vector2(28, -5)], Color("#4A2F22"))
	c.draw_circle(Vector2(12, -20), 2.2, Color("#E9C45A"))
	c.draw_set_transform(Vector2.ZERO)
	smoke(c, floor_at + Vector2(24, -126) * SIZE, time, Color(0.80, 0.95, 0.62, 0.5), 74.0, 22.0)
	for i in range(9): # fireflies
		var at := Vector2(846 + fmod(i * 53.0, 300.0) + sin(time * 0.8 + i * 1.9) * 18.0, 300 + fmod(i * 37.0, 110.0) + sin(time * 1.3 + i) * 12.0)
		var shine := 0.5 + 0.5 * sin(time * 3.0 + i * 2.3)
		glow(c, at, 9.0, Color(0.85, 1.0, 0.4, 0.8 * shine))
