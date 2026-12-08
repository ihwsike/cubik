class_name RunManager
extends RefCounted
## Manages Balatro-style run progression: 7 main stages (3 Edges + 1 Boss Face each),
## target scaling, bonus coins, boss metadata, and transition into Endless Mode (Stage 8+).

const MAX_MAIN_STAGE := 7
const LEVELS_PER_STAGE := 4
const MAX_MOVES := 5
const STARTING_COINS := 8
const MAX_STICKER_CASE_SLOTS := 3
const DEFAULT_MAX_SCRAMBLES := 3
const COLOR_WHITE := CubeLogic.Face.U
const COLOR_YELLOW := CubeLogic.Face.D
const COLOR_ORANGE := CubeLogic.Face.L
const COLOR_RED := CubeLogic.Face.R
const COLOR_GREEN := CubeLogic.Face.F
const COLOR_BLUE := CubeLogic.Face.B

const COLOR_ORDER: Array[int] = [
	COLOR_WHITE,
	COLOR_YELLOW,
	COLOR_GREEN,
	COLOR_BLUE,
	COLOR_RED,
	COLOR_ORANGE,
]

const COLOR_NAMES: Dictionary = {
	COLOR_WHITE: {"color": "Белый", "face": "Белая"},
	COLOR_YELLOW: {"color": "Жёлтый", "face": "Жёлтая"},
	COLOR_GREEN: {"color": "Зелёный", "face": "Зелёная"},
	COLOR_BLUE: {"color": "Синий", "face": "Синяя"},
	COLOR_RED: {"color": "Красный", "face": "Красная"},
	COLOR_ORANGE: {"color": "Оранжевый", "face": "Оранжевая"},
}

const UPGRADE_COST := 4
const COLOR_UPGRADE_CHIPS := 10
const COLOR_UPGRADE_MULT := 0.2
const FACE_UPGRADE_CHIPS := 15
const FACE_UPGRADE_MULT := 0.3

const BASE_STAGE_SCORE := 150.0
const MAIN_STAGE_GROWTH := 2.0
const ENDLESS_STAGE_GROWTH := 2.4

const LEVEL_MULTIPLIERS: Array[float] = [1.0, 1.45, 1.95, 2.65]
const EDGE_NAMES: Array[String] = ["Ребро I", "Ребро II", "Ребро III"]

const BOSSES: Array[Dictionary] = [
	{
		"stage": 1,
		"name": "Белая грань",
		"color": Color("#F5F5F5"),
		"effect_text": "Белая грань: все белые клетки и наклейки на них отключены",
		"hidden": false,
	},
	{
		"stage": 2,
		"name": "Жёлтая грань",
		"color": Color("#FFD600"),
		"effect_text": "Эффект босса в разработке",
		"hidden": false,
	},
	{
		"stage": 3,
		"name": "Зелёная грань",
		"color": Color("#00E676"),
		"effect_text": "Эффект босса в разработке",
		"hidden": false,
	},
	{
		"stage": 4,
		"name": "Синяя грань",
		"color": Color("#2979FF"),
		"effect_text": "Эффект босса в разработке",
		"hidden": false,
	},
	{
		"stage": 5,
		"name": "Красная грань",
		"color": Color("#FF1744"),
		"effect_text": "Эффект босса в разработке",
		"hidden": false,
	},
	{
		"stage": 6,
		"name": "Оранжевая грань",
		"color": Color("#FF9100"),
		"effect_text": "Эффект босса в разработке",
		"hidden": false,
	},
	{
		"stage": 7,
		"name": "Скрытая грань",
		"preview_name": "Скрытый босс ???",
		"short_tag": "???",
		"color": Color("#7C4DFF"),
		"effect_text": "Эффект босса в разработке",
		"hidden": true,
	},
]

var current_stage: int = 1
var current_level_in_stage: int = 1
var is_endless_mode: bool = false
var coins: int = STARTING_COINS
var sticker_case: Array[Dictionary] = []
var best_turn_score: int = 0
var total_run_score: int = 0
var max_scrambles: int = DEFAULT_MAX_SCRAMBLES
var current_scrambles: int = DEFAULT_MAX_SCRAMBLES
var color_levels: Dictionary = {}
var face_levels: Dictionary = {}


func _init() -> void:
	_init_upgrade_levels()


func _init_upgrade_levels() -> void:
	color_levels.clear()
	face_levels.clear()
	for cid in COLOR_ORDER:
		color_levels[cid] = 1
		face_levels[cid] = 1


func reset_run() -> void:
	current_stage = 1
	current_level_in_stage = 1
	is_endless_mode = false
	coins = STARTING_COINS
	sticker_case.clear()
	best_turn_score = 0
	total_run_score = 0
	max_scrambles = DEFAULT_MAX_SCRAMBLES
	current_scrambles = max_scrambles
	_init_upgrade_levels()


func enter_endless_mode() -> void:
	is_endless_mode = true
	current_stage = MAX_MAIN_STAGE + 1
	current_level_in_stage = 1
	restore_scrambles()


func is_boss_level() -> bool:
	return current_level_in_stage == LEVELS_PER_STAGE


func is_main_run_final_boss() -> bool:
	return not is_endless_mode and current_stage == MAX_MAIN_STAGE and is_boss_level()


func get_debuffed_color() -> int:
	if not is_endless_mode and current_stage == 1 and is_boss_level():
		return COLOR_WHITE
	return -1


func is_cell_debuffed(cell_color: int) -> bool:
	var debuffed := get_debuffed_color()
	return debuffed >= 0 and cell_color == debuffed


func get_boss_info(stage: int = -1) -> Dictionary:
	var target_stage: int = current_stage if stage < 1 else stage
	var idx: int = (target_stage - 1) % BOSSES.size()
	var info: Dictionary = BOSSES[idx].duplicate(true)
	info["display_stage"] = target_stage
	return info


func get_stage_boss_preview_name(stage: int = -1) -> String:
	var target_stage: int = current_stage if stage < 1 else stage
	var info: Dictionary = get_boss_info(target_stage)
	if bool(info.get("hidden", false)):
		# Before reaching Stage 7 Boss itself, display mysterious preview title.
		if current_stage < MAX_MAIN_STAGE or (current_stage == MAX_MAIN_STAGE and not is_boss_level()):
			return String(info.get("preview_name", "Скрытый босс ???"))
	return String(info["name"])


func get_level_name(level_in_stage: int = -1, stage: int = -1) -> String:
	var lvl: int = current_level_in_stage if level_in_stage < 1 else level_in_stage
	var st: int = current_stage if stage < 1 else stage
	if lvl >= 1 and lvl <= EDGE_NAMES.size():
		return EDGE_NAMES[lvl - 1]
	var boss: Dictionary = get_boss_info(st)
	if bool(boss.get("hidden", false)) and st == MAX_MAIN_STAGE:
		return "Грань: %s (???)" % String(boss["name"])
	return "Грань: %s" % String(boss["name"])


func get_hud_level_text() -> String:
	if current_level_in_stage >= 1 and current_level_in_stage <= EDGE_NAMES.size():
		return EDGE_NAMES[current_level_in_stage - 1]
	var boss: Dictionary = get_boss_info(current_stage)
	if bool(boss.get("hidden", false)) and current_stage == MAX_MAIN_STAGE:
		return "БОСС: %s (???)" % String(boss["name"])
	return "БОСС: %s" % String(boss["name"])


func get_stage_header_text() -> String:
	if is_endless_mode or current_stage > MAX_MAIN_STAGE:
		return "БЕСКОНЕЧНЫЙ • ЭТАП %d" % current_stage
	return "ЭТАП %d / %d" % [current_stage, MAX_MAIN_STAGE]


func get_stage_base_target(stage: int = -1) -> int:
	var st: int = maxi(1, current_stage if stage < 1 else stage)
	var growth: float = ENDLESS_STAGE_GROWTH if (is_endless_mode or st > MAX_MAIN_STAGE) else MAIN_STAGE_GROWTH
	return int(BASE_STAGE_SCORE * pow(growth, st - 1))


func get_target_score(stage: int = -1, level_in_stage: int = -1) -> int:
	var st: int = maxi(1, current_stage if stage < 1 else stage)
	var lvl: int = clampi(current_level_in_stage if level_in_stage < 1 else level_in_stage, 1, LEVELS_PER_STAGE)
	var base: float = float(get_stage_base_target(st))
	var mult: float = LEVEL_MULTIPLIERS[lvl - 1]
	return round_to_tens(base * mult)


static func round_to_tens(value: float) -> int:
	return int(round(value / 10.0) * 10.0)


func record_turn_score(gained: int) -> void:
	if gained > 0:
		total_run_score += gained
	if gained > best_turn_score:
		best_turn_score = gained


func award_unused_move_coins(moves_left: int) -> int:
	var bonus := maxi(0, moves_left)
	coins += bonus
	return bonus


func advance_level() -> bool:
	if current_level_in_stage < LEVELS_PER_STAGE:
		current_level_in_stage += 1
		return false
	current_stage += 1
	current_level_in_stage = 1
	if current_stage > MAX_MAIN_STAGE:
		is_endless_mode = true
	restore_scrambles()
	return true


func can_scramble() -> bool:
	return current_scrambles > 0


func consume_scramble() -> bool:
	if current_scrambles <= 0:
		return false
	current_scrambles -= 1
	return true


func restore_scrambles() -> void:
	current_scrambles = max_scrambles


func add_scramble(amount: int = 1) -> void:
	if amount > 0:
		current_scrambles += amount


func is_case_full() -> bool:
	return sticker_case.size() >= MAX_STICKER_CASE_SLOTS


func can_buy_sticker(cost: int) -> bool:
	return coins >= cost and not is_case_full()


func buy_sticker(sticker_id: String) -> bool:
	var item := StickerManager.make_sticker_item(sticker_id)
	if item.is_empty():
		return false
	var cost: int = int(item.get("cost", 0))
	if not can_buy_sticker(cost):
		return false
	coins -= cost
	sticker_case.append(item)
	return true


func add_sticker_to_case(item: Dictionary) -> bool:
	if item.is_empty() or is_case_full():
		return false
	sticker_case.append(item.duplicate(true))
	return true


func remove_sticker_from_case(slot_idx: int) -> Dictionary:
	if slot_idx < 0 or slot_idx >= sticker_case.size():
		return {}
	var removed: Dictionary = sticker_case[slot_idx]
	sticker_case.remove_at(slot_idx)
	return removed


func get_color_level(color_id: int) -> int:
	return int(color_levels.get(color_id, 1))


func get_face_level(face_center_color: int) -> int:
	return int(face_levels.get(face_center_color, 1))


func get_color_bonus_chips(color_id: int) -> int:
	return maxi(0, get_color_level(color_id) - 1) * COLOR_UPGRADE_CHIPS


func get_color_bonus_mult(color_id: int) -> float:
	return round(float(maxi(0, get_color_level(color_id) - 1)) * COLOR_UPGRADE_MULT * 10.0) / 10.0


func get_face_bonus_chips(face_center_color: int) -> int:
	return maxi(0, get_face_level(face_center_color) - 1) * FACE_UPGRADE_CHIPS


func get_face_bonus_mult(face_center_color: int) -> float:
	return round(float(maxi(0, get_face_level(face_center_color) - 1)) * FACE_UPGRADE_MULT * 10.0) / 10.0


func upgrade_color(color_id: int) -> int:
	if not color_levels.has(color_id):
		return 1
	var next_lvl := int(color_levels[color_id]) + 1
	color_levels[color_id] = next_lvl
	return next_lvl


func upgrade_face(face_center_color: int) -> int:
	if not face_levels.has(face_center_color):
		return 1
	var next_lvl := int(face_levels[face_center_color]) + 1
	face_levels[face_center_color] = next_lvl
	return next_lvl


func can_buy_upgrade(cost: int = UPGRADE_COST) -> bool:
	return coins >= cost


func buy_color_upgrade(color_id: int, cost: int = UPGRADE_COST) -> bool:
	return _buy_level_upgrade(color_levels, color_id, cost)


func buy_face_upgrade(face_center_color: int, cost: int = UPGRADE_COST) -> bool:
	return _buy_level_upgrade(face_levels, face_center_color, cost)


func _buy_level_upgrade(target_dict: Dictionary, color_id: int, cost: int) -> bool:
	if not target_dict.has(color_id) or not can_buy_upgrade(cost):
		return false
	coins -= cost
	target_dict[color_id] = int(target_dict[color_id]) + 1
	return true


static func get_color_display_name(color_id: int) -> String:
	var entry: Dictionary = COLOR_NAMES.get(color_id, {})
	return String(entry.get("color", "Цвет"))


static func get_face_display_name(color_id: int) -> String:
	var entry: Dictionary = COLOR_NAMES.get(color_id, {})
	return String(entry.get("face", "Сторона"))


## Counts actual cells of each of the 6 base colors across all 54 stickers of the cube.
static func count_cube_colors(cube: CubeLogic) -> Dictionary:
	var counts: Dictionary = {}
	for cid in COLOR_ORDER:
		counts[cid] = 0
	if cube == null:
		return counts
	for c in cube.cells:
		var cid := int(c)
		counts[cid] = int(counts.get(cid, 0)) + 1
	return counts
