class_name ItemIcons
extends RefCounted
## Pictures of all stickers, tools and parts. They are SVG files in art/items: open one in any
## vector editor to change it, the game shows it everywhere (shop, case, cube, net, move log).
## An item that takes a colour has a white "<id>_tint" layer, which is painted in that colour,
## and may have a "<id>_top" layer above it.

const DIR := "res://art/items/%s.svg"
const EMPTY_STICKER := "slot_sticker"
const EMPTY_TOOL := "slot_tool"

static var _cache: Dictionary = {}


static func texture(id: String) -> Texture2D:
	if not _cache.has(id):
		var path := DIR % id
		_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return _cache[id]


static func paint(c: CanvasItem, id: String, area: Rect2, tint: Color = Color.WHITE, tone: Color = Color.WHITE) -> void:
	for layer: Array in [[id, tone], [id + "_tint", tint * tone], [id + "_top", tone]]:
		var tex := texture(layer[0])
		if tex != null:
			c.draw_texture_rect(tex, area, false, layer[1])


## The number of turns an item has left, in a small dark badge.
static func paint_timer(c: CanvasItem, at: Vector2, turns: int, big: bool = false, faded: bool = false) -> void:
	var r := 11.5 if big else 7.6
	var font_size := VintageTheme.SIZE_BODY if big else VintageTheme.SIZE_SMALL
	var color := Color("#FF8A7A") if turns <= 1 else Color("#FFE9A8")
	if faded:
		color = Color("#9CA3AF")
	c.draw_circle(at, r + 1.6, Color("#FFF6E0", 0.35 if faded else 1.0), true, -1.0, true)
	c.draw_circle(at, r, VintageTheme.INK, true, -1.0, true)
	var font := VintageTheme.PIXEL_BOLD
	var text := str(turns)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	c.draw_string(font, at + Vector2(-width * 0.5 + 0.5, font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Shows one item in a layout. With [member turns] above 0 it carries a timer badge.
class Icon extends Control:
	var id := ""
	var tint := Color.WHITE
	var turns := 0

	func _init(item_id: String = "", side: float = 0.0) -> void:
		id = item_id
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if side > 0.0:
			custom_minimum_size = Vector2(side, side)

	func show_item(item_id: String, color: Color = Color.WHITE, timer: int = 0) -> void:
		id = item_id
		tint = color
		turns = timer
		queue_redraw()

	func _draw() -> void:
		if id == "":
			return
		var side := minf(size.x, size.y)
		ItemIcons.paint(self, id, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)), tint)
		if turns > 0:
			var is_big := side > 60.0
			ItemIcons.paint_timer(self, size * 0.5 + Vector2.ONE * side * (0.34 if is_big else 0.32), turns, is_big)
