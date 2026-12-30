class_name SettingsMenu
extends Control
## Speedcuber workshop modal for configuring lube speed, screw tension, and swipe threshold.

signal closed
signal test_click_requested
signal dev_give_sticker_requested(sticker_id: String)
signal dev_give_tool_requested(tool_id: String)
signal dev_pick_workshop_requested(tool_id: String, color_id: int)
signal dev_cheat_action_requested(action_id: String)

const SettingsManagerScript := preload("res://scripts/core/settings_manager.gd")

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

@onready var resolution_row: HBoxContainer = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ResolutionSection/Pad/ResolutionBox/ResolutionRow

@onready var pixel_value_label: Label = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/PixelationSection/Pad/PixelBox/HeaderRow/PixelValueLabel
@onready var pixel_slider: HSlider = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/PixelationSection/Pad/PixelBox/PixelSlider

@onready var shake_value_label: Label = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ShakeSection/Pad/ShakeBox/HeaderRow/ShakeValueLabel
@onready var shake_slider: HSlider = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ShakeSection/Pad/ShakeBox/ShakeSlider
@onready var vignette_toggle_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/VignetteSection/Pad/VignetteRow/VignetteToggleBtn
@onready var dev_toggle_btn: Button = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/DevModeSection/Pad/DevRow/DevToggleBtn
@onready var sections_scroll: ScrollContainer = $Center/Card/Pad/VBox/SectionsScroll
@onready var sections_vbox: VBoxContainer = $Center/Card/Pad/VBox/SectionsScroll/SectionsVBox

@onready var test_preview_slot: Control = $Center/Card/Pad/VBox/FooterRow/TestPreviewSlot
@onready var test_btn: Button = $Center/Card/Pad/VBox/FooterRow/TestBtn
@onready var defaults_btn: Button = $Center/Card/Pad/VBox/FooterRow/DefaultsBtn
@onready var close_btn: Button = $Center/Card/Pad/VBox/FooterRow/CloseBtn

var _resolution_btns: Dictionary[Vector2i, Button] = {}
var _lube_icon: _LubeBottleIcon
var _screw_icon: _ScrewdriverIcon
var _mini_preview: _MiniLayerPreview
var _dev_catalog_section: PanelContainer
var _dev_feedback_lbl: Label
var _dev_color_btns: Dictionary = {}
var _dev_selected_color_id: int = -1 # -1 = random color
var _syncing_ui := false


func _ready() -> void:
	visible = false
	z_index = 200
	mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_build_resolution_buttons()
	_build_dev_catalog()
	_apply_styles()
	_build_custom_icons()
	_connect_signals()
	_sync_from_manager()


func _apply_styles() -> void:
	VintageTheme.style_title_plaque($Center/Card/Pad/VBox/HeaderBox/TitleLabel as Label)
	var card_style := VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 3, 16, Vector2(5, 6), 1)
	var section_style := VintageTheme.make_style(VintageTheme.PARCHMENT_INNER, VintageTheme.INK, 3, 10, Vector2(2, 3), 1)
	card.add_theme_stylebox_override("panel", card_style)
	VintageTheme.attach_cartoon_frame(card, true, true, 6.5)

	for path in [
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ResolutionSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/LubeSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/TensionSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ThresholdSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/PixelationSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/ShakeSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/VignetteSection",
		"Center/Card/Pad/VBox/SectionsScroll/SectionsVBox/DevModeSection",
	]:
		if has_node(path):
			(get_node(path) as PanelContainer).add_theme_stylebox_override("panel", section_style)

	for slider in [lube_slider, threshold_slider, pixel_slider, shake_slider]:
		VintageTheme.style_slider(slider)

	_style_action_button(test_btn, VintageTheme.COBALT, VintageTheme.COBALT_LIGHT, VintageTheme.INK)
	_style_action_button(defaults_btn, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK)
	_style_action_button(close_btn, VintageTheme.EMERALD, VintageTheme.EMERALD_LIGHT, VintageTheme.INK)

	for tick_btn in [dry_btn, std_btn, slick_btn]:
		_style_tick_button(tick_btn, false)


func _build_resolution_buttons() -> void:
	for res in SettingsManagerScript.RESOLUTIONS:
		var btn := Button.new()
		btn.text = "%d×%d" % [res.x, res.y]
		btn.custom_minimum_size = Vector2(0, 38)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
		btn.pressed.connect(func() -> void:
			var sm := _get_sm()
			if sm != null:
				sm.set_resolution(res)
		)
		resolution_row.add_child(btn)
		_resolution_btns[res] = btn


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

	vignette_toggle_btn.pressed.connect(func() -> void:
		if sm != null:
			sm.set_vignette_enabled(not bool(sm.vignette_enabled))
	)

	dev_toggle_btn.pressed.connect(func() -> void:
		if sm != null:
			var next_on := not bool(sm.dev_mode_enabled)
			sm.set_dev_mode_enabled(next_on)
			if next_on and sections_scroll != null:
				await get_tree().process_frame
				sections_scroll.scroll_vertical = int(sections_scroll.get_v_scroll_bar().max_value)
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
	var resolution := SettingsManagerScript.RESOLUTION_DEFAULT
	var vig_on := true
	var dev_on := false
	if sm != null:
		spd = sm.turn_speed
		preset = sm.tension_preset
		thresh = sm.drag_threshold
		px = sm.pixelation_scale
		shake = sm.screen_shake_scale
		resolution = sm.resolution
		vig_on = bool(sm.vignette_enabled)
		dev_on = bool(sm.dev_mode_enabled)

	_syncing_ui = true
	lube_slider.value = clampf(0.67 - spd, 0.12, 0.55)
	lube_value_label.text = "%.2f с" % spd
	threshold_slider.value = thresh
	threshold_value_label.text = "%d°" % int(round(thresh))
	pixel_slider.value = clampf(1.25 - px, 0.25, 1.0)
	if px >= 0.999:
		pixel_value_label.text = "Выкл"
		pixel_value_label.add_theme_color_override("font_color", VintageTheme.INK_EMERALD)
	else:
		pixel_value_label.text = "%.2f×" % px
		pixel_value_label.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	shake_slider.value = clampf(shake, 0.0, 2.5)
	if shake <= 0.001:
		shake_value_label.text = "Выкл"
		shake_value_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	else:
		shake_value_label.text = "%d%%" % int(round(shake * 100.0))
		shake_value_label.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	_syncing_ui = false

	# Update lube bottle fill level (0.55 -> 0.0, 0.12 -> 1.0)
	var slick_norm := clampf((0.55 - spd) / 0.43, 0.0, 1.0)
	_lube_icon.set_slickness(slick_norm)

	_style_tick_button(dry_btn, absf(spd - 0.48) <= 0.02)
	_style_tick_button(std_btn, absf(spd - 0.35) <= 0.02)
	_style_tick_button(slick_btn, absf(spd - 0.16) <= 0.02)

	_style_preset_button(tight_btn, preset == 0, VintageTheme.TERRACOTTA)
	_style_preset_button(balance_btn, preset == 1, VintageTheme.COBALT)
	_style_preset_button(loose_btn, preset == 2, VintageTheme.BRASS)

	for res in _resolution_btns:
		_style_preset_button(_resolution_btns[res], res == resolution, VintageTheme.COBALT)

	if vig_on:
		vignette_toggle_btn.text = "Вкл"
		VintageTheme.style_button(vignette_toggle_btn, VintageTheme.EMERALD, VintageTheme.EMERALD_LIGHT, VintageTheme.INK)
	else:
		vignette_toggle_btn.text = "Выкл"
		VintageTheme.style_button(vignette_toggle_btn, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK)

	if dev_toggle_btn != null:
		if dev_on:
			dev_toggle_btn.text = "Вкл"
			VintageTheme.style_button(dev_toggle_btn, VintageTheme.TERRACOTTA, VintageTheme.TERRACOTTA_LIGHT, VintageTheme.INK)
		else:
			dev_toggle_btn.text = "Выкл"
			VintageTheme.style_button(dev_toggle_btn, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK)
	if _dev_catalog_section != null:
		_dev_catalog_section.visible = dev_on

	match preset:
		0:
			tension_desc_label.text = "Четкий жесткий стоп без отскока • плотный ход"
		1:
			tension_desc_label.text = "Мягкий пружинистый доводчик • сбалансированный ход"
		2:
			tension_desc_label.text = "Сильный инерционный отскок • легкое вращение"


func _get_sm() -> Node:
	return get_node_or_null("/root/SettingsManager")


func show_dev_feedback(msg: String, is_error: bool = false) -> void:
	if _dev_feedback_lbl == null:
		return
	_dev_feedback_lbl.text = msg
	_dev_feedback_lbl.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON if is_error else VintageTheme.INK_EMERALD)
	if is_inside_tree():
		_dev_feedback_lbl.pivot_offset = _dev_feedback_lbl.size * 0.5
		_dev_feedback_lbl.scale = Vector2(1.06, 1.06)
		var tw := create_tween()
		tw.tween_property(_dev_feedback_lbl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_dev_catalog() -> void:
	_dev_catalog_section = PanelContainer.new()
	_dev_catalog_section.name = "DevCatalogSection"
	_dev_catalog_section.visible = false
	_dev_catalog_section.add_theme_stylebox_override("panel", VintageTheme.make_style(Color("#EFE0BE"), VintageTheme.INK, 2, 10, Vector2(2, 3), 1))
	sections_vbox.add_child(_dev_catalog_section)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 12)
	_dev_catalog_section.add_child(pad)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	pad.add_child(box)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	box.add_child(hdr)

	var cap := Label.new()
	cap.text = "КАТАЛОГ РАЗРАБОТЧИКА (БЕСПЛАТНО)"
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	cap.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	cap.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	hdr.add_child(cap)

	_dev_feedback_lbl = Label.new()
	_dev_feedback_lbl.name = "DevFeedbackLabel"
	_dev_feedback_lbl.text = "Кликните предмет для выдачи"
	_dev_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dev_feedback_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_dev_feedback_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_dev_feedback_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	hdr.add_child(_dev_feedback_lbl)

	# 1. Tactical Stickers
	box.add_child(_make_dev_subcaption("Тактические наклейки (в Кейс):"))
	var st_flow := HFlowContainer.new()
	st_flow.add_theme_constant_override("h_separation", 6)
	st_flow.add_theme_constant_override("v_separation", 6)
	box.add_child(st_flow)

	for sid in StickerManager.get_shop_offer_ids():
		var def := StickerManager.get_sticker_def(sid)
		var rarity_meta := StickerManager.get_sticker_rarity_meta(sid)
		var r_bg: Color = (rarity_meta["bg"] as Color).lerp(VintageTheme.CHOCOLATE, 0.35)
		var btn := Button.new()
		btn.name = "DevSticker_%s" % sid
		btn.text = "+ %s" % String(def.get("name", sid))
		btn.custom_minimum_size = Vector2(0, 28)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
		btn.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
		VintageTheme.style_button(btn, r_bg, r_bg.lightened(0.14), VintageTheme.INK, Color("#FFF7E4"), 6, 2)
		var captured_sid := sid
		btn.pressed.connect(func() -> void:
			dev_give_sticker_requested.emit(captured_sid)
		)
		st_flow.add_child(btn)

	# 2. Tools + Parts / Paints
	box.add_child(_make_dev_subcaption("Инструменты (в слоты) и Детали куба (выбор цвета + клик по кубу):"))
	var tools_row := HFlowContainer.new()
	tools_row.add_theme_constant_override("h_separation", 6)
	tools_row.add_theme_constant_override("v_separation", 6)
	box.add_child(tools_row)

	var sc_btn := Button.new()
	sc_btn.name = "DevTool_scraper"
	sc_btn.text = "+ Скребок"
	sc_btn.custom_minimum_size = Vector2(0, 28)
	sc_btn.focus_mode = Control.FOCUS_NONE
	sc_btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	sc_btn.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	VintageTheme.style_button(sc_btn, VintageTheme.TERRACOTTA, VintageTheme.TERRACOTTA_LIGHT, VintageTheme.INK, Color("#FFF7E4"), 6, 2)
	sc_btn.pressed.connect(func() -> void:
		dev_give_tool_requested.emit(RunManager.WORKSHOP_SCRAPER)
	)
	tools_row.add_child(sc_btn)

	var tw_btn := Button.new()
	tw_btn.name = "DevTool_tweezers"
	tw_btn.text = "+ Магнитный пинцет"
	tw_btn.custom_minimum_size = Vector2(0, 28)
	tw_btn.focus_mode = Control.FOCUS_NONE
	tw_btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	tw_btn.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	VintageTheme.style_button(tw_btn, VintageTheme.COBALT, VintageTheme.COBALT_LIGHT, VintageTheme.INK, Color("#FFF7E4"), 6, 2)
	tw_btn.pressed.connect(func() -> void:
		dev_give_tool_requested.emit(RunManager.WORKSHOP_TWEEZERS)
	)
	tools_row.add_child(tw_btn)

	var plate_btn := Button.new()
	plate_btn.name = "DevPart_plate"
	plate_btn.text = "Пластина → куб"
	plate_btn.custom_minimum_size = Vector2(0, 28)
	plate_btn.focus_mode = Control.FOCUS_NONE
	plate_btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	plate_btn.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	VintageTheme.style_button(plate_btn, Color("#244E78"), Color("#2E6396"), VintageTheme.INK, Color("#FFF7E4"), 6, 2)
	plate_btn.pressed.connect(func() -> void:
		var cid := _resolve_dev_color_id()
		close_menu()
		dev_pick_workshop_requested.emit(RunManager.WORKSHOP_PLATE, cid)
	)
	tools_row.add_child(plate_btn)

	var corner_btn := Button.new()
	corner_btn.name = "DevPart_corner"
	corner_btn.text = "🧱 Уголок 3×1 → куб"
	corner_btn.custom_minimum_size = Vector2(0, 28)
	corner_btn.focus_mode = Control.FOCUS_NONE
	corner_btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	corner_btn.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	VintageTheme.style_button(corner_btn, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK, Color("#FFF7E4"), 6, 2)
	corner_btn.pressed.connect(func() -> void:
		var cid := _resolve_dev_color_id()
		close_menu()
		dev_pick_workshop_requested.emit(RunManager.WORKSHOP_CORNER, cid)
	)
	tools_row.add_child(corner_btn)

	# Color swatches for Plate / Corner
	var col_row := HBoxContainer.new()
	col_row.add_theme_constant_override("separation", 5)
	box.add_child(col_row)

	var c_lbl := Label.new()
	c_lbl.text = "Цвет детали:"
	c_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	c_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	c_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	col_row.add_child(c_lbl)

	var rand_btn := Button.new()
	rand_btn.name = "DevColor_random"
	rand_btn.text = "Случ."
	rand_btn.custom_minimum_size = Vector2(54, 24)
	rand_btn.focus_mode = Control.FOCUS_NONE
	rand_btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	rand_btn.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	rand_btn.pressed.connect(func() -> void:
		_dev_selected_color_id = -1
		_refresh_dev_color_buttons()
	)
	col_row.add_child(rand_btn)
	_dev_color_btns[-1] = rand_btn

	for cid in RunManager.COLOR_ORDER:
		var sb := Button.new()
		sb.name = "DevColor_%d" % cid
		sb.text = RunManager.get_color_display_name(cid).substr(0, 3)
		sb.custom_minimum_size = Vector2(44, 24)
		sb.focus_mode = Control.FOCUS_NONE
		sb.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
		sb.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
		var captured_cid := cid
		sb.pressed.connect(func() -> void:
			_dev_selected_color_id = captured_cid
			_refresh_dev_color_buttons()
		)
		col_row.add_child(sb)
		_dev_color_btns[cid] = sb
	_refresh_dev_color_buttons()

	# 3. Quick Cheats
	box.add_child(_make_dev_subcaption("Быстрые читы для тестов:"))
	var cheat_row := HFlowContainer.new()
	cheat_row.add_theme_constant_override("h_separation", 6)
	cheat_row.add_theme_constant_override("v_separation", 6)
	box.add_child(cheat_row)

	var cheats := [
		{"id": "coins_10", "text": "+10 монет", "bg": VintageTheme.BRASS, "fg": VintageTheme.INK_DEEP},
		{"id": "pigments_up", "text": "+1 ур. всем Пигментам", "bg": Color("#1D5C6E"), "fg": Color("#FFF7E4")},
		{"id": "polish_up", "text": "+1 ур. всем Полиролям", "bg": Color("#5E2D79"), "fg": Color("#FFF7E4")},
		{"id": "instant_win", "text": "Мгновенная победа на уровне", "bg": VintageTheme.INK_CRIMSON, "fg": Color("#FFF7E4")},
	]
	for ch: Dictionary in cheats:
		var cb := Button.new()
		var cid_str := String(ch["id"])
		cb.name = "DevCheat_%s" % cid_str
		cb.text = String(ch["text"])
		cb.custom_minimum_size = Vector2(0, 28)
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
		cb.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
		var bg: Color = ch["bg"]
		var fg: Color = ch["fg"]
		VintageTheme.style_button(cb, bg, bg.lightened(0.14), VintageTheme.INK, fg, 6, 2)
		cb.pressed.connect(func() -> void:
			if cid_str == "instant_win":
				close_menu()
			dev_cheat_action_requested.emit(cid_str)
		)
		cheat_row.add_child(cb)


func _make_dev_subcaption(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	l.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	l.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	return l


func _resolve_dev_color_id() -> int:
	if _dev_selected_color_id >= 0:
		return _dev_selected_color_id
	return RunManager.COLOR_ORDER[randi_range(0, RunManager.COLOR_ORDER.size() - 1)]


func _refresh_dev_color_buttons() -> void:
	for k in _dev_color_btns.keys():
		var btn := _dev_color_btns[k] as Button
		var key_int := int(k)
		var selected := (key_int == _dev_selected_color_id)
		var border := VintageTheme.BRASS_LIGHT if selected else VintageTheme.INK
		if key_int < 0:
			VintageTheme.style_button(btn, VintageTheme.UMBER if selected else VintageTheme.PARCHMENT_DEEP, VintageTheme.UMBER_LIGHT, border, Color("#FFF7E4") if selected else VintageTheme.INK_TEXT, 5, 2)
		else:
			var col := CubeLogic.get_color(key_int)
			var txt_col := VintageTheme.INK_DEEP if (key_int == RunManager.COLOR_WHITE or key_int == RunManager.COLOR_YELLOW) else Color("#FFFDF5")
			VintageTheme.style_button(btn, col, col.lightened(0.10), border, txt_col, 5, 3 if selected else 1)


func _make_style(bg: Color, border: Color, border_w: int, radius: int, shadow: int) -> StyleBoxFlat:
	var offset := Vector2(2, 3) if shadow > 0 else Vector2.ZERO
	var sh := 1 if shadow > 0 else 0
	return VintageTheme.make_style(bg, border, border_w, radius, offset, sh)


func _style_action_button(btn: Button, bg: Color, hover: Color, border: Color) -> void:
	VintageTheme.style_button(btn, bg, hover, border)


func _style_tick_button(btn: Button, active: bool) -> void:
	var bg := VintageTheme.COBALT if active else VintageTheme.PARCHMENT_DEEP
	var hover := VintageTheme.COBALT_LIGHT if active else VintageTheme.PARCHMENT
	var col := Color("#FFF7E6") if active else VintageTheme.INK_TEXT
	VintageTheme.style_button(btn, bg, hover, VintageTheme.INK, col, 6, 2)


func _style_preset_button(btn: Button, active: bool, accent: Color) -> void:
	var bg := accent if active else VintageTheme.PARCHMENT_DEEP
	var hover := accent.lightened(0.12) if active else VintageTheme.PARCHMENT
	var col := (VintageTheme.INK_TEXT if accent == VintageTheme.BRASS else Color("#FFF7E6")) if active else VintageTheme.INK_TEXT
	VintageTheme.style_button(btn, bg, hover, VintageTheme.INK, col, 8, 2)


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
		draw_rect(body, Color("#2B1F16"), true)
		# Silicone liquid fill
		var fill_h := lerpf(6.0, 22.0, _slickness)
		var fill_col := VintageTheme.BRASS.lerp(VintageTheme.EMERALD_LIGHT, _slickness)
		draw_rect(Rect2(12, 42.0 - fill_h, 20, fill_h), fill_col, true)
		# Bottle highlight + ink outline
		draw_rect(body, VintageTheme.INK, false, 2.0)
		draw_line(Vector2(14, 20), Vector2(14, 40), Color(1, 0.96, 0.85, 0.35), 2.0)
		# Dropper droplet floating near cap
		draw_circle(Vector2(38, 12), 3.4, VintageTheme.INK)
		draw_circle(Vector2(38, 12), 2.2, VintageTheme.BRASS_LIGHT)


class _ScrewdriverIcon extends Control:
	func _draw() -> void:
		# Angled Phillips screwdriver with crisp 1930s ink outline
		var p_handle_a := Vector2(8, 36)
		var p_handle_b := Vector2(21, 23)
		var p_shaft_end := Vector2(36, 8)
		# Chrome shaft + ink edge
		draw_line(p_handle_b, p_shaft_end, VintageTheme.INK, 5.4, true)
		draw_line(p_handle_b, p_shaft_end, Color("#B8C4CE"), 2.8, true)
		# Brass-gold handle + ink outline
		draw_line(p_handle_a, p_handle_b, VintageTheme.INK, 12.6, true)
		draw_line(p_handle_a, p_handle_b, VintageTheme.BRASS, 9.0, true)
		draw_line(p_handle_a + Vector2(1, -1), p_handle_b + Vector2(1, -1), VintageTheme.COBALT, 3.6, true)
		# Cross tip (+)
		draw_line(p_shaft_end + Vector2(-4, -4), p_shaft_end + Vector2(4, 4), VintageTheme.INK, 2.6)
		draw_line(p_shaft_end + Vector2(-4, 4), p_shaft_end + Vector2(4, -4), VintageTheme.INK, 2.6)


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
		var colors := [Color("#BA3B2E"), Color("#2E9972"), Color("#2B5E9E")]
		var box_bg := Rect2(2, 6, 52, 28)
		draw_rect(box_bg, Color("#2B1F16"), true)
		draw_rect(box_bg, VintageTheme.INK, false, 2.0)
		for i in range(3):
			var x := 8.0 + float(i) * 14.0 + _shift_x * 0.45
			var r := Rect2(clampf(x, 4.0, 40.0), 13, 11, 14)
			draw_rect(r, colors[i], true)
			draw_rect(r, VintageTheme.INK, false, 1.4)
