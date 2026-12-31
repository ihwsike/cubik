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

## Colours of the cafe by stage: light and dark floor tiles and the tint of the walls.
const STAGE_PALETTES: Array[Dictionary] = [
	{"tile_light": Color(0.425, 0.328, 0.225), "tile_dark": Color(0.145, 0.095, 0.062), "wall_tint": Color(1.00, 1.00, 1.00)}, # coffee
	{"tile_light": Color(0.300, 0.440, 0.420), "tile_dark": Color(0.060, 0.135, 0.145), "wall_tint": Color(0.62, 1.02, 1.30)}, # teal
	{"tile_light": Color(0.500, 0.290, 0.250), "tile_dark": Color(0.185, 0.050, 0.060), "wall_tint": Color(1.10, 0.68, 0.80)}, # cherry
	{"tile_light": Color(0.370, 0.440, 0.240), "tile_dark": Color(0.075, 0.135, 0.065), "wall_tint": Color(0.72, 1.10, 0.86)}, # olive
	{"tile_light": Color(0.330, 0.400, 0.540), "tile_dark": Color(0.065, 0.085, 0.180), "wall_tint": Color(0.60, 0.90, 1.70)}, # night blue
	{"tile_light": Color(0.450, 0.330, 0.500), "tile_dark": Color(0.140, 0.065, 0.180), "wall_tint": Color(0.92, 0.76, 1.66)}, # plum
	{"tile_light": Color(0.560, 0.420, 0.160), "tile_dark": Color(0.060, 0.050, 0.050), "wall_tint": Color(0.72, 0.68, 0.70)}, # black and gold
]

## Pauses around the tricks of the bosses, in seconds.
const BOSS_NOTE_TIME := 0.55
const BOSS_TRICK_WINDUP := 0.55
const BOSS_TRICK_REST := 0.35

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
## Seconds left for the current move, see BossTricks.TURN_TIME.
var _turn_time_left := 0.0
var _is_app_active := true
var _is_scoring_cascade := false
var _is_processing_queue := false
var _command_queue: Array[Dictionary] = []
var _run_epoch := 0
var _space_held_unfold := false
var _rng := RandomNumberGenerator.new()
var _pixelation_rect: ColorRect
var _pixelation_mat: ShaderMaterial
var _mat_shader_mat: ShaderMaterial
var _film_overlay_rect: ColorRect
var _film_shader_mat: ShaderMaterial
var _glove_cursor: GloveCursor
var _dust: CPUParticles2D
var _backdrop: SceneryBackdrop
var _scenery_tween: Tween
var _palette_tween: Tween
var _shown_stage := 0
var _shake_amp := 0.0
var _shake_decay := 12.0
var _shake_time := 0.0
var _pending_workshop_color := 0
var _active_tool_slot := -1
var _workshop_opened_from_shop := false
var _free_workshop_pick := false


func _ready() -> void:
	_rng.randomize()
	_setup_speedcube_mat()
	_setup_dust()
	_backdrop = SceneryBackdrop.new()
	_backdrop.z_index = felt_background.z_index - 1
	add_child(_backdrop)
	_center_cube_stage()
	get_viewport().size_changed.connect(_center_cube_stage)
	_setup_pixelation_layer()
	_setup_film_overlay()
	_setup_glove_cursor()

	cube_view.layer_move_requested.connect(_on_layer_move_requested)
	cube_view.cube_roll_requested.connect(_on_cube_roll_requested)
	cube_view.lock_toggle_requested.connect(_on_lock_toggle_requested)
	cube_view.blocked_move_attempted.connect(_on_blocked_move_attempted)
	cube_view.score_step_updated.connect(_on_score_step_updated)
	cube_view.sticker_place_requested.connect(_on_sticker_place_requested)
	cube_view.sticker_aim_cancelled.connect(_on_sticker_aim_cancelled)
	cube_view.sticker_aim_hovered.connect(_on_sticker_aim_hovered)
	cube_view.workshop_cell_requested.connect(_on_workshop_cell_requested)
	cube_view.tweezers_swap_requested.connect(_on_tweezers_swap_requested)
	cube_view.workshop_pick_cancelled.connect(_on_workshop_pick_cancelled)
	cube_view.cell_hover_info_changed.connect(hud.show_cell_tooltip)
	cube_view.shake_requested.connect(trigger_screen_shake)
	cube_view.set_popups_layer(hud.get_popups_layer())
	hud.boss_avatar_panel.scenery_changed.connect(_on_scenery_changed)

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
	hud.tool_slot_clicked.connect(_on_tool_slot_clicked)
	hud.shop_buy_requested.connect(_on_shop_buy_requested)
	hud.pigment_buy_requested.connect(_on_pigment_buy_requested)
	hud.polish_buy_requested.connect(_on_polish_buy_requested)
	hud.workshop_pick_requested.connect(_on_workshop_pick_requested)
	hud.workshop_cancel_requested.connect(_on_workshop_cancel_button_pressed)
	hud.shop_tool_buy_requested.connect(_on_shop_tool_buy_requested)
	hud.sell_case_sticker_requested.connect(_on_sell_case_sticker_requested)
	hud.shop_reroll_requested.connect(_on_shop_reroll_requested)
	hud.shop_continue_requested.connect(_on_shop_continue_requested)
	hud.color_tile_hovered.connect(_on_color_tile_hovered)
	hud.dev_give_sticker_requested.connect(_on_dev_give_sticker_requested)
	hud.dev_give_tool_requested.connect(_on_dev_give_tool_requested)
	hud.dev_pick_workshop_requested.connect(_on_dev_pick_workshop_requested)
	hud.dev_cheat_action_requested.connect(_on_dev_cheat_action_requested)

	var sm := _get_settings_manager()
	if sm != null:
		sm.settings_changed.connect(_sync_visual_settings)
	_sync_visual_settings()

	run_manager.reset_run()
	_start_level(ScrambleMode.FULL_RESET)


func _input(event: InputEvent) -> void:
	if not _is_scoring_cascade:
		return
	var want_skip := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			want_skip = true
	elif event is InputEventKey and not event.echo:
		var ke := event as InputEventKey
		if ke.pressed and ke.keycode == Key.KEY_SPACE:
			want_skip = true
	if want_skip:
		cube_view.request_score_wave_skip()
		hud.skip_score_roll_animation()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == Key.KEY_ESCAPE and key_ev.pressed:
			if cube_view.is_sticker_aim_active() or cube_view.is_workshop_pick_mode() or hud.is_shop_open():
				return
			if hud.is_settings_open():
				hud.close_settings()
			elif not _is_busy:
				hud.open_settings()
			get_viewport().set_input_as_handled()
			return

		if hud.is_settings_open() or hud.is_shop_open() or hud.is_result_open() or cube_view.is_sticker_aim_active() or cube_view.is_workshop_pick_mode():
			return

		if key_ev.keycode == Key.KEY_R and key_ev.pressed:
			if not _is_scramble_blocked() and run_manager.can_scramble():
				hud.pulse_scramble_pad()
			_on_scramble_requested()
			get_viewport().set_input_as_handled()
			return

		if key_ev.keycode == Key.KEY_SPACE or key_ev.keycode == Key.KEY_TAB:
			if key_ev.pressed:
				if not cube_view.is_unfolded() and not _is_busy:
					_space_held_unfold = true
					hud.set_unfold_pad_key_pressed(true)
					_set_unfolded(true)
			else:
				hud.set_unfold_pad_key_pressed(false)
				if _space_held_unfold:
					_space_held_unfold = false
					_set_unfolded(false)
			get_viewport().set_input_as_handled()


func _center_cube_stage() -> void:
	var vp := get_viewport_rect().size
	cube_view.position = Vector2(vp.x * 0.5, vp.y * 0.56)
	_dust.position = vp * 0.5
	_dust.emission_rect_extents = vp * 0.5
	if felt_background != null:
		felt_background.position = Vector2.ZERO
		felt_background.size = vp
		_backdrop.set_room_size(vp)
		if _mat_shader_mat != null:
			_mat_shader_mat.set_shader_parameter("view_size", vp)
	if _film_shader_mat != null:
		_film_shader_mat.set_shader_parameter("view_size", vp)


func _start_level(scramble_mode: int) -> void:
	_run_epoch += 1
	_command_queue.clear()
	_is_processing_queue = false
	_is_scoring_cascade = false
	cube_view.cancel_score_wave()
	hud.stop_score_animations()
	score = 0
	moves_left = run_manager.get_level_max_moves()
	_is_busy = false
	_space_held_unfold = false
	hud.set_unfold_pad_key_pressed(false)
	_clear_sticker_aim()
	hud.show_cell_tooltip("", Vector2.ZERO)
	cube_view.set_queued_count(0)
	run_manager.reset_final_boss_phase()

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

	BossTricks.begin_level(cube, run_manager, _rng)
	_turn_time_left = BossTricks.TURN_TIME
	run_manager.snapshot_boss_gluttony_stickers(cube)
	target_score = run_manager.get_target_score(-1, -1, cube)

	_show_stage_colors(run_manager.current_stage)
	cube_view.set_unfolded(false)
	cube_view.set_color_hover_highlight(-1)
	cube_view.clear_highlights()
	cube_view.set_debuffed_color(run_manager.get_debuffed_color())
	cube_view.set_monochrome_mode(run_manager.is_monochrome_active())
	cube_view.set_blind_spot(run_manager.get_blind_spot_face(), false)
	cube_view.set_emp_active(run_manager.is_stickers_disabled())
	_show_boss_marks()
	cube_view.sync_from_cube(cube, run_manager)
	cube_view.set_controls_enabled(true)

	hud.set_unfolded_state(false)
	hud.close_shop()
	hud.hide_round_overlay()
	hud.clear_turn_result()
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.update_tool_slots(run_manager.tool_slots, _active_tool_slot)
	hud.update_cube_composition(cube, run_manager)
	_refresh_scramble_ui()
	if scramble_mode == ScrambleMode.LIGHT_PRESERVE:
		hud.show_status_notice(run_manager.get_level_name(), false)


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
	_turn_time_left = BossTricks.TURN_TIME

	if BossTricks.is_mirror_turn(run_manager):
		clockwise = not clockwise
	if not is_slice and BossTricks.unwrap(cube, target_id) > 0:
		hud.show_status_notice("Бинты спали!", false)
	if is_slice:
		cube.rotate_slice(target_id, clockwise)
	else:
		cube.rotate_layer(target_id, clockwise)

	var eval := Scorer.evaluate(cube, run_manager)
	BossTricks.apply_to_score(eval, run_manager, target_score)
	var gained: int = eval["total_score"]
	var score_before_turn := score
	score = maxi(0, score + gained - int(eval.get("healed", 0)))
	run_manager.boss_progress = clampf(float(score) / maxi(1, target_score), 0.0, 1.0)
	run_manager.record_turn_score(gained)

	await cube_view.play_layer_animation(is_slice, target_id, clockwise, cube)
	if epoch != _run_epoch:
		return
	if run_manager.get_blind_spot_face() >= 0:
		cube_view.set_blind_spot_revealed(true)
	trigger_screen_shake(2.5, 15.0)

	_is_scoring_cascade = true
	hud.set_score_roll_skip(false)
	var fast_score_wave := (not _command_queue.is_empty()) and (score < target_score) and (moves_left > 0)
	await cube_view.play_score_wave(eval, fast_score_wave)
	if epoch != _run_epoch:
		_is_scoring_cascade = false
		return

	if eval.has("boss_note") and not fast_score_wave:
		hud.update_live_formula(int(eval["total_chips"]), float(eval["total_mult"]), String(eval["boss_note"]))
		if eval.has("devoured"):
			cube_view.play_devoured(eval["devoured"])
		elif eval.has("blocked_score"):
			hud.boss_avatar_panel.perform()
		await get_tree().create_timer(BOSS_NOTE_TIME).timeout
		if epoch != _run_epoch:
			_is_scoring_cascade = false
			return

	hud.show_turn_result(eval, false)
	if score != score_before_turn:
		await hud.animate_score_roll(score_before_turn, score, target_score)
		if epoch != _run_epoch:
			_is_scoring_cascade = false
			return
	_is_scoring_cascade = false

	var discharge_info := StickerManager.tick_turn_end(cube, run_manager)
	if run_manager.get_blind_spot_face() >= 0 and score < target_score and moves_left > 0:
		cube_view.set_blind_spot_revealed(false)
	cube_view.sync_from_cube(cube, run_manager)
	cube_view.play_bomb_ticks(discharge_info.get("decremented", []))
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
			hud.show_status_notice("Разряд Молнии сорвал наклеек: %d!" % stripped_count, true)
		else:
			hud.show_status_notice("Финальный разряд Молнии (сгорела)", false)
	elif explosions.is_empty() and not expired_cells.is_empty():
		hud.show_status_notice("Призма исчерпала прочность (10 х.)", false)
	elif explosions.is_empty() and not suppressed.is_empty():
		if run_manager.is_stickers_disabled():
			hud.show_status_notice("📡 ЭМИ-помехи: эффекты наклеек отключены", true)
		else:
			hud.show_status_notice("Наклейка подавлена на выцветшей клетке", true)

	if not masochist_triggers.is_empty():
		await cube_view.play_masochist_triggers(masochist_triggers)
		if epoch != _run_epoch:
			return
		hud.show_status_notice("Мазохист сработал (×%d): +%d ход и +%d «Перемешать»!" % [
			masochist_triggers.size(),
			masochist_triggers.size(),
			masochist_triggers.size(),
		], false)
		_refresh_scramble_ui()

	# Stage 7 Final Boss ("Великий Скрамбл") phase transitions at 33% and 66% target score.
	if score < target_score and run_manager.is_main_run_final_boss():
		var ph_tr := run_manager.update_final_boss_phase(score, target_score)
		if bool(ph_tr.get("changed", false)):
			var from_ph := int(ph_tr.get("from_phase", 1))
			var to_ph := int(ph_tr.get("to_phase", 2))
			if from_ph == 1:
				cube.clear_jammed_cells()
			cube_view.set_monochrome_mode(run_manager.is_monochrome_active())
			cube_view.set_blind_spot(run_manager.get_blind_spot_face(), false)
			cube_view.sync_from_cube(cube, run_manager)
			cube_view.play_boss_phase_transition(to_ph)
			hud.show_boss_phase_transition(to_ph, run_manager, cube)
			hud.show_status_notice("👑 %s" % run_manager.get_final_boss_phase_label(to_ph), true)

	if run_manager.is_boss_level() and score < target_score and moves_left > 0:
		await _play_boss_trick(epoch, eval)
		if epoch != _run_epoch:
			return

	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_cube_composition(cube, run_manager)

	if score >= target_score:
		await _handle_level_won(epoch, 0.40)
	elif moves_left <= 0:
		cube_view.set_controls_enabled(false)
		hud.show_defeat_overlay(run_manager, score, target_score)


## The boss answers the move of the player: steals, swaps cells or drinks a colour.
func _play_boss_trick(epoch: int, eval: Dictionary) -> void:
	var trick := BossTricks.after_move(cube, run_manager, _rng, eval)
	if run_manager.has_active_boss_modifier(RunManager.MOD_MOON) and BossTricks.is_moon_turn(run_manager.boss_turn):
		hud.boss_avatar_panel.perform() # howls before the dangerous move
	if run_manager.has_active_boss_modifier(RunManager.MOD_DEAL) or BossTricks.is_mirror_turn(run_manager):
		hud.boss_avatar_panel.perform()
	if trick.is_empty():
		_show_boss_marks()
		return
	hud.boss_avatar_panel.perform()
	await get_tree().create_timer(BOSS_TRICK_WINDUP).timeout
	if epoch != _run_epoch:
		return
	match String(trick["kind"]):
		"steal":
			cube_view.play_theft(int(trick["face"]), int(trick["index"]), String(trick["item"].get("id", "")))
			hud.show_status_notice("Украдено: «%s»" % String(trick["item"].get("name", "")), true)
		"burn":
			cube_view.play_theft(int(trick["face"]), int(trick["index"]), String(trick["item"].get("id", "")), "СГОРЕЛО")
			hud.show_status_notice("Сгорела: «%s»" % String(trick["item"].get("name", "")), true)
		"wrap":
			cube_view.play_boss_touch(int(trick["face"]), [int(trick["index"])], Color("#E8DDB8"))
			hud.show_status_notice("Новый бинт", true)
		"crows":
			for spot: Vector2i in trick["cells"]:
				cube_view.play_boss_touch(spot.x, [spot.y], Color("#3A3F5C"))
			hud.show_status_notice("Вороны перелетели", true)
		"gaze":
			cube_view.play_boss_touch(int(trick["face"]), range(CubeLogic.CELLS_PER_FACE), Color("#DDE8A0"))
			hud.show_status_notice("Смотрит на грань «%s»" % CubeLogic.FACE_NAMES[int(trick["face"])], true)
		"song":
			hud.show_status_notice("Песня: %s" % BossTricks.SONG_NAMES[trick["type"]], false)
		"steal_coin":
			hud.show_status_notice("Украдена монета", true)
		"swap":
			cube_view.play_swaps(trick["pairs"])
			hud.show_status_notice("Клетки поменялись!", true)
		"frost":
			cube_view.play_frost(trick["thawed"], int(trick["frozen"]))
			hud.show_status_notice("Лёд разбит, замёрз новый" if not (trick["thawed"] as Array).is_empty() else "Слой замёрз!", true)
		"drain":
			cube_view.set_debuffed_color(run_manager.get_debuffed_color())
			hud.show_status_notice("Выпит цвет «%s»" % RunManager.get_color_display_name(int(trick["color"])), true)
	_show_boss_marks()
	cube_view.sync_from_cube(cube, run_manager)
	await get_tree().create_timer(BOSS_TRICK_REST).timeout


## What the boss has put on the cube: arrows, crows, the stare, the mirror.
func _show_boss_marks() -> void:
	cube_view.set_swap_marks(run_manager.swap_plan)
	cube_view.set_boss_marks(run_manager.crow_cells, run_manager.gazed_face, BossTricks.is_mirror_turn(run_manager))


func _handle_level_won(epoch: int, delay_sec: float = 0.40) -> void:
	cube_view.set_controls_enabled(false)
	cube_view.set_swap_marks([])
	cube_view.set_boss_marks([], -1, false)
	cube.clear_wraps()
	run_manager.crow_cells.clear()
	run_manager.gazed_face = -1
	if BossTricks.give_back(cube, run_manager) > 0:
		cube_view.sync_from_cube(cube, run_manager)
		hud.show_status_notice("Наклейки вернулись", false)
	if run_manager.is_main_run_final_boss():
		cube_view.set_monochrome_mode(false)
		cube_view.set_blind_spot(-1, true)
		cube_view.sync_from_cube(cube, run_manager)
	var coins_before := run_manager.coins
	var reward_info := run_manager.award_level_clear_rewards(moves_left)
	reward_info["coins_before"] = coins_before
	reward_info["coins_after"] = run_manager.coins
	reward_info["moves_left"] = moves_left
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.set_displayed_coins(coins_before)
	if delay_sec > 0.0:
		await get_tree().create_timer(delay_sec).timeout
		if epoch != _run_epoch:
			return
	if run_manager.is_boss_level() or run_manager.is_main_run_final_boss():
		trigger_screen_shake(15.0, 7.5)
	else:
		trigger_screen_shake(11.5, 9.0)
	if run_manager.is_main_run_final_boss():
		hud.show_victory_overlay(run_manager, score, target_score, moves_left, reward_info)
	else:
		hud.show_level_clear_overlay(run_manager, score, target_score, moves_left, reward_info)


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
	_active_tool_slot = -1
	_workshop_opened_from_shop = false
	_free_workshop_pick = false
	cube_view.set_sticker_aim_mode(false)
	cube_view.set_workshop_pick_mode(false)
	if is_inside_tree():
		hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
		hud.update_tool_slots(run_manager.tool_slots, _active_tool_slot)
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
		or cube_view.is_workshop_pick_mode()
		or run_manager.is_scramble_disabled_by_boss()
	)


func _refresh_scramble_ui() -> void:
	if is_inside_tree():
		hud.update_scramble_button(run_manager, _is_scramble_blocked())
		var pad_locked := _is_busy or hud.is_shop_open() or hud.is_settings_open() or hud.is_result_open()
		hud.set_unfold_pad_disabled(pad_locked)
		var tool_locked := _is_busy or hud.is_settings_open() or hud.is_result_open()
		hud.update_tool_slots(run_manager.tool_slots, _active_tool_slot, tool_locked)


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


func _on_shop_scraper_buy_requested() -> void:
	_on_shop_tool_buy_requested(RunManager.WORKSHOP_SCRAPER)


func _on_shop_tool_buy_requested(tool_id: String) -> void:
	if hud.is_workshop_purchased(tool_id) or not run_manager.buy_tool_to_slot(tool_id):
		return
	hud.mark_workshop_purchased(tool_id)
	hud.update_tool_slots(run_manager.tool_slots, _active_tool_slot)
	var msg := ""
	if tool_id == RunManager.WORKSHOP_TWEEZERS:
		msg = "Магнитный пинцет добавлен в слот инструментов (%d/%d)!" % [
			run_manager.tool_slots.size(),
			RunManager.MAX_TOOL_SLOTS,
		]
	else:
		msg = "Скребок добавлен в слот инструментов (%d/%d)!" % [
			run_manager.tool_slots.size(),
			RunManager.MAX_TOOL_SLOTS,
		]
	_finish_shop_purchase(msg)


func _on_tool_slot_clicked(slot_index: int) -> void:
	if _is_busy or hud.is_settings_open() or hud.is_result_open():
		return
	if slot_index < 0 or slot_index >= run_manager.tool_slots.size():
		return
	if _active_tool_slot == slot_index:
		_on_workshop_pick_cancelled()
		return

	var tool_item: Dictionary = run_manager.tool_slots[slot_index]
	var tool_id := String(tool_item.get("id", RunManager.WORKSHOP_SCRAPER))
	var from_shop := hud.is_shop_open()
	_clear_sticker_aim()
	if cube_view.is_unfolded():
		_space_held_unfold = false
		_set_unfolded(false)

	_active_tool_slot = slot_index
	_workshop_opened_from_shop = from_shop
	var prompt := ""
	if tool_id == RunManager.WORKSHOP_TWEEZERS:
		prompt = "Магнитный пинцет: выберите 2 соседние клетки на одной грани (ПКМ/Esc — отмена)"
	else:
		prompt = "Скребок: ПКМ/WASD — крутить • ЛКМ по клетке куба"
	if from_shop:
		hud.set_shop_hidden_for_workshop_pick(true, prompt)
	else:
		hud.show_status_notice(prompt, false)
	cube_view.set_workshop_pick_mode(true, tool_id, 0)
	_refresh_scramble_ui()


func _on_workshop_pick_requested(tool_id: String, color_id: int) -> void:
	if hud.is_workshop_purchased(tool_id) or not run_manager.can_buy_workshop_item(tool_id, cube):
		return
	if cube_view.is_unfolded():
		_space_held_unfold = false
		_set_unfolded(false)
	_active_tool_slot = -1
	_workshop_opened_from_shop = true
	_pending_workshop_color = color_id
	var c_name := RunManager.get_color_display_name(color_id)
	var prompt := ""
	match tool_id:
		RunManager.WORKSHOP_PLATE:
			prompt = "Пластина (%s): ПКМ/WASD — крутить • ЛКМ — покрасить клетку" % c_name
		RunManager.WORKSHOP_CORNER:
			prompt = "🧱 Уголок 3×1 (%s): ПКМ/WASD — крутить • ЛКМ по углу" % c_name
		_:
			prompt = "Скребок: ПКМ/WASD — крутить • ЛКМ по клетке"
	hud.set_shop_hidden_for_workshop_pick(true, prompt)
	cube_view.set_workshop_pick_mode(true, tool_id, color_id)


func _on_workshop_cell_requested(tool_id: String, face: int, cell_index: int) -> void:
	var used_slot := _active_tool_slot
	var was_shop := _workshop_opened_from_shop
	var was_free := _free_workshop_pick
	_active_tool_slot = -1
	_workshop_opened_from_shop = false
	_free_workshop_pick = false
	cube_view.set_workshop_pick_mode(false)
	if was_shop:
		hud.set_shop_hidden_for_workshop_pick(false)

	var msg := ""
	match tool_id:
		RunManager.WORKSHOP_PLATE:
			var ok_plate := (
				cube.paint_cell(face, cell_index, _pending_workshop_color) if was_free
				else run_manager.apply_workshop_plate(cube, face, cell_index, _pending_workshop_color)
			)
			if not ok_plate:
				if was_shop:
					hud.refresh_shop(run_manager, "Не удалось применить пластину.", cube)
				else:
					cube_view.set_controls_enabled(true)
				return
			msg = "Пластина: клетка перекрашена в «%s»!" % RunManager.get_color_display_name(_pending_workshop_color)
			if not was_free:
				hud.mark_workshop_purchased(tool_id)
		RunManager.WORKSHOP_CORNER:
			var painted := (
				cube.paint_corner_cubie(face, cell_index, _pending_workshop_color) if was_free
				else run_manager.apply_workshop_corner(cube, face, cell_index, _pending_workshop_color)
			)
			if painted.is_empty():
				if was_shop:
					hud.refresh_shop(run_manager, "Выберите угловую клетку куба.", cube)
				else:
					cube_view.set_controls_enabled(true)
				return
			msg = "🧱 Уголок 3×1 покрашен в «%s»!" % RunManager.get_color_display_name(_pending_workshop_color)
			if not was_free:
				hud.mark_workshop_purchased(tool_id)
		RunManager.WORKSHOP_SCRAPER:
			var res := run_manager.use_scraper_tool(used_slot, cube, face, cell_index)
			if not bool(res.get("applied", false)):
				if was_shop:
					hud.refresh_shop(run_manager, "Не удалось применить Скребок.", cube)
				else:
					cube_view.set_controls_enabled(true)
					hud.show_status_notice("Не удалось применить Скребок.", true)
				hud.update_tool_slots(run_manager.tool_slots, -1)
				return
			if String(res.get("mode", "")) == "sell_sticker":
				msg = "Скребок продал «%s» (+%d мон.)" % [String(res.get("name", "Наклейка")), int(res.get("coins", 0))]
				var bonus_scr := int(res.get("bonus_scrambles", 0))
				if bonus_scr > 0:
					msg += " и +%d «Перемешать»!" % bonus_scr
			else:
				msg = "Скребок стёр цвет клетки в пустой чёрный квадрат!"
		_:
			return

	cube_view.sync_from_cube(cube, run_manager)
	hud.update_tool_slots(run_manager.tool_slots, -1)
	_refresh_scramble_ui()
	if was_shop:
		_finish_shop_purchase(msg)
	else:
		cube_view.set_controls_enabled(true)
		cube_view.play_click_sound()
		hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
		hud.update_cube_composition(cube, run_manager)
		hud.show_status_notice(msg, false)


func _on_tweezers_swap_requested(face: int, idx_a: int, idx_b: int) -> void:
	var used_slot := _active_tool_slot
	var was_shop := _workshop_opened_from_shop
	_active_tool_slot = -1
	_workshop_opened_from_shop = false
	cube_view.set_workshop_pick_mode(false)
	if was_shop:
		hud.set_shop_hidden_for_workshop_pick(false)

	var res := run_manager.use_tweezers_tool(used_slot, cube, face, idx_a, face, idx_b)
	if not bool(res.get("applied", false)):
		if was_shop:
			hud.refresh_shop(run_manager, "Не удалось применить Магнитный пинцет.", cube)
		else:
			cube_view.set_controls_enabled(true)
			hud.show_status_notice("Не удалось применить Магнитный пинцет.", true)
		hud.update_tool_slots(run_manager.tool_slots, -1)
		_refresh_scramble_ui()
		return

	var msg := "Магнитный пинцет: соседние клетки поменялись местами без траты хода!"
	cube_view.play_tweezers_swap(cube, face, idx_a, idx_b, run_manager)
	hud.update_tool_slots(run_manager.tool_slots, -1)
	_refresh_scramble_ui()
	if was_shop:
		_finish_shop_purchase(msg)
	else:
		cube_view.set_controls_enabled(true)
		hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
		hud.update_cube_composition(cube, run_manager)
		hud.show_status_notice(msg, false)


func _on_workshop_pick_cancelled() -> void:
	var was_shop := _workshop_opened_from_shop
	_active_tool_slot = -1
	_workshop_opened_from_shop = false
	_free_workshop_pick = false
	cube_view.set_workshop_pick_mode(false)
	_refresh_scramble_ui()
	if was_shop:
		hud.set_shop_hidden_for_workshop_pick(false)
		hud.refresh_shop(run_manager, "Действие отменено.", cube)
	else:
		cube_view.set_controls_enabled(true)
		hud.show_status_notice("Применение инструмента отменено", false)


func _on_workshop_cancel_button_pressed() -> void:
	_on_workshop_pick_cancelled()


func _finish_shop_purchase(notice: String) -> void:
	cube_view.play_click_sound()
	hud.refresh_shop(run_manager, notice, cube)
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	hud.update_tool_slots(run_manager.tool_slots, _active_tool_slot)
	hud.update_cube_composition(cube, run_manager)


func _on_sell_case_sticker_requested(slot_index: int) -> void:
	var res := run_manager.sell_sticker_from_case(slot_index)
	if not bool(res.get("sold", false)):
		return
	if _selected_case_slot == slot_index:
		_selected_case_slot = -1
		cube_view.set_sticker_aim_mode(false)
	elif _selected_case_slot > slot_index:
		_selected_case_slot -= 1
	_apply_sell_ui_refresh(res)


func _apply_sell_ui_refresh(res: Dictionary) -> void:
	var msg := "Продано «%s» (+%d мон.)" % [String(res.get("name", "Наклейка")), int(res.get("coins", 0))]
	var bonus_scr := int(res.get("bonus_scrambles", 0))
	if bonus_scr > 0:
		msg += " и +%d «Перемешать» (%d/%d)!" % [bonus_scr, run_manager.current_scrambles, run_manager.max_scrambles]
	cube_view.play_click_sound()
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	_refresh_scramble_ui()
	if hud.is_shop_open():
		hud.refresh_shop(run_manager, msg, cube)
	else:
		hud.show_status_notice(msg, false)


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


func _on_dev_give_sticker_requested(sticker_id: String) -> void:
	var item := StickerManager.make_sticker_item(sticker_id)
	if item.is_empty():
		return
	if not run_manager.add_sticker_to_case(item):
		hud.show_dev_feedback("Кейс полон (%d/%d)!" % [run_manager.sticker_case.size(), RunManager.MAX_STICKER_CASE_SLOTS], true)
		return
	var s_name := String(item.get("name", "Наклейка"))
	hud.update_sticker_case(run_manager.sticker_case, _selected_case_slot)
	if hud.is_shop_open():
		hud.refresh_shop(run_manager, "Выдано (Dev): «%s»" % s_name, cube)
	else:
		hud.show_status_notice("Выдано: «%s» в Кейс!" % s_name, false)
	hud.show_dev_feedback("Выдано: «%s»" % s_name, false)
	cube_view.play_click_sound()


func _on_dev_give_tool_requested(tool_id: String) -> void:
	var cost := run_manager.get_workshop_item_cost(tool_id)
	var tool_name := "Магнитный пинцет" if tool_id == RunManager.WORKSHOP_TWEEZERS else "Скребок"
	var item := {
		"id": tool_id,
		"name": tool_name,
		"cost": cost,
	}
	if not run_manager.add_tool_to_slots(item):
		hud.show_dev_feedback("Слоты инструментов заняты (%d/%d)!" % [run_manager.tool_slots.size(), RunManager.MAX_TOOL_SLOTS], true)
		return
	hud.update_tool_slots(run_manager.tool_slots, _active_tool_slot)
	if hud.is_shop_open():
		hud.refresh_shop(run_manager, "Выдано (Dev): «%s»" % tool_name, cube)
	else:
		hud.show_status_notice("Выдано: «%s» в слот инструментов!" % tool_name, false)
	hud.show_dev_feedback("Выдано: «%s»" % tool_name, false)
	cube_view.play_click_sound()


func _on_dev_pick_workshop_requested(tool_id: String, color_id: int) -> void:
	if hud.is_result_open():
		hud.show_dev_feedback("Сначала закройте экран итога уровня!", true)
		return
	if cube_view.is_unfolded():
		_space_held_unfold = false
		_set_unfolded(false)
	_active_tool_slot = -1
	_workshop_opened_from_shop = hud.is_shop_open()
	_free_workshop_pick = true
	_pending_workshop_color = color_id
	var c_name := RunManager.get_color_display_name(color_id)
	var prompt := ""
	if tool_id == RunManager.WORKSHOP_CORNER:
		prompt = "🧱 [Dev] Уголок 3×1 (%s): кликните по углу куба (Esc — отмена)" % c_name
	else:
		prompt = "[Dev] Пластина (%s): кликните по клетке куба (Esc — отмена)" % c_name
	if _workshop_opened_from_shop:
		hud.set_shop_hidden_for_workshop_pick(true, prompt)
	else:
		hud.show_status_notice(prompt, false)
	cube_view.set_workshop_pick_mode(true, tool_id, color_id)


func _on_dev_cheat_action_requested(action_id: String) -> void:
	match action_id:
		"coins_10":
			run_manager.coins += 10
			hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
			if hud.is_shop_open():
				hud.refresh_shop(run_manager, "Выдано (Dev): +10 монет", cube)
			hud.show_dev_feedback("Выдано: +10 монет (всего %d)" % run_manager.coins, false)
			cube_view.play_click_sound()
		"pigments_up":
			for cid in RunManager.COLOR_ORDER:
				run_manager.upgrade_color(cid)
			hud.update_cube_composition(cube, run_manager)
			if hud.is_shop_open():
				hud.refresh_shop(run_manager, "Выдано (Dev): +1 ур. всем Пигментам", cube)
			hud.show_dev_feedback("Выдано: +1 ур. всем Пигментам!", false)
			cube_view.play_click_sound()
		"polish_up":
			for cid in RunManager.COLOR_ORDER:
				run_manager.upgrade_face(cid)
			hud.update_cube_composition(cube, run_manager)
			if hud.is_shop_open():
				hud.refresh_shop(run_manager, "Выдано (Dev): +1 ур. всем Полиролям", cube)
			hud.show_dev_feedback("Выдано: +1 ур. всем Полиролям!", false)
			cube_view.play_click_sound()
		"instant_win":
			if hud.is_result_open() or hud.is_shop_open():
				hud.show_dev_feedback("Доступно только во время уровня!", true)
				return
			_command_queue.clear()
			_is_processing_queue = false
			_is_busy = false
			var prev_score := score
			score = maxi(score, target_score)
			var delta_pts := maxi(0, score - prev_score)
			if delta_pts > 0:
				run_manager.record_turn_score(delta_pts)
			if run_manager.is_main_run_final_boss():
				run_manager.update_final_boss_phase(score, target_score)
			hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
			await _handle_level_won(_run_epoch, 0.15)
	trigger_screen_shake(4.0, 12.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_is_app_active = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_is_app_active = true


## The clock of the clockmaker runs only while the player can move.
func _tick_turn_clock(delta: float) -> void:
	var is_running := run_manager.has_active_boss_modifier(RunManager.MOD_CLOCK) and moves_left > 0 and score < target_score and not hud.is_result_open() and not hud.is_shop_open()
	hud.show_turn_clock(is_running, _turn_time_left, BossTricks.TURN_TIME)
	if not is_running or _is_busy or _is_scoring_cascade or hud.is_settings_open() or not _is_app_active:
		return
	_turn_time_left -= delta
	if _turn_time_left <= 0.0:
		_burn_move()


func _burn_move() -> void:
	_turn_time_left = BossTricks.TURN_TIME
	_clear_sticker_aim()
	moves_left -= 1
	run_manager.boss_turn += 1
	hud.boss_avatar_panel.perform()
	trigger_screen_shake(9.0, 9.0)
	hud.show_status_notice("Время вышло: ход сгорел!", true)
	hud.update_run_stats(run_manager, score, target_score, moves_left, run_manager.get_level_max_moves(), cube)
	if moves_left <= 0:
		cube_view.set_controls_enabled(false)
		hud.show_defeat_overlay(run_manager, score, target_score)


func _process(delta: float) -> void:
	_tick_turn_clock(delta)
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
		if _film_overlay_rect != null:
			_film_overlay_rect.visible = bool(sm.vignette_enabled)
		_dust.visible = bool(sm.vignette_enabled)
	else:
		_on_pixelation_changed(1.0)
		if _film_overlay_rect != null:
			_film_overlay_rect.visible = true


func _setup_speedcube_mat() -> void:
	if felt_background == null:
		return
	var mat_shader := load("res://shaders/speedcube_mat.gdshader") as Shader
	if mat_shader != null:
		_mat_shader_mat = ShaderMaterial.new()
		_mat_shader_mat.shader = mat_shader
		felt_background.material = _mat_shader_mat
		felt_background.color = Color.WHITE
		_mat_shader_mat.set_shader_parameter("scenery", 0.0)


## Square motes drifting through the window light, behind the cube and the cards.
## A boss turns the cafe around the table into its own place, after the boss the cafe comes back.
func _on_scenery_changed(scenery: BossScenery) -> void:
	if _scenery_tween != null:
		_scenery_tween.kill()
	if scenery != null:
		_backdrop.show_room_of(scenery)
		_mat_shader_mat.set_shader_parameter("wood_tint", scenery.wood_tint)
		_mat_shader_mat.set_shader_parameter("felt_tint", scenery.felt_tint)
	_dust.color = scenery.dust_color if scenery != null else Color.WHITE
	_dust.gravity = scenery.dust_drift if scenery != null else Vector2.ZERO
	_scenery_tween = create_tween()
	_scenery_tween.tween_method(func(share: float) -> void:
		_mat_shader_mat.set_shader_parameter("scenery", share)
	, float(_mat_shader_mat.get_shader_parameter("scenery")), 0.0 if scenery == null else 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	if scenery == null:
		_scenery_tween.tween_callback(_backdrop.show_room_of.bind(null))


## Every stage has its own checkered floor and walls. After the last palette they start over.
func _show_stage_colors(stage: int) -> void:
	if stage == _shown_stage or _mat_shader_mat == null:
		return
	var palette: Dictionary = STAGE_PALETTES[(stage - 1) % STAGE_PALETTES.size()]
	# Behind the scenery of a boss nobody sees the change; otherwise the colours flow over.
	var is_hidden := _shown_stage == 0 or float(_mat_shader_mat.get_shader_parameter("scenery")) > 0.5
	_shown_stage = stage
	if _palette_tween != null:
		_palette_tween.kill()
	_palette_tween = create_tween().set_parallel(true)
	for key: String in palette:
		var color: Color = palette[key]
		var to := Vector3(color.r, color.g, color.b)
		if is_hidden:
			_mat_shader_mat.set_shader_parameter(key, to)
		_palette_tween.tween_property(_mat_shader_mat, "shader_parameter/" + key, to, 1.2).set_trans(Tween.TRANS_SINE)


func _setup_dust() -> void:
	_dust = CPUParticles2D.new()
	_dust.name = "DustMotes"
	_dust.z_index = -9
	_dust.amount = 46
	_dust.lifetime = 10.0
	_dust.preprocess = 10.0
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.direction = Vector2(1.0, -0.4)
	_dust.spread = 40.0
	_dust.gravity = Vector2.ZERO
	_dust.initial_velocity_min = 3.0
	_dust.initial_velocity_max = 10.0
	_dust.scale_amount_min = 1.2
	_dust.scale_amount_max = 3.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	fade.colors = PackedColorArray([Color("#FFD98A", 0.0), Color("#FFD98A", 0.55), Color("#FFD98A", 0.40), Color("#FFD98A", 0.0)])
	_dust.color_ramp = fade
	add_child(_dust)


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


func _setup_film_overlay() -> void:
	var film_layer := CanvasLayer.new()
	film_layer.name = "FilmOverlayLayer"
	film_layer.layer = 5
	add_child(film_layer)

	_film_overlay_rect = ColorRect.new()
	_film_overlay_rect.name = "VintageFilmOverlay"
	_film_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_film_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film_overlay_rect.color = Color.WHITE

	var film_shader := load("res://shaders/film_overlay.gdshader") as Shader
	if film_shader != null:
		_film_shader_mat = ShaderMaterial.new()
		_film_shader_mat.shader = film_shader
		_film_shader_mat.set_shader_parameter("view_size", get_viewport_rect().size)
		_film_overlay_rect.material = _film_shader_mat

	film_layer.add_child(_film_overlay_rect)


func _setup_glove_cursor() -> void:
	_glove_cursor = GloveCursor.new()
	_glove_cursor.name = "GloveCursorLayer"
	_glove_cursor.set_cursor_query(_resolve_glove_cursor_state)
	add_child(_glove_cursor)


func _resolve_glove_cursor_state(mpos: Vector2) -> int:
	var hovered := get_viewport().gui_get_hovered_control()
	var is_over_interactive := _is_interactive_ui_control(hovered)
	var is_over_cube := (hovered == null and cube_view != null and cube_view.is_pointer_over_cube(mpos))

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		if cube_view != null and cube_view.is_cube_dragging():
			return GloveCursor.State.GRAB_FIST
		if is_over_interactive or is_over_cube:
			return GloveCursor.State.GRAB_FIST
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and hovered == null:
			return GloveCursor.State.GRAB_FIST

	if is_over_interactive or is_over_cube:
		return GloveCursor.State.OPEN_HAND
	return GloveCursor.State.POINT


func _is_interactive_ui_control(ctrl: Control) -> bool:
	var c := ctrl
	var steps := 0
	while c != null and steps < 4:
		if c is BaseButton:
			return not (c as BaseButton).disabled
		if c is Slider:
			return true
		if c.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND or c.mouse_default_cursor_shape == Control.CURSOR_HELP:
			return true
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			return false
		c = c.get_parent() as Control
		steps += 1
	return false
