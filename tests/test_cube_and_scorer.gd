@tool
extends McpTestSuite


func suite_name() -> String:
	return "cube_and_scorer"


func test_initial_solved_state() -> void:
	var cube := CubeLogic.new()
	assert_eq(cube.cells.size(), 54)
	assert_true(cube.is_solved())
	assert_eq(cube.get_visible_cells().size(), 27)
	for face in range(CubeLogic.FACE_COUNT):
		var f := cube.get_face(face)
		assert_eq(f.size(), 9)
		for v in f:
			assert_eq(v, face)


func test_four_rotations_return_to_solved() -> void:
	for face in range(CubeLogic.FACE_COUNT):
		for cw in [true, false]:
			var cube := CubeLogic.new()
			for _i in range(4):
				cube.rotate_layer(face, cw)
			assert_true(cube.is_solved(), "Face %d cw=%s should return to solved after 4 turns" % [face, str(cw)])


func test_inverse_rotations_cancel() -> void:
	for face in range(CubeLogic.FACE_COUNT):
		var cube := CubeLogic.new()
		cube.rotate_layer(face, true)
		assert_false(cube.is_solved())
		cube.rotate_layer(face, false)
		assert_true(cube.is_solved(), "Face %d CW then CCW should cancel" % face)


func test_sexy_move_order_six_on_all_axes() -> void:
	# (R U R' U')^6 == Identity
	var c1 := CubeLogic.new()
	for _i in range(6):
		c1.rotate_right(true)
		c1.rotate_up(true)
		c1.rotate_right(false)
		c1.rotate_up(false)
	assert_true(c1.is_solved(), "(R U R' U')^6 must be solved")

	# (F R U R' U' F')^6 == Identity
	var c2 := CubeLogic.new()
	for _i in range(6):
		c2.rotate_front(true)
		c2.rotate_right(true)
		c2.rotate_up(true)
		c2.rotate_right(false)
		c2.rotate_up(false)
		c2.rotate_front(false)
	assert_true(c2.is_solved(), "(F R U R' U' F')^6 must be solved")

	# (L D L' D')^6 == Identity
	var c3 := CubeLogic.new()
	for _i in range(6):
		c3.rotate_left(true)
		c3.rotate_down(true)
		c3.rotate_left(false)
		c3.rotate_down(false)
	assert_true(c3.is_solved(), "(L D L' D')^6 must be solved")

	# (B L D L' D' B')^6 == Identity
	var c4 := CubeLogic.new()
	for _i in range(6):
		c4.rotate_back(true)
		c4.rotate_left(true)
		c4.rotate_down(true)
		c4.rotate_left(false)
		c4.rotate_down(false)
		c4.rotate_back(false)
	assert_true(c4.is_solved(), "(B L D L' D' B')^6 must be solved")


func test_single_move_u_and_f_adjacency() -> void:
	# Looking at U CW: F top row receives R top row.
	var c_u := CubeLogic.new()
	c_u.rotate_up(true)
	assert_eq(c_u.get_cell(CubeLogic.Face.F, 0), CubeLogic.Face.R)
	assert_eq(c_u.get_cell(CubeLogic.Face.F, 1), CubeLogic.Face.R)
	assert_eq(c_u.get_cell(CubeLogic.Face.F, 2), CubeLogic.Face.R)
	assert_eq(c_u.get_cell(CubeLogic.Face.R, 0), CubeLogic.Face.B)

	# Looking at F CW: R left col receives U bottom row.
	var c_f := CubeLogic.new()
	c_f.rotate_front(true)
	assert_eq(c_f.get_cell(CubeLogic.Face.R, 0), CubeLogic.Face.U)
	assert_eq(c_f.get_cell(CubeLogic.Face.R, 3), CubeLogic.Face.U)
	assert_eq(c_f.get_cell(CubeLogic.Face.R, 6), CubeLogic.Face.U)
	assert_eq(c_f.get_cell(CubeLogic.Face.U, 6), CubeLogic.Face.L)


func test_scorer_patterns() -> void:
	# Solved cube: 3 full faces visible -> 450 chips * (1 base + 3 * 7.0) = 450 * 22.0 = 9900
	var solved := CubeLogic.new()
	var res_solved := Scorer.evaluate(solved)
	assert_eq(res_solved["major_patterns"].size(), 3)
	assert_eq(res_solved["pair_patterns"].size(), 0)
	assert_eq(res_solved["single_cells"].size(), 0)
	assert_eq(res_solved["covered_cell_count"], 27)
	assert_eq(res_solved["total_chips"], 450)
	assert_eq(res_solved["total_mult"], 22.0)
	assert_eq(res_solved["total_score"], 9900)

	# Base cube with no combos (not even horizontal/vertical pairs):
	# Default mode awards 0 points for unused single cells (only combos/stickers score)
	var c := _make_no_pattern_cube()
	var res_empty := Scorer.evaluate(c)
	assert_eq(res_empty["major_patterns"].size(), 0)
	assert_eq(res_empty["pair_patterns"].size(), 0)
	assert_eq(res_empty["single_cells"].size(), 0)
	assert_eq(res_empty["covered_cell_count"], 0)
	assert_eq(res_empty["total_chips"], 0)
	assert_eq(res_empty["total_mult"], 1.0)
	assert_eq(res_empty["total_score"], 0)

	# Modifier hook: passing score_single_cells = true restores 1-chip single-cell scoring
	var res_empty_singles := Scorer.evaluate(c, null, true)
	assert_eq(res_empty_singles["single_cells"].size(), 27)
	assert_eq(res_empty_singles["covered_cell_count"], 27)
	assert_eq(res_empty_singles["total_chips"], 27)
	assert_eq(res_empty_singles["total_score"], 27)

	# Single horizontal line on U top row [0, 1, 2] -> 20 chips (+1.0 mult) = 20 * 2.0 = 40
	var c_line := c.clone()
	c_line.cells[0] = 5
	c_line.cells[1] = 5
	c_line.cells[2] = 5
	c_line.cells[5] = 1 # remove pre-existing 5 at U[5] so U has exact 3 cells of color 5
	var res_line := Scorer.evaluate(c_line)
	assert_eq(res_line["major_patterns"].size(), 1)
	assert_eq(res_line["single_cells"].size(), 0)
	assert_eq(res_line["covered_cell_count"], 3)
	assert_eq(res_line["total_chips"], 20)
	assert_eq(res_line["total_mult"], 2.0)
	assert_eq(res_line["total_score"], 40)

	# Line of 4 cells on U (top row [0,1,2] + cell [6] of color 5; replace U[5]=5 with isolated 1)
	var c_line4 := _make_no_pattern_cube()
	c_line4.cells[0] = 5
	c_line4.cells[1] = 5
	c_line4.cells[2] = 5
	c_line4.cells[6] = 5
	c_line4.cells[5] = 1
	var res_line4 := Scorer.evaluate(c_line4)
	assert_eq(res_line4["major_patterns"].size(), 1)
	assert_eq(res_line4["major_patterns"][0]["chips"], 25)
	assert_eq(res_line4["major_patterns"][0]["mult"], 1.1)
	assert_eq(res_line4["single_cells"].size(), 0)
	assert_eq(res_line4["total_chips"], 25)
	assert_eq(res_line4["total_mult"], 2.1)
	assert_eq(res_line4["total_score"], 53) # round(25 * 2.1) = round(52.5) = 53

	# Diagonal 3-in-a-row [0, 4, 8] must NOT form a line or pairs
	var c_diag := c.clone()
	c_diag.cells[0] = 4
	c_diag.cells[4] = 4
	c_diag.cells[8] = 4
	var res_diag := Scorer.evaluate(c_diag)
	assert_eq(res_diag["major_patterns"].size(), 0)
	assert_eq(res_diag["pair_patterns"].size(), 0)
	assert_eq(res_diag["single_cells"].size(), 0)
	assert_eq(res_diag["total_mult"], 1.0)
	assert_eq(res_diag["total_score"], 0)

	# Pair on F [0, 1] -> 5 chips * 1.0 = 5
	var c_pair := c.clone()
	var f_base := CubeLogic.Face.F * 9
	c_pair.cells[f_base + 0] = 4
	c_pair.cells[f_base + 1] = 4
	var res_pair := Scorer.evaluate(c_pair)
	assert_eq(res_pair["major_patterns"].size(), 0)
	assert_eq(res_pair["pair_patterns"].size(), 1)
	assert_eq(res_pair["single_cells"].size(), 0)
	assert_eq(res_pair["covered_cell_count"], 2)
	assert_eq(res_pair["total_chips"], 5)
	assert_eq(res_pair["total_mult"], 1.0)
	assert_eq(res_pair["total_score"], 5)

	# 5 cells forming Cross on F [1, 3, 4, 5, 7] (color 2, no extra color 2 on F) -> Line + 2 extras (30 chips, +1.3 mult) = 30 * 2.3 = 69
	var c_cross := c.clone()
	c_cross.cells[f_base + 2] = 0 # replace original 2 at F[2] so only the 5 cross cells are color 2
	for idx in [1, 3, 4, 5, 7]:
		c_cross.cells[f_base + idx] = 2
	var res_cross := Scorer.evaluate(c_cross)
	assert_eq(res_cross["major_patterns"].size(), 1)
	assert_eq(res_cross["major_patterns"][0]["type"], "line")
	assert_eq(res_cross["major_patterns"][0]["chips"], 30)
	assert_eq(res_cross["major_patterns"][0]["mult"], 1.3)
	assert_eq(res_cross["single_cells"].size(), 0)
	assert_eq(res_cross["covered_cell_count"], 5)
	assert_eq(res_cross["total_chips"], 30)
	assert_eq(res_cross["total_mult"], 2.3)
	assert_eq(res_cross["total_score"], 69)

	# Line of 6 cells on U (top row [0,1,2] + 3 non-line cells [3,7,8] of color 5) -> +0.1 +0.2 +0.3 = +0.6 extra mult -> +1.6 mult (x2.6 total)
	var c_line6 := c.clone()
	c_line6.cells[5] = 1 # clear original 5 at U[5]
	for idx in [0, 1, 2, 3, 7, 8]:
		c_line6.cells[idx] = 5
	var res_line6 := Scorer.evaluate(c_line6)
	assert_eq(res_line6["major_patterns"].size(), 1)
	assert_eq(res_line6["major_patterns"][0]["type"], "line")
	assert_eq(res_line6["major_patterns"][0]["extra_count"], 3)
	assert_eq(res_line6["major_patterns"][0]["chips"], 35)
	assert_eq(res_line6["major_patterns"][0]["mult"], 1.6)
	assert_eq(res_line6["total_chips"], 35)
	assert_eq(res_line6["total_mult"], 2.6)
	assert_eq(res_line6["total_score"], 91)

	# Double Row 2x3 (6 cells) + 1 extra (7 total) + 2 extra (8 total) on R
	var c_dbl6 := c.clone()
	var r_base := CubeLogic.Face.R * 9
	for idx in [0, 1, 2, 3, 4, 5]:
		c_dbl6.cells[r_base + idx] = 3
	c_dbl6.cells[r_base + 6] = 0 # ensure bottom row has no color 3 (originally [1, 2, 0] -> idx 6=1,7=2,8=0)
	var res_dbl6 := Scorer.evaluate(c_dbl6)
	assert_eq(res_dbl6["major_patterns"].size(), 1)
	assert_eq(res_dbl6["major_patterns"][0]["type"], "double_row")
	assert_eq(res_dbl6["major_patterns"][0]["chips"], 50)
	assert_eq(res_dbl6["major_patterns"][0]["mult"], 2.0)
	assert_eq(res_dbl6["total_chips"], 50)
	assert_eq(res_dbl6["total_mult"], 3.0)
	assert_eq(res_dbl6["total_score"], 150)

	var c_dbl7 := c_dbl6.clone()
	c_dbl7.cells[r_base + 7] = 3 # 7th cell of color 3 on R -> 55 chips, +2.1 mult
	var res_dbl7 := Scorer.evaluate(c_dbl7)
	assert_eq(res_dbl7["major_patterns"][0]["chips"], 55)
	assert_eq(res_dbl7["major_patterns"][0]["mult"], 2.1)
	assert_eq(res_dbl7["total_mult"], 3.1)

	var c_dbl8 := c_dbl7.clone()
	c_dbl8.cells[r_base + 8] = 3 # 8th cell of color 3 on R -> 60 chips, +2.3 mult
	var res_dbl8 := Scorer.evaluate(c_dbl8)
	assert_eq(res_dbl8["major_patterns"][0]["chips"], 60)
	assert_eq(res_dbl8["major_patterns"][0]["mult"], 2.3)
	assert_eq(res_dbl8["total_mult"], 3.3)

	# Full face on R -> 150 (+7.0 mult = 8.0 total mult) = 150 * 8.0 = 1200
	var c_full := c.clone()
	for idx in range(9):
		c_full.cells[r_base + idx] = 3
	var res_full := Scorer.evaluate(c_full)
	assert_eq(res_full["major_patterns"].size(), 1)
	assert_eq(res_full["major_patterns"][0]["type"], "full_face")
	assert_eq(res_full["single_cells"].size(), 0)
	assert_eq(res_full["covered_cell_count"], 9)
	assert_eq(res_full["total_chips"], 150)
	assert_eq(res_full["total_mult"], 8.0)
	assert_eq(res_full["total_score"], 1200)

	# Random scrambles score only formed patterns (0 single cells)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for _i in range(10):
		var sc := CubeLogic.new()
		sc.scramble(15, rng)
		var r := Scorer.evaluate(sc)
		assert_eq(r["single_cells"].size(), 0)
		assert_true(r["covered_cell_count"] >= 0 and r["covered_cell_count"] <= 27)
		assert_true(r["total_score"] >= 0)


func test_middle_slices_and_whole_cube_rotations() -> void:
	for s in [CubeLogic.Slice.M, CubeLogic.Slice.E, CubeLogic.Slice.S]:
		for cw in [true, false]:
			var cube := CubeLogic.new()
			for _i in range(4):
				cube.rotate_slice(s, cw)
			assert_true(cube.is_solved(), "Slice %d cw=%s should return to solved after 4 turns" % [s, str(cw)])

		var inv := CubeLogic.new()
		inv.rotate_slice(s, true)
		assert_false(inv.is_solved())
		inv.rotate_slice(s, false)
		assert_true(inv.is_solved())

	# Whole-cube x, y, z preserve solved-ness and invert cleanly on scrambled cubes.
	var base := CubeLogic.new()
	base.scramble(10)
	var snapshot := base.cells.duplicate()

	base.rotate_cube_x(true)
	assert_ne(base.cells, snapshot)
	base.rotate_cube_x(false)
	assert_eq(base.cells, snapshot)

	base.rotate_cube_y(true)
	assert_ne(base.cells, snapshot)
	base.rotate_cube_y(false)
	assert_eq(base.cells, snapshot)

	base.rotate_cube_z(true)
	assert_ne(base.cells, snapshot)
	base.rotate_cube_z(false)
	assert_eq(base.cells, snapshot)

	# Verify y(cw=true) brings R face to F face.
	var solved := CubeLogic.new()
	solved.rotate_cube_y(true)
	assert_eq(solved.get_cell(CubeLogic.Face.F, 4), CubeLogic.Face.R)
	assert_eq(solved.get_cell(CubeLogic.Face.R, 4), CubeLogic.Face.B)


func test_face_locking_and_middle_slice_rule() -> void:
	var cube := CubeLogic.new()
	# Lock opposite faces L and R -> outer faces & E/S blocked, ONLY M is allowed.
	cube.set_face_locked(CubeLogic.Face.L, true)
	cube.set_face_locked(CubeLogic.Face.R, true)

	for f in range(CubeLogic.FACE_COUNT):
		assert_true(cube.is_layer_move_blocked(f), "Outer face %d should be blocked when L+R locked" % f)
	assert_false(cube.is_slice_move_blocked(CubeLogic.Slice.M), "M slice must remain unlocked when L+R locked")
	assert_true(cube.is_slice_move_blocked(CubeLogic.Slice.E))
	assert_true(cube.is_slice_move_blocked(CubeLogic.Slice.S))

	# Lock F and B -> ONLY S allowed.
	cube.clear_locks()
	cube.set_face_locked(CubeLogic.Face.F, true)
	cube.set_face_locked(CubeLogic.Face.B, true)
	assert_false(cube.is_slice_move_blocked(CubeLogic.Slice.S))
	assert_true(cube.is_slice_move_blocked(CubeLogic.Slice.M))
	assert_true(cube.is_slice_move_blocked(CubeLogic.Slice.E))

	# Lock moves with physical face on cube roll (F -> U on rotate_cube_x(true)).
	cube.clear_locks()
	cube.set_face_locked(CubeLogic.Face.F, true)
	cube.rotate_cube_x(true)
	assert_false(cube.is_face_locked(CubeLogic.Face.F))
	assert_true(cube.is_face_locked(CubeLogic.Face.U))


func test_settings_manager_presets_and_clamping() -> void:
	var sm_script := load("res://scripts/core/settings_manager.gd")
	var sm: Node = track(sm_script.new())
	sm.reset_defaults()
	assert_eq(sm.turn_speed, 0.14)
	assert_eq(sm.tension_preset, 1)
	assert_eq(sm.drag_threshold, 35.0)
	assert_eq(sm.get_tween_transition(), Tween.TRANS_BACK)

	sm.set_tension_preset(0)
	assert_eq(sm.tension_stiffness, 1.0)
	assert_eq(sm.get_tween_transition(), Tween.TRANS_QUAD)
	assert_true(sm.get_drag_sensitivity() < 1.0)

	sm.set_tension_preset(2)
	assert_eq(sm.tension_stiffness, 0.0)
	assert_eq(sm.get_tween_transition(), Tween.TRANS_ELASTIC)
	assert_gt(sm.get_drag_sensitivity(), 1.0)

	sm.set_turn_speed(0.01)
	assert_eq(sm.turn_speed, 0.05)
	sm.set_turn_speed(0.99)
	assert_eq(sm.turn_speed, 0.35)

	sm.set_drag_threshold(10.0)
	assert_eq(sm.drag_threshold, 20.0)
	sm.set_drag_threshold(70.0)
	assert_eq(sm.drag_threshold, 45.0)

	# Restore clean defaults after test
	sm.reset_defaults()


func test_run_manager_progression_and_endless() -> void:
	var rm := RunManager.new()
	assert_eq(rm.current_stage, 1)
	assert_eq(rm.current_level_in_stage, 1)
	assert_false(rm.is_endless_mode)
	assert_eq(rm.get_stage_header_text(), "ЭТАП 1 / 7")
	assert_eq(rm.get_hud_level_text(), "Ребро I")

	# Sawtooth curve: Stage 1 base = 150 -> 150, 220, 290, 400; Stage 2 base = 300 -> 300, 440, 590, 800
	assert_eq(rm.get_stage_base_target(1), 150)
	assert_eq(rm.get_target_score(1, 1), 150)
	assert_eq(rm.get_target_score(1, 2), 220)
	assert_eq(rm.get_target_score(1, 3), 290)
	assert_eq(rm.get_target_score(1, 4), 400)
	assert_eq(rm.get_stage_base_target(2), 300)
	assert_eq(rm.get_target_score(2, 1), 300)
	assert_eq(rm.get_target_score(2, 2), 440)
	assert_eq(rm.get_target_score(2, 3), 590)
	assert_eq(rm.get_target_score(2, 4), 800)

	# Hidden boss preview before reaching Stage 7 boss
	assert_eq(rm.get_stage_boss_preview_name(7), "Скрытый босс ???")

	# Advance 1 stage (4 levels) -> Stage 2 Level 1
	assert_false(rm.advance_level())
	assert_eq(rm.get_level_name(), "Ребро II")
	assert_false(rm.advance_level())
	assert_eq(rm.get_level_name(), "Ребро III")
	assert_false(rm.advance_level())
	assert_true(rm.is_boss_level())
	assert_eq(rm.get_level_name(), "Грань: Белая грань")
	assert_eq(rm.get_hud_level_text(), "БОСС: Белая грань")
	assert_true(rm.advance_level())
	assert_eq(rm.current_stage, 2)
	assert_eq(rm.current_level_in_stage, 1)
	assert_eq(rm.get_boss_info()["name"], "Жёлтая грань")

	# Verify all 7 bosses metadata & Stage 7 reveal on boss fight
	var expected_colors := ["#F5F5F5", "#FFD600", "#00E676", "#2979FF", "#FF1744", "#FF9100", "#7C4DFF"]
	for s in range(1, 8):
		var b := rm.get_boss_info(s)
		assert_eq(b["color"], Color(expected_colors[s - 1]))
		if s == 1:
			assert_eq(b["effect_text"], "Белая грань: все белые клетки и наклейки на них отключены")
		else:
			assert_eq(b["effect_text"], "Эффект босса в разработке")

	while rm.current_stage < 7 or rm.current_level_in_stage < 4:
		if rm.current_stage == 7 and rm.current_level_in_stage < 4:
			assert_eq(rm.get_stage_boss_preview_name(7), "Скрытый босс ???")
			assert_false(rm.is_main_run_final_boss())
		rm.advance_level()

	assert_true(rm.is_main_run_final_boss())
	assert_eq(rm.get_stage_boss_preview_name(7), "Скрытая грань")

	# Coins & best turn score
	assert_eq(rm.coins, RunManager.STARTING_COINS)
	assert_eq(rm.award_unused_move_coins(3), 3)
	assert_eq(rm.coins, RunManager.STARTING_COINS + 3)
	rm.record_turn_score(180)
	rm.record_turn_score(95)
	assert_eq(rm.best_turn_score, 180)

	# Enter Endless Mode -> Stage 8 Edge I with 2.4 scaling
	rm.enter_endless_mode()
	assert_true(rm.is_endless_mode)
	assert_eq(rm.current_stage, 8)
	assert_eq(rm.current_level_in_stage, 1)
	assert_eq(rm.get_stage_header_text(), "БЕСКОНЕЧНЫЙ • ЭТАП 8")
	assert_eq(rm.get_stage_base_target(8), int(150.0 * pow(2.4, 7)))
	assert_eq(rm.get_target_score(8, 1) % 10, 0)

	# Reset run returns everything to Stage 1 Edge I
	rm.reset_run()
	assert_eq(rm.current_stage, 1)
	assert_eq(rm.current_level_in_stage, 1)
	assert_false(rm.is_endless_mode)
	assert_eq(rm.coins, RunManager.STARTING_COINS)
	assert_eq(rm.best_turn_score, 0)


func test_stickers_lightning_and_shop() -> void:
	# 1. Cell stickers rotate synchronously with colors on layer & whole-cube rotations.
	var c := _make_no_pattern_cube()
	var item := StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)
	assert_eq(item["timer"], 3)
	c.set_cell_sticker(CubeLogic.Face.F, 0, item)
	c.rotate_up(true) # F top [36,37,38] moves to L top [18,19,20]
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 0))
	assert_true(c.has_cell_sticker(CubeLogic.Face.L, 0))
	c.rotate_up(false)
	assert_true(c.has_cell_sticker(CubeLogic.Face.F, 0))

	# Whole-cube Y(cw=false) brings F -> R
	c.rotate_cube_y(false)
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 0))
	assert_true(c.has_cell_sticker(CubeLogic.Face.R, 6) or c.has_cell_sticker(CubeLogic.Face.R, 0))
	# Specifically F[0] moves to R[0] when rotating Y(cw=false)
	assert_true(c.has_cell_sticker(CubeLogic.Face.R, 0))

	# 2. Discharge target geometry rules via 3D opposite-corner 0.7-unit step + edge wrap.
	var center_t := StickerManager.get_lightning_discharge_targets(CubeLogic.Face.F, 4)
	assert_eq(center_t.size(), 2)
	assert_eq(center_t[0]["face"], CubeLogic.Face.F)
	assert_eq(center_t[0]["index"], 0)
	assert_eq(center_t[1]["face"], CubeLogic.Face.F)
	assert_eq(center_t[1]["index"], 8)

	# Edge F[1]: opposite corners V0(-u,-v) -> wraps across top edge to U[6], V2(+u,+v) -> F[5]
	var edge_t := StickerManager.get_lightning_discharge_targets(CubeLogic.Face.F, 1)
	assert_eq(edge_t.size(), 2)
	var edge_keys: Array[String] = []
	for t in edge_t:
		edge_keys.append("%d:%d" % [t["face"], t["index"]])
	assert_true(edge_keys.has("%d:6" % CubeLogic.Face.U))
	assert_true(edge_keys.has("%d:5" % CubeLogic.Face.F))

	# Corner F[2] (top-right of Front face): wraps V_TL -> U[7], V_BR -> R[3];
	# adjacent stickers on the same corner cubie (U[8], R[0]) must NOT be targeted.
	var corner_t := StickerManager.get_lightning_discharge_targets(CubeLogic.Face.F, 2)
	assert_eq(corner_t.size(), 2)
	var corner_keys: Array[String] = []
	for t in corner_t:
		corner_keys.append("%d:%d" % [t["face"], t["index"]])
	assert_true(corner_keys.has("%d:7" % CubeLogic.Face.U))
	assert_true(corner_keys.has("%d:3" % CubeLogic.Face.R))
	assert_false(corner_keys.has("%d:8" % CubeLogic.Face.U))
	assert_false(corner_keys.has("%d:0" % CubeLogic.Face.R))

	# Corner U[8]: cross-seam diagonal hits F[1] and R[1], avoiding F[2] and R[0].
	var u8_t := StickerManager.get_lightning_discharge_targets(CubeLogic.Face.U, 8)
	var u8_keys: Array[String] = []
	for t in u8_t:
		u8_keys.append("%d:%d" % [t["face"], t["index"]])
	assert_true(u8_keys.has("%d:1" % CubeLogic.Face.F))
	assert_true(u8_keys.has("%d:1" % CubeLogic.Face.R))
	assert_false(u8_keys.has("%d:2" % CubeLogic.Face.F))
	assert_false(u8_keys.has("%d:0" % CubeLogic.Face.R))

	# 3. Lightning bonus (+135 chips), timer decrement on visible faces only, & final discharge strip.
	var sc_cube := _make_no_pattern_cube()
	sc_cube.set_cell_sticker(CubeLogic.Face.F, 4, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING))
	# Put sacrifice stickers on diagonal targets (F, 0) and (F, 8), plus a hidden-face Lightning on L[4]
	sc_cube.set_cell_sticker(CubeLogic.Face.F, 0, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING))
	sc_cube.set_cell_sticker(CubeLogic.Face.F, 8, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING))
	sc_cube.set_cell_sticker(CubeLogic.Face.L, 4, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING))

	# All 3 visible Lightnings on F give 3 * 135 = +405 chips (0 from singles by default) = 405 chips.
	var ev := Scorer.evaluate(sc_cube)
	assert_eq(ev["sticker_bonuses"].size(), 3)
	assert_eq(ev["total_chips"], 405)

	# Keep only F[4] at timer 1 and F[0]/F[8] at timer 3 to test stripping at timer == 0.
	sc_cube.set_cell_sticker(CubeLogic.Face.F, 4, {"id": StickerManager.ID_LIGHTNING, "name": "Молния", "timer": 1})
	var ev_last := Scorer.evaluate(sc_cube)
	assert_eq(ev_last["sticker_bonuses"].size(), 3) # Timer=1 still grants bonus before tick!

	var tick := StickerManager.tick_turn_end(sc_cube)
	assert_eq(tick["discharges"].size(), 1)
	assert_false(sc_cube.has_cell_sticker(CubeLogic.Face.F, 4)) # Burned itself
	assert_false(sc_cube.has_cell_sticker(CubeLogic.Face.F, 0)) # Stripped corner 0
	assert_false(sc_cube.has_cell_sticker(CubeLogic.Face.F, 8)) # Stripped corner 8
	# Hidden face Lightning on L[4] must NOT have ticked down!
	assert_eq(int(sc_cube.get_cell_sticker(CubeLogic.Face.L, 4)["timer"]), 3)

	# 4. RunManager shop purchase & 3-slot case limit.
	var rm := RunManager.new()
	assert_eq(rm.coins, 8)
	assert_true(rm.buy_sticker(StickerManager.ID_LIGHTNING))
	assert_eq(rm.coins, 3)
	assert_eq(rm.sticker_case.size(), 1)
	assert_false(rm.buy_sticker(StickerManager.ID_LIGHTNING)) # Not enough coins (3 < 5)

	rm.coins = 20
	assert_true(rm.buy_sticker(StickerManager.ID_LIGHTNING))
	assert_true(rm.buy_sticker(StickerManager.ID_LIGHTNING))
	assert_eq(rm.sticker_case.size(), 3)
	assert_true(rm.is_case_full())
	assert_false(rm.buy_sticker(StickerManager.ID_LIGHTNING)) # Case full (3/3)


func test_boss1_white_face_debuff() -> void:
	var rm := RunManager.new()
	# Edges 1..3: white is NOT debuffed
	for _i in range(3):
		assert_false(rm.is_cell_debuffed(RunManager.COLOR_WHITE))
		rm.advance_level()

	# Stage 1 Level 4: Boss "Белая грань"
	assert_true(rm.is_boss_level())
	assert_eq(rm.current_stage, 1)
	assert_true(rm.is_cell_debuffed(RunManager.COLOR_WHITE))
	assert_false(rm.is_cell_debuffed(CubeLogic.Face.F))
	assert_eq(rm.get_boss_info(1)["effect_text"], "Белая грань: все белые клетки и наклейки на них отключены")

	# 1. Solved cube: U (all 9 white) yields 0, while F (green) + R (red) score full faces!
	var solved := CubeLogic.new()
	var ev_solved := Scorer.evaluate(solved, rm)
	assert_eq(ev_solved["debuffed_count"], 9)
	assert_eq(ev_solved["covered_cell_count"], 18)
	assert_eq(ev_solved["major_patterns"].size(), 2)
	assert_eq(ev_solved["total_chips"], 300)
	assert_eq(ev_solved["total_mult"], 15.0)
	assert_eq(ev_solved["total_score"], 4500)

	# 2. Rotating white face to the back (cube_x(false) puts U -> B, D -> F, F -> U? Wait: cube_z(true) puts U -> R, L -> U):
	# After rotate_cube_x(false) followed by rotate_cube_x(false), U (white) moves to D (bottom hidden),
	# so 0 white cells remain on U, F, R -> full 27 active cells score normally!
	var hidden_white := CubeLogic.new()
	hidden_white.rotate_cube_x(false)
	hidden_white.rotate_cube_x(false)
	var ev_hidden := Scorer.evaluate(hidden_white, rm)
	assert_eq(ev_hidden["debuffed_count"], 0)
	assert_eq(ev_hidden["covered_cell_count"], 27)
	assert_eq(ev_hidden["major_patterns"].size(), 3)

	# 3. Partial white cells (lines, pairs, singles) excluded cleanly
	var c := _make_no_pattern_cube() # Each of U,F,R has 2 white cells (idx 0, 8) -> 6 white cells total
	var f_base := CubeLogic.Face.F * 9
	c.cells[f_base + 1] = RunManager.COLOR_WHITE
	c.cells[f_base + 2] = RunManager.COLOR_WHITE # White 3-in-a-row [0,1,2] on F must NOT score!
	var ev_partial := Scorer.evaluate(c, rm)
	assert_eq(ev_partial["major_patterns"].size(), 0)
	assert_eq(ev_partial["pair_patterns"].size(), 0)
	assert_eq(ev_partial["single_cells"].size(), 0)
	assert_eq(ev_partial["debuffed_count"], 8) # 2 on U + 4 on F + 2 on R = 8 white cells
	assert_eq(ev_partial["covered_cell_count"], 0)
	assert_eq(ev_partial["total_chips"], 0)

	# 4. Lightning on white cell is suppressed (no +135 bonus, timer paused), while Lightning on non-white works!
	var l_white := StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)
	var l_color := StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)
	c.set_cell_sticker(CubeLogic.Face.F, 0, l_white) # white cell -> suppressed
	c.set_cell_sticker(CubeLogic.Face.R, 4, l_color) # color 4 (green) -> active

	var ev_stick := Scorer.evaluate(c, rm)
	assert_eq(ev_stick["sticker_bonuses"].size(), 1)
	assert_eq(ev_stick["sticker_bonuses"][0]["face"], CubeLogic.Face.R)
	assert_eq(ev_stick["total_chips"], StickerManager.LIGHTNING_FACE_CHIPS)

	var tick := StickerManager.tick_turn_end(c, rm)
	assert_eq(tick["suppressed"].size(), 1)
	assert_eq(int(c.get_cell_sticker(CubeLogic.Face.F, 0)["timer"]), 3) # Paused on white
	assert_eq(int(c.get_cell_sticker(CubeLogic.Face.R, 4)["timer"]), 2) # Active decremented

	# Stage 2 Boss: white is no longer debuffed
	rm.advance_level()
	rm.advance_level()
	rm.advance_level()
	rm.advance_level()
	assert_eq(rm.current_stage, 2)
	assert_true(rm.is_boss_level())
	assert_false(rm.is_cell_debuffed(RunManager.COLOR_WHITE))


func test_color_and_face_upgrades() -> void:
	var rm := RunManager.new()
	for cid in RunManager.COLOR_ORDER:
		assert_eq(rm.get_color_level(cid), 1)
		assert_eq(rm.get_face_level(cid), 1)

	# Counting actual colors across 54 cells (default 9 each; supports recoloring)
	var cube := CubeLogic.new()
	var counts := RunManager.count_cube_colors(cube)
	for cid in RunManager.COLOR_ORDER:
		assert_eq(int(counts[cid]), 9)
	cube.cells[0] = RunManager.COLOR_GREEN
	var counts_recolored := RunManager.count_cube_colors(cube)
	assert_eq(int(counts_recolored[RunManager.COLOR_WHITE]), 8)
	assert_eq(int(counts_recolored[RunManager.COLOR_GREEN]), 10)

	# Shop upgrades cost 4 coins each (starting coins = 8 -> can buy 1 color + 1 face)
	assert_true(rm.buy_color_upgrade(RunManager.COLOR_GREEN))
	assert_eq(rm.coins, 4)
	assert_eq(rm.get_color_level(RunManager.COLOR_GREEN), 2)
	assert_true(rm.buy_face_upgrade(RunManager.COLOR_RED))
	assert_eq(rm.coins, 0)
	assert_eq(rm.get_face_level(RunManager.COLOR_RED), 2)
	assert_false(rm.buy_color_upgrade(RunManager.COLOR_WHITE))

	# Test bonuses on Pair, Line, Full Face, and center-based Face tracking after whole-cube roll:
	# 1. Pair of GREEN (color lvl 2: +10 chips, +0.2x) on F (GREEN center lvl 1) -> 5+10=15 chips, +0.2 mult (1.2 total)
	var base := _make_no_pattern_cube()
	var f_base := CubeLogic.Face.F * 9
	base.cells[f_base + 4] = RunManager.COLOR_GREEN # center is GREEN (lvl 1)
	base.cells[f_base + 0] = RunManager.COLOR_GREEN
	base.cells[f_base + 1] = RunManager.COLOR_GREEN
	var ev_pair := Scorer.evaluate(base, rm)
	assert_eq(ev_pair["pair_patterns"].size(), 1)
	assert_eq(ev_pair["pair_patterns"][0]["chips"], 15)
	assert_eq(ev_pair["pair_patterns"][0]["mult"], 0.2)
	assert_eq(ev_pair["total_chips"], 15)
	assert_eq(ev_pair["total_mult"], 1.2)
	assert_eq(ev_pair["total_score"], 18)

	# 2. Line of GREEN (color lvl 2: +10, +0.2x) on R (RED center lvl 2: +15, +0.3x) -> stacked +25 chips, +0.5x!
	# Line base 20 chips (+1.0 mult) -> 45 chips, +1.5 mult (2.5 total) -> 113
	var r_cube := _make_no_pattern_cube()
	var r_base := CubeLogic.Face.R * 9
	r_cube.cells[r_base + 3] = RunManager.COLOR_WHITE # avoid accidental [3,4] pair with RED center
	r_cube.cells[r_base + 4] = RunManager.COLOR_RED # center is RED (lvl 2)
	r_cube.cells[r_base + 0] = RunManager.COLOR_GREEN
	r_cube.cells[r_base + 1] = RunManager.COLOR_GREEN
	r_cube.cells[r_base + 2] = RunManager.COLOR_GREEN
	var ev_line := Scorer.evaluate(r_cube, rm)
	assert_eq(ev_line["major_patterns"].size(), 1)
	assert_eq(ev_line["major_patterns"][0]["chips"], 45)
	assert_eq(ev_line["major_patterns"][0]["mult"], 1.5)
	assert_eq(ev_line["total_chips"], 45)
	assert_eq(ev_line["total_mult"], 2.5)
	assert_eq(ev_line["total_score"], 113)

	# 3. Full face on R with RED center & RED cells when RED color=1, RED face=2 -> 150+15=165, mult +7.0+0.3=+7.3 (8.3 total)
	var solved := CubeLogic.new()
	var ev_solved := Scorer.evaluate(solved, rm)
	# U=White(150, +7.0), F=Green(150+10=160, +7.2), R=Red(150+15=165, +7.3)
	# total_chips = 150 + 160 + 165 = 475, total_mult = 1.0 + 7.0 + 7.2 + 7.3 = 22.5
	assert_eq(ev_solved["total_chips"], 475)
	assert_eq(ev_solved["total_mult"], 22.5)

	# 4. Whole-cube roll moves Red-centered face from R to F; face bonus moves with the Red center!
	solved.rotate_cube_y(false) # F -> R, R -> B, B -> L, L -> F? Wait: check after roll:
	# Regardless of direction, whichever visible face now has center GREEN (color lvl 2, face lvl 1) vs BLUE vs WHITE vs RED:
	var ev_rolled := Scorer.evaluate(solved, rm)
	# U still White(150, +7.0); F and R are two full faces (neither is Red after Y(false) -> L/F): let's check Y(true) brings R -> F!
	var solved_y := CubeLogic.new()
	solved_y.rotate_cube_y(true)
	# Looking from top: Y(cw=true) sends R -> F, B -> R, U stays U
	var ev_rolled_y := Scorer.evaluate(solved_y, rm)
	# U=White(150, +7.0), F=Red(165, +7.3), R=Blue(150, +7.0) -> chips = 465, mult = 1.0 + 21.3 = 22.3
	assert_eq(ev_rolled_y["total_chips"], 465)
	assert_eq(ev_rolled_y["total_mult"], 22.3)

	# 5. Multi-level upgrades (L=3) & reset_run clears color_levels and face_levels back to 1
	rm.upgrade_color(RunManager.COLOR_WHITE)
	rm.upgrade_color(RunManager.COLOR_WHITE) # lvl 3 -> +20 chips, +0.4x
	rm.upgrade_face(RunManager.COLOR_WHITE)  # lvl 2 -> +15 chips, +0.3x
	assert_eq(rm.get_color_level(RunManager.COLOR_WHITE), 3)
	assert_eq(rm.get_face_level(RunManager.COLOR_WHITE), 2)
	assert_eq(rm.get_color_bonus_chips(RunManager.COLOR_WHITE), 20)
	assert_eq(rm.get_color_bonus_mult(RunManager.COLOR_WHITE), 0.4)
	assert_eq(rm.get_face_bonus_chips(RunManager.COLOR_WHITE), 15)
	assert_eq(rm.get_face_bonus_mult(RunManager.COLOR_WHITE), 0.3)

	var c_w := _make_no_pattern_cube()
	c_w.cells[4] = RunManager.COLOR_WHITE # U center is WHITE (lvl 2)
	c_w.cells[0] = RunManager.COLOR_WHITE
	c_w.cells[1] = RunManager.COLOR_WHITE
	var ev_w := Scorer.evaluate(c_w, rm)
	assert_eq(ev_w["pair_patterns"].size(), 1)
	assert_eq(ev_w["pair_patterns"][0]["chips"], 40) # 5 + 20 + 15
	assert_eq(ev_w["pair_patterns"][0]["mult"], 0.7) # 0 + 0.4 + 0.3
	assert_eq(ev_w["total_score"], 68) # round(40 * 1.7)

	rm.reset_run()
	for cid in RunManager.COLOR_ORDER:
		assert_eq(rm.get_color_level(cid), 1)
		assert_eq(rm.get_face_level(cid), 1)


func test_scramble_charges_and_cube_scramble() -> void:
	var rm := RunManager.new()
	assert_eq(rm.max_scrambles, 3)
	assert_eq(rm.current_scrambles, 3)
	assert_true(rm.can_scramble())

	# Spend all 3 charges (3 -> 2 -> 1 -> 0)
	assert_true(rm.consume_scramble())
	assert_eq(rm.current_scrambles, 2)
	assert_true(rm.consume_scramble())
	assert_eq(rm.current_scrambles, 1)
	assert_true(rm.consume_scramble())
	assert_eq(rm.current_scrambles, 0)
	assert_false(rm.can_scramble())
	assert_false(rm.consume_scramble())

	# add_scramble grants charge(s)
	rm.add_scramble(1)
	assert_eq(rm.current_scrambles, 1)

	# Between Edges (I -> II -> III -> Boss 1), remaining scramble charges persist!
	assert_false(rm.advance_level()) # Level 2 (Edge II)
	assert_eq(rm.current_scrambles, 1)
	assert_false(rm.advance_level()) # Level 3 (Edge III)
	assert_eq(rm.current_scrambles, 1)
	assert_false(rm.advance_level()) # Level 4 (Boss 1)
	assert_eq(rm.current_scrambles, 1)

	# Defeating Boss 1 and advancing to Stage 2 restores charges to max_scrambles (3/3)
	assert_true(rm.advance_level())
	assert_eq(rm.current_stage, 2)
	assert_eq(rm.current_scrambles, 3)

	# Endless mode entry after Stage 7 Boss also restores charges
	assert_true(rm.consume_scramble())
	assert_eq(rm.current_scrambles, 2)
	rm.enter_endless_mode()
	assert_eq(rm.current_scrambles, 3)

	# reset_run resets charges to 3/3
	assert_true(rm.consume_scramble())
	rm.reset_run()
	assert_eq(rm.current_scrambles, 3)

	# CubeLogic.scramble_cube(18): clears locks, avoids consecutive same-face moves, preserves stickers & timers
	var cube := CubeLogic.new()
	cube.toggle_face_lock(CubeLogic.Face.F)
	cube.toggle_face_lock(CubeLogic.Face.U)
	var st_a := StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)
	var st_b := {"id": StickerManager.ID_LIGHTNING, "name": "Молния", "timer": 2}
	cube.set_cell_sticker(CubeLogic.Face.F, 4, st_a)
	cube.set_cell_sticker(CubeLogic.Face.U, 0, st_b)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var history := cube.scramble_cube(18, rng)
	assert_eq(history.size(), 18)
	for i in range(1, history.size()):
		assert_ne(int(history[i]["face"]), int(history[i - 1]["face"]))

	# Locks must be cleared
	for f in range(CubeLogic.FACE_COUNT):
		assert_false(cube.locked_faces[f])

	# Cube is scrambled (not solved) and preserves all 54 colors (9 per color)
	assert_false(cube.is_solved())
	var counts := RunManager.count_cube_colors(cube)
	for cid in RunManager.COLOR_ORDER:
		assert_eq(int(counts[cid]), 9)

	# Exactly 2 stickers remain with unchanged timers (3 and 2)
	var timers: Array[int] = []
	for flat in cube.cell_stickers:
		if not flat.is_empty():
			timers.append(int(flat["timer"]))
	timers.sort()
	assert_eq(timers.size(), 2)
	assert_eq(timers[0], 2)
	assert_eq(timers[1], 3)


func _make_no_pattern_cube() -> CubeLogic:
	var c := CubeLogic.new()
	# Pattern with no 3-in-a-row on any 3x3 face:
	# 0 1 2
	# 2 0 1 -> diag 0,0,0? Wait! Let's use explicit pattern:
	# 0 1 2
	# 3 4 5
	# 1 2 0
	var pattern := [0, 1, 2, 3, 4, 5, 1, 2, 0]
	for face in CubeLogic.VISIBLE_FACES:
		var base := face * 9
		for i in range(9):
			c.cells[base + i] = pattern[i]
	return c
