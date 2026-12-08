class_name CubeLogic
extends RefCounted
## Pure 3x3 Rubik's Cube state, layer/slice/whole-cube rotations, and face locks on a flat 54-cell array.

enum Face {
	U = 0, ## Top (White initially)
	D = 1, ## Bottom (Yellow initially)
	L = 2, ## Left (Orange initially)
	R = 3, ## Right (Red initially)
	F = 4, ## Front (Green initially)
	B = 5, ## Back (Blue initially)
}

enum Slice {
	M = 0, ## Middle slice between L and R (follows L: U -> F -> D -> B)
	E = 1, ## Equatorial slice between U and D (follows D: F -> R -> B -> L)
	S = 2, ## Standing slice between F and B (follows F: U -> R -> D -> L)
}

const FACE_COUNT := 6
const CELLS_PER_FACE := 9
const TOTAL_CELLS := 54

## Faces visible in the isometric camera from (+X, +Y, +Z).
const VISIBLE_FACES: Array[int] = [Face.U, Face.F, Face.R]

const FACE_NAMES: Dictionary = {
	Face.U: "Верх",
	Face.D: "Низ",
	Face.L: "Лево",
	Face.R: "Право",
	Face.F: "Перед",
	Face.B: "Зад",
}

const SLICE_NAMES: Dictionary = {
	Slice.M: "Средний срез M",
	Slice.E: "Средний срез E",
	Slice.S: "Средний срез S",
}

const FACE_LETTERS: Dictionary = {
	Face.U: "U",
	Face.D: "D",
	Face.L: "L",
	Face.R: "R",
	Face.F: "F",
	Face.B: "B",
}

const STICKER_COLORS: Array[Color] = [
	Color("#F5F6FA"), # 0: White
	Color("#FFD32A"), # 1: Yellow
	Color("#FF793F"), # 2: Orange
	Color("#FF3F34"), # 3: Red
	Color("#0BE881"), # 4: Green
	Color("#3B82F6"), # 5: Blue
]

## Adjacent 3-cell strips cycling clockwise when looking at each face from outside:
## strip_0 -> strip_1 -> strip_2 -> strip_3 -> strip_0.
const ADJACENT_STRIPS_CW: Dictionary = {
	Face.U: [
		[45, 46, 47], # B top
		[27, 28, 29], # R top
		[36, 37, 38], # F top
		[18, 19, 20], # L top
	],
	Face.D: [
		[42, 43, 44], # F bottom
		[33, 34, 35], # R bottom
		[51, 52, 53], # B bottom
		[24, 25, 26], # L bottom
	],
	Face.R: [
		[2, 5, 8],    # U right
		[51, 48, 45], # B left (reversed y)
		[11, 14, 17], # D right
		[38, 41, 44], # F right
	],
	Face.L: [
		[0, 3, 6],    # U left
		[36, 39, 42], # F left
		[9, 12, 15],  # D left
		[53, 50, 47], # B right (reversed y)
	],
	Face.F: [
		[6, 7, 8],    # U bottom
		[27, 30, 33], # R left
		[11, 10, 9],  # D top (reversed x)
		[26, 23, 20], # L right (reversed y)
	],
	Face.B: [
		[0, 1, 2],    # U top
		[24, 21, 18], # L left (reversed y)
		[17, 16, 15], # D bottom (reversed x)
		[29, 32, 35], # R right
	],
}

## Middle slice 3-cell strips cycling clockwise:
const SLICE_STRIPS_CW: Dictionary = {
	Slice.M: [
		[1, 4, 7],    # U middle col
		[37, 40, 43], # F middle col
		[10, 13, 16], # D middle col
		[52, 49, 46], # B middle col (reversed y)
	],
	Slice.E: [
		[39, 40, 41], # F middle row
		[30, 31, 32], # R middle row
		[48, 49, 50], # B middle row
		[21, 22, 23], # L middle row
	],
	Slice.S: [
		[3, 4, 5],    # U middle row
		[28, 31, 34], # R middle col
		[14, 13, 12], # D middle row (reversed x)
		[25, 22, 19], # L middle col (reversed y)
	],
}

var cells: PackedInt32Array = PackedInt32Array()
var cell_stickers: Array[Dictionary] = []
var locked_faces: Array[bool] = [false, false, false, false, false, false]


func _init() -> void:
	reset_solved()


func reset_solved() -> void:
	cells.resize(TOTAL_CELLS)
	cell_stickers.clear()
	cell_stickers.resize(TOTAL_CELLS)
	for face in range(FACE_COUNT):
		var base := face * CELLS_PER_FACE
		for i in range(CELLS_PER_FACE):
			cells[base + i] = face
			cell_stickers[base + i] = {}
	clear_locks()


func clear_locks() -> void:
	locked_faces = [false, false, false, false, false, false]


func is_face_locked(face: int) -> bool:
	if face < 0 or face >= FACE_COUNT:
		return false
	return locked_faces[face]


func set_face_locked(face: int, locked: bool) -> void:
	if face >= 0 and face < FACE_COUNT:
		locked_faces[face] = locked


func toggle_face_lock(face: int) -> bool:
	if face < 0 or face >= FACE_COUNT:
		return false
	locked_faces[face] = not locked_faces[face]
	return locked_faces[face]


func clone() -> CubeLogic:
	var copy: CubeLogic = get_script().new()
	copy.cells = cells.duplicate()
	copy.cell_stickers.resize(TOTAL_CELLS)
	for i in range(TOTAL_CELLS):
		copy.cell_stickers[i] = cell_stickers[i].duplicate(true)
	copy.locked_faces = locked_faces.duplicate()
	return copy


func get_cell(face: int, index: int) -> int:
	return cells[face * CELLS_PER_FACE + index]


func get_cell_sticker(face: int, index: int) -> Dictionary:
	var flat_idx := face * CELLS_PER_FACE + index
	if flat_idx < 0 or flat_idx >= cell_stickers.size():
		return {}
	return cell_stickers[flat_idx].duplicate(true)


func set_cell_sticker(face: int, index: int, sticker: Dictionary) -> void:
	var flat_idx := face * CELLS_PER_FACE + index
	if flat_idx >= 0 and flat_idx < cell_stickers.size():
		cell_stickers[flat_idx] = sticker.duplicate(true)


func has_cell_sticker(face: int, index: int) -> bool:
	var flat_idx := face * CELLS_PER_FACE + index
	if flat_idx < 0 or flat_idx >= cell_stickers.size():
		return false
	return not cell_stickers[flat_idx].is_empty()


func clear_cell_sticker(face: int, index: int) -> void:
	var flat_idx := face * CELLS_PER_FACE + index
	if flat_idx >= 0 and flat_idx < cell_stickers.size():
		cell_stickers[flat_idx] = {}


func get_face(face: int) -> PackedInt32Array:
	var start := face * CELLS_PER_FACE
	return cells.slice(start, start + CELLS_PER_FACE)


## Returns all 27 cells across the 3 visible faces (U, F, R) in order.
func get_visible_cells() -> PackedInt32Array:
	var visible := PackedInt32Array()
	visible.resize(27)
	var offset := 0
	for face in VISIBLE_FACES:
		var base := face * CELLS_PER_FACE
		for i in range(CELLS_PER_FACE):
			visible[offset + i] = cells[base + i]
		offset += CELLS_PER_FACE
	return visible


func is_solved() -> bool:
	for face in range(FACE_COUNT):
		var base := face * CELLS_PER_FACE
		var first := cells[base]
		for i in range(1, CELLS_PER_FACE):
			if cells[base + i] != first:
				return false
	return true


static func opposite_face(face: int) -> int:
	match face:
		Face.U: return Face.D
		Face.D: return Face.U
		Face.L: return Face.R
		Face.R: return Face.L
		Face.F: return Face.B
		Face.B: return Face.F
		_: return -1


static func get_touched_faces_for_layer(face: int) -> Array[int]:
	var opp := opposite_face(face)
	var out: Array[int] = []
	for f in range(FACE_COUNT):
		if f != opp:
			out.append(f)
	return out


static func get_touched_faces_for_slice(slice: int) -> Array[int]:
	match slice:
		Slice.M:
			return [Face.U, Face.F, Face.D, Face.B]
		Slice.E:
			return [Face.F, Face.R, Face.B, Face.L]
		Slice.S:
			return [Face.U, Face.R, Face.D, Face.L]
		_:
			return []


func is_layer_move_blocked(face: int) -> bool:
	for f in get_touched_faces_for_layer(face):
		if locked_faces[f]:
			return true
	return false


func is_slice_move_blocked(slice: int) -> bool:
	for f in get_touched_faces_for_slice(slice):
		if locked_faces[f]:
			return true
	return false


## Rotates one of the 6 outer layers clockwise or counter-clockwise.
func rotate_layer(face: int, clockwise: bool = true) -> void:
	assert(face >= 0 and face < FACE_COUNT, "Invalid face index: %d" % face)
	_rotate_face_stickers(face, clockwise)
	var strips: Array = ADJACENT_STRIPS_CW[face]
	if clockwise:
		_cycle_4_strips(strips[0], strips[1], strips[2], strips[3])
	else:
		_cycle_4_strips(strips[0], strips[3], strips[2], strips[1])


## Rotates one of the 3 middle slices (M, E, S) clockwise or counter-clockwise.
func rotate_slice(slice: int, clockwise: bool = true) -> void:
	assert(slice >= 0 and slice <= Slice.S, "Invalid slice index: %d" % slice)
	var strips: Array = SLICE_STRIPS_CW[slice]
	if clockwise:
		_cycle_4_strips(strips[0], strips[1], strips[2], strips[3])
	else:
		_cycle_4_strips(strips[0], strips[3], strips[2], strips[1])


## Whole-cube rotations (no move spent; permutes both cells and locked_faces).
## x (cw=true): tilts front upward (D -> F -> U -> B -> D)
func rotate_cube_x(clockwise: bool = true) -> void:
	rotate_layer(Face.R, clockwise)
	rotate_slice(Slice.M, not clockwise)
	rotate_layer(Face.L, not clockwise)
	if clockwise:
		_cycle_4_locks(Face.D, Face.F, Face.U, Face.B)
	else:
		_cycle_4_locks(Face.D, Face.B, Face.U, Face.F)


## y (cw=true): turns cube left (R -> F -> L -> B -> R)
func rotate_cube_y(clockwise: bool = true) -> void:
	rotate_layer(Face.U, clockwise)
	rotate_slice(Slice.E, not clockwise)
	rotate_layer(Face.D, not clockwise)
	if clockwise:
		_cycle_4_locks(Face.B, Face.R, Face.F, Face.L)
	else:
		_cycle_4_locks(Face.B, Face.L, Face.F, Face.R)


## z (cw=true): rolls clockwise looking at Front (U -> R -> D -> L -> U)
func rotate_cube_z(clockwise: bool = true) -> void:
	rotate_layer(Face.F, clockwise)
	rotate_slice(Slice.S, clockwise)
	rotate_layer(Face.B, not clockwise)
	if clockwise:
		_cycle_4_locks(Face.U, Face.R, Face.D, Face.L)
	else:
		_cycle_4_locks(Face.U, Face.L, Face.D, Face.R)


## Convenience wrappers for each layer.
func rotate_up(clockwise: bool = true) -> void:
	rotate_layer(Face.U, clockwise)


func rotate_down(clockwise: bool = true) -> void:
	rotate_layer(Face.D, clockwise)


func rotate_left(clockwise: bool = true) -> void:
	rotate_layer(Face.L, clockwise)


func rotate_right(clockwise: bool = true) -> void:
	rotate_layer(Face.R, clockwise)


func rotate_front(clockwise: bool = true) -> void:
	rotate_layer(Face.F, clockwise)


func rotate_back(clockwise: bool = true) -> void:
	rotate_layer(Face.B, clockwise)


## Scrambles the cube with random valid moves, avoiding immediate cancellations.
func scramble(move_count: int = 16, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var history: Array[Dictionary] = []
	var last_face := -1
	for _i in range(move_count):
		var face := rng.randi_range(0, FACE_COUNT - 1)
		while face == last_face:
			face = rng.randi_range(0, FACE_COUNT - 1)
		var cw := rng.randi_range(0, 1) == 1
		rotate_layer(face, cw)
		history.append({"face": face, "clockwise": cw})
		last_face = face
	return history


## Unlocks all faces and runs a full scramble of moves_count valid random layer turns
## moving colors and cell_stickers together without spending moves or ticking timers.
func scramble_cube(moves_count: int = 18, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	clear_locks()
	return scramble(moves_count, rng)


static func get_color(color_id: int) -> Color:
	if color_id >= 0 and color_id < STICKER_COLORS.size():
		return STICKER_COLORS[color_id]
	return Color.MAGENTA


## Returns which cell indices (0..8) on the 3 visible faces (U, F, R) participate
## when rotating an outer layer. Used by UI highlights and animations.
static func get_visible_layer_cells(face: int) -> Dictionary:
	match face:
		Face.U:
			return {
				Face.U: [0, 1, 2, 3, 4, 5, 6, 7, 8],
				Face.F: [0, 1, 2],
				Face.R: [0, 1, 2],
			}
		Face.D:
			return {
				Face.F: [6, 7, 8],
				Face.R: [6, 7, 8],
			}
		Face.L:
			return {
				Face.U: [0, 3, 6],
				Face.F: [0, 3, 6],
			}
		Face.R:
			return {
				Face.U: [2, 5, 8],
				Face.F: [2, 5, 8],
				Face.R: [0, 1, 2, 3, 4, 5, 6, 7, 8],
			}
		Face.F:
			return {
				Face.U: [6, 7, 8],
				Face.F: [0, 1, 2, 3, 4, 5, 6, 7, 8],
				Face.R: [0, 3, 6],
			}
		Face.B:
			return {
				Face.U: [0, 1, 2],
				Face.R: [2, 5, 8],
			}
		_:
			return {}


## Returns which cell indices (0..8) on the 3 visible faces (U, F, R) participate
## when rotating a middle slice (M, E, S).
static func get_visible_slice_cells(slice: int) -> Dictionary:
	match slice:
		Slice.M:
			return {
				Face.U: [1, 4, 7],
				Face.F: [1, 4, 7],
			}
		Slice.E:
			return {
				Face.F: [3, 4, 5],
				Face.R: [3, 4, 5],
			}
		Slice.S:
			return {
				Face.U: [3, 4, 5],
				Face.R: [1, 4, 7],
			}
		_:
			return {}


func _rotate_face_stickers(face: int, clockwise: bool) -> void:
	var b := face * CELLS_PER_FACE
	var old := cells.slice(b, b + CELLS_PER_FACE)
	var old_st: Array[Dictionary] = []
	old_st.resize(CELLS_PER_FACE)
	for i in range(CELLS_PER_FACE):
		old_st[i] = cell_stickers[b + i]

	var map_idx: Array = [6, 3, 0, 7, 4, 1, 8, 5, 2] if clockwise else [2, 5, 8, 1, 4, 7, 0, 3, 6]
	for i in range(CELLS_PER_FACE):
		var src: int = map_idx[i]
		cells[b + i] = old[src]
		cell_stickers[b + i] = old_st[src]


func _cycle_4_strips(s0: Array, s1: Array, s2: Array, s3: Array) -> void:
	var tmp0 := cells[s3[0]]
	var tmp1 := cells[s3[1]]
	var tmp2 := cells[s3[2]]
	var st_tmp0: Dictionary = cell_stickers[s3[0]]
	var st_tmp1: Dictionary = cell_stickers[s3[1]]
	var st_tmp2: Dictionary = cell_stickers[s3[2]]

	for i in range(3):
		cells[s3[i]] = cells[s2[i]]
		cell_stickers[s3[i]] = cell_stickers[s2[i]]
	for i in range(3):
		cells[s2[i]] = cells[s1[i]]
		cell_stickers[s2[i]] = cell_stickers[s1[i]]
	for i in range(3):
		cells[s1[i]] = cells[s0[i]]
		cell_stickers[s1[i]] = cell_stickers[s0[i]]

	cells[s0[0]] = tmp0
	cells[s0[1]] = tmp1
	cells[s0[2]] = tmp2
	cell_stickers[s0[0]] = st_tmp0
	cell_stickers[s0[1]] = st_tmp1
	cell_stickers[s0[2]] = st_tmp2


func _cycle_4_locks(f0: int, f1: int, f2: int, f3: int) -> void:
	var tmp := locked_faces[f3]
	locked_faces[f3] = locked_faces[f2]
	locked_faces[f2] = locked_faces[f1]
	locked_faces[f1] = locked_faces[f0]
	locked_faces[f0] = tmp
