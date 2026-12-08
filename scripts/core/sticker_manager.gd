class_name StickerManager
extends RefCounted
## Definitions and rules for special cube stickers, starting with "Молния" (Lightning).

const ID_LIGHTNING := "lightning"

const LIGHTNING_COST := 5
const LIGHTNING_LIFETIME := 3
const LIGHTNING_CHIPS_PER_CELL := 15
const LIGHTNING_FACE_CHIPS := LIGHTNING_CHIPS_PER_CELL * CubeLogic.CELLS_PER_FACE # +135 chips
const DIAGONAL_STEP_DISTANCE := 0.7

## 3D orthonormal tangent basis (normal, u, v) per cube face on [-1.5, +1.5]^3,
## matching CubeView._get_cubie_outer_faces.
const FACE_BASES: Dictionary = {
	CubeLogic.Face.U: {"normal": Vector3(0, 1, 0), "u": Vector3(1, 0, 0), "v": Vector3(0, 0, 1)},
	CubeLogic.Face.D: {"normal": Vector3(0, -1, 0), "u": Vector3(1, 0, 0), "v": Vector3(0, 0, -1)},
	CubeLogic.Face.F: {"normal": Vector3(0, 0, 1), "u": Vector3(1, 0, 0), "v": Vector3(0, -1, 0)},
	CubeLogic.Face.B: {"normal": Vector3(0, 0, -1), "u": Vector3(-1, 0, 0), "v": Vector3(0, -1, 0)},
	CubeLogic.Face.R: {"normal": Vector3(1, 0, 0), "u": Vector3(0, 0, -1), "v": Vector3(0, -1, 0)},
	CubeLogic.Face.L: {"normal": Vector3(-1, 0, 0), "u": Vector3(0, 0, 1), "v": Vector3(0, -1, 0)},
}

const CATALOG: Dictionary = {
	ID_LIGHTNING: {
		"id": ID_LIGHTNING,
		"name": "Молния",
		"cost": LIGHTNING_COST,
		"timer": LIGHTNING_LIFETIME,
		"short_desc": "+15 фишек × 9 клеток грани (+135). Таймер: 3 хода.",
		"full_desc": "+15 фишек за каждую из 9 клеток своей грани (+135 фишек) в конце хода.\nТаймер: 3 хода на видимых гранях.\nФинальный разряд срывает наклейки по диагонали!",
	},
}


static func get_shop_offer_ids() -> Array[String]:
	return [ID_LIGHTNING]


static func get_sticker_def(sticker_id: String) -> Dictionary:
	if CATALOG.has(sticker_id):
		return (CATALOG[sticker_id] as Dictionary).duplicate(true)
	return {}


static func make_sticker_item(sticker_id: String) -> Dictionary:
	var def := get_sticker_def(sticker_id)
	if def.is_empty():
		return {}
	return {
		"id": String(def["id"]),
		"name": String(def["name"]),
		"timer": int(def.get("timer", LIGHTNING_LIFETIME)),
		"cost": int(def.get("cost", LIGHTNING_COST)),
	}


## Returns the 3D center of cell (face, index) on the [-1.5, +1.5]^3 cube.
static func get_cell_center_3d(face: int, index: int) -> Vector3:
	var basis: Dictionary = FACE_BASES[face]
	var n: Vector3 = basis["normal"]
	var u: Vector3 = basis["u"]
	var v: Vector3 = basis["v"]
	var row := floori(float(index) / 3.0)
	var col := index % 3
	return n * 1.5 + u * float(col - 1) + v * float(row - 1)


## Returns the 4 3D corner vertices [V0(-u,-v), V1(+u,-v), V2(+u,+v), V3(-u,+v)] of a cell.
static func get_cell_corners_3d(face: int, index: int) -> Array[Vector3]:
	var basis: Dictionary = FACE_BASES[face]
	var u: Vector3 = basis["u"]
	var v: Vector3 = basis["v"]
	var c := get_cell_center_3d(face, index)
	return [
		c - u * 0.5 - v * 0.5,
		c + u * 0.5 - v * 0.5,
		c + u * 0.5 + v * 0.5,
		c - u * 0.5 + v * 0.5,
	]


## Returns the 2 diagonal (face, index) target cells via 3D opposite-corner stepping (~0.7 units)
## with edge wrap projection along -N onto adjacent cube faces when crossing [-1.5, +1.5].
static func get_lightning_discharge_targets(face: int, index: int) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if face < 0 or face >= CubeLogic.FACE_COUNT or index < 0 or index >= CubeLogic.CELLS_PER_FACE:
		return targets

	var basis: Dictionary = FACE_BASES[face]
	var n: Vector3 = basis["normal"]
	var cell_center := get_cell_center_3d(face, index)
	var corners := get_cell_corners_3d(face, index) # V0(-u,-v), V1(+u,-v), V2(+u,+v), V3(-u,+v)

	var row := floori(float(index) / 3.0)
	var col := index % 3
	var lu := col - 1
	var lv := row - 1

	# Choose the opposite-corner pair [idx_a, idx_b]:
	# - Corner cell: pick the cross-seam diagonal (never pointing toward face center or 3-face corner vertex).
	# - Edge/Center cell: pick V0 <-> V2.
	var pair_indices: Array = [0, 2]
	if absi(lu) == 1 and absi(lv) == 1 and lu * lv > 0:
		pair_indices = [1, 3]

	for corner_idx in pair_indices:
		var corner_pos: Vector3 = corners[corner_idx]
		var step_dir := (corner_pos - cell_center).normalized()
		var raw_point := corner_pos + step_dir * DIAGONAL_STEP_DISTANCE
		var resolved := _project_step_point_to_cube_cell(raw_point, face, n)
		if not resolved.is_empty():
			targets.append(resolved)

	return targets


static func _project_step_point_to_cube_cell(raw_point: Vector3, src_face: int, src_normal: Vector3) -> Dictionary:
	var target_face := src_face
	var p := raw_point

	# Check if the point crossed outside [-1.5, +1.5] along an axis perpendicular to src_normal.
	for axis_idx in range(3):
		if absf(src_normal[axis_idx]) > 0.5:
			continue
		if absf(p[axis_idx]) > 1.5001:
			var out_sign := 1.0 if p[axis_idx] > 0.0 else -1.0
			var overflow := absf(p[axis_idx]) - 1.5
			p[axis_idx] = out_sign * 1.5
			# Fold the overflow along -N onto the adjacent face.
			p -= src_normal * overflow
			var adj_normal := Vector3.ZERO
			adj_normal[axis_idx] = out_sign
			target_face = _face_from_normal(adj_normal)
			break

	# Clamp any remaining micro-epsilon and snap to the nearest cell center on target_face.
	p = p.clamp(Vector3(-1.5, -1.5, -1.5), Vector3(1.5, 1.5, 1.5))
	var best_idx := 0
	var best_dist_sq := INF
	for i in range(CubeLogic.CELLS_PER_FACE):
		var c := get_cell_center_3d(target_face, i)
		var d2 := p.distance_squared_to(c)
		if d2 < best_dist_sq:
			best_dist_sq = d2
			best_idx = i

	return {"face": target_face, "index": best_idx}


static func _face_from_normal(n: Vector3) -> int:
	if n.y > 0.5:
		return CubeLogic.Face.U
	if n.y < -0.5:
		return CubeLogic.Face.D
	if n.z > 0.5:
		return CubeLogic.Face.F
	if n.z < -0.5:
		return CubeLogic.Face.B
	if n.x > 0.5:
		return CubeLogic.Face.R
	return CubeLogic.Face.L


## Returns active sticker bonuses across the 3 visible faces before end-of-turn timer tick.
static func evaluate_visible_bonuses(cube: CubeLogic, run_mgr: RunManager = null) -> Array[Dictionary]:
	var bonuses: Array[Dictionary] = []
	if cube == null:
		return bonuses

	for face in CubeLogic.VISIBLE_FACES:
		var face_name: String = str(CubeLogic.FACE_NAMES.get(face, "Грань"))
		for idx in range(CubeLogic.CELLS_PER_FACE):
			var st: Dictionary = cube.get_cell_sticker(face, idx)
			if st.is_empty():
				continue
			if run_mgr != null and run_mgr.is_cell_debuffed(cube.get_cell(face, idx)):
				continue
			if String(st.get("id", "")) == ID_LIGHTNING and int(st.get("timer", 0)) > 0:
				bonuses.append({
					"id": ID_LIGHTNING,
					"label": "Молния",
					"face": face,
					"index": idx,
					"face_name": face_name,
					"chips": LIGHTNING_FACE_CHIPS,
					"timer_before": int(st.get("timer", 0)),
					"cells": [0, 1, 2, 3, 4, 5, 6, 7, 8],
				})
	return bonuses


## Decrements visible Lightning timers at the end of a spent move and resolves timer == 0 discharges.
## Suppressed stickers on debuffed cells are skipped (timer paused, no discharge).
## Returns summary dict with decremented, discharges, stripped_cells, and suppressed arrays.
static func tick_turn_end(cube: CubeLogic, run_mgr: RunManager = null) -> Dictionary:
	var decremented: Array[Dictionary] = []
	var triggered: Array[Dictionary] = []
	var stripped_cells: Array[Dictionary] = []
	var suppressed: Array[Dictionary] = []

	if cube == null:
		return {
			"decremented": decremented,
			"discharges": triggered,
			"stripped_cells": stripped_cells,
			"suppressed": suppressed,
		}

	# Snapshot visible lightnings and decrement their timer by 1 (unless debuffed).
	for face in CubeLogic.VISIBLE_FACES:
		for idx in range(CubeLogic.CELLS_PER_FACE):
			var st: Dictionary = cube.get_cell_sticker(face, idx)
			if st.is_empty():
				continue
			if run_mgr != null and run_mgr.is_cell_debuffed(cube.get_cell(face, idx)):
				suppressed.append({"face": face, "index": idx, "id": String(st.get("id", ""))})
				continue
			if String(st.get("id", "")) == ID_LIGHTNING:
				var new_timer := int(st.get("timer", 1)) - 1
				st["timer"] = new_timer
				cube.set_cell_sticker(face, idx, st)
				decremented.append({"face": face, "index": idx, "timer": new_timer})
				if new_timer <= 0:
					triggered.append({"face": face, "index": idx})

	# Resolve final discharges (burn self + strip diagonal targets).
	for trig in triggered:
		var f: int = trig["face"]
		var i: int = trig["index"]
		cube.clear_cell_sticker(f, i)
		var targets := get_lightning_discharge_targets(f, i)
		trig["targets"] = targets
		for t in targets:
			var tf: int = t["face"]
			var ti: int = t["index"]
			var had_sticker: bool = cube.has_cell_sticker(tf, ti)
			var removed: Dictionary = cube.get_cell_sticker(tf, ti)
			if had_sticker:
				cube.clear_cell_sticker(tf, ti)
			stripped_cells.append({
				"face": tf,
				"index": ti,
				"had_sticker": had_sticker,
				"removed_id": String(removed.get("id", "")),
			})

	return {
		"decremented": decremented,
		"discharges": triggered,
		"stripped_cells": stripped_cells,
		"suppressed": suppressed,
	}
