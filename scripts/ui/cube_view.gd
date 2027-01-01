@tool
class_name CubeView
extends Node2D
## True 3D-projected Rubik's Cube with Painter's Algorithm depth sorting, dark plastic cubies,
## internal graphite cross-section caps, 0..±45° drag preview, and 2D net unfolding.

signal layer_move_requested(is_slice: bool, target_id: int, clockwise: bool)
signal cube_roll_requested(axis: int, clockwise: bool)
signal lock_toggle_requested(face: int)
signal blocked_move_attempted(reason: String)
signal score_step_updated(running_chips: int, running_mult: float, status_text: String)
signal sticker_place_requested(face: int, cell_index: int)
signal sticker_aim_cancelled
signal sticker_aim_hovered(face: int, cell_index: int)
signal workshop_cell_requested(tool_id: String, face: int, cell_index: int)
signal tweezers_swap_requested(face: int, idx_a: int, idx_b: int)
signal workshop_pick_cancelled
signal cell_hover_info_changed(info_text: String, screen_pos: Vector2)
signal animation_finished
signal shake_requested(intensity: float, decay: float)

enum RollAxis {
	X = 0,
	Y = 1,
	Z = 2,
}

const CELL_SIZE := 44.0
const STICKER_MARGIN := 0.06
const NET_CELL := 22.0
const NET_FACE_GAP := 24.0
const NET_Y_OFFSET := -34.0

## Standard isometric camera basis (45 deg around Y, ~35.26 deg around X) looking from (+1, +1, +1).
const ISO_SCALE := CELL_SIZE / 0.81649658 # CELL_SIZE / sqrt(2/3)
const CAM_RIGHT := Vector3(0.70710678, 0.0, -0.70710678)
const CAM_UP := Vector3(-0.40824829, 0.81649658, -0.40824829)
const CAM_EYE := Vector3(0.57735027, 0.57735027, 0.57735027)

const U_VEC := Vector2(0.8660254, 0.5) * CELL_SIZE
const V_VEC := Vector2(-0.8660254, 0.5) * CELL_SIZE
const W_VEC := Vector2(0.0, -1.0) * CELL_SIZE

const DRAG_AXIS_LOCK_PX := 6.0
const DRAG_FOR_45_DEG_PX := 54.0
const DRAG_MAX_ANGLE_DEG := 70.0
const DRAG_COMMIT_ANGLE_DEG := 45.0
const SNAP_BACK_DURATION := 0.16
const FINISH_ROTATE_DURATION := 0.19
const ROLL_DURATION := 0.24
const QUEUE_FAST_LAYER_DURATION := 0.12
const QUEUE_FAST_ROLL_DURATION := 0.12

## Scramble: all turns share one clock, so the speed rises and falls once for the whole sequence.
const SCRAMBLE_BASE_DURATION := 0.55
const SCRAMBLE_TURN_DURATION := 0.07 # added per turn
const SCRAMBLE_SPEED_UP := 0.22 # share of the clock spent speeding up
const SCRAMBLE_SLOW_DOWN := 0.42 # share of the clock spent slowing down
const SCRAMBLE_LIFT_PX := 20.0
const SCRAMBLE_TILT_RAD := 0.20
const SCRAMBLE_LAND_DURATION := 0.34
const SCRAMBLE_NET_FLIP_DURATION := 0.26
const SCRAMBLE_NET_WAVE_DELAY := 0.34 # from the first flipped cell to the last one

const UNFOLD_DURATION := 0.34
const LOCK_BADGE_RADIUS := 14.0

const PLASTIC_OUTER_COLOR := Color("#191410")
const PLASTIC_SEAM_COLOR := Color("#0D0906")
const CAP_GRAPHITE_COLOR := Color("#211A15")
const CAP_BEVEL_COLOR := Color("#33281F")
const CAP_CORE_LINE_COLOR := Color("#0E0A07")
const CAP_HUB_COLOR := Color("#2B221A")

const RIM_DEFAULT_COLOR := Color("#8B6933", 0.65)
const RIM_READY_COLOR := Color("#F2C45A")

const FACE_SHADE: Dictionary = {
	CubeLogic.Face.U: 1.00,
	CubeLogic.Face.F: 0.90,
	CubeLogic.Face.R: 0.78,
	CubeLogic.Face.L: 0.74,
	CubeLogic.Face.D: 0.68,
	CubeLogic.Face.B: 0.76,
}

const NET_FACE_SLOTS: Dictionary = {
	CubeLogic.Face.U: Vector2(1.0, 0.0),
	CubeLogic.Face.L: Vector2(0.0, 1.0),
	CubeLogic.Face.F: Vector2(1.0, 1.0),
	CubeLogic.Face.R: Vector2(2.0, 1.0),
	CubeLogic.Face.B: Vector2(3.0, 1.0),
	CubeLogic.Face.D: Vector2(1.0, 2.0),
}

# Flat 54-sticker array (faces 0..5, cells 0..8) for instant 3D rendering & unfolded 2D net.
var _cells_cache: PackedInt32Array = PackedInt32Array()
var _stickers_cache: Array[Dictionary] = []
var _cell_bonuses_cache: PackedInt32Array = PackedInt32Array()
var _jammed_cache: Array[bool] = []
var _swap_marks: Array[Dictionary] = []
var _wrapped_cache: Array[bool] = []
var _crow_marks: Array[Vector2i] = []
var _gaze_mark := -1
var _is_mirrored := false
var _locked_cache: Array[bool] = [false, false, false, false, false, false]
var _debuffed_color: int = -1
var _monochrome_mode: bool = false
var _blind_spot_face: int = -1
var _blind_spot_revealed: bool = false
var _emp_active: bool = false
var _sticker_glow: Array[Color] = []
var _sticker_scale: Array[float] = []

# Sticker aiming state (selecting a cube cell to apply a sticker from case)
var _aim_active := false
var _aim_sticker: Dictionary = {}
var _aim_hover_face := -1
var _aim_hover_idx := -1
var _aim_pulse_time := 0.0
var _workshop_mode := ""
var _workshop_color_id := 0
var _workshop_hover_face := -1
var _workshop_hover_idx := -1
var _tweezers_first_face := -1
var _tweezers_first_idx := -1
var _idle_bob_time := 0.0
var _idle_bob_blend := 1.0
var _idle_bob_offset := Vector2.ZERO

# Unfolded 2D net Polygon2D nodes (used only when _unfold_t > 0.0)
var _net_stickers: Dictionary = {} # face -> Array[Dictionary]
var _lock_frames_net: Dictionary = {} # face -> Dictionary{cyan, gold}
var _net_backdrop: Node2D
var _net_stickers_layer: Node2D
var _net_frames_layer: Node2D

# 3D canvas & overlays
var _cube_3d_canvas: _Cube3DCanvas
var _badges_layer: Node2D
var _lock_badges: Dictionary = {} # face -> _LockBadgeNode
var _popups_layer: Node2D
var _external_popups_layer: Control = null
var _click_player: AudioStreamPlayer = null
var _scramble_click_player: AudioStreamPlayer = null

var _cube_ref: CubeLogic = null
var _run_mgr_ref: RunManager = null
var _controls_enabled := true
var _is_animating := false
var _score_wave_skip := false
var _score_wave_cancelled := false
var _scramble_animating := false
var _queued_count := 0
var _is_unfolded := false
var _unfold_t := 0.0
var _unfold_tween: Tween = null
var _snap_tween: Tween = null

# Active 3D rotation state (for drag preview, snap-back, finish 90 deg, or whole-cube roll)
var _rot_active := false
var _rot_is_whole_cube := false
var _rot_axis: int = RollAxis.Y # 0=X, 1=Y, 2=Z
var _rot_slice_coord := 0 # -1, 0, +1 when not whole-cube
var _rot_angle_rad := 0.0
var _rot_ready_rim := false
var _rot_blocked := false
var _rot_highlight_color := Color(0, 0, 0, 0)
var _rot_shake_offset := Vector2.ZERO
var _hover_color_filter := -1

# Pose of the whole cube while it is scrambled (identity at rest). The camera basis below is
# the fixed isometric camera seen from the turned cube, so all geometry stays in cube space.
var _pose := Basis.IDENTITY
var _cam_right := CAM_RIGHT
var _cam_up := CAM_UP
var _cam_eye := CAM_EYE
var _pose_lift := 0.0 # px above the mat
var _pose_squash := 0.0 # 0 = none, 1 = flattest moment of the landing
var _rim_alpha := 1.0
var _land_tween: Tween = null
var _scramble_sim: CubeLogic = null
var _scramble_history: Array[Dictionary] = []
var _scramble_done := 0
var _scramble_spin := TAU

# Swipe (LMB) state
var _swipe_active := false
var _swipe_axis_locked := false
var _swipe_along_col := false
var _swipe_start := Vector2.ZERO
var _swipe_face := -1
var _swipe_row := -1
var _swipe_col := -1
var _swipe_started_on_badge := false
var _pending_move: Dictionary = {} # {valid, is_slice, target_id, clockwise, blocked, angle_deg}

# Roll (RMB) state
var _roll_drag_active := false
var _roll_drag_start := Vector2.ZERO
var _last_passive_hover_flat := -1

# Precomputed 54 sticker hit polygons for LMB picking in 0 deg iso view
var _hit_polys: Dictionary = {} # face -> Array[PackedVector2Array]


func _ready() -> void:
	_init_caches()
	_build_visuals()
	if Engine.is_editor_hint():
		var preview := CubeLogic.new()
		sync_from_cube(preview)


func _init_caches() -> void:
	_cells_cache.resize(CubeLogic.TOTAL_CELLS)
	_cell_bonuses_cache.resize(CubeLogic.TOTAL_CELLS)
	_jammed_cache.resize(CubeLogic.TOTAL_CELLS)
	_stickers_cache.clear()
	_stickers_cache.resize(CubeLogic.TOTAL_CELLS)
	for f in range(CubeLogic.FACE_COUNT):
		for i in range(9):
			_cells_cache[f * 9 + i] = f
			_cell_bonuses_cache[f * 9 + i] = 0
			_jammed_cache[f * 9 + i] = false
			_stickers_cache[f * 9 + i] = {}
	_locked_cache = [false, false, false, false, false, false]
	_sticker_glow.resize(CubeLogic.TOTAL_CELLS)
	_sticker_scale.resize(CubeLogic.TOTAL_CELLS)
	for i in range(CubeLogic.TOTAL_CELLS):
		_sticker_glow[i] = Color(0, 0, 0, 0)
		_sticker_scale[i] = 1.0


func _build_visuals() -> void:
	for child in get_children():
		child.queue_free()
	_net_stickers.clear()
	_lock_frames_net.clear()
	_lock_badges.clear()
	_hit_polys.clear()

	# Precompute 2D hit polygons for isometric picking.
	for face in CubeLogic.VISIBLE_FACES:
		var polys: Array[PackedVector2Array] = []
		for row in range(3):
			for col in range(3):
				polys.append(_get_iso_sticker_quad(face, row, col, 0.0))
		_hit_polys[face] = polys

	# Main 3D-projected Painter's-algorithm canvas.
	_cube_3d_canvas = _Cube3DCanvas.new()
	_cube_3d_canvas.name = "Cube3DCanvas"
	_cube_3d_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cube_3d_canvas.owner_view = self
	add_child(_cube_3d_canvas)

	# Unfolded 2D net layers (hidden until _unfold_t > 0).
	_net_backdrop = Node2D.new()
	_net_backdrop.name = "NetBackdrop"
	_net_backdrop.visible = false
	add_child(_net_backdrop)
	_build_net_backdrop()

	_net_stickers_layer = Node2D.new()
	_net_stickers_layer.name = "NetStickersLayer"
	_net_stickers_layer.visible = false
	add_child(_net_stickers_layer)
	for face in range(CubeLogic.FACE_COUNT):
		var face_list: Array[Dictionary] = []
		for row in range(3):
			for col in range(3):
				face_list.append(_create_net_sticker_node(face, row, col))
		_net_stickers[face] = face_list

	_net_frames_layer = Node2D.new()
	_net_frames_layer.name = "NetLockFramesLayer"
	_net_frames_layer.visible = false
	add_child(_net_frames_layer)
	_build_net_lock_frames()

	_badges_layer = Node2D.new()
	_badges_layer.name = "LockBadgesLayer"
	_badges_layer.z_index = 15
	add_child(_badges_layer)
	_build_lock_badges()

	_popups_layer = Node2D.new()
	_popups_layer.name = "PopupsLayer"
	_popups_layer.z_index = 25
	add_child(_popups_layer)

	_build_click_player()
	_apply_unfold_pose(0.0)


func _build_click_player() -> void:
	if Engine.is_editor_hint():
		return
	_click_player = AudioStreamPlayer.new()
	_click_player.name = "ClickAudio"
	_click_player.volume_db = -6.0
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 44100
	wav.stereo = false
	var sample_count := int(44100.0 * 0.045)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / 44100.0
		var env := exp(-t * 115.0)
		var sig := (sin(TAU * 920.0 * t) * 0.65 + sin(TAU * 260.0 * t) * 0.35) * env * 0.45
		var s := clampi(int(sig * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, s)
	wav.data = data
	_click_player.stream = wav
	add_child(_click_player)
	# Own player: scramble clicks overlap and change pitch, the ordinary click must not.
	_scramble_click_player = AudioStreamPlayer.new()
	_scramble_click_player.name = "ScrambleClickAudio"
	_scramble_click_player.stream = wav
	_scramble_click_player.max_polyphony = 4
	add_child(_scramble_click_player)


func _build_net_backdrop() -> void:
	var face_span := 3.0 * NET_CELL
	for face in range(CubeLogic.FACE_COUNT):
		var center := _get_net_face_center(face)
		var half := face_span * 0.5 + 4.0
		var box := Polygon2D.new()
		box.color = Color("#1A130D")
		box.polygon = PackedVector2Array([
			center + Vector2(-half, -half),
			center + Vector2(half, -half),
			center + Vector2(half, half),
			center + Vector2(-half, half),
		])
		_net_backdrop.add_child(box)

		var rim := Line2D.new()
		rim.width = 2.0
		rim.default_color = Color("#C89B3C")
		rim.closed = true
		rim.points = box.polygon
		_net_backdrop.add_child(rim)

		var lbl := Label.new()
		lbl.text = "%s (%s)" % [CubeLogic.FACE_LETTERS[face], CubeLogic.FACE_NAMES[face]]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
		lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
		lbl.add_theme_color_override("font_color", Color("#F2E4C6"))
		lbl.size = Vector2(face_span + 16.0, 15)
		var label_y := center.y - half - 15.0 if face != CubeLogic.Face.D else center.y + half + 2.0
		lbl.position = Vector2(center.x - (face_span + 16.0) * 0.5, label_y)
		_net_backdrop.add_child(lbl)


func _create_net_sticker_node(face: int, row: int, col: int) -> Dictionary:
	var is_vis := face in CubeLogic.VISIBLE_FACES
	var iso_corners: PackedVector2Array
	var iso_center := Vector2.ZERO

	if is_vis:
		iso_corners = _get_iso_sticker_quad(face, row, col, STICKER_MARGIN)
		iso_center = (iso_corners[0] + iso_corners[1] + iso_corners[2] + iso_corners[3]) * 0.25
	else:
		var h := NET_CELL * 0.35
		iso_corners = PackedVector2Array([
			Vector2(-h, -h),
			Vector2(h, -h),
			Vector2(h, h),
			Vector2(-h, h),
		])

	var iso_local := PackedVector2Array()
	for p in iso_corners:
		iso_local.append(p - iso_center)

	var net_corners := _get_net_sticker_quad(face, row, col)
	var net_center := (net_corners[0] + net_corners[1] + net_corners[2] + net_corners[3]) * 0.25
	var net_local := PackedVector2Array()
	for p in net_corners:
		net_local.append(p - net_center)

	var root := Node2D.new()
	root.position = iso_center
	root.visible = is_vis
	_net_stickers_layer.add_child(root)

	var fill := Polygon2D.new()
	fill.polygon = iso_local
	fill.color = Color.WHITE
	root.add_child(fill)

	var bevel := Line2D.new()
	bevel.width = 1.5
	bevel.default_color = Color(1, 1, 1, 0.26)
	bevel.points = PackedVector2Array([iso_local[0], iso_local[1]])
	root.add_child(bevel)

	var st_badge := ItemIcons.Icon.new()
	st_badge.size = Vector2(24, 24)
	st_badge.position = Vector2(-12, -12)
	st_badge.visible = false
	root.add_child(st_badge)

	var debuff_line1 := Line2D.new()
	debuff_line1.width = 2.2
	debuff_line1.default_color = Color("#C0392B", 0.72)
	debuff_line1.z_index = 2
	debuff_line1.visible = false
	debuff_line1.points = PackedVector2Array([iso_local[0].lerp(iso_local[2], 0.16), iso_local[0].lerp(iso_local[2], 0.84)])
	root.add_child(debuff_line1)

	var debuff_line2 := Line2D.new()
	debuff_line2.width = 2.2
	debuff_line2.default_color = Color("#C0392B", 0.72)
	debuff_line2.z_index = 2
	debuff_line2.visible = false
	debuff_line2.points = PackedVector2Array([iso_local[1].lerp(iso_local[3], 0.16), iso_local[1].lerp(iso_local[3], 0.84)])
	root.add_child(debuff_line2)

	var blind_lbl := Label.new()
	blind_lbl.text = "?"
	blind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blind_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	blind_lbl.size = Vector2(22, 18)
	blind_lbl.position = Vector2(-11, -9)
	blind_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	blind_lbl.add_theme_color_override("font_color", Color("#74B9FF"))
	blind_lbl.add_theme_color_override("font_outline_color", Color("#0B1016"))
	blind_lbl.add_theme_constant_override("outline_size", 3)
	blind_lbl.visible = false
	root.add_child(blind_lbl)

	var jam_lbl := Label.new()
	jam_lbl.text = "🔒"
	jam_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	jam_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	jam_lbl.size = Vector2(14, 14)
	jam_lbl.position = Vector2(-10, -10)
	jam_lbl.add_theme_font_size_override("font_size", 8)
	jam_lbl.add_theme_color_override("font_color", Color("#FF6B6B"))
	jam_lbl.visible = false
	root.add_child(jam_lbl)

	return {
		"root": root,
		"fill": fill,
		"bevel": bevel,
		"st_badge": st_badge,
		"blind_lbl": blind_lbl,
		"jam_lbl": jam_lbl,
		"debuff_line1": debuff_line1,
		"debuff_line2": debuff_line2,
		"debuffed": false,
		"iso_center": iso_center,
		"iso_local": iso_local,
		"net_center": net_center,
		"net_local": net_local,
		"base_color": Color.WHITE,
		"is_visible_iso": is_vis,
	}


func _build_net_lock_frames() -> void:
	for face in range(CubeLogic.FACE_COUNT):
		var c := _get_net_face_center(face)
		var half := 3.0 * NET_CELL * 0.5 + 3.0
		var pts := PackedVector2Array([
			c + Vector2(-half, -half),
			c + Vector2(half, -half),
			c + Vector2(half, half),
			c + Vector2(-half, half),
		])
		var cyan := Line2D.new()
		cyan.width = 4.5
		cyan.default_color = Color("#74EBD5", 0.92)
		cyan.closed = true
		cyan.points = pts
		cyan.visible = false
		_net_frames_layer.add_child(cyan)

		var gold := Line2D.new()
		gold.width = 2.0
		gold.default_color = Color("#F9CA24", 0.96)
		gold.closed = true
		gold.points = pts
		gold.visible = false
		_net_frames_layer.add_child(gold)
		_lock_frames_net[face] = {"cyan": cyan, "gold": gold}


func _build_lock_badges() -> void:
	for face in CubeLogic.VISIBLE_FACES:
		var badge := _LockBadgeNode.new()
		var center_quad := _get_iso_sticker_quad(face, 1, 1, 0.0)
		var center_pt := (center_quad[0] + center_quad[1] + center_quad[2] + center_quad[3]) * 0.25
		badge.position = center_pt
		badge.set_locked(false)
		_badges_layer.add_child(badge)
		_lock_badges[face] = badge


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		_cancel_active_gestures()


func is_unfolded() -> bool:
	return _is_unfolded


func set_unfolded(unfolded: bool) -> void:
	if _is_unfolded == unfolded:
		return
	_is_unfolded = unfolded
	_cancel_active_gestures()

	if _unfold_tween != null and _unfold_tween.is_valid():
		_unfold_tween.kill()

	var target := 1.0 if unfolded else 0.0
	_unfold_tween = create_tween()
	_unfold_tween.set_trans(Tween.TRANS_CUBIC)
	_unfold_tween.set_ease(Tween.EASE_IN_OUT)
	_unfold_tween.tween_method(_apply_unfold_pose, _unfold_t, target, UNFOLD_DURATION)


func _apply_unfold_pose(t: float) -> void:
	_unfold_t = t
	var show_net := t > 0.01
	_cube_3d_canvas.visible = not show_net
	_net_stickers_layer.visible = show_net
	_net_backdrop.visible = show_net
	_net_backdrop.modulate.a = clampf((t - 0.15) / 0.85, 0.0, 1.0)
	_net_frames_layer.visible = t > 0.80

	_badges_layer.visible = t < 0.02
	_badges_layer.modulate.a = 1.0 if t < 0.02 else 0.0

	if show_net:
		for face in range(CubeLogic.FACE_COUNT):
			var list: Array = _net_stickers.get(face, [])
			for entry in list:
				var root := entry["root"] as Node2D
				var fill := entry["fill"] as Polygon2D
				var bevel := entry["bevel"] as Line2D
				var is_vis_iso: bool = entry["is_visible_iso"]

				root.position = (entry["iso_center"] as Vector2).lerp(entry["net_center"], t)
				var iso_l: PackedVector2Array = entry["iso_local"]
				var net_l: PackedVector2Array = entry["net_local"]
				var cur_poly := PackedVector2Array()
				for k in range(4):
					cur_poly.append(iso_l[k].lerp(net_l[k], t))

				fill.polygon = cur_poly
				bevel.points = PackedVector2Array([cur_poly[0], cur_poly[1]])

				var base_col: Color = entry["base_color"]
				if bool(entry.get("debuffed", false)):
					base_col = base_col.lerp(Color("#4E5663"), 0.56)
				var shade: float = lerpf(FACE_SHADE.get(face, 1.0), 1.0, t)
				fill.color = Color(base_col.r * shade, base_col.g * shade, base_col.b * shade, 1.0)

				if entry.has("debuff_line1") and entry.has("debuff_line2"):
					var l1 := entry["debuff_line1"] as Line2D
					var l2 := entry["debuff_line2"] as Line2D
					l1.points = PackedVector2Array([cur_poly[0].lerp(cur_poly[2], 0.16), cur_poly[0].lerp(cur_poly[2], 0.84)])
					l2.points = PackedVector2Array([cur_poly[1].lerp(cur_poly[3], 0.16), cur_poly[1].lerp(cur_poly[3], 0.84)])

				if is_vis_iso:
					root.visible = true
					root.modulate.a = 1.0
					root.scale = Vector2.ONE
				else:
					root.visible = true
					root.modulate.a = clampf(t * 1.35, 0.0, 1.0)
					root.scale = Vector2.ONE * lerpf(0.55, 1.0, t)

	_refresh_lock_visuals()
	_cube_3d_canvas.queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _aim_active or _workshop_mode != "":
		_aim_pulse_time += delta * 5.4
		if _cube_3d_canvas != null:
			_cube_3d_canvas.queue_redraw()

	# Subtle 1930s idle hover/float when at rest; smoothly returns to zero when hovering or interacting.
	var want_idle := (
		_controls_enabled
		and not _is_unfolded
		and not _is_animating
		and not _scramble_animating
		and not _swipe_active
		and not _roll_drag_active
		and not _rot_active
		and not _aim_active
		and _workshop_mode == ""
	)
	if want_idle and get_viewport() != null:
		if is_pointer_over_cube(get_global_mouse_position()):
			want_idle = false
	var target_blend := 1.0 if want_idle else 0.0
	var blend_speed := 3.2 if want_idle else 10.0
	_idle_bob_blend = lerpf(_idle_bob_blend, target_blend, minf(1.0, delta * blend_speed))
	if _idle_bob_blend > 0.004 and not _is_unfolded:
		_idle_bob_time += delta * 1.45
		_idle_bob_offset = Vector2(
			cos(_idle_bob_time * 0.65) * 1.1 * _idle_bob_blend,
			sin(_idle_bob_time) * 3.6 * _idle_bob_blend
		)
	else:
		_idle_bob_offset = Vector2.ZERO
	_place_cube_canvas()
	if _badges_layer != null:
		_badges_layer.position = _idle_bob_offset


func _place_cube_canvas() -> void:
	if _cube_3d_canvas == null:
		return
	# The squash keeps the bottom corner of the cube on the mat.
	_cube_3d_canvas.scale = Vector2(1.0 + 0.030 * _pose_squash, 1.0 - 0.045 * _pose_squash)
	_cube_3d_canvas.position = _idle_bob_offset + Vector2(
		0.0,
		3.0 * CELL_SIZE * (1.0 - _cube_3d_canvas.scale.y) - _pose_lift
	)


func set_sticker_aim_mode(active: bool, sticker: Dictionary = {}) -> void:
	if active:
		_workshop_mode = ""
		_workshop_hover_face = -1
		_workshop_hover_idx = -1
		_clear_passive_cell_hover()
		_cancel_active_gestures()
		_aim_active = true
		_aim_sticker = sticker.duplicate(true)
		_aim_pulse_time = 0.0
		_update_aim_hover(get_local_mouse_position())
	else:
		_aim_active = false
		_aim_sticker = {}
		_aim_hover_face = -1
		_aim_hover_idx = -1
	if _cube_3d_canvas != null:
		_cube_3d_canvas.queue_redraw()


func set_workshop_pick_mode(active: bool, tool_id: String = "", color_id: int = 0) -> void:
	if active and tool_id != "":
		_aim_active = false
		_aim_sticker = {}
		_aim_hover_face = -1
		_aim_hover_idx = -1
		_clear_passive_cell_hover()
		_cancel_active_gestures()
		_workshop_mode = tool_id
		_workshop_color_id = color_id
		_workshop_hover_face = -1
		_workshop_hover_idx = -1
		_tweezers_first_face = -1
		_tweezers_first_idx = -1
		_aim_pulse_time = 0.0
		_update_workshop_hover(get_local_mouse_position(), get_global_mouse_position())
	else:
		_workshop_mode = ""
		_workshop_hover_face = -1
		_workshop_hover_idx = -1
		_tweezers_first_face = -1
		_tweezers_first_idx = -1
		_roll_drag_active = false
		cell_hover_info_changed.emit("", Vector2.ZERO)
	if _cube_3d_canvas != null:
		_cube_3d_canvas.queue_redraw()


func is_workshop_pick_mode() -> bool:
	return _workshop_mode != ""


func get_workshop_pick_mode() -> String:
	return _workshop_mode


func _is_workshop_cell_valid(face: int, idx: int) -> bool:
	if face < 0 or idx < 0:
		return false
	match _workshop_mode:
		RunManager.WORKSHOP_PLATE:
			return true
		RunManager.WORKSHOP_CORNER:
			return idx in [0, 2, 6, 8]
		RunManager.WORKSHOP_SCRAPER:
			var flat_idx := face * 9 + idx
			var has_st := flat_idx >= 0 and flat_idx < _stickers_cache.size() and not _stickers_cache[flat_idx].is_empty()
			if has_st:
				return true
			var has_color := flat_idx >= 0 and flat_idx < _cells_cache.size() and _cells_cache[flat_idx] != CubeLogic.COLOR_EMPTY
			return has_color
		RunManager.WORKSHOP_TWEEZERS:
			if _tweezers_first_face < 0:
				return true
			return CubeLogic.are_cells_orthogonal_neighbors_on_face(_tweezers_first_face, _tweezers_first_idx, face, idx)
		_:
			return false


func _update_workshop_hover(local_pos: Vector2, screen_pos: Vector2) -> void:
	if _workshop_mode == "" or _is_unfolded:
		if _workshop_hover_face != -1 or _workshop_hover_idx != -1:
			_workshop_hover_face = -1
			_workshop_hover_idx = -1
			cell_hover_info_changed.emit("", Vector2.ZERO)
			_cube_3d_canvas.queue_redraw()
		return
	var hit := _hit_test_iso(local_pos)
	var next_face := int(hit["face"]) if not hit.is_empty() else -1
	var next_idx := int(hit["index"]) if not hit.is_empty() else -1
	var tip := ""
	if next_face >= 0:
		var color_name := RunManager.get_color_display_name(_workshop_color_id)
		match _workshop_mode:
			RunManager.WORKSHOP_PLATE:
				tip = "Покрасить клетку в «%s»\nЛКМ — применить | ПКМ / WASD — вращать куб" % color_name
			RunManager.WORKSHOP_CORNER:
				if next_idx in [0, 2, 6, 8]:
					tip = "🧱 Покрасить все 3 наклейки этого угла в «%s»\nЛКМ — применить | ПКМ / WASD — вращать куб" % color_name
				else:
					tip = "⚠️ Выберите угловую клетку куба (края и центры не подходят)\nПКМ / WASD — вращать куб"
			RunManager.WORKSHOP_SCRAPER:
				var flat_idx := next_face * 9 + next_idx
				var st: Dictionary = _stickers_cache[flat_idx] if (flat_idx >= 0 and flat_idx < _stickers_cache.size()) else {}
				if not st.is_empty():
					var sid := String(st.get("id", ""))
					var def := StickerManager.get_sticker_def(sid)
					var sell_p := StickerManager.get_sticker_sell_price(st)
					var extra := " (+1 «Перемешать»)" if sid == StickerManager.ID_MASOCHIST else ""
					tip = "Продать наклейку «%s» за +%d мон.%s\nЛКМ — снять | ПКМ / WASD — вращать куб" % [
						String(def.get("name", "Наклейка")),
						sell_p,
						extra,
					]
				else:
					var cell_col := _cells_cache[flat_idx] if flat_idx < _cells_cache.size() else CubeLogic.COLOR_EMPTY
					if cell_col != CubeLogic.COLOR_EMPTY:
						tip = "Соскрести цветной слой в пустой чёрный квадрат\nЛКМ — соскрести | ПКМ / WASD — вращать куб"
					else:
						tip = "⚠️ Клетка уже пустая (чёрная) и без наклейки\nПКМ / WASD — вращать куб"
			RunManager.WORKSHOP_TWEEZERS:
				if _tweezers_first_face < 0:
					tip = "Магнитный пинцет: шаг 1/2 — выберите первую клетку\nЛКМ — выбрать | ПКМ / Esc — отмена"
				elif CubeLogic.are_cells_orthogonal_neighbors_on_face(_tweezers_first_face, _tweezers_first_idx, next_face, next_idx):
					tip = "Поменять местами выбранные клетки без траты хода\nЛКМ — обменять | ПКМ / Esc — сбросить выбор"
				elif next_face == _tweezers_first_face and next_idx == _tweezers_first_idx:
					tip = "Первая клетка выбрана — кликните по соседней по вертикали/горизонтали\nЛКМ / ПКМ / Esc — отменить выбор"
				else:
					tip = "⚠️ Можно обменять только с соседней клеткой на этой же грани\nПКМ / Esc — отменить выбор"
	if next_face != _workshop_hover_face or next_idx != _workshop_hover_idx:
		_workshop_hover_face = next_face
		_workshop_hover_idx = next_idx
		_cube_3d_canvas.queue_redraw()
	cell_hover_info_changed.emit(tip, screen_pos if tip != "" else Vector2.ZERO)


func is_sticker_aim_active() -> bool:
	return _aim_active


func _update_aim_hover(local_pos: Vector2) -> void:
	if not _aim_active or _is_unfolded or not _controls_enabled:
		if _aim_hover_face != -1 or _aim_hover_idx != -1:
			_aim_hover_face = -1
			_aim_hover_idx = -1
			sticker_aim_hovered.emit(-1, -1)
			_cube_3d_canvas.queue_redraw()
		return

	var hit := _hit_test_iso(local_pos)
	var next_face := int(hit["face"]) if not hit.is_empty() else -1
	var next_idx := int(hit["index"]) if not hit.is_empty() else -1
	if next_face != _aim_hover_face or next_idx != _aim_hover_idx:
		_aim_hover_face = next_face
		_aim_hover_idx = next_idx
		sticker_aim_hovered.emit(next_face, next_idx)
		_cube_3d_canvas.queue_redraw()


func set_debuffed_color(color_id: int) -> void:
	if _debuffed_color != color_id:
		_debuffed_color = color_id
		if _cube_ref != null:
			sync_from_cube(_cube_ref)
		elif _cube_3d_canvas != null:
			_cube_3d_canvas.queue_redraw()


func set_monochrome_mode(enabled: bool) -> void:
	if _monochrome_mode != enabled:
		_monochrome_mode = enabled
		if _cube_ref != null:
			sync_from_cube(_cube_ref)
		elif _cube_3d_canvas != null:
			_cube_3d_canvas.queue_redraw()


func set_blind_spot(face: int, revealed: bool = false) -> void:
	if _blind_spot_face != face or _blind_spot_revealed != revealed:
		_blind_spot_face = face
		_blind_spot_revealed = revealed
		if _cube_ref != null:
			sync_from_cube(_cube_ref)
		elif _cube_3d_canvas != null:
			_cube_3d_canvas.queue_redraw()


func set_blind_spot_revealed(revealed: bool) -> void:
	if _blind_spot_revealed != revealed:
		_blind_spot_revealed = revealed
		if _cube_ref != null:
			sync_from_cube(_cube_ref)
		elif _cube_3d_canvas != null:
			_cube_3d_canvas.queue_redraw()


func set_emp_active(enabled: bool) -> void:
	if _emp_active != enabled:
		_emp_active = enabled
		if _cube_ref != null:
			sync_from_cube(_cube_ref)
		elif _cube_3d_canvas != null:
			_cube_3d_canvas.queue_redraw()


func _to_monochrome(col: Color) -> Color:
	var lum := col.r * 0.299 + col.g * 0.587 + col.b * 0.114
	return Color(lum, lum, lum, col.a)


func sync_from_cube(cube: CubeLogic, run_mgr: RunManager = null) -> void:
	_cube_ref = cube
	if run_mgr != null:
		_run_mgr_ref = run_mgr
	_cells_cache = cube.cells.duplicate()
	_cell_bonuses_cache = cube.cell_chip_bonuses.duplicate()
	_jammed_cache = cube.jammed_cells.duplicate()
	_wrapped_cache = cube.wrapped_cells.duplicate()
	_stickers_cache.resize(CubeLogic.TOTAL_CELLS)
	for i in range(CubeLogic.TOTAL_CELLS):
		_stickers_cache[i] = cube.cell_stickers[i].duplicate(true)
	_locked_cache = cube.locked_faces.duplicate()

	for face in range(CubeLogic.FACE_COUNT):
		for i in range(mini(9, (_net_stickers.get(face, []) as Array).size())):
			_sync_net_cell(cube, face, i)

	_refresh_lock_visuals()
	_cube_3d_canvas.queue_redraw()


func _sync_net_cell(cube: CubeLogic, face: int, i: int) -> void:
	var entry: Dictionary = _net_stickers[face][i]
	var shade: float = lerpf(FACE_SHADE.get(face, 1.0), 1.0, _unfold_t)
	var is_blind := (_blind_spot_face == face and not _blind_spot_revealed)
	var color_id := cube.get_cell(face, i)
	var base_col := CubeLogic.get_color(color_id)
	var is_debuffed := (not is_blind and color_id >= 0 and _debuffed_color >= 0 and color_id == _debuffed_color)
	if is_blind:
		base_col = Color("#1B2838")
	elif _monochrome_mode:
		base_col = _to_monochrome(base_col)
	entry["base_color"] = base_col
	var is_covered := cube.wrapped_cells[face * CubeLogic.CELLS_PER_FACE + i] or Vector2i(face, i) in _crow_marks # by a bandage or a crow
	entry["debuffed"] = is_debuffed or is_covered
	var draw_col := base_col.lerp(Color("#4E5663"), 0.56) if entry["debuffed"] else base_col
	(entry["fill"] as Polygon2D).color = Color(draw_col.r * shade, draw_col.g * shade, draw_col.b * shade, 1.0)
	var has_st := not cube.get_cell_sticker(face, i).is_empty()
	if entry.has("debuff_line1") and entry.has("debuff_line2"):
		var show_cross := is_debuffed or is_covered or (_emp_active and has_st)
		(entry["debuff_line1"] as Line2D).visible = show_cross
		(entry["debuff_line2"] as Line2D).visible = show_cross
	if entry.has("blind_lbl"):
		(entry["blind_lbl"] as Label).visible = is_blind and not has_st
	if entry.has("jam_lbl"):
		(entry["jam_lbl"] as Label).visible = cube.is_cell_jammed(face, i)
	if entry.has("st_badge"):
		var badge := entry["st_badge"] as ItemIcons.Icon
		var st := cube.get_cell_sticker(face, i)
		if not st.is_empty():
			badge.show_item(String(st.get("id", "")), Color.WHITE, 0 if StickerManager.is_sticker_permanent(st) else int(st.get("timer", 0)))
			badge.modulate = Color(0.55, 0.55, 0.55, 0.72) if (is_debuffed or _emp_active) else Color.WHITE
			badge.visible = true
		else:
			badge.visible = false


func _refresh_lock_visuals() -> void:
	var show_net := _unfold_t > 0.80
	for face in CubeLogic.VISIBLE_FACES:
		var locked := _locked_cache[face]
		if _lock_badges.has(face):
			(_lock_badges[face] as _LockBadgeNode).set_locked(locked)
	for face in range(CubeLogic.FACE_COUNT):
		var locked := _locked_cache[face]
		var net_f: Dictionary = _lock_frames_net[face]
		(net_f["cyan"] as Line2D).visible = show_net and locked
		(net_f["gold"] as Line2D).visible = show_net and locked


func clear_highlights() -> void:
	for i in range(CubeLogic.TOTAL_CELLS):
		_sticker_glow[i] = Color(0, 0, 0, 0)
		_sticker_scale[i] = 1.0
	_cube_3d_canvas.queue_redraw()


func set_color_hover_highlight(color_id: int) -> void:
	if _hover_color_filter == color_id:
		return
	_hover_color_filter = color_id
	_cube_3d_canvas.queue_redraw()


func play_click_sound() -> void:
	if _click_player != null:
		_click_player.play()


func _get_sm() -> Node:
	if Engine.is_editor_hint():
		return null
	return get_node_or_null("/root/SettingsManager")


func _get_finish_duration() -> float:
	var sm := _get_sm()
	return sm.get_finish_duration() if sm != null else FINISH_ROTATE_DURATION


func _get_snap_back_duration() -> float:
	var sm := _get_sm()
	return sm.get_snap_back_duration() if sm != null else SNAP_BACK_DURATION


func _get_tween_transition() -> Tween.TransitionType:
	var sm := _get_sm()
	return sm.get_tween_transition() if sm != null else Tween.TRANS_BACK


func _get_drag_threshold() -> float:
	var sm := _get_sm()
	return sm.drag_threshold if sm != null else DRAG_COMMIT_ANGLE_DEG


func _get_drag_sensitivity() -> float:
	var sm := _get_sm()
	return sm.get_drag_sensitivity() if sm != null else 1.0


func set_queued_count(count: int) -> void:
	_queued_count = maxi(0, count)


func _get_effective_layer_duration() -> float:
	if _queued_count > 0:
		return QUEUE_FAST_LAYER_DURATION
	var sm := _get_sm()
	if sm != null:
		return clampf(sm.get_finish_duration() + 0.05, 0.09, 0.42)
	return FINISH_ROTATE_DURATION


func _get_effective_roll_duration() -> float:
	if _queued_count > 0:
		return QUEUE_FAST_ROLL_DURATION
	return ROLL_DURATION


## Completes a committed 90-degree 3D rotation smoothly from the current drag angle.
func play_layer_animation(is_slice: bool, target_id: int, clockwise: bool, updated_cube: CubeLogic) -> void:
	_is_animating = true
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	_badges_layer.visible = false
	clear_highlights()

	var info := _get_move_3d_params(is_slice, target_id, clockwise)
	_rot_active = true
	_rot_is_whole_cube = false
	_rot_axis = info["axis"]
	_rot_slice_coord = info["slice_coord"]
	_rot_blocked = false
	_rot_ready_rim = false
	_rot_highlight_color = Color(0, 0, 0, 0)

	var target_rad: float = info["angle_90_rad"]
	var start_rad := _rot_angle_rad
	if signf(start_rad) != 0.0 and signf(start_rad) != signf(target_rad):
		start_rad = 0.0

	var dur := _get_effective_layer_duration()
	var trans: Tween.TransitionType = Tween.TRANS_CUBIC if _queued_count > 0 else _get_tween_transition()

	var tw := create_tween()
	tw.set_trans(trans)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_rot_angle, start_rad, target_rad, dur)
	await tw.finished

	_rot_active = false
	_rot_angle_rad = 0.0
	_badges_layer.visible = _unfold_t < 0.02
	sync_from_cube(updated_cube)

	_is_animating = false
	animation_finished.emit()


## Smoothly rolls the entire 3D cube 90 degrees without spending a move.
func play_roll_animation(axis: int, clockwise: bool, updated_cube: CubeLogic) -> void:
	_is_animating = true
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	_badges_layer.visible = false
	clear_highlights()

	_rot_active = true
	_rot_is_whole_cube = true
	_rot_axis = axis
	_rot_slice_coord = 0
	_rot_blocked = false
	_rot_ready_rim = false
	_rot_highlight_color = Color(0, 0, 0, 0)

	var dur := _get_effective_roll_duration()
	var trans: Tween.TransitionType = Tween.TRANS_CUBIC if _queued_count > 0 else Tween.TRANS_BACK
	var target_rad := -PI * 0.5 if clockwise else PI * 0.5
	var tw := create_tween()
	tw.set_trans(trans)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_rot_angle, 0.0, target_rad, dur)
	await tw.finished

	_rot_active = false
	_rot_is_whole_cube = false
	_rot_angle_rad = 0.0
	_badges_layer.visible = _unfold_t < 0.02
	sync_from_cube(updated_cube)

	_is_animating = false
	animation_finished.emit()


## Plays the whole scramble as one motion: the cube rises, makes a full turn while its layers
## turn one after another, slows down and lands. It ends in the exact pose it started from.
func play_scramble_sequence(start_cube: CubeLogic, history: Array[Dictionary], final_cube: CubeLogic) -> void:
	_is_animating = true
	_scramble_animating = true
	_cancel_active_gestures()
	clear_highlights()

	if _is_unfolded or history.is_empty():
		await _play_net_scramble(final_cube)
	else:
		if _land_tween != null and _land_tween.is_valid():
			_land_tween.kill()
		_pose_squash = 0.0
		_scramble_sim = start_cube.clone()
		_scramble_sim.clear_locks()
		_scramble_history = history
		_scramble_done = 0
		_scramble_spin = TAU if randf() < 0.5 else -TAU
		sync_from_cube(_scramble_sim)
		_begin_scramble_turn()

		var tw := create_tween()
		tw.tween_method(
			_set_scramble_time, 0.0, 1.0,
			SCRAMBLE_BASE_DURATION + SCRAMBLE_TURN_DURATION * float(history.size())
		)
		await tw.finished

		_rot_active = false
		_rot_angle_rad = 0.0
		_scramble_sim = null
		_scramble_history = []
		_set_pose(Basis.IDENTITY)
		_pose_lift = 0.0
		sync_from_cube(final_cube)
		_play_scramble_landing()

	_scramble_animating = false
	_is_animating = false
	animation_finished.emit()


func _begin_scramble_turn() -> void:
	var step := _scramble_history[_scramble_done]
	var info := _get_move_3d_params(false, int(step["face"]), bool(step["clockwise"]))
	_rot_active = true
	_rot_is_whole_cube = false
	_rot_axis = info["axis"]
	_rot_slice_coord = info["slice_coord"]
	_rot_angle_rad = 0.0
	_rot_blocked = false
	_rot_ready_rim = false
	_rot_highlight_color = Color(0, 0, 0, 0)


## Sets the scramble to the moment t (0..1): layer turns, turn of the whole cube and lift.
func _set_scramble_time(t: float) -> void:
	var total := _scramble_history.size()
	var progress := _scramble_progress(t) * float(total)
	var turn_ended := false
	while _scramble_done < total - 1 and progress >= float(_scramble_done + 1):
		var step := _scramble_history[_scramble_done]
		_scramble_sim.rotate_layer(int(step["face"]), bool(step["clockwise"]))
		_scramble_done += 1
		turn_ended = true
	if turn_ended:
		sync_from_cube(_scramble_sim)
		_begin_scramble_turn()
		_play_scramble_click(t)

	# Half of the easing is kept inside a turn: layers stay readable, but never come to a stop.
	var f := clampf(progress - float(_scramble_done), 0.0, 1.0)
	var cur := _scramble_history[_scramble_done]
	var info := _get_move_3d_params(false, int(cur["face"]), bool(cur["clockwise"]))
	_rot_angle_rad = float(info["angle_90_rad"]) * lerpf(f, smoothstep(0.0, 1.0, f), 0.5)

	var spin := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
	var tilt := pow(sin(PI * t), 2.0) * SCRAMBLE_TILT_RAD
	_set_pose(Basis(CAM_RIGHT, tilt) * Basis(Vector3.UP, spin * _scramble_spin))
	# Rises softly, falls like a thing with weight.
	var fall := clampf((t - 0.80) / 0.20, 0.0, 1.0)
	_pose_lift = SCRAMBLE_LIFT_PX * smoothstep(0.0, 0.30, t) * (1.0 - fall * fall)
	_place_cube_canvas()

	_rim_alpha = 1.0 - smoothstep(0.0, 0.08, t)
	_badges_layer.modulate.a = _rim_alpha
	_badges_layer.visible = _rim_alpha > 0.01
	_cube_3d_canvas.queue_redraw()


## Share of the turns done at the moment t: speeds up, holds the speed, slows down. No jumps in speed.
func _scramble_progress(t: float) -> float:
	var top_speed := 1.0 / (1.0 - 0.5 * (SCRAMBLE_SPEED_UP + SCRAMBLE_SLOW_DOWN))
	if t < SCRAMBLE_SPEED_UP:
		return top_speed * t * t / (2.0 * SCRAMBLE_SPEED_UP)
	if t > 1.0 - SCRAMBLE_SLOW_DOWN:
		return 1.0 - top_speed * (1.0 - t) * (1.0 - t) / (2.0 * SCRAMBLE_SLOW_DOWN)
	return top_speed * (t - 0.5 * SCRAMBLE_SPEED_UP)


func _set_pose(pose: Basis) -> void:
	_pose = pose
	var inv := pose.transposed()
	_cam_right = inv * CAM_RIGHT
	_cam_up = inv * CAM_UP
	_cam_eye = inv * CAM_EYE


func _play_scramble_landing() -> void:
	_play_scramble_click(1.0)
	shake_requested.emit(1.6, 16.0)
	for side: float in [-1.0, 1.0]:
		_spawn_retro_sparkles(Vector2(side * 62.0, 104.0), Color("#E8C878"), 3, 26.0)
	_badges_layer.visible = _unfold_t < 0.02
	_land_tween = create_tween()
	_land_tween.set_parallel(true)
	_land_tween.tween_method(func(v: float) -> void:
		_pose_squash = sin(v * TAU * 1.25) * pow(1.0 - v, 2.0) * 1.6
		_place_cube_canvas()
	, 0.0, 1.0, SCRAMBLE_LAND_DURATION)
	_land_tween.tween_method(func(v: float) -> void:
		_rim_alpha = v
		_badges_layer.modulate.a = v
		_cube_3d_canvas.queue_redraw()
	, 0.0, 1.0, 0.22)


## Clicks follow the turns: quieter and higher at full speed, a low one for the last turn.
func _play_scramble_click(t: float) -> void:
	if _scramble_click_player == null:
		return
	var fast := sin(PI * clampf(t, 0.0, 1.0))
	_scramble_click_player.pitch_scale = 0.86 + 0.34 * fast + randf_range(-0.05, 0.05)
	_scramble_click_player.volume_db = lerpf(-6.0, -13.0, fast)
	_scramble_click_player.play()


## Softly pulses newly formed combinations (used right after Scramble completes).
func highlight_preview_combos(eval_result: Dictionary) -> void:
	var major_list: Array = eval_result.get("major_patterns", [])
	var pair_list: Array = eval_result.get("pair_patterns", [])
	for p in major_list:
		_pulse_pattern_cells(int(p["face"]), p["cells"], Color("#F9CA24", 0.72), 0.30, 1.11)
	for p in pair_list:
		_pulse_pattern_cells(int(p["face"]), p["cells"], Color("#70A1FF", 0.60), 0.25, 1.07)
	if major_list.is_empty() and pair_list.is_empty():
		return
	var tw := create_tween()
	tw.tween_interval(0.36)
	tw.tween_method(func(keep: float) -> void:
		if _is_animating:
			return
		for i in range(CubeLogic.TOTAL_CELLS):
			_sticker_glow[i].a = minf(_sticker_glow[i].a, keep)
		_cube_3d_canvas.queue_redraw()
	, 0.30, 0.0, 0.22)
	tw.tween_callback(func() -> void:
		if not _is_animating:
			clear_highlights()
	)


## Scramble seen on the unfolded net: a diagonal wave turns every cell over to its new colour.
func _play_net_scramble(updated_cube: CubeLogic) -> void:
	var from_x := INF
	var to_x := -INF
	for face in range(CubeLogic.FACE_COUNT):
		for entry in _net_stickers[face]:
			var c: Vector2 = entry["net_center"]
			from_x = minf(from_x, c.x + c.y)
			to_x = maxf(to_x, c.x + c.y)

	var half := SCRAMBLE_NET_FLIP_DURATION * 0.5
	var tw := create_tween()
	tw.set_parallel(true)
	for face in range(CubeLogic.FACE_COUNT):
		for i in range(9):
			var entry: Dictionary = _net_stickers[face][i]
			var root := entry["root"] as Node2D
			var c: Vector2 = entry["net_center"]
			var delay := SCRAMBLE_NET_WAVE_DELAY * inverse_lerp(from_x, to_x, c.x + c.y)
			tw.tween_property(root, "scale:x", 0.0, half).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.tween_callback(_sync_net_cell.bind(updated_cube, face, i)).set_delay(delay + half)
			tw.tween_property(root, "scale:x", 1.0, half).from(0.0).set_delay(delay + half).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in range(5):
		tw.tween_callback(_play_scramble_click.bind(0.2 * float(k))).set_delay(SCRAMBLE_NET_WAVE_DELAY * 0.25 * float(k) + half * 0.5)
	await tw.finished
	for face in range(CubeLogic.FACE_COUNT):
		for entry in _net_stickers[face]:
			(entry["root"] as Node2D).scale = Vector2.ONE
	sync_from_cube(updated_cube)


func _set_rot_angle(angle_rad: float) -> void:
	_rot_angle_rad = angle_rad
	_cube_3d_canvas.queue_redraw()


func request_score_wave_skip() -> void:
	_score_wave_skip = true


func cancel_score_wave() -> void:
	_score_wave_skip = true
	_score_wave_cancelled = true
	_is_animating = false


func _wait_skippable(duration: float) -> void:
	if _score_wave_skip or _score_wave_cancelled or duration <= 0.0:
		return
	var elapsed := 0.0
	var tree := get_tree()
	while elapsed < duration and not _score_wave_skip and not _score_wave_cancelled and is_inside_tree():
		var dt := minf(0.025, duration - elapsed)
		await tree.create_timer(dt).timeout
		elapsed += dt


## Runs the cascading scoring animation sequentially across Prism, Major Combos + Extra Cells, Pairs, and Stickers.
func play_score_wave(eval_result: Dictionary, fast_mode: bool = false) -> void:
	_is_animating = true
	_score_wave_skip = fast_mode
	_score_wave_cancelled = false
	clear_highlights()

	var cascade: Array[Dictionary] = []

	# 1. Prism wild morphs that contributed to combos
	for pt in eval_result.get("prism_triggers", []):
		cascade.append({
			"face": int(pt["face"]),
			"cells": [int(pt["index"])],
			"chips": 0,
			"mult": 0.0,
			"color": Color("#D980FA"),
			"popup": "Призма",
			"item": StickerManager.ID_PRISM,
			"banner": "Призма (%s)!" % String(pt.get("face_name", "Грань")),
			"scale": 1.20,
			"shake": 0.0,
		})

	# 2. Major combos + sequential Extra Cells (+0.1, +0.2, ...)
	for p in eval_result.get("major_patterns", []):
		var face: int = int(p["face"])
		var face_name: String = String(p["face_name"])
		var p_type := String(p.get("type", ""))
		var p_shake := 0.0
		var p_decay := 10.5
		match p_type:
			"full_face":
				p_shake = 11.0
				p_decay = 9.0
			"ring":
				p_shake = 8.5
				p_decay = 10.0
			"double_row":
				p_shake = 7.0
				p_decay = 11.0
			"cross":
				p_shake = 5.5
				p_decay = 12.0

		var extras: Array = p.get("extra_cells", [])
		if extras.is_empty():
			var p_chips := int(p["chips"])
			var p_mult := float(p["mult"])
			var pop_str := "+%d  +%s×" % [p_chips, Scorer.format_mult(p_mult)] if p_mult > 0.01 else "+%d" % p_chips
			cascade.append({
				"face": face,
				"cells": p["cells"],
				"chips": p_chips,
				"mult": p_mult,
				"color": Color("#F9CA24"),
				"popup": pop_str,
				"banner": "%s (%s)!" % [String(p["label"]), face_name],
				"scale": 1.16,
				"shake": p_shake,
				"shake_decay": p_decay,
			})
		else:
			var k := extras.size()
			var ex_chips := k * Scorer.EXTRA_CELL_CHIPS
			var ex_mult := Scorer._extra_cells_mult_bonus(k)
			var base_chips := int(p["chips"]) - ex_chips
			var base_mult := Scorer._round_tenth(float(p["mult"]) - ex_mult)
			var base_cells: Array = p.get("base_cells", p["cells"])
			var base_title := String(p.get("base_label", p["label"]))
			var b_pop := "+%d  +%s×" % [base_chips, Scorer.format_mult(base_mult)] if base_mult > 0.01 else "+%d" % base_chips
			cascade.append({
				"face": face,
				"cells": base_cells,
				"chips": base_chips,
				"mult": base_mult,
				"color": Color("#F9CA24"),
				"popup": b_pop,
				"banner": "%s (%s)!" % [base_title, face_name],
				"scale": 1.16,
				"shake": p_shake,
				"shake_decay": p_decay,
			})
			for ei in range(k):
				var step_m := Scorer._round_tenth(Scorer.EXTRA_CELL_MULT * float(ei + 1))
				var step_m_str := Scorer.format_mult(step_m)
				cascade.append({
					"face": face,
					"cells": [int(extras[ei])],
					"chips": Scorer.EXTRA_CELL_CHIPS,
					"mult": step_m,
					"color": Color("#FFD32A"),
					"popup": "+%d  +%s×" % [Scorer.EXTRA_CELL_CHIPS, step_m_str],
					"banner": "Доп. клетка (%s) +%s×" % [face_name, step_m_str],
					"scale": 1.15,
					"shake": 0.0,
				})

	# 3. Pairs
	for p in eval_result.get("pair_patterns", []):
		var p_chips := int(p["chips"])
		var p_mult := float(p.get("mult", 0.0))
		var pop_str := "+%d  +%s×" % [p_chips, Scorer.format_mult(p_mult)] if p_mult > 0.01 else "+%d" % p_chips
		cascade.append({
			"face": int(p["face"]),
			"cells": p["cells"],
			"chips": p_chips,
			"mult": p_mult,
			"color": Color("#70A1FF"),
			"popup": pop_str,
			"banner": "Пара (%s) +%d" % [String(p["face_name"]), p_chips],
			"scale": 1.12,
			"shake": 0.0,
		})

	# 4. Active special stickers (Rook, Bishop, Doublet, Lightning)
	for sb in eval_result.get("sticker_bonuses", []):
		var sid := String(sb.get("id", StickerManager.ID_LIGHTNING))
		var pulse_col := Color("#FFE600")
		if sid == StickerManager.ID_ROOK:
			pulse_col = Color("#48DBFB")
		elif sid == StickerManager.ID_BISHOP:
			pulse_col = Color("#2ED573")
		elif sid == StickerManager.ID_DOUBLET:
			pulse_col = Color("#F9CA24")
		var sb_chips := int(sb["chips"])
		var sb_mult := float(sb.get("mult", 0.0))
		cascade.append({
			"face": int(sb["face"]),
			"cells": sb["cells"],
			"chips": sb_chips,
			"mult": sb_mult,
			"color": pulse_col,
			"item": sid,
			"banner": "%s (%s)!" % [String(sb["label"]), String(sb["face_name"])],
			"scale": 1.15,
			"shake": 7.5 if sid == StickerManager.ID_LIGHTNING else 4.0,
			"shake_decay": 10.5,
		})

	var n := cascade.size()
	var step_delay := 0.17 if n <= 4 else (0.145 if n <= 7 else clampf(1.05 / float(n), 0.085, 0.13))
	var running_chips := 0
	var running_mult: float = Scorer.BASE_MULT

	for step in cascade:
		if _score_wave_cancelled:
			_is_animating = false
			return
		var face: int = int(step["face"])
		var cells: Array = step["cells"]
		running_chips += int(step["chips"])
		running_mult = Scorer._round_tenth(running_mult + float(step["mult"]))

		var glow_col: Color = step["color"]
		_pulse_pattern_cells(face, cells, Color(glow_col, 0.88), 0.25, float(step.get("scale", 1.15)))
		if not _score_wave_skip:
			var center := _get_cells_centroid_iso(face, cells)
			_spawn_cascade_popup(center, step)
			var sh := float(step.get("shake", 0.0))
			if sh > 0.0:
				shake_requested.emit(sh, float(step.get("shake_decay", 10.5)))

		score_step_updated.emit(running_chips, running_mult, String(step["banner"]))
		if not _score_wave_skip:
			await _wait_skippable(step_delay)

	if _score_wave_cancelled:
		_is_animating = false
		return

	var final_chips: int = int(eval_result.get("total_chips", running_chips))
	var final_mult: float = float(eval_result.get("total_mult", running_mult))
	if final_chips != running_chips or absf(final_mult - running_mult) > 0.01:
		score_step_updated.emit(final_chips, final_mult, "")

	if not cascade.is_empty() and not _score_wave_skip:
		await _wait_skippable(0.12)
	_is_animating = false


func play_bomb_ticks(decremented: Array) -> void:
	for item in decremented:
		if String(item.get("id", "")) != StickerManager.ID_BOMB:
			continue
		var rem := int(item.get("timer", 0))
		if rem <= 0:
			continue
		var bf := int(item.get("face", -1))
		var bi := int(item.get("index", -1))
		if bf in CubeLogic.VISIBLE_FACES and bi >= 0 and bi < CubeLogic.CELLS_PER_FACE:
			var sc := _get_cells_centroid_iso(bf, [bi])
			_pulse_pattern_cells(bf, [bi], Color("#FF9F43", 0.72), 0.0, 1.12)
			_spawn_score_popup(sc, str(rem), Color("#FFD32A"), StickerManager.ID_BOMB)


func play_lightning_discharge(discharge_info: Dictionary) -> void:
	var discharges: Array = discharge_info.get("discharges", [])
	if discharges.is_empty():
		return
	_is_animating = true
	shake_requested.emit(8.5, 9.5)
	for trig in discharges:
		var src_face: int = trig["face"]
		var src_idx: int = trig["index"]
		if src_face in CubeLogic.VISIBLE_FACES:
			var c := _get_cells_centroid_iso(src_face, [src_idx])
			_pulse_pattern_cells(src_face, [src_idx], Color("#FF4757", 0.90), 0.0, 1.18)
			_spawn_retro_sparkles(c, Color("#FFE600"), 6, 28.0)
			_spawn_score_popup(c, "РАЗРЯД!", Color("#FF6B6B"), StickerManager.ID_LIGHTNING)
		for t in trig.get("targets", []):
			var tf: int = t["face"]
			var ti: int = t["index"]
			if tf in CubeLogic.VISIBLE_FACES:
				var tc := _get_cells_centroid_iso(tf, [ti])
				_pulse_pattern_cells(tf, [ti], Color("#FF1744", 0.85), 0.0, 1.14)
				_spawn_retro_sparkles(tc, Color("#FF9F43"), 3, 18.0)
				_spawn_score_popup(tc, "× СРЫВ", Color("#FF4757"))
	await get_tree().create_timer(0.32).timeout
	clear_highlights()
	_is_animating = false


func play_bomb_explosion(explosion_info: Dictionary) -> void:
	var explosions: Array = explosion_info.get("explosions", [])
	if explosions.is_empty():
		return
	_is_animating = true
	_score_wave_cancelled = false
	shake_requested.emit(14.0, 8.0)
	for expl in explosions:
		var src_face: int = int(expl["face"])
		var src_idx: int = int(expl["index"])
		if src_face in CubeLogic.VISIBLE_FACES:
			var sc := _get_cells_centroid_iso(src_face, [src_idx])
			_pulse_pattern_cells(src_face, [src_idx], Color("#FF9F43", 0.96), 0.0, 1.24)
			_spawn_retro_sparkles(sc, Color("#FF9F43"), 7, 34.0)
			_spawn_score_popup(sc, "💥 БУМ! (+5)", Color("#FF9F43"))
		await _wait_skippable(0.08)
		for t in expl.get("targets", []):
			if _score_wave_cancelled:
				_is_animating = false
				return
			var tf: int = int(t["face"])
			var ti: int = int(t["index"])
			if tf == src_face and ti == src_idx:
				continue
			if tf in CubeLogic.VISIBLE_FACES:
				var tc := _get_cells_centroid_iso(tf, [ti])
				_pulse_pattern_cells(tf, [ti], Color("#FF6B6B", 0.92), 0.0, 1.18)
				_spawn_retro_sparkles(tc, Color("#FFD32A"), 4, 22.0)
				_spawn_score_popup(tc, "+5 🔥", Color("#FFD32A"))
			await _wait_skippable(0.05)
	await _wait_skippable(0.24)
	clear_highlights()
	_is_animating = false


func play_tweezers_swap(cube: CubeLogic, face: int, idx_a: int, idx_b: int, run_mgr: RunManager = null) -> void:
	sync_from_cube(cube, run_mgr)
	play_click_sound()
	shake_requested.emit(3.5, 14.0)
	if face in CubeLogic.VISIBLE_FACES:
		var qa := _get_cells_centroid_iso(face, [idx_a])
		var qb := _get_cells_centroid_iso(face, [idx_b])
		_pulse_pattern_cells(face, [idx_a, idx_b], Color("#38BDF8", 0.92), 0.0, 1.20)
		_spawn_retro_sparkles(qa, Color("#38BDF8"), 4, 22.0)
		_spawn_retro_sparkles(qb, Color("#F9CA24"), 4, 22.0)
		_spawn_score_popup((qa + qb) * 0.5, "ОБМЕН", Color("#74EBD5"), RunManager.WORKSHOP_TWEEZERS)


func play_boss_phase_transition(new_phase: int) -> void:
	var phase_col := Color("#A855F7") if new_phase == 2 else Color("#FF6B6B")
	shake_requested.emit(9.0, 9.5)
	_spawn_retro_sparkles(Vector2(0, -18), phase_col, 8, 52.0)
	_spawn_retro_sparkles(Vector2(0, -18), Color("#F9CA24"), 5, 38.0)
	_spawn_score_popup(Vector2(0, -48), "👑 ФАЗА %d/3!" % new_phase, Color("#FFE600"))


func _spawn_retro_sparkles(local_pos: Vector2, primary_col: Color, count: int = 6, radius: float = 28.0) -> void:
	var use_external := (_external_popups_layer != null and is_instance_valid(_external_popups_layer))
	var host: Node = _external_popups_layer if use_external else (_popups_layer as Node)
	if host == null:
		return
	var base_origin := to_global(local_pos) if use_external else local_pos
	for i in range(count):
		var angle := (TAU * float(i) / maxf(1.0, float(count))) + randf_range(-0.28, 0.28)
		var dist := radius * randf_range(0.55, 1.15)
		var sz := randf_range(7.0, 11.5)
		var fill_col := primary_col.lerp(Color("#FFF8E1"), 0.35 if (i % 2 == 0) else 0.12)
		var sp := _RetroSparkleControl.new(sz, fill_col)
		sp.position = base_origin - Vector2(sz, sz)
		host.add_child(sp)
		var dest := sp.position + Vector2(cos(angle) * dist, sin(angle) * dist - randf_range(6.0, 14.0))
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position", dest, randf_range(0.32, 0.46)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", randf_range(-0.9, 0.9), 0.42)
		tw.tween_property(sp, "scale", Vector2(1.15, 1.15), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", Vector2(0.1, 0.1), 0.28).set_delay(0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(sp, "modulate:a", 0.0, 0.20).set_delay(0.22)
		tw.chain().tween_callback(sp.queue_free)


func play_masochist_triggers(triggers: Array) -> void:
	if triggers.is_empty():
		return
	_is_animating = true
	shake_requested.emit(9.5, 9.0)
	for trig in triggers:
		var tf := int(trig.get("face", -1))
		var ti := int(trig.get("index", -1))
		if tf in CubeLogic.VISIBLE_FACES and ti >= 0 and ti < CubeLogic.CELLS_PER_FACE:
			var sc := _get_cells_centroid_iso(tf, [ti])
			_pulse_pattern_cells(tf, [ti], Color("#FF4D6D", 0.96), 0.0, 1.22)
			_spawn_score_popup(sc, "+1 ХОД +1 ПЕР.", Color("#FF8A9A"), StickerManager.ID_MASOCHIST)
	await get_tree().create_timer(0.36).timeout
	clear_highlights()
	_is_animating = false


func _get_cells_centroid_iso(face: int, cells: Array) -> Vector2:
	if cells.is_empty():
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for idx in cells:
		var q := _get_iso_sticker_quad(face, floori(float(idx) / 3.0), idx % 3, 0.0)
		sum += (q[0] + q[1] + q[2] + q[3]) * 0.25
	return sum / float(cells.size())


func _pulse_pattern_cells(face: int, cells: Array, glow_col: Color, settle_alpha: float, peak_scale: float) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	for idx in cells:
		var flat_idx := face * 9 + int(idx)
		_sticker_glow[flat_idx] = glow_col
		tw.tween_method(func(val: float) -> void:
			_sticker_scale[flat_idx] = val
			_cube_3d_canvas.queue_redraw()
		, 1.0, peak_scale, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(val: float) -> void:
			_sticker_scale[flat_idx] = val
			_cube_3d_canvas.queue_redraw()
		, peak_scale, 1.0, 0.16).set_delay(0.09).set_trans(Tween.TRANS_CUBIC)
		tw.tween_method(func(a: float) -> void:
			_sticker_glow[flat_idx].a = a
			_cube_3d_canvas.queue_redraw()
		, glow_col.a, settle_alpha, 0.24).set_delay(0.09)


func set_popups_layer(layer: Control) -> void:
	_external_popups_layer = layer


func is_cube_dragging() -> bool:
	return _swipe_active or _roll_drag_active


func is_pointer_over_cube(global_pos: Vector2) -> bool:
	if _is_unfolded or not is_visible_in_tree():
		return false
	var local_pos := to_local(global_pos)
	if not _hit_test_iso(local_pos).is_empty():
		return true
	for face in CubeLogic.VISIBLE_FACES:
		if _lock_badges.has(face):
			var badge_pos := (_lock_badges[face] as Node2D).position
			if local_pos.distance_to(badge_pos) <= LOCK_BADGE_RADIUS + 4.0:
				return true
	return false


func _spawn_cascade_popup(local_pos: Vector2, step: Dictionary) -> void:
	var chips_val := int(step.get("chips", 0))
	var mult_val := float(step.get("mult", 0.0))
	var font_sz := VintageTheme.SIZE_TITLE
	var glow_col: Color = step.get("color", Color("#45A6FF"))
	if chips_val <= 0 and mult_val <= 0.01:
		_spawn_score_popup(local_pos, String(step.get("popup", "")), glow_col, String(step.get("item", "")))
		return

	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 5)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(180, 32)
	box.size = Vector2(180, 32)
	box.pivot_offset = Vector2(90, 16)
	box.scale = Vector2(0.7, 0.7)

	if step.has("item"):
		box.add_child(ItemIcons.Icon.new(String(step["item"]), 36.0))

	if chips_val > 0:
		var c_lbl := Label.new()
		c_lbl.text = "+%d" % chips_val
		c_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		VintageTheme.style_chip_label(c_lbl, true, 0)
		c_lbl.add_theme_font_size_override("font_size", font_sz)
		box.add_child(c_lbl)

	if mult_val > 0.01:
		var m_lbl := Label.new()
		m_lbl.text = "+%s×" % Scorer.format_mult(mult_val)
		m_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		VintageTheme.style_mult_label(m_lbl, true, 0)
		m_lbl.add_theme_font_size_override("font_size", font_sz)
		box.add_child(m_lbl)

	if _external_popups_layer != null and is_instance_valid(_external_popups_layer):
		box.position = to_global(local_pos) - Vector2(90, 19)
		_external_popups_layer.add_child(box)
	else:
		box.position = local_pos - Vector2(90, 19)
		_popups_layer.add_child(box)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(box, "scale", Vector2(1.12, 1.12), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "scale", Vector2.ONE, 0.14).set_delay(0.09)
	tw.tween_property(box, "position:y", box.position.y - 26.0, 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 0.0, 0.18).set_delay(0.28)
	tw.chain().tween_callback(box.queue_free)


func _spawn_score_popup(local_pos: Vector2, text: String, color: Color, item_id: String = "") -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_TITLE)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color("#0C0805", 0.94))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	if item_id != "":
		var icon := ItemIcons.Icon.new(item_id)
		icon.size = Vector2(38, 38)
		var text_width := VintageTheme.PIXEL_BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, VintageTheme.SIZE_TITLE).x
		icon.position = Vector2((maxf(140.0, text_width) - text_width) * 0.5 - 42.0, -4.0)
		lbl.add_child(icon)
	lbl.size = Vector2(140, 30)
	lbl.pivot_offset = Vector2(70, 15)
	lbl.scale = Vector2(0.7, 0.7)

	if _external_popups_layer != null and is_instance_valid(_external_popups_layer):
		lbl.position = to_global(local_pos) - Vector2(70, 18)
		_external_popups_layer.add_child(lbl)
	else:
		lbl.position = local_pos - Vector2(70, 18)
		_popups_layer.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2(1.10, 1.10), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.14).set_delay(0.09)
	tw.tween_property(lbl, "position:y", lbl.position.y - 24.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.18).set_delay(0.26)
	tw.chain().tween_callback(lbl.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _scramble_animating:
		return

	# Aiming mode: Esc or RMB cancels selection; hover previews zones; LMB places sticker.
	if _aim_active:
		if _is_animating:
			return
		if event is InputEventKey and event.pressed and not event.echo:
			if (event as InputEventKey).keycode == Key.KEY_ESCAPE:
				set_sticker_aim_mode(false)
				sticker_aim_cancelled.emit()
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseMotion:
			_update_aim_hover(to_local((event as InputEventMouseMotion).position))
			return
		if event is InputEventMouseButton:
			var mb_aim := event as InputEventMouseButton
			var local_aim := to_local(mb_aim.position)
			if mb_aim.button_index == MOUSE_BUTTON_RIGHT and mb_aim.pressed:
				set_sticker_aim_mode(false)
				sticker_aim_cancelled.emit()
				get_viewport().set_input_as_handled()
				return
			if mb_aim.button_index == MOUSE_BUTTON_LEFT and mb_aim.pressed and not _is_unfolded and _controls_enabled:
				var hit_aim := _hit_test_iso(local_aim)
				if not hit_aim.is_empty():
					sticker_place_requested.emit(int(hit_aim["face"]), int(hit_aim["index"]))
					get_viewport().set_input_as_handled()
					return
		return

	# Workshop pick mode (Plate, Corner 3x1, Scraper, Magnetic Tweezers):
	# allows free RMB / WASD cube rotation + LMB apply; RMB click or Esc cancels Tweezers selection or tool mode.
	if _workshop_mode != "":
		if _is_animating:
			return
		if event is InputEventKey and event.pressed and not event.echo:
			var key_w := event as InputEventKey
			if key_w.keycode == Key.KEY_ESCAPE:
				if _workshop_mode == RunManager.WORKSHOP_TWEEZERS and _tweezers_first_face >= 0:
					_tweezers_first_face = -1
					_tweezers_first_idx = -1
					_update_workshop_hover(get_local_mouse_position(), get_global_mouse_position())
					_cube_3d_canvas.queue_redraw()
				else:
					set_workshop_pick_mode(false)
					workshop_pick_cancelled.emit()
				get_viewport().set_input_as_handled()
				return
			if not _is_unfolded and _try_handle_keyboard_roll(key_w):
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseMotion:
			var mm_w := event as InputEventMouseMotion
			var local_w := to_local(mm_w.position)
			if _roll_drag_active:
				var delta_w := local_w - _roll_drag_start
				if delta_w.length() >= 34.0:
					_roll_drag_active = false
					if absf(delta_w.x) >= absf(delta_w.y):
						cube_roll_requested.emit(RollAxis.Y, delta_w.x < 0.0)
					else:
						cube_roll_requested.emit(RollAxis.X, delta_w.y < 0.0)
					get_viewport().set_input_as_handled()
			elif not _rot_active:
				_update_workshop_hover(local_w, mm_w.position)
			return
		if event is InputEventMouseButton:
			var mb_w := event as InputEventMouseButton
			var local_wb := to_local(mb_w.position)
			if mb_w.button_index == MOUSE_BUTTON_RIGHT:
				if _workshop_mode == RunManager.WORKSHOP_TWEEZERS and _tweezers_first_face >= 0:
					if mb_w.pressed:
						_tweezers_first_face = -1
						_tweezers_first_idx = -1
						_roll_drag_active = false
						_update_workshop_hover(local_wb, mb_w.position)
						_cube_3d_canvas.queue_redraw()
					get_viewport().set_input_as_handled()
					return
				if mb_w.pressed:
					_roll_drag_active = true
					_roll_drag_start = local_wb
				else:
					var was_short_rmb := _roll_drag_active and local_wb.distance_to(_roll_drag_start) < 8.0
					_roll_drag_active = false
					if was_short_rmb:
						set_workshop_pick_mode(false)
						workshop_pick_cancelled.emit()
				get_viewport().set_input_as_handled()
				return
			if mb_w.button_index == MOUSE_BUTTON_LEFT and mb_w.pressed and not _is_unfolded:
				var hit_w := _hit_test_iso(local_wb)
				if not hit_w.is_empty():
					var wf := int(hit_w["face"])
					var widx := int(hit_w["index"])
					if _workshop_mode == RunManager.WORKSHOP_TWEEZERS:
						if _tweezers_first_face < 0:
							_tweezers_first_face = wf
							_tweezers_first_idx = widx
							play_click_sound()
							_update_workshop_hover(local_wb, mb_w.position)
							_cube_3d_canvas.queue_redraw()
							get_viewport().set_input_as_handled()
							return
						elif wf == _tweezers_first_face and widx == _tweezers_first_idx:
							_tweezers_first_face = -1
							_tweezers_first_idx = -1
							_update_workshop_hover(local_wb, mb_w.position)
							_cube_3d_canvas.queue_redraw()
							get_viewport().set_input_as_handled()
							return
						elif CubeLogic.are_cells_orthogonal_neighbors_on_face(_tweezers_first_face, _tweezers_first_idx, wf, widx):
							tweezers_swap_requested.emit(_tweezers_first_face, _tweezers_first_idx, widx)
							get_viewport().set_input_as_handled()
							return
						else:
							play_click_sound()
							get_viewport().set_input_as_handled()
							return
					elif _is_workshop_cell_valid(wf, widx):
						workshop_cell_requested.emit(_workshop_mode, wf, widx)
						get_viewport().set_input_as_handled()
						return
		return

	# Cancel active LMB drag immediately on Esc.
	if _swipe_active and event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == Key.KEY_ESCAPE:
			_cancel_swipe_with_springback()
			get_viewport().set_input_as_handled()
			return

	# Keyboard whole-cube roll (WASD / Arrow keys / Q / E) without spending moves.
	if not _swipe_active and event is InputEventKey and event.pressed and not event.echo:
		if not _is_unfolded and _controls_enabled:
			if _try_handle_keyboard_roll(event as InputEventKey):
				get_viewport().set_input_as_handled()
				return

	if _is_unfolded or not _controls_enabled:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var local_pos := to_local(mb.position)

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit := _hit_test_iso(local_pos)
				if not hit.is_empty():
					var f: int = hit["face"]
					var idx: int = hit["index"]
					var badge_pos := (_lock_badges[f] as Node2D).position if _lock_badges.has(f) else Vector2.ZERO
					var on_badge := (idx == 4 and local_pos.distance_to(badge_pos) <= LOCK_BADGE_RADIUS)

					if mb.double_click and idx == 4 and not _is_animating:
						_cancel_active_gestures()
						lock_toggle_requested.emit(f)
						get_viewport().set_input_as_handled()
						return

					if not _is_animating and _snap_tween != null and _snap_tween.is_valid():
						_snap_tween.kill()

					_swipe_active = true
					_swipe_axis_locked = false
					_swipe_along_col = false
					_swipe_start = local_pos
					_swipe_face = f
					_swipe_row = hit["row"]
					_swipe_col = hit["col"]
					_swipe_started_on_badge = on_badge
					_pending_move = {}
					_clear_passive_cell_hover()
					get_viewport().set_input_as_handled()
			else:
				if _swipe_active:
					_finish_swipe(local_pos)
					get_viewport().set_input_as_handled()

		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_clear_passive_cell_hover()
				if _swipe_active:
					_cancel_swipe_with_springback()
					get_viewport().set_input_as_handled()
					return
				_roll_drag_active = true
				_roll_drag_start = local_pos
				get_viewport().set_input_as_handled()
			else:
				_roll_drag_active = false

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var local_pos := to_local(mm.position)

		if _swipe_active:
			_update_swipe(local_pos)
			get_viewport().set_input_as_handled()
		elif _roll_drag_active:
			var delta := local_pos - _roll_drag_start
			if delta.length() >= 34.0:
				_roll_drag_active = false
				if absf(delta.x) >= absf(delta.y):
					cube_roll_requested.emit(RollAxis.Y, delta.x < 0.0)
				else:
					cube_roll_requested.emit(RollAxis.X, delta.y < 0.0)
				get_viewport().set_input_as_handled()
		elif not _is_animating and not _rot_active:
			_update_passive_cell_hover(local_pos, mm.position)


func _clear_passive_cell_hover() -> void:
	if _last_passive_hover_flat != -1:
		_last_passive_hover_flat = -1
		cell_hover_info_changed.emit("", Vector2.ZERO)


func _update_passive_cell_hover(local_pos: Vector2, screen_pos: Vector2) -> void:
	var hit := _hit_test_iso(local_pos)
	if hit.is_empty():
		_clear_passive_cell_hover()
		return
	var f: int = int(hit["face"])
	var idx: int = int(hit["index"])
	var flat_idx := f * 9 + idx
	var bonus := _cell_bonuses_cache[flat_idx] if flat_idx < _cell_bonuses_cache.size() else 0
	var st: Dictionary = _stickers_cache[flat_idx] if flat_idx < _stickers_cache.size() else {}
	if bonus <= 0 and st.is_empty():
		_clear_passive_cell_hover()
		return
	var lines: Array[String] = []
	if not st.is_empty():
		var sid := String(st.get("id", ""))
		var def := StickerManager.get_sticker_def(sid)
		var rarity_meta := StickerManager.get_sticker_rarity_meta(sid)
		var dur_txt := "Постоянная" if StickerManager.is_sticker_permanent(st) else ("Осталось ходов: %d" % int(st.get("timer", 0)))
		var sell_price := StickerManager.get_sticker_sell_price(st)
		lines.append("«%s» [%s] • %s" % [String(def.get("name", "Наклейка")), String(rarity_meta.get("label", "Обычная")), dur_txt])
		lines.append(String(def.get("short_desc", "")))
		var sell_line := "Продажа через Скребок: %d мон." % sell_price
		if sid == StickerManager.ID_MASOCHIST:
			sell_line += " + 1 «Перемешать»"
		lines.append(sell_line)
	if bonus > 0:
		lines.append("🔥 Усиление взрыва: +%d фишек навсегда\nДобавляется в каждой комбинации с этой клеткой" % bonus)
	_last_passive_hover_flat = flat_idx
	cell_hover_info_changed.emit("\n".join(lines), screen_pos)


func _clear_swipe_preview_if_idle() -> void:
	if _is_animating:
		_pending_move.clear()
	else:
		_reset_drag_visual_state()


func _update_swipe(local_pos: Vector2) -> void:
	var delta := local_pos - _swipe_start
	var basis := _decompose_iso_delta(_swipe_face, delta)
	if not basis.get("valid", false):
		_clear_swipe_preview_if_idle()
		return

	var a_col: float = basis["a_col"]
	var a_row: float = basis["a_row"]
	var max_axis := maxf(absf(a_col), absf(a_row))

	if not _swipe_axis_locked:
		if max_axis < DRAG_AXIS_LOCK_PX:
			_clear_swipe_preview_if_idle()
			return
		_swipe_axis_locked = true
		_swipe_along_col = absf(a_col) >= absf(a_row)
	elif delta.length() < 4.0:
		_swipe_axis_locked = false
		_clear_swipe_preview_if_idle()
		return

	var signed_dist := a_col if _swipe_along_col else a_row
	var sens := _get_drag_sensitivity()
	var angle_deg := clampf((absf(signed_dist) * sens / DRAG_FOR_45_DEG_PX) * 45.0, 0.0, DRAG_MAX_ANGLE_DEG)
	if angle_deg < 1.0:
		_clear_swipe_preview_if_idle()
		return

	var resolved := _resolve_swipe_move(_swipe_face, _swipe_row, _swipe_col, _swipe_along_col, signed_dist > 0.0)
	if not resolved.get("valid", false):
		_clear_swipe_preview_if_idle()
		return

	resolved["angle_deg"] = angle_deg
	_pending_move = resolved
	if not _is_animating:
		_apply_3d_drag_preview(resolved)


func _finish_swipe(local_pos: Vector2) -> void:
	var delta := local_pos - _swipe_start
	if _swipe_started_on_badge and delta.length() < DRAG_AXIS_LOCK_PX:
		var target_face := _swipe_face
		if _is_animating:
			_swipe_active = false
			_swipe_axis_locked = false
			_swipe_face = -1
			_pending_move.clear()
			return
		_cancel_active_gestures()
		lock_toggle_requested.emit(target_face)
		return

	if _swipe_axis_locked:
		var basis := _decompose_iso_delta(_swipe_face, delta)
		if basis.get("valid", false):
			var signed_dist: float = basis["a_col"] if _swipe_along_col else basis["a_row"]
			var sens := _get_drag_sensitivity()
			var angle_deg := clampf((absf(signed_dist) * sens / DRAG_FOR_45_DEG_PX) * 45.0, 0.0, DRAG_MAX_ANGLE_DEG)
			if angle_deg >= _get_drag_threshold():
				var resolved := _resolve_swipe_move(_swipe_face, _swipe_row, _swipe_col, _swipe_along_col, signed_dist > 0.0)
				if resolved.get("valid", false):
					resolved["angle_deg"] = angle_deg
					_commit_swipe_move(resolved)
					return

	_cancel_swipe_with_springback()


func _commit_swipe_move(resolved: Dictionary) -> void:
	var is_slice: bool = resolved["is_slice"]
	var target_id: int = resolved["target_id"]
	var cw: bool = resolved["clockwise"]
	var blocked: bool = resolved["blocked"]

	if blocked:
		if _is_animating:
			_swipe_active = false
			_swipe_axis_locked = false
			_swipe_face = -1
			_pending_move.clear()
		else:
			_cancel_active_gestures()
			_play_blocked_shake(is_slice, target_id)
		var label: String = (
			str(CubeLogic.SLICE_NAMES.get(target_id, "Слой")) if is_slice
			else "Грань %s" % CubeLogic.FACE_NAMES.get(target_id, "")
		)
		var is_jammed_block := false
		if _cube_ref != null:
			is_jammed_block = (
				_cube_ref.is_slice_blocked_by_jam(target_id) if is_slice
				else _cube_ref.is_layer_blocked_by_jam(target_id)
			)
		if _cube_ref != null and not is_slice and _cube_ref.frozen_layers[target_id]:
			blocked_move_attempted.emit("Слой во льду! Собери на нём линию")
		elif is_jammed_block:
			blocked_move_attempted.emit("%s заклинило (замок на клетке)!" % label)
		else:
			blocked_move_attempted.emit("%s заблокирована замком!" % label)
		return

	_swipe_active = false
	_swipe_axis_locked = false
	_swipe_face = -1
	_pending_move.clear()

	if _click_player != null:
		_click_player.play()

	layer_move_requested.emit(is_slice, target_id, cw)


func _apply_3d_drag_preview(resolved: Dictionary) -> void:
	var is_slice: bool = resolved["is_slice"]
	var target_id: int = resolved["target_id"]
	var cw: bool = resolved["clockwise"]
	var blocked: bool = resolved["blocked"]
	var angle_deg: float = resolved.get("angle_deg", 0.0)

	var info := _get_move_3d_params(is_slice, target_id, cw)
	var sign_dir: float = signf(info["angle_90_rad"]) * (-1.0 if _is_mirrored else 1.0)
	var clamped_deg := minf(angle_deg, 5.5) if blocked else angle_deg

	_rot_active = true
	_rot_is_whole_cube = false
	_rot_axis = info["axis"]
	_rot_slice_coord = info["slice_coord"]
	_rot_angle_rad = deg_to_rad(clamped_deg) * sign_dir
	_rot_blocked = blocked
	_rot_ready_rim = (not blocked) and (angle_deg >= _get_drag_threshold())

	if blocked:
		_rot_highlight_color = Color("#FF4757", 0.65)
	elif _rot_ready_rim:
		_rot_highlight_color = Color("#00F5D4", 0.55)
	else:
		_rot_highlight_color = Color("#00D2D3", 0.25)

	_badges_layer.visible = false
	_cube_3d_canvas.queue_redraw()


func _reset_drag_visual_state() -> void:
	_pending_move.clear()
	_rot_active = false
	_rot_angle_rad = 0.0
	_rot_ready_rim = false
	_rot_blocked = false
	_rot_highlight_color = Color(0, 0, 0, 0)
	_badges_layer.visible = _unfold_t < 0.02
	_cube_3d_canvas.queue_redraw()


func _cancel_swipe_with_springback() -> void:
	_swipe_active = false
	_swipe_axis_locked = false
	_swipe_face = -1
	_pending_move.clear()
	if _is_animating:
		return
	_rot_ready_rim = false
	_rot_blocked = false
	_rot_highlight_color = Color(0, 0, 0, 0)

	if _unfold_t >= 0.02:
		_reset_drag_visual_state()
		return

	if absf(_rot_angle_rad) < 0.005:
		_reset_drag_visual_state()
		return

	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()

	_snap_tween = create_tween()
	_snap_tween.set_trans(_get_tween_transition())
	_snap_tween.set_ease(Tween.EASE_OUT)
	_snap_tween.tween_method(_set_rot_angle, _rot_angle_rad, 0.0, _get_snap_back_duration())
	_snap_tween.finished.connect(func() -> void:
		if not _swipe_active and not _is_animating:
			_reset_drag_visual_state()
	)


func _cancel_active_gestures() -> void:
	_swipe_active = false
	_swipe_axis_locked = false
	_roll_drag_active = false
	_swipe_face = -1
	if _snap_tween != null and _snap_tween.is_valid():
		_snap_tween.kill()
	_reset_drag_visual_state()


func _play_blocked_shake(_is_slice: bool, _target_id: int) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_rot_shake_offset = Vector2(v, 0)
		_cube_3d_canvas.queue_redraw()
	, 0.0, 6.0, 0.045)
	tw.tween_method(func(v: float) -> void:
		_rot_shake_offset = Vector2(v, 0)
		_cube_3d_canvas.queue_redraw()
	, 6.0, -6.0, 0.055)
	tw.tween_method(func(v: float) -> void:
		_rot_shake_offset = Vector2(v, 0)
		_cube_3d_canvas.queue_redraw()
	, -6.0, 0.0, 0.05)


# ==============================================================================
# True 3D Projection, Cubies, Internal Graphite Caps, & Painter's Algorithm
# ==============================================================================

func _draw_cube_3d(canvas: CanvasItem) -> void:
	var has_active_angle := _rot_active and absf(_rot_angle_rad) > 0.001
	var active_axis_vec := Vector3.UP
	if _rot_axis == RollAxis.X:
		active_axis_vec = Vector3(1.0, 0.0, 0.0)
	elif _rot_axis == RollAxis.Z:
		active_axis_vec = Vector3(0.0, 0.0, 1.0)

	# Partition into BSP slice buckets along active axis (-1 -> 0 -> +1) so internal cuts
	# and rotating layers are always occlusion-correct before intra-slice Z sorting.
	var slice_polys: Array[Array] = [[], [], []] # bucket 0 -> coord -1, 1 -> 0, 2 -> +1

	for cx: int in [-1, 0, 1]:
		for cy: int in [-1, 0, 1]:
			for cz: int in [-1, 0, 1]:
				var coord: int = cx if _rot_axis == RollAxis.X else (cy if _rot_axis == RollAxis.Y else cz)
				var bucket_idx: int = coord + 1
				var rotates: bool = has_active_angle and (_rot_is_whole_cube or coord == _rot_slice_coord)
				var angle: float = _rot_angle_rad if rotates else 0.0
				_emit_cubie_polys(cx, cy, cz, active_axis_vec, angle, rotates, slice_polys[bucket_idx])

	# Emit internal matte graphite 3x3 cross-section caps when a single layer/slice is rotated.
	if has_active_angle and not _rot_is_whole_cube:
		_emit_internal_caps(active_axis_vec, _rot_slice_coord, _rot_angle_rad, slice_polys)

	if _pose_lift > 0.5:
		_draw_lift_shadow(canvas)

	# Outer subtle drop-rim around cube when at 0 deg (or ready cyan glow >= 35 deg).
	if (not has_active_angle or _rot_ready_rim or _scramble_animating) and _rim_alpha > 0.01:
		_draw_outer_hex_rim(canvas)

	# Render BSP buckets back-to-front (-1 -> 0 -> +1), Painter-sorting within each bucket.
	# A turned cube can show the other end of the axis to the camera.
	if _cam_eye.dot(active_axis_vec) < 0.0:
		slice_polys.reverse()
	for bucket in slice_polys:
		if bucket.is_empty():
			continue
		bucket.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var dz: float = float(a["z"]) - float(b["z"])
			if absf(dz) > 0.0005:
				return dz < 0.0
			return int(a["order"]) < int(b["order"])
		)
		for item in bucket:
			var pts: PackedVector2Array = item["pts"]
			if item.has("ao_width") and float(item["ao_width"]) > 0.0:
				var closed_ao := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
				canvas.draw_polyline(closed_ao, item["ao_color"], float(item["ao_width"]), true)
			canvas.draw_colored_polygon(pts, item["color"])
			if item.has("inner_pts"):
				canvas.draw_colored_polygon(item["inner_pts"], item["inner_color"])
			if item.has("sheen_pts"):
				canvas.draw_colored_polygon(item["sheen_pts"], item["sheen_color"])
			if item.has("bevel_edges"):
				for b_edge in item["bevel_edges"]:
					canvas.draw_line(b_edge["a"], b_edge["b"], b_edge["col"], float(b_edge["w"]), true)
			var edge_col: Color = item["edge_color"]
			if edge_col.a > 0.01:
				var closed_pts := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
				canvas.draw_polyline(closed_pts, edge_col, float(item["edge_w"]), true)
			if item.has("extra_lines"):
				for line_def in item["extra_lines"]:
					canvas.draw_polyline(line_def["pts"], line_def["col"], line_def["w"], true)
			if item.has("blind_q"):
				_draw_blind_question(canvas, item["blind_q"])
			if item.has("blast_bonus_data"):
				_draw_blast_bonus_indicator(canvas, item["blast_bonus_data"])
			if item.has("sticker_emblem"):
				_draw_sticker_emblem(canvas, item["sticker_emblem"])
			if item.has("jammed_data"):
				_draw_jammed_lock_indicator(canvas, item["jammed_data"])
			if item.has("wrap"):
				_draw_wrap(canvas, item["wrap"])
			if item.has("debuff_cross"):
				_draw_debuff_cross(canvas, item["debuff_cross"])

	# Draw icy-cyan + gold lock frames over locked faces when cube is aligned at 0 deg (or rolling).
	if not has_active_angle or _rot_is_whole_cube:
		var roll_angle := _rot_angle_rad if (_rot_active and _rot_is_whole_cube) else 0.0
		_draw_lock_frames_3d(canvas, active_axis_vec, roll_angle)

	if _cube_ref != null and true in _cube_ref.frozen_layers and not (_rot_active and _rot_is_whole_cube):
		_draw_ice(canvas)
	if not _swap_marks.is_empty() and not has_active_angle and not _is_animating:
		_draw_swap_marks(canvas)
	if not has_active_angle and not _is_animating:
		_draw_boss_marks(canvas)
	if _aim_active and not has_active_angle:
		_draw_aim_overlays_3d(canvas)
	elif _workshop_mode != "" and not has_active_angle:
		_draw_workshop_overlays_3d(canvas)


func _emit_cubie_polys(cx: int, cy: int, cz: int, axis_vec: Vector3, angle: float, is_rotating: bool, out: Array) -> void:
	var cubie_center := Vector3(float(cx), float(cy), float(cz))
	var face_specs := _get_cubie_outer_faces(cx, cy, cz)

	for spec in face_specs:
		var face: int = spec["face"]
		var cell_idx: int = spec["idx"]
		var normal: Vector3 = spec["normal"]
		var u_ax: Vector3 = spec["u_ax"]
		var v_ax: Vector3 = spec["v_ax"]

		var rot_n := normal.rotated(axis_vec, angle) if absf(angle) > 0.0001 else normal
		if rot_n.dot(_cam_eye) <= 0.002:
			continue

		# 1. Cubie dark matte plastic face (1.0 x 1.0) with directional diffuse, cool rim & gap AO
		var light_info := _compute_3d_surface_light(rot_n)
		var shade: float = light_info["shade"]
		var rim: float = light_info["rim"]
		var spec_val: float = light_info["spec"]

		var face_c := cubie_center + normal * 0.5
		var p_quad := _make_world_quad(face_c, u_ax, v_ax, 0.5, axis_vec, angle)
		var p_proj := _project_quad_3d(p_quad)
		var p_shade := 0.80 + 0.24 * shade
		var plastic_col := Color(
			PLASTIC_OUTER_COLOR.r * p_shade + 0.055 * rim,
			PLASTIC_OUTER_COLOR.g * p_shade + 0.044 * rim,
			PLASTIC_OUTER_COLOR.b * p_shade + 0.028 * rim,
			1.0
		)
		var plastic_bevels := _build_quad_bevel_edges(
			p_proj["pts"],
			Color(0.92, 0.82, 0.64, 0.12 + 0.16 * rim),
			Color(0.05, 0.03, 0.02, 0.62),
			1.2,
			1.8
		)
		out.append({
			"pts": p_proj["pts"],
			"z": p_proj["z"],
			"order": 1,
			"color": plastic_col,
			"edge_color": PLASTIC_SEAM_COLOR,
			"edge_w": 1.3,
			"ao_color": Color(0.02, 0.03, 0.06, 0.42),
			"ao_width": 3.4,
			"bevel_edges": plastic_bevels,
		})

		# 2. Colored sticker inset by STICKER_MARGIN (~0.06) with chamfer bevel & clearcoat gloss
		var flat_idx := face * 9 + cell_idx
		var color_id := _cells_cache[flat_idx]
		var is_empty_cell := (color_id == CubeLogic.COLOR_EMPTY)
		var is_blind := (_blind_spot_face == face and not _blind_spot_revealed)
		var is_debuffed := (not is_blind and not is_empty_cell and _debuffed_color >= 0 and color_id == _debuffed_color)
		var base_col := CubeLogic.get_color(color_id)
		if is_blind:
			base_col = Color("#182433")
		elif _monochrome_mode and not is_empty_cell:
			base_col = _to_monochrome(base_col)
		var lit_r := base_col.r * shade + (0.022 if is_empty_cell else 0.065) * rim
		var lit_g := base_col.g * shade + (0.018 if is_empty_cell else 0.056) * rim
		var lit_b := base_col.b * shade + (0.012 if is_empty_cell else 0.042) * rim
		var sticker_col := Color(clampf(lit_r, 0.0, 1.0), clampf(lit_g, 0.0, 1.0), clampf(lit_b, 0.0, 1.0), 1.0)
		if not is_empty_cell and spec_val > 0.005:
			sticker_col = sticker_col.lerp(Color("#FFF6DF"), clampf(spec_val * 0.26, 0.0, 0.28))
		if is_debuffed:
			sticker_col = sticker_col.lerp(Color("#4E5663"), 0.56)

		var glow_col := _sticker_glow[flat_idx]
		if is_rotating and _rot_highlight_color.a > 0.01 and not _rot_is_whole_cube:
			glow_col = _rot_highlight_color

		var is_color_hover := (_hover_color_filter >= 0 and not _is_animating and not _rot_active and not is_sticker_aim_active())
		var matches_color_hover := (is_color_hover and not is_blind and not is_empty_cell and color_id == _hover_color_filter)
		if is_color_hover and not matches_color_hover:
			sticker_col = sticker_col.darkened(0.36)
		elif matches_color_hover and glow_col.a <= 0.01:
			glow_col = Color("#FFFFFF", 0.72)

		if _monochrome_mode and not is_blind and glow_col.a > 0.01:
			glow_col = _to_monochrome(glow_col).lightened(0.25)

		if glow_col.a > 0.01:
			sticker_col = sticker_col.lerp(Color(glow_col.r, glow_col.g, glow_col.b, 1.0), clampf(glow_col.a * 0.42, 0.0, 0.55))

		var hover_scale := 1.05 if matches_color_hover else 1.0
		var half_s := (0.5 - STICKER_MARGIN) * _sticker_scale[flat_idx] * hover_scale
		var s_quad := _make_world_quad(face_c + normal * 0.003, u_ax, v_ax, half_s, axis_vec, angle)
		var s_proj := _project_quad_3d(s_quad)
		var s_pts: PackedVector2Array = s_proj["pts"]

		# Chamfer outer bevel stays slightly deeper, inner plateau stays glossy & clearcoated with 1930s ink bevels.
		var bevel_base_col := sticker_col.darkened(0.25 if is_empty_cell else 0.17)
		var sticker_edge := Color(glow_col.r, glow_col.g, glow_col.b, minf(1.0, glow_col.a + 0.15)) if glow_col.a > 0.05 else (Color("#9B3A44", 0.72) if is_debuffed else (Color("#D4A44A", 0.48) if is_blind else (Color("#2E261F", 0.65) if is_empty_cell else Color(0.11, 0.07, 0.04, 0.78))))
		var sticker_edge_w := 2.4 if matches_color_hover else (2.2 if glow_col.a > 0.05 else 1.55)
		var inner_pts := _inset_quad_points(s_pts, 0.85, Vector2(0.35, 0.55))
		var sheen_pts := _build_specular_sheen_poly(inner_pts)
		var sheen_alpha := 0.0 if is_empty_cell else clampf(0.08 + 0.26 * spec_val, 0.06, 0.36)
		if is_debuffed or is_blind or (is_color_hover and not matches_color_hover):
			sheen_alpha *= 0.30
		var bevel_edges := _build_quad_bevel_edges(
			s_pts,
			Color(0.30, 0.26, 0.22, 0.20) if is_empty_cell else Color(1.0, 0.96, 0.85, clampf(0.26 + 0.36 * spec_val, 0.20, 0.58)),
			Color(0.09, 0.05, 0.03, 0.48),
			1.5,
			2.0
		)

		var sticker_item := {
			"pts": s_pts,
			"z": s_proj["z"],
			"order": 2,
			"color": bevel_base_col,
			"inner_pts": inner_pts,
			"inner_color": sticker_col,
			"sheen_pts": sheen_pts,
			"sheen_color": Color(1.0, 0.99, 0.96, sheen_alpha),
			"bevel_edges": bevel_edges,
			"ao_color": Color(0.02, 0.03, 0.06, 0.46),
			"ao_width": 2.8,
			"edge_color": sticker_edge,
			"edge_w": sticker_edge_w,
		}
		var bonus_chips := _cell_bonuses_cache[flat_idx] if flat_idx < _cell_bonuses_cache.size() else 0
		if bonus_chips > 0:
			var ring_pts := _inset_quad_points(s_pts, 0.87, Vector2(0.5, 0.5))
			var spark_w := face_c + normal * 0.007 - u_ax * 0.25 - v_ax * 0.24
			if absf(angle) > 0.0001:
				spark_w = spark_w.rotated(axis_vec, angle)
			sticker_item["blast_bonus_data"] = {
				"bonus": bonus_chips,
				"ring_pts": ring_pts,
				"spark_pos": _project_point_3d(spark_w) + _rot_shake_offset,
				"debuffed": is_debuffed,
			}
		var has_cell_st := false
		if flat_idx < _stickers_cache.size():
			var st: Dictionary = _stickers_cache[flat_idx]
			if not st.is_empty():
				has_cell_st = true
				var sid := String(st.get("id", ""))
				# The picture lies flat on the cell: its axes are the projected axes of the face.
				var on_cell: Array[Vector3] = [u_ax, v_ax, face_c + normal * 0.008, u_ax * 0.29 + v_ax * 0.29]
				if absf(angle) > 0.0001:
					for k in range(on_cell.size()):
						on_cell[k] = on_cell[k].rotated(axis_vec, angle)
				var center := _project_point_3d(on_cell[2]) + _rot_shake_offset
				sticker_item["sticker_emblem"] = {
					"id": sid,
					"plane": Transform2D(_project_point_3d(on_cell[0]), _project_point_3d(on_cell[1]), center),
					"badge_pos": center + _project_point_3d(on_cell[3]),
					"timer": int(st.get("timer", -1)),
					"permanent": StickerManager.is_sticker_permanent(st),
					"debuffed": is_debuffed or _emp_active,
				}
		if is_blind and not has_cell_st:
			var q_cw := face_c + normal * 0.007
			if absf(angle) > 0.0001:
				q_cw = q_cw.rotated(axis_vec, angle)
			sticker_item["blind_q"] = {
				"center_pos": _project_point_3d(q_cw) + _rot_shake_offset,
			}
		if flat_idx < _jammed_cache.size() and _jammed_cache[flat_idx]:
			var jam_ring := _inset_quad_points(s_pts, 0.84, Vector2(0.5, 0.5))
			var j_w := face_c + normal * 0.010
			if not (face in CubeLogic.VISIBLE_FACES and cell_idx == 4) and not has_cell_st:
				j_w = face_c + normal * 0.010
			else:
				j_w = face_c + normal * 0.010 + u_ax * 0.22 - v_ax * 0.22
			if absf(angle) > 0.0001:
				j_w = j_w.rotated(axis_vec, angle)
			sticker_item["jammed_data"] = {
				"ring_pts": jam_ring,
				"pos": _project_point_3d(j_w) + _rot_shake_offset,
			}
		if flat_idx < _wrapped_cache.size() and _wrapped_cache[flat_idx]:
			var w_quad := _make_world_quad(face_c + normal * 0.012, u_ax, v_ax, 0.47, axis_vec, angle)
			sticker_item["wrap"] = {"pts": _project_quad_3d(w_quad)["pts"], "look": flat_idx}
		if is_debuffed or (_emp_active and has_cell_st):
			var d_lift := face_c + normal * 0.011
			var d_quad := _make_world_quad(d_lift, u_ax, v_ax, 0.34, axis_vec, angle)
			var d_proj := _project_quad_3d(d_quad)
			sticker_item["debuff_cross"] = d_proj["pts"]
		out.append(sticker_item)


func _emit_internal_caps(axis_vec: Vector3, slice_coord: int, angle: float, slice_polys: Array[Array]) -> void:
	# Determine tangent basis (u, v) on the plane perpendicular to axis_vec.
	var u_ax: Vector3
	var v_ax: Vector3
	if _rot_axis == RollAxis.Y:
		u_ax = Vector3(1, 0, 0)
		v_ax = Vector3(0, 0, 1)
	elif _rot_axis == RollAxis.X:
		u_ax = Vector3(0, 1, 0)
		v_ax = Vector3(0, 0, 1)
	else:
		u_ax = Vector3(1, 0, 0)
		v_ax = Vector3(0, 1, 0)

	# Upper cut plane at +0.5 (present if rotating slice >= 0: slices 0 and +1)
	if slice_coord >= 0:
		# Static face on slice (slice_coord == 0 -> bucket 2; slice_coord == +1 -> bucket 1)
		if slice_coord == 1:
			# Static part is bucket 1 (0), cut plane at +0.5 facing +axis_vec
			_emit_cap_3x3(axis_vec * 0.5, axis_vec, u_ax, v_ax, axis_vec, 0.0, slice_polys[1])
			# Rotating part is bucket 2 (+1), cut plane at +0.5 facing -axis_vec
			_emit_cap_3x3(axis_vec * 0.5, -axis_vec, u_ax, v_ax, axis_vec, angle, slice_polys[2])
		else:
			# Middle slice (0): rotating cap at +0.5 facing +axis_vec -> bucket 1
			_emit_cap_3x3(axis_vec * 0.5, axis_vec, u_ax, v_ax, axis_vec, angle, slice_polys[1])
			# Static cap on +1 at +0.5 facing -axis_vec -> bucket 2
			_emit_cap_3x3(axis_vec * 0.5, -axis_vec, u_ax, v_ax, axis_vec, 0.0, slice_polys[2])

	# Lower cut plane at -0.5 (present if rotating slice <= 0: slices -1 and 0)
	if slice_coord <= 0:
		if slice_coord == -1:
			# Rotating part is bucket 0 (-1), cut plane at -0.5 facing +axis_vec
			_emit_cap_3x3(-axis_vec * 0.5, axis_vec, u_ax, v_ax, axis_vec, angle, slice_polys[0])
			# Static part is bucket 1 (0), cut plane at -0.5 facing -axis_vec
			_emit_cap_3x3(-axis_vec * 0.5, -axis_vec, u_ax, v_ax, axis_vec, 0.0, slice_polys[1])
		else:
			# Middle slice (0): static cap on -1 at -0.5 facing +axis_vec -> bucket 0
			_emit_cap_3x3(-axis_vec * 0.5, axis_vec, u_ax, v_ax, axis_vec, 0.0, slice_polys[0])
			# Rotating cap on 0 at -0.5 facing -axis_vec -> bucket 1
			_emit_cap_3x3(-axis_vec * 0.5, -axis_vec, u_ax, v_ax, axis_vec, angle, slice_polys[1])


func _emit_cap_3x3(plane_origin: Vector3, normal: Vector3, u_ax: Vector3, v_ax: Vector3, rot_axis: Vector3, angle: float, out: Array) -> void:
	var rot_n := normal.rotated(rot_axis, angle) if absf(angle) > 0.0001 else normal
	if rot_n.dot(_cam_eye) <= 0.002:
		return

	var shade := _compute_3d_face_shade(rot_n)
	var tile_col := Color(
		CAP_GRAPHITE_COLOR.r * (0.85 + 0.15 * shade),
		CAP_GRAPHITE_COLOR.g * (0.85 + 0.15 * shade),
		CAP_GRAPHITE_COLOR.b * (0.85 + 0.15 * shade),
		1.0
	)

	# Subdivide into 3x3 tiles so each tile sorts accurately in Painter's order.
	for iu: int in [-1, 0, 1]:
		for iv: int in [-1, 0, 1]:
			var tile_c := plane_origin + u_ax * float(iu) + v_ax * float(iv)
			var half_t := 0.498
			var q := _make_world_quad(tile_c, u_ax, v_ax, half_t, rot_axis, angle)
			var proj := _project_quad_3d(q)

			var extra: Array = []
			# Draw subtle outer bevel on perimeter edges and cross-core hub contour on center tile.
			if iu == 0 and iv == 0:
				var hub_q := _make_world_quad(tile_c + normal * 0.001, u_ax, v_ax, 0.28, rot_axis, angle)
				var hub_p := _project_quad_3d(hub_q)
				var hub_pts: PackedVector2Array = hub_p["pts"]
				extra.append({
					"pts": PackedVector2Array([hub_pts[0], hub_pts[1], hub_pts[2], hub_pts[3], hub_pts[0]]),
					"col": CAP_BEVEL_COLOR,
					"w": 1.4,
				})
				# Diagonal cross spider lines inside hub
				extra.append({"pts": PackedVector2Array([hub_pts[0], hub_pts[2]]), "col": CAP_CORE_LINE_COLOR, "w": 1.3})
				extra.append({"pts": PackedVector2Array([hub_pts[1], hub_pts[3]]), "col": CAP_CORE_LINE_COLOR, "w": 1.3})

			var edge_col := CAP_BEVEL_COLOR if (absi(iu) == 1 or absi(iv) == 1) else CAP_CORE_LINE_COLOR
			var ao_dark := 0.58 if (absi(iu) == 1 or absi(iv) == 1) else 0.72
			out.append({
				"pts": proj["pts"],
				"z": proj["z"],
				"order": 0,
				"color": tile_col,
				"edge_color": edge_col,
				"edge_w": 1.1,
				"ao_color": Color(0.015, 0.02, 0.035, ao_dark),
				"ao_width": 2.6,
				"extra_lines": extra,
			})


## Soft shadow on the mat under the raised cube. It stays on the mat while the cube moves up.
func _draw_lift_shadow(canvas: CanvasItem) -> void:
	var k := _pose_lift / SCRAMBLE_LIFT_PX
	var center := Vector2(0.0, 2.0 * CELL_SIZE + _pose_lift)
	for ring in range(5):
		var r := Vector2(2.75, 1.25) * CELL_SIZE * (1.0 - 0.11 * float(ring))
		var pts := PackedVector2Array()
		for i in range(32):
			pts.append(center + Vector2.from_angle(TAU * float(i) / 32.0) * r)
		canvas.draw_colored_polygon(pts, Color(0.02, 0.015, 0.01, 0.11 * k))


func _draw_outer_hex_rim(canvas: CanvasItem) -> void:
	var pad := 1.045
	var rim_pts := PackedVector2Array([
		_project_point_3d(Vector3(-1.5, 1.5, -1.5)) * pad + _rot_shake_offset,
		_project_point_3d(Vector3(1.5, 1.5, -1.5)) * pad + _rot_shake_offset,
		_project_point_3d(Vector3(1.5, -1.5, -1.5)) * pad + _rot_shake_offset,
		_project_point_3d(Vector3(1.5, -1.5, 1.5)) * pad + _rot_shake_offset,
		_project_point_3d(Vector3(-1.5, -1.5, 1.5)) * pad + _rot_shake_offset,
		_project_point_3d(Vector3(-1.5, 1.5, 1.5)) * pad + _rot_shake_offset,
		_project_point_3d(Vector3(-1.5, 1.5, -1.5)) * pad + _rot_shake_offset,
	])
	var col := RIM_READY_COLOR if _rot_ready_rim else RIM_DEFAULT_COLOR
	col.a *= _rim_alpha
	var w := 3.5 if _rot_ready_rim else 2.2
	canvas.draw_polyline(rim_pts, col, w, true)


func _draw_lock_frames_3d(canvas: CanvasItem, axis_vec: Vector3, roll_angle: float) -> void:
	var face_normals := {
		CubeLogic.Face.U: Vector3(0, 1, 0),
		CubeLogic.Face.D: Vector3(0, -1, 0),
		CubeLogic.Face.L: Vector3(-1, 0, 0),
		CubeLogic.Face.R: Vector3(1, 0, 0),
		CubeLogic.Face.F: Vector3(0, 0, 1),
		CubeLogic.Face.B: Vector3(0, 0, -1),
	}
	for face in range(CubeLogic.FACE_COUNT):
		if not _locked_cache[face]:
			continue
		var n: Vector3 = face_normals[face]
		var rot_n := n.rotated(axis_vec, roll_angle) if absf(roll_angle) > 0.0001 else n
		if rot_n.dot(_cam_eye) <= 0.01:
			continue

		var corners := _get_face_corners_3d(face)
		var pts := PackedVector2Array()
		for c in corners:
			var rc := c.rotated(axis_vec, roll_angle) if absf(roll_angle) > 0.0001 else c
			pts.append(_project_point_3d(rc) + _rot_shake_offset)
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color("#74EBD5", 0.92), 4.5, true)
		canvas.draw_polyline(pts, Color("#F9CA24", 0.96), 2.0, true)


func _draw_blast_bonus_indicator(canvas: CanvasItem, bdata: Dictionary) -> void:
	var ring_pts: PackedVector2Array = bdata.get("ring_pts", PackedVector2Array())
	if ring_pts.size() >= 4:
		var closed := PackedVector2Array([ring_pts[0], ring_pts[1], ring_pts[2], ring_pts[3], ring_pts[0]])
		var is_debuffed := bool(bdata.get("debuffed", false))
		var outer_col := Color("#8B5A2B", 0.55) if is_debuffed else Color("#FF9F43", 0.88)
		var inner_col := Color("#A88B4A", 0.50) if is_debuffed else Color("#FFD32A", 0.90)
		canvas.draw_polyline(closed, outer_col, 3.0, true)
		canvas.draw_polyline(closed, inner_col, 1.3, true)

	var sp: Vector2 = bdata.get("spark_pos", Vector2.ZERO)
	var bonus_val := int(bdata.get("bonus", 0))
	if bonus_val <= 0:
		return
	var is_deb := bool(bdata.get("debuffed", false))
	var pill_border := Color("#6B7280", 0.78) if is_deb else Color("#FF9F43")
	var pill_text_col := Color("#9CA3AF", 0.85) if is_deb else Color("#FFD32A")
	canvas.draw_circle(sp, 7.6, Color("#0B1016", 0.86 if is_deb else 0.94))
	canvas.draw_arc(sp, 7.6, 0.0, TAU, 14, pill_border, 1.4, true)
	var font := VintageTheme.PIXEL_BOLD
	if font != null:
		var txt := "+%d" % bonus_val
		var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, VintageTheme.SIZE_SMALL)
		canvas.draw_string(font, sp + Vector2(-ts.x * 0.5, ts.y * 0.34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, VintageTheme.SIZE_SMALL, pill_text_col)


func _draw_sticker_emblem(canvas: CanvasItem, sdata: Dictionary) -> void:
	const SIDE := 0.84 # of the cell
	var is_debuffed := bool(sdata.get("debuffed", false))
	var tone := Color(0.58, 0.58, 0.62, 0.72) if is_debuffed else Color.WHITE
	canvas.draw_set_transform_matrix(sdata["plane"])
	ItemIcons.paint(canvas, String(sdata["id"]), Rect2(-SIDE * 0.5, -SIDE * 0.5, SIDE, SIDE), Color.WHITE, tone)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not bool(sdata.get("permanent", false)) and int(sdata.get("timer", 0)) > 0:
		ItemIcons.paint_timer(canvas, sdata["badge_pos"], int(sdata["timer"]), false, is_debuffed)


func _draw_blind_question(canvas: CanvasItem, bdata: Dictionary) -> void:
	var c: Vector2 = bdata.get("center_pos", Vector2.ZERO)
	var font := VintageTheme.PIXEL_BOLD
	if font == null:
		return
	var q_str := "?"
	var ts := font.get_string_size(q_str, HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
	canvas.draw_string(font, c + Vector2(-ts.x * 0.5, ts.y * 0.33), q_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#74B9FF"))


func _draw_jammed_lock_indicator(canvas: CanvasItem, jdata: Dictionary) -> void:
	var ring_pts: PackedVector2Array = jdata.get("ring_pts", PackedVector2Array())
	if ring_pts.size() >= 4:
		var closed := PackedVector2Array([ring_pts[0], ring_pts[1], ring_pts[2], ring_pts[3], ring_pts[0]])
		canvas.draw_polyline(closed, Color("#FF4757", 0.92), 2.8, true)
	var c: Vector2 = jdata.get("pos", Vector2.ZERO)
	canvas.draw_circle(c, 9.5, Color("#180C12", 0.92))
	canvas.draw_arc(c, 9.5, 0.0, TAU, 18, Color("#FF6B6B"), 1.8, true)
	canvas.draw_rect(Rect2(c + Vector2(-4.0, -0.5), Vector2(8.0, 6.0)), Color("#FF9F43"), true)
	canvas.draw_arc(c + Vector2(0.0, -0.5), 2.8, PI, TAU, 10, Color("#FFD32A"), 1.6, true)


## The cells the magician is going to swap: {face, a, b}.
func set_swap_marks(marks: Array) -> void:
	_swap_marks.assign(marks)
	_cube_3d_canvas.queue_redraw()


func _draw_swap_marks(canvas: CanvasItem) -> void:
	for i in range(_swap_marks.size()):
		var mark := _swap_marks[i]
		var color: Color = [Color("#FFD84A"), Color("#E58BFF")][i % 2]
		var ends: Array[Vector2] = []
		for index: int in [int(mark["a"]), int(mark["b"])]:
			var quad := _get_iso_sticker_quad(int(mark["face"]), floori(index / 3.0), index % 3, STICKER_MARGIN)
			var ring := PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0], quad[1]])
			canvas.draw_polyline(ring, VintageTheme.INK, 6.4, true)
			canvas.draw_polyline(ring, color, 3.0, true)
			ends.append((quad[0] + quad[1] + quad[2] + quad[3]) * 0.25)
		# A double arrow over the edge between them
		var along := (ends[1] - ends[0]).normalized()
		var middle := (ends[0] + ends[1]) * 0.5
		var from := middle - along * 15.0
		var to := middle + along * 15.0
		for layer: Array in [[VintageTheme.INK, 8.0, 3.0], [color, 3.6, 0.0]]:
			canvas.draw_line(from, to, layer[0], layer[1], true)
			for tip: Array in [[to, along], [from, -along]]:
				var forward: Vector2 = tip[1]
				var side := forward.orthogonal()
				var grow: float = layer[2]
				canvas.draw_colored_polygon(PackedVector2Array([
					(tip[0] as Vector2) + forward * (8.0 + grow * 1.6), (tip[0] as Vector2) - forward * (2.0 + grow * 0.6) + side * (7.0 + grow * 1.4), (tip[0] as Vector2) - forward * (2.0 + grow * 0.6) - side * (7.0 + grow * 1.4),
				]), layer[0])


## Ice over the frozen layers: a cold film with frost lines, thicker at the rim, and icicles below.
func _draw_ice(canvas: CanvasItem) -> void:
	var iced := {}
	for layer in range(CubeLogic.FACE_COUNT):
		if _cube_ref.frozen_layers[layer]:
			var cells := CubeLogic.get_visible_layer_cells(layer)
			for face: int in cells:
				for i: int in cells[face]:
					iced[face * CubeLogic.CELLS_PER_FACE + i] = true
	for flat: int in iced:
		@warning_ignore("integer_division")
		var face := flat / CubeLogic.CELLS_PER_FACE
		var i := flat % CubeLogic.CELLS_PER_FACE
		var quad := _get_iso_sticker_quad(face, floori(i / 3.0), i % 3, 0.0)
		canvas.draw_colored_polygon(quad, Color("#BFEBFF", 0.46))
		var center := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
		canvas.draw_polyline(PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]]), Color("#F4FCFF", 0.95), 2.6, true)
		for k in range(3): # frost grows from the corners
			var corner := quad[(flat + k) % 4]
			var toward := center - corner
			var bend := toward.orthogonal() * (0.22 if (flat + k) % 2 == 0 else -0.22)
			canvas.draw_polyline(PackedVector2Array([corner, corner + toward * 0.42 + bend * 0.6, corner + toward * 0.80]), Color(1, 1, 1, 0.80), 1.8, true)
			canvas.draw_line(corner + toward * 0.42 + bend * 0.6, corner + toward * 0.50 + bend * 1.7, Color(1, 1, 1, 0.70), 1.5, true)
		if face != CubeLogic.Face.U and i >= 6: # icicles on the lower edge of the cube
			for k in range(3):
				var root := quad[3].lerp(quad[2], (k + 0.5) / 3.0)
				var long := 9.0 + float((flat * 7 + k * 5) % 9)
				var icicle := PackedVector2Array([root + Vector2(-4.5, -1), root + Vector2(4.5, -1), root + Vector2(0, long)])
				canvas.draw_colored_polygon(icicle, Color("#D6F3FF"))
				canvas.draw_polyline(PackedVector2Array([icicle[0], icicle[2], icicle[1]]), VintageTheme.INK, 1.8, true)


func play_frost(thawed: Array, frozen: int) -> void:
	for layer: int in thawed + ([frozen] if frozen >= 0 else []):
		var cells := CubeLogic.get_visible_layer_cells(layer)
		var is_new := layer == frozen
		for face: int in cells:
			_pulse_pattern_cells(face, cells[face], Color("#BFEBFF", 0.85) if is_new else Color("#FFFFFF", 0.95), 0.0, 1.05)
			_spawn_retro_sparkles(_get_cells_centroid_iso(face, cells[face]), Color("#D9F5FF"), 5 if is_new else 9, 34.0)
	if not thawed.is_empty():
		shake_requested.emit(5.0, 11.0)
	_cube_3d_canvas.queue_redraw()


## Crows on cells, the face under the stare of the gorgon and the crooked mirror of the jester.
func set_boss_marks(crows: Array, gaze: int, is_mirrored: bool) -> void:
	_crow_marks.assign(crows)
	_gaze_mark = gaze
	_is_mirrored = is_mirrored
	_cube_3d_canvas.queue_redraw()


func play_boss_touch(face: int, cells: Array, color: Color) -> void:
	_pulse_pattern_cells(face, cells, Color(color, 0.85), 0.0, 1.10)
	_spawn_retro_sparkles(_get_cells_centroid_iso(face, cells), color, 7, 30.0)


## Old linen strips across a cell with a knot.
func _draw_wrap(canvas: CanvasItem, wrap: Dictionary) -> void:
	var quad: PackedVector2Array = wrap["pts"]
	var at := func(u: float, v: float) -> Vector2: return quad[0].lerp(quad[1], u).lerp(quad[3].lerp(quad[2], u), v)
	canvas.draw_colored_polygon(quad, Color("#8F7F5C"))
	var tilt := 0.10 if int(wrap["look"]) % 2 == 0 else -0.10
	for k in range(4):
		var v := 0.02 + k * 0.245
		var strip := PackedVector2Array([at.call(0.0, clampf(v + tilt, 0.0, 1.0)), at.call(1.0, clampf(v - tilt, 0.0, 1.0)), at.call(1.0, clampf(v - tilt + 0.215, 0.0, 1.0)), at.call(0.0, clampf(v + tilt + 0.215, 0.0, 1.0))])
		canvas.draw_colored_polygon(strip, Color("#EFE4C4") if k % 2 == 0 else Color("#DCCEA6"))
		canvas.draw_line(strip[3], strip[2], Color("#7A6A48"), 2.0, true)
	var cross := PackedVector2Array([at.call(0.10, 0.0), at.call(0.34, 0.0), at.call(0.92, 1.0), at.call(0.68, 1.0)])
	canvas.draw_colored_polygon(cross, Color("#F7EFD6"))
	canvas.draw_line(cross[0], cross[3], Color("#7A6A48"), 2.0, true)
	canvas.draw_line(cross[1], cross[2], Color("#7A6A48"), 2.0, true)
	canvas.draw_polyline(PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]]), VintageTheme.INK, 3.0, true)


func _draw_boss_marks(canvas: CanvasItem) -> void:
	if _gaze_mark >= 0:
		_draw_gaze(canvas, _gaze_mark)
	for spot in _crow_marks:
		_draw_crow(canvas, _get_iso_sticker_quad(spot.x, floori(spot.y / 3.0), spot.y % 3, STICKER_MARGIN), spot.y)
	if _is_mirrored:
		_draw_mirror(canvas)


## The face turns grey, a yellow eye with a slit looks from its middle.
func _draw_gaze(canvas: CanvasItem, face: int) -> void:
	var ring := PackedVector2Array()
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 2), Vector2i(2, 2), Vector2i(2, 0)]:
		ring.append(_get_iso_sticker_quad(face, corner.x, corner.y, 0.0)[ring.size()])
	canvas.draw_colored_polygon(ring, Color("#8E9088", 0.42))
	ring.append(ring[0])
	canvas.draw_polyline(ring, VintageTheme.INK, 8.0, true)
	canvas.draw_polyline(ring, Color("#E9DF58"), 3.6, true)
	var center := ring[0].lerp(ring[2], 0.22) # the badge of the lock is in the middle
	var lid := PackedVector2Array()
	for i in range(24):
		var a := TAU * i / 24.0
		lid.append(center + Vector2(cos(a) * 25.0, sin(a) * 14.0 * (1.0 - 0.45 * absf(cos(a)))))
	canvas.draw_colored_polygon(lid, Color("#F4EC7A"))
	lid.append(lid[0])
	canvas.draw_polyline(lid, VintageTheme.INK, 3.6, true)
	canvas.draw_circle(center, 9.0, Color("#C98A2E"))
	canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -11), center + Vector2(3.4, 0), center + Vector2(0, 11), center + Vector2(-3.4, 0)]), VintageTheme.INK)


## A crow sits on a cell and hides it.
func _draw_crow(canvas: CanvasItem, quad: PackedVector2Array, look: int) -> void:
	canvas.draw_colored_polygon(quad, Color("#1B1E2E", 0.62))
	canvas.draw_polyline(PackedVector2Array([quad[0], quad[1], quad[2], quad[3], quad[0]]), VintageTheme.INK, 3.0, true)
	var side := 1.0 if look % 2 == 0 else -1.0
	var on := Transform2D(0.0, Vector2(side, 1), 0.0, (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25)
	var feather := Color("#2B3048")
	for x: float in [-4.0, 4.0]:
		canvas.draw_line(on * Vector2(x, 10), on * Vector2(x + 2, 19), Color("#D9962E"), 2.6, true)
	for part: Array in [
		[PackedVector2Array([Vector2(-10, 2), Vector2(-27, 13), Vector2(-24, 17), Vector2(-6, 12)]), feather.darkened(0.25)],
		[PackedVector2Array([Vector2(12, -15), Vector2(25, -10), Vector2(12, -7)]), Color("#E0A33A")],
		[PackedVector2Array([Vector2(-14, 2), Vector2(-8, -8), Vector2(0, -12), Vector2(3, -20), Vector2(10, -22), Vector2(16, -17), Vector2(16, -9), Vector2(13, 2), Vector2(6, 11), Vector2(-5, 13), Vector2(-12, 9)]), feather],
		[PackedVector2Array([Vector2(-4, -5), Vector2(7, -1), Vector2(-2, 7), Vector2(-17, 9)]), feather.lightened(0.16)],
	]:
		var shape := on * (part[0] as PackedVector2Array)
		canvas.draw_colored_polygon(shape, part[1])
		shape.append(shape[0])
		canvas.draw_polyline(shape, VintageTheme.INK, 2.4, true)
	canvas.draw_circle(on * Vector2(10, -15), 3.0, Color("#FFD84A"))
	canvas.draw_circle(on * Vector2(11, -15), 1.4, VintageTheme.INK)


## Two arrows that point against each other: this move goes the other way round.
func _draw_mirror(canvas: CanvasItem) -> void:
	var center := _project_point_3d(Vector3(-1.5, 1.5, -1.5)) * 1.045 + Vector2(0, -24)
	var box := PackedVector2Array([center + Vector2(0, -24), center + Vector2(38, 0), center + Vector2(0, 24), center + Vector2(-38, 0)])
	canvas.draw_colored_polygon(box, Color("#5B2F8E"))
	box.append(box[0])
	canvas.draw_polyline(box, VintageTheme.INK, 7.0, true)
	canvas.draw_polyline(box, Color("#FFD84A"), 2.8, true)
	for row: Array in [[-5.5, 1.0], [5.5, -1.0]]:
		var y: float = row[0]
		var way: float = row[1]
		canvas.draw_line(center + Vector2(-13 * way, y), center + Vector2(8 * way, y), Color("#FFF1C4"), 3.4, true)
		canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(16 * way, y), center + Vector2(6 * way, y - 6), center + Vector2(6 * way, y + 6)]), Color("#FFF1C4"))


func play_swaps(pairs: Array) -> void:
	for pair: Dictionary in pairs:
		var face := int(pair["face"])
		var cells: Array = [int(pair["a"]), int(pair["b"])]
		_pulse_pattern_cells(face, cells, Color("#E58BFF", 0.85), 0.0, 1.14)
		_spawn_retro_sparkles(_get_cells_centroid_iso(face, cells), Color("#E58BFF"), 6, 26.0)


func play_theft(face: int, index: int, item_id: String, label: String = "УКРАДЕНО") -> void:
	if not face in CubeLogic.VISIBLE_FACES:
		return
	var at := _get_cells_centroid_iso(face, [index])
	_pulse_pattern_cells(face, [index], Color("#FF4757", 0.85), 0.0, 1.14)
	_spawn_retro_sparkles(at, Color("#FFD84A"), 5, 24.0)
	_spawn_score_popup(at, label, Color("#FF8A6B"), item_id)


## The combination that the werewolf has eaten.
func play_devoured(pattern: Dictionary) -> void:
	var face := int(pattern["face"])
	_pulse_pattern_cells(face, pattern["cells"], Color("#FF3B3B", 0.90), 0.0, 1.10)
	_spawn_score_popup(_get_cells_centroid_iso(face, pattern["cells"]), "СЪЕДЕНО", Color("#FF6B5E"))
	shake_requested.emit(6.0, 10.0)


func _draw_debuff_cross(canvas: CanvasItem, pts: PackedVector2Array) -> void:
	if pts.size() < 4:
		return
	var back_col := Color("#1E242B", 0.52)
	var red_col := Color("#C0392B", 0.74)
	canvas.draw_line(pts[0], pts[2], back_col, 4.4, true)
	canvas.draw_line(pts[1], pts[3], back_col, 4.4, true)
	canvas.draw_line(pts[0], pts[2], red_col, 2.5, true)
	canvas.draw_line(pts[1], pts[3], red_col, 2.5, true)


func _draw_aim_overlays_3d(canvas: CanvasItem) -> void:
	if _aim_hover_face < 0 or _aim_hover_idx < 0:
		return

	var pulse := 0.55 + 0.45 * sin(_aim_pulse_time)
	var sid := String(_aim_sticker.get("id", StickerManager.ID_LIGHTNING))
	var preview := StickerManager.get_aim_preview_info(sid, _aim_hover_face, _aim_hover_idx, _cube_ref, _run_mgr_ref)
	var target_cells: Array = preview.get("cells", [_aim_hover_idx])

	var area_col := Color("#FFE600")
	if sid == StickerManager.ID_ROOK:
		area_col = Color("#48DBFB")
	elif sid == StickerManager.ID_BISHOP:
		area_col = Color("#2ED573")
	elif sid == StickerManager.ID_PRISM:
		area_col = Color("#C084FC")
	elif sid == StickerManager.ID_BOMB:
		area_col = Color("#FF9F43")
	elif sid == StickerManager.ID_MASOCHIST:
		area_col = Color("#FF4D6D")
	elif sid == StickerManager.ID_DOUBLET:
		area_col = Color("#F9CA24")

	# 1. Highlight target pattern cells (whole face for Lightning, 5-cell '+' 3D blast for Bomb, row/diag/cell for others).
	if sid == StickerManager.ID_LIGHTNING:
		for i in range(CubeLogic.CELLS_PER_FACE):
			var q := _get_iso_sticker_quad(_aim_hover_face, floori(float(i) / 3.0), i % 3, STICKER_MARGIN)
			canvas.draw_colored_polygon(q, Color("#2ED573", 0.14 + 0.08 * pulse))
		var face_corners := _get_face_corners_3d(_aim_hover_face)
		var face_pts := PackedVector2Array()
		for c in face_corners:
			face_pts.append(_project_point_3d(c) + _rot_shake_offset)
		face_pts.append(face_pts[0])
		canvas.draw_polyline(face_pts, Color("#2ED573", 0.92), 5.0, true)
		canvas.draw_polyline(face_pts, Color("#F9CA24", 0.96), 2.4, true)
	elif sid == StickerManager.ID_BOMB:
		pass
	else:
		for ci in target_cells:
			var cell_i := int(ci)
			var q := _get_iso_sticker_quad(_aim_hover_face, floori(float(cell_i) / 3.0), cell_i % 3, STICKER_MARGIN)
			var q_closed := PackedVector2Array([q[0], q[1], q[2], q[3], q[0]])
			canvas.draw_colored_polygon(q, Color(area_col, 0.22 + 0.14 * pulse))
			canvas.draw_polyline(q_closed, Color(area_col, 0.78 + 0.22 * pulse), 3.4, true)
			if sid == StickerManager.ID_ROOK or sid == StickerManager.ID_BISHOP or sid == StickerManager.ID_DOUBLET:
				var q_center := (q[0] + q[1] + q[2] + q[3]) * 0.25
				canvas.draw_circle(q_center, 4.2 + 1.0 * pulse, Color(area_col, 0.90))

	# 2. Hovered sticker placement marker.
	var h_quad := _get_iso_sticker_quad(_aim_hover_face, floori(float(_aim_hover_idx) / 3.0), _aim_hover_idx % 3, STICKER_MARGIN)
	var h_center := (h_quad[0] + h_quad[1] + h_quad[2] + h_quad[3]) * 0.25
	var h_closed := PackedVector2Array([h_quad[0], h_quad[1], h_quad[2], h_quad[3], h_quad[0]])
	var cursor_col := Color("#FFE600")
	if sid == StickerManager.ID_PRISM:
		cursor_col = Color("#74EBD5")
	elif sid == StickerManager.ID_BOMB:
		cursor_col = Color("#FF9F43")
	elif sid == StickerManager.ID_MASOCHIST:
		cursor_col = Color("#FF4D6D")
	elif sid == StickerManager.ID_DOUBLET:
		cursor_col = Color("#74EBD5")
	canvas.draw_polyline(h_closed, cursor_col, 3.6, true)
	canvas.draw_circle(h_center, 7.2 + 1.6 * pulse, Color(cursor_col, 0.30))
	canvas.draw_arc(h_center, 7.2 + 1.6 * pulse, 0.0, TAU, 20, cursor_col, 2.2, true)
	if sid == StickerManager.ID_PRISM:
		for k in range(4):
			canvas.draw_line(h_center, h_center.lerp(h_quad[k], 0.72), Color("#FFFFFF", 0.55 + 0.30 * pulse), 1.6, true)

	# 3. For Lightning & Bomb: highlight all 3D wrapped cells (plus hidden-face edge badges & sticker destruction warnings).
	var risk_targets: Array = preview.get("risk_targets", [])
	var face_normals := {
		CubeLogic.Face.U: Vector3(0, 1, 0),
		CubeLogic.Face.D: Vector3(0, -1, 0),
		CubeLogic.Face.L: Vector3(-1, 0, 0),
		CubeLogic.Face.R: Vector3(1, 0, 0),
		CubeLogic.Face.F: Vector3(0, 0, 1),
		CubeLogic.Face.B: Vector3(0, 0, -1),
	}
	for t in risk_targets:
		var tf: int = t["face"]
		var ti: int = t["index"]
		var has_existing := false
		var t_flat := tf * 9 + ti
		if t_flat >= 0 and t_flat < _stickers_cache.size():
			has_existing = not _stickers_cache[t_flat].is_empty()

		if tf in CubeLogic.VISIBLE_FACES:
			var tq := _get_iso_sticker_quad(tf, floori(float(ti) / 3.0), ti % 3, STICKER_MARGIN)
			var tc := (tq[0] + tq[1] + tq[2] + tq[3]) * 0.25
			var t_closed := PackedVector2Array([tq[0], tq[1], tq[2], tq[3], tq[0]])

			if sid == StickerManager.ID_BOMB:
				var fill_c := Color("#FF4757", 0.36 + 0.20 * pulse) if has_existing else Color("#FF9F43", 0.26 + 0.14 * pulse)
				var rim_c := Color("#FF1744", 0.85 + 0.15 * pulse) if has_existing else Color("#FF9F43", 0.84 + 0.16 * pulse)
				canvas.draw_colored_polygon(tq, fill_c)
				canvas.draw_polyline(t_closed, rim_c, 4.2 + 1.0 * pulse, true)
				canvas.draw_polyline(t_closed, Color("#FFD32A", 0.85), 1.8, true)
				if has_existing:
					_draw_red_cross_badge(canvas, tc, true, pulse)
				elif not (tf == _aim_hover_face and ti == _aim_hover_idx):
					canvas.draw_circle(tc, 4.5 + 1.0 * pulse, Color("#FFD32A", 0.92))
			else:
				var fill_alpha := (0.40 + 0.25 * pulse) if has_existing else (0.18 + 0.14 * pulse)
				var border_w := (5.2 + 1.4 * pulse) if has_existing else (3.4 + 1.0 * pulse)
				var red_col := Color("#FF1744", 0.72 + 0.28 * pulse)

				canvas.draw_colored_polygon(tq, Color("#FF1744", fill_alpha))
				canvas.draw_polyline(t_closed, red_col, border_w, true)
				if has_existing:
					canvas.draw_polyline(t_closed, Color("#FFD600", 0.85 + 0.15 * pulse), 2.0, true)
				_draw_red_cross_badge(canvas, tc, has_existing, pulse)
		else:
			var adj_dir := _project_point_3d(face_normals[tf]).normalized()
			var marker_pos := h_center + adj_dir * 26.0
			var badge_col := Color("#FF9F43", 0.86 + 0.14 * pulse) if (sid == StickerManager.ID_BOMB and not has_existing) else Color("#FF1744", 0.78 + 0.22 * pulse)
			canvas.draw_line(h_center + adj_dir * 10.0, marker_pos, badge_col, 2.2, true)
			canvas.draw_circle(marker_pos, 11.0 if has_existing else 9.5, Color("#1A0B12", 0.92))
			canvas.draw_arc(
				marker_pos,
				11.0 if has_existing else 9.5,
				0.0,
				TAU,
				20,
				Color("#FFD600") if has_existing else badge_col,
				2.4 if has_existing else 1.8,
				true
			)
			if sid == StickerManager.ID_BOMB and not has_existing:
				var font := VintageTheme.PIXEL_BOLD
				if font != null:
					var ts := font.get_string_size("+5", HORIZONTAL_ALIGNMENT_CENTER, -1, VintageTheme.SIZE_SMALL)
					canvas.draw_string(font, marker_pos + Vector2(-ts.x * 0.5, ts.y * 0.34), "+5", HORIZONTAL_ALIGNMENT_LEFT, -1, VintageTheme.SIZE_SMALL, Color("#FFD32A"))
			else:
				_draw_red_cross_badge(canvas, marker_pos, has_existing, pulse)


func _try_handle_keyboard_roll(key_ev: InputEventKey) -> bool:
	match key_ev.keycode:
		Key.KEY_W, Key.KEY_UP:
			cube_roll_requested.emit(RollAxis.X, true)
			return true
		Key.KEY_S, Key.KEY_DOWN:
			cube_roll_requested.emit(RollAxis.X, false)
			return true
		Key.KEY_A, Key.KEY_LEFT:
			cube_roll_requested.emit(RollAxis.Y, true)
			return true
		Key.KEY_D, Key.KEY_RIGHT:
			cube_roll_requested.emit(RollAxis.Y, false)
			return true
		Key.KEY_Q:
			cube_roll_requested.emit(RollAxis.Z, false)
			return true
		Key.KEY_E:
			cube_roll_requested.emit(RollAxis.Z, true)
			return true
	return false


func _draw_workshop_overlays_3d(canvas: CanvasItem) -> void:
	var pulse := 0.55 + 0.45 * sin(_aim_pulse_time)
	var target_col := CubeLogic.get_color(_workshop_color_id)

	match _workshop_mode:
		RunManager.WORKSHOP_PLATE:
			if _workshop_hover_face in CubeLogic.VISIBLE_FACES and _workshop_hover_idx >= 0:
				var q := _get_iso_sticker_quad(_workshop_hover_face, floori(float(_workshop_hover_idx) / 3.0), _workshop_hover_idx % 3, STICKER_MARGIN)
				var q_closed := PackedVector2Array([q[0], q[1], q[2], q[3], q[0]])
				canvas.draw_colored_polygon(q, Color(target_col, 0.58 + 0.18 * pulse))
				canvas.draw_polyline(q_closed, Color("#FFFFFF", 0.92), 3.6, true)
		RunManager.WORKSHOP_CORNER:
			# Subtle guides on all visible corner cells
			for f in CubeLogic.VISIBLE_FACES:
				for ci: int in [0, 2, 6, 8]:
					var qg := _get_iso_sticker_quad(f, floori(float(ci) / 3.0), ci % 3, STICKER_MARGIN)
					var qg_closed := PackedVector2Array([qg[0], qg[1], qg[2], qg[3], qg[0]])
					canvas.draw_polyline(qg_closed, Color("#F9CA24", 0.35 + 0.15 * pulse), 1.8, true)
			if _workshop_hover_face in CubeLogic.VISIBLE_FACES and _workshop_hover_idx in [0, 2, 6, 8]:
				var corner_cells := CubeLogic.get_corner_cubie_cells(_workshop_hover_face, _workshop_hover_idx)
				for cr in corner_cells:
					var cf := int(cr["face"])
					var ci := int(cr["index"])
					if cf in CubeLogic.VISIBLE_FACES:
						var qc := _get_iso_sticker_quad(cf, floori(float(ci) / 3.0), ci % 3, STICKER_MARGIN)
						var qc_closed := PackedVector2Array([qc[0], qc[1], qc[2], qc[3], qc[0]])
						canvas.draw_colored_polygon(qc, Color(target_col, 0.62 + 0.18 * pulse))
						canvas.draw_polyline(qc_closed, Color("#FFFFFF", 0.95), 3.8, true)
		RunManager.WORKSHOP_SCRAPER:
			var font := VintageTheme.PIXEL_BOLD
			for f in CubeLogic.VISIBLE_FACES:
				for ci in range(CubeLogic.CELLS_PER_FACE):
					var flat_idx := f * 9 + ci
					var has_st := flat_idx < _stickers_cache.size() and not _stickers_cache[flat_idx].is_empty()
					var cell_col := _cells_cache[flat_idx] if flat_idx < _cells_cache.size() else CubeLogic.COLOR_EMPTY
					if not has_st and cell_col == CubeLogic.COLOR_EMPTY:
						continue
					var qs := _get_iso_sticker_quad(f, floori(float(ci) / 3.0), ci % 3, STICKER_MARGIN)
					var qs_closed := PackedVector2Array([qs[0], qs[1], qs[2], qs[3], qs[0]])
					var is_h := (f == _workshop_hover_face and ci == _workshop_hover_idx)
					if has_st:
						canvas.draw_colored_polygon(qs, Color("#F9CA24", 0.34 + 0.18 * pulse) if is_h else Color("#FF9F43", 0.14 + 0.06 * pulse))
						canvas.draw_polyline(qs_closed, Color("#FFFFFF") if is_h else Color("#F9CA24", 0.85), 3.8 if is_h else 2.2, true)
						if font != null and is_h:
							var sell_p := StickerManager.get_sticker_sell_price(_stickers_cache[flat_idx])
							var center := (qs[0] + qs[1] + qs[2] + qs[3]) * 0.25
							var pill_c := center + Vector2(0, -13)
							var txt := "+%d" % sell_p
							canvas.draw_circle(pill_c, 9.5, Color("#181204", 0.92))
							canvas.draw_arc(pill_c, 9.5, 0.0, TAU, 16, Color("#F9CA24"), 1.5, true)
							var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, VintageTheme.SIZE_SMALL)
							canvas.draw_string(font, pill_c + Vector2(-ts.x * 0.5, ts.y * 0.34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, VintageTheme.SIZE_SMALL, Color("#F9CA24"))
					elif is_h:
						canvas.draw_colored_polygon(qs, Color("#0E1014", 0.65 + 0.15 * pulse))
						canvas.draw_polyline(qs_closed, Color("#74EBD5", 0.95), 3.6, true)
						canvas.draw_line(qs[0].lerp(qs[2], 0.22), qs[2].lerp(qs[0], 0.22), Color("#FF9F43", 0.90), 2.4, true)
		RunManager.WORKSHOP_TWEEZERS:
			if _tweezers_first_face < 0:
				if _workshop_hover_face in CubeLogic.VISIBLE_FACES and _workshop_hover_idx >= 0:
					var qt := _get_iso_sticker_quad(_workshop_hover_face, floori(float(_workshop_hover_idx) / 3.0), _workshop_hover_idx % 3, STICKER_MARGIN)
					var qt_closed := PackedVector2Array([qt[0], qt[1], qt[2], qt[3], qt[0]])
					canvas.draw_colored_polygon(qt, Color("#38BDF8", 0.34 + 0.16 * pulse))
					canvas.draw_polyline(qt_closed, Color("#74EBD5", 0.96), 3.6, true)
			else:
				if _tweezers_first_face in CubeLogic.VISIBLE_FACES:
					var q1 := _get_iso_sticker_quad(_tweezers_first_face, floori(float(_tweezers_first_idx) / 3.0), _tweezers_first_idx % 3, STICKER_MARGIN)
					var q1_closed := PackedVector2Array([q1[0], q1[1], q1[2], q1[3], q1[0]])
					var c1 := (q1[0] + q1[1] + q1[2] + q1[3]) * 0.25
					canvas.draw_colored_polygon(q1, Color("#38BDF8", 0.44 + 0.20 * pulse))
					canvas.draw_polyline(q1_closed, Color("#FFE600", 0.98), 4.0, true)
					canvas.draw_circle(c1, 6.0, Color("#101A24", 0.85))
					canvas.draw_arc(c1, 6.0, 0.0, TAU, 16, Color("#74EBD5"), 1.8, true)

					var neighbors := CubeLogic.get_orthogonal_neighbors_on_face(_tweezers_first_face, _tweezers_first_idx)
					for nb_idx in neighbors:
						var qn := _get_iso_sticker_quad(_tweezers_first_face, floori(float(nb_idx) / 3.0), nb_idx % 3, STICKER_MARGIN)
						var qn_closed := PackedVector2Array([qn[0], qn[1], qn[2], qn[3], qn[0]])
						var cn := (qn[0] + qn[1] + qn[2] + qn[3]) * 0.25
						var is_nb_h := (_workshop_hover_face == _tweezers_first_face and _workshop_hover_idx == nb_idx)
						canvas.draw_colored_polygon(qn, Color("#74EBD5", 0.48 + 0.18 * pulse) if is_nb_h else Color("#38BDF8", 0.20 + 0.10 * pulse))
						canvas.draw_polyline(qn_closed, Color("#FFFFFF", 0.98) if is_nb_h else Color("#74EBD5", 0.86), 3.6 if is_nb_h else 2.2, true)
						var line_col := Color("#FFE600", 0.95) if is_nb_h else Color("#74EBD5", 0.55)
						canvas.draw_line(c1.lerp(cn, 0.28), cn.lerp(c1, 0.22), line_col, 2.6 if is_nb_h else 1.8, true)


func _draw_red_cross_badge(canvas: CanvasItem, center: Vector2, bright: bool, pulse: float) -> void:
	var r := 6.8 if bright else 5.4
	canvas.draw_circle(center, r + 2.5, Color("#14080E", 0.85))
	var cross_col := Color("#FF8A80") if bright else Color("#FF4757")
	var w := (2.8 + 0.6 * pulse) if bright else 2.2
	canvas.draw_line(center + Vector2(-r, -r), center + Vector2(r, r), cross_col, w, true)
	canvas.draw_line(center + Vector2(-r, r), center + Vector2(r, -r), cross_col, w, true)


func _get_face_corners_3d(face: int) -> Array[Vector3]:
	match face:
		CubeLogic.Face.U:
			return [Vector3(-1.5, 1.5, -1.5), Vector3(1.5, 1.5, -1.5), Vector3(1.5, 1.5, 1.5), Vector3(-1.5, 1.5, 1.5)]
		CubeLogic.Face.D:
			return [Vector3(-1.5, -1.5, 1.5), Vector3(1.5, -1.5, 1.5), Vector3(1.5, -1.5, -1.5), Vector3(-1.5, -1.5, -1.5)]
		CubeLogic.Face.F:
			return [Vector3(-1.5, 1.5, 1.5), Vector3(1.5, 1.5, 1.5), Vector3(1.5, -1.5, 1.5), Vector3(-1.5, -1.5, 1.5)]
		CubeLogic.Face.B:
			return [Vector3(1.5, 1.5, -1.5), Vector3(-1.5, 1.5, -1.5), Vector3(-1.5, -1.5, -1.5), Vector3(1.5, -1.5, -1.5)]
		CubeLogic.Face.R:
			return [Vector3(1.5, 1.5, 1.5), Vector3(1.5, 1.5, -1.5), Vector3(1.5, -1.5, -1.5), Vector3(1.5, -1.5, 1.5)]
		CubeLogic.Face.L:
			return [Vector3(-1.5, 1.5, -1.5), Vector3(-1.5, 1.5, 1.5), Vector3(-1.5, -1.5, 1.5), Vector3(-1.5, -1.5, -1.5)]
		_:
			return []


func _get_cubie_outer_faces(cx: int, cy: int, cz: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cy == 1:
		var row := cz + 1
		var col := cx + 1
		out.append({"face": CubeLogic.Face.U, "idx": row * 3 + col, "normal": Vector3(0, 1, 0), "u_ax": Vector3(1, 0, 0), "v_ax": Vector3(0, 0, 1)})
	if cy == -1:
		var row := 1 - cz
		var col := cx + 1
		out.append({"face": CubeLogic.Face.D, "idx": row * 3 + col, "normal": Vector3(0, -1, 0), "u_ax": Vector3(1, 0, 0), "v_ax": Vector3(0, 0, -1)})
	if cz == 1:
		var row := 1 - cy
		var col := cx + 1
		out.append({"face": CubeLogic.Face.F, "idx": row * 3 + col, "normal": Vector3(0, 0, 1), "u_ax": Vector3(1, 0, 0), "v_ax": Vector3(0, -1, 0)})
	if cz == -1:
		var row := 1 - cy
		var col := 1 - cx
		out.append({"face": CubeLogic.Face.B, "idx": row * 3 + col, "normal": Vector3(0, 0, -1), "u_ax": Vector3(-1, 0, 0), "v_ax": Vector3(0, -1, 0)})
	if cx == 1:
		var row := 1 - cy
		var col := 1 - cz
		out.append({"face": CubeLogic.Face.R, "idx": row * 3 + col, "normal": Vector3(1, 0, 0), "u_ax": Vector3(0, 0, -1), "v_ax": Vector3(0, -1, 0)})
	if cx == -1:
		var row := 1 - cy
		var col := cz + 1
		out.append({"face": CubeLogic.Face.L, "idx": row * 3 + col, "normal": Vector3(-1, 0, 0), "u_ax": Vector3(0, 0, 1), "v_ax": Vector3(0, -1, 0)})
	return out


func _make_world_quad(center: Vector3, u_ax: Vector3, v_ax: Vector3, half: float, rot_axis: Vector3, angle: float) -> Array[Vector3]:
	var du := u_ax * half
	var dv := v_ax * half
	var corners: Array[Vector3] = [
		center - du - dv,
		center + du - dv,
		center + du + dv,
		center - du + dv,
	]
	if absf(angle) > 0.0001:
		for i in range(4):
			corners[i] = corners[i].rotated(rot_axis, angle)
	return corners


func _project_quad_3d(quad: Array[Vector3]) -> Dictionary:
	var pts := PackedVector2Array()
	var z_sum := 0.0
	for p in quad:
		pts.append(_project_point_3d(p) + _rot_shake_offset)
		z_sum += p.dot(_cam_eye)
	return {
		"pts": pts,
		"z": z_sum * 0.25,
	}


func _project_point_3d(p: Vector3) -> Vector2:
	return Vector2(p.dot(_cam_right), -p.dot(_cam_up)) * ISO_SCALE


func _compute_3d_face_shade(rot_normal: Vector3) -> float:
	# Delegate to vector surface lighting helper for consistent shade, rim & specular response.
	return float(_compute_3d_surface_light(rot_normal)["shade"])


func _compute_3d_surface_light(rot_normal: Vector3) -> Dictionary:
	rot_normal = _pose * rot_normal # the lamp stays in the room when the whole cube turns
	# Key directional light from top-front-left + cool rim bounce from opposite right-back side
	# + Blinn-Phong clearcoat specular term for glossy sticker highlights during turns.
	var light_dir := Vector3(-0.22, 0.90, 0.38).normalized()
	var rim_dir := Vector3(0.76, 0.22, -0.61).normalized()
	var ndl := clampf(rot_normal.dot(light_dir), -1.0, 1.0)
	var shade := clampf(0.80 + 0.22 * ndl, 0.60, 1.02)

	var ndv := clampf(rot_normal.dot(CAM_EYE), 0.0, 1.0)
	var grazing := pow(1.0 - ndv, 1.35)
	var rim_align := clampf(rot_normal.dot(rim_dir) * 0.5 + 0.5, 0.0, 1.0)
	var rim := clampf(grazing * (0.35 + 0.65 * rim_align), 0.0, 1.0)

	var half_vec := (light_dir + CAM_EYE).normalized()
	var spec := pow(maxf(rot_normal.dot(half_vec), 0.0), 26.0)
	return {
		"shade": shade,
		"rim": rim,
		"spec": spec,
	}


func _inset_quad_points(pts: PackedVector2Array, ratio: float, shadow_bias: Vector2) -> PackedVector2Array:
	var c := (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
	var res := PackedVector2Array()
	for i in range(4):
		res.append(c + (pts[i] - c) * ratio + shadow_bias)
	return res


func _build_specular_sheen_poly(pts: PackedVector2Array) -> PackedVector2Array:
	var c := (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
	var light_2d := Vector2(-0.42, -0.91).normalized()
	var best_idx := 0
	var best_dot := -999.0
	for i in range(4):
		var d := (pts[i] - c).normalized().dot(light_2d)
		if d > best_dot:
			best_dot = d
			best_idx = i
	var prev_idx := (best_idx + 3) % 4
	var next_idx := (best_idx + 1) % 4
	var p_best := pts[best_idx]
	var p_prev_mid := p_best.lerp(pts[prev_idx], 0.58)
	var p_next_mid := p_best.lerp(pts[next_idx], 0.58)
	var p_center := c.lerp(p_best, 0.14)
	return PackedVector2Array([p_best, p_next_mid, p_center, p_prev_mid])


func _build_quad_bevel_edges(pts: PackedVector2Array, light_col: Color, shadow_col: Color, light_w: float, shadow_w: float) -> Array[Dictionary]:
	var c := (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
	var light_2d := Vector2(-0.42, -0.91).normalized()
	var edges: Array[Dictionary] = []
	for i in range(4):
		var a := pts[i]
		var b := pts[(i + 1) % 4]
		var mid := (a + b) * 0.5
		var edge_dot := (mid - c).normalized().dot(light_2d)
		if edge_dot >= 0.04:
			edges.append({"a": a, "b": b, "col": light_col, "w": light_w})
		elif edge_dot <= -0.04:
			edges.append({"a": a, "b": b, "col": shadow_col, "w": shadow_w})
	return edges


# ==============================================================================
# Swipe Axis / Move Resolution & 2D Net Geometry Helpers
# ==============================================================================

func _hit_test_iso(local_pos: Vector2) -> Dictionary:
	for face in CubeLogic.VISIBLE_FACES:
		var polys: Array = _hit_polys.get(face, [])
		for idx in range(mini(9, polys.size())):
			if Geometry2D.is_point_in_polygon(local_pos, polys[idx]):
				return {
					"face": face,
					"index": idx,
					"row": floori(float(idx) / 3.0),
					"col": idx % 3,
				}
	return {}


func _decompose_iso_delta(vis_face: int, delta: Vector2) -> Dictionary:
	if vis_face < 0:
		return {"valid": false}

	var col_dir: Vector2
	var row_dir: Vector2
	match vis_face:
		CubeLogic.Face.U:
			col_dir = U_VEC.normalized()
			row_dir = V_VEC.normalized()
		CubeLogic.Face.F:
			col_dir = U_VEC.normalized()
			row_dir = -W_VEC.normalized()
		CubeLogic.Face.R:
			col_dir = -V_VEC.normalized()
			row_dir = -W_VEC.normalized()
		_:
			return {"valid": false}

	var det := col_dir.x * row_dir.y - col_dir.y * row_dir.x
	if absf(det) < 0.001:
		return {"valid": false}

	return {
		"valid": true,
		"a_col": (delta.x * row_dir.y - delta.y * row_dir.x) / det,
		"a_row": (col_dir.x * delta.y - col_dir.y * delta.x) / det,
	}


func _resolve_swipe_move(vis_face: int, row: int, col: int, along_col: bool, positive: bool) -> Dictionary:
	if vis_face < 0:
		return {"valid": false}

	var is_slice := false
	var target_id := -1
	var cw := true

	match vis_face:
		CubeLogic.Face.U:
			if along_col:
				match row:
					0:
						target_id = CubeLogic.Face.B
						cw = not positive
					1:
						is_slice = true
						target_id = CubeLogic.Slice.S
						cw = positive
					2:
						target_id = CubeLogic.Face.F
						cw = positive
			else:
				match col:
					0:
						target_id = CubeLogic.Face.L
						cw = positive
					1:
						is_slice = true
						target_id = CubeLogic.Slice.M
						cw = positive
					2:
						target_id = CubeLogic.Face.R
						cw = not positive

		CubeLogic.Face.F:
			if along_col:
				match row:
					0:
						target_id = CubeLogic.Face.U
						cw = not positive
					1:
						is_slice = true
						target_id = CubeLogic.Slice.E
						cw = positive
					2:
						target_id = CubeLogic.Face.D
						cw = positive
			else:
				match col:
					0:
						target_id = CubeLogic.Face.L
						cw = positive
					1:
						is_slice = true
						target_id = CubeLogic.Slice.M
						cw = positive
					2:
						target_id = CubeLogic.Face.R
						cw = not positive

		CubeLogic.Face.R:
			if along_col:
				match row:
					0:
						target_id = CubeLogic.Face.U
						cw = not positive
					1:
						is_slice = true
						target_id = CubeLogic.Slice.E
						cw = positive
					2:
						target_id = CubeLogic.Face.D
						cw = positive
			else:
				match col:
					0:
						target_id = CubeLogic.Face.F
						cw = positive
					1:
						is_slice = true
						target_id = CubeLogic.Slice.S
						cw = positive
					2:
						target_id = CubeLogic.Face.B
						cw = not positive

	var blocked := false
	if _cube_ref != null:
		blocked = (
			_cube_ref.is_slice_move_blocked(target_id) if is_slice
			else _cube_ref.is_layer_move_blocked(target_id)
		)

	return {
		"valid": target_id >= 0,
		"is_slice": is_slice,
		"target_id": target_id,
		"clockwise": cw,
		"blocked": blocked,
	}


func _get_move_3d_params(is_slice: bool, target_id: int, clockwise: bool) -> Dictionary:
	var cw_sign := 1.0 if clockwise else -1.0
	if is_slice:
		match target_id:
			CubeLogic.Slice.M:
				return {"axis": RollAxis.X, "slice_coord": 0, "angle_90_rad": (PI * 0.5) * cw_sign}
			CubeLogic.Slice.E:
				return {"axis": RollAxis.Y, "slice_coord": 0, "angle_90_rad": (PI * 0.5) * cw_sign}
			CubeLogic.Slice.S:
				return {"axis": RollAxis.Z, "slice_coord": 0, "angle_90_rad": (-PI * 0.5) * cw_sign}
	else:
		match target_id:
			CubeLogic.Face.U:
				return {"axis": RollAxis.Y, "slice_coord": 1, "angle_90_rad": (-PI * 0.5) * cw_sign}
			CubeLogic.Face.D:
				return {"axis": RollAxis.Y, "slice_coord": -1, "angle_90_rad": (PI * 0.5) * cw_sign}
			CubeLogic.Face.L:
				return {"axis": RollAxis.X, "slice_coord": -1, "angle_90_rad": (PI * 0.5) * cw_sign}
			CubeLogic.Face.R:
				return {"axis": RollAxis.X, "slice_coord": 1, "angle_90_rad": (-PI * 0.5) * cw_sign}
			CubeLogic.Face.F:
				return {"axis": RollAxis.Z, "slice_coord": 1, "angle_90_rad": (-PI * 0.5) * cw_sign}
			CubeLogic.Face.B:
				return {"axis": RollAxis.Z, "slice_coord": -1, "angle_90_rad": (PI * 0.5) * cw_sign}
	return {"axis": RollAxis.Y, "slice_coord": 0, "angle_90_rad": 0.0}


func _get_iso_sticker_quad(face: int, row: int, col: int, gap: float) -> PackedVector2Array:
	var u0 := float(col) + gap
	var u1 := float(col + 1) - gap
	var v0 := float(row) + gap
	var v1 := float(row + 1) - gap

	var p0: Vector3
	var p1: Vector3
	var p2: Vector3
	var p3: Vector3

	match face:
		CubeLogic.Face.U:
			p0 = Vector3(-1.5 + u0, 1.5, -1.5 + v0)
			p1 = Vector3(-1.5 + u1, 1.5, -1.5 + v0)
			p2 = Vector3(-1.5 + u1, 1.5, -1.5 + v1)
			p3 = Vector3(-1.5 + u0, 1.5, -1.5 + v1)
		CubeLogic.Face.F:
			p0 = Vector3(-1.5 + u0, 1.5 - v0, 1.5)
			p1 = Vector3(-1.5 + u1, 1.5 - v0, 1.5)
			p2 = Vector3(-1.5 + u1, 1.5 - v1, 1.5)
			p3 = Vector3(-1.5 + u0, 1.5 - v1, 1.5)
		CubeLogic.Face.R:
			p0 = Vector3(1.5, 1.5 - v0, 1.5 - u0)
			p1 = Vector3(1.5, 1.5 - v0, 1.5 - u1)
			p2 = Vector3(1.5, 1.5 - v1, 1.5 - u1)
			p3 = Vector3(1.5, 1.5 - v1, 1.5 - u0)
		_:
			return PackedVector2Array()

	return PackedVector2Array([
		_project_point_3d(p0),
		_project_point_3d(p1),
		_project_point_3d(p2),
		_project_point_3d(p3),
	])


func _get_net_face_center(face: int) -> Vector2:
	var slot: Vector2 = NET_FACE_SLOTS[face]
	var pitch := 3.0 * NET_CELL + NET_FACE_GAP
	return Vector2((slot.x - 1.5) * pitch, (slot.y - 1.0) * pitch + NET_Y_OFFSET)


func _get_net_sticker_quad(face: int, row: int, col: int) -> PackedVector2Array:
	var f_center := _get_net_face_center(face)
	var s_center := f_center + Vector2((float(col) - 1.0) * NET_CELL, (float(row) - 1.0) * NET_CELL)
	var h := NET_CELL * (0.5 - STICKER_MARGIN)
	return PackedVector2Array([
		s_center + Vector2(-h, -h),
		s_center + Vector2(h, -h),
		s_center + Vector2(h, h),
		s_center + Vector2(-h, h),
	])


class _Cube3DCanvas extends Node2D:
	var owner_view: CubeView = null

	func _draw() -> void:
		if owner_view != null:
			owner_view._draw_cube_3d(self)


class _LockBadgeNode extends Node2D:
	var _locked := false

	func set_locked(locked: bool) -> void:
		if _locked != locked:
			_locked = locked
			queue_redraw()

	func _draw() -> void:
		var bg_col := Color("#111B27", 0.88) if _locked else Color("#0B1016", 0.42)
		var rim_col := Color("#F9CA24", 0.96) if _locked else Color(1, 1, 1, 0.45)
		var icon_col := Color("#74EBD5") if _locked else Color(1, 1, 1, 0.72)

		draw_circle(Vector2.ZERO, 10.5, bg_col)
		draw_arc(Vector2.ZERO, 10.5, 0.0, TAU, 24, rim_col, 1.6, true)

		var body := Rect2(Vector2(-4.5, -0.5), Vector2(9.0, 6.8))
		draw_rect(body, icon_col, true)
		if _locked:
			draw_arc(Vector2(0.0, -0.5), 3.2, PI, TAU, 12, icon_col, 1.8, true)
		else:
			draw_arc(Vector2(-1.2, -2.0), 3.2, PI, TAU * 0.92, 12, icon_col, 1.6, true)


## Lightweight 1930s Rubber-Hose 4-point cartoon diamond sparkle particle.
class _RetroSparkleControl extends Control:
	var _r := 9.0
	var _fill := Color("#FFF3C4")

	func _init(r: float = 9.0, fill_col: Color = Color("#FFF3C4")) -> void:
		_r = r
		_fill = fill_col
		custom_minimum_size = Vector2(r * 2.0, r * 2.0)
		size = custom_minimum_size
		pivot_offset = Vector2(r, r)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var ri := _r * 0.28
		var ro := _r * 0.92
		var pts := PackedVector2Array([
			c + Vector2(0, -ro),
			c + Vector2(ri, -ri),
			c + Vector2(ro, 0),
			c + Vector2(ri, ri),
			c + Vector2(0, ro),
			c + Vector2(-ri, ri),
			c + Vector2(-ro, 0),
			c + Vector2(-ri, -ri),
		])
		draw_colored_polygon(pts, _fill)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#18100A"), 1.6, true)
