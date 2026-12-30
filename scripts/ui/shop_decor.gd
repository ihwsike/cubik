class_name ShopDecor
extends RefCounted
## Painted parts of the shop kiosk: awning, walls and counter, lit niches, price tags, coins.

const PAINT := Color("#4A7A70")
const PAINT_DARK := Color("#345A54")
const WOOD := Color("#A26B3D")
const WOOD_LIGHT := Color("#C28A54")
const WOOD_DARK := Color("#70452A")
const CREAM_TEXT := Color("#F8E8C4")
const GOOD_TEXT := Color("#C6EFA9")


static func style_label(lbl: Label, color: Color, size: int = VintageTheme.SIZE_SMALL, with_shadow: bool = false) -> void:
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if with_shadow:
		lbl.add_theme_color_override("font_shadow_color", VintageTheme.INK)
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)


static func margins(left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", left)
	pad.add_theme_constant_override("margin_top", top)
	pad.add_theme_constant_override("margin_right", right)
	pad.add_theme_constant_override("margin_bottom", bottom)
	return pad


static func shaded_rect(c: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	c.draw_polygon(
		PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom])
	)


class Coin extends Control:
	func _init(side: float = 16.0) -> void:
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.48
		draw_circle(c + Vector2(0, 1), r, VintageTheme.INK, true, -1.0, true)
		draw_circle(c, r - 1.4, VintageTheme.BRASS_LIGHT, true, -1.0, true)
		draw_arc(c, r - 3.4, 0.0, TAU, 24, VintageTheme.INK_GOLD, 1.3, true)
		draw_arc(c, r - 2.6, PI * 1.05, PI * 1.55, 8, Color("#FFF7D6"), 1.6, true)


## Striped canopy that hangs over both sides of the kiosk on a brass rail.
class Awning extends Control:
	const STRIPES := 16
	const OVERHANG := 15.0
	const TOP := -8.0
	const SCALLOP := 14.0

	func _draw() -> void:
		var left := -OVERHANG
		var stripe_w := (size.x + OVERHANG * 2.0) / STRIPES
		var edge_y := size.y - SCALLOP - 5.0
		if stripe_w <= 0.0:
			return
		for i in range(STRIPES): # the shade it throws on the kiosk
			var hem := _scallop(left + i * stripe_w, stripe_w, edge_y)
			for k in range(3):
				draw_colored_polygon(Transform2D(0.0, Vector2(2.0, 4.0 + k * 4.0)) * hem, Color(VintageTheme.INK, 0.17))
		for i in range(STRIPES):
			var x := left + i * stripe_w
			var color := Color("#B8352A") if i % 2 == 0 else Color("#F8ECCD")
			var hem := _scallop(x, stripe_w, edge_y)
			# The cloth bulges: light on the slope, dark above the hem.
			ShopDecor.shaded_rect(self, Rect2(x, TOP, stripe_w, 26.0), color.darkened(0.10), color.lightened(0.14))
			ShopDecor.shaded_rect(self, Rect2(x, TOP + 26.0, stripe_w, edge_y - TOP - 26.0), color.lightened(0.14), color.darkened(0.15))
			draw_colored_polygon(hem, color.darkened(0.04))
			draw_polyline(hem, VintageTheme.INK, 2.6, true)
			draw_line(Vector2(x + 2.0, edge_y), Vector2(x + stripe_w - 2.0, edge_y), Color(VintageTheme.INK, 0.35), 1.6, true)
		for i in range(STRIPES + 1):
			var x := left + i * stripe_w
			draw_line(Vector2(x, TOP), Vector2(x, edge_y + 1.0), VintageTheme.INK, 2.2, true)
		var rail := Rect2(left - 5.0, TOP - 5.0, size.x + OVERHANG * 2.0 + 10.0, 8.0)
		draw_rect(rail.grow(2.2), VintageTheme.INK)
		ShopDecor.shaded_rect(self, rail, Color("#F3D07A"), Color("#B07E2B"))
		for x: float in [rail.position.x, rail.end.x]:
			draw_circle(Vector2(x, rail.position.y + 4.0), 9.0, VintageTheme.INK, true, -1.0, true)
			draw_circle(Vector2(x, rail.position.y + 4.0), 6.6, VintageTheme.BRASS_LIGHT, true, -1.0, true)
			draw_circle(Vector2(x - 2.0, rail.position.y + 2.0), 2.0, Color("#FFF7D6"), true, -1.0, true)

	func _scallop(x: float, width: float, y: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for k in range(17):
			var a := PI * k / 16.0
			points.append(Vector2(x + width * (0.5 - 0.5 * cos(a)), y + SCALLOP * sin(a)))
		return points


## Painted plank wall above, the wooden counter below [member counter_y].
class Body extends Control:
	var counter_y := 436.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		ShopDecor.shaded_rect(self, Rect2(0, 0, size.x, counter_y), PAINT_DARK, PAINT)
		var planks := 18
		for i in range(1, planks):
			var x := size.x * i / planks
			draw_line(Vector2(x, 0), Vector2(x, counter_y), Color(VintageTheme.INK, 0.26), 2.0)
			draw_line(Vector2(x + 2.0, 0), Vector2(x + 2.0, counter_y), Color(1, 1, 1, 0.07), 1.4)
		ShopDecor.shaded_rect(self, Rect2(0, counter_y, size.x, size.y - counter_y), WOOD, WOOD_DARK)
		for i in range(5): # grain
			var y := counter_y + 32.0 + i * 30.0
			var line := PackedVector2Array()
			for k in range(25):
				line.append(Vector2(size.x * k / 24.0, y + sin(k * 0.9 + i * 2.1) * 3.0))
			draw_polyline(line, Color(VintageTheme.INK, 0.10), 2.0, true)
		draw_rect(Rect2(0, counter_y - 2.0, size.x, 16.0), VintageTheme.INK)
		ShopDecor.shaded_rect(self, Rect2(0, counter_y, size.x, 11.0), Color("#DDA66B"), WOOD_LIGHT)
		ShopDecor.shaded_rect(self, Rect2(0, counter_y + 14.0, size.x, 14.0), Color(VintageTheme.INK, 0.34), Color(VintageTheme.INK, 0.0))


## One lit niche of the show case. The goods stand on the shelf under a lamp.
class Niche extends Control:
	const BOARD := 38.0
	const GOODS_X := 78.0

	var selected := false
	var hovered := false
	var is_sold := false
	## The thing on the shelf: it hops a little when the lamp is on.
	var goods: Control
	var goods_home := Vector2.ZERO
	var _light := 0.35
	var _time := randf() * 5.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		var target := 1.0 if selected else (0.75 if hovered else 0.42)
		if absf(_light - target) > 0.004:
			_light = lerpf(_light, target, 1.0 - exp(-10.0 * delta))
			queue_redraw()
		if goods != null:
			goods.position = goods_home - Vector2(0, absf(sin(_time * 3.2)) * 5.0 * smoothstep(0.8, 1.0, _light))
			goods.modulate = Color(1, 1, 1, 0.38 if is_sold else 1.0)

	func _draw() -> void:
		var inside := Rect2(0, 0, size.x, size.y - BOARD)
		ShopDecor.shaded_rect(self, inside, Color("#2A1A10").lerp(Color("#5B3A20"), _light), Color("#4A2E1B").lerp(Color("#96643A"), _light))
		for i in range(1, 7):
			var x := size.x * i / 7.0
			draw_line(Vector2(x, 0), Vector2(x, inside.end.y), Color(VintageTheme.INK, 0.22), 1.8)
		var lamp := Vector2(GOODS_X, 9.0)
		var warm := Color(1.0, 0.86, 0.52)
		BossScenery.glow(self, Vector2(GOODS_X, inside.end.y * 0.60), 92.0, Color(warm, 0.62 * _light))
		draw_polygon(
			PackedVector2Array([lamp + Vector2(-11, 4), lamp + Vector2(11, 4), Vector2(GOODS_X + 66.0, inside.end.y), Vector2(GOODS_X - 66.0, inside.end.y)]),
			PackedColorArray([Color(warm, 0.55 * _light), Color(warm, 0.55 * _light), Color(warm, 0.06), Color(warm, 0.06)])
		)
		# The lamp.
		draw_line(Vector2(GOODS_X, 0), lamp, VintageTheme.INK, 3.0)
		draw_circle(lamp + Vector2(0, 5), 5.4, Color("#FFF3BE").lerp(Color("#A58A55"), 1.0 - _light), true, -1.0, true)
		var shade := PackedVector2Array([lamp + Vector2(-5, -5), lamp + Vector2(5, -5), lamp + Vector2(15, 5), lamp + Vector2(-15, 5)])
		draw_colored_polygon(shade, VintageTheme.BRASS)
		draw_polyline(shade + PackedVector2Array([shade[0]]), VintageTheme.INK, 2.2, true)
		# Shadow of the goods, then the shelf board.
		draw_set_transform(Vector2(GOODS_X, inside.end.y - 5.0), 0.0, Vector2(1.0, 0.18))
		draw_circle(Vector2.ZERO, 36.0, Color(VintageTheme.INK, 0.42), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		var edge := Color("#F6CF6B") if selected else VintageTheme.INK
		draw_rect(inside.grow(-1.0), VintageTheme.INK, false, 3.4)
		if selected or hovered:
			draw_rect(inside.grow(-3.6), Color(edge if selected else Color("#D8B27A"), 1.0 if selected else 0.7), false, 2.4)
		var board := Rect2(-4.0, inside.end.y - 2.0, size.x + 8.0, BOARD - 3.0)
		draw_rect(Rect2(board.position + Vector2(3, 5), board.size), Color(VintageTheme.INK, 0.45))
		draw_rect(board.grow(1.6), VintageTheme.INK)
		ShopDecor.shaded_rect(self, Rect2(board.position, Vector2(board.size.x, 7.0)), Color("#E0AB70"), WOOD_LIGHT)
		ShopDecor.shaded_rect(self, Rect2(board.position + Vector2(0, 7), board.size - Vector2(0, 7)), WOOD, WOOD_DARK)


## A cardboard tag on a string. Its colours follow the price state.
class PriceTag extends PanelContainer:
	var _fill := VintageTheme.PARCHMENT
	var _border := VintageTheme.INK

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var room := StyleBoxEmpty.new()
		room.content_margin_left = 21.0
		room.content_margin_right = 9.0
		room.content_margin_top = 4.0
		room.content_margin_bottom = 4.0
		add_theme_stylebox_override("panel", room)

	func set_look(fill: Color, border: Color) -> void:
		_fill = fill
		_border = border
		queue_redraw()

	func _draw() -> void:
		var mid := size.y * 0.5
		var tag := PackedVector2Array([Vector2(10, 0), Vector2(size.x, 0), size, Vector2(10, size.y), Vector2(0, size.y - 7.0), Vector2(0, 7)])
		draw_colored_polygon(Transform2D(0.0, Vector2(2, 3)) * tag, Color(VintageTheme.INK, 0.6))
		draw_colored_polygon(tag, _fill)
		draw_polyline(tag + PackedVector2Array([tag[0], tag[1]]), _border, 2.2, true)
		draw_circle(Vector2(10, mid), 4.2, _border, true, -1.0, true)
		draw_circle(Vector2(10, mid), 2.2, Color("#3A2416"), true, -1.0, true)
		draw_arc(Vector2(3, mid - 8.0), 10.5, 0.75, 2.5, 10, Color("#E9DCC0"), 1.8, true)


## An empty place in the case tray.
class EmptyPlace extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-2.0)
		draw_rect(r, Color(VintageTheme.INK, 0.10))
		for side in range(4):
			var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			draw_dashed_line(corners[side], corners[(side + 1) % 4], Color(VintageTheme.INK_MUTED, 0.55), 2.0, 7.0)
