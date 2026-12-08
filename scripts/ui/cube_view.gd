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
signal animation_finished

enum RollAxis {
	X = 0,
	Y = 1,
	Z = 2,
}

const CELL_SIZE := 44.0
const STICKER_MARGIN := 0.06
const NET_CELL := 32.0
const NET_FACE_GAP := 22.0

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
const DRAG_MAX_ANGLE_DEG := 45.0
const DRAG_COMMIT_ANGLE_DEG := 35.0
const SNAP_BACK_DURATION := 0.15
const FINISH_ROTATE_DURATION := 0.12
const ROLL_DURATION := 0.18
const UNFOLD_DURATION := 0.34
const LOCK_BADGE_RADIUS := 14.0

const PLASTIC_OUTER_COLOR := Color("#13161C")
const PLASTIC_SEAM_COLOR := Color("#0A0C10")
const CAP_GRAPHITE_COLOR := Color("#181A1F")
const CAP_BEVEL_COLOR := Color("#272B35")
const CAP_CORE_LINE_COLOR := Color("#0D0F13")
const CAP_HUB_COLOR := Color("#21252D")

const RIM_DEFAULT_COLOR := Color("#2C3E50")
const RIM_READY_COLOR := Color("#00F5D4")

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
var _locked_cache: Array[bool] = [false, false, false, false, false, false]
var _debuffed_color: int = -1
var _sticker_glow: Array[Color] = []
var _sticker_scale: Array[float] = []

# Sticker aiming state (selecting a cube cell to apply a sticker from case)
var _aim_active := false
var _aim_sticker: Dictionary = {}
var _aim_hover_face := -1
var _aim_hover_idx := -1
var _aim_pulse_time := 0.0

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
var _click_player: AudioStreamPlayer = null

var _cube_ref: CubeLogic = null
var _controls_enabled := true
var _is_animating := false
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
	_stickers_cache.clear()
	_stickers_cache.resize(CubeLogic.TOTAL_CELLS)
	for f in range(CubeLogic.FACE_COUNT):
		for i in range(9):
			_cells_cache[f * 9 + i] = f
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


func _build_net_backdrop() -> void:
	var face_span := 3.0 * NET_CELL
	for face in range(CubeLogic.FACE_COUNT):
		var center := _get_net_face_center(face)
		var half := face_span * 0.5 + 4.0
		var box := Polygon2D.new()
		box.color = Color("#0B1016")
		box.polygon = PackedVector2Array([
			center + Vector2(-half, -half),
			center + Vector2(half, -half),
			center + Vector2(half, half),
			center + Vector2(-half, half),
		])
		_net_backdrop.add_child(box)

		var rim := Line2D.new()
		rim.width = 2.0
		rim.default_color = Color("#2C3E50")
		rim.closed = true
		rim.points = box.polygon
		_net_backdrop.add_child(rim)

		var lbl := Label.new()
		lbl.text = "%s (%s)" % [CubeLogic.FACE_LETTERS[face], CubeLogic.FACE_NAMES[face]]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#95A5A6"))
		lbl.size = Vector2(face_span, 18)
		var label_y := center.y - half - 18.0 if face != CubeLogic.Face.D else center.y + half + 2.0
		lbl.position = Vector2(center.x - face_span * 0.5, label_y)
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

	var st_badge := Label.new()
	st_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	st_badge.size = Vector2(28, 18)
	st_badge.position = Vector2(-14, -9)
	st_badge.add_theme_font_size_override("font_size", 11)
	st_badge.add_theme_color_override("font_color", Color("#FFE600"))
	st_badge.add_theme_color_override("font_outline_color", Color("#0B1016"))
	st_badge.add_theme_constant_override("outline_size", 4)
	st_badge.visible = false
	root.add_child(st_badge)

	var debuff_line1 := Line2D.new()
	debuff_line1.width = 2.6
	debuff_line1.default_color = Color("#C0392B", 0.72)
	debuff_line1.z_index = 2
	debuff_line1.visible = false
	debuff_line1.points = PackedVector2Array([iso_local[0].lerp(iso_local[2], 0.16), iso_local[0].lerp(iso_local[2], 0.84)])
	root.add_child(debuff_line1)

	var debuff_line2 := Line2D.new()
	debuff_line2.width = 2.6
	debuff_line2.default_color = Color("#C0392B", 0.72)
	debuff_line2.z_index = 2
	debuff_line2.visible = false
	debuff_line2.points = PackedVector2Array([iso_local[1].lerp(iso_local[3], 0.16), iso_local[1].lerp(iso_local[3], 0.84)])
	root.add_child(debuff_line2)

	return {
		"root": root,
		"fill": fill,
		"bevel": bevel,
		"st_badge": st_badge,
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
	if _aim_active:
		_aim_pulse_time += delta * 5.4
		if _cube_3d_canvas != null:
			_cube_3d_canvas.queue_redraw()


func set_sticker_aim_mode(active: bool, sticker: Dictionary = {}) -> void:
	if active:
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


func sync_from_cube(cube: CubeLogic) -> void:
	_cube_ref = cube
	_cells_cache = cube.cells.duplicate()
	_stickers_cache.resize(CubeLogic.TOTAL_CELLS)
	for i in range(CubeLogic.TOTAL_CELLS):
		_stickers_cache[i] = cube.cell_stickers[i].duplicate(true)
	_locked_cache = cube.locked_faces.duplicate()

	for face in range(CubeLogic.FACE_COUNT):
		var list: Array = _net_stickers.get(face, [])
		var shade: float = lerpf(FACE_SHADE.get(face, 1.0), 1.0, _unfold_t)
		for i in range(mini(9, list.size())):
			var entry: Dictionary = list[i]
			var color_id := cube.get_cell(face, i)
			var base_col := CubeLogic.get_color(color_id)
			var is_debuffed := (_debuffed_color >= 0 and color_id == _debuffed_color)
			entry["base_color"] = base_col
			entry["debuffed"] = is_debuffed
			var draw_col := base_col.lerp(Color("#4E5663"), 0.56) if is_debuffed else base_col
			(entry["fill"] as Polygon2D).color = Color(draw_col.r * shade, draw_col.g * shade, draw_col.b * shade, 1.0)
			if entry.has("debuff_line1") and entry.has("debuff_line2"):
				(entry["debuff_line1"] as Line2D).visible = is_debuffed
				(entry["debuff_line2"] as Line2D).visible = is_debuffed
			if entry.has("st_badge"):
				var badge := entry["st_badge"] as Label
				var st := cube.get_cell_sticker(face, i)
				if not st.is_empty() and String(st.get("id", "")) == StickerManager.ID_LIGHTNING:
					badge.text = "⚡%d" % int(st.get("timer", 0))
					badge.modulate = Color(0.55, 0.55, 0.55, 0.72) if is_debuffed else Color.WHITE
					badge.visible = true
				else:
					badge.visible = false

	_refresh_lock_visuals()
	_cube_3d_canvas.queue_redraw()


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


## Completes a committed 90-degree 3D rotation smoothly from the current drag angle.
func play_layer_animation(is_slice: bool, target_id: int, clockwise: bool, updated_cube: CubeLogic) -> void:
	_is_animating = true
	_swipe_active = false
	_swipe_axis_locked = false
	_swipe_face = -1
	_pending_move.clear()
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

	var tw := create_tween()
	tw.set_trans(_get_tween_transition())
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_rot_angle, start_rad, target_rad, _get_finish_duration())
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
	_cancel_active_gestures()
	_badges_layer.visible = false
	clear_highlights()

	_rot_active = true
	_rot_is_whole_cube = true
	_rot_axis = axis
	_rot_slice_coord = 0
	_rot_blocked = false
	_rot_ready_rim = false
	_rot_highlight_color = Color(0, 0, 0, 0)

	var target_rad := -PI * 0.5 if clockwise else PI * 0.5
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_set_rot_angle, 0.0, target_rad, ROLL_DURATION)
	await tw.finished

	_rot_active = false
	_rot_is_whole_cube = false
	_rot_angle_rad = 0.0
	_badges_layer.visible = _unfold_t < 0.02
	sync_from_cube(updated_cube)

	_is_animating = false
	animation_finished.emit()


## Snappy visual feedback for full cube scramble without changing camera or moves.
func play_scramble_feedback(updated_cube: CubeLogic) -> void:
	_is_animating = true
	_cancel_active_gestures()
	clear_highlights()
	sync_from_cube(updated_cube)
	play_click_sound()

	var target_node: Node2D = _cube_3d_canvas if not _is_unfolded else _net_stickers_layer
	target_node.scale = Vector2(0.91, 0.91)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(target_node, "scale", Vector2.ONE, 0.16)
	await tw.finished

	target_node.scale = Vector2.ONE
	_is_animating = false
	_cube_3d_canvas.queue_redraw()
	animation_finished.emit()


func _set_rot_angle(angle_rad: float) -> void:
	_rot_angle_rad = angle_rad
	_cube_3d_canvas.queue_redraw()


## Runs the Balatro-style scoring animation:
## 1) Major combos (Full Face, Double Row, Line), 2) Pairs, 3) Active special stickers.
func play_score_wave(eval_result: Dictionary) -> void:
	_is_animating = true
	clear_highlights()

	var running_chips := 0
	var running_mult: float = Scorer.BASE_MULT
	var major_list: Array = eval_result.get("major_patterns", [])
	var pair_list: Array = eval_result.get("pair_patterns", [])

	# Stage 1: Major combos
	for p in major_list:
		var face: int = p["face"]
		var cells: Array = p["cells"]
		var center := _get_cells_centroid_iso(face, cells)
		_pulse_pattern_cells(face, cells, Color("#F9CA24", 0.85), 0.28, 1.15)
		var m_str := Scorer.format_mult(float(p["mult"]))
		_spawn_score_popup(center, "+%d ×%s" % [int(p["chips"]), m_str], Color("#F9CA24"), 18)

		running_chips += int(p["chips"])
		running_mult = snappedf(running_mult + float(p["mult"]), 0.1)
		score_step_updated.emit(running_chips, running_mult, "%s (%s)!" % [p["label"], p["face_name"]])
		await get_tree().create_timer(0.15).timeout

	if not major_list.is_empty():
		await get_tree().create_timer(0.08).timeout

	# Stage 2: Pairs
	for p in pair_list:
		var face: int = p["face"]
		var cells: Array = p["cells"]
		var center := _get_cells_centroid_iso(face, cells)
		_pulse_pattern_cells(face, cells, Color("#70A1FF", 0.72), 0.14, 1.11)
		var p_mult := float(p.get("mult", 0.0))
		if p_mult > 0.01:
			_spawn_score_popup(center, "+%d ×%s" % [int(p["chips"]), Scorer.format_mult(p_mult)], Color("#70A1FF"), 16)
			running_mult = snappedf(running_mult + p_mult, 0.1)
		else:
			_spawn_score_popup(center, "+%d" % p["chips"], Color("#70A1FF"), 16)

		running_chips += int(p["chips"])
		score_step_updated.emit(running_chips, running_mult, "Пары (+%d)" % p["chips"])
		await get_tree().create_timer(0.06).timeout

	if not pair_list.is_empty():
		await get_tree().create_timer(0.06).timeout

	# Stage 4: Active special stickers (Lightning +135 chips to its whole face)
	var sticker_bonuses: Array = eval_result.get("sticker_bonuses", [])
	for sb in sticker_bonuses:
		var face: int = sb["face"]
		var face_cells: Array = sb["cells"]
		var center := _get_cells_centroid_iso(face, face_cells)
		_pulse_pattern_cells(face, face_cells, Color("#FFE600", 0.85), 0.20, 1.12)
		_spawn_score_popup(center, "+%d ⚡" % sb["chips"], Color("#FFE600"), 20)
		running_chips += int(sb["chips"])
		score_step_updated.emit(running_chips, running_mult, "⚡ %s (%s)!" % [sb["label"], sb["face_name"]])
		await get_tree().create_timer(0.20).timeout

	await get_tree().create_timer(0.14).timeout
	_is_animating = false


func play_lightning_discharge(discharge_info: Dictionary) -> void:
	var discharges: Array = discharge_info.get("discharges", [])
	if discharges.is_empty():
		return
	_is_animating = true
	for trig in discharges:
		var src_face: int = trig["face"]
		var src_idx: int = trig["index"]
		if src_face in CubeLogic.VISIBLE_FACES:
			var c := _get_cells_centroid_iso(src_face, [src_idx])
			_pulse_pattern_cells(src_face, [src_idx], Color("#FF4757", 0.90), 0.0, 1.18)
			_spawn_score_popup(c, "⚡ РАЗРЯД!", Color("#FF6B6B"), 18)
		for t in trig.get("targets", []):
			var tf: int = t["face"]
			var ti: int = t["index"]
			if tf in CubeLogic.VISIBLE_FACES:
				var tc := _get_cells_centroid_iso(tf, [ti])
				_pulse_pattern_cells(tf, [ti], Color("#FF1744", 0.85), 0.0, 1.14)
				_spawn_score_popup(tc, "× СРЫВ", Color("#FF4757"), 14)
	await get_tree().create_timer(0.32).timeout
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


func _spawn_score_popup(local_pos: Vector2, text: String, color: Color, font_size: int) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#080D14"))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.size = Vector2(100, 28)
	lbl.position = local_pos - Vector2(50, 18)
	lbl.pivot_offset = Vector2(50, 14)
	lbl.scale = Vector2(0.7, 0.7)
	_popups_layer.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2(1.10, 1.10), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.14).set_delay(0.09)
	tw.tween_property(lbl, "position:y", lbl.position.y - 24.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.18).set_delay(0.26)
	tw.chain().tween_callback(lbl.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or _is_animating:
		return

	# Aiming mode: Esc or RMB cancels selection; hover previews zones; LMB places sticker.
	if _aim_active:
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

	# Cancel active LMB drag immediately on Esc.
	if _swipe_active and event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == Key.KEY_ESCAPE:
			_cancel_swipe_with_springback()
			get_viewport().set_input_as_handled()
			return

	# Keyboard whole-cube roll (WASD / Arrow keys / Q / E) without spending moves.
	if not _swipe_active and event is InputEventKey and event.pressed and not event.echo:
		if not _is_unfolded and _controls_enabled:
			match (event as InputEventKey).keycode:
				Key.KEY_W, Key.KEY_UP:
					cube_roll_requested.emit(RollAxis.X, true)
					get_viewport().set_input_as_handled()
					return
				Key.KEY_S, Key.KEY_DOWN:
					cube_roll_requested.emit(RollAxis.X, false)
					get_viewport().set_input_as_handled()
					return
				Key.KEY_A, Key.KEY_LEFT:
					cube_roll_requested.emit(RollAxis.Y, true)
					get_viewport().set_input_as_handled()
					return
				Key.KEY_D, Key.KEY_RIGHT:
					cube_roll_requested.emit(RollAxis.Y, false)
					get_viewport().set_input_as_handled()
					return
				Key.KEY_Q:
					cube_roll_requested.emit(RollAxis.Z, false)
					get_viewport().set_input_as_handled()
					return
				Key.KEY_E:
					cube_roll_requested.emit(RollAxis.Z, true)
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

					if mb.double_click and idx == 4:
						_cancel_active_gestures()
						lock_toggle_requested.emit(f)
						get_viewport().set_input_as_handled()
						return

					if _snap_tween != null and _snap_tween.is_valid():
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
					get_viewport().set_input_as_handled()
			else:
				if _swipe_active:
					_finish_swipe(local_pos)
					get_viewport().set_input_as_handled()

		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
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


func _update_swipe(local_pos: Vector2) -> void:
	var delta := local_pos - _swipe_start
	var basis := _decompose_iso_delta(_swipe_face, delta)
	if not basis.get("valid", false):
		_reset_drag_visual_state()
		return

	var a_col: float = basis["a_col"]
	var a_row: float = basis["a_row"]
	var max_axis := maxf(absf(a_col), absf(a_row))

	if not _swipe_axis_locked:
		if max_axis < DRAG_AXIS_LOCK_PX:
			_reset_drag_visual_state()
			return
		_swipe_axis_locked = true
		_swipe_along_col = absf(a_col) >= absf(a_row)
	elif delta.length() < 4.0:
		_swipe_axis_locked = false
		_reset_drag_visual_state()
		return

	var signed_dist := a_col if _swipe_along_col else a_row
	var sens := _get_drag_sensitivity()
	var angle_deg := clampf((absf(signed_dist) * sens / DRAG_FOR_45_DEG_PX) * DRAG_MAX_ANGLE_DEG, 0.0, DRAG_MAX_ANGLE_DEG)
	if angle_deg < 1.0:
		_reset_drag_visual_state()
		return

	var resolved := _resolve_swipe_move(_swipe_face, _swipe_row, _swipe_col, _swipe_along_col, signed_dist > 0.0)
	if not resolved.get("valid", false):
		_reset_drag_visual_state()
		return

	resolved["angle_deg"] = angle_deg
	_pending_move = resolved
	_apply_3d_drag_preview(resolved)


func _finish_swipe(local_pos: Vector2) -> void:
	var delta := local_pos - _swipe_start
	if _swipe_started_on_badge and delta.length() < DRAG_AXIS_LOCK_PX:
		var target_face := _swipe_face
		_cancel_active_gestures()
		lock_toggle_requested.emit(target_face)
		return

	if _swipe_axis_locked:
		var basis := _decompose_iso_delta(_swipe_face, delta)
		if basis.get("valid", false):
			var signed_dist: float = basis["a_col"] if _swipe_along_col else basis["a_row"]
			var sens := _get_drag_sensitivity()
			var angle_deg := clampf((absf(signed_dist) * sens / DRAG_FOR_45_DEG_PX) * DRAG_MAX_ANGLE_DEG, 0.0, DRAG_MAX_ANGLE_DEG)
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
		_cancel_active_gestures()
		_play_blocked_shake(is_slice, target_id)
		var label: String = (
			str(CubeLogic.SLICE_NAMES.get(target_id, "Слой")) if is_slice
			else "Грань %s" % CubeLogic.FACE_NAMES.get(target_id, "")
		)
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
	var sign_dir: float = signf(info["angle_90_rad"])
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
	_rot_ready_rim = false
	_rot_blocked = false
	_rot_highlight_color = Color(0, 0, 0, 0)

	if _unfold_t >= 0.02 or _is_animating:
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

	# Outer subtle drop-rim around cube when at 0 deg (or ready cyan glow >= 35 deg).
	if not has_active_angle or _rot_ready_rim:
		_draw_outer_hex_rim(canvas)

	# Render BSP buckets back-to-front (-1 -> 0 -> +1), Painter-sorting within each bucket.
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
			canvas.draw_colored_polygon(pts, item["color"])
			var edge_col: Color = item["edge_color"]
			if edge_col.a > 0.01:
				var closed_pts := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
				canvas.draw_polyline(closed_pts, edge_col, float(item["edge_w"]), true)
			if item.has("extra_lines"):
				for line_def in item["extra_lines"]:
					canvas.draw_polyline(line_def["pts"], line_def["col"], line_def["w"], true)
			if item.has("lightning"):
				_draw_lightning_item(canvas, item["lightning"])
			if item.has("debuff_cross"):
				_draw_debuff_cross(canvas, item["debuff_cross"])

	# Draw icy-cyan + gold lock frames over locked faces when cube is aligned at 0 deg (or rolling).
	if not has_active_angle or _rot_is_whole_cube:
		var roll_angle := _rot_angle_rad if (_rot_active and _rot_is_whole_cube) else 0.0
		_draw_lock_frames_3d(canvas, active_axis_vec, roll_angle)

	if _aim_active and not has_active_angle:
		_draw_aim_overlays_3d(canvas)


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
		if rot_n.dot(CAM_EYE) <= 0.002:
			continue

		# 1. Cubie dark plastic face (1.0 x 1.0)
		var face_c := cubie_center + normal * 0.5
		var p_quad := _make_world_quad(face_c, u_ax, v_ax, 0.5, axis_vec, angle)
		var p_proj := _project_quad_3d(p_quad)
		out.append({
			"pts": p_proj["pts"],
			"z": p_proj["z"],
			"order": 1,
			"color": PLASTIC_OUTER_COLOR,
			"edge_color": PLASTIC_SEAM_COLOR,
			"edge_w": 1.2,
		})

		# 2. Colored sticker inset by STICKER_MARGIN (~0.06)
		var flat_idx := face * 9 + cell_idx
		var color_id := _cells_cache[flat_idx]
		var is_debuffed := (_debuffed_color >= 0 and color_id == _debuffed_color)
		var base_col := CubeLogic.get_color(color_id)
		var shade := _compute_3d_face_shade(rot_n)
		var sticker_col := Color(base_col.r * shade, base_col.g * shade, base_col.b * shade, 1.0)
		if is_debuffed:
			sticker_col = sticker_col.lerp(Color("#4E5663"), 0.56)

		var glow_col := _sticker_glow[flat_idx]
		if is_rotating and _rot_highlight_color.a > 0.01 and not _rot_is_whole_cube:
			glow_col = _rot_highlight_color

		var is_color_hover := (_hover_color_filter >= 0 and not _is_animating and not _rot_active and not is_sticker_aim_active())
		var matches_color_hover := (is_color_hover and color_id == _hover_color_filter)
		if is_color_hover and not matches_color_hover:
			sticker_col = sticker_col.darkened(0.36)
		elif matches_color_hover and glow_col.a <= 0.01:
			glow_col = Color("#FFFFFF", 0.72)

		if glow_col.a > 0.01:
			sticker_col = sticker_col.lerp(Color(glow_col.r, glow_col.g, glow_col.b, 1.0), clampf(glow_col.a * 0.42, 0.0, 0.55))

		var hover_scale := 1.05 if matches_color_hover else 1.0
		var half_s := (0.5 - STICKER_MARGIN) * _sticker_scale[flat_idx] * hover_scale
		var s_quad := _make_world_quad(face_c + normal * 0.003, u_ax, v_ax, half_s, axis_vec, angle)
		var s_proj := _project_quad_3d(s_quad)

		var sticker_edge := Color(glow_col.r, glow_col.g, glow_col.b, minf(1.0, glow_col.a + 0.15)) if glow_col.a > 0.05 else (Color("#9B3A44", 0.60) if is_debuffed else Color(1, 1, 1, 0.14))
		var sticker_edge_w := 2.4 if matches_color_hover else (2.2 if glow_col.a > 0.05 else 1.0)

		var sticker_item := {
			"pts": s_proj["pts"],
			"z": s_proj["z"],
			"order": 2,
			"color": sticker_col,
			"edge_color": sticker_edge,
			"edge_w": sticker_edge_w,
		}
		if flat_idx < _stickers_cache.size():
			var st: Dictionary = _stickers_cache[flat_idx]
			if not st.is_empty() and String(st.get("id", "")) == StickerManager.ID_LIGHTNING:
				var bolt_coords: Array[Vector2] = [
					Vector2(0.06, -0.27),
					Vector2(-0.18, 0.03),
					Vector2(-0.01, 0.03),
					Vector2(-0.12, 0.27),
					Vector2(0.18, -0.04),
					Vector2(0.01, -0.04),
				]
				var lift_c := face_c + normal * 0.008
				var bolt_pts := PackedVector2Array()
				for bc in bolt_coords:
					var wp := lift_c + u_ax * bc.x + v_ax * bc.y
					if absf(angle) > 0.0001:
						wp = wp.rotated(axis_vec, angle)
					bolt_pts.append(_project_point_3d(wp) + _rot_shake_offset)
				var badge_w := lift_c + u_ax * 0.22 + v_ax * 0.22
				if absf(angle) > 0.0001:
					badge_w = badge_w.rotated(axis_vec, angle)
				sticker_item["lightning"] = {
					"pts": bolt_pts,
					"badge_pos": _project_point_3d(badge_w) + _rot_shake_offset,
					"timer": int(st.get("timer", 3)),
					"debuffed": is_debuffed,
				}
		if is_debuffed:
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
	if rot_n.dot(CAM_EYE) <= 0.002:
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
			out.append({
				"pts": proj["pts"],
				"z": proj["z"],
				"order": 0,
				"color": tile_col,
				"edge_color": edge_col,
				"edge_w": 1.1,
				"extra_lines": extra,
			})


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
		if rot_n.dot(CAM_EYE) <= 0.01:
			continue

		var corners := _get_face_corners_3d(face)
		var pts := PackedVector2Array()
		for c in corners:
			var rc := c.rotated(axis_vec, roll_angle) if absf(roll_angle) > 0.0001 else c
			pts.append(_project_point_3d(rc) + _rot_shake_offset)
		pts.append(pts[0])
		canvas.draw_polyline(pts, Color("#74EBD5", 0.92), 4.5, true)
		canvas.draw_polyline(pts, Color("#F9CA24", 0.96), 2.0, true)


func _draw_lightning_item(canvas: CanvasItem, ldata: Dictionary) -> void:
	var is_debuffed := bool(ldata.get("debuffed", false))
	var pts: PackedVector2Array = ldata["pts"]
	var closed := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[0]])
	var outline_col := Color("#0A0C10", 0.55 if is_debuffed else 0.95)
	var bolt_col := Color("#6D663B", 0.70) if is_debuffed else Color("#FFE600")
	canvas.draw_polyline(closed, outline_col, 3.4, true)
	canvas.draw_colored_polygon(pts, bolt_col)

	var bp: Vector2 = ldata["badge_pos"]
	var timer_val: int = int(ldata["timer"])
	var rim_c := Color("#6B7280", 0.80) if is_debuffed else (Color("#FF4757") if timer_val <= 1 else Color("#FFE600"))
	canvas.draw_circle(bp, 8.5, Color("#0B1016", 0.78 if is_debuffed else 0.95))
	canvas.draw_arc(bp, 8.5, 0.0, TAU, 16, rim_c, 1.6, true)

	var font := ThemeDB.fallback_font
	if font != null:
		var t_str := str(timer_val)
		var ts := font.get_string_size(t_str, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
		var text_col := Color("#9CA3AF", 0.85) if is_debuffed else (Color("#FFF9D6") if timer_val > 1 else Color("#FF8A8A"))
		canvas.draw_string(
			font,
			bp + Vector2(-ts.x * 0.5, ts.y * 0.34),
			t_str,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			text_col
		)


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

	# 1. Gold/Green outline around the whole face (9 cells) that will receive +135 chips.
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

	# 2. Hovered sticker placement marker.
	var h_quad := _get_iso_sticker_quad(_aim_hover_face, floori(float(_aim_hover_idx) / 3.0), _aim_hover_idx % 3, STICKER_MARGIN)
	var h_center := (h_quad[0] + h_quad[1] + h_quad[2] + h_quad[3]) * 0.25
	var h_closed := PackedVector2Array([h_quad[0], h_quad[1], h_quad[2], h_quad[3], h_quad[0]])
	canvas.draw_polyline(h_closed, Color("#FFE600"), 3.2, true)
	canvas.draw_circle(h_center, 7.0 + 1.5 * pulse, Color("#FFE600", 0.30))
	canvas.draw_arc(h_center, 7.0 + 1.5 * pulse, 0.0, TAU, 20, Color("#FFE600"), 2.0, true)

	# 3. Pulsing red destruction targets (+ cross icon, extra bright if already stickered!).
	var targets := StickerManager.get_lightning_discharge_targets(_aim_hover_face, _aim_hover_idx)
	var face_normals := {
		CubeLogic.Face.U: Vector3(0, 1, 0),
		CubeLogic.Face.D: Vector3(0, -1, 0),
		CubeLogic.Face.L: Vector3(-1, 0, 0),
		CubeLogic.Face.R: Vector3(1, 0, 0),
		CubeLogic.Face.F: Vector3(0, 0, 1),
		CubeLogic.Face.B: Vector3(0, 0, -1),
	}

	for t in targets:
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

			var fill_alpha := (0.40 + 0.25 * pulse) if has_existing else (0.18 + 0.14 * pulse)
			var border_w := (5.2 + 1.4 * pulse) if has_existing else (3.4 + 1.0 * pulse)
			var red_col := Color("#FF1744", 0.72 + 0.28 * pulse)

			canvas.draw_colored_polygon(tq, Color("#FF1744", fill_alpha))
			canvas.draw_polyline(t_closed, red_col, border_w, true)
			if has_existing:
				canvas.draw_polyline(t_closed, Color("#FFD600", 0.85 + 0.15 * pulse), 2.0, true)
			_draw_red_cross_badge(canvas, tc, has_existing, pulse)
		else:
			# Hidden adjacent face target (e.g. L/D/B corner): project indicator outside the corner seam.
			var adj_dir := _project_point_3d(face_normals[tf]).normalized()
			var marker_pos := h_center + adj_dir * 26.0
			var red_col := Color("#FF1744", 0.78 + 0.22 * pulse)
			canvas.draw_line(h_center + adj_dir * 10.0, marker_pos, red_col, 2.2, true)
			canvas.draw_circle(marker_pos, 11.0 if has_existing else 9.0, Color("#1A0B12", 0.92))
			canvas.draw_arc(
				marker_pos,
				11.0 if has_existing else 9.0,
				0.0,
				TAU,
				20,
				Color("#FFD600") if has_existing else red_col,
				2.4 if has_existing else 1.8,
				true
			)
			_draw_red_cross_badge(canvas, marker_pos, has_existing, pulse)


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
		z_sum += p.dot(CAM_EYE)
	return {
		"pts": pts,
		"z": z_sum * 0.25,
	}


func _project_point_3d(p: Vector3) -> Vector2:
	return Vector2(p.dot(CAM_RIGHT), -p.dot(CAM_UP)) * ISO_SCALE


func _compute_3d_face_shade(rot_normal: Vector3) -> float:
	# Smooth lighting across top (+Y=1.0), front (+Z=0.90), right (+X=0.78).
	var light_dir := Vector3(-0.18, 0.92, 0.35).normalized()
	var ndl := clampf(rot_normal.dot(light_dir), -1.0, 1.0)
	return clampf(0.84 + 0.17 * ndl, 0.66, 1.0)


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
	return Vector2((slot.x - 1.5) * pitch, (slot.y - 1.0) * pitch)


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
