class_name RunManager
extends RefCounted
## Manages Balatro-style run progression: 7 main stages (3 Edges + 1 Boss Face each),
## target scaling, bonus coins, boss metadata, and transition into Endless Mode (Stage 8+).

const MAX_MAIN_STAGE := 7
const LEVELS_PER_STAGE := 4
const MAX_MOVES := 5
const STARTING_COINS := 4
const CLEAR_BASE_REWARD := 3
const CLEAR_BOSS_REWARD := 5
const MOVES_COIN_STEP := 2
const INTEREST_COINS_STEP := 6
const MAX_INTEREST_BONUS := 3
const BASE_REROLL_COST := 1
const MAX_STICKER_CASE_SLOTS := 3
const MAX_TOOL_SLOTS := 2
const DEFAULT_MAX_SCRAMBLES := 3

const WORKSHOP_PLATE := "plate"
const WORKSHOP_CORNER := "corner"
const WORKSHOP_SCRAPER := "scraper"
const WORKSHOP_TWEEZERS := "tweezers"
const WORKSHOP_PLATE_COST := 4
const WORKSHOP_CORNER_COST := 6
const WORKSHOP_SCRAPER_COST := 4
const WORKSHOP_TWEEZERS_COST := 5
const FINAL_BOSS_NAME := "Великий Скрамбл"
const FINAL_BOSS_PHASE1_END := 0.33
const FINAL_BOSS_PHASE2_END := 0.66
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
const POST_BOSS1_TARGET_BOOST := 1.30

const MOD_FADING := "fading"
const MOD_JAMMED := "jammed"
const MOD_PERFECTIONISM := "perfectionism"
const MOD_PUFF_PUFF := "puff_puff"
const MOD_GLUTTONY := "gluttony"
const MOD_MONOCHROME := "monochrome"
const MOD_BLIND_SPOT := "blind_spot"
const MOD_EMP := "emp"
# Tricks that belong to one boss, see BossTricks.
const MOD_THIEF := "thief"
const MOD_DEAL := "deal"
const MOD_SWAP := "swap"
const MOD_MOON := "moon"
const MOD_DRAIN := "drain"
const MOD_CLOCK := "clock"
const MOD_FROST := "frost"
const MOD_ARMOR := "armor"
const MOD_WRAP := "wrap"
const MOD_GAZE := "gaze"
const MOD_CROWS := "crows"
const MOD_MIRROR := "mirror"
const MOD_SONG := "song"
const MOD_JUDGE := "judge"

const PUFF_PUFF_MAX_MOVES := 2
const PUFF_PUFF_TARGET_FACTOR := 0.65
const GLUTTONY_PCT_PER_STICKER := 15

const TIER1_MODIFIERS: Array[String] = [
	MOD_FADING,
	MOD_JAMMED,
	MOD_PERFECTIONISM,
	MOD_PUFF_PUFF,
]

const TIER2_MODIFIERS: Array[String] = [
	MOD_GLUTTONY,
	MOD_MONOCHROME,
	MOD_BLIND_SPOT,
	MOD_EMP,
]

const ALL_BOSS_MODIFIERS: Array[String] = [
	MOD_FADING,
	MOD_JAMMED,
	MOD_PERFECTIONISM,
	MOD_PUFF_PUFF,
	MOD_GLUTTONY,
	MOD_MONOCHROME,
	MOD_BLIND_SPOT,
	MOD_EMP,
]

const BOSS_MODIFIER_CATALOG: Dictionary = {
	MOD_FADING: {
		"id": MOD_FADING,
		"tier": 1,
		"tier_label": "Умеренный",
		"icon": "🥀",
		"name": "Выцветание",
		"short_desc": "1 случайный цвет не приносит очки и множитель на протяжении боя.",
	},
	MOD_JAMMED: {
		"id": MOD_JAMMED,
		"tier": 1,
		"tier_label": "Умеренный",
		"icon": "🔒",
		"name": "Заклинивание",
		"short_desc": "В начале боя 2 случайные клетки получают замки, блокирующие слои через них.",
	},
	MOD_PERFECTIONISM: {
		"id": MOD_PERFECTIONISM,
		"tier": 1,
		"tier_label": "Умеренный",
		"icon": "📐",
		"name": "Перфекционизм",
		"short_desc": "«Пара (2 рядом)» даёт 0 очков — засчитываются только комбинации от Диагонали / Линии и выше.",
	},
	MOD_PUFF_PUFF: {
		"id": MOD_PUFF_PUFF,
		"tier": 1,
		"tier_label": "Умеренный",
		"icon": "💨",
		"name": "Паф-паф",
		"short_desc": "Всего 2 хода вместо 5, но целевой порог очков Босса снижен на 35%.",
	},
	MOD_GLUTTONY: {
		"id": MOD_GLUTTONY,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "⚖️",
		"name": "Чревоугодие",
		"short_desc": "Порог очков Босса увеличивается на +15% за каждую вашу наклейку (в Кейсе и на кубе).",
	},
	MOD_MONOCHROME: {
		"id": MOD_MONOCHROME,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "◐",
		"name": "Монохром",
		"short_desc": "Клетки куба чёрно-белые (очки считаются обычно); наклейки и отметки взрыва остаются цветными.",
	},
	MOD_BLIND_SPOT: {
		"id": MOD_BLIND_SPOT,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "❓",
		"name": "Слепая зона",
		"short_desc": "Одна из боковых граней скрывает цвета клеток под «?» до завершения хода.",
	},
	MOD_EMP: {
		"id": MOD_EMP,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "📡",
		"name": "ЭМИ-помехи",
		"short_desc": "Отключаются эффекты всех наклеек и блокируется кнопка «Перемешать».",
	},
	MOD_THIEF: {
		"id": MOD_THIEF,
		"tier": 1,
		"tier_label": "Умеренный",
		"icon": "🦝",
		"name": "Кража",
		"short_desc": "Каждый второй ход крадёт наклейку с куба, а если их нет — монету. После победы всё возвращает.",
	},
	MOD_DEAL: {
		"id": MOD_DEAL,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "📜",
		"name": "Сделка",
		"short_desc": "Три фазы: сначала ходы ×1.5, потом каждый ход сгорает наклейка, в конце ходы ×0.5. Наклейки вернутся после победы.",
	},
	MOD_SWAP: {
		"id": MOD_SWAP,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🎩",
		"name": "Фокус",
		"short_desc": "После хода меняет местами 2 пары клеток. Стрелки на кубе показывают, какие.",
	},
	MOD_MOON: {
		"id": MOD_MOON,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🌕",
		"name": "Полнолуние",
		"short_desc": "Каждый второй ход самая дорогая комбинация не считается.",
	},
	MOD_DRAIN: {
		"id": MOD_DRAIN,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🍷",
		"name": "Жажда",
		"short_desc": "Один цвет не даёт очков. Каждые 2 хода выпивает новый.",
	},
	MOD_CLOCK: {
		"id": MOD_CLOCK,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "⏰",
		"name": "Цейтнот",
		"short_desc": "На каждый ход даётся 20 секунд. Не успели — ход сгорает.",
	},
	MOD_FROST: {
		"id": MOD_FROST,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "❄️",
		"name": "Мороз",
		"short_desc": "После хода замерзает слой: его нельзя крутить. Комбинация от Линии и выше на нём разбивает лёд.",
	},
	MOD_ARMOR: {
		"id": MOD_ARMOR,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🛡️",
		"name": "Броня",
		"short_desc": "Ход слабее 10% здоровья босса не наносит урона.",
	},
	MOD_WRAP: {
		"id": MOD_WRAP,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🩹",
		"name": "Бинты",
		"short_desc": "Каждый ход бинт закрывает клетку: 0 очков. Поверните её грань — бинт спадёт.",
	},
	MOD_GAZE: {
		"id": MOD_GAZE,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "👁️",
		"name": "Взгляд",
		"short_desc": "Горгона смотрит на одну грань: комбинации на ней дают половину. Каждый ход взгляд переходит.",
	},
	MOD_CROWS: {
		"id": MOD_CROWS,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🐦",
		"name": "Вороны",
		"short_desc": "Вороны закрывают 3 клетки: 0 очков. Каждый ход они перелетают.",
	},
	MOD_MIRROR: {
		"id": MOD_MIRROR,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🃏",
		"name": "Кривое зеркало",
		"short_desc": "Каждый второй ход слои крутятся в обратную сторону.",
	},
	MOD_SONG: {
		"id": MOD_SONG,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "🎵",
		"name": "Песня",
		"short_desc": "Русалка называет комбинацию. Соберёте её — множитель ×1.5, соберёте другую — ×0.5.",
	},
	MOD_JUDGE: {
		"id": MOD_JUDGE,
		"tier": 2,
		"tier_label": "Сложный",
		"icon": "⚖️",
		"name": "Суд",
		"short_desc": "Ход слабее планки лечит архангела. В каждой из трёх фаз планка выше.",
	},
}

const LEVEL_MULTIPLIERS: Array[float] = [1.0, 1.45, 1.95, 2.65]
const EDGE_NAMES: Array[String] = ["Ребро I", "Ребро II", "Ребро III"]

## The bosses of a chapter always come in the same order, the last one is its final.
## All bosses are shuffled only in the endless mode.
const CHAPTERS: Array[Array] = [
	["skeleton", "mouse", "goblin", "ghost", "witch", "dragon", "cthulhu"],
]

## All bosses. One with a "modifier" always brings it, the others get a random one.
## "is_final" marks the strongest boss of a chapter.
const BOSS_ROSTER: Dictionary = {
	"skeleton": {"name": "Скелет"},
	"mouse": {"name": "Мышь"},
	"goblin": {"name": "Гоблин"},
	"ghost": {"name": "Призрак"},
	"witch": {"name": "Ведьма"},
	"dragon": {"name": "Дракон"},
	"cthulhu": {"name": FINAL_BOSS_NAME, "is_final": true},
	"raccoon": {"name": "Енот-вор", "modifier": MOD_THIEF},
	"imp": {"name": "Дьяволёнок", "modifier": MOD_DEAL, "is_final": true},
	"magician": {"name": "Фокусник", "modifier": MOD_SWAP},
	"werewolf": {"name": "Оборотень", "modifier": MOD_MOON},
	"vampiress": {"name": "Вампирша", "modifier": MOD_DRAIN},
	"clockmaker": {"name": "Часовщик", "modifier": MOD_CLOCK},
	"ice_queen": {"name": "Ледяная королева", "modifier": MOD_FROST},
	"black_knight": {"name": "Чёрный рыцарь", "modifier": MOD_ARMOR},
	"mummy": {"name": "Мумия", "modifier": MOD_WRAP},
	"gorgon": {"name": "Горгона", "modifier": MOD_GAZE},
	"scarecrow": {"name": "Пугало", "modifier": MOD_CROWS},
	"jester": {"name": "Арлекин", "modifier": MOD_MIRROR},
	"mermaid": {"name": "Русалка", "modifier": MOD_SONG},
	"archangel": {"name": "Архангел", "modifier": MOD_JUDGE, "is_final": true},
}

## What belongs to a stage whoever guards it: its colour and the texts of the final.
const BOSSES: Array[Dictionary] = [
	{
		"stage": 1,
		"color": Color("#F5F5F5"),
		"effect_text": "Модификатор этапа определяется случайно",
		"hidden": false,
	},
	{
		"stage": 2,
		"color": Color("#FFD600"),
		"effect_text": "Модификатор этапа определяется случайно",
		"hidden": false,
	},
	{
		"stage": 3,
		"color": Color("#00E676"),
		"effect_text": "Модификатор этапа определяется случайно",
		"hidden": false,
	},
	{
		"stage": 4,
		"color": Color("#2979FF"),
		"effect_text": "Модификатор этапа определяется случайно",
		"hidden": false,
	},
	{
		"stage": 5,
		"color": Color("#FF9100"),
		"effect_text": "Модификатор этапа определяется случайно",
		"hidden": false,
	},
	{
		"stage": 6,
		"color": Color("#FF1744"),
		"effect_text": "Модификатор этапа определяется случайно",
		"hidden": false,
	},
	{
		"stage": 7,
		"preview_name": "Скрытый босс ???",
		"short_tag": "7/7",
		"color": Color("#7C4DFF"),
		"effect_text": "3 фазы: Заклинивание (0–33%) → Монохром (33–66%) → Слепая зона (66–100%)",
		"hidden": true,
	},
]

var current_stage: int = 1
var current_level_in_stage: int = 1
var is_endless_mode: bool = false
var coins: int = STARTING_COINS
var sticker_case: Array[Dictionary] = []
var tool_slots: Array[Dictionary] = []
var stage_offered_or_bought_stickers: Array[String] = []
var stage_bought_stickers: Array[String] = []
var best_turn_score: int = 0
var total_run_score: int = 0
var max_scrambles: int = DEFAULT_MAX_SCRAMBLES
var current_scrambles: int = DEFAULT_MAX_SCRAMBLES
var shop_reroll_cost: int = BASE_REROLL_COST
var color_levels: Dictionary = {}
var face_levels: Dictionary = {}
## Stage number -> id of its boss in this run.
var stage_bosses: Dictionary = {}
## Bosses that have not shown up in the endless mode yet.
var _endless_bag: Array[String] = []
## Moves already made in the current level.
var boss_turn: int = 0
var stolen_goods: Array[Dictionary] = []
## The cells the magician is going to swap: {face, a, b}.
var swap_plan: Array[Dictionary] = []
## The share of the HP of the boss that is already gone, from 0 to 1.
var boss_progress: float = 0.0
## Cells under the crows: x is a visible face, y a cell. They keep their places when the cube is turned.
var crow_cells: Array[Vector2i] = []
## The face the gorgon looks at, or -1.
var gazed_face: int = -1
## The type of the combination the mermaid sings about, see Scorer.
var song: String = ""
var stage_modifiers: Dictionary = {}
var stage_fading_colors: Dictionary = {}
var stage_blind_faces: Dictionary = {}
var active_boss_sticker_count: int = -1
var final_boss_phase: int = 1
var _boss_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_boss_rng.randomize()
	_init_upgrade_levels()
	_generate_stage_modifiers(_boss_rng)


func _init_upgrade_levels() -> void:
	color_levels.clear()
	face_levels.clear()
	for cid in COLOR_ORDER:
		color_levels[cid] = 1
		face_levels[cid] = 1


func reset_run(rng: RandomNumberGenerator = null) -> void:
	current_stage = 1
	current_level_in_stage = 1
	is_endless_mode = false
	coins = STARTING_COINS
	sticker_case.clear()
	tool_slots.clear()
	stage_offered_or_bought_stickers.clear()
	stage_bought_stickers.clear()
	best_turn_score = 0
	total_run_score = 0
	max_scrambles = DEFAULT_MAX_SCRAMBLES
	current_scrambles = max_scrambles
	shop_reroll_cost = BASE_REROLL_COST
	active_boss_sticker_count = -1
	final_boss_phase = 1
	_init_upgrade_levels()
	_generate_stage_modifiers(rng if rng != null else _boss_rng)


func _generate_stage_modifiers(rng: RandomNumberGenerator) -> void:
	stage_modifiers.clear()
	stage_fading_colors.clear()
	stage_blind_faces.clear()
	stage_bosses.clear()
	_endless_bag.clear()
	for st in range(1, MAX_MAIN_STAGE + 1):
		stage_bosses[st] = CHAPTERS[0][st - 1]

	var t1 := TIER1_MODIFIERS.duplicate()
	_shuffle_strings(t1, rng)
	stage_modifiers[1] = t1[0]
	stage_modifiers[2] = t1[1]

	var remaining: Array[String] = [t1[2], t1[3]]
	for m in TIER2_MODIFIERS:
		remaining.append(m)
	_shuffle_strings(remaining, rng)
	for st in range(3, 7):
		stage_modifiers[st] = remaining[st - 3]
	for st: int in stage_bosses:
		stage_modifiers[st] = BOSS_ROSTER[stage_bosses[st]].get("modifier", stage_modifiers.get(st, ""))

	stage_modifiers[MAX_MAIN_STAGE] = ""

	for st in range(1, MAX_MAIN_STAGE):
		var mid := String(stage_modifiers.get(st, ""))
		_init_stage_modifier_params(st, mid, rng)

	# Pre-roll side face for Stage 7 Final Boss ("Великий Скрамбл") Phase 3 Blind Spot.
	var side_faces: Array[int] = [CubeLogic.Face.F, CubeLogic.Face.R]
	stage_blind_faces[MAX_MAIN_STAGE] = side_faces[rng.randi_range(0, side_faces.size() - 1)]


## In the endless mode everybody comes in a random order and nobody comes twice until all have been
## met. Every seventh stage still belongs to the final boss of a chapter.
func _draw_endless_boss(stage: int, rng: RandomNumberGenerator) -> String:
	var finals := get_final_bosses()
	if stage % MAX_MAIN_STAGE == 0:
		return finals[rng.randi_range(0, finals.size() - 1)]
	if _endless_bag.is_empty():
		for id: String in BOSS_ROSTER:
			if not id in finals:
				_endless_bag.append(id)
		_shuffle_strings(_endless_bag, rng)
	return _endless_bag.pop_back()


static func get_final_bosses() -> Array[String]:
	var finals: Array[String] = []
	for id: String in BOSS_ROSTER:
		if BOSS_ROSTER[id].get("is_final", false):
			finals.append(id)
	return finals


func get_stage_boss_id(stage: int = -1) -> String:
	var st: int = current_stage if stage < 1 else stage
	if st > MAX_MAIN_STAGE:
		_ensure_endless_stage_modifier(st)
	return String(stage_bosses.get(st, ""))


## Puts a boss with its trick on a stage.
func set_stage_boss_for_test(stage: int, boss_id: String) -> void:
	stage_bosses[stage] = boss_id
	if BOSS_ROSTER[boss_id].has("modifier"):
		set_stage_modifier_for_test(stage, BOSS_ROSTER[boss_id]["modifier"])


func _init_stage_modifier_params(stage: int, mod_id: String, rng: RandomNumberGenerator) -> void:
	if mod_id in [MOD_FADING, MOD_DRAIN]:
		stage_fading_colors[stage] = COLOR_ORDER[rng.randi_range(0, COLOR_ORDER.size() - 1)]
	elif mod_id == MOD_BLIND_SPOT:
		var side_faces: Array[int] = [CubeLogic.Face.F, CubeLogic.Face.R]
		stage_blind_faces[stage] = side_faces[rng.randi_range(0, side_faces.size() - 1)]


static func _shuffle_strings(arr: Array[String], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func enter_endless_mode() -> void:
	is_endless_mode = true
	current_stage = MAX_MAIN_STAGE + 1
	current_level_in_stage = 1
	stage_offered_or_bought_stickers.clear()
	stage_bought_stickers.clear()
	active_boss_sticker_count = -1
	final_boss_phase = 1
	_ensure_endless_stage_modifier(current_stage)
	restore_scrambles()


func _ensure_endless_stage_modifier(stage: int) -> void:
	if stage > MAX_MAIN_STAGE and not stage_modifiers.has(stage):
		stage_bosses[stage] = _draw_endless_boss(stage, _boss_rng)
		var any_modifier := ALL_BOSS_MODIFIERS[_boss_rng.randi_range(0, ALL_BOSS_MODIFIERS.size() - 1)]
		var picked := String(BOSS_ROSTER[stage_bosses[stage]].get("modifier", any_modifier))
		stage_modifiers[stage] = picked
		_init_stage_modifier_params(stage, picked, _boss_rng)


func is_boss_level() -> bool:
	return current_level_in_stage == LEVELS_PER_STAGE


func is_main_run_final_boss() -> bool:
	return not is_endless_mode and current_stage == MAX_MAIN_STAGE and is_boss_level()


func get_stage_modifier_id(stage: int = -1) -> String:
	var target_stage: int = current_stage if stage < 1 else stage
	if target_stage == MAX_MAIN_STAGE:
		return ""
	if target_stage > MAX_MAIN_STAGE and not stage_modifiers.has(target_stage):
		_ensure_endless_stage_modifier(target_stage)
	return String(stage_modifiers.get(target_stage, ""))


func set_stage_modifier_for_test(stage: int, mod_id: String, extra_param: int = -1) -> void:
	stage_modifiers[stage] = mod_id
	if mod_id in [MOD_FADING, MOD_DRAIN]:
		stage_fading_colors[stage] = extra_param if extra_param >= 0 else COLOR_WHITE
	elif mod_id == MOD_BLIND_SPOT:
		stage_blind_faces[stage] = extra_param if extra_param in [CubeLogic.Face.F, CubeLogic.Face.R] else CubeLogic.Face.F


static func get_modifier_def(mod_id: String) -> Dictionary:
	return (BOSS_MODIFIER_CATALOG.get(mod_id, {}) as Dictionary).duplicate(true)


func get_final_boss_phase_modifier_id(phase: int = -1) -> String:
	var ph := final_boss_phase if phase < 1 else phase
	match ph:
		1:
			return MOD_JAMMED
		2:
			return MOD_MONOCHROME
		3:
			return MOD_BLIND_SPOT
		_:
			return MOD_JAMMED


func get_final_boss_phase_label(phase: int = -1) -> String:
	var ph := final_boss_phase if phase < 1 else phase
	match ph:
		1:
			return "Фаза 1/3 (0–33%) • Заклинивание"
		2:
			return "Фаза 2/3 (33–66%) • Монохром"
		3:
			return "Фаза 3/3 (66–100%) • Слепая зона"
		_:
			return "Фаза 1/3 • Заклинивание"


func reset_final_boss_phase() -> void:
	final_boss_phase = 1


func compute_final_boss_phase(current_score: int, current_target: int) -> int:
	if current_target <= 0:
		return 1
	var ratio := float(current_score) / float(current_target)
	if ratio >= FINAL_BOSS_PHASE2_END:
		return 3
	if ratio >= FINAL_BOSS_PHASE1_END:
		return 2
	return 1


func update_final_boss_phase(current_score: int, current_target: int) -> Dictionary:
	if not is_main_run_final_boss():
		return {"changed": false, "from_phase": final_boss_phase, "to_phase": final_boss_phase}
	var next_phase := compute_final_boss_phase(current_score, current_target)
	if next_phase == final_boss_phase:
		return {"changed": false, "from_phase": final_boss_phase, "to_phase": final_boss_phase}
	var prev_phase := final_boss_phase
	final_boss_phase = next_phase
	return {
		"changed": true,
		"from_phase": prev_phase,
		"to_phase": next_phase,
		"modifier_id": get_final_boss_phase_modifier_id(next_phase),
	}


func get_active_boss_modifier_id() -> String:
	if not is_boss_level():
		return ""
	if is_main_run_final_boss():
		return get_final_boss_phase_modifier_id(final_boss_phase)
	return get_stage_modifier_id(current_stage)


func has_active_boss_modifier(mod_id: String) -> bool:
	return get_active_boss_modifier_id() == mod_id


func get_debuffed_color() -> int:
	if has_active_boss_modifier(MOD_FADING) or has_active_boss_modifier(MOD_DRAIN):
		return int(stage_fading_colors.get(current_stage, COLOR_WHITE))
	return -1


func is_cell_debuffed(cell_color: int) -> bool:
	var debuffed := get_debuffed_color()
	return debuffed >= 0 and cell_color == debuffed


func is_perfectionism_active() -> bool:
	return has_active_boss_modifier(MOD_PERFECTIONISM)


func is_monochrome_active() -> bool:
	return has_active_boss_modifier(MOD_MONOCHROME)


func is_stickers_disabled() -> bool:
	return has_active_boss_modifier(MOD_EMP)


func is_scramble_disabled_by_boss() -> bool:
	return has_active_boss_modifier(MOD_EMP)


func get_blind_spot_face() -> int:
	if has_active_boss_modifier(MOD_BLIND_SPOT):
		return int(stage_blind_faces.get(current_stage, CubeLogic.Face.F))
	return -1


func get_level_max_moves(stage: int = -1, level_in_stage: int = -1) -> int:
	var st: int = maxi(1, current_stage if stage < 1 else stage)
	var lvl: int = clampi(current_level_in_stage if level_in_stage < 1 else level_in_stage, 1, LEVELS_PER_STAGE)
	if lvl == LEVELS_PER_STAGE and get_stage_modifier_id(st) == MOD_PUFF_PUFF:
		return PUFF_PUFF_MAX_MOVES
	return MAX_MOVES


static func count_total_player_stickers(run_mgr: RunManager, cube: CubeLogic = null) -> Dictionary:
	var case_cnt := run_mgr.sticker_case.size() if run_mgr != null else 0
	var cube_cnt := 0
	if cube != null:
		for st in cube.cell_stickers:
			if not (st as Dictionary).is_empty():
				cube_cnt += 1
	return {
		"case": case_cnt,
		"cube": cube_cnt,
		"total": case_cnt + cube_cnt,
	}


func snapshot_boss_gluttony_stickers(cube: CubeLogic) -> int:
	if is_boss_level() and get_stage_modifier_id(current_stage) == MOD_GLUTTONY:
		active_boss_sticker_count = int(count_total_player_stickers(self, cube)["total"])
	else:
		active_boss_sticker_count = -1
	return active_boss_sticker_count


func _resolve_gluttony_sticker_count(target_stage: int, cube: CubeLogic = null, sticker_override: int = -1) -> int:
	if sticker_override >= 0:
		return sticker_override
	if target_stage == current_stage and is_boss_level() and active_boss_sticker_count >= 0:
		return active_boss_sticker_count
	return int(count_total_player_stickers(self, cube)["total"])


func get_boss_modifier_display(stage: int = -1, cube: CubeLogic = null, sticker_override: int = -1) -> Dictionary:
	var st: int = current_stage if stage < 1 else stage
	var boss := get_boss_info(st)
	var mod_id := get_stage_modifier_id(st)
	var preview_name := get_stage_boss_preview_name(st)
	if st == MAX_MAIN_STAGE:
		if current_stage == MAX_MAIN_STAGE and is_boss_level():
			mod_id = get_final_boss_phase_modifier_id(final_boss_phase)
		else:
			return {
				"stage": st,
				"has_modifier": false,
				"is_final_boss": true,
				"phase": 0,
				"id": "",
				"tier": 3,
				"tier_label": "Финал • 3 фазы",
				"icon": "👑",
				"name": FINAL_BOSS_NAME,
				"desc": String(boss.get("effect_text", "")),
				"boss_name": preview_name,
				"boss_color": boss["color"],
				"gluttony_stickers": 0,
				"gluttony_pct": 0,
			}
	if mod_id == "" or not BOSS_MODIFIER_CATALOG.has(mod_id):
		return {
			"stage": st,
			"has_modifier": false,
			"id": "",
			"tier": 0,
			"tier_label": "Финал" if st == MAX_MAIN_STAGE else "",
			"icon": "👑",
			"name": "Без модификатора",
			"desc": String(boss.get("effect_text", "Без модификатора")),
			"boss_name": preview_name,
			"boss_color": boss["color"],
			"gluttony_stickers": 0,
			"gluttony_pct": 0,
		}

	var def := get_modifier_def(mod_id)
	var desc := String(def.get("short_desc", ""))
	var glut_cnt := 0
	var glut_pct := 0

	if mod_id == MOD_FADING:
		var fading_cid := int(stage_fading_colors.get(st, COLOR_WHITE))
		var c_name := get_color_display_name(fading_cid)
		desc = "Отключает цвет «%s»: 0 очков и ×, наклейки на нём спят (помечается в «СОСТАВЕ КУБА»)." % c_name
	elif mod_id == MOD_DRAIN:
		desc = "Цвет «%s» выпит: 0 очков и ×. Каждые %d хода — новый цвет." % [get_color_display_name(int(stage_fading_colors.get(st, COLOR_WHITE))), BossTricks.DRAIN_EVERY]
	elif mod_id == MOD_GLUTTONY:
		var counts := count_total_player_stickers(self, cube)
		glut_cnt = _resolve_gluttony_sticker_count(st, cube, sticker_override)
		glut_pct = glut_cnt * GLUTTONY_PCT_PER_STICKER
		if st == current_stage and is_boss_level() and active_boss_sticker_count >= 0:
			desc = "Порог очков +15%% за наклейку. Учтено наклеек: %d (+%d%% к порогу)." % [glut_cnt, glut_pct]
		else:
			desc = "Порог очков +15%% за наклейку. Сейчас учтено: %d (в кейсе: %d, на кубе: %d) → +%d%% к порогу." % [
				glut_cnt,
				int(counts["case"]),
				int(counts["cube"]),
				glut_pct,
			]
	elif mod_id == MOD_BLIND_SPOT:
		var bf := int(stage_blind_faces.get(st, CubeLogic.Face.F))
		var side_str := "левая-передняя (Перед)" if bf == CubeLogic.Face.F else "правая боковая (Право)"
		desc = "Боковая грань (%s) скрывает цвета под «?» до завершения хода." % side_str

	var disp_name := String(def.get("name", ""))
	var disp_icon := String(def.get("icon", ""))
	var disp_tier := String(def.get("tier_label", "Умеренный"))
	var is_final := (st == MAX_MAIN_STAGE and current_stage == MAX_MAIN_STAGE and is_boss_level())
	if is_final:
		disp_name = "%s • %s" % [get_final_boss_phase_label(final_boss_phase).split(" • ")[0], disp_name]
		disp_tier = "Финал • Фаза %d/3" % final_boss_phase

	return {
		"stage": st,
		"has_modifier": true,
		"is_final_boss": is_final,
		"phase": final_boss_phase if is_final else 0,
		"id": mod_id,
		"tier": int(def.get("tier", 1)),
		"tier_label": disp_tier,
		"icon": disp_icon,
		"name": disp_name,
		"desc": desc,
		"boss_name": preview_name,
		"boss_color": boss["color"],
		"gluttony_stickers": glut_cnt,
		"gluttony_pct": glut_pct,
	}


func get_boss_info(stage: int = -1, cube: CubeLogic = null) -> Dictionary:
	var target_stage: int = current_stage if stage < 1 else stage
	var idx: int = (target_stage - 1) % BOSSES.size()
	var info: Dictionary = BOSSES[idx].duplicate(true)
	info["display_stage"] = target_stage
	info["id"] = get_stage_boss_id(target_stage)
	info["name"] = BOSS_ROSTER[info["id"]]["name"]
	var mod_id := get_stage_modifier_id(target_stage)
	info["modifier_id"] = mod_id
	if mod_id != "" and BOSS_MODIFIER_CATALOG.has(mod_id):
		var mod_def := get_modifier_def(mod_id)
		info["modifier_tier"] = int(mod_def.get("tier", 1))
		info["modifier_icon"] = String(mod_def.get("icon", ""))
		info["modifier_name"] = String(mod_def.get("name", ""))
		# Build modifier-aware effect text cleanly without recursive get_boss_info loop.
		if mod_id == MOD_FADING:
			var fc := int(stage_fading_colors.get(target_stage, COLOR_WHITE))
			info["effect_text"] = "%s (%s): цвет «%s» отключён (0 очков и ×)" % [
				info["modifier_name"],
				String(mod_def.get("tier_label", "")),
				get_color_display_name(fc),
			]
		elif mod_id == MOD_GLUTTONY:
			var cnt := _resolve_gluttony_sticker_count(target_stage, cube, -1)
			var pct := cnt * GLUTTONY_PCT_PER_STICKER
			info["effect_text"] = "%s: учтено наклеек: %d (+%d%% к порогу)" % [
				info["modifier_name"],
				cnt,
				pct,
			]
		else:
			info["effect_text"] = "%s: %s" % [info["modifier_name"], String(mod_def.get("short_desc", ""))]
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
		return "Босс: %s (???)" % String(boss["name"])
	return "Босс: %s" % String(boss["name"])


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
	var boost: float = POST_BOSS1_TARGET_BOOST if st >= 2 else 1.0
	return int(BASE_STAGE_SCORE * pow(growth, st - 1) * boost)


func get_target_score(stage: int = -1, level_in_stage: int = -1, cube: CubeLogic = null, sticker_override: int = -1) -> int:
	var st: int = maxi(1, current_stage if stage < 1 else stage)
	var lvl: int = clampi(current_level_in_stage if level_in_stage < 1 else level_in_stage, 1, LEVELS_PER_STAGE)
	var base: float = float(get_stage_base_target(st))
	var mult: float = LEVEL_MULTIPLIERS[lvl - 1]
	var factor: float = 1.0
	if lvl == LEVELS_PER_STAGE:
		var mod_id := get_stage_modifier_id(st)
		if mod_id == MOD_PUFF_PUFF:
			factor = PUFF_PUFF_TARGET_FACTOR
		elif mod_id == MOD_GLUTTONY:
			var cnt := _resolve_gluttony_sticker_count(st, cube, sticker_override)
			factor = 1.0 + float(cnt * GLUTTONY_PCT_PER_STICKER) / 100.0
	return round_to_tens(base * mult * factor)


static func round_to_tens(value: float) -> int:
	return int(round(value / 10.0) * 10.0)


func record_turn_score(gained: int) -> void:
	if gained > 0:
		total_run_score += gained
	if gained > best_turn_score:
		best_turn_score = gained


func award_unused_move_coins(moves_left: int) -> int:
	var bonus := floori(float(maxi(0, moves_left)) / float(MOVES_COIN_STEP))
	coins += bonus
	return bonus


func award_level_clear_rewards(moves_left: int) -> Dictionary:
	var base_reward := CLEAR_BOSS_REWARD if is_boss_level() else CLEAR_BASE_REWARD
	var unused_moves := floori(float(maxi(0, moves_left)) / float(MOVES_COIN_STEP))
	var interest := mini(MAX_INTEREST_BONUS, floori(float(maxi(0, coins)) / float(INTEREST_COINS_STEP)))
	var total := base_reward + unused_moves + interest
	coins += total
	return {
		"base": base_reward,
		"moves": unused_moves,
		"interest": interest,
		"total": total,
	}


func reset_shop_reroll_cost() -> void:
	shop_reroll_cost = BASE_REROLL_COST


func can_reroll_shop() -> bool:
	return coins >= shop_reroll_cost


func consume_shop_reroll() -> bool:
	if coins < shop_reroll_cost:
		return false
	coins -= shop_reroll_cost
	shop_reroll_cost += 1
	return true


func advance_level() -> bool:
	reset_shop_reroll_cost()
	active_boss_sticker_count = -1
	final_boss_phase = 1
	if current_level_in_stage < LEVELS_PER_STAGE:
		current_level_in_stage += 1
		return false
	current_stage += 1
	current_level_in_stage = 1
	stage_offered_or_bought_stickers.clear()
	stage_bought_stickers.clear()
	if current_stage > MAX_MAIN_STAGE:
		is_endless_mode = true
		_ensure_endless_stage_modifier(current_stage)
	restore_scrambles()
	return true


func can_scramble() -> bool:
	return current_scrambles > 0 and not is_scramble_disabled_by_boss()


func consume_scramble() -> bool:
	if not can_scramble():
		return false
	current_scrambles -= 1
	return true


func restore_scrambles() -> void:
	current_scrambles = maxi(current_scrambles, max_scrambles)


func add_scramble(amount: int = 1) -> void:
	if amount > 0:
		current_scrambles += amount


func is_case_full() -> bool:
	return sticker_case.size() >= MAX_STICKER_CASE_SLOTS


func can_buy_sticker(cost: int, sticker_id: String = "") -> bool:
	if coins < cost or is_case_full():
		return false
	if sticker_id != "" and stage_bought_stickers.has(sticker_id):
		return false
	return true


func has_seen_sticker_in_stage(sticker_id: String) -> bool:
	return sticker_id != "" and stage_offered_or_bought_stickers.has(sticker_id)


func is_sticker_bought_in_stage(sticker_id: String) -> bool:
	return sticker_id != "" and stage_bought_stickers.has(sticker_id)


func record_stage_sticker_seen(sticker_id: String) -> void:
	if sticker_id != "" and not stage_offered_or_bought_stickers.has(sticker_id):
		stage_offered_or_bought_stickers.append(sticker_id)


func roll_shop_sticker_for_stage(rng: RandomNumberGenerator = null, extra_exclude: Array[String] = []) -> String:
	var excluded: Array[String] = stage_offered_or_bought_stickers.duplicate()
	for ex in extra_exclude:
		if ex != "" and not excluded.has(ex):
			excluded.append(ex)
	var picked := StickerManager.roll_shop_sticker_excluding(rng, excluded)
	if picked != "":
		record_stage_sticker_seen(picked)
	return picked


func buy_sticker(sticker_id: String) -> bool:
	if stage_bought_stickers.has(sticker_id):
		return false
	var item := StickerManager.make_sticker_item(sticker_id)
	if item.is_empty():
		return false
	var cost: int = int(item.get("cost", 0))
	if not can_buy_sticker(cost, sticker_id):
		return false
	coins -= cost
	sticker_case.append(item)
	record_stage_sticker_seen(sticker_id)
	if not stage_bought_stickers.has(sticker_id):
		stage_bought_stickers.append(sticker_id)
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


func sell_sticker_from_case(slot_idx: int) -> Dictionary:
	var item := remove_sticker_from_case(slot_idx)
	if item.is_empty():
		return {"sold": false}
	return _apply_sticker_sale(item)


func _apply_sticker_sale(item: Dictionary) -> Dictionary:
	var sell_price := StickerManager.get_sticker_sell_price(item)
	coins += sell_price
	var sid := String(item.get("id", ""))
	var bonus_scrambles := 0
	if sid == StickerManager.ID_MASOCHIST:
		add_scramble(1)
		bonus_scrambles = 1
	return {
		"sold": true,
		"item": item,
		"id": sid,
		"name": String(item.get("name", "Наклейка")),
		"coins": sell_price,
		"bonus_scrambles": bonus_scrambles,
	}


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


func get_workshop_item_cost(tool_id: String) -> int:
	match tool_id:
		WORKSHOP_PLATE:
			return WORKSHOP_PLATE_COST
		WORKSHOP_CORNER:
			return WORKSHOP_CORNER_COST
		WORKSHOP_SCRAPER:
			return WORKSHOP_SCRAPER_COST
		WORKSHOP_TWEEZERS:
			return WORKSHOP_TWEEZERS_COST
		_:
			return 0


func is_tool_slots_full() -> bool:
	return tool_slots.size() >= MAX_TOOL_SLOTS


func can_buy_tool_to_slot(tool_id: String) -> bool:
	var cost := get_workshop_item_cost(tool_id)
	if cost <= 0 or not (tool_id in [WORKSHOP_SCRAPER, WORKSHOP_TWEEZERS]):
		return false
	return coins >= cost and not is_tool_slots_full()


func buy_tool_to_slot(tool_id: String) -> bool:
	match tool_id:
		WORKSHOP_SCRAPER:
			return buy_tool_scraper()
		WORKSHOP_TWEEZERS:
			return buy_tool_tweezers()
		_:
			return false


func can_buy_scraper_to_slot() -> bool:
	return coins >= WORKSHOP_SCRAPER_COST and not is_tool_slots_full()


func buy_tool_scraper() -> bool:
	if not can_buy_scraper_to_slot():
		return false
	coins -= WORKSHOP_SCRAPER_COST
	tool_slots.append({
		"id": WORKSHOP_SCRAPER,
		"name": "Скребок",
		"cost": WORKSHOP_SCRAPER_COST,
	})
	return true


func can_buy_tweezers_to_slot() -> bool:
	return coins >= WORKSHOP_TWEEZERS_COST and not is_tool_slots_full()


func buy_tool_tweezers() -> bool:
	if not can_buy_tweezers_to_slot():
		return false
	coins -= WORKSHOP_TWEEZERS_COST
	tool_slots.append({
		"id": WORKSHOP_TWEEZERS,
		"name": "Магнитный пинцет",
		"cost": WORKSHOP_TWEEZERS_COST,
	})
	return true


func add_tool_to_slots(item: Dictionary) -> bool:
	if item.is_empty() or is_tool_slots_full():
		return false
	tool_slots.append(item.duplicate(true))
	return true


func remove_tool_slot(slot_idx: int) -> Dictionary:
	if slot_idx < 0 or slot_idx >= tool_slots.size():
		return {}
	var removed: Dictionary = tool_slots[slot_idx]
	tool_slots.remove_at(slot_idx)
	return removed


func can_buy_workshop_item(tool_id: String, _cube: CubeLogic = null) -> bool:
	var cost := get_workshop_item_cost(tool_id)
	if cost <= 0 or coins < cost:
		return false
	if tool_id in [WORKSHOP_SCRAPER, WORKSHOP_TWEEZERS]:
		return not is_tool_slots_full()
	return true


func apply_workshop_plate(cube: CubeLogic, face: int, cell_index: int, color_id: int, cost: int = WORKSHOP_PLATE_COST) -> bool:
	if cube == null or coins < cost:
		return false
	if not cube.paint_cell(face, cell_index, color_id):
		return false
	coins -= cost
	return true


func apply_workshop_corner(cube: CubeLogic, face: int, cell_index: int, color_id: int, cost: int = WORKSHOP_CORNER_COST) -> Array[Dictionary]:
	if cube == null or coins < cost:
		return []
	var painted := cube.paint_corner_cubie(face, cell_index, color_id)
	if painted.is_empty():
		return []
	coins -= cost
	return painted


## Dual-mode Scraper from tool slot:
## - Scenario A (cell has tactical sticker): strips & sells sticker at floor(50%), keeps underlying color intact, activates Masochist if stripped.
## - Scenario B (colored cell without sticker): scrapes cell color into empty matte black (COLOR_EMPTY = -1).
## - Already empty black cell without sticker: rejected without consuming Scraper.
func use_scraper_tool(slot_idx: int, cube: CubeLogic, face: int, cell_index: int) -> Dictionary:
	if cube == null or slot_idx < 0 or slot_idx >= tool_slots.size():
		return {"applied": false}
	var tool_item: Dictionary = tool_slots[slot_idx]
	if String(tool_item.get("id", "")) != WORKSHOP_SCRAPER:
		return {"applied": false}
	if face < 0 or face >= CubeLogic.FACE_COUNT or cell_index < 0 or cell_index >= CubeLogic.CELLS_PER_FACE:
		return {"applied": false}

	if cube.has_cell_sticker(face, cell_index):
		var item := cube.get_cell_sticker(face, cell_index)
		cube.clear_cell_sticker(face, cell_index)
		var sale := _apply_sticker_sale(item)
		remove_tool_slot(slot_idx)
		return {
			"applied": true,
			"mode": "sell_sticker",
			"item": item,
			"id": String(sale.get("id", "")),
			"name": String(sale.get("name", "Наклейка")),
			"coins": int(sale.get("coins", 0)),
			"bonus_scrambles": int(sale.get("bonus_scrambles", 0)),
		}

	if cube.scrape_cell_color(face, cell_index):
		remove_tool_slot(slot_idx)
		return {
			"applied": true,
			"mode": "scrape_color",
			"coins": 0,
			"bonus_scrambles": 0,
		}

	return {"applied": false}


## Magnetic Tweezers from tool slot: swaps two orthogonal neighbor cells on the same face
## (preserving and exchanging colors, stickers, and Bomb permanent chip bonuses) without spending a move.
func use_tweezers_tool(slot_idx: int, cube: CubeLogic, face_a: int, idx_a: int, face_b: int, idx_b: int) -> Dictionary:
	if cube == null or slot_idx < 0 or slot_idx >= tool_slots.size():
		return {"applied": false}
	var tool_item: Dictionary = tool_slots[slot_idx]
	if String(tool_item.get("id", "")) != WORKSHOP_TWEEZERS:
		return {"applied": false}
	if not CubeLogic.are_cells_orthogonal_neighbors_on_face(face_a, idx_a, face_b, idx_b):
		return {"applied": false}
	if not cube.swap_face_cells(face_a, idx_a, idx_b):
		return {"applied": false}
	remove_tool_slot(slot_idx)
	return {
		"applied": true,
		"face": face_a,
		"idx_a": idx_a,
		"idx_b": idx_b,
	}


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
		if cid >= 0 and counts.has(cid):
			counts[cid] = int(counts.get(cid, 0)) + 1
	return counts
