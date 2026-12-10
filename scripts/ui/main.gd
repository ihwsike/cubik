extends Node2D
## Main controller connecting CubeLogic, Scorer, RunManager, StickerManager, CubeView, and GameHUD.

enum ScrambleMode {
	NONE,
	LIGHT_PRESERVE,
	FULL_RESET,
}

const INITIAL_SCRAMBLE_MOVES := 16
const SCRAMBLE_MOVES_COUNT := 15
const MAX_COMMAND_QUEUE := 6
const LEVEL_TRANSITION_SCRAMBLE_MIN := 4
const LEVEL_TRANSITION_SCRAMBLE_MAX := 6

@onready var felt_background: ColorRect = $FeltBackground
@onready var cube_stage: Node2D = $CubeStage
@onready var cube_view: CubeView = $CubeStage/CubeView
@onready var hud: GameHUD = $HUD

var cube: CubeLogic = CubeLogic.new()
var run_manager: RunManager = RunManager.new()
var score := 0
var target_score := 150
var moves_left := RunManager.MAX_MOVES
var _selected_case_slot := -1
var _is_busy := false
var _is_processing_queue := false
var _command_queue: Array[Dictionary] = []
var _run_epoch := 0
var _space_held_unfold := false
var _rng := RandomNumberGenerator.new()
var _pixelation_rect: ColorRect
var _pixelation_mat: ShaderMaterial
var _mat_shader_mat: ShaderMaterial
var _shake_amp := 0.0
var _shake_decay := 12.0
var _shake_time := 0.0
var _pending_workshop_color := 0


func _ready() -> void:
	_rng.randomize()
	_setup_speedcube_mat()
	_center_cube_stage()
	get_viewport().size_changed.connect(_center_cube_stage)
	_setup_pixelation_layer()

	cube_view.layer_move_requested.connect(_on_layer_move_requested)
	cube_view.cube_roll_requested.connect(_on_cube_roll_requested)
	cube_view.lock_toggle_requested.connect(_on_lock_toggle_requested)
	cube_view.blocked_move_attempted.connect(_on_blocked_move_attempted)
	cube_view.score_step_updated.connect(_on_score_step_updated)
	cube_view.sticker_place_requested.connect(_on_sticker_place_requested)
	cube_view.sticker_aim_cancelled.connect(_on_sticker_aim_cancelled)
	cube_view.sticker_aim_hovered.connect(_on_sticker_aim_hovered)
	cube_view.sticker_sell_cell_requested.connect(_on_cube_sticker_sell_cell_requested)
	cube_view.sticker_sell_cancelled.connect(_on_cube_sticker_sell_cancelled)
	cube_view.workshop_cell_requested.connect(_on_workshop_cell_requested)
	cube_view.workshop_pick_cancelled.connect(_on_workshop_pick_cancelled)
	cube_view.cell_hover_info_changed.connect(hud.show_cell_tooltip)
	cube_view.shake_requested.connect(trigger_screen_shake)
	cube_view.set_popups_layer(hud.get_popups_layer())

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
	hud.workshop_pick_requested.connect(_on_workshop_pick_requested)
	hud.workshop_cancel_requested.connect(_on_workshop_cancel_button_pressed)
	hud.sell_case_sticker_requested.connect(_on_sell_case_sticker_requested)
	hud.sell_cube_sticker_requested.connect(_on_sell_cube_sticker_requested)
	hud.sell_from_cube_mode_requested.connect(_on_sell_from_cube_mode_requested)
	hud.shop_reroll_requested.connect(_on_shop_reroll_requested)
	hud.shop_continue_requested.connect(_on_shop_continue_requested)
	hud.color_tile_hovered.connect(_on_color_tile_hovered)

	var sm := _get_settings_manager()
	if sm != null:
		sm.settings_changed.connect(_sync_visual_settings)
	_sync_visual_settings()

	run_manager.reset_run()
	_start_level(ScrambleMode.FULL_RESET)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == Key.KEY_ESCAPE and key_ev.pressed:
			if cube_view.is_sticker_aim_active() or cube_view.is_cube_sell_mode() or cube_view.is_workshop_pick_mode() or hud.is_shop_open():
				return
			if hud.is_settings_open():
				hud.close_settings()
			elif not _is_busy:
				hud.open_settings()
			get_viewport().set_input_as_handled()
			return

		if hud.is_settings_open() or hud.is_shop_open() or hud.is_result_open() or cube_view.is_sticker_aim_active() or cube_view.is_cube_sell_mode() or cube_view.is_workshop_pick_mode():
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
	if felt_background != null:
		felt_background.position = Vector2.ZERO
		felt_background.size = vp
		if _mat_shader_mat != null:
			_mat_shader_mat.set_shader_parameter("view_size", vp)


func _start_level(scramble_mode: int) -> void:
	_run_epoch += 1
	_command_queue.clear()
	_is_processing_queue = false
	score = 0
	moves_left = run_manager.get_level_max_moves()
	_is_busy = false
	_space_held_unfold = false
	_clear_sticker_aim()
	hud.show_cell_tooltip("", Vector2.ZERO)
	cube_view.set_queued_count(0)

	match scramble_mode:
		ScrambleMode.FULL_RESET:
			cube.reset_solved()
			cube.scramble(INITIAL_SCRAMBLE_MOVES, _rng)
		ScrambleMode.LIGHT_PRESERVE:
			cube.clear_locks()
			cube.clear_jammed_cells()
			var light_steps := _rng.randi_range(
				LEVEL_TRANSITION_SCRAMBLE_MIN,
				LEVEL_TRANSITION_SCRAMBLE_MAX
			)
			cube.scramble(light_steps, _rng)

	if run_manager.has_active_boss_modifier(RunManager.MOD_JAMMED):
		cube.apply_random_jammed_cells(2, _rng)
	else:
		cube.clear_jammed_cells()

	run_manager.snapshot_boss_gluttony_stickers(cube)
	target_score = run_manager.get_target_score(-1, -1, cube)

	cube_view.set_unfolded(false)
	cube_view.set_color_hover_highlight(-1)
	cube_view.clear_highlights()
	cube_view.set_debuffed_color(run_manager.get_debuffed_color())
	cube_view.set_monochrome_mode(run_manager.is_monochrome_active())
	cube_view.set_blind_spot(run_manager.get_blind_spot_face(), false)
	cube_view.set_emp_active(run_manager.is_stickers_disabled())
	cube_view.sync_from_cube(cube, run_manager)
	cube_view.set_controls_enabled(true)

	hud.set_unfolded_state(false)
	hud.close_shop()
	hud.hide_round_overlay()
	hud.clear_turn_result()
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.update_cube_composition(cube, run_manager)
	_refresh_scramble_ui()
	if scramble_mode == ScrambleMode.LIGHT_PRESERVE:
		hud.show_status_notice("%s • %s" % [
			run_manager.get_stage_header_text(),
			run_manager.get_level_name(),
		], false)


func _on_layer_move_requested(is_slice: bool, target_id: int, clockwise: bool) -> void:
	if moves_left <= 0 or score >= target_score or cube_view.is_unfolded() or hud.is_shop_open() or hud.is_settings_open() or hud.is_result_open():
		return
	if _command_queue.size() >= MAX_COMMAND_QUEUE:
		return
	_command_queue.append({
		"kind": "move",
		"is_slice": is_slice,
		"target_id": target_id,
		"clockwise": clockwise,
	})
	cube_view.set_queued_count(_command_queue.size() if _is_processing_queue else maxi(0, _command_queue.size() - 1))
	if not _is_processing_queue:
		_process_command_queue()


func _on_cube_roll_requested(axis: int, clockwise: bool) -> void:
	var allow_workshop_roll := cube_view.is_workshop_pick_mode()
	if cube_view.is_unfolded() or cube_view.is_sticker_aim_active() or hud.is_settings_open() or hud.is_result_open():
		return
	if hud.is_shop_open() and not allow_workshop_roll:
		return
	if _command_queue.size() >= MAX_COMMAND_QUEUE:
		return
	_command_queue.append({
		"kind": "roll",
		"axis": axis,
		"clockwise": clockwise,
	})
	cube_view.set_queued_count(_command_queue.size() if _is_processing_queue else maxi(0, _command_queue.size() - 1))
	if not _is_processing_queue:
		_process_command_queue()


func _process_command_queue() -> void:
	if _is_processing_queue or _is_busy:
		return
	var epoch := _run_epoch
	_is_processing_queue = true
	_is_busy = true
	_refresh_scramble_ui()

	while not _command_queue.is_empty():
		if epoch != _run_epoch:
			return
		var cmd: Dictionary = _command_queue.pop_front()
		cube_view.set_queued_count(_command_queue.size())
		if String(cmd.get("kind", "")) == "move":
			await _execute_layer_move(bool(cmd["is_slice"]), int(cmd["target_id"]), bool(cmd["clockwise"]), epoch)
		elif String(cmd.get("kind", "")) == "roll":
			await _execute_cube_roll(int(cmd["axis"]), bool(cmd["clockwise"]), epoch)

		if epoch != _run_epoch:
			return
		if score >= target_score or moves_left <= 0:
			_command_queue.clear()
			cube_view.set_queued_count(0)
			break

	_is_processing_queue = false
	_is_busy = false
	cube_view.set_queued_count(0)
	if score < target_score and moves_left > 0 and not hud.is_shop_open() and not hud.is_settings_open():
		cube_view.set_controls_enabled(true)
	_refresh_scramble_ui()


func _execute_layer_move(is_slice: bool, target_id: int, clockwise: bool, epoch: int) -> void:
	if moves_left <= 0 or score >= target_score or cube_view.is_unfolded():
		return

	var blocked := (
		cube.is_slice_move_blocked(target_id) if is_slice
		else cube.is_layer_move_blocked(target_id)
	)
	if blocked:
		return

	_clear_sticker_aim()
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
	if epoch != _run_epoch:
		return
	if run_manager.get_blind_spot_face() >= 0:
		cube_view.set_blind_spot_revealed(true)
	trigger_screen_shake(2.5, 15.0)

	var fast_score_wave := (not _command_queue.is_empty()) and (score < target_score) and (moves_left > 0)
	await cube_view.play_score_wave(eval, fast_score_wave)
	if epoch != _run_epoch:
		return

	var discharge_info := StickerManager.tick_turn_end(cube, run_manager)
	if run_manager.get_blind_spot_face() >= 0 and score < target_score and moves_left > 0:
		cube_view.set_blind_spot_revealed(false)
	cube_view.sync_from_cube(cube, run_manager)
	var discharges: Array = discharge_info.get("discharges", [])
	var explosions: Array = discharge_info.get("explosions", [])
	var suppressed: Array = discharge_info.get("suppressed", [])
	var expired_cells: Array = discharge_info.get("expired_cells", [])
	var masochist_triggers: Array = discharge_info.get("masochist_triggers", [])
	if not masochist_triggers.is_empty():
		moves_left += masochist_triggers.size()
	if not explosions.is_empty():
		await cube_view.play_bomb_explosion(discharge_info)
		if epoch != _run_epoch:
			return
		var b_stripped := 0
		for expl in explosions:
			b_stripped += int(expl.get("destroyed_others", 0))
		if b_stripped > 0:
			hud.show_status_notice("💥 Взрыв Бомбы! 5 клеток +5 фишек (сорвано накл.: %d)" % b_stripped, true)
		else:
			hud.show_status_notice("💥 Взрыв Бомбы! 5 клеток получили +5 фишек навсегда", false)
	if not discharges.is_empty():
		await cube_view.play_lightning_discharge(discharge_info)
		if epoch != _run_epoch:
			return
		var stripped_count := 0
		for s in discharge_info.get("stripped_cells", []):
			if bool(s.get("had_sticker", false)):
				stripped_count += 1
		if stripped_count > 0:
			hud.show_status_notice("⚡ Разряд Молнии сорвал наклеек: %d!" % stripped_count, true)
		else:
			hud.show_status_notice("⚡ Финальный разряд Молнии (сгорела)", false)
	elif explosions.is_empty() and not expired_cells.is_empty():
		hud.show_status_notice("💎 Призма исчерпала прочность (10 х.)", false)
	elif explosions.is_empty() and not suppressed.is_empty():
		if run_manager.is_stickers_disabled():
			hud.show_status_notice("📡 ЭМИ-помехи: эффекты наклеек отключены", true)
		else:
			hud.show_status_notice("Наклейка подавлена на выцветшей клетке", true)

	if not masochist_triggers.is_empty():
		await cube_view.play_masochist_triggers(masochist_triggers)
		if epoch != _run_epoch:
			return
		hud.show_status_notice("🎭 Мазохист сработал (×%d): +%d ход и +%d «Перемешать»!" % [
			masochist_triggers.size(),
			masochist_triggers.size(),
			masochist_triggers.size(),
		], false)
		_refresh_scramble_ui()

	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_cube_composition(cube, run_manager)
	hud.show_turn_result(eval)

	if score >= target_score:
		cube_view.set_controls_enabled(false)
		if run_manager.is_boss_level() or run_manager.is_main_run_final_boss():
			trigger_screen_shake(15.0, 7.5)
		else:
			trigger_screen_shake(11.5, 9.0)
		var reward_info := run_manager.award_level_clear_rewards(moves_left)
		hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
		if run_manager.is_main_run_final_boss():
			hud.show_victory_overlay(run_manager, score, target_score, moves_left, reward_info)
		else:
			hud.show_level_clear_overlay(run_manager, score, target_score, moves_left, reward_info)
	elif moves_left <= 0:
		cube_view.set_controls_enabled(false)
		hud.show_defeat_overlay(run_manager, score, target_score)


func _execute_cube_roll(axis: int, clockwise: bool, epoch: int) -> void:
	if cube_view.is_unfolded() or cube_view.is_sticker_aim_active():
		return

	match axis:
		CubeView.RollAxis.X:
			cube.rotate_cube_x(clockwise)
		CubeView.RollAxis.Y:
			cube.rotate_cube_y(clockwise)
		CubeView.RollAxis.Z:
			cube.rotate_cube_z(clockwise)

	await cube_view.play_roll_animation(axis, clockwise, cube)
	if epoch != _run_epoch:
		return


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
	if run_manager.is_stickers_disabled():
		hud.show_status_notice("📡 ЭМИ-помехи: наклейки отключены на этом боссе!", true)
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
	hud.set_aim_preview_text(true, -1, -1, cube, item, run_manager)
	_refresh_scramble_ui()


func _on_sticker_aim_hovered(face: int, cell_index: int) -> void:
	if cube_view.is_sticker_aim_active():
		var item: Dictionary = {}
		if _selected_case_slot >= 0 and _selected_case_slot < run_manager.sticker_case.size():
			item = run_manager.sticker_case[_selected_case_slot]
		hud.set_aim_preview_text(true, face, cell_index, cube, item, run_manager)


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
		cube_view.sync_from_cube(cube, run_manager)
		cube_view.play_click_sound()
		hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
		var face_name: String = CubeLogic.FACE_NAMES.get(face, "Грань")
		hud.show_status_notice("%s наклеена на грань «%s»!" % [String(item.get("name", "Наклейка")), face_name], false)
	_refresh_scramble_ui()


func _clear_sticker_aim() -> void:
	_selected_case_slot = -1
	cube_view.set_sticker_aim_mode(false)
	cube_view.set_cube_sell_mode(false)
	cube_view.set_workshop_pick_mode(false)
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
	hud.open_shop(run_manager, cube)
	_refresh_scramble_ui()


func _is_scramble_blocked() -> bool:
	return (
		_is_busy
		or hud.is_shop_open()
		or hud.is_settings_open()
		or hud.is_result_open()
		or cube_view.is_sticker_aim_active()
		or run_manager.is_scramble_disabled_by_boss()
	)


func _refresh_scramble_ui() -> void:
	if is_inside_tree():
		hud.update_scramble_button(run_manager, _is_scramble_blocked())


func _on_scramble_requested() -> void:
	if _is_scramble_blocked() or not run_manager.consume_scramble():
		_refresh_scramble_ui()
		return

	var epoch := _run_epoch
	_command_queue.clear()
	cube_view.set_queued_count(0)
	_is_busy = true
	cube_view.set_controls_enabled(false)
	_refresh_scramble_ui()

	var start_cube := cube.clone()
	var history := cube.scramble_cube(SCRAMBLE_MOVES_COUNT, _rng)
	await cube_view.play_scramble_sequence(start_cube, history, cube)
	if epoch != _run_epoch:
		return

	var preview_eval := Scorer.evaluate(cube, run_manager)
	hud.show_scramble_preview(preview_eval, run_manager)
	hud.update_cube_composition(cube, run_manager)
	cube_view.highlight_preview_combos(preview_eval)

	_is_busy = false
	cube_view.set_controls_enabled(true)
	_refresh_scramble_ui()


func _on_color_tile_hovered(color_id: int) -> void:
	cube_view.set_color_hover_highlight(color_id)


func _on_shop_buy_requested(sticker_id: String) -> void:
	if hud.is_sticker_purchased() or not run_manager.buy_sticker(sticker_id):
		return
	hud.mark_sticker_purchased()
	var def := StickerManager.get_sticker_def(sticker_id)
	var s_name := String(def.get("name", "Наклейка"))
	_finish_shop_purchase("Куплено: «%s»! Выберите слот Кейса внизу на уровне." % s_name)


func _on_shop_reroll_requested() -> void:
	if not run_manager.consume_shop_reroll():
		return
	cube_view.play_click_sound()
	hud.reroll_shop(run_manager, cube)
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)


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


func _on_workshop_pick_requested(tool_id: String, color_id: int) -> void:
	if hud.is_workshop_purchased(tool_id) or not run_manager.can_buy_workshop_item(tool_id, cube):
		return
	if cube_view.is_unfolded():
		_space_held_unfold = false
		_set_unfolded(false)
	_pending_workshop_color = color_id
	var c_name := RunManager.get_color_display_name(color_id)
	var prompt := ""
	match tool_id:
		RunManager.WORKSHOP_PLATE:
			prompt = "🎨 Пластина (%s): ПКМ/WASD — крутить • ЛКМ — покрасить клетку" % c_name
		RunManager.WORKSHOP_CORNER:
			prompt = "🧱 Уголок 3×1 (%s): ПКМ/WASD — крутить • ЛКМ по углу" % c_name
		_:
			prompt = "🔧 Скребок: ПКМ/WASD — крутить • ЛКМ по наклейке → в Кейс"
	hud.set_shop_hidden_for_workshop_pick(true, prompt)
	cube_view.set_workshop_pick_mode(true, tool_id, color_id)


func _on_workshop_cell_requested(tool_id: String, face: int, cell_index: int) -> void:
	cube_view.set_workshop_pick_mode(false)
	hud.set_shop_hidden_for_workshop_pick(false)
	var msg := ""
	match tool_id:
		RunManager.WORKSHOP_PLATE:
			if not run_manager.apply_workshop_plate(cube, face, cell_index, _pending_workshop_color):
				hud.refresh_shop(run_manager, "Не удалось применить пластину.", cube)
				return
			msg = "🎨 Пластина: клетка перекрашена в «%s»!" % RunManager.get_color_display_name(_pending_workshop_color)
		RunManager.WORKSHOP_CORNER:
			var painted := run_manager.apply_workshop_corner(cube, face, cell_index, _pending_workshop_color)
			if painted.is_empty():
				hud.refresh_shop(run_manager, "Выберите угловую клетку куба.", cube)
				return
			msg = "🧱 Уголок 3×1 покрашен в «%s»!" % RunManager.get_color_display_name(_pending_workshop_color)
		RunManager.WORKSHOP_SCRAPER:
			var res := run_manager.apply_workshop_scraper(cube, face, cell_index)
			if not bool(res.get("applied", false)):
				hud.refresh_shop(run_manager, "Не удалось снять наклейку.", cube)
				return
			msg = "🔧 Скребок: «%s» возвращена в Кейс!" % String(res.get("name", "Наклейка"))
		_:
			return
	cube_view.sync_from_cube(cube, run_manager)
	hud.mark_workshop_purchased(tool_id)
	_finish_shop_purchase(msg)


func _on_workshop_pick_cancelled() -> void:
	cube_view.set_workshop_pick_mode(false)
	hud.set_shop_hidden_for_workshop_pick(false)
	hud.refresh_shop(run_manager, "Выбор детали отменён (монеты сохранены).", cube)


func _on_workshop_cancel_button_pressed() -> void:
	if cube_view.is_cube_sell_mode():
		_on_cube_sticker_sell_cancelled()
	else:
		_on_workshop_pick_cancelled()


func _finish_shop_purchase(notice: String) -> void:
	cube_view.play_click_sound()
	hud.refresh_shop(run_manager, notice, cube)
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.update_cube_composition(cube, run_manager)


func _on_sell_case_sticker_requested(slot_index: int) -> void:
	var res := run_manager.sell_sticker_from_case(slot_index)
	if not bool(res.get("sold", false)):
		return
	_apply_sell_ui_refresh(res)


func _on_sell_cube_sticker_requested(face: int, cell_index: int) -> void:
	var res := run_manager.sell_sticker_from_cube(cube, face, cell_index)
	if not bool(res.get("sold", false)):
		return
	cube_view.sync_from_cube(cube, run_manager)
	_apply_sell_ui_refresh(res)


func _on_sell_from_cube_mode_requested() -> void:
	if cube_view.is_unfolded():
		_space_held_unfold = false
		_set_unfolded(false)
	hud.set_shop_hidden_for_cube_pick(true)
	cube_view.set_cube_sell_mode(true)


func _on_cube_sticker_sell_cell_requested(face: int, cell_index: int) -> void:
	cube_view.set_cube_sell_mode(false)
	hud.set_shop_hidden_for_cube_pick(false)
	_on_sell_cube_sticker_requested(face, cell_index)


func _on_cube_sticker_sell_cancelled() -> void:
	cube_view.set_cube_sell_mode(false)
	hud.set_shop_hidden_for_cube_pick(false)
	hud.refresh_shop(run_manager, "Продажа кликом по кубу отменена.", cube)


func _apply_sell_ui_refresh(res: Dictionary) -> void:
	var msg := "Продано «%s» (+%d мон.)" % [String(res.get("name", "Наклейка")), int(res.get("coins", 0))]
	var bonus_scr := int(res.get("bonus_scrambles", 0))
	if bonus_scr > 0:
		msg += " и +%d «Перемешать» (%d/%d)!" % [bonus_scr, run_manager.current_scrambles, run_manager.max_scrambles]
	cube_view.play_click_sound()
	hud.refresh_shop(run_manager, msg, cube)
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	_refresh_scramble_ui()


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
	trigger_screen_shake(4.0, 12.0)


func _process(delta: float) -> void:
	if _shake_amp <= 0.0:
		return
	_shake_time += delta
	_shake_amp *= exp(-_shake_decay * delta)
	if _shake_amp < 0.08:
		_shake_amp = 0.0
		cube_stage.position = Vector2.ZERO
		hud.offset = Vector2.ZERO
		return
	var ox := sin(_shake_time * 74.0) * _shake_amp + cos(_shake_time * 43.0) * (_shake_amp * 0.35)
	var oy := cos(_shake_time * 68.0) * _shake_amp + sin(_shake_time * 51.0) * (_shake_amp * 0.35)
	var shake_offset := Vector2(ox, oy)
	cube_stage.position = shake_offset
	hud.offset = shake_offset * 0.34


func trigger_screen_shake(base_intensity: float, decay: float = 11.0) -> void:
	var sm := _get_settings_manager()
	var shake_mult := float(sm.screen_shake_scale) if sm != null else 1.5
	if shake_mult <= 0.001:
		_shake_amp = 0.0
		cube_stage.position = Vector2.ZERO
		hud.offset = Vector2.ZERO
		return
	var target := clampf(base_intensity * shake_mult, 0.0, 24.0)
	if target >= _shake_amp:
		_shake_amp = target
		_shake_decay = decay
	else:
		_shake_amp = minf(24.0, _shake_amp + target * 0.35)
		_shake_decay = minf(_shake_decay, decay)


func _get_settings_manager() -> Node:
	return get_node_or_null("/root/SettingsManager")


func _sync_visual_settings() -> void:
	var sm := _get_settings_manager()
	if sm != null:
		_on_pixelation_changed(float(sm.pixelation_scale))
		if float(sm.screen_shake_scale) <= 0.001:
			_shake_amp = 0.0
			cube_stage.position = Vector2.ZERO
			hud.offset = Vector2.ZERO
	else:
		_on_pixelation_changed(1.0)


func _setup_speedcube_mat() -> void:
	if felt_background == null:
		return
	var mat_shader := load("res://shaders/speedcube_mat.gdshader") as Shader
	if mat_shader != null:
		_mat_shader_mat = ShaderMaterial.new()
		_mat_shader_mat.shader = mat_shader
		felt_background.material = _mat_shader_mat
		felt_background.color = Color.WHITE


func _setup_pixelation_layer() -> void:
	var px_layer := CanvasLayer.new()
	px_layer.name = "PixelationLayer"
	px_layer.layer = 0
	add_child(px_layer)
	move_child(px_layer, $CubeStage.get_index() + 1)

	_pixelation_rect = ColorRect.new()
	_pixelation_rect.name = "PixelationOverlay"
	_pixelation_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pixelation_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pixelation_rect.color = Color.WHITE

	var shader_res := load("res://shaders/pixelation.gdshader") as Shader
	if shader_res != null:
		_pixelation_mat = ShaderMaterial.new()
		_pixelation_mat.shader = shader_res
		_pixelation_rect.material = _pixelation_mat

	px_layer.add_child(_pixelation_rect)


func _on_pixelation_changed(scale_val: float) -> void:
	if _pixelation_rect == null:
		return
	var clamped := clampf(scale_val, 0.25, 1.25)
	if clamped >= 0.999:
		_pixelation_rect.visible = false
	else:
		_pixelation_rect.visible = true
		if _pixelation_mat != null:
			_pixelation_mat.set_shader_parameter("pixel_scale", clamped)
