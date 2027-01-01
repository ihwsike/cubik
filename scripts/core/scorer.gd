class_name Scorer
extends RefCounted
## Priority-based scorer scanning all 27 cells across the 3 visible faces (U, F, R).
## Priority: Full Face (9) > Ring (8) > Double Row 2x3 (6+extras) > Cross (5+extras) > Line (3+extras) > Diagonal (3+extras) > Pair (2).
## Debuffed cells (e.g. White during Boss 1) are excluded and yield 0 chips/mult.

const BASE_MULT := 1.0

const FULL_FACE_CHIPS := 150
const FULL_FACE_MULT := 7.0

const RING_CHIPS := 90
const RING_MULT := 4.0

const DOUBLE_ROW_CHIPS := 50
const DOUBLE_ROW_MULT := 2.0

const CROSS_CHIPS := 40
const CROSS_MULT := 1.5

const LINE_CHIPS := 20
const LINE_MULT := 1.0

const DIAGONAL_CHIPS := 15
const DIAGONAL_MULT := 1.0

const EXTRA_CELL_CHIPS := 5
const EXTRA_CELL_MULT := 0.1

const PAIR_CHIPS := 5
const PAIR_MULT := 0.0

const SINGLE_CHIPS := 1
const SINGLE_MULT := 0.0

const RING_PATTERN: Array[int] = [0, 1, 2, 3, 5, 6, 7, 8]
const CROSS_PATTERN: Array[int] = [1, 3, 4, 5, 7]

## 2x3 contiguous blocks of 6 cells (top/bottom 2 rows, left/right 2 cols).
const DOUBLE_ROW_PATTERNS: Array[Array] = [
	[0, 1, 2, 3, 4, 5], # Top 2 rows
	[3, 4, 5, 6, 7, 8], # Bottom 2 rows
	[0, 3, 6, 1, 4, 7], # Left 2 cols
	[1, 4, 7, 2, 5, 8], # Right 2 cols
]

## Horizontal and vertical 3-in-a-row lines.
const LINE_PATTERNS: Array[Array] = [
	[0, 1, 2], # Top row
	[3, 4, 5], # Middle row
	[6, 7, 8], # Bottom row
	[0, 3, 6], # Left col
	[1, 4, 7], # Middle col
	[2, 5, 8], # Right col
]

## Main and anti-diagonal 3-cell patterns.
const DIAGONAL_PATTERNS: Array[Array] = [
	[0, 4, 8], # (0,0)-(1,1)-(2,2)
	[2, 4, 6], # (0,2)-(1,1)-(2,0)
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
	var prism_triggers: Array[Dictionary] = []
	var patterns: Array[Dictionary] = []

	var total_chips := 0
	var major_mult := 0.0
	var covered_cell_count := 0
	var debuffed_count := 0
	var highlighted_by_face: Dictionary = {}
	var debuffed_color: int = run_mgr.get_debuffed_color() if run_mgr != null else -1

	for face in CubeLogic.VISIBLE_FACES:
		var face_cells := cube.get_face(face)
		var face_stickers: Array[Dictionary] = []
		var face_cell_bonuses := PackedInt32Array()
		face_cell_bonuses.resize(CubeLogic.CELLS_PER_FACE)
		for cell_i in range(CubeLogic.CELLS_PER_FACE):
			face_stickers.append(cube.get_cell_sticker(face, cell_i))
			face_cell_bonuses[cell_i] = cube.get_cell_chip_bonus(face, cell_i)
			if BossTricks.is_cell_covered(cube, run_mgr, face, cell_i):
				face_cells[cell_i] = CubeLogic.COLOR_EMPTY # a bandage or a crow is on it
		var face_res := _evaluate_face(face, face_cells, debuffed_color, score_single_cells, run_mgr, face_stickers, face_cell_bonuses)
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

		for pt in face_res.get("prism_triggers", []):
			prism_triggers.append(pt)

		if not face_highlight.is_empty():
			highlighted_by_face[face] = face_highlight

	var sticker_bonuses: Array[Dictionary] = StickerManager.evaluate_visible_bonuses(cube, run_mgr)
	for sb in sticker_bonuses:
		total_chips += int(sb.get("chips", 0))
		major_mult += float(sb.get("mult", 0.0))

	major_mult = _round_tenth(major_mult)
	var total_mult := _round_tenth(BASE_MULT + major_mult)
	var total_score := int(round(float(total_chips) * total_mult))
	return {
		"patterns": patterns,
		"major_patterns": major_patterns,
		"pair_patterns": pair_patterns,
		"single_cells": single_cells,
		"prism_triggers": prism_triggers,
		"sticker_bonuses": sticker_bonuses,
		"total_chips": total_chips,
		"major_mult": major_mult,
		"total_mult": total_mult,
		"total_score": total_score,
		"covered_cell_count": covered_cell_count,
		"debuffed_count": debuffed_count,
		"highlighted_by_face": highlighted_by_face,
	}


static func _evaluate_face(
	face: int,
	f: PackedInt32Array,
	debuffed_color: int = -1,
	score_single_cells: bool = false,
	run_mgr: RunManager = null,
	face_stickers: Array[Dictionary] = [],
	face_cell_bonuses: PackedInt32Array = PackedInt32Array()
) -> Dictionary:
	var face_center_color: int = f[4]
	var stickers_disabled := (run_mgr != null and run_mgr.is_stickers_disabled())
	var prism_indices: Array[int] = []
	if not stickers_disabled:
		for idx in range(mini(9, face_stickers.size())):
			var st: Dictionary = face_stickers[idx]
			if st.is_empty():
				continue
			if String(st.get("id", "")) != StickerManager.ID_PRISM:
				continue
			if int(st.get("timer", 0)) <= 0:
				continue
			if f[idx] == CubeLogic.COLOR_EMPTY or (debuffed_color >= 0 and f[idx] == debuffed_color):
				continue
			prism_indices.append(idx)

	if prism_indices.is_empty():
		return _evaluate_face_fixed(face, f, debuffed_color, score_single_cells, run_mgr, face_center_color, face_cell_bonuses)

	var candidates: Array[int] = []
	for cid in RunManager.COLOR_ORDER:
		if debuffed_color >= 0 and cid == debuffed_color:
			continue
		candidates.append(cid)
	if candidates.is_empty():
		return _evaluate_face_fixed(face, f, debuffed_color, score_single_cells, run_mgr, face_center_color, face_cell_bonuses)

	var best_res: Dictionary = {}
	var best_rank := -1.0
	var temp_f := f.duplicate()

	if prism_indices.size() == 1:
		var p0 := prism_indices[0]
		for cid in candidates:
			temp_f[p0] = cid
			var cand_res := _evaluate_face_fixed(face, temp_f, debuffed_color, score_single_cells, run_mgr, face_center_color, face_cell_bonuses)
			var rank := _score_face_result_rank(cand_res, cid == f[p0])
			if rank > best_rank:
				best_rank = rank
				best_res = cand_res
		_attach_prism_triggers(best_res, face, prism_indices)
		return best_res
	elif prism_indices.size() == 2:
		var p0 := prism_indices[0]
		var p1 := prism_indices[1]
		for c0 in candidates:
			temp_f[p0] = c0
			for c1 in candidates:
				temp_f[p1] = c1
				var cand_res := _evaluate_face_fixed(face, temp_f, debuffed_color, score_single_cells, run_mgr, face_center_color, face_cell_bonuses)
				var rank := _score_face_result_rank(cand_res, c0 == f[p0] and c1 == f[p1])
				if rank > best_rank:
					best_rank = rank
					best_res = cand_res
		_attach_prism_triggers(best_res, face, prism_indices)
		return best_res
	else:
		# For 3+ Prisms on one face: optimize iteratively across candidate colors + unified fill.
		for cid in candidates:
			for p_idx in prism_indices:
				temp_f[p_idx] = cid
			var uni_res := _evaluate_face_fixed(face, temp_f, debuffed_color, score_single_cells, run_mgr, face_center_color, face_cell_bonuses)
			var uni_rank := _score_face_result_rank(uni_res, false)
			if uni_rank > best_rank:
				best_rank = uni_rank
				best_res = uni_res
		temp_f = f.duplicate()
		for p_idx in prism_indices:
			var best_c := temp_f[p_idx]
			for cid in candidates:
				temp_f[p_idx] = cid
				var step_res := _evaluate_face_fixed(face, temp_f, debuffed_color, score_single_cells, run_mgr, face_center_color, face_cell_bonuses)
				var step_rank := _score_face_result_rank(step_res, cid == f[p_idx])
				if step_rank > best_rank:
					best_rank = step_rank
					best_res = step_res
					best_c = cid
			temp_f[p_idx] = best_c
		_attach_prism_triggers(best_res, face, prism_indices)
		return best_res


static func _attach_prism_triggers(face_res: Dictionary, face: int, prism_indices: Array[int]) -> void:
	if face_res.is_empty() or prism_indices.is_empty():
		return
	var triggers: Array[Dictionary] = []
	var face_name: String = str(CubeLogic.FACE_NAMES.get(face, "Грань"))
	for p_idx in prism_indices:
		var resolved_color := -1
		var used_in_score := false
		for m in face_res.get("major", []):
			if (m.get("cells", []) as Array).has(p_idx):
				used_in_score = true
				resolved_color = int(m.get("color", -1))
				break
		if not used_in_score:
			for p in face_res.get("pairs", []):
				if (p.get("cells", []) as Array).has(p_idx):
					used_in_score = true
					resolved_color = int(p.get("color", -1))
					break
		if used_in_score:
			triggers.append({
				"face": face,
				"index": p_idx,
				"face_name": face_name,
				"color": resolved_color,
			})
	face_res["prism_triggers"] = triggers


static func _score_face_result_rank(face_res: Dictionary, keep_original_tie: bool) -> float:
	var chips := 0
	var mult := 0.0
	for p in face_res["major"]:
		chips += int(p["chips"])
		mult += float(p["mult"])
	for p in face_res["pairs"]:
		chips += int(p["chips"])
		mult += float(p["mult"])
	for s in face_res["singles"]:
		chips += int(s["chips"])
	var est_score := float(chips) * (BASE_MULT + mult)
	return est_score * 1000.0 + mult * 10.0 + float(chips) * 0.01 + (0.001 if keep_original_tie else 0.0)


static func _evaluate_face_fixed(
	face: int,
	f: PackedInt32Array,
	debuffed_color: int,
	score_single_cells: bool,
	run_mgr: RunManager,
	face_center_color: int,
	face_cell_bonuses: PackedInt32Array
) -> Dictionary:
	var major: Array[Dictionary] = []
	var pairs: Array[Dictionary] = []
	var singles: Array[Dictionary] = []
	var used: Array[bool] = [false, false, false, false, false, false, false, false, false]
	var face_name: String = str(CubeLogic.FACE_NAMES.get(face, "Грань"))
	var debuffed_count := 0

	for idx in range(9):
		if f[idx] == CubeLogic.COLOR_EMPTY:
			used[idx] = true
		elif debuffed_color >= 0 and f[idx] == debuffed_color:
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
		return _finalize_face_result(major, pairs, singles, debuffed_count, face_center_color, run_mgr, face_cell_bonuses)

	# 2. Ring (8 perimeter cells matching, center (1,1) differs)
	if _all_unused_and_equal(f, used, RING_PATTERN) and f[4] != f[0]:
		_mark_used(used, RING_PATTERN)
		major.append({
			"type": "ring",
			"label": "Кольцо",
			"face": face,
			"face_name": face_name,
			"color": f[0],
			"cells": RING_PATTERN.duplicate(),
			"extra_count": 0,
			"chips": RING_CHIPS,
			"mult": RING_MULT,
		})
		return _finalize_face_result(major, pairs, singles, debuffed_count, face_center_color, run_mgr, face_cell_bonuses)

	# 3. Double Row (2x3 block of 6 matching cells) + extra cells of same color
	for block in DOUBLE_ROW_PATTERNS:
		if _all_unused_and_equal(f, used, block):
			_mark_used(used, block)
			var dbl_entry := {
				"type": "double_row",
				"label": "Двойной ряд",
				"face": face,
				"face_name": face_name,
				"color": f[block[0]],
				"cells": block.duplicate(),
				"extra_count": 0,
				"chips": DOUBLE_ROW_CHIPS,
				"mult": DOUBLE_ROW_MULT,
			}
			_attach_extra_cells(dbl_entry, "Двойной ряд", DOUBLE_ROW_CHIPS, DOUBLE_ROW_MULT, f, used)
			major.append(dbl_entry)
			break

	# 4. Cross (5 matching cells in '+' shape [1,3,4,5,7]) + extra corner cells of same color
	if _all_unused_and_equal(f, used, CROSS_PATTERN):
		_mark_used(used, CROSS_PATTERN)
		var cross_entry := {
			"type": "cross",
			"label": "Крест",
			"face": face,
			"face_name": face_name,
			"color": f[4],
			"cells": CROSS_PATTERN.duplicate(),
			"extra_count": 0,
			"chips": CROSS_CHIPS,
			"mult": CROSS_MULT,
		}
		_attach_extra_cells(cross_entry, "Крест", CROSS_CHIPS, CROSS_MULT, f, used)
		major.append(cross_entry)

	# 5. Lines (3 matching cells horizontally or vertically) + extra cells of same color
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
	for entry in line_entries:
		_attach_extra_cells(entry, "Линия", LINE_CHIPS, LINE_MULT, f, used)
		major.append(entry)

	# 6. Diagonals (3 matching cells along main or anti-diagonal) + extra cells of same color
	var diag_entries: Array[Dictionary] = []
	for diag in DIAGONAL_PATTERNS:
		if _all_unused_and_equal(f, used, diag):
			_mark_used(used, diag)
			diag_entries.append({
				"type": "diagonal",
				"label": "Диагональ",
				"face": face,
				"face_name": face_name,
				"color": f[diag[0]],
				"cells": diag.duplicate(),
				"extra_count": 0,
				"chips": DIAGONAL_CHIPS,
				"mult": DIAGONAL_MULT,
			})
	for entry in diag_entries:
		_attach_extra_cells(entry, "Диагональ", DIAGONAL_CHIPS, DIAGONAL_MULT, f, used)
		major.append(entry)

	# 7. Pairs (2 adjacent matching cells horizontally or vertically; disabled under Perfectionism modifier)
	var disable_pairs := (run_mgr != null and run_mgr.is_perfectionism_active())
	if not disable_pairs:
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

	# 8. Single diamonds (disabled by default; enabled via modifier flag score_single_cells)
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

	return _finalize_face_result(major, pairs, singles, debuffed_count, face_center_color, run_mgr, face_cell_bonuses)


static func _attach_extra_cells(
	entry: Dictionary,
	base_label: String,
	base_chips: int,
	base_mult: float,
	f: PackedInt32Array,
	used: Array[bool]
) -> void:
	var extras := _consume_extra_cells(f, used, int(entry["color"]))
	if extras.is_empty():
		return
	var cells: Array = entry["cells"]
	entry["base_label"] = base_label
	entry["base_cells"] = cells.duplicate()
	entry["extra_cells"] = extras.duplicate()
	entry["base_chips"] = base_chips
	entry["base_mult"] = base_mult
	for e_idx in extras:
		cells.append(e_idx)
	var extra_count := extras.size()
	entry["extra_count"] = extra_count
	entry["label"] = "%s (%d кл.)" % [base_label, cells.size()]
	entry["chips"] = base_chips + extra_count * EXTRA_CELL_CHIPS
	entry["mult"] = _round_tenth(base_mult + _extra_cells_mult_bonus(extra_count))


static func _finalize_face_result(
	major: Array[Dictionary],
	pairs: Array[Dictionary],
	singles: Array[Dictionary],
	debuffed_count: int,
	face_center_color: int,
	run_mgr: RunManager,
	face_cell_bonuses: PackedInt32Array
) -> Dictionary:
	for p in major:
		_apply_cell_bonuses(p, face_cell_bonuses)
		if run_mgr != null:
			_apply_upgrade_bonuses(p, face_center_color, run_mgr)
	for p in pairs:
		_apply_cell_bonuses(p, face_cell_bonuses)
		if run_mgr != null:
			_apply_upgrade_bonuses(p, face_center_color, run_mgr)
	for s in singles:
		_apply_cell_bonuses(s, face_cell_bonuses)
	return {"major": major, "pairs": pairs, "singles": singles, "debuffed_count": debuffed_count}


static func _apply_cell_bonuses(entry: Dictionary, face_cell_bonuses: PackedInt32Array) -> void:
	if face_cell_bonuses.is_empty():
		return
	var total_bonus := 0
	for ci in entry.get("cells", []):
		var idx := int(ci)
		if idx >= 0 and idx < face_cell_bonuses.size():
			total_bonus += face_cell_bonuses[idx]
	if total_bonus > 0:
		entry["chips"] = int(entry["chips"]) + total_bonus
		entry["cell_bonus_chips"] = total_bonus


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
	if color_id < 0:
		return extras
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
	if used[indices[0]] or f[indices[0]] < 0:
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
