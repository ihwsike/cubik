class_name GameHUD
extends CanvasLayer
## Balatro-inspired HUD: stage/level top bar, boss banner, coins, combo breakdown,
## stage progress overlay (3 Edges + 1 Boss Face), victory/defeat screens.

signal reset_requested
signal next_round_requested
signal restart_run_requested
signal endless_mode_requested
signal unfold_toggled
signal scramble_requested
signal settings_opened
signal settings_closed
signal test_click_requested
signal sticker_slot_clicked(slot_index: int)
signal shop_buy_requested(sticker_id: String)
signal pigment_buy_requested(color_id: int)
signal polish_buy_requested(face_color_id: int)
signal shop_continue_requested
signal color_tile_hovered(color_id: int)

enum OverlayMode {
	NONE,
	LEVEL_CLEAR,
	MAIN_VICTORY,
	DEFEAT,
}

@onready var top_row: HBoxContainer = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow
@onready var round_card: PanelContainer = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/RoundCard
@onready var round_caption: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/RoundCard/VBox/Caption
@onready var round_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/RoundCard/VBox/RoundLabel
@onready var target_card: PanelContainer = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/TargetCard
@onready var target_caption: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/TargetCard/VBox/Caption
@onready var target_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/TargetCard/VBox/TargetLabel
@onready var score_card: PanelContainer = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/ScoreCard
@onready var score_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/ScoreCard/VBox/ScoreLabel
@onready var moves_card: PanelContainer = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/MovesCard
@onready var moves_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/MovesCard/VBox/MovesLabel
@onready var chips_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/ChipsPill/ChipsLabel
@onready var mult_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/MultPill/MultLabel
@onready var reset_button: Button = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/ResetButton
@onready var settings_button: Button = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/SettingsButton
@onready var combo_banner: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/ComboBanner
@onready var combo_log_label: RichTextLabel = $Root/ComboLogPanel/Pad/VBox/ComboLogLabel
@onready var unfold_button: Button = $Root/BottomBar/HBox/UnfoldButton
@onready var settings_menu: SettingsMenu = $Root/SettingsMenu
@onready var shop_panel: ShopPanel = $Root/ShopPanel
@onready var result_overlay: PanelContainer = $Root/ResultOverlay
@onready var result_vbox: VBoxContainer = $Root/ResultOverlay/Pad/VBox
@onready var result_title: Label = $Root/ResultOverlay/Pad/VBox/ResultTitle
@onready var result_details: Label = $Root/ResultOverlay/Pad/VBox/ResultDetails
@onready var result_action_button: Button = $Root/ResultOverlay/Pad/VBox/ResultActionButton

var _overlay_mode: int = OverlayMode.NONE
var _card_dark_style: StyleBoxFlat
var _coins_card: PanelContainer
var _coins_label: Label
var _boss_banner: PanelContainer
var _boss_swatch: ColorRect
var _boss_banner_label: Label
var _stage_progress_widget: _StageProgressWidget
var _secondary_action_button: Button
var _sticker_case_panel: PanelContainer
var _scramble_button: Button
var _case_slot_buttons: Array[Button] = []
var _case_slot_visuals: Array[_CaseSlotVisual] = []
var _composition_panel: PanelContainer
var _comp_tiles: Dictionary = {}
var _comp_detail_label: Label
var _hovered_comp_color: int = -1
var _last_comp_cube: CubeLogic = null
var _last_comp_run: RunManager = null


func _ready() -> void:
	$Root/BottomBar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	_build_dynamic_run_ui()
	_apply_balatro_styles()
	_attach_settings_gear_icon()

	reset_button.pressed.connect(func() -> void:
		reset_requested.emit()
	)
	settings_button.pressed.connect(open_settings)
	settings_menu.closed.connect(func() -> void:
		settings_closed.emit()
	)
	settings_menu.test_click_requested.connect(func() -> void:
		test_click_requested.emit()
	)
	shop_panel.buy_requested.connect(func(sticker_id: String) -> void:
		shop_buy_requested.emit(sticker_id)
	)
	shop_panel.pigment_buy_requested.connect(func(color_id: int) -> void:
		pigment_buy_requested.emit(color_id)
	)
	shop_panel.polish_buy_requested.connect(func(face_color_id: int) -> void:
		polish_buy_requested.emit(face_color_id)
	)
	shop_panel.continue_requested.connect(func() -> void:
		shop_continue_requested.emit()
	)
	unfold_button.pressed.connect(func() -> void:
		unfold_toggled.emit()
	)
	result_action_button.pressed.connect(_on_primary_overlay_action)
	_secondary_action_button.pressed.connect(func() -> void:
		restart_run_requested.emit()
	)

	result_overlay.visible = false
	_boss_banner.visible = false
	set_unfolded_state(false)
	clear_turn_result()


func _build_dynamic_run_ui() -> void:
	# Compact top row layout adjustments so stage, target, score, formula, moves, and coins fit cleanly.
	top_row.add_theme_constant_override("separation", 8)
	round_card.custom_minimum_size = Vector2(204, 0)
	target_card.custom_minimum_size = Vector2(118, 0)
	score_card.custom_minimum_size = Vector2(126, 0)
	moves_card.custom_minimum_size = Vector2(98, 0)
	reset_button.custom_minimum_size = Vector2(142, 0)
	reset_button.text = "Новый забег"
	settings_button.custom_minimum_size = Vector2(46, 0)
	target_caption.text = "ЦЕЛЬ УРОВНЯ"
	round_label.add_theme_font_size_override("font_size", 17)
	combo_banner.clip_text = true
	combo_banner.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	combo_banner.custom_minimum_size = Vector2(200, 18)

	var legend_list: VBoxContainer = $Root/LegendPanel/Pad/List
	var extra_rule := legend_list.get_node_or_null("ExtraRule") as Label
	var line_rule := legend_list.get_node_or_null("LineRule") as Label
	if extra_rule != null and line_rule != null:
		legend_list.move_child(extra_rule, line_rule.get_index() + 1)
		extra_rule.add_theme_font_size_override("font_size", 13)
		extra_rule.add_theme_color_override("font_color", Color("#F9CA24"))
	$Root/LegendPanel.reset_size()

	# Insert CoinsCard before ResetButton.
	_coins_card = PanelContainer.new()
	_coins_card.name = "CoinsCard"
	_coins_card.custom_minimum_size = Vector2(88, 0)
	var coins_vbox := VBoxContainer.new()
	coins_vbox.add_theme_constant_override("separation", 2)
	coins_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_coins_card.add_child(coins_vbox)

	var coins_cap := Label.new()
	coins_cap.text = "МОНЕТЫ"
	coins_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coins_cap.add_theme_font_size_override("font_size", 11)
	coins_cap.add_theme_color_override("font_color", Color("#8395A7"))
	coins_vbox.add_child(coins_cap)

	var coins_row := HBoxContainer.new()
	coins_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coins_row.add_theme_constant_override("separation", 5)
	coins_vbox.add_child(coins_row)

	var coin_icon := _CoinIconControl.new()
	coin_icon.custom_minimum_size = Vector2(16, 16)
	coins_row.add_child(coin_icon)

	_coins_label = Label.new()
	_coins_label.text = "0"
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_label.add_theme_font_size_override("font_size", 21)
	_coins_label.add_theme_color_override("font_color", Color("#F9CA24"))
	coins_row.add_child(_coins_label)

	top_row.add_child(_coins_card)
	top_row.move_child(_coins_card, reset_button.get_index())

	# Boss placeholder banner displayed centered below the top bar during Boss stages.
	_boss_banner = PanelContainer.new()
	_boss_banner.name = "BossBanner"
	_boss_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_banner.anchor_left = 0.5
	_boss_banner.anchor_right = 0.5
	_boss_banner.anchor_top = 0.0
	_boss_banner.anchor_bottom = 0.0
	_boss_banner.offset_left = -315
	_boss_banner.offset_right = 315
	_boss_banner.offset_top = 108
	_boss_banner.offset_bottom = 144
	$Root.add_child(_boss_banner)

	var banner_pad := MarginContainer.new()
	banner_pad.add_theme_constant_override("margin_left", 14)
	banner_pad.add_theme_constant_override("margin_right", 14)
	banner_pad.add_theme_constant_override("margin_top", 6)
	banner_pad.add_theme_constant_override("margin_bottom", 6)
	_boss_banner.add_child(banner_pad)

	var banner_hbox := HBoxContainer.new()
	banner_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_hbox.add_theme_constant_override("separation", 10)
	banner_pad.add_child(banner_hbox)

	_boss_swatch = ColorRect.new()
	_boss_swatch.custom_minimum_size = Vector2(14, 14)
	_boss_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_hbox.add_child(_boss_swatch)

	_boss_banner_label = Label.new()
	_boss_banner_label.text = "БОСС: Белая грань • Эффект босса в разработке"
	_boss_banner_label.add_theme_font_size_override("font_size", 13)
	_boss_banner_label.add_theme_color_override("font_color", Color("#F5F6FA"))
	banner_hbox.add_child(_boss_banner_label)

	# Upgrade ResultOverlay with 4-step Stage Progress widget and side-by-side action buttons.
	result_overlay.custom_minimum_size = Vector2(520, 290)
	result_vbox.add_theme_constant_override("separation", 12)
	result_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_details.custom_minimum_size = Vector2(460, 0)

	_stage_progress_widget = _StageProgressWidget.new()
	_stage_progress_widget.custom_minimum_size = Vector2(460, 74)
	result_vbox.add_child(_stage_progress_widget)
	result_vbox.move_child(_stage_progress_widget, 1)

	var button_row := HBoxContainer.new()
	button_row.name = "ButtonRow"
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 14)
	result_vbox.add_child(button_row)

	result_action_button.reparent(button_row)
	result_action_button.custom_minimum_size = Vector2(220, 44)

	_secondary_action_button = Button.new()
	_secondary_action_button.name = "SecondaryActionButton"
	_secondary_action_button.custom_minimum_size = Vector2(210, 44)
	_secondary_action_button.focus_mode = Control.FOCUS_NONE
	_secondary_action_button.add_theme_font_size_override("font_size", 15)
	_secondary_action_button.text = "Начать новый забег"
	_secondary_action_button.visible = false
	button_row.add_child(_secondary_action_button)

	# Compact Scramble button + 3-slot Sticker Case next to UnfoldButton at the bottom.
	var bottom_hbox: HBoxContainer = $Root/BottomBar/HBox
	bottom_hbox.add_theme_constant_override("separation", 14)

	_scramble_button = Button.new()
	_scramble_button.name = "ScrambleButton"
	_scramble_button.custom_minimum_size = Vector2(188, 40)
	_scramble_button.focus_mode = Control.FOCUS_NONE
	_scramble_button.add_theme_font_size_override("font_size", 14)
	_scramble_button.text = "Перемешать (3/3)"
	_scramble_button.tooltip_text = "Перемешать куб без траты хода (клавиша R)"
	_scramble_button.pressed.connect(func() -> void:
		scramble_requested.emit()
	)
	bottom_hbox.add_child(_scramble_button)

	_sticker_case_panel = PanelContainer.new()
	_sticker_case_panel.name = "StickerCasePanel"
	bottom_hbox.add_child(_sticker_case_panel)

	var case_pad := MarginContainer.new()
	case_pad.add_theme_constant_override("margin_left", 10)
	case_pad.add_theme_constant_override("margin_right", 10)
	case_pad.add_theme_constant_override("margin_top", 5)
	case_pad.add_theme_constant_override("margin_bottom", 5)
	_sticker_case_panel.add_child(case_pad)

	var case_row := HBoxContainer.new()
	case_row.alignment = BoxContainer.ALIGNMENT_CENTER
	case_row.add_theme_constant_override("separation", 8)
	case_pad.add_child(case_row)

	var case_title := Label.new()
	case_title.text = "КЕЙС"
	case_title.add_theme_font_size_override("font_size", 11)
	case_title.add_theme_color_override("font_color", Color("#8395A7"))
	case_row.add_child(case_title)

	for slot_idx in range(RunManager.MAX_STICKER_CASE_SLOTS):
		var slot_btn := Button.new()
		slot_btn.name = "CaseSlot%d" % (slot_idx + 1)
		slot_btn.custom_minimum_size = Vector2(46, 38)
		slot_btn.focus_mode = Control.FOCUS_NONE
		slot_btn.tooltip_text = "Пустой слот кейса"
		slot_btn.pressed.connect(func() -> void:
			sticker_slot_clicked.emit(slot_idx)
		)
		case_row.add_child(slot_btn)
		_case_slot_buttons.append(slot_btn)

		var vis := _CaseSlotVisual.new()
		vis.set_anchors_preset(Control.PRESET_FULL_RECT)
		vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(vis)
		_case_slot_visuals.append(vis)

	# Compact "СОСТАВ КУБА" panel below LegendPanel on the left column.
	_composition_panel = PanelContainer.new()
	_composition_panel.name = "CubeCompositionPanel"
	_composition_panel.anchor_left = 0.0
	_composition_panel.anchor_top = 0.0
	_composition_panel.anchor_right = 0.0
	_composition_panel.anchor_bottom = 0.0
	_composition_panel.offset_left = 18.0
	_composition_panel.offset_top = 362.0
	_composition_panel.offset_right = 323.0
	_composition_panel.offset_bottom = 558.0
	_composition_panel.custom_minimum_size = Vector2(305, 0)
	$Root.add_child(_composition_panel)

	var comp_pad := MarginContainer.new()
	comp_pad.add_theme_constant_override("margin_left", 12)
	comp_pad.add_theme_constant_override("margin_right", 12)
	comp_pad.add_theme_constant_override("margin_top", 10)
	comp_pad.add_theme_constant_override("margin_bottom", 10)
	_composition_panel.add_child(comp_pad)

	var comp_vbox := VBoxContainer.new()
	comp_vbox.add_theme_constant_override("separation", 7)
	comp_pad.add_child(comp_vbox)

	var comp_title := Label.new()
	comp_title.text = "СОСТАВ КУБА"
	comp_title.add_theme_font_size_override("font_size", 13)
	comp_title.add_theme_color_override("font_color", Color("#F9CA24"))
	comp_vbox.add_child(comp_title)

	var comp_grid := GridContainer.new()
	comp_grid.name = "CompositionGrid"
	comp_grid.columns = 3
	comp_grid.add_theme_constant_override("h_separation", 6)
	comp_grid.add_theme_constant_override("v_separation", 6)
	comp_vbox.add_child(comp_grid)

	for cid in RunManager.COLOR_ORDER:
		var tile := PanelContainer.new()
		tile.name = "ColorTile_%d" % cid
		tile.custom_minimum_size = Vector2(88, 52)
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		comp_grid.add_child(tile)

		var t_pad := MarginContainer.new()
		t_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_pad.add_theme_constant_override("margin_left", 6)
		t_pad.add_theme_constant_override("margin_right", 6)
		t_pad.add_theme_constant_override("margin_top", 4)
		t_pad.add_theme_constant_override("margin_bottom", 4)
		tile.add_child(t_pad)

		var t_vbox := VBoxContainer.new()
		t_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_vbox.add_theme_constant_override("separation", 1)
		t_pad.add_child(t_vbox)

		var top_line := HBoxContainer.new()
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_theme_constant_override("separation", 5)
		t_vbox.add_child(top_line)

		var swatch := _CompositionSwatch.new()
		swatch.custom_minimum_size = Vector2(14, 14)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.set_swatch_color(CubeLogic.get_color(cid))
		top_line.add_child(swatch)

		var count_lbl := Label.new()
		count_lbl.text = "×9"
		count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count_lbl.add_theme_font_size_override("font_size", 13)
		count_lbl.add_theme_color_override("font_color", Color("#F5F6FA"))
		top_line.add_child(count_lbl)

		var color_lbl := Label.new()
		color_lbl.text = "Цв. 1"
		color_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		color_lbl.add_theme_font_size_override("font_size", 11)
		color_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		t_vbox.add_child(color_lbl)

		var face_lbl := Label.new()
		face_lbl.text = "Стор. 1"
		face_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face_lbl.add_theme_font_size_override("font_size", 11)
		face_lbl.add_theme_color_override("font_color", Color("#94A3B8"))
		t_vbox.add_child(face_lbl)

		tile.mouse_entered.connect(func() -> void:
			_on_comp_tile_hovered(cid)
		)
		tile.mouse_exited.connect(func() -> void:
			_on_comp_tile_unhovered(cid)
		)

		_comp_tiles[cid] = {
			"panel": tile,
			"count_lbl": count_lbl,
			"color_lbl": color_lbl,
			"face_lbl": face_lbl,
			"color_lvl": 1,
			"face_lvl": 1,
		}
		_refresh_comp_tile_style(cid)

	_comp_detail_label = Label.new()
	_comp_detail_label.name = "CompositionDetailLabel"
	_comp_detail_label.custom_minimum_size = Vector2(278, 30)
	_comp_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comp_detail_label.text = "Наведите на цвет для деталей и подсветки"
	_comp_detail_label.add_theme_font_size_override("font_size", 11)
	_comp_detail_label.add_theme_color_override("font_color", Color("#8395A7"))
	comp_vbox.add_child(_comp_detail_label)


func _apply_balatro_styles() -> void:
	var panel_dark := _make_style(Color("#152230"), Color("#2F455C"), 2, 12, 4)
	_card_dark_style = _make_style(Color("#1C2C3D"), Color("#39546E"), 2, 10, 0)
	var chips_style := _make_style(Color("#0077CC"), Color("#00A8FF"), 2, 8, 0)
	var mult_style := _make_style(Color("#C23616"), Color("#FF4757"), 2, 8, 0)
	var overlay_style := _make_style(Color("#111B27"), Color("#F9CA24"), 3, 16, 10)

	$Root/TopMargin/TopBarPanel.add_theme_stylebox_override("panel", panel_dark)
	round_card.add_theme_stylebox_override("panel", _card_dark_style)
	target_card.add_theme_stylebox_override("panel", _card_dark_style)
	score_card.add_theme_stylebox_override("panel", _card_dark_style)
	$Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard.add_theme_stylebox_override("panel", _card_dark_style)
	moves_card.add_theme_stylebox_override("panel", _card_dark_style)
	_coins_card.add_theme_stylebox_override("panel", _card_dark_style)
	$Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/ChipsPill.add_theme_stylebox_override("panel", chips_style)
	$Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/MultPill.add_theme_stylebox_override("panel", mult_style)
	$Root/LegendPanel.add_theme_stylebox_override("panel", panel_dark)
	$Root/ComboLogPanel.add_theme_stylebox_override("panel", panel_dark)
	_composition_panel.add_theme_stylebox_override("panel", panel_dark)
	_sticker_case_panel.add_theme_stylebox_override("panel", panel_dark)
	result_overlay.add_theme_stylebox_override("panel", overlay_style)

	_style_button(reset_button, Color("#B33939"), Color("#D64545"), Color("#FF6B6B"))
	_style_button(settings_button, Color("#1B2838"), Color("#273C54"), Color("#3D5A80"))
	_style_button(unfold_button, Color("#1B2838"), Color("#273C54"), Color("#3D5A80"))
	_style_button(result_action_button, Color("#1E8449"), Color("#27AE60"), Color("#2ED573"))
	_style_button(_secondary_action_button, Color("#243447"), Color("#324963"), Color("#5C7A99"))


func _attach_settings_gear_icon() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_button.add_child(center)

	var icon := _GearIconControl.new()
	icon.custom_minimum_size = Vector2(26, 26)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(icon)


func open_settings() -> void:
	if not settings_menu.visible:
		settings_menu.open_menu()
		settings_opened.emit()


func close_settings() -> void:
	if settings_menu.visible:
		settings_menu.close_menu()


func is_settings_open() -> bool:
	return settings_menu.visible


func open_shop(run_mgr: RunManager) -> void:
	hide_round_overlay()
	shop_panel.open_shop(run_mgr)


func refresh_shop(run_mgr: RunManager, notice: String = "") -> void:
	shop_panel.refresh_shop(run_mgr, notice)


func close_shop() -> void:
	shop_panel.close_shop()


func is_shop_open() -> bool:
	return shop_panel.visible


func mark_pigment_purchased() -> void:
	shop_panel.mark_pigment_purchased()


func mark_polish_purchased() -> void:
	shop_panel.mark_polish_purchased()


func is_pigment_purchased() -> bool:
	return shop_panel.is_pigment_purchased()


func is_polish_purchased() -> bool:
	return shop_panel.is_polish_purchased()


func is_result_open() -> bool:
	return result_overlay.visible


func _make_style(bg: Color, border: Color, border_w: int, radius: int, shadow: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = shadow
	return sb


func _style_button(btn: Button, bg: Color, hover: Color, border: Color) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#F9CA24"), 2, 10, 3))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.2), border, 2, 10, 0))


func set_unfolded_state(unfolded: bool) -> void:
	if unfolded:
		unfold_button.text = "Свернуть куб (Пробел)"
		_style_button(unfold_button, Color("#1E4E5F"), Color("#26677D"), Color("#00D2D3"))
	else:
		unfold_button.text = "Развернуть куб (Пробел)"
		_style_button(unfold_button, Color("#1B2838"), Color("#273C54"), Color("#3D5A80"))


func update_run_stats(run_mgr: RunManager, score: int, target: int, moves_left: int, max_moves: int) -> void:
	round_caption.text = run_mgr.get_stage_header_text()
	round_label.text = run_mgr.get_hud_level_text()
	target_label.text = str(target)
	score_label.text = str(score)
	moves_label.text = "%d / %d" % [moves_left, max_moves]
	_coins_label.text = str(run_mgr.coins)

	if run_mgr.is_endless_mode:
		round_caption.add_theme_color_override("font_color", Color("#B388FF"))
	else:
		round_caption.add_theme_color_override("font_color", Color("#8395A7"))

	if run_mgr.is_boss_level():
		var boss := run_mgr.get_boss_info()
		var boss_col: Color = boss["color"]
		var bg_tint := boss_col.lerp(Color("#152230"), 0.80)
		var text_col := boss_col.lerp(Color.WHITE, 0.30)
		round_card.add_theme_stylebox_override("panel", _make_style(bg_tint, boss_col, 2, 10, 2))
		round_label.add_theme_color_override("font_color", text_col)

		_boss_banner.visible = true
		_boss_banner.add_theme_stylebox_override("panel", _make_style(bg_tint, boss_col, 2, 10, 4))
		_boss_swatch.color = boss_col
		var b_name := String(boss["name"])
		var b_effect := String(boss["effect_text"])
		if b_effect.begins_with(b_name):
			_boss_banner_label.text = "БОСС ЭТАПА %d  •  %s" % [run_mgr.current_stage, b_effect]
		else:
			_boss_banner_label.text = "БОСС ЭТАПА %d: %s  •  %s" % [
				run_mgr.current_stage,
				b_name,
				b_effect,
			]
		_boss_banner_label.add_theme_color_override("font_color", text_col)
	else:
		round_card.add_theme_stylebox_override("panel", _card_dark_style)
		round_label.add_theme_color_override("font_color", Color("#F5F6FA"))
		_boss_banner.visible = false

	if moves_left <= 1:
		moves_label.add_theme_color_override("font_color", Color("#FF4757"))
	elif moves_left <= 2:
		moves_label.add_theme_color_override("font_color", Color("#FFA502"))
	else:
		moves_label.add_theme_color_override("font_color", Color("#70A1FF"))


func update_stats(round_num: int, score: int, target: int, moves_left: int, max_moves: int) -> void:
	round_caption.text = "ЭТАП %d / 7" % round_num
	round_label.text = "Раунд %d" % round_num
	target_label.text = str(target)
	score_label.text = str(score)
	moves_label.text = "%d / %d" % [moves_left, max_moves]


func update_live_formula(chips: int, mult: float, banner_text: String = "") -> void:
	chips_label.text = str(chips)
	mult_label.text = Scorer.format_mult(mult)
	if banner_text != "":
		combo_banner.text = banner_text
		combo_banner.add_theme_color_override("font_color", Color("#74EBD5"))


func update_scramble_button(run_mgr: RunManager, locked_by_state: bool = false) -> void:
	if _scramble_button == null or run_mgr == null:
		return
	_scramble_button.text = "Перемешать (%d/%d)" % [run_mgr.current_scrambles, run_mgr.max_scrambles]
	var can_use := run_mgr.can_scramble() and not locked_by_state
	_scramble_button.disabled = not can_use
	if can_use:
		_style_button(_scramble_button, Color("#243B55"), Color("#325275"), Color("#48DBFB"))
	else:
		var dis := _make_style(Color("#121B26"), Color("#263547"), 1, 10, 0)
		_scramble_button.add_theme_stylebox_override("disabled", dis)
		_scramble_button.add_theme_color_override("font_disabled_color", Color("#576574"))


func show_scramble_preview(eval_result: Dictionary, run_mgr: RunManager) -> void:
	var chips: int = eval_result["total_chips"]
	var mult: float = float(eval_result["total_mult"])
	var mult_str := Scorer.format_mult(mult)
	var potential: int = eval_result["total_score"]

	chips_label.text = str(chips)
	mult_label.text = mult_str
	combo_banner.text = "Потенциал: %d (%d/%d)" % [potential, run_mgr.current_scrambles, run_mgr.max_scrambles]
	combo_banner.add_theme_color_override("font_color", Color("#48DBFB"))
	combo_log_label.text = _format_combo_log(eval_result)
	_punch_node(combo_banner)


func show_turn_result(eval_result: Dictionary) -> void:
	var chips: int = eval_result["total_chips"]
	var mult: float = float(eval_result["total_mult"])
	var mult_str := Scorer.format_mult(mult)
	var gained: int = eval_result["total_score"]

	chips_label.text = str(chips)
	mult_label.text = mult_str

	combo_banner.text = "+%d ОЧКОВ (%d × %s)" % [gained, chips, mult_str]
	combo_banner.add_theme_color_override("font_color", Color("#F9CA24"))
	combo_log_label.text = _format_combo_log(eval_result)

	_punch_node(score_label)
	_punch_node(combo_banner)


func _format_combo_log(eval_result: Dictionary) -> String:
	var major_list: Array = eval_result.get("major_patterns", [])
	var pair_list: Array = eval_result.get("pair_patterns", [])
	var single_list: Array = eval_result.get("single_cells", [])

	var lines: Array[String] = []
	for p in major_list:
		lines.append("[b]%s[/b] (%s): [color=#00A8FF]+%d[/color] × [color=#FF4757]+%s[/color]" % [
			p["label"],
			p["face_name"],
			int(p["chips"]),
			Scorer.format_mult(float(p["mult"])),
		])
	if not pair_list.is_empty():
		var pair_chips := 0
		var pair_mult := 0.0
		for p in pair_list:
			pair_chips += int(p["chips"])
			pair_mult += float(p.get("mult", 0.0))
		if pair_mult > 0.01:
			lines.append("[b]Пары ×%d[/b]: [color=#00A8FF]+%d[/color] × [color=#FF4757]+%s[/color]" % [pair_list.size(), pair_chips, Scorer.format_mult(pair_mult)])
		else:
			lines.append("[b]Пары ×%d[/b]: [color=#00A8FF]+%d[/color] × 1" % [pair_list.size(), pair_chips])
	if not single_list.is_empty():
		var single_chips := single_list.size() * Scorer.SINGLE_CHIPS
		lines.append("[b]Одиночные ×%d[/b]: [color=#00A8FF]+%d[/color] × 1" % [single_list.size(), single_chips])

	var sticker_bonuses: Array = eval_result.get("sticker_bonuses", [])
	for sb in sticker_bonuses:
		lines.append("[color=#FFE600][b]⚡ %s[/b][/color] (%s): [color=#00A8FF]+%d[/color]" % [
			sb["label"],
			sb["face_name"],
			sb["chips"],
		])

	var debuffed_cnt: int = int(eval_result.get("debuffed_count", 0))
	if lines.is_empty():
		lines.append("[color=#8395A7]Нет собранных комбинаций (0 очков)[/color]")
	if debuffed_cnt > 0:
		lines.append("[color=#FF6B6B]Отключено (белые): %d[/color]" % debuffed_cnt)
	var combo_cells: int = int(eval_result.get("covered_cell_count", 0)) - single_list.size()
	lines.append("[color=#8395A7]В комбинациях: %d / 27[/color]" % combo_cells)
	return "\n".join(lines)


func update_sticker_case(case_items: Array[Dictionary], selected_slot: int) -> void:
	for i in range(_case_slot_buttons.size()):
		var btn := _case_slot_buttons[i]
		var vis := _case_slot_visuals[i]
		if i < case_items.size():
			var item: Dictionary = case_items[i]
			var is_sel := (i == selected_slot)
			btn.disabled = false
			btn.tooltip_text = "%s (таймер: %d) — нажмите ЛКМ, чтобы выбрать клетку куба" % [
				String(item.get("name", "Наклейка")),
				int(item.get("timer", 3)),
			]
			vis.configure(item, is_sel)
			if is_sel:
				_style_button(btn, Color("#3A2F0D"), Color("#4D3E11"), Color("#FFE600"))
			else:
				_style_button(btn, Color("#1C2C3D"), Color("#283E56"), Color("#F9CA24"))
		else:
			btn.disabled = true
			btn.tooltip_text = "Пустой слот кейса"
			vis.configure({}, false)
			var empty_sb := _make_style(Color("#0E1722"), Color("#273B50"), 1, 8, 0)
			btn.add_theme_stylebox_override("disabled", empty_sb)
			btn.add_theme_stylebox_override("normal", empty_sb)


func update_cube_composition(cube: CubeLogic, run_mgr: RunManager) -> void:
	_last_comp_cube = cube
	_last_comp_run = run_mgr
	var counts := RunManager.count_cube_colors(cube)
	for cid in RunManager.COLOR_ORDER:
		if not _comp_tiles.has(cid):
			continue
		var t: Dictionary = _comp_tiles[cid]
		var cnt: int = int(counts.get(cid, 0))
		var c_lvl := run_mgr.get_color_level(cid) if run_mgr != null else 1
		var f_lvl := run_mgr.get_face_level(cid) if run_mgr != null else 1
		var count_lbl: Label = t["count_lbl"]
		var color_lbl: Label = t["color_lbl"]
		var face_lbl: Label = t["face_lbl"]
		var tile: PanelContainer = t["panel"]

		count_lbl.text = "×%d" % cnt
		color_lbl.text = "Цв. %d" % c_lvl
		face_lbl.text = "Стор. %d" % f_lvl
		color_lbl.add_theme_color_override("font_color", Color("#74EBD5") if c_lvl > 1 else Color("#94A3B8"))
		face_lbl.add_theme_color_override("font_color", Color("#F9CA24") if f_lvl > 1 else Color("#94A3B8"))
		t["color_lvl"] = c_lvl
		t["face_lvl"] = f_lvl

		tile.tooltip_text = _format_color_detail(cid, run_mgr)
		_refresh_comp_tile_style(cid)

	if _hovered_comp_color >= 0:
		_on_comp_tile_hovered(_hovered_comp_color)


func _on_comp_tile_hovered(color_id: int) -> void:
	var prev := _hovered_comp_color
	_hovered_comp_color = color_id
	if prev >= 0 and prev != color_id:
		_refresh_comp_tile_style(prev)
	_refresh_comp_tile_style(color_id)
	if _comp_detail_label != null:
		var detail := _format_color_detail(color_id, _last_comp_run).replace(" | ", "\n")
		_comp_detail_label.text = detail
		_comp_detail_label.add_theme_color_override("font_color", Color("#F5F6FA"))
	color_tile_hovered.emit(color_id)


func _on_comp_tile_unhovered(color_id: int) -> void:
	if _hovered_comp_color != color_id:
		return
	_hovered_comp_color = -1
	_refresh_comp_tile_style(color_id)
	if _comp_detail_label != null:
		_comp_detail_label.text = "Наведите на цвет для деталей и подсветки"
		_comp_detail_label.add_theme_color_override("font_color", Color("#8395A7"))
	color_tile_hovered.emit(-1)


func _refresh_comp_tile_style(color_id: int) -> void:
	if not _comp_tiles.has(color_id):
		return
	var t: Dictionary = _comp_tiles[color_id]
	var tile: PanelContainer = t["panel"]
	var c_lvl: int = int(t.get("color_lvl", 1))
	var f_lvl: int = int(t.get("face_lvl", 1))
	var upgraded := (c_lvl > 1 or f_lvl > 1)
	var hovered := (_hovered_comp_color == color_id)

	var bg := Color("#23374D") if hovered else (Color("#1D2E42") if upgraded else Color("#182534"))
	var border := Color("#FFFFFF") if hovered else (Color("#F9CA24") if upgraded else Color("#2F455C"))
	var border_w := 2 if (hovered or upgraded) else 1
	tile.add_theme_stylebox_override("panel", _make_style(bg, border, border_w, 8, 0))


func _format_color_detail(color_id: int, run_mgr: RunManager) -> String:
	var c_name := RunManager.get_color_display_name(color_id)
	var f_name := RunManager.get_face_display_name(color_id)
	var c_lvl := run_mgr.get_color_level(color_id) if run_mgr != null else 1
	var f_lvl := run_mgr.get_face_level(color_id) if run_mgr != null else 1
	var c_part := ""
	if c_lvl > 1:
		c_part = "%s цвет (Ур. %d): +%d фишек, +%s×" % [
			c_name,
			c_lvl,
			run_mgr.get_color_bonus_chips(color_id),
			Scorer.format_mult(run_mgr.get_color_bonus_mult(color_id)),
		]
	else:
		c_part = "%s цвет (Ур. 1): база" % c_name
	var f_part := ""
	if f_lvl > 1:
		f_part = "%s сторона (Ур. %d): +%d фишек, +%s×" % [
			f_name,
			f_lvl,
			run_mgr.get_face_bonus_chips(color_id),
			Scorer.format_mult(run_mgr.get_face_bonus_mult(color_id)),
		]
	else:
		f_part = "%s сторона (Ур. 1): база" % f_name
	if run_mgr != null and run_mgr.is_cell_debuffed(color_id):
		return "%s | %s (Отключён боссом)" % [c_part, f_part]
	return "%s | %s" % [c_part, f_part]


func set_aim_preview_text(active: bool, face: int = -1, cell_idx: int = -1, cube: CubeLogic = null) -> void:
	if not active:
		return
	if face < 0 or cell_idx < 0:
		combo_banner.text = "⚡ Прицел: выберите клетку"
		combo_banner.add_theme_color_override("font_color", Color("#FFE600"))
		return
	var face_name := str(CubeLogic.FACE_NAMES.get(face, "Грань"))
	var targets := StickerManager.get_lightning_discharge_targets(face, cell_idx)
	var risk_count := 0
	if cube != null:
		for t in targets:
			if cube.has_cell_sticker(int(t["face"]), int(t["index"])):
				risk_count += 1
	if risk_count > 0:
		combo_banner.text = "⚡ %s (+135) • Срыв: %d!" % [face_name, risk_count]
		combo_banner.add_theme_color_override("font_color", Color("#FF6B6B"))
	else:
		combo_banner.text = "⚡ %s (+135) • ЛКМ" % face_name
		combo_banner.add_theme_color_override("font_color", Color("#2ED573"))


func show_status_notice(message: String, is_warning: bool = false) -> void:
	combo_banner.text = message
	combo_banner.add_theme_color_override("font_color", Color("#FF6B6B") if is_warning else Color("#74EBD5"))
	_punch_node(combo_banner)


func clear_turn_result() -> void:
	chips_label.text = "0"
	mult_label.text = "1"
	combo_banner.text = "Свайпните слой на кубе"
	combo_banner.add_theme_color_override("font_color", Color("#C8D6E5"))
	combo_log_label.text = "[color=#8395A7]• Свайп ЛКМ (≥ порога) — поворот слоя\n• ПКМ / Esc во время свайпа — отмена\n• ПКМ / WASD — вращение куба\n• Замок / 2× клик — фиксация грани[/color]"


func show_level_clear_overlay(run_mgr: RunManager, score: int, target: int, moves_left: int, bonus_coins: int) -> void:
	_overlay_mode = OverlayMode.LEVEL_CLEAR
	result_overlay.visible = true
	_secondary_action_button.visible = false
	_stage_progress_widget.visible = true

	var boss := run_mgr.get_boss_info()
	var preview_boss_name := run_mgr.get_stage_boss_preview_name()
	_stage_progress_widget.configure(run_mgr.current_level_in_stage, true, preview_boss_name, boss["color"])

	if run_mgr.is_boss_level():
		result_title.text = "БОСС ПОБЕЖДЁН!"
		result_title.add_theme_color_override("font_color", Color(boss["color"]).lerp(Color.WHITE, 0.25))
		result_overlay.add_theme_stylebox_override("panel", _make_style(Color("#111B27"), boss["color"], 3, 16, 10))
	else:
		result_title.text = "%s ПРОЙДЕНО!" % run_mgr.get_level_name().to_upper()
		result_title.add_theme_color_override("font_color", Color("#2ED573"))
		result_overlay.add_theme_stylebox_override("panel", _make_style(Color("#111B27"), Color("#2ED573"), 3, 16, 10))

	var next_desc := ""
	if run_mgr.current_level_in_stage < RunManager.LEVELS_PER_STAGE:
		var next_lvl := run_mgr.current_level_in_stage + 1
		var next_name := run_mgr.get_level_name(next_lvl, run_mgr.current_stage)
		var next_target := run_mgr.get_target_score(run_mgr.current_stage, next_lvl)
		next_desc = "Далее: %s (цель %d)" % [next_name, next_target]
	else:
		var next_stage := run_mgr.current_stage + 1
		var next_target := run_mgr.get_target_score(next_stage, 1)
		next_desc = "Далее: Этап %d — Ребро I (цель %d)" % [next_stage, next_target]

	if run_mgr.current_stage < RunManager.MAX_MAIN_STAGE:
		next_desc += "\nВпереди финал: %s" % run_mgr.get_stage_boss_preview_name(RunManager.MAX_MAIN_STAGE)

	var boss_restore_line := ""
	if run_mgr.is_boss_level():
		boss_restore_line = "\nЗаряды перемешивания восстановлены (%d/%d)" % [run_mgr.max_scrambles, run_mgr.max_scrambles]

	result_details.text = "Набрано очков: %d / %d\nОстаток ходов: %d  →  +%d монет (всего: %d)%s\n%s" % [
		score,
		target,
		moves_left,
		bonus_coins,
		run_mgr.coins,
		boss_restore_line,
		next_desc,
	]
	result_action_button.text = "Следующий уровень"
	_style_button(result_action_button, Color("#1E8449"), Color("#27AE60"), Color("#2ED573"))
	_animate_overlay_in()


func show_victory_overlay(run_mgr: RunManager, score: int, target: int, moves_left: int, bonus_coins: int) -> void:
	_overlay_mode = OverlayMode.MAIN_VICTORY
	result_overlay.visible = true
	_secondary_action_button.visible = true
	_stage_progress_widget.visible = true

	var boss := run_mgr.get_boss_info(RunManager.MAX_MAIN_STAGE)
	_stage_progress_widget.configure(RunManager.LEVELS_PER_STAGE, true, String(boss["name"]), boss["color"])

	result_title.text = "ПОБЕДА! 7 ГРАНЕЙ ПОКОРЕНЫ!"
	result_title.add_theme_color_override("font_color", Color("#F9CA24"))
	result_overlay.add_theme_stylebox_override("panel", _make_style(Color("#121728"), Color("#7C4DFF"), 3, 16, 12))

	result_details.text = "Все 7 граней покорены! Бесконечный режим разблокирован\n\nФинальный уровень: %d / %d очков\nОстаток ходов: %d (+%d монет, всего %d)  •  Лучший ход: %d\nЗаряды перемешивания восстановлены (%d/%d)" % [
		score,
		target,
		moves_left,
		bonus_coins,
		run_mgr.coins,
		run_mgr.best_turn_score,
		run_mgr.max_scrambles,
		run_mgr.max_scrambles,
	]
	result_action_button.text = "В Бесконечный режим"
	_style_button(result_action_button, Color("#5B21B6"), Color("#7C3AED"), Color("#A78BFA"))
	_secondary_action_button.text = "Начать новый забег"
	_style_button(_secondary_action_button, Color("#1E3A5F"), Color("#2A4E7C"), Color("#4B7BEC"))
	_animate_overlay_in()


func show_defeat_overlay(run_mgr: RunManager, score: int, target: int) -> void:
	_overlay_mode = OverlayMode.DEFEAT
	result_overlay.visible = true
	_secondary_action_button.visible = false
	_stage_progress_widget.visible = true

	var boss := run_mgr.get_boss_info()
	var preview_boss_name := run_mgr.get_stage_boss_preview_name()
	_stage_progress_widget.configure(run_mgr.current_level_in_stage, false, preview_boss_name, boss["color"])

	result_title.text = "ПОРАЖЕНИЕ"
	result_title.add_theme_color_override("font_color", Color("#FF4757"))
	result_overlay.add_theme_stylebox_override("panel", _make_style(Color("#1A141C"), Color("#FF4757"), 3, 16, 10))

	result_details.text = "Достигнут: %s — %s\nОчки уровня: %d / %d (ходы закончились)\nЛучший ход за забег: %d очков  •  Монет: %d" % [
		run_mgr.get_stage_header_text(),
		run_mgr.get_level_name(),
		score,
		target,
		run_mgr.best_turn_score,
		run_mgr.coins,
	]
	result_action_button.text = "Попробовать снова"
	_style_button(result_action_button, Color("#B33939"), Color("#D64545"), Color("#FF6B6B"))
	_animate_overlay_in()


func hide_round_overlay() -> void:
	_overlay_mode = OverlayMode.NONE
	result_overlay.visible = false


func _on_primary_overlay_action() -> void:
	match _overlay_mode:
		OverlayMode.LEVEL_CLEAR:
			next_round_requested.emit()
		OverlayMode.MAIN_VICTORY:
			endless_mode_requested.emit()
		OverlayMode.DEFEAT:
			restart_run_requested.emit()


func _animate_overlay_in() -> void:
	_center_overlay()
	call_deferred("_center_overlay")
	result_overlay.scale = Vector2(0.88, 0.88)
	result_overlay.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(result_overlay, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(result_overlay, "modulate:a", 1.0, 0.18)


func _center_overlay() -> void:
	if not is_inside_tree():
		return
	result_overlay.reset_size()
	result_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_overlay.pivot_offset = result_overlay.size * 0.5


func _punch_node(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2(1.16, 1.16), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC)


class _GearIconControl extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var col := Color("#ECF0F1")
		for i in range(8):
			var a := float(i) * TAU / 8.0
			var dir := Vector2(cos(a), sin(a))
			draw_line(c + dir * 6.5, c + dir * 10.5, col, 3.0, true)
		draw_circle(c, 7.2, col)
		draw_circle(c, 3.6, Color("#1B2838"))
		draw_line(c + Vector2(-7, 7), c + Vector2(7, -7), Color("#F9CA24"), 2.0, true)


class _CoinIconControl extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.45
		draw_circle(c, r, Color("#F9CA24"))
		draw_arc(c, r - 1.5, 0.0, TAU, 20, Color("#B8860B"), 1.5, true)
		draw_circle(c, r * 0.45, Color("#FFF3B0"))


class _StageProgressWidget extends Control:
	var _current_level: int = 1
	var _current_cleared: bool = true
	var _boss_name: String = "Белая грань"
	var _boss_color: Color = Color("#F5F5F5")

	func configure(current_level: int, current_cleared: bool, boss_name: String, boss_color: Color) -> void:
		_current_level = clampi(current_level, 1, 4)
		_current_cleared = current_cleared
		_boss_name = boss_name
		_boss_color = boss_color
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var step_w := w / 4.0
		var icon_y := 24.0
		var font := ThemeDB.fallback_font

		# Connecting lines between the 4 nodes.
		for i in range(3):
			var x1 := step_w * (float(i) + 0.5) + 18.0
			var x2 := step_w * (float(i) + 1.5) - 18.0
			var link_lit := (i + 1) < _current_level or ((i + 1) == _current_level and _current_cleared and _current_level > 1)
			var line_col := Color("#2ED573") if link_lit else Color("#39546E")
			draw_line(Vector2(x1, icon_y), Vector2(x2, icon_y), line_col, 2.5, true)

		var labels := ["Ребро I", "Ребро II", "Ребро III", _boss_name]
		for idx in range(4):
			var lvl := idx + 1
			var cx := step_w * (float(idx) + 0.5)
			var center := Vector2(cx, icon_y)
			var is_completed := lvl < _current_level or (lvl == _current_level and _current_cleared)
			var is_failed := (lvl == _current_level and not _current_cleared)

			if idx < 3:
				# Edge piece icon (two bevelled cube stickers joined at an angle).
				var fill_col := Color("#2ED573") if is_completed else (Color("#FF4757") if is_failed else Color("#1C2C3D"))
				var border_col := Color("#7BED9F") if is_completed else (Color("#FF6B81") if is_failed else Color("#4A6782"))
				var left_poly := PackedVector2Array([
					center + Vector2(-13, -5),
					center + Vector2(-1, -11),
					center + Vector2(-1, 5),
					center + Vector2(-13, 11),
				])
				var right_poly := PackedVector2Array([
					center + Vector2(1, -11),
					center + Vector2(13, -5),
					center + Vector2(13, 11),
					center + Vector2(1, 5),
				])
				draw_colored_polygon(left_poly, fill_col)
				draw_colored_polygon(right_poly, fill_col.lightened(0.15))
				draw_polyline(left_poly + PackedVector2Array([left_poly[0]]), border_col, 1.5, true)
				draw_polyline(right_poly + PackedVector2Array([right_poly[0]]), border_col, 1.5, true)
			else:
				# Boss Face icon (3x3 mini-grid).
				var boss_fill := _boss_color if is_completed else (Color("#FF4757") if is_failed else _boss_color.darkened(0.62))
				var boss_border := _boss_color.lightened(0.25) if is_completed else _boss_color
				var frame_rect := Rect2(center - Vector2(14, 14), Vector2(28, 28))
				draw_rect(frame_rect, Color("#101720"), true)
				draw_rect(frame_rect, boss_border, false, 2.0)
				for gy in range(3):
					for gx in range(3):
						var cell_rect := Rect2(
							center + Vector2(-11 + gx * 8, -11 + gy * 8),
							Vector2(6, 6)
						)
						draw_rect(cell_rect, boss_fill, true)

			if font != null:
				var lbl: String = labels[idx]
				if lbl.length() > 16:
					lbl = lbl.substr(0, 14) + "…"
				var text_col := Color("#F5F6FA") if is_completed else (Color("#FF6B81") if is_failed else Color("#8395A7"))
				var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 12).x
				draw_string(font, Vector2(cx - tw * 0.5, icon_y + 34.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_col)


class _CaseSlotVisual extends Control:
	var _item: Dictionary = {}
	var _selected := false

	func configure(item: Dictionary, selected: bool) -> void:
		_item = item.duplicate(true)
		_selected = selected
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if _item.is_empty():
			draw_circle(c, 3.0, Color("#2F455C"))
			return

		if String(_item.get("id", "")) == StickerManager.ID_LIGHTNING:
			var bolt := PackedVector2Array([
				c + Vector2(3, -13),
				c + Vector2(-8, 1),
				c + Vector2(-1, 1),
				c + Vector2(-5, 13),
				c + Vector2(8, -2),
				c + Vector2(1, -2),
			])
			draw_polyline(bolt + PackedVector2Array([bolt[0]]), Color("#0B1016"), 2.6, true)
			draw_colored_polygon(bolt, Color("#FFE600"))

			var font := ThemeDB.fallback_font
			if font != null:
				var timer_text := str(int(_item.get("timer", 3)))
				draw_circle(c + Vector2(12, 10), 6.5, Color("#0B1016", 0.92))
				draw_string(font, c + Vector2(9, 14), timer_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#FFE600"))

		if _selected:
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color("#FFE600", 0.9), false, 1.8)


class _CompositionSwatch extends Control:
	var _color := Color.WHITE

	func set_swatch_color(c: Color) -> void:
		_color = c
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		var pts := PackedVector2Array([
			c + Vector2(0, -r),
			c + Vector2(r, 0),
			c + Vector2(0, r),
			c + Vector2(-r, 0),
		])
		draw_colored_polygon(pts, _color)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.55), 1.4, true)
