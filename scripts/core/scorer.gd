class_name Scorer
extends RefCounted
## Priority-based scorer scanning all 27 cells across the 3 visible faces (U, F, R).
## Priority: Full Face (9) > Double Row 2x3 (6 + extras) > Line (3 + extras) > Pair (2) > Single (1).
## Debuffed cells (e.g. White during Boss 1) are excluded and yield 0 chips/mult.

const BASE_MULT := 1.0

const FULL_FACE_CHIPS := 150
const FULL_FACE_MULT := 7.0

const DOUBLE_ROW_CHIPS := 50
const DOUBLE_ROW_MULT := 2.0

const LINE_CHIPS := 20
const LINE_MULT := 1.0

const EXTRA_CELL_CHIPS := 5
const EXTRA_CELL_MULT := 0.1

const PAIR_CHIPS := 5
const PAIR_MULT := 0.0

const SINGLE_CHIPS := 1
const SINGLE_MULT := 0.0

## 2x3 contiguous blocks of 6 cells (top/bottom 2 rows, left/right 2 cols).
const DOUBLE_ROW_PATTERNS: Array[Array] = [
	[0, 1, 2, 3, 4, 5], # Top 2 rows
	[3, 4, 5, 6, 7, 8], # Bottom 2 rows
	[0, 3, 6, 1, 4, 7], # Left 2 cols
	[1, 4, 7, 2, 5, 8], # Right 2 cols
]

## Horizontal and vertical 3-in-a-row lines (no diagonals).
const LINE_PATTERNS: Array[Array] = [
	[0, 1, 2], # Top row
	[3, 4, 5], # Middle row
	[6, 7, 8], # Bottom row
	[0, 3, 6], # Left col
	[1, 4, 7], # Middle col
	[2, 5, 8], # Right col
]

## Horizontal and vertical adjacent 2-cell pairs (no diagonals).
const PAIR_PATTERNS: Array[Array] = [
	[0, 1], [1, 2],
	[3, 4], [4, 5],
	[6, 7], [7, 8],
	[0, 3], [3, 6],
	[1, 4], [4, 7],
	[2, 5], [5, 8],
]


static func _round_tenth(m: float) -> float:
	return round(m * 10.0) / 10.0


static func format_mult(m: float) -> String:
	var r := _round_tenth(m)
	if absf(r - roundf(r)) < 0.05:
		return str(int(roundf(r)))
	return "%.1f" % r


## Evaluates all 3 visible faces (U, F, R) from highest to lowest priority.
## Every active visible cell contributes once; debuffed cells contribute 0 and cannot form patterns.
static func evaluate(cube: CubeLogic, run_mgr: RunManager = null, score_single_cells: bool = false) -> Dictionary:
	var major_patterns: Array[Dictionary] = []
	var pair_patterns: Array[Dictionary] = []
	var single_cells: Array[Dictionary] = []
	var patterns: Array[Dictionary] = []

	var total_chips := 0
	var major_mult := 0.0
	var covered_cell_count := 0
	var debuffed_count := 0
	var highlighted_by_face: Dictionary = {}
	var debuffed_color: int = run_mgr.get_debuffed_color() if run_mgr != null else -1

	for face in CubeLogic.VISIBLE_FACES:
		var face_cells := cube.get_face(face)
		var face_res := _evaluate_face(face, face_cells, debuffed_color, score_single_cells, run_mgr)
		var face_highlight: Array[int] = []
		debuffed_count += int(face_res["debuffed_count"])

		for p in face_res["major"]:
			major_patterns.append(p)
			patterns.append(p)
			total_chips += int(p["chips"])
			major_mult += float(p["mult"])
			covered_cell_count += (p["cells"] as Array).size()
			for idx in p["cells"]:
				face_highlight.append(idx)

		for p in face_res["pairs"]:
			pair_patterns.append(p)
			patterns.append(p)
			total_chips += int(p["chips"])
			major_mult += float(p["mult"])
			covered_cell_count += (p["cells"] as Array).size()

		for s in face_res["singles"]:
			single_cells.append(s)
			patterns.append(s)
			total_chips += int(s["chips"])
			covered_cell_count += 1

		if not face_highlight.is_empty():
			highlighted_by_face[face] = face_highlight

	var sticker_bonuses: Array[Dictionary] = StickerManager.evaluate_visible_bonuses(cube, run_mgr)
	for sb in sticker_bonuses:
		total_chips += int(sb["chips"])

	major_mult = _round_tenth(major_mult)
	var total_mult := _round_tenth(BASE_MULT + major_mult)
	var total_score := int(round(float(total_chips) * total_mult))
	return {
		"patterns": patterns,
		"major_patterns": major_patterns,
		"pair_patterns": pair_patterns,
		"single_cells": single_cells,
		"sticker_bonuses": sticker_bonuses,
		"total_chips": total_chips,
		"major_mult": major_mult,
		"total_mult": total_mult,
		"total_score": total_score,
		"covered_cell_count": covered_cell_count,
		"debuffed_count": debuffed_count,
		"highlighted_by_face": highlighted_by_face,
	}


static func _evaluate_face(face: int, f: PackedInt32Array, debuffed_color: int = -1, score_single_cells: bool = false, run_mgr: RunManager = null) -> Dictionary:
	var major: Array[Dictionary] = []
	var pairs: Array[Dictionary] = []
	var singles: Array[Dictionary] = []
	var used: Array[bool] = [false, false, false, false, false, false, false, false, false]
	var face_name: String = str(CubeLogic.FACE_NAMES.get(face, "Грань"))
	var face_center_color: int = f[4]
	var debuffed_count := 0

	if debuffed_color >= 0:
		for idx in range(9):
			if f[idx] == debuffed_color:
				used[idx] = true
				debuffed_count += 1

	# 1. Full face (all 9 cells match and none debuffed)
	if _all_unused_and_equal(f, used, [0, 1, 2, 3, 4, 5, 6, 7, 8]):
		_mark_used(used, [0, 1, 2, 3, 4, 5, 6, 7, 8])
		major.append({
			"type": "full_face",
			"label": "Полная грань",
			"face": face,
			"face_name": face_name,
			"color": f[4],
			"cells": [0, 1, 2, 3, 4, 5, 6, 7, 8],
			"extra_count": 0,
			"chips": FULL_FACE_CHIPS,
			"mult": FULL_FACE_MULT,
		})
		return _finalize_face_result(major, pairs, singles, debuffed_count, face_center_color, run_mgr)

	# 2. Double Row (2x3 block of 6 matching cells) + up to 2 extra cells of the same color on this face
	for block in DOUBLE_ROW_PATTERNS:
		if _all_unused_and_equal(f, used, block):
			var target_col: int = f[block[0]]
			_mark_used(used, block)
			var cells: Array = block.duplicate()
			var extras := _consume_extra_cells(f, used, target_col)
			for e_idx in extras:
				cells.append(e_idx)
			var extra_count := extras.size()
			var label := "Двойной ряд (%d кл.)" % cells.size() if extra_count > 0 else "Двойной ряд"
			major.append({
				"type": "double_row",
				"label": label,
				"face": face,
				"face_name": face_name,
				"color": target_col,
				"cells": cells,
				"extra_count": extra_count,
				"chips": DOUBLE_ROW_CHIPS + extra_count * EXTRA_CELL_CHIPS,
				"mult": _round_tenth(DOUBLE_ROW_MULT + _extra_cells_mult_bonus(extra_count)),
			})
			break

	# 3. Lines (3 matching cells horizontally or vertically)
	var line_entries: Array[Dictionary] = []
	for line in LINE_PATTERNS:
		if _all_unused_and_equal(f, used, line):
			_mark_used(used, line)
			line_entries.append({
				"type": "line",
				"label": "Линия",
				"face": face,
				"face_name": face_name,
				"color": f[line[0]],
				"cells": line.duplicate(),
				"extra_count": 0,
				"chips": LINE_CHIPS,
				"mult": LINE_MULT,
			})

	# Attach any remaining unused same-color cells (not part of another Line/Double Row) to each Line
	for entry in line_entries:
		var line_col: int = entry["color"]
		var extras := _consume_extra_cells(f, used, line_col)
		if not extras.is_empty():
			var cells: Array = entry["cells"]
			for e_idx in extras:
				cells.append(e_idx)
			var extra_count := extras.size()
			entry["extra_count"] = extra_count
			entry["label"] = "Линия (%d кл.)" % cells.size()
			entry["chips"] = LINE_CHIPS + extra_count * EXTRA_CELL_CHIPS
			entry["mult"] = _round_tenth(LINE_MULT + _extra_cells_mult_bonus(extra_count))
		major.append(entry)

	# 4. Pairs (2 adjacent matching cells horizontally or vertically)
	for pair in PAIR_PATTERNS:
		if _all_unused_and_equal(f, used, pair):
			_mark_used(used, pair)
			pairs.append({
				"type": "pair",
				"label": "Пара",
				"face": face,
				"face_name": face_name,
				"color": f[pair[0]],
				"cells": pair.duplicate(),
				"chips": PAIR_CHIPS,
				"mult": PAIR_MULT,
			})

	# 5. Single diamonds (disabled by default; enabled via modifier flag score_single_cells)
	if score_single_cells:
		for idx in range(9):
			if not used[idx]:
				used[idx] = true
				singles.append({
					"type": "single",
					"label": "Одиночный ромб",
					"face": face,
					"face_name": face_name,
					"color": f[idx],
					"cells": [idx],
					"chips": SINGLE_CHIPS,
					"mult": SINGLE_MULT,
				})

	return _finalize_face_result(major, pairs, singles, debuffed_count, face_center_color, run_mgr)


static func _finalize_face_result(
	major: Array[Dictionary],
	pairs: Array[Dictionary],
	singles: Array[Dictionary],
	debuffed_count: int,
	face_center_color: int,
	run_mgr: RunManager
) -> Dictionary:
	if run_mgr != null:
		for p in major:
			_apply_upgrade_bonuses(p, face_center_color, run_mgr)
		for p in pairs:
			_apply_upgrade_bonuses(p, face_center_color, run_mgr)
	return {"major": major, "pairs": pairs, "singles": singles, "debuffed_count": debuffed_count}


static func _apply_upgrade_bonuses(entry: Dictionary, face_center_color: int, run_mgr: RunManager) -> void:
	var pattern_color := int(entry.get("color", -1))
	var bonus_chips := run_mgr.get_color_bonus_chips(pattern_color) + run_mgr.get_face_bonus_chips(face_center_color)
	var bonus_mult := _round_tenth(run_mgr.get_color_bonus_mult(pattern_color) + run_mgr.get_face_bonus_mult(face_center_color))
	if bonus_chips > 0:
		entry["chips"] = int(entry["chips"]) + bonus_chips
	if bonus_mult > 0.0:
		entry["mult"] = _round_tenth(float(entry["mult"]) + bonus_mult)


static func _consume_extra_cells(f: PackedInt32Array, used: Array[bool], color_id: int) -> Array[int]:
	var extras: Array[int] = []
	for idx in range(9):
		if not used[idx] and f[idx] == color_id:
			used[idx] = true
			extras.append(idx)
	return extras


## Cumulative multiplier bonus for k extra same-color cells: +0.1 * i per extra cell.
static func _extra_cells_mult_bonus(extra_count: int) -> float:
	if extra_count <= 0:
		return 0.0
	return _round_tenth(EXTRA_CELL_MULT * float(extra_count * (extra_count + 1)) / 2.0)


static func _all_unused_and_equal(f: PackedInt32Array, used: Array[bool], indices: Array) -> bool:
	if used[indices[0]]:
		return false
	var first := f[indices[0]]
	for i in range(1, indices.size()):
		var idx: int = indices[i]
		if used[idx] or f[idx] != first:
			return false
	return true


static func _mark_used(used: Array[bool], indices: Array) -> void:
	for idx in indices:
		used[idx] = true
