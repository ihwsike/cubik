class_name ItemEffects
extends RefCounted
## Says in signs what an item does: the cells it works on and up to three short facts.
## The numbers come from the rules, so they never get out of date.

const CHIPS := VintageTheme.CHIP_BLUE_TEXT
const MULT := VintageTheme.MULT_WINE_TEXT
const TIME := VintageTheme.INK_PLUM
const GOOD := VintageTheme.INK_EMERALD
const RISK := VintageTheme.INK_CRIMSON


## {cells, color, extra, facts: [[text, colour], ...]}
static func of(id: String, tint: Color = Color.WHITE) -> Dictionary:
	match id:
		StickerManager.ID_ROOK:
			return _make([3, 4, 5], Color("#6FC3E8"), [["+%d фишек" % (StickerManager.ROOK_CHIPS_PER_CELL * 3), CHIPS], ["навсегда", GOOD]])
		StickerManager.ID_BISHOP:
			return _make([0, 4, 8], Color("#63B567"), [["+%d фишки" % (StickerManager.BISHOP_CHIPS_PER_CELL * 3), CHIPS], ["навсегда", GOOD]])
		StickerManager.ID_DOUBLET:
			return _make([4, 5], ComboIcons.GOLD, [["+%d" % (StickerManager.DOUBLET_CHIPS_PER_CELL * 2), CHIPS], ["+%s×" % Scorer.format_mult(StickerManager.DOUBLET_MULT_PER_CELL * 2.0), MULT], ["навсегда", GOOD]])
		StickerManager.ID_LIGHTNING:
			return _make(range(9), ComboIcons.GOLD, [["+%d" % StickerManager.LIGHTNING_FACE_CHIPS, CHIPS], ["+%s×" % Scorer.format_mult(StickerManager.LIGHTNING_MULT), MULT], ["%d хода" % StickerManager.LIGHTNING_LIFETIME, TIME]], [0, 2, 6, 8])
		StickerManager.ID_PRISM:
			return _make([4], Color("#D7A8F0"), [["любой цвет", GOOD], ["%d ходов" % StickerManager.PRISM_LIFETIME, TIME]])
		StickerManager.ID_BOMB:
			return _make([4], ComboIcons.GOLD, [["+%d навсегда" % StickerManager.BOMB_CELL_PERMANENT_CHIPS, CHIPS], ["%d ходов" % StickerManager.BOMB_LIFETIME, TIME]], [1, 3, 5, 7])
		StickerManager.ID_MASOCHIST:
			return _make([4], Color("#E8505F"), [["+1 ход", GOOD], ["при потере", RISK]])
		"pigment":
			return _make([0, 1, 5, 6], tint, [["+%d" % RunManager.COLOR_UPGRADE_CHIPS, CHIPS], ["+%s×" % Scorer.format_mult(RunManager.COLOR_UPGRADE_MULT), MULT], ["цвету", GOOD]])
		"polish":
			return _make(range(9), tint, [["+%d" % RunManager.FACE_UPGRADE_CHIPS, CHIPS], ["+%s×" % Scorer.format_mult(RunManager.FACE_UPGRADE_MULT), MULT], ["стороне", GOOD]])
		RunManager.WORKSHOP_PLATE:
			return _make([4], tint, [["1 клетка", CHIPS], ["навсегда", GOOD]])
		RunManager.WORKSHOP_CORNER:
			return _make([2], tint, [["угол: 3 клетки", CHIPS], ["навсегда", GOOD]])
		RunManager.WORKSHOP_SCRAPER:
			return _make([], tint, [["1 клетка", CHIPS], ["1 раз", TIME]], [4])
		RunManager.WORKSHOP_TWEEZERS:
			return _make([3], ComboIcons.BLUE, [["2 клетки", CHIPS], ["без хода", GOOD]], [4])
		_:
			return _make([], tint, [])


static func _make(cells: Array, color: Color, facts: Array, extra: Array = []) -> Dictionary:
	return {"cells": cells, "color": color, "extra": extra, "facts": facts}
