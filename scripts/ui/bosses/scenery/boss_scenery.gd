class_name BossScenery
extends RefCounted
## The place where a boss lives. paint_room() draws everything around the cube mat, paint_window()
## the view behind the boss in its card, paint_live() the few things that move (over the room).
## The room is 1152x648. The top bar, the cards and the mat hide most of it: the best visible part
## is SHOW, to the right of the mat above the boss card.

const ROOM := Vector2(1152, 648)
const WINDOW := Vector2(216, 98)
const SHOW := Rect2(838, 160, 314, 265)
const GROUND := 408.0

var wood_tint := Color(0.62, 0.62, 0.62)
var felt_tint := Color(0.62, 0.62, 0.62)
var dust_color := Color.WHITE
var dust_drift := Vector2.ZERO

static var _glow: GradientTexture2D


func paint_room(_c: CanvasItem) -> void:
	pass


func paint_window(_c: CanvasItem) -> void:
	pass


func paint_live(_c: CanvasItem, _time: float) -> void:
	pass


# --- brushes -------------------------------------------------------------------------------------

static func wash(c: CanvasItem, area: Rect2, top: Color, bottom: Color) -> void:
	c.draw_polygon(
		PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]),
		PackedColorArray([top, top, bottom, bottom])
	)


static func fill(c: CanvasItem, points: Array, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(points), color)


## A smooth closed blob through the points.
static func blob(c: CanvasItem, ring: Array, color: Color) -> void:
	c.draw_colored_polygon(ToonBoss.shape(ring, Vector2.ZERO).points, color)


static func oval(c: CanvasItem, center: Vector2, radius: Vector2, color: Color, tilt: float = 0.0) -> void:
	c.draw_colored_polygon(ToonBoss.ellipse(center, radius, tilt), color)


static func box(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), color)


static func stroke(c: CanvasItem, points: Array, width: float, color: Color) -> void:
	c.draw_polyline(PackedVector2Array(points), color, width, true)
	c.draw_circle(points[0], width * 0.5, color)
	c.draw_circle(points[-1], width * 0.5, color)


static func glow(c: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.gradient = Gradient.new()
		_glow.gradient.set_color(0, Color.WHITE)
		_glow.gradient.set_color(1, Color(1, 1, 1, 0))
		_glow.gradient.add_point(0.35, Color(1, 1, 1, 0.42))
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	c.draw_texture_rect(_glow, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


## Stone blocks with uneven tones.
static func masonry(c: CanvasItem, area: Rect2, block: Vector2, stone: Color, gap: Color, seed_nr: int = 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_nr
	c.draw_rect(area, gap)
	var row := 0
	var y := area.position.y
	while y < area.end.y:
		var x := area.position.x - (block.x * 0.5 if row % 2 == 1 else 0.0)
		while x < area.end.x:
			var w := block.x * rng.randf_range(0.85, 1.15)
			var tile := Rect2(x + 1.2, y + 1.2, w - 2.4, block.y - 2.4).intersection(area)
			if tile.has_area():
				var tone := stone.lightened(rng.randf_range(0.0, 0.10)).darkened(rng.randf_range(0.0, 0.16))
				c.draw_rect(tile, tone)
				c.draw_rect(Rect2(tile.position, Vector2(tile.size.x, minf(2.0, tile.size.y))), tone.lightened(0.10))
			x += w
		y += block.y
		row += 1


## A flame that licks upwards; [param nr] makes every torch burn in its own way.
static func flame(c: CanvasItem, base: Vector2, size: float, time: float, nr: float = 0.0) -> void:
	glow(c, base + Vector2(0, -size * 0.6), size * (5.0 + 0.5 * sin(time * 9.0 + nr)), Color(1.0, 0.55, 0.18, 0.34))
	var colors := [Color("#E2602A"), Color("#F7A83B"), Color("#FFEBA0")]
	for k in range(3):
		var s := size * (1.0 - 0.28 * k)
		var lean := sin(time * 7.0 + nr + k) * s * 0.20
		var tall := s * (1.7 + 0.22 * sin(time * 11.0 + nr * 2.0 + k))
		blob(c, [
			base + Vector2(0, s * 0.15), base + Vector2(-s * 0.50, -s * 0.28), base + Vector2(-s * 0.30 + lean * 0.4, -tall * 0.60),
			base + Vector2(lean, -tall), base + Vector2(s * 0.30 + lean * 0.4, -tall * 0.55), base + Vector2(s * 0.50, -s * 0.28),
		], colors[k])


static func smoke(c: CanvasItem, from: Vector2, time: float, color: Color, height: float = 70.0, lean: float = 16.0) -> void:
	for i in range(6):
		var age := fmod(time * 0.22 + i / 6.0, 1.0)
		var at := from + Vector2(lean * age + sin(time * 1.3 + i * 2.1) * 5.0 * age, -height * age)
		oval(c, at, Vector2.ONE * (3.0 + 11.0 * age), Color(color, color.a * sin(PI * age)))
