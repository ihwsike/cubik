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

	# Diagonal 3-in-a-row [0, 4, 8] -> Diagonal (15 chips, +1.0 mult = x2.0 -> 30)
	var c_diag := c.clone()
	c_diag.cells[0] = 4
	c_diag.cells[4] = 4
	c_diag.cells[8] = 4
	var res_diag := Scorer.evaluate(c_diag)
	assert_eq(res_diag["major_patterns"].size(), 1)
	assert_eq(res_diag["major_patterns"][0]["type"], "diagonal")
	assert_eq(res_diag["major_patterns"][0]["chips"], 15)
	assert_eq(res_diag["major_patterns"][0]["mult"], 1.0)
	assert_eq(res_diag["pair_patterns"].size(), 0)
	assert_eq(res_diag["single_cells"].size(), 0)
	assert_eq(res_diag["total_mult"], 2.0)
	assert_eq(res_diag["total_score"], 30)

	# Anti-diagonal [2, 4, 6] + 1 extra cell [1] on U (color 5; clear U[5]=1 so only [1,2,4,6] are color 5)
	var c_adiag := c.clone()
	c_adiag.cells[5] = 1
	for idx in [1, 2, 4, 6]:
		c_adiag.cells[idx] = 5
	var res_adiag := Scorer.evaluate(c_adiag)
	assert_eq(res_adiag["major_patterns"].size(), 1)
	assert_eq(res_adiag["major_patterns"][0]["type"], "diagonal")
	assert_eq(res_adiag["major_patterns"][0]["extra_count"], 1)
	assert_eq(res_adiag["major_patterns"][0]["chips"], 20)
	assert_eq(res_adiag["major_patterns"][0]["mult"], 1.1)
	assert_eq(res_adiag["total_mult"], 2.1)
	assert_eq(res_adiag["total_score"], 42)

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

	# 5 cells forming Cross '+' on F [1, 3, 4, 5, 7] (color 2, no extra color 2 on F) -> Cross (40 chips, +1.5 mult = x2.5 -> 100)
	var c_cross := c.clone()
	c_cross.cells[f_base + 2] = 0 # replace original 2 at F[2] so only the 5 cross cells are color 2
	for idx in [1, 3, 4, 5, 7]:
		c_cross.cells[f_base + idx] = 2
	var res_cross := Scorer.evaluate(c_cross)
	assert_eq(res_cross["major_patterns"].size(), 1)
	assert_eq(res_cross["major_patterns"][0]["type"], "cross")
	assert_eq(res_cross["major_patterns"][0]["chips"], 40)
	assert_eq(res_cross["major_patterns"][0]["mult"], 1.5)
	assert_eq(res_cross["single_cells"].size(), 0)
	assert_eq(res_cross["covered_cell_count"], 5)
	assert_eq(res_cross["total_chips"], 40)
	assert_eq(res_cross["total_mult"], 2.5)
	assert_eq(res_cross["total_score"], 100)

	# Cross + 1 extra corner cell [0] (6 cells total, non-2x3) -> 45 chips, +1.6 mult = x2.6 -> 117
	var c_cross6 := c_cross.clone()
	c_cross6.cells[f_base + 0] = 2
	var res_cross6 := Scorer.evaluate(c_cross6)
	assert_eq(res_cross6["major_patterns"].size(), 1)
	assert_eq(res_cross6["major_patterns"][0]["type"], "cross")
	assert_eq(res_cross6["major_patterns"][0]["extra_count"], 1)
	assert_eq(res_cross6["major_patterns"][0]["chips"], 45)
	assert_eq(res_cross6["major_patterns"][0]["mult"], 1.6)
	assert_eq(res_cross6["total_mult"], 2.6)
	assert_eq(res_cross6["total_score"], 117)

	# Ring on F: all 8 perimeter cells [0,1,2,3,5,6,7,8] = color 4, center [4] = color 3 -> 90 chips, +4.0 mult = x5.0 -> 450
	var c_ring := c.clone()
	for idx in [0, 1, 2, 3, 5, 6, 7, 8]:
		c_ring.cells[f_base + idx] = 4
	c_ring.cells[f_base + 4] = 3
	var res_ring := Scorer.evaluate(c_ring)
	assert_eq(res_ring["major_patterns"].size(), 1)
	assert_eq(res_ring["major_patterns"][0]["type"], "ring")
	assert_eq(res_ring["major_patterns"][0]["chips"], 90)
	assert_eq(res_ring["major_patterns"][0]["mult"], 4.0)
	assert_eq(res_ring["covered_cell_count"], 8)
	assert_eq(res_ring["total_chips"], 90)
	assert_eq(res_ring["total_mult"], 5.0)
	assert_eq(res_ring["total_score"], 450)

	# Pigment & Polish upgrade bonuses apply cleanly to Ring, Cross, and Diagonal
	var rm_upg := RunManager.new()
	rm_upg.upgrade_color(RunManager.COLOR_GREEN) # color 4 lvl 2 (+10 chips, +0.2x)
	rm_upg.upgrade_face(RunManager.COLOR_RED)    # face center 3 lvl 2 (+15 chips, +0.3x)
	var res_ring_upg := Scorer.evaluate(c_ring, rm_upg) # green ring on red center -> +25 chips, +0.5x
	assert_eq(res_ring_upg["major_patterns"][0]["chips"], 115)
	assert_eq(res_ring_upg["major_patterns"][0]["mult"], 4.5)
	assert_eq(res_ring_upg["total_mult"], 5.5)

	rm_upg.upgrade_color(RunManager.COLOR_ORANGE) # color 2 lvl 2 (+10, +0.2x)
	rm_upg.upgrade_face(RunManager.COLOR_ORANGE)  # face center 2 lvl 2 (+15, +0.3x)
	var res_cross_upg := Scorer.evaluate(c_cross, rm_upg) # cross color 2 on center 2 -> +25 chips, +0.5x
	assert_eq(res_cross_upg["major_patterns"][0]["chips"], 65)
	assert_eq(res_cross_upg["major_patterns"][0]["mult"], 2.0)
	assert_eq(res_cross_upg["total_mult"], 3.0)

	var res_diag_upg := Scorer.evaluate(c_diag, rm_upg) # green diag (lvl 2: +10, +0.2x) on green center (lvl 1)
	assert_eq(res_diag_upg["major_patterns"][0]["chips"], 25)
	assert_eq(res_diag_upg["major_patterns"][0]["mult"], 1.2)
	assert_eq(res_diag_upg["total_mult"], 2.2)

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
	assert_eq(sm.turn_speed, 0.35)
	assert_eq(sm.tension_preset, 0) # Tight screws default
	assert_eq(sm.drag_threshold, 45.0)
	assert_eq(sm.pixelation_scale, 1.0)
	assert_eq(sm.screen_shake_scale, 1.5)
	assert_true(sm.vignette_enabled)
	assert_false(sm_script.DEV_MODE_DEFAULT)
	assert_false(sm.dev_mode_enabled)
	assert_eq(sm.get_tween_transition(), Tween.TRANS_QUAD)
	assert_true(sm.get_drag_sensitivity() < 1.0)

	sm.set_tension_preset(1)
	assert_eq(sm.tension_stiffness, 0.5)
	assert_eq(sm.get_tween_transition(), Tween.TRANS_BACK)

	sm.set_tension_preset(2)
	assert_eq(sm.tension_stiffness, 0.0)
	assert_eq(sm.get_tween_transition(), Tween.TRANS_ELASTIC)
	assert_gt(sm.get_drag_sensitivity(), 1.0)

	sm.set_turn_speed(0.01)
	assert_eq(sm.turn_speed, 0.12)
	sm.set_turn_speed(0.99)
	assert_eq(sm.turn_speed, 0.55)

	sm.set_drag_threshold(10.0)
	assert_eq(sm.drag_threshold, 25.0)
	sm.set_drag_threshold(90.0)
	assert_eq(sm.drag_threshold, 65.0)

	sm.set_pixelation_scale(0.05)
	assert_eq(sm.pixelation_scale, 0.25)
	sm.set_pixelation_scale(2.0)
	assert_eq(sm.pixelation_scale, 1.0)

	sm.set_vignette_enabled(false)
	assert_false(sm.vignette_enabled)
	sm.set_dev_mode_enabled(true)
	assert_true(sm.dev_mode_enabled)
	var sm_reloaded: Node = track(sm_script.new())
	sm_reloaded.load_settings()
	assert_true(sm_reloaded.dev_mode_enabled)
	sm.reset_defaults()
	assert_true(sm.vignette_enabled)
	assert_false(sm.dev_mode_enabled)

	# Verify SettingsMenu hides/shows DevCatalogSection according to SettingsManager
	var settings_scene: PackedScene = load("res://scenes/settings_menu.tscn")
	assert_true(settings_scene != null)
	var tree := Engine.get_main_loop() as SceneTree
	if settings_scene and tree and tree.root.has_node("SettingsManager"):
		var sm_global: Node = tree.root.get_node("SettingsManager")
		sm_global.set_dev_mode_enabled(false)
		var menu: Control = track(settings_scene.instantiate())
		tree.root.add_child(menu)
		menu._sync_from_manager()
		assert_false(menu._dev_catalog_section.visible)
		assert_eq(menu.dev_toggle_btn.text, "Выкл")
		sm_global.set_dev_mode_enabled(true)
		menu._sync_from_manager()
		assert_true(menu._dev_catalog_section.visible)
		assert_eq(menu.dev_toggle_btn.text, "Вкл")
		sm_global.set_dev_mode_enabled(false)

	sm.set_screen_shake_scale(-0.5)
	assert_eq(sm.screen_shake_scale, 0.0)
	sm.set_screen_shake_scale(4.0)
	assert_eq(sm.screen_shake_scale, 2.5)

	# Restore clean defaults after test
	sm.reset_defaults()
	assert_eq(sm.turn_speed, 0.35)
	assert_eq(sm.tension_preset, 0)
	assert_eq(sm.drag_threshold, 45.0)
	assert_eq(sm.pixelation_scale, 1.0)
	assert_eq(sm.screen_shake_scale, 1.5)
	assert_false(sm.dev_mode_enabled)


func test_settings_manager_resolution() -> void:
	var sm_script := load("res://scripts/core/settings_manager.gd")
	var full_hd := Vector2i(1920, 1080)
	assert_eq(sm_script.RESOLUTION_DEFAULT, full_hd)
	assert_true(sm_script.RESOLUTIONS.has(full_hd))
	for res: Vector2i in sm_script.RESOLUTIONS:
		assert_true(res.x <= full_hd.x and res.y <= full_hd.y, "%s must not exceed Full HD" % res)

	var sm: Node = track(sm_script.new())
	sm.reset_defaults()
	assert_eq(sm.resolution, full_hd)

	# The choice survives a restart
	sm.set_resolution(Vector2i(1280, 720))
	assert_eq(sm.resolution, Vector2i(1280, 720))
	var sm_reloaded: Node = track(sm_script.new())
	sm_reloaded.load_settings()
	assert_eq(sm_reloaded.resolution, Vector2i(1280, 720))

	# Unsupported values fall back to Full HD
	sm.set_resolution(Vector2i(3840, 2160))
	assert_eq(sm.resolution, full_hd)

	# Settings files saved before this option existed keep their other values
	var cfg := ConfigFile.new()
	cfg.set_value(sm_script.SECTION, "config_version", sm_script.CONFIG_VERSION)
	cfg.set_value(sm_script.SECTION, "turn_speed", 0.2)
	cfg.save(sm_script.SETTINGS_PATH)
	sm.load_settings()
	assert_eq(sm.resolution, full_hd)
	assert_eq(sm.turn_speed, 0.2)

	# The menu offers every resolution and its buttons change the setting
	var tree := Engine.get_main_loop() as SceneTree
	if tree and tree.root.has_node("SettingsManager"):
		var sm_global: Node = tree.root.get_node("SettingsManager")
		var menu: Control = track((load("res://scenes/settings_menu.tscn") as PackedScene).instantiate())
		tree.root.add_child(menu)
		assert_eq(menu.resolution_row.get_child_count(), sm_script.RESOLUTIONS.size())
		(menu.resolution_row.get_child(0) as Button).pressed.emit()
		assert_eq(sm_global.resolution, sm_script.RESOLUTIONS[0])
		sm_global.reset_defaults()

	sm.reset_defaults()


func test_boss_avatar_panel_hp_follows_score() -> void:
	if Engine.is_editor_hint():
		skip("UI scripts are not @tool, run this suite from a running scene")
		return
	var tree := Engine.get_main_loop() as SceneTree
	var panel: Control = track((load("res://scenes/boss_avatar_panel.tscn") as PackedScene).instantiate())
	tree.root.add_child(panel)
	var rm := RunManager.new()

	# Regular levels have no boss on screen
	panel.update_from_run(rm, 0, 150)
	assert_false(panel.visible)

	# Stage boss: name, modifier and full HP equal to the level target
	rm.current_stage = 2
	rm.current_level_in_stage = RunManager.LEVELS_PER_STAGE
	rm.set_stage_modifier_for_test(2, RunManager.MOD_MONOCHROME)
	panel.update_from_run(rm, 0, 1000)
	assert_true(panel.visible)
	assert_eq(panel.name_label.text, "Мышь")
	assert_contains(panel.modifier_label.text, "Монохром")
	assert_eq(panel.hp_label.text, "HP: 1000 / 1000")
	assert_false(panel.phase_marks.visible)

	# Scoring drains the bar smoothly instead of jumping
	panel.set_score(400, 1000)
	assert_eq(panel.hp_bar.value, 1000.0)
	panel._hp_tween.custom_step(10.0)
	assert_eq(panel.hp_bar.value, 600.0)
	assert_eq(panel.hp_label.text, "HP: 600 / 1000")

	# Overkill never goes below zero
	panel.set_score(1700, 1000)
	panel._hp_tween.custom_step(10.0)
	assert_eq(panel.hp_label.text, "HP: 0 / 1000")

	# The next boss starts at full HP straight away
	panel.update_from_run(rm, 0, 2000)
	assert_eq(panel.hp_label.text, "HP: 2000 / 2000")


func test_boss_mood_follows_hp_and_moves() -> void:
	if Engine.is_editor_hint():
		skip("UI scripts are not @tool, run this suite from a running scene")
		return
	var tree := Engine.get_main_loop() as SceneTree
	var panel: Control = track((load("res://scenes/boss_avatar_panel.tscn") as PackedScene).instantiate())
	tree.root.add_child(panel)
	var rm := RunManager.new()
	rm.current_level_in_stage = RunManager.LEVELS_PER_STAGE
	for stage in range(1, RunManager.MAX_MAIN_STAGE):
		rm.current_stage = stage
		var target := 900 + stage
		panel.update_from_run(rm, 0, target)
		assert_eq(panel._actor.mood, BossActor.Mood.CALM)

		# Less than a third of the bar is lost, then exactly a third
		panel.set_score(299, target)
		assert_eq(panel._actor.mood, BossActor.Mood.CALM)
		panel.set_score(ceili(target / 3.0), target)
		assert_eq(panel._actor.mood, BossActor.Mood.ANGRY)

		# Out of moves: the boss laughs, a new attempt calms it down
		panel.gloat()
		assert_eq(panel._actor.mood, BossActor.Mood.LAUGHING)
		panel.update_from_run(rm, 0, target)
		assert_eq(panel._actor.mood, BossActor.Mood.CALM)

		# Less than a third is left
		panel.set_score(ceili(target * 2 / 3.0) + 1, target)
		assert_eq(panel._actor.mood, BossActor.Mood.SAD)

		# A beaten boss does not laugh
		panel.set_score(target, target)
		panel.gloat()
		assert_true(panel._actor.is_defeated)
		assert_eq(panel._actor.mood, BossActor.Mood.CALM)


func test_boss_avatar_panel_final_boss_phases() -> void:
	if Engine.is_editor_hint():
		skip("UI scripts are not @tool, run this suite from a running scene")
		return
	var tree := Engine.get_main_loop() as SceneTree
	var panel: Control = track((load("res://scenes/boss_avatar_panel.tscn") as PackedScene).instantiate())
	tree.root.add_child(panel)
	var rm := RunManager.new()
	rm.current_stage = RunManager.MAX_MAIN_STAGE
	rm.current_level_in_stage = RunManager.LEVELS_PER_STAGE

	panel.update_from_run(rm, 0, 1000)
	assert_eq(panel.name_label.text, "Великий Скрамбл — Фаза 1/3")
	assert_contains(panel.modifier_label.text, "Заклинивание")
	assert_true(panel.phase_marks.visible)
	assert_eq(panel.phase_marks.get_child_count(), 2)

	# Each mark sits exactly where the HP edge is when that phase starts
	for i in range(2):
		var mark := panel.phase_marks.get_child(i) as Control
		var hp_ratio := mark.anchor_left
		assert_eq(rm.compute_final_boss_phase(roundi((1.0 - hp_ratio) * 1000.0) - 1, 1000), i + 1)
		assert_eq(rm.compute_final_boss_phase(roundi((1.0 - hp_ratio) * 1000.0), 1000), i + 2)

	rm.update_final_boss_phase(700, 1000)
	panel.update_from_run(rm, 700, 1000)
	assert_eq(panel.name_label.text, "Великий Скрамбл — Фаза 3/3")
	assert_contains(panel.modifier_label.text, "Слепая зона")


func test_paper_fold_collapses_to_title_and_back() -> void:
	if Engine.is_editor_hint():
		skip("UI scripts are not @tool, run this suite from a running scene")
		return
	var tree := Engine.get_main_loop() as SceneTree
	var panel: PanelContainer = track(PanelContainer.new())
	panel.custom_minimum_size = Vector2(250, 0)
	var list := VBoxContainer.new()
	var title := Label.new()
	title.text = "КОМБИНАЦИИ"
	var body := Label.new()
	body.text = "1\n2\n3\n4\n5"
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 12)
	panel.add_child(pad)
	pad.add_child(list)
	list.add_child(title)
	list.add_child(body)
	tree.root.add_child(panel)
	var skin := CrumpledPaper.new()
	var fold: Node = load("res://scripts/ui/paper_fold.gd").new(panel, title, -2.0, skin)
	panel.add_child(fold)
	panel.reset_size()
	var open_size := panel.size
	assert_false(fold.button.is_folded)
	assert_eq(fold.button.tooltip_text, "Свернуть")

	fold.button.pressed.emit()
	fold._tween.custom_step(10.0)
	assert_true(fold.is_folded and skin.is_folded)
	assert_false(body.visible)
	assert_true(fold.button.is_folded and fold.button.is_visible_in_tree(), "The tab must keep its button")
	assert_eq(fold.button.tooltip_text, "Развернуть")
	assert_true(panel.size.x < open_size.x and panel.size.y < open_size.y, "Folded card must free space")

	# An impatient double click on the tab must not add its margins twice
	fold.toggle()
	fold.toggle()
	fold._tween.custom_step(10.0)
	assert_true(fold.is_folded)

	fold.toggle()
	fold._tween.custom_step(10.0)
	assert_false(fold.is_folded)
	assert_true(body.visible)
	assert_eq(panel.size, open_size)
	assert_false(skin.is_folded)
	assert_eq(skin.squeeze, 0.0)
	assert_eq(pad.get_theme_constant("margin_left"), 12)
	assert_eq(panel.scale, Vector2.ONE)
	assert_eq(panel.rotation, 0.0)
	assert_eq(panel.modulate.a, 1.0)


func test_wanted_posters_make_room_for_a_boss() -> void:
	var posters: WantedPosters = track(WantedPosters.new())
	var rm := RunManager.new()
	for id: String in RunManager.BOSS_ROSTER:
		assert_true(load("res://art/posters/%s.svg" % id) != null)
	rm.current_stage = 2
	posters.show_run(rm)
	assert_eq(posters._textures.size(), RunManager.MAX_MAIN_STAGE)
	posters.make_room_for(20)
	var full := posters.custom_minimum_size.y
	rm.current_level_in_stage = 4
	posters.show_run(rm)
	posters.make_room_for(4)
	assert_true(posters.custom_minimum_size.y > 0.0 and posters.custom_minimum_size.y < full)
	posters.make_room_for(20)
	assert_eq(posters.custom_minimum_size.y, 0.0)
	posters.show_run(rm)
	assert_eq(posters.custom_minimum_size.y, 0.0, "A refresh must keep the room for a long note")


func test_chapter_keeps_its_order_and_endless_mode_shuffles() -> void:
	var rng := RandomNumberGenerator.new()
	var rm := RunManager.new()
	var finals := RunManager.get_final_bosses()
	var orders := {}
	for seed_nr in range(20):
		rng.seed = 400 + seed_nr
		rm.reset_run(rng)
		for stage in range(1, 8):
			assert_eq(rm.get_stage_boss_id(stage), RunManager.CHAPTERS[0][stage - 1])
		rm.enter_endless_mode()
		var met: Array[String] = []
		for stage in range(8, 8 + 3 * 7):
			var id := rm.get_stage_boss_id(stage)
			if stage % 7 == 0:
				assert_true(id in finals, "Every seventh boss is a final one")
			else:
				assert_false(id in finals)
				met.append(id)
			var own := String(RunManager.BOSS_ROSTER[id].get("modifier", ""))
			if own != "":
				assert_eq(rm.get_stage_modifier_id(stage), own)
			else:
				assert_true(rm.get_stage_modifier_id(stage) in RunManager.ALL_BOSS_MODIFIERS)
		var ordinary := RunManager.BOSS_ROSTER.size() - finals.size()
		var first_round := {}
		for id in met.slice(0, ordinary):
			first_round[id] = true
		assert_eq(first_round.size(), ordinary, "Nobody comes twice before everybody has come")
		orders[" ".join(met)] = true
	assert_true(orders.size() > 15, "The order must differ from run to run")


func test_clock_frost_and_armour() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# Armour: a weak move does nothing, a strong one works in full
	var rm := _boss_fight("black_knight", 6)
	var weak := {"total_chips": 99, "total_mult": 1.0, "total_score": 99}
	BossTricks.apply_to_score(weak, rm, 1000)
	assert_eq(weak["total_score"], 0)
	assert_eq(weak["blocked_score"], 99)
	var strong := {"total_chips": 100, "total_mult": 1.0, "total_score": 100}
	BossTricks.apply_to_score(strong, rm, 1000)
	assert_eq(strong["total_score"], 100)
	assert_eq(BossTricks.armor_of(1001), 101)

	# Frost: one more layer after every move; the ice blocks its own layer only and turns with the cube
	rm = _boss_fight("ice_queen", 6)
	var cube := CubeLogic.new()
	BossTricks.begin_level(cube, rm, rng)
	for count in range(1, 5):
		var trick := BossTricks.after_move(cube, rm, rng, {})
		assert_eq(trick["kind"], "frost")
		assert_eq(cube.frozen_layers.count(true), count)
		assert_true(cube.is_layer_move_blocked(trick["frozen"]))
	cube.clear_ice()
	cube.frozen_layers[CubeLogic.Face.F] = true
	assert_true(cube.is_layer_move_blocked(CubeLogic.Face.F))
	assert_false(cube.is_layer_move_blocked(CubeLogic.Face.U))
	assert_false(cube.is_slice_move_blocked(CubeLogic.Slice.S))
	assert_true(cube.clone().frozen_layers[CubeLogic.Face.F])
	cube.rotate_cube_x(true)
	assert_true(cube.frozen_layers[CubeLogic.Face.U] and not cube.frozen_layers[CubeLogic.Face.F])
	# A line across the frozen layer breaks it, a line elsewhere does not
	cube.clear_ice()
	cube.frozen_layers[CubeLogic.Face.L] = true
	var elsewhere := {"major_patterns": [{"face": CubeLogic.Face.R, "cells": [0, 1, 2]}]}
	assert_true((BossTricks.after_move(cube, rm, rng, elsewhere)["thawed"] as Array).is_empty())
	assert_true(cube.frozen_layers[CubeLogic.Face.L])
	var across := {"major_patterns": [{"face": CubeLogic.Face.U, "cells": [3, 4, 5]}]}
	var broken := BossTricks.after_move(cube, rm, rng, across)
	assert_true(CubeLogic.Face.L in broken["thawed"])
	assert_false(cube.frozen_layers[CubeLogic.Face.L])
	BossTricks.begin_level(cube, rm, rng)
	assert_eq(cube.frozen_layers.count(true), 0)


func _boss_fight(boss_id: String, stage: int) -> RunManager:
	var rm := RunManager.new()
	rm.set_stage_boss_for_test(stage, boss_id)
	rm.current_stage = stage
	rm.current_level_in_stage = 4
	return rm


func test_raccoon_steals_every_second_move_and_gives_back() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rm := _boss_fight("raccoon", 2)
	var cube := CubeLogic.new()
	cube.set_cell_sticker(CubeLogic.Face.F, 3, StickerManager.make_sticker_item("rook"))
	rm.coins = 7
	BossTricks.begin_level(cube, rm, rng)
	assert_true(BossTricks.after_move(cube, rm, rng).is_empty())
	assert_eq(BossTricks.after_move(cube, rm, rng)["kind"], "steal")
	assert_false(cube.has_any_cell_sticker())
	assert_true(BossTricks.after_move(cube, rm, rng).is_empty())
	assert_eq(BossTricks.after_move(cube, rm, rng)["kind"], "steal_coin")
	assert_eq(rm.coins, 6)
	# His place is taken by another sticker, so the stolen one goes next to it
	cube.set_cell_sticker(CubeLogic.Face.F, 3, StickerManager.make_sticker_item("bishop"))
	assert_eq(BossTricks.give_back(cube, rm), 2)
	assert_eq(rm.coins, 7)
	assert_eq(String(cube.get_cell_sticker(CubeLogic.Face.F, 3)["id"]), "bishop")
	assert_eq(String(cube.get_cell_sticker(CubeLogic.Face.F, 4)["id"]), "rook")
	assert_eq(BossTricks.give_back(cube, rm), 0)
	# A thief has nothing to take from a poor player
	rm.coins = 0
	BossTricks.begin_level(cube, rm, rng)
	BossTricks.after_move(CubeLogic.new(), rm, rng)
	assert_true(BossTricks.after_move(CubeLogic.new(), rm, rng).is_empty())


func test_imp_deal_gets_worse_in_three_phases() -> void:
	var rm := _boss_fight("imp", 3)
	var cube := CubeLogic.new()
	var rng := RandomNumberGenerator.new()
	BossTricks.begin_level(cube, rm, rng)
	cube.set_cell_sticker(CubeLogic.Face.F, 3, StickerManager.make_sticker_item("rook"))
	rm.coins = 5
	for step: Array in [[0.0, 450, false], [0.34, 300, true], [0.67, 150, false]]:
		rm.boss_progress = step[0]
		var eval := {"total_chips": 100, "total_mult": 3.0, "total_score": 300}
		BossTricks.apply_to_score(eval, rm)
		assert_eq(eval["total_score"], step[1])
		assert_eq(BossTricks.after_move(cube, rm, rng).get("kind", "") == "burn", step[2])
	# Only stickers burn, and they come back
	rm.boss_progress = 0.5
	assert_true(BossTricks.after_move(cube, rm, rng).is_empty())
	assert_eq(rm.coins, 5)
	assert_eq(BossTricks.give_back(cube, rm), 1)
	assert_true(cube.has_cell_sticker(CubeLogic.Face.F, 3))


func test_mummy_wraps_cells_until_their_face_turns() -> void:
	var rm := _boss_fight("mummy", 3)
	var cube := CubeLogic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	BossTricks.begin_level(cube, rm, rng)
	assert_eq(cube.wrapped_cells.count(true), 1)
	for move in range(9):
		BossTricks.after_move(cube, rm, rng)
	assert_eq(cube.wrapped_cells.count(true), BossTricks.MAX_WRAPS)
	cube.clear_wraps()
	var full := int(Scorer.evaluate(cube, rm)["total_score"])
	cube.wrapped_cells[CubeLogic.Face.F * 9] = true
	assert_true(int(Scorer.evaluate(cube, rm)["total_score"]) < full)
	assert_true(cube.clone().wrapped_cells[CubeLogic.Face.F * 9])
	# It travels with its cell and falls off only when its own face turns
	cube.rotate_layer(CubeLogic.Face.U, true)
	assert_eq(cube.wrapped_cells.count(true), 1)
	assert_true(cube.wrapped_cells[CubeLogic.Face.L * 9])
	assert_eq(BossTricks.unwrap(cube, CubeLogic.Face.F), 0)
	assert_eq(BossTricks.unwrap(cube, CubeLogic.Face.L), 1)
	assert_eq(cube.wrapped_cells.count(true), 0)
	for turn in range(4):
		cube.wrapped_cells[turn * 11] = true
	for turn in range(4):
		cube.rotate_cube_x(true)
		cube.rotate_slice(CubeLogic.Slice.E, true)
	assert_eq(cube.wrapped_cells.count(true), 4)


func test_scarecrow_crows_mute_cells_and_fly() -> void:
	var rm := _boss_fight("scarecrow", 3)
	var cube := CubeLogic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	BossTricks.begin_level(cube, rm, rng)
	assert_eq(rm.crow_cells.size(), 3)
	for p: Dictionary in Scorer.evaluate(cube, rm)["patterns"]:
		assert_true(p["type"] != "full_face", "A crow sits on every visible face")
		for i: int in p["cells"]:
			assert_false(Vector2i(int(p["face"]), i) in rm.crow_cells)
	var spot := rm.crow_cells[0]
	cube.set_cell_sticker(spot.x, spot.y, StickerManager.make_sticker_item("rook"))
	assert_true((Scorer.evaluate(cube, rm)["sticker_bonuses"] as Array).is_empty())
	var before := rm.crow_cells.duplicate()
	assert_eq(BossTricks.after_move(cube, rm, rng)["kind"], "crows")
	assert_true(rm.crow_cells != before)


func test_gorgon_halves_the_face_she_looks_at() -> void:
	var rm := _boss_fight("gorgon", 3)
	var cube := CubeLogic.new()
	var rng := RandomNumberGenerator.new()
	BossTricks.begin_level(cube, rm, rng)
	for move in range(6):
		var face := rm.gazed_face
		assert_true(face in CubeLogic.VISIBLE_FACES)
		var eval := Scorer.evaluate(cube, rm)
		BossTricks.apply_to_score(eval, rm)
		assert_eq(eval["total_chips"], 375) # 150 + 150 + 75
		assert_eq(eval["total_mult"], 18.5) # 1 + 7 + 7 + 3.5
		assert_eq(eval["total_score"], roundi(375 * 18.5))
		assert_eq(BossTricks.after_move(cube, rm, rng)["kind"], "gaze")
		assert_true(rm.gazed_face != face)


func test_jester_turns_every_second_move_round() -> void:
	var rm := _boss_fight("jester", 3)
	var cube := CubeLogic.new()
	BossTricks.begin_level(cube, rm, RandomNumberGenerator.new())
	var seen: Array[bool] = []
	for move in range(4):
		seen.append(BossTricks.is_mirror_turn(rm))
		BossTricks.after_move(cube, rm, RandomNumberGenerator.new())
	assert_eq(seen, [false, true, false, true] as Array[bool])


func test_mermaid_sings_only_what_one_turn_can_make() -> void:
	var rm := _boss_fight("mermaid", 3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for round_number in range(8):
		var cube := CubeLogic.new()
		cube.scramble(12, rng)
		BossTricks.begin_level(cube, rm, rng)
		var answers := 0
		var wrong := 0
		for face in range(6):
			for clockwise: bool in [true, false]:
				var trial := cube.clone()
				trial.rotate_layer(face, clockwise)
				var eval := Scorer.evaluate(trial, rm)
				var mult: float = eval["total_mult"]
				var is_sung: bool = (eval["major_patterns"] as Array).any(func(p: Dictionary) -> bool: return p["type"] == rm.song)
				BossTricks.apply_to_score(eval, rm)
				if int(eval["total_chips"]) > 0:
					assert_eq(eval["total_mult"], Scorer._round_tenth(mult * (1.5 if is_sung else 0.5)))
				answers += int(is_sung)
				wrong += int(not is_sung)
		assert_true(BossTricks.SONG_NAMES.has(rm.song))
		assert_true(answers + wrong == 12)


func test_archangel_heals_from_weak_moves() -> void:
	var rm := _boss_fight("archangel", 3)
	BossTricks.begin_level(CubeLogic.new(), rm, RandomNumberGenerator.new())
	for step: Array in [[0.0, 60], [0.34, 90], [0.7, 120]]:
		rm.boss_progress = step[0]
		assert_eq(BossTricks.bar_of(rm.boss_progress, 1000), step[1])
		var weak := {"total_chips": 1, "total_mult": 1.0, "total_score": int(step[1]) - 1}
		BossTricks.apply_to_score(weak, rm, 1000)
		assert_eq(weak["total_score"], 0)
		assert_eq(weak["healed"], int(step[1]) - 1)
		var strong := {"total_chips": 1, "total_mult": 1.0, "total_score": int(step[1])}
		BossTricks.apply_to_score(strong, rm, 1000)
		assert_eq(strong["total_score"], step[1])
		assert_false(strong.has("healed"))
	var empty := {"total_chips": 0, "total_mult": 1.0, "total_score": 0}
	BossTricks.apply_to_score(empty, rm, 1000)
	assert_false(empty.has("healed"))


func test_werewolf_eats_the_best_combination() -> void:
	var rm := _boss_fight("werewolf", 4)
	var cube := CubeLogic.new() # three full faces
	BossTricks.begin_level(cube, rm, RandomNumberGenerator.new())
	var before := Scorer.evaluate(cube, rm)
	var calm := Scorer.evaluate(cube, rm)
	BossTricks.apply_to_score(calm, rm)
	assert_eq(calm["total_score"], before["total_score"])
	rm.boss_turn = 1
	var moon := Scorer.evaluate(cube, rm)
	BossTricks.apply_to_score(moon, rm)
	assert_eq((moon["major_patterns"] as Array).size(), (before["major_patterns"] as Array).size() - 1)
	assert_eq(moon["total_chips"], int(before["total_chips"]) - int(moon["devoured"]["chips"]))
	assert_eq(moon["total_score"], int(round(float(moon["total_chips"]) * float(moon["total_mult"]))))
	assert_false((moon["highlighted_by_face"] as Dictionary).has(int(moon["devoured"]["face"])))
	# Nothing to eat: nothing happens
	var empty := {"patterns": [], "major_patterns": [], "pair_patterns": [], "total_chips": 0, "total_mult": 1.0, "total_score": 0}
	BossTricks.apply_to_score(empty, rm)
	assert_false(empty.has("devoured"))


func test_magician_swaps_the_marked_cells() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var rm := _boss_fight("magician", 3)
	var cube := CubeLogic.new()
	cube.scramble(20, rng)
	BossTricks.begin_level(cube, rm, rng)
	for round_nr in range(20):
		var plan := rm.swap_plan.duplicate(true)
		assert_eq(plan.size(), 2)
		assert_ne(plan[0]["face"], plan[1]["face"])
		var before := cube.clone()
		assert_eq(BossTricks.after_move(cube, rm, rng)["kind"], "swap")
		for pair: Dictionary in plan:
			assert_true(int(pair["a"]) != 4 and int(pair["b"]) != 4, "The centre names the face")
			assert_eq(cube.get_cell(pair["face"], pair["a"]), before.get_cell(pair["face"], pair["b"]))
			assert_eq(cube.get_cell(pair["face"], pair["b"]), before.get_cell(pair["face"], pair["a"]))


func test_vampiress_drinks_a_new_colour_every_two_moves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var rm := _boss_fight("vampiress", 4)
	var cube := CubeLogic.new()
	BossTricks.begin_level(cube, rm, rng)
	var colour := rm.get_debuffed_color()
	assert_true(colour in RunManager.COLOR_ORDER)
	for round_nr in range(6):
		assert_true(BossTricks.after_move(cube, rm, rng).is_empty())
		assert_eq(rm.get_debuffed_color(), colour)
		assert_eq(BossTricks.after_move(cube, rm, rng)["kind"], "drain")
		assert_ne(rm.get_debuffed_color(), colour)
		colour = rm.get_debuffed_color()
	rm.current_level_in_stage = 1
	assert_eq(rm.get_debuffed_color(), -1)


func test_run_manager_progression_and_endless() -> void:
	var rm := RunManager.new()
	assert_eq(rm.current_stage, 1)
	assert_eq(rm.current_level_in_stage, 1)
	assert_false(rm.is_endless_mode)
	assert_eq(rm.get_stage_header_text(), "ЭТАП 1 / 7")
	assert_eq(rm.get_hud_level_text(), "Ребро I")

	# Sawtooth curve: Stage 1 stays 150 -> 150, 220, 290, 400; Stage 2+ boosted ~+30% -> 390, 570, 760, 1030
	rm.set_stage_modifier_for_test(1, RunManager.MOD_PERFECTIONISM)
	rm.set_stage_modifier_for_test(2, RunManager.MOD_JAMMED)
	assert_eq(rm.get_stage_base_target(1), 150)
	assert_eq(rm.get_target_score(1, 1), 150)
	assert_eq(rm.get_target_score(1, 2), 220)
	assert_eq(rm.get_target_score(1, 3), 290)
	assert_eq(rm.get_target_score(1, 4), 400)
	assert_eq(rm.get_stage_base_target(2), 390)
	assert_eq(rm.get_target_score(2, 1), 390)
	assert_eq(rm.get_target_score(2, 2), 570)
	assert_eq(rm.get_target_score(2, 3), 760)
	assert_eq(rm.get_target_score(2, 4), 1030)

	# Hidden boss preview before reaching Stage 7 boss
	assert_eq(rm.get_stage_boss_preview_name(7), "Скрытый босс ???")

	# Advance 1 stage (4 levels) -> Stage 2 Level 1
	assert_false(rm.advance_level())
	assert_eq(rm.get_level_name(), "Ребро II")
	assert_false(rm.advance_level())
	assert_eq(rm.get_level_name(), "Ребро III")
	assert_false(rm.advance_level())
	assert_true(rm.is_boss_level())
	assert_eq(rm.get_level_name(), "Босс: Скелет")
	assert_eq(rm.get_hud_level_text(), "БОСС: Скелет")
	assert_true(rm.advance_level())
	assert_eq(rm.current_stage, 2)
	assert_eq(rm.current_level_in_stage, 1)
	assert_eq(rm.get_boss_info()["name"], "Мышь")

	# Verify all 7 bosses metadata & Stage 7 reveal on boss fight
	var expected_colors := ["#F5F5F5", "#FFD600", "#00E676", "#2979FF", "#FF9100", "#FF1744", "#7C4DFF"]
	for s in range(1, 8):
		var b := rm.get_boss_info(s)
		assert_eq(b["color"], Color(expected_colors[s - 1]))
		if s < 7:
			assert_ne(String(b["modifier_id"]), "")
		else:
			assert_eq(String(b["modifier_id"]), "")
			assert_true(String(b["effect_text"]).contains("3 фазы"))

	while rm.current_stage < 7 or rm.current_level_in_stage < 4:
		if rm.current_stage == 7 and rm.current_level_in_stage < 4:
			assert_eq(rm.get_stage_boss_preview_name(7), "Скрытый босс ???")
			assert_false(rm.is_main_run_final_boss())
		rm.advance_level()

	assert_true(rm.is_main_run_final_boss())
	assert_eq(rm.get_stage_boss_preview_name(7), RunManager.FINAL_BOSS_NAME)

	# Coins (starting 4), clear rewards (3 normal / 5 boss + floor(unused_moves/2) + interest max 3 at 18+), progressive reroll, & best turn score
	assert_eq(rm.coins, 4)
	var rew := rm.award_level_clear_rewards(2) # Boss level (stage 7, lvl 4): base 5 + moves floor(2/2)=1 + interest(4/6)=0 -> +6 (coins=10)
	assert_eq(rew["base"], 5)
	assert_eq(rew["moves"], 1)
	assert_eq(rew["interest"], 0)
	assert_eq(rew["total"], 6)
	assert_eq(rm.coins, 10)
	# Interest cap at +3 when wallet >= 18; 3 unused moves -> floor(3/2) = 1
	rm.coins = 25
	rm.current_level_in_stage = 1
	var rew_edge := rm.award_level_clear_rewards(3) # Normal level: base 3 + moves 1 + interest 3 = +7
	assert_eq(rew_edge["base"], 3)
	assert_eq(rew_edge["moves"], 1)
	assert_eq(rew_edge["interest"], 3)
	assert_eq(rew_edge["total"], 7)

	# Progressive shop reroll: 1 -> 2 -> 3, resets on advance_level
	rm.coins = 20
	assert_eq(rm.shop_reroll_cost, 1)
	assert_true(rm.consume_shop_reroll())
	assert_eq(rm.coins, 19)
	assert_eq(rm.shop_reroll_cost, 2)
	assert_true(rm.consume_shop_reroll())
	assert_eq(rm.coins, 17)
	assert_eq(rm.shop_reroll_cost, 3)
	rm.advance_level()
	assert_eq(rm.shop_reroll_cost, 1)

	rm.record_turn_score(180)
	rm.record_turn_score(95)
	assert_eq(rm.best_turn_score, 180)

	# Enter Endless Mode -> Stage 8 Edge I with 2.4 scaling & post-Boss-1 boost
	rm.enter_endless_mode()
	assert_true(rm.is_endless_mode)
	assert_eq(rm.current_stage, 8)
	assert_eq(rm.current_level_in_stage, 1)
	assert_eq(rm.get_stage_header_text(), "БЕСКОНЕЧНЫЙ • ЭТАП 8")
	assert_eq(rm.get_stage_base_target(8), int(150.0 * pow(2.4, 7) * RunManager.POST_BOSS1_TARGET_BOOST))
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
	assert_eq(item["rarity"], StickerManager.RARITY_UNCOMMON)
	c.set_cell_sticker(CubeLogic.Face.F, 0, item)
	c.rotate_up(true) # F top [36,37,38] moves to L top [18,19,20]
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 0))
	assert_true(c.has_cell_sticker(CubeLogic.Face.L, 0))
	c.rotate_up(false)
	assert_true(c.has_cell_sticker(CubeLogic.Face.F, 0))

	c.rotate_cube_y(false)
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 0))
	assert_true(c.has_cell_sticker(CubeLogic.Face.R, 0))

	# 2. Rook ("Ладья"): Common, permanent, +10 per cell on 3-cell straight line = +30 chips.
	var rook_item := StickerManager.make_sticker_item(StickerManager.ID_ROOK)
	assert_eq(rook_item["rarity"], StickerManager.RARITY_COMMON)
	assert_true(StickerManager.is_sticker_permanent(rook_item))
	assert_eq(rook_item["cost"], 4)
	var rook_c := _make_no_pattern_cube()
	rook_c.set_cell_sticker(CubeLogic.Face.F, 4, rook_item)
	var ev_rook := Scorer.evaluate(rook_c)
	assert_eq(ev_rook["sticker_bonuses"].size(), 1)
	assert_eq(ev_rook["sticker_bonuses"][0]["chips"], 30)
	assert_eq(ev_rook["total_chips"], 30)
	# Permanent across turns
	StickerManager.tick_turn_end(rook_c)
	assert_true(rook_c.has_cell_sticker(CubeLogic.Face.F, 4))

	# 3. Bishop ("Слон"): Common, permanent, +11 per diagonal cell (+33 via center/corner, +22 via edge).
	var bishop_item := StickerManager.make_sticker_item(StickerManager.ID_BISHOP)
	assert_eq(bishop_item["rarity"], StickerManager.RARITY_COMMON)
	assert_true(StickerManager.is_sticker_permanent(bishop_item))
	var b_center_t := StickerManager.get_bishop_targets(CubeLogic.Face.F, 0)
	assert_eq(b_center_t.size(), 3) # Corner [0] -> main diag [0,4,8]
	var b_edge_t := StickerManager.get_bishop_targets(CubeLogic.Face.F, 1)
	assert_eq(b_edge_t.size(), 2) # Edge [1] -> corner diag [1,3]

	var bishop_c := _make_no_pattern_cube()
	bishop_c.set_cell_sticker(CubeLogic.Face.F, 4, bishop_item)
	assert_eq(Scorer.evaluate(bishop_c)["total_chips"], 33)
	bishop_c.clear_cell_sticker(CubeLogic.Face.F, 4)
	bishop_c.set_cell_sticker(CubeLogic.Face.F, 1, bishop_item)
	assert_eq(Scorer.evaluate(bishop_c)["total_chips"], 22)

	# 4. Lightning ("Молния"): Original 3D opposite-corner diagonal targets + whole-face +135 chips & +1.0x mult,
	#    Uncommon, 3 turns, strips diagonal targets on final discharge (timer == 0). Hidden faces pause timer.
	var center_t := StickerManager.get_lightning_discharge_targets(CubeLogic.Face.F, 4)
	assert_eq(center_t.size(), 2)
	assert_eq(center_t[0]["face"], CubeLogic.Face.F)
	assert_eq(center_t[0]["index"], 0)
	assert_eq(center_t[1]["face"], CubeLogic.Face.F)
	assert_eq(center_t[1]["index"], 8)

	var corner_t := StickerManager.get_lightning_discharge_targets(CubeLogic.Face.F, 2)
	assert_eq(corner_t.size(), 2)
	var corner_keys: Array[String] = []
	for t in corner_t:
		corner_keys.append("%d:%d" % [t["face"], t["index"]])
	assert_true(corner_keys.has("%d:7" % CubeLogic.Face.U))
	assert_true(corner_keys.has("%d:3" % CubeLogic.Face.R))

	var sc_cube := _make_no_pattern_cube()
	sc_cube.set_cell_sticker(CubeLogic.Face.F, 4, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING))
	sc_cube.set_cell_sticker(CubeLogic.Face.F, 0, StickerManager.make_sticker_item(StickerManager.ID_ROOK)) # Diagonal target 0
	sc_cube.set_cell_sticker(CubeLogic.Face.F, 8, StickerManager.make_sticker_item(StickerManager.ID_BISHOP)) # Diagonal target 8
	sc_cube.set_cell_sticker(CubeLogic.Face.L, 4, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)) # Hidden face paused

	var ev_ln := Scorer.evaluate(sc_cube)
	assert_eq(ev_ln["total_chips"], 135 + 30 + 33) # Lightning(135) + Rook(30) + Bishop(33)
	assert_eq(ev_ln["major_mult"], 1.0)
	assert_eq(ev_ln["total_mult"], 2.0)

	# Turns 1 & 2 decrement Lightning timer without stripping diagonal targets yet
	var tick1 := StickerManager.tick_turn_end(sc_cube)
	assert_eq(tick1["discharges"].size(), 0)
	assert_eq(int(sc_cube.get_cell_sticker(CubeLogic.Face.F, 4)["timer"]), 2)
	assert_true(sc_cube.has_cell_sticker(CubeLogic.Face.F, 0))
	assert_true(sc_cube.has_cell_sticker(CubeLogic.Face.F, 8))
	assert_eq(int(sc_cube.get_cell_sticker(CubeLogic.Face.L, 4)["timer"]), 3) # Hidden untouched
	StickerManager.tick_turn_end(sc_cube) # timer -> 1
	assert_eq(int(sc_cube.get_cell_sticker(CubeLogic.Face.F, 4)["timer"]), 1)

	# Turn 3 (timer -> 0): final discharge burns self and strips diagonal targets F[0] & F[8]
	var tick3 := StickerManager.tick_turn_end(sc_cube)
	assert_eq(tick3["discharges"].size(), 1)
	assert_false(sc_cube.has_cell_sticker(CubeLogic.Face.F, 4))
	assert_false(sc_cube.has_cell_sticker(CubeLogic.Face.F, 0))
	assert_false(sc_cube.has_cell_sticker(CubeLogic.Face.F, 8))

	# 5. Prism ("Призма"): Rare, 10-turn lifetime, universal wildcard color maximizing combo on face.
	var prism_item := StickerManager.make_sticker_item(StickerManager.ID_PRISM)
	assert_eq(prism_item["rarity"], StickerManager.RARITY_RARE)
	assert_eq(prism_item["timer"], 10)
	assert_eq(prism_item["cost"], 6)
	var prism_c := _make_no_pattern_cube()
	var fb := CubeLogic.Face.F * 9
	# Set 8 cells of Ring to GREEN, leave F[8] as RED with Prism -> Prism turns it into GREEN Ring (90 chips, +4.0 mult -> 450)!
	for idx in [0, 1, 2, 3, 5, 6, 7]:
		prism_c.cells[fb + idx] = RunManager.COLOR_GREEN
	prism_c.cells[fb + 8] = RunManager.COLOR_RED
	prism_c.cells[fb + 4] = RunManager.COLOR_BLUE
	prism_c.set_cell_sticker(CubeLogic.Face.F, 8, prism_item)
	var ev_prism := Scorer.evaluate(prism_c)
	assert_eq(ev_prism["major_patterns"].size(), 1)
	assert_eq(ev_prism["major_patterns"][0]["type"], "ring")
	assert_eq(ev_prism["total_chips"], 90)
	assert_eq(ev_prism["total_mult"], 5.0)

	# Prism ticks 10 times on visible face and disappears on turn 10
	for step in range(9):
		StickerManager.tick_turn_end(prism_c)
		assert_true(prism_c.has_cell_sticker(CubeLogic.Face.F, 8))
		assert_eq(int(prism_c.get_cell_sticker(CubeLogic.Face.F, 8)["timer"]), 9 - step)
	StickerManager.tick_turn_end(prism_c)
	assert_false(prism_c.has_cell_sticker(CubeLogic.Face.F, 8))

	# 6. Weighted rarity roll distribution & 3-slot case limit.
	var roll_rng := RandomNumberGenerator.new()
	roll_rng.seed = 4242
	var rarity_counts := {
		StickerManager.RARITY_COMMON: 0,
		StickerManager.RARITY_UNCOMMON: 0,
		StickerManager.RARITY_RARE: 0,
	}
	for _k in range(200):
		var sid := StickerManager.roll_shop_sticker(roll_rng)
		var r_id := String(StickerManager.get_sticker_def(sid)["rarity"])
		rarity_counts[r_id] = int(rarity_counts[r_id]) + 1
	assert_gt(int(rarity_counts[StickerManager.RARITY_COMMON]), int(rarity_counts[StickerManager.RARITY_UNCOMMON]))
	assert_gt(int(rarity_counts[StickerManager.RARITY_UNCOMMON]), int(rarity_counts[StickerManager.RARITY_RARE]))

	var rm := RunManager.new()
	assert_eq(rm.coins, 4)
	assert_true(rm.buy_sticker(StickerManager.ID_ROOK)) # cost 4 -> 0 left
	assert_eq(rm.coins, 0)
	assert_eq(rm.sticker_case.size(), 1)
	assert_false(rm.buy_sticker(StickerManager.ID_PRISM)) # Not enough coins (0 < 6)

	rm.coins = 20
	assert_true(rm.buy_sticker(StickerManager.ID_LIGHTNING))
	assert_true(rm.buy_sticker(StickerManager.ID_PRISM))
	assert_eq(rm.sticker_case.size(), 3)
	assert_true(rm.is_case_full())
	assert_false(rm.buy_sticker(StickerManager.ID_BISHOP)) # Case full (3/3)


func test_boss1_white_face_debuff() -> void:
	var rm := RunManager.new()
	rm.set_stage_modifier_for_test(1, RunManager.MOD_FADING, RunManager.COLOR_WHITE)
	rm.set_stage_modifier_for_test(2, RunManager.MOD_PERFECTIONISM)
	# Edges 1..3: white is NOT debuffed
	for _i in range(3):
		assert_false(rm.is_cell_debuffed(RunManager.COLOR_WHITE))
		rm.advance_level()

	# Stage 1 Level 4: Boss with Fading (White)
	assert_true(rm.is_boss_level())
	assert_eq(rm.current_stage, 1)
	assert_true(rm.is_cell_debuffed(RunManager.COLOR_WHITE))
	assert_false(rm.is_cell_debuffed(CubeLogic.Face.F))
	assert_true(String(rm.get_boss_info(1)["effect_text"]).contains("Белый"))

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
	assert_eq(ev_stick["total_mult"], 2.0)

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

	# Shop upgrades cost 4 coins each (starting coins = 4 -> buy 1 -> 0 left, top up to test 2nd)
	assert_eq(rm.coins, 4)
	assert_true(rm.buy_color_upgrade(RunManager.COLOR_GREEN))
	assert_eq(rm.coins, 0)
	assert_eq(rm.get_color_level(RunManager.COLOR_GREEN), 2)
	assert_false(rm.buy_face_upgrade(RunManager.COLOR_RED))
	rm.coins = 4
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
	c_w.cells[8] = RunManager.COLOR_RED   # clear U[8]=0 so [0,4,8] is not a White Diagonal and [5,8] is not a Blue pair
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


func test_bomb_sticker_corner_explosion_and_permanent_bonus() -> void:
	# 1. Catalog metadata: Rare, cost 5, 5-turn countdown
	var bomb_item := StickerManager.make_sticker_item(StickerManager.ID_BOMB)
	assert_eq(bomb_item["rarity"], StickerManager.RARITY_RARE)
	assert_eq(bomb_item["cost"], 5)
	assert_eq(bomb_item["timer"], 5)
	assert_false(StickerManager.is_sticker_permanent(bomb_item))

	# 2. Every cell on the cube wraps '+' rays to produce exact 5 distinct (face, index) targets
	for f in range(CubeLogic.FACE_COUNT):
		for idx in range(CubeLogic.CELLS_PER_FACE):
			var targets := StickerManager.get_bomb_blast_targets(f, idx)
			assert_eq(targets.size(), 5)
			var uniq: Dictionary = {}
			for t in targets:
				uniq["%d:%d" % [int(t["face"]), int(t["index"])]] = true
			assert_eq(uniq.size(), 5)

	# Specific corner check: F[2] (top-right of Front) hits F[2], F[1], F[5], R[0], U[8]
	var f2_targets := StickerManager.get_bomb_blast_targets(CubeLogic.Face.F, 2)
	var f2_keys: Array[String] = []
	for t in f2_targets:
		f2_keys.append("%d:%d" % [int(t["face"]), int(t["index"])])
	assert_true(f2_keys.has("%d:2" % CubeLogic.Face.F))
	assert_true(f2_keys.has("%d:1" % CubeLogic.Face.F))
	assert_true(f2_keys.has("%d:5" % CubeLogic.Face.F))
	assert_true(f2_keys.has("%d:0" % CubeLogic.Face.R))
	assert_true(f2_keys.has("%d:8" % CubeLogic.Face.U))

	# 3. 5-turn visible countdown, strips all 5 stickers on turn 5, grants permanent +5 chips to all 5 cells
	var c := _make_no_pattern_cube()
	c.set_cell_sticker(CubeLogic.Face.F, 2, bomb_item)
	c.set_cell_sticker(CubeLogic.Face.F, 1, StickerManager.make_sticker_item(StickerManager.ID_ROOK))
	c.set_cell_sticker(CubeLogic.Face.R, 0, StickerManager.make_sticker_item(StickerManager.ID_BISHOP))
	c.set_cell_sticker(CubeLogic.Face.U, 8, StickerManager.make_sticker_item(StickerManager.ID_PRISM))
	c.set_cell_sticker(CubeLogic.Face.L, 4, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)) # Outside blast

	for step in range(4):
		var tick := StickerManager.tick_turn_end(c)
		assert_eq(tick["explosions"].size(), 0)
		assert_true(c.has_cell_sticker(CubeLogic.Face.F, 2))
		assert_eq(int(c.get_cell_sticker(CubeLogic.Face.F, 2)["timer"]), 4 - step)
		assert_true(c.has_cell_sticker(CubeLogic.Face.F, 1))
		assert_true(c.has_cell_sticker(CubeLogic.Face.R, 0))
		assert_true(c.has_cell_sticker(CubeLogic.Face.U, 8))
		assert_eq(c.get_cell_chip_bonus(CubeLogic.Face.F, 2), 0)

	# 5th visible turn: explodes!
	var boom := StickerManager.tick_turn_end(c)
	assert_eq(boom["explosions"].size(), 1)
	assert_eq(int(boom["explosions"][0]["destroyed_others"]), 3)
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 2))
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 1))
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 5))
	assert_false(c.has_cell_sticker(CubeLogic.Face.R, 0))
	assert_false(c.has_cell_sticker(CubeLogic.Face.U, 8))
	assert_true(c.has_cell_sticker(CubeLogic.Face.L, 4)) # Unharmed

	for t in f2_targets:
		assert_eq(c.get_cell_chip_bonus(int(t["face"]), int(t["index"])), 5)

	# 4. Blasted cells contribute +5 permanent chips ONLY when participating in scored combinations,
	#    rotate synchronously with the cube, and stack with a second Bomb!
	var s_cube := _make_no_pattern_cube()
	# No pattern yet: F[1] + F[2] have +5 permanent bonus, but single cells still score 0
	s_cube.add_cell_chip_bonus(CubeLogic.Face.F, 1, 5)
	s_cube.add_cell_chip_bonus(CubeLogic.Face.F, 2, 5)
	s_cube.add_cell_chip_bonus(CubeLogic.Face.U, 8, 5)
	var ev_none := Scorer.evaluate(s_cube)
	assert_eq(ev_none["total_chips"], 0)

	# Make F[1] and F[2] a Green Pair (base 5 + 5 + 5 = 15 chips, 1.0x -> 15)
	s_cube.cells[CubeLogic.Face.F * 9 + 1] = RunManager.COLOR_GREEN
	s_cube.cells[CubeLogic.Face.F * 9 + 2] = RunManager.COLOR_GREEN
	var ev_pair := Scorer.evaluate(s_cube)
	assert_eq(ev_pair["pair_patterns"].size(), 1)
	assert_eq(ev_pair["pair_patterns"][0]["chips"], 15)
	assert_eq(ev_pair["total_score"], 15)

	# Stack a second +5 on F[2] (now +10 on F[2], +5 on F[1] -> 5 + 5 + 10 = 20)
	s_cube.add_cell_chip_bonus(CubeLogic.Face.F, 2, 5)
	var ev_stack := Scorer.evaluate(s_cube)
	assert_eq(ev_stack["pair_patterns"][0]["chips"], 20)

	# Rotate U clockwise -> U[8] (+5) moves to U[6]; clone() preserves bonuses independently
	var cloned := s_cube.clone()
	cloned.rotate_layer(CubeLogic.Face.U, true)
	assert_eq(cloned.get_cell_chip_bonus(CubeLogic.Face.U, 6), 5)
	assert_eq(cloned.get_cell_chip_bonus(CubeLogic.Face.U, 8), 0)
	assert_eq(s_cube.get_cell_chip_bonus(CubeLogic.Face.U, 8), 5)


func test_boss_modifier_generator_tiers_and_uniqueness() -> void:
	var rm := RunManager.new()
	var rng := RandomNumberGenerator.new()
	var seen_tier2_late := {}

	for seed_idx in range(40):
		rng.seed = 9000 + seed_idx
		rm.reset_run(rng)

		var used_mods: Dictionary = {}
		for stage in range(1, 7):
			var mid := rm.get_stage_modifier_id(stage)
			assert_ne(mid, "")
			assert_false(used_mods.has(mid), "Duplicate modifier %s on stage %d" % [mid, stage])
			used_mods[mid] = true

			var def := RunManager.get_modifier_def(mid)
			var tier := int(def.get("tier", 0))
			if stage <= 2:
				assert_eq(tier, 1, "Boss %d must strictly get Tier 1 modifier, got %s" % [stage, mid])
				assert_false(RunManager.TIER2_MODIFIERS.has(mid))
			else:
				assert_true(tier == 1 or tier == 2)
				if RunManager.TIER2_MODIFIERS.has(mid):
					seen_tier2_late[mid] = true

		# Exactly 6 unique modifiers assigned across stages 1..6; stage 7 has none
		assert_eq(used_mods.size(), 6)
		assert_eq(rm.get_stage_modifier_id(7), "")
		assert_false(bool(rm.get_boss_modifier_display(7)["has_modifier"]))

	# All 4 Tier 2 modifiers appear on stages 3..6 across runs
	assert_eq(seen_tier2_late.size(), RunManager.TIER2_MODIFIERS.size())


func test_boss_modifiers_puff_gluttony_monochrome_and_others() -> void:
	# 1. "Паф-паф": 2 moves instead of 5, -35% Boss target score
	var rm_puff := RunManager.new()
	rm_puff.set_stage_modifier_for_test(1, RunManager.MOD_PUFF_PUFF)
	assert_eq(rm_puff.get_level_max_moves(1, 1), 5)
	assert_eq(rm_puff.get_level_max_moves(1, 4), 2)
	assert_eq(rm_puff.get_target_score(1, 4), 260) # round_to_tens(150 * 2.65 * 0.65) = 260
	rm_puff.current_level_in_stage = 4
	assert_eq(rm_puff.get_level_max_moves(), 2)
	assert_eq(rm_puff.get_target_score(), 260)

	# 2. "Чревоугодие": +15% Boss target HP per player sticker (Case + Cube combined)
	var rm_glut := RunManager.new()
	rm_glut.set_stage_modifier_for_test(3, RunManager.MOD_GLUTTONY)
	var cube_g := CubeLogic.new()
	var base_s3_boss := RunManager.round_to_tens(float(rm_glut.get_stage_base_target(3)) * RunManager.LEVEL_MULTIPLIERS[3])
	assert_eq(rm_glut.get_target_score(3, 4, cube_g), base_s3_boss) # 0 stickers -> +0%

	rm_glut.sticker_case.append(StickerManager.make_sticker_item(StickerManager.ID_ROOK))
	rm_glut.sticker_case.append(StickerManager.make_sticker_item(StickerManager.ID_BISHOP))
	cube_g.set_cell_sticker(CubeLogic.Face.F, 0, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING))
	cube_g.set_cell_sticker(CubeLogic.Face.U, 4, StickerManager.make_sticker_item(StickerManager.ID_BOMB))
	# Total = 4 stickers -> +60% threshold
	var expected_glut := RunManager.round_to_tens(float(rm_glut.get_stage_base_target(3)) * RunManager.LEVEL_MULTIPLIERS[3] * 1.60)
	assert_eq(rm_glut.get_target_score(3, 4, cube_g), expected_glut)
	var disp_glut := rm_glut.get_boss_modifier_display(3, cube_g)
	assert_eq(int(disp_glut["gluttony_stickers"]), 4)
	assert_eq(int(disp_glut["gluttony_pct"]), 60)
	assert_true(String(disp_glut["desc"]).contains("4"))
	assert_true(String(disp_glut["desc"]).contains("+60%"))

	# 3. "Монохром": scoring preserves actual underlying cell colors & sticker bonuses
	var rm_mono := RunManager.new()
	rm_mono.set_stage_modifier_for_test(4, RunManager.MOD_MONOCHROME)
	rm_mono.current_stage = 4
	rm_mono.current_level_in_stage = 4
	assert_true(rm_mono.is_monochrome_active())
	var solved := CubeLogic.new()
	solved.set_cell_sticker(CubeLogic.Face.F, 4, StickerManager.make_sticker_item(StickerManager.ID_ROOK))
	var ev_mono := Scorer.evaluate(solved, rm_mono)
	assert_eq(ev_mono["major_patterns"].size(), 3) # All 3 Full Faces score identically!
	assert_eq(ev_mono["total_chips"], 450 + 30)
	assert_eq(ev_mono["total_mult"], 22.0)

	# 4. "Перфекционизм": Pairs give 0 points; Diagonal & Line still score normally
	var rm_perf := RunManager.new()
	rm_perf.set_stage_modifier_for_test(1, RunManager.MOD_PERFECTIONISM)
	rm_perf.current_stage = 1
	rm_perf.current_level_in_stage = 4
	assert_true(rm_perf.is_perfectionism_active())
	var p_cube := _make_no_pattern_cube()
	var fb := CubeLogic.Face.F * 9
	p_cube.cells[fb + 0] = RunManager.COLOR_GREEN
	p_cube.cells[fb + 1] = RunManager.COLOR_GREEN # Only a Pair -> 0 points under Perfectionism
	var ev_perf_pair := Scorer.evaluate(p_cube, rm_perf)
	assert_eq(ev_perf_pair["pair_patterns"].size(), 0)
	assert_eq(ev_perf_pair["total_score"], 0)
	# Complete Diagonal on R [0,4,8] -> still scores 15 * 2.0 = 30
	var rb := CubeLogic.Face.R * 9
	p_cube.cells[rb + 3] = RunManager.COLOR_WHITE # avoid extra RED at [3]
	p_cube.cells[rb + 0] = RunManager.COLOR_RED
	p_cube.cells[rb + 4] = RunManager.COLOR_RED
	p_cube.cells[rb + 8] = RunManager.COLOR_RED
	var ev_perf_diag := Scorer.evaluate(p_cube, rm_perf)
	assert_eq(ev_perf_diag["major_patterns"].size(), 1)
	assert_eq(ev_perf_diag["total_score"], 30)

	# 5. "Заклинивание": 2 jammed cells block only layers/slices through them & rotate with cube
	var j_cube := CubeLogic.new()
	j_cube.set_cell_jammed(CubeLogic.Face.F, 2, true) # F[2] corner touches F, U, R layers
	j_cube.set_cell_jammed(CubeLogic.Face.U, 3, true) # U[3] edge touches U, L, S
	assert_true(j_cube.is_layer_move_blocked(CubeLogic.Face.F))
	assert_true(j_cube.is_layer_move_blocked(CubeLogic.Face.U))
	assert_true(j_cube.is_layer_move_blocked(CubeLogic.Face.R))
	assert_true(j_cube.is_layer_move_blocked(CubeLogic.Face.L))
	assert_true(j_cube.is_slice_move_blocked(CubeLogic.Slice.S))
	assert_false(j_cube.is_layer_move_blocked(CubeLogic.Face.D)) # Untouched!
	assert_false(j_cube.is_layer_move_blocked(CubeLogic.Face.B)) # Untouched!
	j_cube.rotate_cube_y(true) # F -> L, U rotates -> check jams moved cleanly
	var jam_total := 0
	for jb in j_cube.jammed_cells:
		if jb:
			jam_total += 1
	assert_eq(jam_total, 2)
	j_cube.clear_jammed_cells()
	assert_false(j_cube.is_layer_move_blocked(CubeLogic.Face.F))

	# 6. "ЭМИ-помехи": disables stickers (including Prism) & blocks Scramble button
	var rm_emp := RunManager.new()
	rm_emp.set_stage_modifier_for_test(5, RunManager.MOD_EMP)
	rm_emp.current_stage = 5
	rm_emp.current_level_in_stage = 4
	assert_true(rm_emp.is_stickers_disabled())
	assert_true(rm_emp.is_scramble_disabled_by_boss())
	assert_false(rm_emp.can_scramble())
	assert_false(rm_emp.consume_scramble())
	var emp_cube := _make_no_pattern_cube()
	emp_cube.set_cell_sticker(CubeLogic.Face.F, 4, StickerManager.make_sticker_item(StickerManager.ID_ROOK))
	emp_cube.set_cell_sticker(CubeLogic.Face.R, 4, StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING))
	var ev_emp := Scorer.evaluate(emp_cube, rm_emp)
	assert_eq(ev_emp["sticker_bonuses"].size(), 0)
	assert_eq(ev_emp["total_score"], 0)
	var tick_emp := StickerManager.tick_turn_end(emp_cube, rm_emp)
	assert_eq(tick_emp["discharges"].size(), 0)
	assert_eq(int(emp_cube.get_cell_sticker(CubeLogic.Face.R, 4)["timer"]), 3) # Paused by EMP


func test_sticker_selling_floor_rounding_and_case_cube() -> void:
	# 1. floor(buy_price * 0.5) rounding
	assert_eq(StickerManager.get_sticker_sell_price({"cost": 7}), 3)
	assert_eq(StickerManager.get_sticker_sell_price({"cost": 5}), 2)
	assert_eq(StickerManager.get_sticker_sell_price({"cost": 4}), 2)
	assert_eq(StickerManager.get_sticker_sell_price(StickerManager.ID_PRISM), 3) # 6 -> 3
	assert_eq(StickerManager.get_sticker_sell_price(StickerManager.ID_BOMB), 2) # 5 -> 2
	assert_eq(StickerManager.get_sticker_sell_price(StickerManager.ID_ROOK), 2) # 4 -> 2
	assert_eq(StickerManager.get_sticker_sell_price(StickerManager.ID_DOUBLET), 2) # 4 -> 2
	assert_eq(StickerManager.get_sticker_sell_price(StickerManager.ID_MASOCHIST), 2) # 4 -> 2

	# 2. Selling from Case and Cube slots
	var rm := RunManager.new()
	rm.coins = 10
	assert_true(rm.add_sticker_to_case(StickerManager.make_sticker_item(StickerManager.ID_ROOK)))
	assert_true(rm.add_sticker_to_case({"id": StickerManager.ID_PRISM, "name": "Призма", "cost": 7, "timer": 10}))
	var sell_res1 := rm.sell_sticker_from_case(0)
	assert_true(bool(sell_res1["sold"]))
	assert_eq(int(sell_res1["coins"]), 2)
	assert_eq(rm.coins, 12)
	assert_eq(rm.sticker_case.size(), 1)
	var sell_res2 := rm.sell_sticker_from_case(0) # cost 7 -> floor(3.5) = 3
	assert_true(bool(sell_res2["sold"]))
	assert_eq(int(sell_res2["coins"]), 3)
	assert_eq(rm.coins, 15)
	assert_true(rm.sticker_case.is_empty())
	assert_false(bool(rm.sell_sticker_from_case(0)["sold"]))

	# Cube sticker sale requires Scraper tool in tool_slots
	var c := CubeLogic.new()
	c.set_cell_sticker(CubeLogic.Face.U, 4, StickerManager.make_sticker_item(StickerManager.ID_DOUBLET))
	assert_true(rm.buy_tool_scraper())
	var sell_cube := rm.use_scraper_tool(0, c, CubeLogic.Face.U, 4)
	assert_true(bool(sell_cube["applied"]))
	assert_eq(String(sell_cube["mode"]), "sell_sticker")
	assert_eq(int(sell_cube["coins"]), 2)
	assert_eq(rm.coins, 13) # 15 - 4 (scraper) + 2 (doublet sell)
	assert_false(c.has_cell_sticker(CubeLogic.Face.U, 4))
	assert_eq(c.get_cell(CubeLogic.Face.U, 4), CubeLogic.Face.U) # Color preserved!
	assert_true(rm.tool_slots.is_empty())


func test_masochist_sell_and_destruction_triggers() -> void:
	var def := StickerManager.get_sticker_def(StickerManager.ID_MASOCHIST)
	assert_eq(String(def["rarity"]), StickerManager.RARITY_UNCOMMON)
	assert_eq(int(def["cost"]), 4)
	assert_eq(StickerManager.get_sticker_sell_price(StickerManager.ID_MASOCHIST), 2)
	assert_true(StickerManager.is_sticker_permanent(StickerManager.make_sticker_item(StickerManager.ID_MASOCHIST)))

	# Gives 0 scoring bonuses on its own
	var c0 := _make_no_pattern_cube()
	c0.set_cell_sticker(CubeLogic.Face.F, 4, StickerManager.make_sticker_item(StickerManager.ID_MASOCHIST))
	var ev0 := Scorer.evaluate(c0)
	assert_eq(ev0["sticker_bonuses"].size(), 0)
	assert_eq(ev0["total_score"], 0)

	# Selling Masochist from Case grants 2 coins + 1 scramble (can exceed 3/3)
	var rm := RunManager.new()
	rm.current_scrambles = 3
	rm.coins = 5
	rm.add_sticker_to_case(StickerManager.make_sticker_item(StickerManager.ID_MASOCHIST))
	var res_case := rm.sell_sticker_from_case(0)
	assert_true(bool(res_case["sold"]))
	assert_eq(int(res_case["coins"]), 2)
	assert_eq(int(res_case["bonus_scrambles"]), 1)
	assert_eq(rm.coins, 7)
	assert_eq(rm.current_scrambles, 4)
	rm.restore_scrambles() # Should not clamp 4/3 back down to 3/3
	assert_eq(rm.current_scrambles, 4)

	# Bomb explosion destroying Masochist grants +1 scramble & masochist_triggers entry (+1 move in main loop)
	var c_bomb := _make_no_pattern_cube()
	var bomb_item := StickerManager.make_sticker_item(StickerManager.ID_BOMB)
	bomb_item["timer"] = 1
	c_bomb.set_cell_sticker(CubeLogic.Face.U, 4, bomb_item)
	c_bomb.set_cell_sticker(CubeLogic.Face.U, 1, StickerManager.make_sticker_item(StickerManager.ID_MASOCHIST))
	var scr_before_bomb := rm.current_scrambles
	var bomb_tick := StickerManager.tick_turn_end(c_bomb, rm)
	assert_eq(bomb_tick["explosions"].size(), 1)
	assert_eq(bomb_tick["masochist_triggers"].size(), 1)
	assert_eq(rm.current_scrambles, scr_before_bomb + 1)
	assert_false(c_bomb.has_cell_sticker(CubeLogic.Face.U, 1))
	assert_eq(c_bomb.get_cell_chip_bonus(CubeLogic.Face.U, 1), StickerManager.BOMB_CELL_PERMANENT_CHIPS)

	# Lightning discharge destroying Masochist grants +1 scramble & masochist_triggers entry
	var c_bolt := _make_no_pattern_cube()
	var bolt_item := StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)
	bolt_item["timer"] = 1
	c_bolt.set_cell_sticker(CubeLogic.Face.F, 4, bolt_item)
	c_bolt.set_cell_sticker(CubeLogic.Face.F, 0, StickerManager.make_sticker_item(StickerManager.ID_MASOCHIST)) # Diagonal neighbor of (F, 4)
	var scr_before_bolt := rm.current_scrambles
	var bolt_tick := StickerManager.tick_turn_end(c_bolt, rm)
	assert_eq(bolt_tick["discharges"].size(), 1)
	assert_eq(bolt_tick["masochist_triggers"].size(), 1)
	assert_eq(rm.current_scrambles, scr_before_bolt + 1)
	assert_false(c_bolt.has_cell_sticker(CubeLogic.Face.F, 0))


func test_doublet_targeting_and_scoring() -> void:
	var def := StickerManager.get_sticker_def(StickerManager.ID_DOUBLET)
	assert_eq(String(def["rarity"]), StickerManager.RARITY_COMMON)
	assert_eq(int(def["cost"]), 4)
	assert_eq(StickerManager.get_sticker_sell_price(StickerManager.ID_DOUBLET), 2)
	assert_true(StickerManager.is_sticker_permanent(StickerManager.make_sticker_item(StickerManager.ID_DOUBLET)))

	# Neighbor selection: right neighbor if col < 2, else left neighbor
	var t_left := StickerManager.get_doublet_targets(CubeLogic.Face.U, 0)
	assert_eq(t_left.size(), 2)
	assert_eq(int(t_left[0]["index"]), 0)
	assert_eq(int(t_left[1]["index"]), 1)

	var t_mid := StickerManager.get_doublet_targets(CubeLogic.Face.F, 4)
	assert_eq(t_mid.size(), 2)
	assert_eq(int(t_mid[0]["index"]), 4)
	assert_eq(int(t_mid[1]["index"]), 5)

	var t_right := StickerManager.get_doublet_targets(CubeLogic.Face.R, 8)
	assert_eq(t_right.size(), 2)
	assert_eq(int(t_right[0]["index"]), 8)
	assert_eq(int(t_right[1]["index"]), 7)

	# Scoring: +2 chips and +2 mult per cell -> +4 chips and +4.0 mult total
	var c := _make_no_pattern_cube()
	c.set_cell_sticker(CubeLogic.Face.U, 3, StickerManager.make_sticker_item(StickerManager.ID_DOUBLET))
	var ev := Scorer.evaluate(c)
	assert_eq(ev["sticker_bonuses"].size(), 1)
	assert_eq(int(ev["sticker_bonuses"][0]["chips"]), 4)
	assert_eq(float(ev["sticker_bonuses"][0]["mult"]), 4.0)
	assert_eq(ev["total_chips"], 4)
	assert_eq(ev["total_mult"], 5.0)
	assert_eq(ev["total_score"], 20)

	# With one partner cell debuffed by Boss -> only 1 cell gives +2 chips and +2.0 mult
	var rm_deb := RunManager.new()
	var partner_color := c.get_cell(CubeLogic.Face.U, 4)
	rm_deb.current_stage = 1
	rm_deb.current_level_in_stage = 4
	rm_deb.set_stage_modifier_for_test(1, RunManager.MOD_FADING, partner_color)
	var ev_deb := Scorer.evaluate(c, rm_deb)
	assert_eq(int(ev_deb["sticker_bonuses"][0]["chips"]), 2)
	assert_eq(float(ev_deb["sticker_bonuses"][0]["mult"]), 2.0)
	assert_eq(ev_deb["total_chips"], 2)
	assert_eq(ev_deb["total_mult"], 3.0)
	assert_eq(ev_deb["total_score"], 6)


func test_tightened_economy_and_stage_sticker_uniqueness() -> void:
	# 1. Starting coins = 4, moves bonus = floor(remaining_moves / 2), interest = floor(coins / 6) max 3, clear 3/5
	var rm := RunManager.new()
	assert_eq(rm.coins, 4)
	rm.coins = 0
	assert_eq(rm.award_level_clear_rewards(0)["total"], 3)
	assert_eq(rm.coins, 3)

	rm.coins = 0
	assert_eq(int(rm.award_level_clear_rewards(1)["moves"]), 0) # floor(1 / 2) = 0
	rm.coins = 0
	assert_eq(int(rm.award_level_clear_rewards(2)["moves"]), 1) # floor(2 / 2) = 1
	rm.coins = 0
	assert_eq(int(rm.award_level_clear_rewards(5)["moves"]), 2) # floor(5 / 2) = 2

	rm.coins = 5
	assert_eq(int(rm.award_level_clear_rewards(0)["interest"]), 0) # 5 < 6
	rm.coins = 6
	assert_eq(int(rm.award_level_clear_rewards(0)["interest"]), 1) # 6 -> +1
	rm.coins = 17
	assert_eq(int(rm.award_level_clear_rewards(0)["interest"]), 2) # 17 -> +2
	rm.coins = 18
	assert_eq(int(rm.award_level_clear_rewards(0)["interest"]), 3) # 18 -> +3 cap
	rm.coins = 50
	assert_eq(int(rm.award_level_clear_rewards(0)["interest"]), 3) # max 3

	rm.current_level_in_stage = 4 # Boss
	rm.coins = 0
	assert_eq(rm.award_level_clear_rewards(4)["total"], 7) # 5 boss + 2 moves + 0 interest

	# 2. Stage uniqueness: each sticker can drop / be bought at most once per stage until Boss is cleared
	var rm_u := RunManager.new()
	rm_u.coins = 50
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var seen_stage1: Array[String] = []
	var all_count := StickerManager.get_shop_offer_ids().size()
	for _i in range(all_count):
		var picked := rm_u.roll_shop_sticker_for_stage(rng)
		assert_ne(picked, "")
		assert_false(seen_stage1.has(picked), "Sticker %s should not repeat in Stage 1" % picked)
		seen_stage1.append(picked)
	assert_eq(seen_stage1.size(), all_count)
	assert_eq(rm_u.roll_shop_sticker_for_stage(rng), "") # Exhausted until Boss

	# Buying same sticker twice in same stage is rejected; advancing Edge I->II->III keeps restriction
	rm_u.reset_run()
	rm_u.coins = 50
	assert_true(rm_u.buy_sticker(StickerManager.ID_DOUBLET))
	assert_false(rm_u.buy_sticker(StickerManager.ID_DOUBLET)) # Blocked in Stage 1
	assert_false(rm_u.advance_level()) # Edge II
	assert_true(rm_u.has_seen_sticker_in_stage(StickerManager.ID_DOUBLET))
	assert_false(rm_u.buy_sticker(StickerManager.ID_DOUBLET)) # Still blocked on Edge II
	assert_false(rm_u.advance_level()) # Edge III
	assert_false(rm_u.advance_level()) # Boss Level
	assert_true(rm_u.advance_level()) # Past Stage 1 Boss -> Stage 2 Edge I!
	assert_eq(rm_u.current_stage, 2)
	assert_true(rm_u.stage_offered_or_bought_stickers.is_empty())
	assert_false(rm_u.has_seen_sticker_in_stage(StickerManager.ID_DOUBLET))
	assert_true(rm_u.buy_sticker(StickerManager.ID_DOUBLET)) # Allowed again on Stage 2!


func test_workshop_plate_corner_and_scraper() -> void:
	var c := CubeLogic.new()
	var rm := RunManager.new()
	rm.coins = 20

	# 1. Color Plate (4 coins): repaints 1 cell & updates count_cube_colors
	assert_true(rm.apply_workshop_plate(c, CubeLogic.Face.F, 4, RunManager.COLOR_RED))
	assert_eq(rm.coins, 16)
	assert_eq(c.get_cell(CubeLogic.Face.F, 4), RunManager.COLOR_RED)
	var counts := RunManager.count_cube_colors(c)
	assert_eq(int(counts[RunManager.COLOR_GREEN]), 8)
	assert_eq(int(counts[RunManager.COLOR_RED]), 10)

	# 2. Whole Corner 3x1 (6 coins): repaints all 3 stickers of one 3D corner cubie, rejects non-corners
	var non_corner := rm.apply_workshop_corner(c, CubeLogic.Face.F, 1, RunManager.COLOR_BLUE)
	assert_true(non_corner.is_empty())
	assert_eq(rm.coins, 16) # Unchanged when non-corner

	var corner_cells := CubeLogic.get_corner_cubie_cells(CubeLogic.Face.F, 2) # (F,2), (U,8), (R,0)
	assert_eq(corner_cells.size(), 3)
	var painted_corner := rm.apply_workshop_corner(c, CubeLogic.Face.F, 2, RunManager.COLOR_BLUE)
	assert_eq(painted_corner.size(), 3)
	assert_eq(rm.coins, 10)
	assert_eq(c.get_cell(CubeLogic.Face.U, 8), RunManager.COLOR_BLUE)
	assert_eq(c.get_cell(CubeLogic.Face.F, 2), RunManager.COLOR_BLUE)
	assert_eq(c.get_cell(CubeLogic.Face.R, 0), RunManager.COLOR_BLUE)

	# 3. 2 Tool Slots + Dual-Mode Scraper (4 coins)
	assert_eq(rm.coins, 10)
	rm.coins = 20
	assert_true(rm.buy_tool_scraper())
	assert_true(rm.buy_tool_scraper())
	assert_eq(rm.coins, 12)
	assert_eq(rm.tool_slots.size(), 2)
	assert_true(rm.is_tool_slots_full())
	assert_false(rm.buy_tool_scraper()) # Blocked when 2/2 slots occupied

	# Scenario A: Scrape tactical sticker (Prism, cost 6 -> +3 coins), underlying cell color preserved!
	var prism := StickerManager.make_sticker_item(StickerManager.ID_PRISM)
	c.set_cell_sticker(CubeLogic.Face.R, 4, prism)
	var res_sell := rm.use_scraper_tool(0, c, CubeLogic.Face.R, 4)
	assert_true(bool(res_sell["applied"]))
	assert_eq(String(res_sell["mode"]), "sell_sticker")
	assert_eq(int(res_sell["coins"]), 3)
	assert_eq(rm.coins, 15)
	assert_false(c.has_cell_sticker(CubeLogic.Face.R, 4))
	assert_eq(c.get_cell(CubeLogic.Face.R, 4), CubeLogic.Face.R) # Underlying color kept!
	assert_eq(rm.tool_slots.size(), 1)

	# Scenario A with Masochist: yields +2 coins AND +1 scramble charge!
	var scr_before := rm.current_scrambles
	c.set_cell_sticker(CubeLogic.Face.U, 4, StickerManager.make_sticker_item(StickerManager.ID_MASOCHIST))
	var res_maso := rm.use_scraper_tool(0, c, CubeLogic.Face.U, 4)
	assert_true(bool(res_maso["applied"]))
	assert_eq(int(res_maso["coins"]), 2)
	assert_eq(int(res_maso["bonus_scrambles"]), 1)
	assert_eq(rm.coins, 17)
	assert_eq(rm.current_scrambles, scr_before + 1)
	assert_true(rm.tool_slots.is_empty())

	# Scenario B: Scrape colored cell without sticker into blank matte-black (-1) & update composition
	assert_true(rm.buy_tool_scraper()) # coins 17 -> 13
	var orig_col := c.get_cell(CubeLogic.Face.U, 1)
	var before_counts := RunManager.count_cube_colors(c)
	var res_blank := rm.use_scraper_tool(0, c, CubeLogic.Face.U, 1)
	assert_true(bool(res_blank["applied"]))
	assert_eq(String(res_blank["mode"]), "scrape_color")
	assert_eq(c.get_cell(CubeLogic.Face.U, 1), CubeLogic.COLOR_EMPTY)
	var after_counts := RunManager.count_cube_colors(c)
	assert_eq(int(after_counts[orig_col]), int(before_counts[orig_col]) - 1)
	assert_true(rm.tool_slots.is_empty())

	# Blank cells cannot form pairs or combos in Scorer, and Scraper rejects already blank cells without consuming slot
	var blank_cube := _make_no_pattern_cube()
	blank_cube.scrape_cell_color(CubeLogic.Face.F, 0)
	blank_cube.scrape_cell_color(CubeLogic.Face.F, 1)
	var ev_blank := Scorer.evaluate(blank_cube)
	assert_eq(ev_blank["pair_patterns"].size(), 0)
	assert_eq(ev_blank["total_score"], 0)
	assert_true(rm.buy_tool_scraper())
	var fail_blank := rm.use_scraper_tool(0, blank_cube, CubeLogic.Face.F, 0)
	assert_false(bool(fail_blank["applied"]))
	assert_eq(rm.tool_slots.size(), 1) # Scraper preserved!


func test_every_item_has_an_icon_and_an_effect() -> void:
	var tinted: Array[String] = ["pigment", "polish", RunManager.WORKSHOP_PLATE, RunManager.WORKSHOP_CORNER]
	var ids: Array[String] = tinted + ([RunManager.WORKSHOP_SCRAPER, RunManager.WORKSHOP_TWEEZERS] as Array[String])
	for sid in StickerManager.get_shop_offer_ids():
		ids.append(String(sid))
	for id in ids:
		assert_true(ItemIcons.texture(id) != null, "No icon for '%s'" % id)
		assert_eq(ItemIcons.texture(id + "_tint") != null, id in tinted)
		assert_true(ItemEffects.of(id)["facts"].size() > 0, "No effect for '%s'" % id)

	# The shelves of the kiosk show the item that is on offer
	var shop := ShopPanel.new()
	shop._build_ui()
	for slot: Dictionary in shop._shelf_slots.values():
		for key: String in slot["icons"]:
			if key != "sticker":
				assert_eq(slot["icons"][key].id, key)
	shop.free()


func test_shop_four_categories_and_fixed_layout() -> void:
	var shop := ShopPanel.new()
	shop._build_ui()

	# Verify exact 4 categories in kiosk showcase and fixed window minimums
	assert_eq(ShopPanel.CATEGORY_KEYS.size(), 4)
	var card := shop.get_node("Center/Card") as Control
	var insp := shop.get_node("Center/Card").find_child("CounterInspectorCard", true, false) as Control
	var boss_box := shop.get_node("Center/Card").find_child("BossPreviewCard", true, false) as Control
	assert_true(card.custom_minimum_size.x >= 1000 and card.custom_minimum_size.y >= 580)
	assert_true(insp.custom_minimum_size.y > 0)
	assert_true(boss_box.custom_minimum_size.y > 0)

	# Verify category roll distributions across 250 seeded rolls
	var rng := RandomNumberGenerator.new()
	rng.seed = 202604
	var pigment_cnt := 0
	var plate_cnt := 0
	var scraper_cnt := 0
	var tweezers_cnt := 0
	var polish_cnt := 0
	var corner_cnt := 0
	for _i in range(250):
		var res := shop.roll_shop_categories(null, rng, false)
		assert_true(String(res["stickers"]) != "")
		assert_true(String(res["tools"]) in [RunManager.WORKSHOP_SCRAPER, RunManager.WORKSHOP_TWEEZERS])
		if String(res["tools"]) == RunManager.WORKSHOP_SCRAPER:
			scraper_cnt += 1
		else:
			tweezers_cnt += 1
		if String(res["paint"]) == "pigment":
			pigment_cnt += 1
		elif String(res["paint"]) == "plate":
			plate_cnt += 1
		if String(res["parts"]) == "polish":
			polish_cnt += 1
		elif String(res["parts"]) == "corner":
			corner_cnt += 1

	assert_eq(pigment_cnt + plate_cnt, 250)
	assert_eq(scraper_cnt + tweezers_cnt, 250)
	assert_eq(polish_cnt + corner_cnt, 250)
	assert_true(scraper_cnt >= 95 and scraper_cnt <= 155, "Expected ~50/50 tool split, got scraper=%d" % scraper_cnt)
	# Paint is ~50/50
	assert_true(pigment_cnt >= 95 and pigment_cnt <= 155, "Expected ~50/50 paint split, got pigment=%d" % pigment_cnt)
	# Parts: Polish ~78% vs Corner ~22%
	assert_true(corner_cnt >= 35 and corner_cnt <= 80, "Expected ~20-25%% rare corner, got corner=%d/250" % corner_cnt)

	# Stage-uniqueness check in STICKERS category through ShopPanel + RunManager
	var rm := RunManager.new()
	var seen_stickers := {}
	for _j in range(StickerManager.get_shop_offer_ids().size()):
		var cat := shop.roll_shop_categories(rm, rng, true)
		var sid := String(cat["stickers"])
		assert_true(sid != "", "Expected sticker before exhausting stage pool")
		assert_false(seen_stickers.has(sid), "Stage sticker '%s' repeated before Boss!" % sid)
		seen_stickers[sid] = true
	var exhausted := shop.roll_shop_categories(rm, rng, true)
	assert_eq(String(exhausted["stickers"]), "")

	shop.free()


func test_stage7_final_boss_three_phases() -> void:
	var rm := RunManager.new()
	rm.current_stage = RunManager.MAX_MAIN_STAGE
	rm.current_level_in_stage = RunManager.LEVELS_PER_STAGE
	rm.reset_final_boss_phase()

	assert_true(rm.is_main_run_final_boss())
	assert_eq(String(rm.get_boss_info(7)["name"]), "Великий Скрамбл")

	# Phase 1 (0% - 33%): Jammed (2 locks applied)
	assert_eq(rm.final_boss_phase, 1)
	assert_eq(rm.get_active_boss_modifier_id(), RunManager.MOD_JAMMED)
	assert_true(rm.has_active_boss_modifier(RunManager.MOD_JAMMED))
	assert_false(rm.is_monochrome_active())
	assert_eq(rm.get_blind_spot_face(), -1)

	var cube := CubeLogic.new()
	var jammed := cube.apply_random_jammed_cells(2)
	assert_eq(jammed.size(), 2)

	# Just below 33% (329 / 1000): stays Phase 1
	var no_tr := rm.update_final_boss_phase(329, 1000)
	assert_false(bool(no_tr["changed"]))
	assert_eq(rm.final_boss_phase, 1)

	# Crossing 33% (330 / 1000): transitions Phase 1 -> 2 (clear locks + Monochrome on)
	var tr12 := rm.update_final_boss_phase(330, 1000)
	assert_true(bool(tr12["changed"]))
	assert_eq(int(tr12["from_phase"]), 1)
	assert_eq(int(tr12["to_phase"]), 2)
	assert_eq(rm.final_boss_phase, 2)
	cube.clear_jammed_cells()
	for j_flag in cube.jammed_cells:
		assert_false(j_flag)
	assert_eq(rm.get_active_boss_modifier_id(), RunManager.MOD_MONOCHROME)
	assert_true(rm.is_monochrome_active())
	assert_eq(rm.get_blind_spot_face(), -1)

	# Crossing 66% (660 / 1000): transitions Phase 2 -> 3 (Monochrome off + Blind Spot on)
	var tr23 := rm.update_final_boss_phase(660, 1000)
	assert_true(bool(tr23["changed"]))
	assert_eq(int(tr23["from_phase"]), 2)
	assert_eq(int(tr23["to_phase"]), 3)
	assert_eq(rm.final_boss_phase, 3)
	assert_eq(rm.get_active_boss_modifier_id(), RunManager.MOD_BLIND_SPOT)
	assert_false(rm.is_monochrome_active())
	assert_true(rm.get_blind_spot_face() in [CubeLogic.Face.F, CubeLogic.Face.R])

	# Reset / Endless clears final boss phase back to 1
	rm.reset_final_boss_phase()
	assert_eq(rm.final_boss_phase, 1)


func test_magnetic_tweezers_swap_and_constraints() -> void:
	var rm := RunManager.new()
	rm.coins = 12
	assert_true(rm.can_buy_tweezers_to_slot())
	assert_true(rm.buy_tool_tweezers())
	assert_eq(rm.coins, 7)
	assert_eq(rm.tool_slots.size(), 1)
	assert_eq(String(rm.tool_slots[0]["id"]), RunManager.WORKSHOP_TWEEZERS)

	# Fill second slot; buying a 3rd tool is blocked
	assert_true(rm.buy_tool_tweezers())
	assert_eq(rm.coins, 2)
	assert_eq(rm.tool_slots.size(), 2)
	assert_false(rm.can_buy_tweezers_to_slot())
	assert_false(rm.buy_tool_tweezers())

	var c := _make_no_pattern_cube()
	# Set distinct colors, sticker with timer, and bomb chip bonus on (F, 1) vs (F, 4)
	c.paint_cell(CubeLogic.Face.F, 1, RunManager.COLOR_WHITE)
	c.paint_cell(CubeLogic.Face.F, 4, RunManager.COLOR_GREEN)
	var lightning := StickerManager.make_sticker_item(StickerManager.ID_LIGHTNING)
	lightning["timer"] = 2
	c.set_cell_sticker(CubeLogic.Face.F, 1, lightning)
	c.set_cell_chip_bonus(CubeLogic.Face.F, 1, 5)
	c.set_cell_chip_bonus(CubeLogic.Face.F, 4, 10)

	# Reject diagonal, identical, and cross-face cells WITHOUT consuming Tweezers
	assert_false(bool(rm.use_tweezers_tool(0, c, CubeLogic.Face.F, 0, CubeLogic.Face.F, 4)["applied"])) # Diagonal
	assert_false(bool(rm.use_tweezers_tool(0, c, CubeLogic.Face.F, 0, CubeLogic.Face.F, 8)["applied"])) # Far corner
	assert_false(bool(rm.use_tweezers_tool(0, c, CubeLogic.Face.F, 4, CubeLogic.Face.F, 4)["applied"])) # Same cell
	assert_false(bool(rm.use_tweezers_tool(0, c, CubeLogic.Face.F, 2, CubeLogic.Face.R, 0)["applied"])) # Cross face
	assert_eq(rm.tool_slots.size(), 2)

	# Valid orthogonal swap (F, 1) <-> (F, 4)
	var res := rm.use_tweezers_tool(0, c, CubeLogic.Face.F, 1, CubeLogic.Face.F, 4)
	assert_true(bool(res["applied"]))
	assert_eq(rm.tool_slots.size(), 1)
	assert_eq(c.get_cell(CubeLogic.Face.F, 1), RunManager.COLOR_GREEN)
	assert_eq(c.get_cell(CubeLogic.Face.F, 4), RunManager.COLOR_WHITE)
	assert_false(c.has_cell_sticker(CubeLogic.Face.F, 1))
	assert_true(c.has_cell_sticker(CubeLogic.Face.F, 4))
	assert_eq(String(c.get_cell_sticker(CubeLogic.Face.F, 4)["id"]), StickerManager.ID_LIGHTNING)
	assert_eq(int(c.get_cell_sticker(CubeLogic.Face.F, 4)["timer"]), 2)
	assert_eq(c.get_cell_chip_bonus(CubeLogic.Face.F, 1), 10)
	assert_eq(c.get_cell_chip_bonus(CubeLogic.Face.F, 4), 5)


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
