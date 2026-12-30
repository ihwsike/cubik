class_name PaperFold
extends Node
## Lets a card be folded into a small title tab and opened again. A [FoldSkin] draws both states.
## The button next to the title toggles it, and so does a click on the title;
## a folded card reacts to a click anywhere on it.
## Everything next to the title in its container is treated as the card's content.

## The card has just changed size, so its neighbours may need to move.
signal layout_changed

const CRUMPLE_DURATION := 0.12
const SMOOTH_DURATION := 0.24
const CRUMPLE_ANGLE := deg_to_rad(3.0)
## The card twists around its title, which stays put in both states.
const PIVOT := Vector2(60.0, 18.0)

const MARGINS: Array[String] = ["margin_left", "margin_top", "margin_right", "margin_bottom"]

var is_folded := false
var button: FoldButton

var _panel: PanelContainer
var _title: Label
var _open_width: float
var _rest_angle: float
var _skin: FoldSkin
var _pad: MarginContainer
var _open_margins: Array[int] = []
var _tween: Tween


## [param tilt_deg] is how far the folded tab stays turned; its sign sets the twist direction.
func _init(panel: PanelContainer, title: Label, tilt_deg: float, skin: FoldSkin) -> void:
	_panel = panel
	_skin = skin
	_pad = title.get_parent().get_parent() as MarginContainer
	for side in MARGINS:
		_open_margins.append(_pad.get_theme_constant(side))
	_title = title
	_open_width = panel.custom_minimum_size.x
	_rest_angle = deg_to_rad(tilt_deg)
	_panel.pivot_offset = PIVOT
	# The title passes clicks up to the panel, which is the only place that handles them.
	_title.mouse_filter = Control.MOUSE_FILTER_PASS
	_title.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button = FoldButton.new()
	button.pressed.connect(toggle)
	_title.add_child(button)
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 0.5
	button.anchor_bottom = 0.5
	button.offset_left = -FoldButton.SIDE.x
	button.offset_right = 0.0
	button.offset_top = -FoldButton.SIDE.y * 0.5
	button.offset_bottom = FoldButton.SIDE.y * 0.5
	# Room for the button when the card is only as wide as its title.
	var text_width := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
	_title.custom_minimum_size.x = ceilf(text_width) + 14.0 + FoldButton.SIDE.x
	_panel.gui_input.connect(_on_panel_gui_input)
	var no_frame := StyleBoxEmpty.new()
	no_frame.set_content_margin_all(3.0)
	_panel.add_theme_stylebox_override("panel", no_frame)
	_panel.add_child(_skin)
	_panel.move_child(_skin, 0)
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
	_tween.parallel().tween_property(_skin, "squeeze", 1.0, CRUMPLE_DURATION)
	_tween.tween_callback(_apply_state)
	_tween.tween_property(_panel, "scale", Vector2.ONE, SMOOTH_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_panel, "rotation", _rest_angle if is_folded else 0.0, SMOOTH_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_panel, "modulate:a", 1.0, SMOOTH_DURATION * 0.6)
	_tween.parallel().tween_property(_skin, "squeeze", 0.0, SMOOTH_DURATION * 2.5).set_ease(Tween.EASE_OUT)


func _apply_state() -> void:
	for sibling in _title.get_parent().get_children():
		if sibling != _title:
			(sibling as Control).visible = not is_folded
	var extra := _skin.folded_margins() if is_folded else Vector4.ZERO
	for i in MARGINS.size():
		_pad.add_theme_constant_override(MARGINS[i], _open_margins[i] + int(extra[i]))
	_skin.set_folded(is_folded)
	_panel.custom_minimum_size.x = 0.0 if is_folded else _open_width
	_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_folded else Control.CURSOR_ARROW
	_update_title()
	_panel.reset_size()
	layout_changed.emit()


func _update_title() -> void:
	button.is_folded = is_folded
	button.tooltip_text = "Развернуть" if is_folded else "Свернуть"
	_title.tooltip_text = button.tooltip_text


func _on_panel_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if is_folded or _title.get_global_rect().has_point(_panel.get_global_transform() * click.position):
		_panel.accept_event()
		toggle()


## A small brass-rimmed button: a chevron up folds the card, a chevron down opens it.
class FoldButton extends Button:
	const SIDE := Vector2(28, 24)

	var is_folded := false:
		set(value):
			is_folded = value
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = SIDE
		size = SIDE
		focus_mode = Control.FOCUS_NONE
		VintageTheme.style_button(self, VintageTheme.UMBER, VintageTheme.TERRACOTTA, VintageTheme.INK, Color("#FFF7E6"), 7, 2)
		for state in ["normal", "hover", "pressed"]:
			var box := get_theme_stylebox(state) as StyleBoxFlat
			box.shadow_offset = Vector2(1, 2)
			box.set_content_margin_all(0.0)

	func _draw() -> void:
		var c := size * 0.5
		var up := 1.0 if is_folded else -1.0
		draw_rect(Rect2(Vector2.ZERO, size).grow(-3.4), Color(VintageTheme.BRASS_LIGHT, 0.75), false, 1.2)
		var chevron := PackedVector2Array([c + Vector2(-6, -3 * up), c + Vector2(0, 3 * up), c + Vector2(6, -3 * up)])
		draw_polyline(chevron, VintageTheme.INK, 5.6, true)
		draw_polyline(chevron, Color("#FFE9A8"), 3.0, true)

