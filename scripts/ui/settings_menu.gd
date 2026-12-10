class_name SettingsMenu
extends Control
## Speedcuber workshop modal for configuring lube speed, screw tension, and swipe threshold.

signal closed
signal test_click_requested

@onready var backdrop: ColorRect = $Backdrop
@onready var card: PanelContainer = $Center/Card
@onready var lube_icon_slot: Control = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection/Pad/LubeBox/HeaderRow/LubeIconSlot
@onready var lube_value_label: Label = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection/Pad/LubeBox/HeaderRow/LubeValueLabel
@onready var lube_slider: HSlider = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection/Pad/LubeBox/LubeSlider
@onready var dry_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection/Pad/LubeBox/TickRow/DryBtn
@onready var std_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection/Pad/LubeBox/TickRow/StdBtn
@onready var slick_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection/Pad/LubeBox/TickRow/SlickBtn

@onready var screw_icon_slot: Control = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/TensionSection/Pad/TensionBox/HeaderRow/ScrewIconSlot
@onready var tight_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/TensionSection/Pad/TensionBox/PresetRow/TightBtn
@onready var balance_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/TensionSection/Pad/TensionBox/PresetRow/BalanceBtn
@onready var loose_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/TensionSection/Pad/TensionBox/PresetRow/LooseBtn
@onready var tension_desc_label: Label = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/TensionSection/Pad/TensionBox/TensionDescLabel

@onready var threshold_value_label: Label = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ThresholdSection/Pad/ThresholdBox/HeaderRow/ThresholdValueLabel
@onready var threshold_slider: HSlider = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ThresholdSection/Pad/ThresholdBox/ThresholdSlider

@onready var pixel_value_label: Label = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/PixelationSection/Pad/PixelBox/HeaderRow/PixelValueLabel
@onready var pixel_slider: HSlider = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/PixelationSection/Pad/PixelBox/PixelSlider

@onready var shake_value_label: Label = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ShakeSection/Pad/ShakeBox/HeaderRow/ShakeValueLabel
@onready var shake_slider: HSlider = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ShakeSection/Pad/ShakeBox/ShakeSlider

@onready var test_preview_slot: Control = $Center/Card/Pad/VBox/FooterRow/TestPreviewSlot
@onready var test_btn: Button = $Center/Card/Pad/VBox/FooterRow/TestBtn
@onready var defaults_btn: Button = $Center/Card/Pad/VBox/FooterRow/DefaultsBtn
@onready var close_btn: Button = $Center/Card/Pad/VBox/FooterRow/CloseBtn

var _lube_icon: _LubeBottleIcon
var _screw_icon: _ScrewdriverIcon
var _mini_preview: _MiniLayerPreview
var _syncing_ui := false


func _ready() -> void:
	visible = false
	z_index = 200
	mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_styles()
	_build_custom_icons()
	_connect_signals()
	_sync_from_manager()


func _apply_styles() -> void:
	var card_style := _make_style(Color("#121C28"), Color("#F9CA24"), 3, 16, 12)
	var section_style := _make_style(Color("#1A2838"), Color("#344E68"), 2, 10, 0)
	card.add_theme_stylebox_override("panel", card_style)

	for path in [
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/TensionSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ThresholdSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/PixelationSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ShakeSection",
	]:
		if has_node(path):
			(get_node(path) as PanelContainer).add_theme_stylebox_override("panel", section_style)

	_style_action_button(test_btn, Color("#1F4E78"), Color("#2969A3"), Color("#00A8FF"))
	_style_action_button(defaults_btn, Color("#2C3A47"), Color("#3D4F61"), Color("#576574"))
	_style_action_button(close_btn, Color("#1E8449"), Color("#27AE60"), Color("#2ED573"))

	for tick_btn in [dry_btn, std_btn, slick_btn]:
		_style_tick_button(tick_btn, false)


func _build_custom_icons() -> void:
	_lube_icon = _LubeBottleIcon.new()
	_lube_icon.custom_minimum_size = Vector2(44, 48)
	lube_icon_slot.add_child(_lube_icon)

	_screw_icon = _ScrewdriverIcon.new()
	_screw_icon.custom_minimum_size = Vector2(44, 44)
	screw_icon_slot.add_child(_screw_icon)

	_mini_preview = _MiniLayerPreview.new()
	_mini_preview.custom_minimum_size = Vector2(56, 40)
	test_preview_slot.add_child(_mini_preview)


func _connect_signals() -> void:
	var sm := _get_sm()

	lube_slider.value_changed.connect(func(val: float) -> void:
		if _syncing_ui:
			return
		if sm != null:
			# Left = 0.55s (slow/dry), Right = 0.12s (fast/ultra-slick)
			sm.set_turn_speed(0.67 - val)
	)

	dry_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.set_turn_speed(0.48)
	)
	std_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.set_turn_speed(0.35)
	)
	slick_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.set_turn_speed(0.16)
	)

	tight_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.set_tension_preset(0)
	)
	balance_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.set_tension_preset(1)
	)
	loose_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.set_tension_preset(2)
	)

	threshold_slider.value_changed.connect(func(val: float) -> void:
		if _syncing_ui:
			return
		if sm != null:
			sm.set_drag_threshold(val)
	)

	pixel_slider.value_changed.connect(func(val: float) -> void:
		if _syncing_ui:
			return
		if sm != null:
			# Left (0.25) = 1.0 (Выкл/HD), Right (1.0) = 0.25 (Макс пиксель) — zero dead zone
			sm.set_pixelation_scale(1.25 - val)
	)

	shake_slider.value_changed.connect(func(val: float) -> void:
		if _syncing_ui:
			return
		if sm != null:
			sm.set_screen_shake_scale(val)
	)

	test_btn.pressed.connect(func() -> void:
		var dur := 0.14
		var trans := Tween.TRANS_BACK
		if sm != null:
			dur = sm.get_finish_duration()
			trans = sm.get_tween_transition()
		_mini_preview.play_test_snap(dur, trans)
		test_click_requested.emit()
	)

	defaults_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.reset_defaults()
	)

	close_btn.pressed.connect(close_menu)

	if sm != null:
		sm.settings_changed.connect(_sync_from_manager)


func open_menu() -> void:
	_sync_from_manager()
	move_to_front()
	z_index = 200
	visible = true
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.84, 0.84)
	card.modulate.a = 0.0
	backdrop.modulate.a = 0.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(backdrop, "modulate:a", 1.0, 0.16)
	tw.tween_property(card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.18)


func close_menu() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(backdrop, "modulate:a", 0.0, 0.14)
	tw.tween_property(card, "scale", Vector2(0.88, 0.88), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(card, "modulate:a", 0.0, 0.14)
	await tw.finished
	visible = false
	closed.emit()


func _sync_from_manager() -> void:
	var sm := _get_sm()
	var spd := 0.35
	var preset := 0
	var thresh := 45.0
	var px := 1.0
	var shake := 1.5
	if sm != null:
		spd = sm.turn_speed
		preset = sm.tension_preset
		thresh = sm.drag_threshold
		px = sm.pixelation_scale
		shake = sm.screen_shake_scale

	_syncing_ui = true
	lube_slider.value = clampf(0.67 - spd, 0.12, 0.55)
	lube_value_label.text = "%.2f с" % spd
	threshold_slider.value = thresh
	threshold_value_label.text = "%d°" % int(round(thresh))
	pixel_slider.value = clampf(1.25 - px, 0.25, 1.0)
	if px >= 0.999:
		pixel_value_label.text = "Выкл"
		pixel_value_label.add_theme_color_override("font_color", Color("#74EBD5"))
	else:
		pixel_value_label.text = "%.2f×" % px
		pixel_value_label.add_theme_color_override("font_color", Color("#F9CA24"))
	shake_slider.value = clampf(shake, 0.0, 2.5)
	if shake <= 0.001:
		shake_value_label.text = "Выкл"
		shake_value_label.add_theme_color_override("font_color", Color("#94A3B8"))
	else:
		shake_value_label.text = "%d%%" % int(round(shake * 100.0))
		shake_value_label.add_theme_color_override("font_color", Color("#F9CA24"))
	_syncing_ui = false

	# Update lube bottle fill level (0.55 -> 0.0, 0.12 -> 1.0)
	var slick_norm := clampf((0.55 - spd) / 0.43, 0.0, 1.0)
	_lube_icon.set_slickness(slick_norm)

	_style_tick_button(dry_btn, absf(spd - 0.48) <= 0.02)
	_style_tick_button(std_btn, absf(spd - 0.35) <= 0.02)
	_style_tick_button(slick_btn, absf(spd - 0.16) <= 0.02)

	_style_preset_button(tight_btn, preset == 0, Color("#FF6B6B"))
	_style_preset_button(balance_btn, preset == 1, Color("#00D2D3"))
	_style_preset_button(loose_btn, preset == 2, Color("#F9CA24"))

	match preset:
		0:
			tension_desc_label.text = "Четкий жесткий стоп без отскока (TRANS_QUAD) • плотный ход"
		1:
			tension_desc_label.text = "Мягкий пружинистый доводчик (TRANS_BACK) • сбалансированный ход"
		2:
			tension_desc_label.text = "Сильный инерционный отскок (TRANS_ELASTIC) • легкое вращение"


func _get_sm() -> Node:
	return get_node_or_null("/root/SettingsManager")


func _make_style(bg: Color, border: Color, border_w: int, radius: int, shadow: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = shadow
	return sb


func _style_action_button(btn: Button, bg: Color, hover: Color, border: Color) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#F9CA24"), 2, 10, 3))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.2), border, 2, 10, 0))


func _style_tick_button(btn: Button, active: bool) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := Color("#164654") if active else Color("#15202B")
	var border := Color("#00D2D3") if active else Color("#2F455C")
	var col := Color("#00F5D4") if active else Color("#95A5A6")
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 1, 6, 0))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.1), Color("#00F5D4"), 1, 6, 0))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.15), border, 1, 6, 0))


func _style_preset_button(btn: Button, active: bool, accent: Color) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := accent.darkened(0.65) if active else Color("#141E29")
	var border := accent if active else Color("#344E68")
	var col := Color("#FFFFFF") if active else Color("#B2BEC3")
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2 if active else 1, 8, 2 if active else 0))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.12), accent, 2, 8, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.15), accent, 2, 8, 0))


class _LubeBottleIcon extends Control:
	var _slickness := 0.7

	func set_slickness(val: float) -> void:
		_slickness = val
		queue_redraw()

	func _draw() -> void:
		# Dropper tip & cap
		draw_rect(Rect2(19, 3, 6, 8), Color("#ECF0F1"), true)
		draw_rect(Rect2(15, 10, 14, 7), Color("#3D5A80"), true)
		draw_rect(Rect2(15, 10, 14, 7), Color("#74EBD5"), false, 1.5)

		# Bottle body
		var body := Rect2(10, 17, 24, 27)
		draw_rect(body, Color("#0F1A24"), true)
		# Silicone liquid fill
		var fill_h := lerpf(6.0, 22.0, _slickness)
		var fill_col := Color("#00D2D3").lerp(Color("#00F5D4"), _slickness)
		draw_rect(Rect2(12, 42.0 - fill_h, 20, fill_h), fill_col, true)
		# Bottle highlight + outline
		draw_rect(body, Color("#74EBD5"), false, 1.8)
		draw_line(Vector2(14, 20), Vector2(14, 40), Color(1, 1, 1, 0.35), 2.0)
		# Dropper droplet floating near cap
		draw_circle(Vector2(38, 12), 3.2, Color("#00F5D4"))


class _ScrewdriverIcon extends Control:
	func _draw() -> void:
		# Angled Phillips screwdriver
		var p_handle_a := Vector2(8, 36)
		var p_handle_b := Vector2(21, 23)
		var p_shaft_end := Vector2(36, 8)
		# Handle
		draw_line(p_handle_a, p_handle_b, Color("#F9CA24"), 10.0, true)
		draw_line(p_handle_a + Vector2(1, -1), p_handle_b + Vector2(1, -1), Color("#3B82F6"), 4.0, true)
		# Chrome shaft
		draw_line(p_handle_b, p_shaft_end, Color("#D2DAE2"), 3.2, true)
		# Cross tip (+)
		draw_line(p_shaft_end + Vector2(-4, -4), p_shaft_end + Vector2(4, 4), Color("#74EBD5"), 2.0)
		draw_line(p_shaft_end + Vector2(-4, 4), p_shaft_end + Vector2(4, -4), Color("#74EBD5"), 2.0)


class _MiniLayerPreview extends Control:
	var _shift_x := 0.0
	var _tw: Tween = null

	func play_test_snap(duration: float, trans: Tween.TransitionType) -> void:
		if _tw != null and _tw.is_valid():
			_tw.kill()
		_shift_x = -18.0
		queue_redraw()
		_tw = create_tween()
		_tw.tween_method(func(v: float) -> void:
			_shift_x = v
			queue_redraw()
		, -18.0, 0.0, duration).set_trans(trans).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var colors := [Color("#FF3F34"), Color("#0BE881"), Color("#3B82F6")]
		var box_bg := Rect2(2, 6, 52, 28)
		draw_rect(box_bg, Color("#0B1016"), true)
		draw_rect(box_bg, Color("#2F455C"), false, 1.5)
		for i in range(3):
			var x := 8.0 + float(i) * 14.0 + _shift_x * 0.45
			var r := Rect2(clampf(x, 4.0, 40.0), 13, 11, 14)
			draw_rect(r, colors[i], true)
			draw_rect(r, Color("#0A0C10"), false, 1.2)
