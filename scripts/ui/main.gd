extends Node2D
## Main controller connecting CubeLogic, Scorer, RunManager, StickerManager, CubeView, and GameHUD.

enum ScrambleMode {
	NONE,
	LIGHT_PRESERVE,
	FULL_RESET,
}

const INITIAL_SCRAMBLE_MOVES := 16
const LEVEL_TRANSITION_SCRAMBLE_MIN := 4
const LEVEL_TRANSITION_SCRAMBLE_MAX := 6

@onready var cube_view: CubeView = $CubeStage/CubeView
@onready var hud: GameHUD = $HUD

var cube: CubeLogic = CubeLogic.new()
var run_manager: RunManager = RunManager.new()
var score := 0
var target_score := 150
var moves_left := RunManager.MAX_MOVES
var _selected_case_slot := -1
var _is_busy := false
var _space_held_unfold := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_center_cube_stage()
	get_viewport().size_changed.connect(_center_cube_stage)

	cube_view.layer_move_requested.connect(_on_layer_move_requested)
	cube_view.cube_roll_requested.connect(_on_cube_roll_requested)
	cube_view.lock_toggle_requested.connect(_on_lock_toggle_requested)
	cube_view.blocked_move_attempted.connect(_on_blocked_move_attempted)
	cube_view.score_step_updated.connect(_on_score_step_updated)
	cube_view.sticker_place_requested.connect(_on_sticker_place_requested)
	cube_view.sticker_aim_cancelled.connect(_on_sticker_aim_cancelled)
	cube_view.sticker_aim_hovered.connect(_on_sticker_aim_hovered)

	hud.reset_requested.connect(_on_reset_requested)
	hud.next_round_requested.connect(_on_next_round_requested)
	hud.restart_run_requested.connect(_on_restart_run_requested)
	hud.endless_mode_requested.connect(_on_endless_mode_requested)
	hud.unfold_toggled.connect(_on_unfold_button_toggled)
	hud.scramble_requested.connect(_on_scramble_requested)
	hud.settings_opened.connect(_on_settings_opened)
	hud.settings_closed.connect(_on_settings_closed)
	hud.test_click_requested.connect(_on_test_click_requested)
	hud.sticker_slot_clicked.connect(_on_sticker_slot_clicked)
	hud.shop_buy_requested.connect(_on_shop_buy_requested)
	hud.pigment_buy_requested.connect(_on_pigment_buy_requested)
	hud.polish_buy_requested.connect(_on_polish_buy_requested)
	hud.shop_continue_requested.connect(_on_shop_continue_requested)
	hud.color_tile_hovered.connect(_on_color_tile_hovered)

	run_manager.reset_run()
	_start_level(ScrambleMode.FULL_RESET)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == Key.KEY_ESCAPE and key_ev.pressed:
			if cube_view.is_sticker_aim_active() or hud.is_shop_open():
				return
			if hud.is_settings_open():
				hud.close_settings()
			elif not _is_busy:
				hud.open_settings()
			get_viewport().set_input_as_handled()
			return

		if hud.is_settings_open() or hud.is_shop_open() or hud.is_result_open() or cube_view.is_sticker_aim_active():
			return

		if key_ev.keycode == Key.KEY_R and key_ev.pressed:
			_on_scramble_requested()
			get_viewport().set_input_as_handled()
			return

		if key_ev.keycode == Key.KEY_SPACE or key_ev.keycode == Key.KEY_TAB:
			if key_ev.pressed:
				if not cube_view.is_unfolded() and not _is_busy:
					_space_held_unfold = true
					_set_unfolded(true)
			else:
				if _space_held_unfold:
					_space_held_unfold = false
					_set_unfolded(false)
			get_viewport().set_input_as_handled()


func _center_cube_stage() -> void:
	var vp := get_viewport_rect().size
	cube_view.position = Vector2(vp.x * 0.5, vp.y * 0.56)


func _start_level(scramble_mode: int) -> void:
	score = 0
	moves_left = RunManager.MAX_MOVES
	target_score = run_manager.get_target_score()
	_is_busy = false
	_space_held_unfold = false
	_clear_sticker_aim()

	match scramble_mode:
		ScrambleMode.FULL_RESET:
			cube.reset_solved()
			cube.scramble(INITIAL_SCRAMBLE_MOVES, _rng)
		ScrambleMode.LIGHT_PRESERVE:
			cube.clear_locks()
			var light_steps := _rng.randi_range(
				LEVEL_TRANSITION_SCRAMBLE_MIN,
				LEVEL_TRANSITION_SCRAMBLE_MAX
			)
			cube.scramble(light_steps, _rng)

	cube_view.set_unfolded(false)
	cube_view.set_color_hover_highlight(-1)
	cube_view.clear_highlights()
	cube_view.set_debuffed_color(run_manager.get_debuffed_color())
	cube_view.sync_from_cube(cube)
	cube_view.set_controls_enabled(true)

	hud.set_unfolded_state(false)
	hud.close_shop()
	hud.hide_round_overlay()
	hud.clear_turn_result()
	hud.update_run_stats(run_manager, score, target_score, moves_left, RunManager.MAX_MOVES)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.update_cube_composition(cube, run_manager)
	_refresh_scramble_ui()
	if scramble_mode == ScrambleMode.LIGHT_PRESERVE:
		hud.show_status_notice("%s • %s" % [
			run_manager.get_stage_header_text(),
			run_manager.get_level_name(),
		], false)


func _on_layer_move_requested(is_slice: bool, target_id: int, clockwise: bool) -> void:
	if _is_busy or moves_left <= 0 or cube_view.is_unfolded():
		return

	var blocked := (
		cube.is_slice_move_blocked(target_id) if is_slice
		else cube.is_layer_move_blocked(target_id)
	)
	if blocked:
		return

	_clear_sticker_aim()
	_is_busy = true
	_refresh_scramble_ui()
	moves_left -= 1

	if is_slice:
		cube.rotate_slice(target_id, clockwise)
	else:
		cube.rotate_layer(target_id, clockwise)

	var eval := Scorer.evaluate(cube, run_manager)
	var gained: int = eval["total_score"]
	score += gained
	run_manager.record_turn_score(gained)

	await cube_view.play_layer_animation(is_slice, target_id, clockwise, cube)
	await cube_view.play_score_wave(eval)

	var discharge_info := StickerManager.tick_turn_end(cube, run_manager)
	cube_view.sync_from_cube(cube)
	var discharges: Array = discharge_info.get("discharges", [])
	var suppressed: Array = discharge_info.get("suppressed", [])
	if not discharges.is_empty():
		await cube_view.play_lightning_discharge(discharge_info)
		var stripped_count := 0
		for s in discharge_info.get("stripped_cells", []):
			if bool(s.get("had_sticker", false)):
				stripped_count += 1
		if stripped_count > 0:
			hud.show_status_notice("⚡ Разряд Молнии сорвал наклеек: %d!" % stripped_count, true)
		else:
			hud.show_status_notice("⚡ Финальный разряд Молнии (сгорела)", false)
	elif not suppressed.is_empty():
		hud.show_status_notice("⚡ Молния подавлена на белой клетке", true)

	hud.update_run_stats(run_manager, score, target_score, moves_left, RunManager.MAX_MOVES)
	hud.update_cube_composition(cube, run_manager)
	hud.show_turn_result(eval)

	if score >= target_score:
		cube_view.set_controls_enabled(false)
		var bonus_coins := run_manager.award_unused_move_coins(moves_left)
		hud.update_run_stats(run_manager, score, target_score, moves_left, RunManager.MAX_MOVES)
		if run_manager.is_main_run_final_boss():
			hud.show_victory_overlay(run_manager, score, target_score, moves_left, bonus_coins)
		else:
			hud.show_level_clear_overlay(run_manager, score, target_score, moves_left, bonus_coins)
	elif moves_left <= 0:
		cube_view.set_controls_enabled(false)
		hud.show_defeat_overlay(run_manager, score, target_score)
	else:
		cube_view.set_controls_enabled(true)

	_is_busy = false
	_refresh_scramble_ui()


func _on_cube_roll_requested(axis: int, clockwise: bool) -> void:
	if _is_busy or cube_view.is_unfolded() or cube_view.is_sticker_aim_active():
		return
	_is_busy = true

	match axis:
		CubeView.RollAxis.X:
			cube.rotate_cube_x(clockwise)
		CubeView.RollAxis.Y:
			cube.rotate_cube_y(clockwise)
		CubeView.RollAxis.Z:
			cube.rotate_cube_z(clockwise)

	await cube_view.play_roll_animation(axis, clockwise, cube)
	_is_busy = false


func _on_lock_toggle_requested(face: int) -> void:
	if _is_busy or cube_view.is_sticker_aim_active():
		return
	var locked := cube.toggle_face_lock(face)
	cube_view.sync_from_cube(cube)
	var face_name: String = CubeLogic.FACE_NAMES.get(face, "Грань")
	if locked:
		hud.show_status_notice("Грань «%s» закреплена" % face_name, false)
	else:
		hud.show_status_notice("Грань «%s» разблокирована" % face_name, false)


func _on_blocked_move_attempted(reason: String) -> void:
	hud.show_status_notice(reason, true)


func _on_score_step_updated(running_chips: int, running_mult: float, status_text: String) -> void:
	hud.update_live_formula(running_chips, running_mult, status_text)


func _on_sticker_slot_clicked(slot_index: int) -> void:
	if _is_busy or hud.is_shop_open() or hud.is_settings_open() or hud.is_result_open():
		return
	if slot_index < 0 or slot_index >= run_manager.sticker_case.size():
		return

	if _selected_case_slot == slot_index:
		_clear_sticker_aim()
		hud.show_status_notice("Выбор наклейки снят", false)
		return

	if cube_view.is_unfolded():
		_space_held_unfold = false
		_set_unfolded(false)

	_selected_case_slot = slot_index
	var item: Dictionary = run_manager.sticker_case[slot_index]
	cube_view.set_sticker_aim_mode(true, item)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.set_aim_preview_text(true)
	_refresh_scramble_ui()


func _on_sticker_aim_hovered(face: int, cell_index: int) -> void:
	if cube_view.is_sticker_aim_active():
		hud.set_aim_preview_text(true, face, cell_index, cube)


func _on_sticker_aim_cancelled() -> void:
	_selected_case_slot = -1
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.show_status_notice("Прицел отменён", false)
	_refresh_scramble_ui()


func _on_sticker_place_requested(face: int, cell_index: int) -> void:
	if _is_busy or _selected_case_slot < 0 or _selected_case_slot >= run_manager.sticker_case.size():
		_clear_sticker_aim()
		return

	var item := run_manager.remove_sticker_from_case(_selected_case_slot)
	_selected_case_slot = -1
	cube_view.set_sticker_aim_mode(false)
	if not item.is_empty():
		cube.set_cell_sticker(face, cell_index, item)
		cube_view.sync_from_cube(cube)
		cube_view.play_click_sound()
		hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
		var face_name: String = CubeLogic.FACE_NAMES.get(face, "Грань")
		hud.show_status_notice("⚡ %s наклеена на грань «%s»!" % [String(item.get("name", "Наклейка")), face_name], false)
	_refresh_scramble_ui()


func _clear_sticker_aim() -> void:
	_selected_case_slot = -1
	cube_view.set_sticker_aim_mode(false)
	if is_inside_tree():
		hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
		_refresh_scramble_ui()


func _on_unfold_button_toggled() -> void:
	if _is_busy:
		return
	_clear_sticker_aim()
	_space_held_unfold = false
	_set_unfolded(not cube_view.is_unfolded())


func _set_unfolded(unfolded: bool) -> void:
	cube_view.set_unfolded(unfolded)
	hud.set_unfolded_state(unfolded)


func _on_reset_requested() -> void:
	if _is_busy:
		return
	run_manager.reset_run()
	_start_level(ScrambleMode.FULL_RESET)


func _on_next_round_requested() -> void:
	_clear_sticker_aim()
	cube_view.set_controls_enabled(false)
	hud.open_shop(run_manager)
	_refresh_scramble_ui()


func _is_scramble_blocked() -> bool:
	return (
		_is_busy
		or hud.is_shop_open()
		or hud.is_settings_open()
		or hud.is_result_open()
		or cube_view.is_sticker_aim_active()
	)


func _refresh_scramble_ui() -> void:
	if is_inside_tree():
		hud.update_scramble_button(run_manager, _is_scramble_blocked())


func _on_scramble_requested() -> void:
	if _is_scramble_blocked() or not run_manager.consume_scramble():
		_refresh_scramble_ui()
		return

	_is_busy = true
	cube_view.set_controls_enabled(false)
	_refresh_scramble_ui()

	cube.scramble_cube(18, _rng)
	await cube_view.play_scramble_feedback(cube)

	var preview_eval := Scorer.evaluate(cube, run_manager)
	hud.show_scramble_preview(preview_eval, run_manager)
	hud.update_cube_composition(cube, run_manager)

	_is_busy = false
	cube_view.set_controls_enabled(true)
	_refresh_scramble_ui()


func _on_color_tile_hovered(color_id: int) -> void:
	cube_view.set_color_hover_highlight(color_id)


func _on_shop_buy_requested(sticker_id: String) -> void:
	if run_manager.buy_sticker(sticker_id):
		_finish_shop_purchase("Куплено: «Молния»! Выберите слот Кейса внизу на уровне.")


func _on_pigment_buy_requested(color_id: int) -> void:
	if hud.is_pigment_purchased() or not run_manager.buy_color_upgrade(color_id):
		return
	hud.mark_pigment_purchased()
	var msg := "Куплено: Пигмент «%s» (Ур. %d)!" % [
		RunManager.get_color_display_name(color_id),
		run_manager.get_color_level(color_id),
	]
	_finish_shop_purchase(msg)


func _on_polish_buy_requested(face_color_id: int) -> void:
	if hud.is_polish_purchased() or not run_manager.buy_face_upgrade(face_color_id):
		return
	hud.mark_polish_purchased()
	var msg := "Куплена: Полироль «%s сторона» (Ур. %d)!" % [
		RunManager.get_face_display_name(face_color_id),
		run_manager.get_face_level(face_color_id),
	]
	_finish_shop_purchase(msg)


func _finish_shop_purchase(notice: String) -> void:
	cube_view.play_click_sound()
	hud.refresh_shop(run_manager, notice)
	hud.update_run_stats(run_manager, score, target_score, moves_left, RunManager.MAX_MOVES)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.update_cube_composition(cube, run_manager)


func _on_shop_continue_requested() -> void:
	run_manager.advance_level()
	_start_level(ScrambleMode.LIGHT_PRESERVE)


func _on_endless_mode_requested() -> void:
	run_manager.enter_endless_mode()
	_start_level(ScrambleMode.LIGHT_PRESERVE)


func _on_restart_run_requested() -> void:
	run_manager.reset_run()
	_start_level(ScrambleMode.FULL_RESET)


func _on_settings_opened() -> void:
	_clear_sticker_aim()
	cube_view.set_controls_enabled(false)
	_refresh_scramble_ui()


func _on_settings_closed() -> void:
	if score < target_score and moves_left > 0 and not hud.is_shop_open():
		cube_view.set_controls_enabled(true)
	_refresh_scramble_ui()


func _on_test_click_requested() -> void:
	cube_view.play_click_sound()
