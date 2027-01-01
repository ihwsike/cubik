class_name BossTricks
extends RefCounted
## What the bosses with a trick of their own do during a fight.
## "score" tricks change the result of a move, "after" tricks happen once the move has been scored.

const DEAL_BONUS := 1.5
const DEAL_PENALTY := 0.5
const THEFT_EVERY := 2
const MOON_EVERY := 2
const DRAIN_EVERY := 2
const SWAP_PAIRS := 2
## Seconds for a move against the clockmaker.
const TURN_TIME := 20.0
## A weaker move bounces off the armour: the share of the full HP.
const ARMOR_SHARE := 0.10
## The bar of the archangel in his three phases: the share of the full HP.
const JUDGE_SHARES: Array[float] = [0.06, 0.09, 0.12]
const GAZE_SHARE := 0.5
const CROW_COUNT := 3
const MAX_WRAPS := 6
const MIRROR_EVERY := 2
const SONG_BONUS := 1.5
const SONG_PENALTY := 0.5
const SONG_NAMES: Dictionary = {
	"line": "Линия",
	"diagonal": "Диагональ",
	"cross": "Крест",
	"double_row": "Двойной ряд",
	"ring": "Кольцо",
	"full_face": "Полная грань",
}


## Call when a level starts, after the cube has been scrambled.
static func begin_level(cube: CubeLogic, run: RunManager, rng: RandomNumberGenerator) -> void:
	cube.clear_ice()
	run.boss_turn = 0
	run.stolen_goods.clear()
	run.swap_plan.clear()
	run.boss_progress = 0.0
	run.crow_cells.clear()
	run.gazed_face = -1
	run.song = ""
	cube.clear_wraps()
	match run.get_active_boss_modifier_id():
		RunManager.MOD_WRAP:
			_wrap(cube, rng)
		RunManager.MOD_CROWS:
			run.crow_cells = plan_crows(rng)
		RunManager.MOD_GAZE:
			run.gazed_face = _next_gaze(-1, rng)
		RunManager.MOD_SONG:
			run.song = pick_song(cube, run, rng)
	if run.has_active_boss_modifier(RunManager.MOD_SWAP):
		run.swap_plan = plan_swaps(rng)


## 1, 2 or 3: a third of the HP each.
static func phase_of(progress: float) -> int:
	return clampi(int(progress * 3.0) + 1, 1, 3)


## The multiplier of the deal: the closer the end, the worse.
static func deal_factor(progress: float) -> float:
	return [DEAL_BONUS, 1.0, DEAL_PENALTY][phase_of(progress) - 1]


## The jester turns this move the other way round.
static func is_mirror_turn(run: RunManager) -> bool:
	return run.has_active_boss_modifier(RunManager.MOD_MIRROR) and run.boss_turn % MIRROR_EVERY == MIRROR_EVERY - 1


## Nothing on this cell counts: it is bandaged or a crow sits on it.
static func is_cell_covered(cube: CubeLogic, run: RunManager, face: int, index: int) -> bool:
	return cube.wrapped_cells[face * CubeLogic.CELLS_PER_FACE + index] or (run != null and Vector2i(face, index) in run.crow_cells)


## The weakest move that the archangel accepts.
static func bar_of(progress: float, target: int) -> int:
	return ceili(target * JUDGE_SHARES[phase_of(progress) - 1])


## Call before a layer is turned. Bandages fall off the face that turns. Returns how many.
static func unwrap(cube: CubeLogic, face: int) -> int:
	var count := 0
	for i in range(CubeLogic.CELLS_PER_FACE):
		var flat := face * CubeLogic.CELLS_PER_FACE + i
		if cube.wrapped_cells[flat]:
			cube.wrapped_cells[flat] = false
			count += 1
	return count


static func is_moon_turn(turn: int) -> bool:
	return turn % MOON_EVERY == MOON_EVERY - 1


static func is_theft_turn(turn: int) -> bool:
	return turn % THEFT_EVERY == THEFT_EVERY - 1


## Changes a finished evaluation in place. [member RunManager.boss_progress] is still the one before the move.
static func apply_to_score(eval: Dictionary, run: RunManager, target: int = 0) -> void:
	if run.has_active_boss_modifier(RunManager.MOD_DEAL):
		var factor := deal_factor(run.boss_progress)
		if not is_equal_approx(factor, 1.0):
			_scale_mult(eval, factor)
			eval["boss_note"] = "Сделка: множитель ×%s" % Scorer.format_mult(factor)
	elif run.has_active_boss_modifier(RunManager.MOD_MOON) and is_moon_turn(run.boss_turn):
		_devour_best_pattern(eval)
	elif run.has_active_boss_modifier(RunManager.MOD_ARMOR):
		if int(eval["total_score"]) < armor_of(target):
			eval["blocked_score"] = eval["total_score"]
			eval["total_score"] = 0
			eval["boss_note"] = "Броня: %d из %d" % [eval["blocked_score"], armor_of(target)]
	elif run.has_active_boss_modifier(RunManager.MOD_JUDGE):
		var bar := bar_of(run.boss_progress, target)
		var weak := int(eval["total_score"])
		if weak > 0 and weak < bar:
			eval["blocked_score"] = weak
			eval["healed"] = weak
			eval["total_score"] = 0
			eval["boss_note"] = "Суд: %d из %d, он лечится" % [weak, bar]
	elif run.has_active_boss_modifier(RunManager.MOD_GAZE):
		_petrify(eval, run.gazed_face)
	elif run.has_active_boss_modifier(RunManager.MOD_SONG) and int(eval["total_score"]) > 0:
		var types := (eval["major_patterns"] as Array).map(func(p: Dictionary) -> String: return p["type"])
		var is_sung := run.song in types
		_scale_mult(eval, SONG_BONUS if is_sung else SONG_PENALTY)
		eval["boss_note"] = "В такт песне: ×1.5" if is_sung else "Мимо песни: ×0.5"


static func _scale_mult(eval: Dictionary, factor: float) -> void:
	eval["total_mult"] = Scorer._round_tenth(float(eval["total_mult"]) * factor)
	eval["total_score"] = _total(int(eval["total_chips"]), float(eval["total_mult"]))


## Combinations on the face under the stare are worth half.
static func _petrify(eval: Dictionary, face: int) -> void:
	var is_hit := false
	for key: String in ["major_patterns", "pair_patterns"]:
		for p: Dictionary in eval[key]:
			if int(p["face"]) != face:
				continue
			is_hit = true
			var chips := floori(int(p["chips"]) * GAZE_SHARE)
			var mult := Scorer._round_tenth(float(p["mult"]) * GAZE_SHARE)
			eval["total_chips"] = int(eval["total_chips"]) - int(p["chips"]) + chips
			for sum: String in ["major_mult", "total_mult"]:
				eval[sum] = Scorer._round_tenth(float(eval[sum]) - float(p["mult"]) + mult)
			p["chips"] = chips
			p["mult"] = mult
	if is_hit:
		eval["total_score"] = _total(int(eval["total_chips"]), float(eval["total_mult"]))
		eval["boss_note"] = "Взгляд: %s даёт половину" % CubeLogic.FACE_NAMES[face]


## The weakest move that still hurts the knight.
static func armor_of(target: int) -> int:
	return ceili(target * ARMOR_SHARE)


static func _total(chips: int, mult: float) -> int:
	return int(round(float(chips) * mult))


## The combination that is worth the most points is taken out of the result.
static func _devour_best_pattern(eval: Dictionary) -> void:
	var best: Dictionary = {}
	var least := int(eval["total_score"])
	for key: String in ["major_patterns", "pair_patterns"]:
		for p: Dictionary in eval[key]:
			var rest := _total(int(eval["total_chips"]) - int(p["chips"]), Scorer._round_tenth(float(eval["total_mult"]) - float(p["mult"])))
			if best.is_empty() or rest < least:
				best = p
				least = rest
	if best.is_empty():
		return
	for key: String in ["patterns", "major_patterns", "pair_patterns"]:
		(eval[key] as Array).erase(best)
	eval["total_chips"] = int(eval["total_chips"]) - int(best["chips"])
	eval["major_mult"] = Scorer._round_tenth(float(eval["major_mult"]) - float(best["mult"]))
	eval["total_mult"] = Scorer._round_tenth(float(eval["total_mult"]) - float(best["mult"]))
	eval["total_score"] = _total(int(eval["total_chips"]), float(eval["total_mult"]))
	eval["covered_cell_count"] = int(eval["covered_cell_count"]) - (best["cells"] as Array).size()
	var lit: Dictionary = eval["highlighted_by_face"]
	var face := int(best["face"])
	if lit.has(face):
		var kept: Array = (lit[face] as Array).filter(func(i: int) -> bool: return not i in best["cells"])
		if kept.is_empty():
			lit.erase(face)
		else:
			lit[face] = kept
	eval["devoured"] = best
	eval["boss_note"] = "Волк съел: %s (%s)" % [String(best.get("base_label", best["label"])), String(best["face_name"])]


## The boss makes its move. [param eval] is the result of the move of the player.
## Returns what it did: {"kind": ...} or an empty dictionary.
static func after_move(cube: CubeLogic, run: RunManager, rng: RandomNumberGenerator, eval: Dictionary = {}) -> Dictionary:
	var turn := run.boss_turn
	run.boss_turn += 1
	if run.has_active_boss_modifier(RunManager.MOD_THIEF) and is_theft_turn(turn):
		return _steal(cube, run, rng)
	if run.has_active_boss_modifier(RunManager.MOD_SWAP):
		var done := run.swap_plan.duplicate(true)
		for pair: Dictionary in done:
			cube.swap_face_cells(int(pair["face"]), int(pair["a"]), int(pair["b"]))
		run.swap_plan = plan_swaps(rng)
		return {"kind": "swap", "pairs": done}
	if run.has_active_boss_modifier(RunManager.MOD_FROST):
		return _freeze(cube, rng, eval)
	if run.has_active_boss_modifier(RunManager.MOD_DEAL) and phase_of(run.boss_progress) == 2:
		var burned := _steal(cube, run, rng, false)
		if not burned.is_empty():
			burned["kind"] = "burn"
		return burned
	if run.has_active_boss_modifier(RunManager.MOD_WRAP):
		return _wrap(cube, rng)
	if run.has_active_boss_modifier(RunManager.MOD_CROWS):
		run.crow_cells = plan_crows(rng)
		return {"kind": "crows", "cells": run.crow_cells.duplicate()}
	if run.has_active_boss_modifier(RunManager.MOD_GAZE):
		run.gazed_face = _next_gaze(run.gazed_face, rng)
		return {"kind": "gaze", "face": run.gazed_face}
	if run.has_active_boss_modifier(RunManager.MOD_SONG):
		run.song = pick_song(cube, run, rng)
		return {"kind": "song", "type": run.song}
	if run.has_active_boss_modifier(RunManager.MOD_DRAIN) and turn % DRAIN_EVERY == DRAIN_EVERY - 1:
		var old := run.get_debuffed_color()
		var others := RunManager.COLOR_ORDER.filter(func(c: int) -> bool: return c != old)
		var drained: int = others[rng.randi_range(0, others.size() - 1)]
		run.stage_fading_colors[run.current_stage] = drained
		return {"kind": "drain", "color": drained}
	return {}


## One more bandage on a visible cell. There are never more than MAX_WRAPS in sight.
static func _wrap(cube: CubeLogic, rng: RandomNumberGenerator) -> Dictionary:
	var free: Array[Vector2i] = []
	var count := 0
	for face in CubeLogic.VISIBLE_FACES:
		for i in range(CubeLogic.CELLS_PER_FACE):
			if cube.wrapped_cells[face * CubeLogic.CELLS_PER_FACE + i]:
				count += 1
			elif i != 4: # the centre names the face
				free.append(Vector2i(face, i))
	if count >= MAX_WRAPS:
		return {}
	var spot := free[rng.randi_range(0, free.size() - 1)]
	cube.wrapped_cells[spot.x * CubeLogic.CELLS_PER_FACE + spot.y] = true
	return {"kind": "wrap", "face": spot.x, "index": spot.y}


## One crow for every visible face.
static func plan_crows(rng: RandomNumberGenerator) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for k in range(CROW_COUNT):
		spots.append(Vector2i(CubeLogic.VISIBLE_FACES[k % CubeLogic.VISIBLE_FACES.size()], [0, 1, 2, 3, 5, 6, 7, 8][rng.randi_range(0, 7)]))
	return spots


static func _next_gaze(old: int, rng: RandomNumberGenerator) -> int:
	var faces := CubeLogic.VISIBLE_FACES.filter(func(face: int) -> bool: return face != old)
	return faces[rng.randi_range(0, faces.size() - 1)]


## The mermaid sings only about what one turn can make right now, so there is always an answer.
static func pick_song(cube: CubeLogic, run: RunManager, rng: RandomNumberGenerator) -> String:
	var found: Array[String] = []
	for target in range(CubeLogic.FACE_COUNT + CubeLogic.SLICE_NAMES.size()):
		for clockwise: bool in [true, false]:
			var trial := cube.clone()
			if target < CubeLogic.FACE_COUNT:
				trial.rotate_layer(target, clockwise)
			else:
				trial.rotate_slice(target - CubeLogic.FACE_COUNT, clockwise)
			for p: Dictionary in Scorer.evaluate(trial, run)["major_patterns"]:
				if not p["type"] in found:
					found.append(p["type"])
	return "line" if found.is_empty() else found[rng.randi_range(0, found.size() - 1)]


## Combinations break the ice they touch, then one more layer freezes.
static func _freeze(cube: CubeLogic, rng: RandomNumberGenerator, eval: Dictionary) -> Dictionary:
	var thawed: Array[int] = []
	for layer in range(CubeLogic.FACE_COUNT):
		if cube.frozen_layers[layer] and _is_layer_hit(layer, eval.get("major_patterns", [])):
			cube.frozen_layers[layer] = false
			thawed.append(layer)
	var free: Array[int] = []
	for layer in range(CubeLogic.FACE_COUNT):
		if not cube.frozen_layers[layer] and not layer in thawed:
			free.append(layer)
	var frozen := -1
	if not free.is_empty():
		frozen = free[rng.randi_range(0, free.size() - 1)]
		cube.frozen_layers[frozen] = true
	return {"kind": "frost", "thawed": thawed, "frozen": frozen}


static func _is_layer_hit(layer: int, patterns: Array) -> bool:
	var cells := CubeLogic.get_visible_layer_cells(layer)
	for p: Dictionary in patterns:
		for i: int in p["cells"]:
			if i in cells.get(int(p["face"]), []):
				return true
	return false


## Takes a random sticker off the cube, or a coin when there is none.
static func _steal(cube: CubeLogic, run: RunManager, rng: RandomNumberGenerator, takes_coins: bool = true) -> Dictionary:
	var loot: Array[Vector2i] = []
	for face in range(CubeLogic.FACE_COUNT):
		for i in range(CubeLogic.CELLS_PER_FACE):
			if cube.has_cell_sticker(face, i):
				loot.append(Vector2i(face, i))
	if not loot.is_empty():
		var from := loot[rng.randi_range(0, loot.size() - 1)]
		var item := cube.get_cell_sticker(from.x, from.y).duplicate(true)
		cube.clear_cell_sticker(from.x, from.y)
		run.stolen_goods.append({"face": from.x, "index": from.y, "item": item})
		return {"kind": "steal", "face": from.x, "index": from.y, "item": item}
	if takes_coins and run.coins > 0:
		run.coins -= 1
		run.stolen_goods.append({"coin": 1})
		return {"kind": "steal_coin"}
	return {}


## A beaten thief, and the imp too, returns everything: stickers go back to their places, or to free ones next to them.
static func give_back(cube: CubeLogic, run: RunManager) -> int:
	var count := run.stolen_goods.size()
	for loot: Dictionary in run.stolen_goods:
		if loot.has("coin"):
			run.coins += int(loot["coin"])
			continue
		var spot := Vector2i(int(loot["face"]), int(loot["index"]))
		if cube.has_cell_sticker(spot.x, spot.y):
			spot = _free_cell(cube, spot)
		if spot.x >= 0:
			cube.set_cell_sticker(spot.x, spot.y, loot["item"])
	run.stolen_goods.clear()
	return count


static func _free_cell(cube: CubeLogic, near: Vector2i) -> Vector2i:
	for step in range(CubeLogic.TOTAL_CELLS):
		var flat := (near.x * CubeLogic.CELLS_PER_FACE + near.y + step) % CubeLogic.TOTAL_CELLS
		@warning_ignore("integer_division")
		var cell := Vector2i(flat / CubeLogic.CELLS_PER_FACE, flat % CubeLogic.CELLS_PER_FACE)
		if not cube.has_cell_sticker(cell.x, cell.y):
			return cell
	return Vector2i(-1, -1)


## Pairs of neighbours on different visible faces. Centres stay: they name the face.
static func plan_swaps(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var faces: Array = CubeLogic.VISIBLE_FACES.duplicate()
	var plan: Array[Dictionary] = []
	for i in range(SWAP_PAIRS):
		var face: int = faces.pop_at(rng.randi_range(0, faces.size() - 1))
		var pairs: Array[Vector2i] = []
		for a in range(CubeLogic.CELLS_PER_FACE):
			for b in CubeLogic.get_orthogonal_neighbors_on_face(face, a):
				if a < b and a != 4 and b != 4:
					pairs.append(Vector2i(a, b))
		var pick := pairs[rng.randi_range(0, pairs.size() - 1)]
		plan.append({"face": face, "a": pick.x, "b": pick.y})
	return plan


## One short line about the coming move for the card of the boss: {"text", "is_danger"}.
static func hint(run: RunManager, target: int = 0) -> Dictionary:
	var turn := run.boss_turn
	match run.get_active_boss_modifier_id():
		RunManager.MOD_THIEF:
			return {"text": "Украдёт в этот ход!", "is_danger": true} if is_theft_turn(turn) else {"text": "Кража через ход", "is_danger": false}
		RunManager.MOD_DEAL:
			if phase_of(run.boss_progress) == 2:
				return {"text": "Сожжёт наклейку", "is_danger": true}
			var factor := deal_factor(run.boss_progress)
			return {"text": "Ходы ×%s" % Scorer.format_mult(factor), "is_danger": factor < 1.0}
		RunManager.MOD_MOON:
			return {"text": "Съест лучшее комбо!", "is_danger": true} if is_moon_turn(turn) else {"text": "Луна через ход", "is_danger": false}
		RunManager.MOD_SWAP:
			return {"text": "Поменяет по стрелкам", "is_danger": false}
		RunManager.MOD_DRAIN:
			var left := DRAIN_EVERY - turn % DRAIN_EVERY
			return {"text": "%s: 0 • ещё %d х." % [RunManager.get_color_display_name(run.get_debuffed_color()), left], "is_danger": true}
		RunManager.MOD_CLOCK:
			return {"text": "%d секунд на ход" % int(TURN_TIME), "is_danger": false}
		RunManager.MOD_FROST:
			return {"text": "Заморозит ещё слой", "is_danger": false}
		RunManager.MOD_ARMOR:
			return {"text": "Пробей: от %d" % armor_of(target), "is_danger": false}
		RunManager.MOD_WRAP:
			return {"text": "Крути грань с бинтом", "is_danger": false}
		RunManager.MOD_GAZE:
			return {"text": "Смотрит: %s ×0.5" % CubeLogic.FACE_NAMES.get(run.gazed_face, ""), "is_danger": true}
		RunManager.MOD_CROWS:
			return {"text": "Вороны перелетят", "is_danger": false}
		RunManager.MOD_MIRROR:
			return {"text": "Крутит наоборот!", "is_danger": true} if is_mirror_turn(run) else {"text": "Зеркало через ход", "is_danger": false}
		RunManager.MOD_SONG:
			return {"text": "Спой: %s" % SONG_NAMES.get(run.song, ""), "is_danger": false}
		RunManager.MOD_JUDGE:
			return {"text": "Суд: ход от %d" % bar_of(run.boss_progress, target), "is_danger": phase_of(run.boss_progress) == 3}
	return {}
