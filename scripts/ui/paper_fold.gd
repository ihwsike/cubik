class_name PaperFold
extends Node
## Lets a parchment card be crumpled into a small title tab and smoothed back out.
## Clicking the title toggles it; a crumpled card reacts to a click anywhere on it.
## Everything next to the title in its container is treated as the card's content.

## The card has just changed size, so its neighbours may need to move.
signal layout_changed

const CRUMPLE_DURATION := 0.12
const SMOOTH_DURATION := 0.24
const CRUMPLE_ANGLE := deg_to_rad(3.0)
## The card twists around its title, which stays put in both states.
const PIVOT := Vector2(60.0, 18.0)

var is_folded := false

var _panel: PanelContainer
var _title: Label
var _title_text: String
var _open_width: float
var _open_style: StyleBox
var _rest_angle: float
var _crumpled_paper: _CrumpledPaper
var _tween: Tween


## [param tilt_deg] is how far the crumpled tab stays turned; its sign sets the twist direction.
func _init(panel: PanelContainer, title: Label, tilt_deg: float) -> void:
	_panel = panel
	_title = title
	_title_text = title.text
	_open_width = panel.custom_minimum_size.x
	_rest_angle = deg_to_rad(tilt_deg)
	_panel.pivot_offset = PIVOT
	# The title passes clicks up to the panel, which is the only place that handles them.
	_title.mouse_filter = Control.MOUSE_FILTER_PASS
	_title.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_panel.gui_input.connect(_on_panel_gui_input)
	_crumpled_paper = _CrumpledPaper.new()
	_crumpled_paper.visible = false
	_crumpled_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_crumpled_paper)
	_panel.move_child(_crumpled_paper, 0)
	_update_title()


func toggle() -> void:
	is_folded = not is_folded
	if _tween != null:
		_tween.kill()
	var twist := CRUMPLE_ANGLE * signf(_rest_angle)
	_tween = create_tween()
	_tween.tween_property(_panel, "scale", Vector2(0.94, 0.72), CRUMPLE_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_panel, "rotation", twist, CRUMPLE_DURATION)
	_tween.parallel().tween_property(_panel, "modulate:a", 0.45, CRUMPLE_DURATION)
	_tween.tween_callback(_apply_state)
	_tween.tween_property(_panel, "scale", Vector2.ONE, SMOOTH_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_panel, "rotation", _rest_angle if is_folded else 0.0, SMOOTH_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_panel, "modulate:a", 1.0, SMOOTH_DURATION * 0.6)


func _apply_state() -> void:
	for sibling in _title.get_parent().get_children():
		if sibling != _title:
			(sibling as Control).visible = not is_folded
	var frame := _panel.get_node_or_null("_VintageFrameOverlay") as Control
	if frame != null:
		frame.visible = not is_folded
	if is_folded:
		# A quick double click can land here twice in a row: keep the card's own style, not the empty one.
		if not _crumpled_paper.visible:
			_open_style = _panel.get_theme_stylebox("panel")
		_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	elif _open_style != null:
		_panel.add_theme_stylebox_override("panel", _open_style)
	_crumpled_paper.visible = is_folded
	_panel.custom_minimum_size.x = 0.0 if is_folded else _open_width
	_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_folded else Control.CURSOR_ARROW
	_update_title()
	_panel.reset_size()
	layout_changed.emit()


func _update_title() -> void:
	_title.text = "%s %s" % [_title_text, "▸" if is_folded else "▾"]
	_title.tooltip_text = "Расправить" if is_folded else "Смять"


func _on_panel_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if is_folded or _title.get_global_rect().has_point(_panel.get_global_transform() * click.position):
		_panel.accept_event()
		toggle()


## Ragged scrap of parchment with creases, drawn in place of the card's neat frame.
class _CrumpledPaper extends Control:
	const EDGE_STEP := 15.0
	const JITTER: Array[float] = [0.0, 3.2, 0.8, 4.0, 1.6, 2.6, 0.2, 3.6, 1.2]

	func _draw() -> void:
		var outline := _ragged_outline()
		var shadow := PackedVector2Array()
		for p in outline:
			shadow.append(p + Vector2(3.0, 4.0))
		draw_colored_polygon(shadow, Color(VintageTheme.INK, 0.85))
		draw_colored_polygon(outline, VintageTheme.PARCHMENT)
		# Creases: a dark fold with a light ridge beside it
		for crease: Array in [
			[Vector2(0.04, 0.72), Vector2(0.30, 0.10)],
			[Vector2(0.24, 0.94), Vector2(0.46, 0.42)],
			[Vector2(0.46, 0.42), Vector2(0.62, 0.06)],
			[Vector2(0.46, 0.42), Vector2(0.80, 0.92)],
			[Vector2(0.74, 0.10), Vector2(0.97, 0.58)],
		]:
			var from: Vector2 = crease[0] * size
			var to: Vector2 = crease[1] * size
			draw_line(from, to, Color(VintageTheme.INK_MUTED, 0.30), 1.6, true)
			draw_line(from + Vector2(1.6, 1.0), to + Vector2(1.6, 1.0), Color(1.0, 0.98, 0.90, 0.65), 1.4, true)
		outline.append(outline[0])
		draw_polyline(outline, VintageTheme.INK, 2.6, true)

	func _ragged_outline() -> PackedVector2Array:
		var corners: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
		var points := PackedVector2Array()
		for side in range(4):
			var from := corners[side]
			var to := corners[(side + 1) % 4]
			var inward := (to - from).normalized().orthogonal() * -1.0
			var steps := maxi(2, roundi(from.distance_to(to) / EDGE_STEP))
			for i in range(steps):
				points.append(from.lerp(to, float(i) / steps) + inward * JITTER[(side * 2 + i) % JITTER.size()])
		return points
