class_name ComboIcons
extends RefCounted
## Pixel-art icons of cube combinations: one 3x3 face with the matching cells lit.
## The lit colours are the same as the highlight on the cube: gold for combos, blue for pairs.

const BOARD := Color("#18100A")
const CELL_OFF := Color("#5A4632")
const GOLD := Color("#F2BE2E")
const EXTRA := Color("#EC6A2C") ## cells added by the "extra colour" rule
const BLUE := Color("#5C9BFF")
const PALE := Color("#C9B48C")

## Side of the icon in art pixels: 1 px frame, then three 2 px cells with 1 px gaps.
const ART_SIZE := 10
## Interface size for each text size, so that icon pixels match the font pixels (see fonts/README.md).
const SIZE_BODY := 18
const SIZE_SMALL := 12

const _TEXELS_PER_PIXEL := 6

static var _cache: Dictionary = {}


## The icon for a rule in the "КОМБИНАЦИИ" card, by the Scorer pattern type.
static func for_type(type: String) -> Texture2D:
	match type:
		"full_face":
			return draw([0, 1, 2, 3, 4, 5, 6, 7, 8], GOLD)
		"ring":
			return draw(Scorer.RING_PATTERN, GOLD)
		"double_row":
			return draw(Scorer.DOUBLE_ROW_PATTERNS[0], GOLD)
		"cross":
			return draw(Scorer.CROSS_PATTERN, GOLD)
		"line":
			return draw(Scorer.LINE_PATTERNS[1], GOLD)
		"diagonal":
			return draw(Scorer.DIAGONAL_PATTERNS[0], GOLD)
		"extra":
			return draw(Scorer.LINE_PATTERNS[1], GOLD, [2, 6])
		"pair":
			return draw([3, 4], BLUE)
		_:
			return draw([4], PALE)


## The icon of a scored pattern: exactly the cells that matched on that face.
static func for_pattern(pattern: Dictionary) -> Texture2D:
	return draw(pattern["cells"], GOLD, pattern.get("extra_cells", []))


static func draw(cells: Array, color: Color, extra_cells: Array = []) -> Texture2D:
	var key := "%s|%s|%s" % [cells, extra_cells, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(ART_SIZE, ART_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(BOARD)
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(9, 0), Vector2i(0, 9), Vector2i(9, 9)]:
		img.set_pixelv(corner, Color.TRANSPARENT)
	for i in range(9):
		var pos := Vector2i(1 + (i % 3) * 3, 1 + floori(i / 3.0) * 3)
		if i in extra_cells:
			_draw_lit_cell(img, pos, EXTRA)
		elif i in cells:
			_draw_lit_cell(img, pos, color)
		else:
			img.fill_rect(Rect2i(pos, Vector2i(2, 2)), CELL_OFF)
	var side := ART_SIZE * _TEXELS_PER_PIXEL
	img.resize(side, side, Image.INTERPOLATE_NEAREST)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _draw_lit_cell(img: Image, pos: Vector2i, color: Color) -> void:
	img.fill_rect(Rect2i(pos, Vector2i(2, 2)), color)
	img.set_pixelv(pos, color.lightened(0.45)) # the same glint as on the cube stickers
	img.set_pixelv(pos + Vector2i.ONE, color.darkened(0.14))
