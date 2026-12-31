class_name StickerManager
extends RefCounted
## Definitions, rarities, weighted shop rolls, targeting geometry, and turn-end rules for cube stickers.

const ID_ROOK := "rook"
const ID_BISHOP := "bishop"
const ID_LIGHTNING := "lightning"
const ID_PRISM := "prism"
const ID_BOMB := "bomb"
const ID_MASOCHIST := "masochist"
const ID_DOUBLET := "doublet"

const RARITY_COMMON := "common"
const RARITY_UNCOMMON := "uncommon"
const RARITY_RARE := "rare"

const RARITY_META: Dictionary = {
	RARITY_COMMON: {
		"id": RARITY_COMMON,
		"label": "Обычная",
		"badge": "ОБЫЧНАЯ",
		"color": Color("#94A3B8"),
		"border": Color("#64748B"),
		"bg": Color("#1E293B"),
	},
	RARITY_UNCOMMON: {
		"id": RARITY_UNCOMMON,
		"label": "Необычная",
		"badge": "НЕОБЫЧНАЯ",
		"color": Color("#2ED573"),
		"border": Color("#2ED573"),
		"bg": Color("#102B22"),
	},
	RARITY_RARE: {
		"id": RARITY_RARE,
		"label": "Редкая",
		"badge": "РЕДКАЯ",
		"color": Color("#C084FC"),
		"border": Color("#C084FC"),
		"bg": Color("#28173F"),
	},
}

const ROOK_COST := 4
const ROOK_CHIPS_PER_CELL := 10

const BISHOP_COST := 4
const BISHOP_CHIPS_PER_CELL := 11

const LIGHTNING_COST := 5
const LIGHTNING_LIFETIME := 3
const LIGHTNING_CHIPS_PER_CELL := 15
const LIGHTNING_FACE_CHIPS := LIGHTNING_CHIPS_PER_CELL * CubeLogic.CELLS_PER_FACE # +135 chips
const LIGHTNING_MULT := 1.0 # +1.0x mult
const DIAGONAL_STEP_DISTANCE := 0.7

const PRISM_COST := 6
const PRISM_LIFETIME := 10

const BOMB_COST := 5
const BOMB_LIFETIME := 5
const BOMB_CELL_PERMANENT_CHIPS := 5

const MASOCHIST_COST := 4

const DOUBLET_COST := 4
const DOUBLET_CHIPS_PER_CELL := 2
const DOUBLET_MULT_PER_CELL := 2.0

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

const BISHOP_DIAGONALS: Array[Array] = [
	[0, 4, 8],
	[2, 4, 6],
	[1, 3],
	[1, 5],
	[3, 7],
	[5, 7],
]

const CATALOG: Dictionary = {
	ID_ROOK: {
		"id": ID_ROOK,
		"name": "Ладья",
		"rarity": RARITY_COMMON,
		"weight": 30,
		"permanent": true,
		"cost": ROOK_COST,
		"timer": -1,
		"short_desc": "Постоянная. +10 фишек за клетку прямого ряда (+30).",
		"full_desc": "Постоянная наклейка (не сгорает). Выбирает прямой ряд из 3 клеток через себя и даёт +10 фишек за каждую клетку (+30 фишек) независимо от цвета.",
	},
	ID_BISHOP: {
		"id": ID_BISHOP,
		"name": "Слон",
		"rarity": RARITY_COMMON,
		"weight": 30,
		"permanent": true,
		"cost": BISHOP_COST,
		"timer": -1,
		"short_desc": "Постоянная. +11 фишек за клетку диагонали (+33 или +22).",
		"full_desc": "Постоянная наклейка (не сгорает). Выбирает длиннейшую диагональ через себя (3 клетки через центр или 2 через угол) и даёт +11 фишек за клетку (+33 / +22).",
	},
	ID_LIGHTNING: {
		"id": ID_LIGHTNING,
		"name": "Молния",
		"rarity": RARITY_UNCOMMON,
		"weight": 25,
		"permanent": false,
		"cost": LIGHTNING_COST,
		"timer": LIGHTNING_LIFETIME,
		"short_desc": "3 хода. +135 фишек и +1× всей грани. Разряд срывает наклейки по диагонали!",
		"full_desc": "+15 фишек за каждую из 9 клеток своей грани (+135 фишек) и +1.0× к множителю в конце хода.\nТаймер: 3 хода на видимых гранях.\nФинальный разряд срывает соседние наклейки по диагонали!",
	},
	ID_PRISM: {
		"id": ID_PRISM,
		"name": "Призма",
		"rarity": RARITY_RARE,
		"weight": 10,
		"permanent": false,
		"cost": PRISM_COST,
		"timer": PRISM_LIFETIME,
		"short_desc": "10 ходов. Универсальный цвет для лучших комбинаций на грани.",
		"full_desc": "Прочность: 10 ходов на видимых гранях. При подсчёте комбинаций подстраивается под цвет, дающий максимальные очки на своей грани.",
	},
	ID_BOMB: {
		"id": ID_BOMB,
		"name": "Бомба",
		"rarity": RARITY_RARE,
		"weight": 10,
		"permanent": false,
		"cost": BOMB_COST,
		"timer": BOMB_LIFETIME,
		"short_desc": "5 ходов. Взрыв крестом (5 кл. через ребра): +5 фишек к клеткам навсегда, срывает наклейки!",
		"full_desc": "Таймер: 5 ходов на видимых гранях. Взрывается плюсом (+) ровно на 5 клеток через рёбра куба: срывает наклейки на них и навсегда даёт каждой +5 фишек в комбинациях (суммируется)!",
	},
	ID_MASOCHIST: {
		"id": ID_MASOCHIST,
		"name": "Мазохист",
		"rarity": RARITY_UNCOMMON,
		"weight": 20,
		"permanent": true,
		"cost": MASOCHIST_COST,
		"timer": -1,
		"short_desc": "Постоянная. Продажа: +1 «Перемешать». Срыв на кубе: +1 «Перемешать» и +1 ход!",
		"full_desc": "Постоянная наклейка (сама очков не даёт, но усиливает потерю): при продаже даёт +1 заряд «Перемешать» (сверх лимита 3/3); при срыве Молнией или Бомбой на кубе даёт +1 «Перемешать» и +1 ход в текущем раунде!",
	},
	ID_DOUBLET: {
		"id": ID_DOUBLET,
		"name": "Дуплет",
		"rarity": RARITY_COMMON,
		"weight": 30,
		"permanent": true,
		"cost": DOUBLET_COST,
		"timer": -1,
		"short_desc": "Постоянная. Себе и соседу (всего 2 кл.): +2 фишки и +2× за каждую (+4 и +4×).",
		"full_desc": "Постоянная наклейка. Выбирает себя и 1 ортогонального соседа на этой грани (правого, либо левого у правого края): каждая из 2 клеток даёт +2 фишки и +2× к множителю (итого +4 фишки и +4×)!",
	},
}


static func get_shop_offer_ids() -> Array[String]:
	return [ID_ROOK, ID_BISHOP, ID_DOUBLET, ID_LIGHTNING, ID_MASOCHIST, ID_PRISM, ID_BOMB]


static func get_sticker_sell_price(item_or_id: Variant) -> int:
	var buy_cost := 0
	if item_or_id is Dictionary:
		var d := item_or_id as Dictionary
		if d.is_empty():
			return 0
		if d.has("cost"):
			buy_cost = int(d["cost"])
		else:
			var def := get_sticker_def(String(d.get("id", "")))
			buy_cost = int(def.get("cost", 0))
	else:
		var def := get_sticker_def(String(item_or_id))
		buy_cost = int(def.get("cost", 0))
	return floori(float(maxi(0, buy_cost)) * 0.5)


static func get_rarity_meta(rarity_id: String) -> Dictionary:
	if RARITY_META.has(rarity_id):
		return (RARITY_META[rarity_id] as Dictionary).duplicate(true)
	return (RARITY_META[RARITY_COMMON] as Dictionary).duplicate(true)


static func get_sticker_def(sticker_id: String) -> Dictionary:
	if CATALOG.has(sticker_id):
		return (CATALOG[sticker_id] as Dictionary).duplicate(true)
	return {}


static func get_sticker_rarity_meta(sticker_id: String) -> Dictionary:
	var def := get_sticker_def(sticker_id)
	return get_rarity_meta(String(def.get("rarity", RARITY_COMMON)))


static func is_sticker_permanent(item_or_id: Variant) -> bool:
	if item_or_id is Dictionary:
		var d := item_or_id as Dictionary
		if d.has("permanent"):
			return bool(d["permanent"])
		return is_sticker_permanent(String(d.get("id", "")))
	var def := get_sticker_def(String(item_or_id))
	return bool(def.get("permanent", false))


static func make_sticker_item(sticker_id: String) -> Dictionary:
	var def := get_sticker_def(sticker_id)
	if def.is_empty():
		return {}
	return {
		"id": String(def["id"]),
		"name": String(def["name"]),
		"rarity": String(def.get("rarity", RARITY_COMMON)),
		"permanent": bool(def.get("permanent", false)),
		"timer": int(def.get("timer", -1)),
		"cost": int(def.get("cost", ROOK_COST)),
	}


static func roll_shop_sticker(rng: RandomNumberGenerator = null, prefer_exclude_id: String = "") -> String:
	var excluded: Array[String] = []
	if prefer_exclude_id != "":
		excluded.append(prefer_exclude_id)
	var picked := roll_shop_sticker_excluding(rng, excluded)
	return picked if picked != "" else ID_ROOK


static func roll_shop_sticker_excluding(rng: RandomNumberGenerator = null, excluded_ids: Array[String] = []) -> String:
	var ids := get_shop_offer_ids()
	var pool: Array[String] = []
	var total_weight := 0
	for sid in ids:
		if excluded_ids.has(sid):
			continue
		var def := get_sticker_def(sid)
		var w := maxi(1, int(def.get("weight", 10)))
		pool.append(sid)
		total_weight += w
	if pool.is_empty():
		return ""

	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var pick := r.randi_range(1, total_weight)
	var acc := 0
	for sid in pool:
		var w := maxi(1, int(get_sticker_def(sid).get("weight", 10)))
		acc += w
		if pick <= acc:
			return sid
	return pool[0]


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


## Original Lightning discharge targets: 2 diagonal (face, index) cells via 3D opposite-corner stepping (~0.7 units)
## with edge wrap projection along -N onto adjacent cube faces when crossing [-1.5, +1.5].
static func get_lightning_discharge_targets(face: int, index: int) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if face < 0 or face >= CubeLogic.FACE_COUNT or index < 0 or index >= CubeLogic.CELLS_PER_FACE:
		return targets

	var basis: Dictionary = FACE_BASES[face]
	var n: Vector3 = basis["normal"]
	var cell_center := get_cell_center_3d(face, index)
	var corners := get_cell_corners_3d(face, index)

	var row := floori(float(index) / 3.0)
	var col := index % 3
	var lu := col - 1
	var lv := row - 1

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


## Returns exactly 5 distinct 3D '+' blast targets (center + 4 orthogonal rays wrapping across cube edges).
static func get_bomb_blast_targets(face: int, index: int) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if face < 0 or face >= CubeLogic.FACE_COUNT or index < 0 or index >= CubeLogic.CELLS_PER_FACE:
		return targets

	targets.append({"face": face, "index": index})

	var basis: Dictionary = FACE_BASES[face]
	var n: Vector3 = basis["normal"]
	var u: Vector3 = basis["u"]
	var v: Vector3 = basis["v"]
	var row := floori(float(index) / 3.0)
	var col := index % 3
	var lu := col - 1
	var lv := row - 1
	var cell_center := get_cell_center_3d(face, index)

	for step_dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nu := lu + step_dir.x
		var nv := lv + step_dir.y
		if nu >= -1 and nu <= 1 and nv >= -1 and nv <= 1:
			var same_idx := (nv + 1) * 3 + (nu + 1)
			targets.append({"face": face, "index": same_idx})
		else:
			var exit_dir := u * float(step_dir.x) + v * float(step_dir.y)
			var folded_p := cell_center + exit_dir * 0.5 - n * 0.5
			var adj_face := _face_from_normal(exit_dir)
			var best_idx := 0
			var best_dist_sq := INF
			for i in range(CubeLogic.CELLS_PER_FACE):
				var c := get_cell_center_3d(adj_face, i)
				var d2 := folded_p.distance_squared_to(c)
				if d2 < best_dist_sq:
					best_dist_sq = d2
					best_idx = i
			targets.append({"face": adj_face, "index": best_idx})

	return targets


static func _project_step_point_to_cube_cell(raw_point: Vector3, src_face: int, src_normal: Vector3) -> Dictionary:
	var target_face := src_face
	var p := raw_point

	for axis_idx in range(3):
		if absf(src_normal[axis_idx]) > 0.5:
			continue
		if absf(p[axis_idx]) > 1.5001:
			var out_sign := 1.0 if p[axis_idx] > 0.0 else -1.0
			var overflow := absf(p[axis_idx]) - 1.5
			p[axis_idx] = out_sign * 1.5
			p -= src_normal * overflow
			var adj_normal := Vector3.ZERO
			adj_normal[axis_idx] = out_sign
			target_face = _face_from_normal(adj_normal)
			break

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


static func get_rook_targets(face: int, index: int, cube: CubeLogic = null, run_mgr: RunManager = null) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if face < 0 or face >= CubeLogic.FACE_COUNT or index < 0 or index >= CubeLogic.CELLS_PER_FACE:
		return targets
	var row := floori(float(index) / 3.0)
	var col := index % 3
	var row_indices: Array[int] = [row * 3, row * 3 + 1, row * 3 + 2]
	var col_indices: Array[int] = [col, col + 3, col + 6]

	var row_active := _count_active_cells(face, row_indices, cube, run_mgr)
	var col_active := _count_active_cells(face, col_indices, cube, run_mgr)
	var chosen := row_indices if row_active >= col_active else col_indices
	for i in chosen:
		targets.append({"face": face, "index": i})
	return targets


static func get_bishop_targets(face: int, index: int, cube: CubeLogic = null, run_mgr: RunManager = null) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if face < 0 or face >= CubeLogic.FACE_COUNT or index < 0 or index >= CubeLogic.CELLS_PER_FACE:
		return targets

	var best_diag: Array = []
	var best_score := -1
	for diag in BISHOP_DIAGONALS:
		if not diag.has(index):
			continue
		var active_cnt := _count_active_cells(face, diag, cube, run_mgr)
		var score := active_cnt * 10 + diag.size()
		if score > best_score:
			best_score = score
			best_diag = diag

	for i in best_diag:
		targets.append({"face": face, "index": int(i)})
	return targets


static func get_doublet_targets(face: int, index: int, _cube: CubeLogic = null, _run_mgr: RunManager = null) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if face < 0 or face >= CubeLogic.FACE_COUNT or index < 0 or index >= CubeLogic.CELLS_PER_FACE:
		return targets
	var col := index % 3
	var partner := (index + 1) if col < 2 else (index - 1)
	targets.append({"face": face, "index": index})
	targets.append({"face": face, "index": partner})
	return targets


static func _count_active_cells(face: int, indices: Array, cube: CubeLogic, run_mgr: RunManager) -> int:
	if cube == null or run_mgr == null:
		return indices.size()
	var cnt := 0
	for i in indices:
		if not run_mgr.is_cell_debuffed(cube.get_cell(face, int(i))) and not BossTricks.is_cell_covered(cube, run_mgr, face, int(i)):
			cnt += 1
	return cnt


static func get_aim_preview_info(sticker_id: String, face: int, index: int, cube: CubeLogic = null, run_mgr: RunManager = null) -> Dictionary:
	var target_cells: Array[int] = []
	var risk_targets: Array[Dictionary] = []
	var chips := 0
	var mult := 0.0

	match sticker_id:
		ID_ROOK:
			for t in get_rook_targets(face, index, cube, run_mgr):
				target_cells.append(int(t["index"]))
			chips = _count_active_cells(face, target_cells, cube, run_mgr) * ROOK_CHIPS_PER_CELL
		ID_BISHOP:
			for t in get_bishop_targets(face, index, cube, run_mgr):
				target_cells.append(int(t["index"]))
			chips = _count_active_cells(face, target_cells, cube, run_mgr) * BISHOP_CHIPS_PER_CELL
		ID_DOUBLET:
			for t in get_doublet_targets(face, index, cube, run_mgr):
				target_cells.append(int(t["index"]))
			var d_cnt := _count_active_cells(face, target_cells, cube, run_mgr)
			chips = d_cnt * DOUBLET_CHIPS_PER_CELL
			mult = float(d_cnt) * DOUBLET_MULT_PER_CELL
		ID_MASOCHIST:
			target_cells = [index]
		ID_LIGHTNING:
			target_cells = [0, 1, 2, 3, 4, 5, 6, 7, 8]
			chips = LIGHTNING_FACE_CHIPS
			mult = LIGHTNING_MULT
			risk_targets = get_lightning_discharge_targets(face, index)
		ID_PRISM:
			target_cells = [index]
		ID_BOMB:
			for t in get_bomb_blast_targets(face, index):
				if int(t["face"]) == face:
					target_cells.append(int(t["index"]))
			risk_targets = get_bomb_blast_targets(face, index)

	return {
		"cells": target_cells,
		"risk_targets": risk_targets,
		"chips": chips,
		"mult": mult,
	}


## Returns active sticker bonuses across the 3 visible faces before end-of-turn timer tick.
static func evaluate_visible_bonuses(cube: CubeLogic, run_mgr: RunManager = null) -> Array[Dictionary]:
	var bonuses: Array[Dictionary] = []
	if cube == null:
		return bonuses
	if run_mgr != null and run_mgr.is_stickers_disabled():
		return bonuses

	for face in CubeLogic.VISIBLE_FACES:
		var face_name: String = str(CubeLogic.FACE_NAMES.get(face, "Грань"))
		for idx in range(CubeLogic.CELLS_PER_FACE):
			var st: Dictionary = cube.get_cell_sticker(face, idx)
			if st.is_empty():
				continue
			if run_mgr != null and (run_mgr.is_cell_debuffed(cube.get_cell(face, idx)) or BossTricks.is_cell_covered(cube, run_mgr, face, idx)):
				continue

			var sid := String(st.get("id", ""))
			match sid:
				ID_ROOK:
					var targets := get_rook_targets(face, idx, cube, run_mgr)
					var cells: Array[int] = []
					for t in targets:
						cells.append(int(t["index"]))
					var active_cnt := _count_active_cells(face, cells, cube, run_mgr)
					if active_cnt > 0:
						bonuses.append({
							"id": ID_ROOK,
							"label": "Ладья",
							"face": face,
							"index": idx,
							"face_name": face_name,
							"chips": active_cnt * ROOK_CHIPS_PER_CELL,
							"mult": 0.0,
							"cells": cells,
						})
				ID_BISHOP:
					var targets := get_bishop_targets(face, idx, cube, run_mgr)
					var cells: Array[int] = []
					for t in targets:
						cells.append(int(t["index"]))
					var active_cnt := _count_active_cells(face, cells, cube, run_mgr)
					if active_cnt > 0:
						bonuses.append({
							"id": ID_BISHOP,
							"label": "Слон",
							"face": face,
							"index": idx,
							"face_name": face_name,
							"chips": active_cnt * BISHOP_CHIPS_PER_CELL,
							"mult": 0.0,
							"cells": cells,
						})
				ID_DOUBLET:
					var d_targets := get_doublet_targets(face, idx, cube, run_mgr)
					var d_cells: Array[int] = []
					for t in d_targets:
						d_cells.append(int(t["index"]))
					var d_active := _count_active_cells(face, d_cells, cube, run_mgr)
					if d_active > 0:
						bonuses.append({
							"id": ID_DOUBLET,
							"label": "Дуплет",
							"face": face,
							"index": idx,
							"face_name": face_name,
							"chips": d_active * DOUBLET_CHIPS_PER_CELL,
							"mult": float(d_active) * DOUBLET_MULT_PER_CELL,
							"cells": d_cells,
						})
				ID_LIGHTNING:
					if int(st.get("timer", 0)) > 0:
						bonuses.append({
							"id": ID_LIGHTNING,
							"label": "Молния",
							"face": face,
							"index": idx,
							"face_name": face_name,
							"chips": LIGHTNING_FACE_CHIPS,
							"mult": LIGHTNING_MULT,
							"timer_before": int(st.get("timer", 0)),
							"cells": [0, 1, 2, 3, 4, 5, 6, 7, 8],
						})
	return bonuses


## Destroys a sticker on (face, index) due to an external effect (Lightning, Bomb, etc.),
## triggering Masochist (+1 scramble & +1 extra move) when applicable.
static func destroy_cell_sticker(
	cube: CubeLogic,
	face: int,
	index: int,
	run_mgr: RunManager = null,
	source_id: String = ""
) -> Dictionary:
	if cube == null or not cube.has_cell_sticker(face, index):
		return {"had_sticker": false, "removed_id": "", "masochist_triggered": false}
	var removed: Dictionary = cube.get_cell_sticker(face, index)
	var removed_id := String(removed.get("id", ""))
	cube.clear_cell_sticker(face, index)
	var triggered_masochist := (removed_id == ID_MASOCHIST)
	if triggered_masochist and run_mgr != null:
		run_mgr.add_scramble(1)
	return {
		"had_sticker": true,
		"removed_id": removed_id,
		"masochist_triggered": triggered_masochist,
		"source": source_id,
	}


## Ticks visible temporary stickers (Lightning 3 turns, Prism 10 turns, Bomb 5 turns) at turn end.
## Suppressed stickers on debuffed/EMP cells are skipped (timer paused, no discharge).
static func tick_turn_end(cube: CubeLogic, run_mgr: RunManager = null) -> Dictionary:
	var decremented: Array[Dictionary] = []
	var triggered: Array[Dictionary] = []
	var explosions: Array[Dictionary] = []
	var stripped_cells: Array[Dictionary] = []
	var expired_cells: Array[Dictionary] = []
	var suppressed: Array[Dictionary] = []
	var masochist_triggers: Array[Dictionary] = []

	if cube == null:
		return {
			"decremented": decremented,
			"discharges": triggered,
			"explosions": explosions,
			"stripped_cells": stripped_cells,
			"expired_cells": expired_cells,
			"suppressed": suppressed,
			"masochist_triggers": masochist_triggers,
		}

	if run_mgr != null and run_mgr.is_stickers_disabled():
		for face in CubeLogic.VISIBLE_FACES:
			for idx in range(CubeLogic.CELLS_PER_FACE):
				var st_emp: Dictionary = cube.get_cell_sticker(face, idx)
				if not st_emp.is_empty():
					suppressed.append({"face": face, "index": idx, "id": String(st_emp.get("id", ""))})
		return {
			"decremented": decremented,
			"discharges": triggered,
			"explosions": explosions,
			"stripped_cells": stripped_cells,
			"expired_cells": expired_cells,
			"suppressed": suppressed,
			"masochist_triggers": masochist_triggers,
		}

	var expire_prisms: Array[Dictionary] = []
	var triggered_bombs: Array[Dictionary] = []
	for face in CubeLogic.VISIBLE_FACES:
		for idx in range(CubeLogic.CELLS_PER_FACE):
			var st: Dictionary = cube.get_cell_sticker(face, idx)
			if st.is_empty():
				continue
			var sid := String(st.get("id", ""))
			if is_sticker_permanent(st):
				continue
			if run_mgr != null and (run_mgr.is_cell_debuffed(cube.get_cell(face, idx)) or BossTricks.is_cell_covered(cube, run_mgr, face, idx)):
				suppressed.append({"face": face, "index": idx, "id": sid})
				continue

			if sid == ID_LIGHTNING or sid == ID_PRISM or sid == ID_BOMB:
				var new_timer := int(st.get("timer", 1)) - 1
				st["timer"] = new_timer
				cube.set_cell_sticker(face, idx, st)
				decremented.append({"face": face, "index": idx, "id": sid, "timer": new_timer})
				if new_timer <= 0:
					if sid == ID_LIGHTNING:
						triggered.append({"face": face, "index": idx})
					elif sid == ID_BOMB:
						triggered_bombs.append({"face": face, "index": idx})
					else:
						expire_prisms.append({"face": face, "index": idx, "id": ID_PRISM})

	# Resolve final Lightning discharges (burn self + strip 3D opposite-corner diagonal targets).
	for trig in triggered:
		var f: int = trig["face"]
		var i: int = trig["index"]
		cube.clear_cell_sticker(f, i)
		expired_cells.append({"face": f, "index": i, "id": ID_LIGHTNING})
		var targets := get_lightning_discharge_targets(f, i)
		trig["targets"] = targets
		for t in targets:
			var tf: int = t["face"]
			var ti: int = t["index"]
			var dest := destroy_cell_sticker(cube, tf, ti, run_mgr, ID_LIGHTNING)
			if bool(dest["masochist_triggered"]):
				masochist_triggers.append({"face": tf, "index": ti, "source": ID_LIGHTNING})
			stripped_cells.append({
				"face": tf,
				"index": ti,
				"had_sticker": bool(dest["had_sticker"]),
				"removed_id": String(dest["removed_id"]),
			})

	# Resolve Bomb explosions (destroy all stickers on 5 '+' cells + permanently buff all 5 cells by +5 chips).
	for b_trig in triggered_bombs:
		var bf: int = b_trig["face"]
		var bi: int = b_trig["index"]
		var b_targets := get_bomb_blast_targets(bf, bi)
		var b_stripped := 0
		for t in b_targets:
			var tf: int = t["face"]
			var ti: int = t["index"]
			if tf == bf and ti == bi:
				cube.clear_cell_sticker(tf, ti)
			else:
				var dest := destroy_cell_sticker(cube, tf, ti, run_mgr, ID_BOMB)
				if bool(dest["had_sticker"]):
					b_stripped += 1
				if bool(dest["masochist_triggered"]):
					masochist_triggers.append({"face": tf, "index": ti, "source": ID_BOMB})
			cube.add_cell_chip_bonus(tf, ti, BOMB_CELL_PERMANENT_CHIPS)
		expired_cells.append({"face": bf, "index": bi, "id": ID_BOMB})
		explosions.append({
			"face": bf,
			"index": bi,
			"targets": b_targets,
			"destroyed_others": b_stripped,
		})

	for exp_p in expire_prisms:
		cube.clear_cell_sticker(int(exp_p["face"]), int(exp_p["index"]))
		expired_cells.append(exp_p)

	return {
		"decremented": decremented,
		"discharges": triggered,
		"explosions": explosions,
		"stripped_cells": stripped_cells,
		"expired_cells": expired_cells,
		"suppressed": suppressed,
		"masochist_triggers": masochist_triggers,
	}
