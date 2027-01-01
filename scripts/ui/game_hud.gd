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
signal tool_slot_clicked(slot_index: int)
signal shop_buy_requested(sticker_id: String)
signal pigment_buy_requested(color_id: int)
signal polish_buy_requested(face_color_id: int)
signal workshop_pick_requested(tool_id: String, color_id: int)
signal workshop_cancel_requested
signal shop_scraper_buy_requested
signal shop_tool_buy_requested(tool_id: String)
signal sell_case_sticker_requested(slot_index: int)
signal shop_reroll_requested
signal shop_continue_requested
signal color_tile_hovered(color_id: int)
signal dev_give_sticker_requested(sticker_id: String)
signal dev_give_tool_requested(tool_id: String)
signal dev_pick_workshop_requested(tool_id: String, color_id: int)
signal dev_cheat_action_requested(action_id: String)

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
@onready var chips_pill: PanelContainer = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/ChipsPill
@onready var mult_pill: PanelContainer = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/MultPill
@onready var chips_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/ChipsPill/ChipsLabel
@onready var mult_label: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/MultPill/MultLabel
@onready var reset_button: Button = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/ResetButton
@onready var settings_button: Button = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/SettingsButton
@onready var combo_banner: Label = $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/ComboBanner
@onready var combo_log_label: RichTextLabel = $Root/ComboLogPanel/Pad/VBox/ComboLogLabel
@onready var combo_log_panel: PanelContainer = $Root/ComboLogPanel
@onready var boss_avatar_panel: BossAvatarPanel = $Root/BossAvatarPanel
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
var _tools_panel: PanelContainer
var _mat_pads_layer: Control
var _unfold_pad: _MatPadButton
var _scramble_pad: _MatPadButton
var _case_slot_buttons: Array[Button] = []
var _case_slot_visuals: Array[_CaseSlotVisual] = []
var _tool_slot_buttons: Array[Button] = []
var _tool_slot_visuals: Array[_ToolSlotVisual] = []
var _case_sell_bar: HBoxContainer
var _case_sell_button: Button
var _selected_case_idx: int = -1
var _composition_panel: PanelContainer
var _legend_fold: PaperFold
var _composition_fold: PaperFold
var _log_fold: PaperFold
var _turn_clock: HudDetails.TurnClock
var _posters: WantedPosters
var _stage_path: HudDetails.StagePath
var _target_bar: HudDetails.TargetBar
var _move_stones: HudDetails.MoveStones
var _left_column_tween: Tween
var _comp_tiles: Dictionary = {}
var _comp_detail_label: Label
var _hovered_comp_color: int = -1
var _last_comp_cube: CubeLogic = null
var _last_comp_run: RunManager = null
var _popups_layer: Control
var _cell_tooltip_panel: PanelContainer
var _cell_tooltip_label: Label
var _boss_preview_tooltip: PanelContainer
var _boss_preview_swatch: ColorRect
var _boss_preview_header_lbl: Label
var _boss_preview_mod_lbl: Label
var _boss_preview_desc_lbl: Label
var _last_boss_run: RunManager = null
var _last_boss_cube: CubeLogic = null
var _shop_workshop_pending: bool = false
var _workshop_banner: PanelContainer
var _workshop_banner_label: Label

var _last_formula_chips: int = 0
var _last_formula_mult: float = 1.0
var _score_roll_skip: bool = false
var _score_roll_tween: Tween = null
var _score_glow_tween: Tween = null
var _score_glow_style: StyleBoxFlat = null
var _score_threshold_reached: bool = false
var _heartbeat_tween: Tween = null
var _punch_tweens: Dictionary = {}

var _receipt_panel: PanelContainer
var _receipt_subtitle_lbl: Label
var _receipt_row_base: HBoxContainer
var _receipt_base_name_lbl: Label
var _receipt_base_val_lbl: Label
var _receipt_row_moves: HBoxContainer
var _receipt_moves_name_lbl: Label
var _receipt_moves_val_lbl: Label
var _receipt_row_interest: HBoxContainer
var _receipt_interest_val_lbl: Label
var _receipt_divider: ColorRect
var _receipt_row_total: HBoxContainer
var _receipt_total_val_lbl: Label
var _receipt_boss_restore_lbl: Label
var _receipt_animating: bool = false
var _receipt_skip: bool = false
var _receipt_epoch: int = 0
var _receipt_coins_target: int = -1
var _victory_postcard_panel: PanelContainer
var _victory_headline_lbl: Label
var _victory_subhead_lbl: Label
var _victory_score_val_lbl: Label
var _victory_coins_val_lbl: Label
var _victory_stage_val_lbl: Label
var _victory_best_val_lbl: Label
var _coin_roll_tween: Tween = null


func _ready() -> void:
	_build_dynamic_run_ui()
	$Root/BottomBar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	$Root/BottomBar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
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
	settings_menu.dev_give_sticker_requested.connect(func(sticker_id: String) -> void:
		dev_give_sticker_requested.emit(sticker_id)
	)
	settings_menu.dev_give_tool_requested.connect(func(tool_id: String) -> void:
		dev_give_tool_requested.emit(tool_id)
	)
	settings_menu.dev_pick_workshop_requested.connect(func(tool_id: String, color_id: int) -> void:
		dev_pick_workshop_requested.emit(tool_id, color_id)
	)
	settings_menu.dev_cheat_action_requested.connect(func(action_id: String) -> void:
		dev_cheat_action_requested.emit(action_id)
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
	shop_panel.workshop_pick_requested.connect(func(tool_id: String, color_id: int) -> void:
		workshop_pick_requested.emit(tool_id, color_id)
	)
	shop_panel.scraper_buy_requested.connect(func() -> void:
		shop_scraper_buy_requested.emit()
	)
	shop_panel.tool_buy_requested.connect(func(tool_id: String) -> void:
		shop_tool_buy_requested.emit(tool_id)
	)
	shop_panel.tool_slot_use_requested.connect(func(slot_index: int) -> void:
		tool_slot_clicked.emit(slot_index)
	)
	shop_panel.sell_case_sticker_requested.connect(func(slot_index: int) -> void:
		sell_case_sticker_requested.emit(slot_index)
	)
	shop_panel.reroll_requested.connect(func() -> void:
		shop_reroll_requested.emit()
	)
	shop_panel.continue_requested.connect(func() -> void:
		shop_continue_requested.emit()
	)
	_unfold_pad.pressed.connect(func() -> void:
		unfold_toggled.emit()
	)
	result_action_button.pressed.connect(_on_primary_overlay_action)
	_secondary_action_button.pressed.connect(func() -> void:
		if _overlay_mode == OverlayMode.MAIN_VICTORY:
			endless_mode_requested.emit()
		else:
			restart_run_requested.emit()
	)

	get_viewport().size_changed.connect(_update_mat_pads_layout)
	_update_mat_pads_layout()
	# Cards shrink back after a long text.
	combo_log_label.minimum_size_changed.connect(combo_log_panel.reset_size, CONNECT_DEFERRED)
	_comp_detail_label.minimum_size_changed.connect(_composition_panel.reset_size, CONNECT_DEFERRED)

	result_overlay.visible = false
	_boss_banner.visible = false
	set_unfolded_state(false)
	clear_turn_result()


func _build_dynamic_run_ui() -> void:
	# Compact top row layout adjustments so stage, target, score, formula, moves, and coins fit cleanly.
	top_row.add_theme_constant_override("separation", 7)
	round_card.custom_minimum_size = Vector2(211, 0)
	round_card.mouse_filter = Control.MOUSE_FILTER_STOP
	round_card.mouse_default_cursor_shape = Control.CURSOR_HELP
	round_card.mouse_entered.connect(_on_round_card_hovered)
	round_card.mouse_exited.connect(_on_round_card_unhovered)
	target_card.custom_minimum_size = Vector2(110, 0)
	score_card.custom_minimum_size = Vector2(126, 0)
	moves_card.custom_minimum_size = Vector2(92, 0)
	reset_button.custom_minimum_size = Vector2(142, 0)
	reset_button.text = "Новый забег"
	settings_button.custom_minimum_size = Vector2(46, 0)
	target_caption.text = "ЦЕЛЬ УРОВНЯ"
	_add_top_bar_details()
	round_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	combo_banner.clip_text = true
	combo_banner.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	combo_banner.custom_minimum_size = Vector2(200, 18)
	round_label.clip_text = true
	($Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox as VBoxContainer).add_theme_constant_override("separation", 1)

	var semi_font := VintageTheme.PIXEL
	var bold_font := VintageTheme.PIXEL_BOLD

	var legend_panel: PanelContainer = $Root/LegendPanel
	legend_panel.offset_left = 14.0
	legend_panel.offset_top = 108.0
	legend_panel.offset_right = 286.0
	legend_panel.custom_minimum_size = Vector2(272, 0)
	var legend_pad: MarginContainer = $Root/LegendPanel/Pad
	legend_pad.add_theme_constant_override("margin_left", 10)
	legend_pad.add_theme_constant_override("margin_right", 10)
	legend_pad.add_theme_constant_override("margin_top", 11)
	legend_pad.add_theme_constant_override("margin_bottom", 11)
	var legend_list: VBoxContainer = $Root/LegendPanel/Pad/List
	legend_list.add_theme_constant_override("separation", 3)

	var legend_title := legend_list.get_node_or_null("Title") as Label
	if legend_title != null:
		legend_title.add_theme_font_override("font", bold_font)
		legend_title.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
		legend_title.add_theme_color_override("font_color", VintageTheme.INK_GOLD)

	var num_font := VintageTheme.PIXEL_BOLD
	var legend_bbcode: Dictionary = {
		"FullRule": "Полная (9): %s × %s" % [_fmt_chip_bb("150"), _fmt_mult_bb("8")],
		"RingRule": "Кольцо (8): %s × %s" % [_fmt_chip_bb("90"), _fmt_mult_bb("5")],
		"CrossRule": "Двойной ряд (6): %s × %s" % [_fmt_chip_bb("50"), _fmt_mult_bb("3")],
		"CrossPlusRule": "Крест (+): %s × %s" % [_fmt_chip_bb("40"), _fmt_mult_bb("2.5")],
		"LineRule": "Линия (3): %s × %s" % [_fmt_chip_bb("20"), _fmt_mult_bb("2")],
		"DiagRule": "Диагональ (3): %s × %s" % [_fmt_chip_bb("15"), _fmt_mult_bb("2")],
		"ExtraRule": "Доп. цвет: %s, %s" % [_fmt_chip_bb("+5"), _fmt_mult_bb("+0.1/0.2/0.3×")],
		"PairRule": "Пара (2): %s × %s" % [_fmt_chip_bb("5"), _fmt_mult_bb("1")],
	}
	var legend_icons: Dictionary = {
		"FullRule": "full_face",
		"RingRule": "ring",
		"CrossRule": "double_row",
		"CrossPlusRule": "cross",
		"LineRule": "line",
		"DiagRule": "diagonal",
		"ExtraRule": "extra",
		"PairRule": "pair",
	}
	var rule_order: Array[String] = [
		"FullRule",
		"RingRule",
		"CrossRule",
		"CrossPlusRule",
		"LineRule",
		"DiagRule",
		"ExtraRule",
		"PairRule",
		"HintRule",
	]
	var next_idx := 1
	for r_name in rule_order:
		var node := legend_list.get_node_or_null(r_name)
		if node == null:
			continue
		if r_name != "HintRule":
			var r_lbl := RichTextLabel.new()
			r_lbl.name = r_name
			r_lbl.bbcode_enabled = true
			r_lbl.fit_content = true
			r_lbl.scroll_active = false
			r_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
			r_lbl.custom_minimum_size = Vector2(242, 20)
			r_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r_lbl.add_theme_font_override("normal_font", semi_font)
			r_lbl.add_theme_font_override("bold_font", num_font)
			r_lbl.add_theme_font_size_override("normal_font_size", VintageTheme.SIZE_BODY)
			r_lbl.add_theme_font_size_override("bold_font_size", VintageTheme.SIZE_BODY)
			r_lbl.add_theme_color_override("default_color", VintageTheme.INK_DEEP)
			if r_name == "ExtraRule": # the longest line needs the small cut
				r_lbl.add_theme_font_override("bold_font", VintageTheme.PIXEL_BOLD)
				r_lbl.add_theme_font_size_override("bold_font_size", VintageTheme.SIZE_SMALL)
			r_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_add_icon_line(r_lbl, ComboIcons.for_type(legend_icons[r_name]), ComboIcons.SIZE_BODY, legend_bbcode[r_name])
			node.queue_free()
			legend_list.remove_child(node)
			legend_list.add_child(r_lbl)
			legend_list.move_child(r_lbl, next_idx)
			next_idx += 1
		else:
			var hint_lbl := node as Label
			legend_list.move_child(hint_lbl, next_idx)
			next_idx += 1
			hint_lbl.custom_minimum_size = Vector2(242, 0)
			hint_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
			hint_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
			hint_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	legend_panel.reset_size()

	var log_panel: PanelContainer = $Root/ComboLogPanel
	log_panel.offset_left = -266.0
	log_panel.offset_top = 108.0
	log_panel.offset_right = -10.0
	log_panel.custom_minimum_size = Vector2(256, 0)
	log_panel.z_index = 3 # stays readable when a boss reaches up behind it
	var log_pad := log_panel.get_node_or_null("Pad") as MarginContainer
	if log_pad != null:
		log_pad.add_theme_constant_override("margin_left", 11)
		log_pad.add_theme_constant_override("margin_right", 11)
		log_pad.add_theme_constant_override("margin_top", 15)
		log_pad.add_theme_constant_override("margin_bottom", 8)
	var log_vbox := log_panel.get_node_or_null("Pad/VBox") as VBoxContainer
	if log_vbox != null:
		log_vbox.add_theme_constant_override("separation", 12)
	var log_title := log_panel.get_node_or_null("Pad/VBox/Title") as Label
	if log_title != null:
		log_title.add_theme_font_override("font", bold_font)
		log_title.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
		log_title.add_theme_color_override("font_color", Color("#FFE9B8"))
		log_title.add_theme_color_override("font_shadow_color", Color("#2A180C"))
		log_title.add_theme_constant_override("shadow_offset_y", 2)
	combo_log_label.custom_minimum_size = Vector2(228, 66)
	combo_log_label.add_theme_font_override("normal_font", VintageTheme.PIXEL_BOLD)
	combo_log_label.add_theme_font_override("bold_font", VintageTheme.PIXEL_BOLD)
	combo_log_label.add_theme_font_size_override("normal_font_size", VintageTheme.SIZE_SMALL)
	combo_log_label.add_theme_font_size_override("bold_font_size", VintageTheme.SIZE_SMALL)
	combo_log_label.add_theme_constant_override("line_separation", 1)
	combo_log_label.add_theme_color_override("default_color", VintageTheme.INK_DEEP)
	combo_log_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	log_panel.reset_size()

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
	coins_cap.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	coins_cap.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	coins_cap.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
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
	_coins_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_TITLE)
	_coins_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_coins_label.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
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
	_boss_banner.offset_left = -260
	_boss_banner.offset_right = 260
	_boss_banner.offset_top = 106
	_boss_banner.offset_bottom = 148
	$Root.add_child(_boss_banner)

	var banner_pad := MarginContainer.new()
	banner_pad.add_theme_constant_override("margin_left", 14)
	banner_pad.add_theme_constant_override("margin_right", 14)
	banner_pad.add_theme_constant_override("margin_top", 4)
	banner_pad.add_theme_constant_override("margin_bottom", 4)
	_boss_banner.add_child(banner_pad)

	var banner_hbox := HBoxContainer.new()
	banner_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_hbox.add_theme_constant_override("separation", 10)
	banner_pad.add_child(banner_hbox)

	_boss_swatch = ColorRect.new()
	_boss_swatch.custom_minimum_size = Vector2(14, 14)
	_boss_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_hbox.add_child(_boss_swatch)
	VintageTheme.outline_swatch(_boss_swatch)

	_boss_banner_label = Label.new()
	_boss_banner_label.custom_minimum_size = Vector2(518, 0)
	_boss_banner_label.add_theme_constant_override("line_spacing", 2)
	_boss_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_banner_label.text = "БОСС: Скелет"
	_boss_banner_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_boss_banner_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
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

	_build_receipt_panel()
	result_vbox.move_child(_receipt_panel, 2)

	_build_victory_postcard_panel()
	result_vbox.move_child(_victory_postcard_panel, 3)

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
	_secondary_action_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	_secondary_action_button.text = "Начать новый забег"
	_secondary_action_button.visible = false
	button_row.add_child(_secondary_action_button)

	# Bottom bar contains centered Case (3 slots) and Tools (2 slots); Unfold & Scramble live on tactile mat pads.
	var bottom_hbox: HBoxContainer = $Root/BottomBar/HBox
	bottom_hbox.add_theme_constant_override("separation", 14)

	_mat_pads_layer = Control.new()
	_mat_pads_layer.name = "MatPadsLayer"
	_mat_pads_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat_pads_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat_pads_layer.z_index = 2
	$Root.add_child(_mat_pads_layer)

	_unfold_pad = _MatPadButton.new(_MatPadButton.PadKind.UNFOLD)
	_unfold_pad.name = "UnfoldMatPad"
	_unfold_pad.tooltip_text = "Развернуть / свернуть 2D-развёртку куба (Пробел)"
	_unfold_pad.mouse_entered.connect(func() -> void:
		show_cell_tooltip("", Vector2.ZERO)
	)
	_mat_pads_layer.add_child(_unfold_pad)

	_scramble_pad = _MatPadButton.new(_MatPadButton.PadKind.SCRAMBLE)
	_scramble_pad.name = "ScrambleMatPad"
	_scramble_pad.tooltip_text = "Перемешать куб без траты хода (клавиша R)"
	_scramble_pad.mouse_entered.connect(func() -> void:
		show_cell_tooltip("", Vector2.ZERO)
	)
	_scramble_pad.pressed.connect(func() -> void:
		scramble_requested.emit()
	)
	_mat_pads_layer.add_child(_scramble_pad)

	_sticker_case_panel = PanelContainer.new()
	_sticker_case_panel.name = "StickerCasePanel"
	bottom_hbox.add_child(_sticker_case_panel)

	var case_pad := MarginContainer.new()
	case_pad.add_theme_constant_override("margin_left", 9)
	case_pad.add_theme_constant_override("margin_right", 9)
	case_pad.add_theme_constant_override("margin_top", 5)
	case_pad.add_theme_constant_override("margin_bottom", 5)
	_sticker_case_panel.add_child(case_pad)

	var case_row := HBoxContainer.new()
	case_row.alignment = BoxContainer.ALIGNMENT_CENTER
	case_row.add_theme_constant_override("separation", 6)
	case_pad.add_child(case_row)

	var case_title := Label.new()
	case_title.text = "КЕЙС"
	case_title.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	case_title.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	case_title.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	case_row.add_child(case_title)

	for slot_idx in range(RunManager.MAX_STICKER_CASE_SLOTS):
		var slot_btn := Button.new()
		slot_btn.name = "CaseSlot%d" % (slot_idx + 1)
		slot_btn.custom_minimum_size = Vector2(42, 36)
		slot_btn.focus_mode = Control.FOCUS_NONE
		slot_btn.tooltip_text = "Пустой слот кейса"
		slot_btn.pressed.connect(func() -> void:
			sticker_slot_clicked.emit(slot_idx)
		)
		case_row.add_child(slot_btn)
		_case_slot_buttons.append(slot_btn)
		VintageTheme.attach_rubber_hose(slot_btn, 1.09)

		var vis := _CaseSlotVisual.new()
		vis.set_anchors_preset(Control.PRESET_FULL_RECT)
		vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(vis)
		_case_slot_visuals.append(vis)

	# 2-slot Tools panel ("ИНСТРУМЕНТЫ") right next to Case
	_tools_panel = PanelContainer.new()
	_tools_panel.name = "ToolsPanel"
	bottom_hbox.add_child(_tools_panel)

	var tools_pad := MarginContainer.new()
	tools_pad.add_theme_constant_override("margin_left", 9)
	tools_pad.add_theme_constant_override("margin_right", 9)
	tools_pad.add_theme_constant_override("margin_top", 5)
	tools_pad.add_theme_constant_override("margin_bottom", 5)
	_tools_panel.add_child(tools_pad)

	var tools_row := HBoxContainer.new()
	tools_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tools_row.add_theme_constant_override("separation", 6)
	tools_pad.add_child(tools_row)

	var tools_title := Label.new()
	tools_title.text = "ИНСТРУМЕНТЫ"
	tools_title.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	tools_title.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	tools_title.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	tools_row.add_child(tools_title)

	for tool_idx in range(RunManager.MAX_TOOL_SLOTS):
		var t_btn := Button.new()
		t_btn.name = "ToolSlot%d" % (tool_idx + 1)
		t_btn.custom_minimum_size = Vector2(42, 36)
		t_btn.focus_mode = Control.FOCUS_NONE
		t_btn.tooltip_text = "Пустой слот инструментов"
		t_btn.pressed.connect(func() -> void:
			tool_slot_clicked.emit(tool_idx)
		)
		tools_row.add_child(t_btn)
		_tool_slot_buttons.append(t_btn)
		VintageTheme.attach_rubber_hose(t_btn, 1.09)

		var t_vis := _ToolSlotVisual.new()
		t_vis.set_anchors_preset(Control.PRESET_FULL_RECT)
		t_vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_btn.add_child(t_vis)
		_tool_slot_visuals.append(t_vis)

	# Floating direct sell bar for currently selected Case sticker (usable at any time, even outside Shop)
	_case_sell_bar = HBoxContainer.new()
	_case_sell_bar.name = "CaseDirectSellBar"
	_case_sell_bar.visible = false
	_case_sell_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_case_sell_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_case_sell_bar.z_index = 46
	_case_sell_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_case_sell_bar.offset_top = -98
	_case_sell_bar.offset_bottom = -62
	$Root.add_child(_case_sell_bar)

	_case_sell_button = Button.new()
	_case_sell_button.name = "DirectSellCaseButton"
	_case_sell_button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_case_sell_button.add_theme_constant_override("icon_max_width", 28)
	_case_sell_button.custom_minimum_size = Vector2(240, 34)
	_case_sell_button.focus_mode = Control.FOCUS_NONE
	_case_sell_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	VintageTheme.style_gold_button(_case_sell_button, 10)
	_case_sell_button.pressed.connect(func() -> void:
		if _selected_case_idx >= 0:
			sell_case_sticker_requested.emit(_selected_case_idx)
	)
	_case_sell_bar.add_child(_case_sell_button)

	# Compact "СОСТАВ КУБА" panel below LegendPanel on the left column.
	_composition_panel = PanelContainer.new()
	_composition_panel.name = "CubeCompositionPanel"
	_composition_panel.anchor_left = 0.0
	_composition_panel.anchor_top = 0.0
	_composition_panel.anchor_right = 0.0
	_composition_panel.anchor_bottom = 0.0
	var comp_top := legend_panel.offset_top + maxf(230.0, legend_panel.size.y) + 10.0
	_composition_panel.offset_left = 14.0
	_composition_panel.offset_top = comp_top
	_composition_panel.offset_right = 286.0
	_composition_panel.offset_bottom = comp_top + 184.0
	_composition_panel.custom_minimum_size = Vector2(272, 0)
	$Root.add_child(_composition_panel)

	var comp_pad := MarginContainer.new()
	comp_pad.add_theme_constant_override("margin_left", 12)
	comp_pad.add_theme_constant_override("margin_right", 12)
	comp_pad.add_theme_constant_override("margin_top", 11)
	comp_pad.add_theme_constant_override("margin_bottom", 11)
	_composition_panel.add_child(comp_pad)

	var comp_vbox := VBoxContainer.new()
	comp_vbox.add_theme_constant_override("separation", 5)
	comp_pad.add_child(comp_vbox)

	var comp_title := Label.new()
	comp_title.text = "СОСТАВ КУБА"
	comp_title.add_theme_font_override("font", bold_font)
	comp_title.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	comp_title.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	comp_vbox.add_child(comp_title)

	var comp_grid := GridContainer.new()
	comp_grid.name = "CompositionGrid"
	comp_grid.columns = 3
	comp_grid.add_theme_constant_override("h_separation", 5)
	comp_grid.add_theme_constant_override("v_separation", 5)
	comp_vbox.add_child(comp_grid)

	for cid in RunManager.COLOR_ORDER:
		var tile := PanelContainer.new()
		tile.name = "ColorTile_%d" % cid
		tile.custom_minimum_size = Vector2(77, 52)
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		comp_grid.add_child(tile)

		var t_pad := MarginContainer.new()
		t_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_pad.add_theme_constant_override("margin_left", 5)
		t_pad.add_theme_constant_override("margin_right", 5)
		t_pad.add_theme_constant_override("margin_top", 3)
		t_pad.add_theme_constant_override("margin_bottom", 3)
		tile.add_child(t_pad)

		var t_vbox := VBoxContainer.new()
		t_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_vbox.add_theme_constant_override("separation", 0)
		t_pad.add_child(t_vbox)

		var top_line := HBoxContainer.new()
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_theme_constant_override("separation", 4)
		t_vbox.add_child(top_line)

		var swatch := _CompositionSwatch.new()
		swatch.custom_minimum_size = Vector2(13, 13)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.set_swatch_color(CubeLogic.get_color(cid))
		top_line.add_child(swatch)

		var count_lbl := Label.new()
		count_lbl.text = "×9"
		count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count_lbl.add_theme_font_override("font", bold_font)
		count_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
		count_lbl.add_theme_color_override("font_color", VintageTheme.INK_DEEP)
		top_line.add_child(count_lbl)

		var color_lbl := Label.new()
		color_lbl.text = "Цв. 1"
		color_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		color_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
		color_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
		color_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
		t_vbox.add_child(color_lbl)

		var face_lbl := Label.new()
		face_lbl.text = "Стор. 1"
		face_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
		face_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
		face_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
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
	_comp_detail_label.custom_minimum_size = Vector2(242, 28)
	_comp_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comp_detail_label.text = "Наведите на цвет для деталей"
	_comp_detail_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_comp_detail_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_comp_detail_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	comp_vbox.add_child(_comp_detail_label)
	call_deferred("_sync_left_column_positions")

	# The paper cards can be crumpled into a title tab. The state lives here, so it survives level changes.
	_legend_fold = PaperFold.new(legend_panel, legend_title, -2.0, CrumpledPaper.new(1.0))
	legend_panel.add_child(_legend_fold)
	_legend_fold.layout_changed.connect(_slide_composition_below_legend)
	_composition_fold = PaperFold.new(_composition_panel, comp_title, 2.0, CrumpledPaper.new(2.0))
	_composition_panel.add_child(_composition_fold)
	var board_title := $Root/ComboLogPanel/Pad/VBox/Title as Label
	_posters = WantedPosters.new()
	combo_log_label.get_parent().add_child(_posters)
	_log_fold = PaperFold.new(combo_log_panel, board_title, 1.5, QuestBoard.new(board_title, combo_log_label))
	combo_log_panel.add_child(_log_fold)

	# HUD-level unpixelated floating popups & passive cube cell hover tooltip.
	_popups_layer = Control.new()
	_popups_layer.name = "FloatingPopupsLayer"
	_popups_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popups_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popups_layer.z_index = 40
	$Root.add_child(_popups_layer)

	_cell_tooltip_panel = PanelContainer.new()
	_cell_tooltip_panel.name = "CellTooltipPanel"
	_cell_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cell_tooltip_panel.z_index = 50
	_cell_tooltip_panel.visible = false
	_cell_tooltip_panel.add_theme_stylebox_override("panel", VintageTheme.make_style(Color(0.15, 0.11, 0.08, 0.96), VintageTheme.BRASS, 2, 10, Vector2(3, 3), 1))
	$Root.add_child(_cell_tooltip_panel)

	var tt_pad := MarginContainer.new()
	tt_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tt_pad.add_theme_constant_override("margin_left", 9)
	tt_pad.add_theme_constant_override("margin_right", 9)
	tt_pad.add_theme_constant_override("margin_top", 5)
	tt_pad.add_theme_constant_override("margin_bottom", 5)
	_cell_tooltip_panel.add_child(tt_pad)

	_cell_tooltip_label = Label.new()
	_cell_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cell_tooltip_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_cell_tooltip_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_cell_tooltip_label.add_theme_color_override("font_color", Color("#F5E7C8"))
	tt_pad.add_child(_cell_tooltip_label)

	# Floating Shop Workshop / Cube Sell Pick banner (unobstructed cube interaction)
	_workshop_banner = PanelContainer.new()
	_workshop_banner.name = "WorkshopPickBanner"
	_workshop_banner.visible = false
	_workshop_banner.z_index = 48
	_workshop_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_workshop_banner.offset_left = -260
	_workshop_banner.offset_right = 260
	_workshop_banner.offset_top = 110
	_workshop_banner.offset_bottom = 152
	_workshop_banner.add_theme_stylebox_override("panel", VintageTheme.make_style(Color(0.15, 0.11, 0.08, 0.97), VintageTheme.BRASS, 2, 10, Vector2(3, 4), 1))
	$Root.add_child(_workshop_banner)

	var wb_pad := MarginContainer.new()
	wb_pad.add_theme_constant_override("margin_left", 12)
	wb_pad.add_theme_constant_override("margin_right", 10)
	wb_pad.add_theme_constant_override("margin_top", 5)
	wb_pad.add_theme_constant_override("margin_bottom", 5)
	_workshop_banner.add_child(wb_pad)

	var wb_row := HBoxContainer.new()
	wb_row.add_theme_constant_override("separation", 10)
	wb_pad.add_child(wb_row)

	_workshop_banner_label = Label.new()
	_workshop_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_workshop_banner_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_workshop_banner_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_workshop_banner_label.add_theme_color_override("font_color", Color("#F5E7C8"))
	wb_row.add_child(_workshop_banner_label)

	var wb_cancel := Button.new()
	wb_cancel.name = "WorkshopCancelButton"
	wb_cancel.text = "← В магазин (Esc)"
	wb_cancel.focus_mode = Control.FOCUS_NONE
	wb_cancel.custom_minimum_size = Vector2(142, 28)
	wb_cancel.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	wb_cancel.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_style_button(wb_cancel, VintageTheme.TERRACOTTA, VintageTheme.TERRACOTTA_LIGHT, VintageTheme.INK)
	wb_cancel.pressed.connect(func() -> void:
		workshop_cancel_requested.emit()
	)
	wb_row.add_child(wb_cancel)

	# Hover tooltip card for top-bar Stage / Upcoming Boss preview.
	_boss_preview_tooltip = PanelContainer.new()
	_boss_preview_tooltip.name = "BossPreviewTooltip"
	_boss_preview_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_preview_tooltip.z_index = 60
	_boss_preview_tooltip.visible = false
	_boss_preview_tooltip.custom_minimum_size = Vector2(360, 0)
	$Root.add_child(_boss_preview_tooltip)

	var bp_pad := MarginContainer.new()
	bp_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp_pad.add_theme_constant_override("margin_left", 12)
	bp_pad.add_theme_constant_override("margin_right", 12)
	bp_pad.add_theme_constant_override("margin_top", 10)
	bp_pad.add_theme_constant_override("margin_bottom", 10)
	_boss_preview_tooltip.add_child(bp_pad)

	var bp_vbox := VBoxContainer.new()
	bp_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp_vbox.add_theme_constant_override("separation", 5)
	bp_pad.add_child(bp_vbox)

	var bp_top := HBoxContainer.new()
	bp_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp_top.add_theme_constant_override("separation", 8)
	bp_vbox.add_child(bp_top)

	_boss_preview_swatch = ColorRect.new()
	_boss_preview_swatch.custom_minimum_size = Vector2(14, 14)
	_boss_preview_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_boss_preview_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp_top.add_child(_boss_preview_swatch)
	VintageTheme.outline_swatch(_boss_preview_swatch)

	_boss_preview_header_lbl = Label.new()
	_boss_preview_header_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_preview_header_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_boss_preview_header_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_boss_preview_header_lbl.add_theme_color_override("font_color", Color("#C8B491"))
	bp_top.add_child(_boss_preview_header_lbl)

	_boss_preview_mod_lbl = Label.new()
	_boss_preview_mod_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_preview_mod_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	_boss_preview_mod_lbl.add_theme_color_override("font_color", VintageTheme.BRASS_LIGHT)
	bp_vbox.add_child(_boss_preview_mod_lbl)

	_boss_preview_desc_lbl = Label.new()
	_boss_preview_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_preview_desc_lbl.custom_minimum_size = Vector2(336, 0)
	_boss_preview_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_preview_desc_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_boss_preview_desc_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_boss_preview_desc_lbl.add_theme_color_override("font_color", Color("#F5E7C8"))
	bp_vbox.add_child(_boss_preview_desc_lbl)

	# Keep HUD panels behind modals (ResultOverlay < ShopPanel < SettingsMenu).
	$Root.move_child(_mat_pads_layer, result_overlay.get_index())
	$Root.move_child(_boss_banner, result_overlay.get_index())
	$Root.move_child(_composition_panel, result_overlay.get_index())
	$Root.move_child(_popups_layer, result_overlay.get_index())
	$Root.move_child(_cell_tooltip_panel, result_overlay.get_index())
	$Root.move_child(_boss_preview_tooltip, result_overlay.get_index())
	result_overlay.z_index = 100
	shop_panel.z_index = 120
	settings_menu.z_index = 200
	result_overlay.move_to_front()
	shop_panel.move_to_front()
	settings_menu.move_to_front()


func get_popups_layer() -> Control:
	return _popups_layer


func show_cell_tooltip(info_text: String, screen_pos: Vector2) -> void:
	if _cell_tooltip_panel == null or _cell_tooltip_label == null:
		return
	if info_text.is_empty():
		_cell_tooltip_panel.visible = false
		return
	_cell_tooltip_label.text = info_text
	_cell_tooltip_panel.reset_size()
	_cell_tooltip_panel.visible = true
	var vp_size := get_viewport().get_visible_rect().size
	var tt_size := _cell_tooltip_panel.size
	var px := clampf(screen_pos.x - tt_size.x * 0.5, 10.0, vp_size.x - tt_size.x - 10.0)
	var py := clampf(screen_pos.y - tt_size.y - 18.0, 10.0, vp_size.y - tt_size.y - 10.0)
	_cell_tooltip_panel.position = Vector2(px, py)


func _apply_balatro_styles() -> void:
	var panel_vintage := VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 3, 12, Vector2(4, 5), 1)
	_card_dark_style = VintageTheme.make_style(VintageTheme.PARCHMENT_INNER, VintageTheme.INK, 3, 10, Vector2(2, 3), 1)
	var chips_style := VintageTheme.make_style(VintageTheme.CHIP_PILL_BG, VintageTheme.INK, 3, 8, Vector2(2, 3), 1)
	var mult_style := VintageTheme.make_style(VintageTheme.MULT_PILL_BG, VintageTheme.INK, 3, 8, Vector2(2, 3), 1)
	var overlay_style := VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 3, 16, Vector2(5, 6), 1)

	var top_bar_panel := $Root/TopMargin/TopBarPanel as PanelContainer
	var formula_card := $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard as PanelContainer
	var times_lbl := $Root/TopMargin/TopBarPanel/TopBarPadding/TopRow/FormulaCard/VBox/PillRow/TimesLabel as Label

	top_bar_panel.add_theme_stylebox_override("panel", panel_vintage)
	round_card.add_theme_stylebox_override("panel", _card_dark_style)
	target_card.add_theme_stylebox_override("panel", _card_dark_style)
	score_card.add_theme_stylebox_override("panel", _card_dark_style)
	formula_card.add_theme_stylebox_override("panel", _card_dark_style)
	moves_card.add_theme_stylebox_override("panel", _card_dark_style)
	_coins_card.add_theme_stylebox_override("panel", _card_dark_style)
	chips_pill.add_theme_stylebox_override("panel", chips_style)
	mult_pill.add_theme_stylebox_override("panel", mult_style)
	_sticker_case_panel.add_theme_stylebox_override("panel", panel_vintage)
	_tools_panel.add_theme_stylebox_override("panel", panel_vintage)
	result_overlay.add_theme_stylebox_override("panel", overlay_style)
	result_details.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	result_details.add_theme_font_override("font", VintageTheme.PIXEL)

	# Expressive massive ExtraBold digits without thin outlines for Chips (blue) vs Multipliers (terracotta-orange)
	VintageTheme.style_chip_label(chips_label, false, 0)
	chips_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	chips_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	VintageTheme.style_mult_label(mult_label, false, 0)
	mult_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	mult_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	if times_lbl != null:
		times_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
		times_lbl.add_theme_color_override("font_color", VintageTheme.INK)
	score_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	target_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)

	# 1930s double ink rim & corner brass rivets across major cards/panels
	VintageTheme.attach_cartoon_frame(top_bar_panel, true, true, 5.5)
	VintageTheme.attach_cartoon_frame(_boss_banner, false, true, 3.0)
	VintageTheme.attach_cartoon_frame(_sticker_case_panel, true, true, 4.5)
	VintageTheme.attach_cartoon_frame(_tools_panel, true, true, 4.5)
	VintageTheme.attach_cartoon_frame(result_overlay, true, true, 6.5)
	for mini_card: Control in [round_card, target_card, score_card, formula_card, moves_card, _coins_card]:
		VintageTheme.attach_cartoon_frame(mini_card, true, false, 4.5)

	_style_button(reset_button, VintageTheme.TERRACOTTA, VintageTheme.TERRACOTTA_LIGHT, VintageTheme.INK)
	_style_button(settings_button, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK)
	_style_button(result_action_button, VintageTheme.EMERALD, VintageTheme.EMERALD_LIGHT, VintageTheme.INK)
	_style_button(_secondary_action_button, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK)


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
	show_cell_tooltip("", Vector2.ZERO)
	_on_round_card_unhovered()
	if not settings_menu.visible:
		settings_menu.move_to_front()
		settings_menu.open_menu()
		settings_opened.emit()


func close_settings() -> void:
	if settings_menu.visible:
		settings_menu.close_menu()


func show_dev_feedback(msg: String, is_error: bool = false) -> void:
	settings_menu.show_dev_feedback(msg, is_error)


func is_settings_open() -> bool:
	return settings_menu.visible


func open_shop(run_mgr: RunManager, cube: CubeLogic = null) -> void:
	_last_boss_run = run_mgr
	if cube != null:
		_last_boss_cube = cube
	show_cell_tooltip("", Vector2.ZERO)
	_on_round_card_unhovered()
	hide_round_overlay()
	shop_panel.open_shop(run_mgr, null, _last_boss_cube)


func refresh_shop(run_mgr: RunManager, notice: String = "", cube: CubeLogic = null) -> void:
	_last_boss_run = run_mgr
	if cube != null:
		_last_boss_cube = cube
	shop_panel.refresh_shop(run_mgr, notice, _last_boss_cube)


func reroll_shop(run_mgr: RunManager, cube: CubeLogic = null) -> void:
	_last_boss_run = run_mgr
	if cube != null:
		_last_boss_cube = cube
	shop_panel.reroll_offers(run_mgr, null, _last_boss_cube)


func close_shop() -> void:
	_shop_workshop_pending = false
	if _workshop_banner != null:
		_workshop_banner.visible = false
	shop_panel.close_shop()


func is_shop_open() -> bool:
	return shop_panel.visible or _shop_workshop_pending


func set_shop_hidden_for_workshop_pick(hidden: bool, prompt_text: String = "") -> void:
	_shop_workshop_pending = hidden
	shop_panel.visible = not hidden
	if _workshop_banner != null:
		_workshop_banner.visible = hidden
		if hidden and prompt_text != "":
			_workshop_banner_label.text = prompt_text


func mark_workshop_purchased(tool_id: String) -> void:
	shop_panel.mark_workshop_purchased(tool_id)


func is_workshop_purchased(tool_id: String) -> bool:
	return shop_panel.is_workshop_purchased(tool_id)


func mark_sticker_purchased() -> void:
	shop_panel.mark_sticker_purchased()


func mark_pigment_purchased() -> void:
	shop_panel.mark_pigment_purchased()


func mark_polish_purchased() -> void:
	shop_panel.mark_polish_purchased()


func is_sticker_purchased() -> bool:
	return shop_panel.is_sticker_purchased()


func is_pigment_purchased() -> bool:
	return shop_panel.is_pigment_purchased()


func is_polish_purchased() -> bool:
	return shop_panel.is_polish_purchased()


func is_result_open() -> bool:
	return result_overlay.visible


func _make_style(bg: Color, border: Color, border_w: int, radius: int, shadow: int) -> StyleBoxFlat:
	var offset := Vector2(3, 4) if shadow > 0 else Vector2.ZERO
	var sh_size := 1 if shadow > 0 else 0
	return VintageTheme.make_style(bg, border, border_w, radius, offset, sh_size)


func _style_button(btn: Button, bg: Color, hover: Color, border: Color) -> void:
	VintageTheme.style_button(btn, bg, hover, border)


func _sync_left_column_positions() -> void:
	if not is_inside_tree() or _composition_panel == null:
		return
	var legend_panel := $Root/LegendPanel as PanelContainer
	if legend_panel == null:
		return
	legend_panel.reset_size()
	_composition_panel.reset_size()
	_composition_panel.offset_top = legend_panel.offset_top + legend_panel.size.y + 8.0
	_composition_panel.offset_bottom = _composition_panel.offset_top + _composition_panel.size.y


func _slide_composition_below_legend() -> void:
	var legend_panel := $Root/LegendPanel as PanelContainer
	if _left_column_tween != null:
		_left_column_tween.kill()
	_left_column_tween = create_tween()
	_left_column_tween.tween_property(_composition_panel, "position:y", legend_panel.position.y + legend_panel.size.y + 8.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _update_mat_pads_layout() -> void:
	if _unfold_pad == null or _scramble_pad == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var table_center := Vector2(vp.x * 0.5, vp.y * 0.56)
	var pad_size := Vector2(142.0, 52.0)

	_unfold_pad.size = pad_size
	_unfold_pad.pivot_offset = pad_size * 0.5
	_unfold_pad.rotation = 0.18
	_unfold_pad.position = table_center + Vector2(-134.0, 136.0) - pad_size * 0.5

	_scramble_pad.size = pad_size
	_scramble_pad.pivot_offset = pad_size * 0.5
	_scramble_pad.rotation = -0.18
	_scramble_pad.position = table_center + Vector2(134.0, 136.0) - pad_size * 0.5


func set_unfolded_state(unfolded: bool) -> void:
	if _unfold_pad == null:
		return
	_unfold_pad.set_active_toggle(unfolded)
	boss_avatar_panel.set_mat_needed(unfolded)
	if unfolded:
		_unfold_pad.set_labels("СВЕРНУТЬ", "Пробел")
		_unfold_pad.tooltip_text = "Свернуть обратно в 3D-куб (Пробел)"
	else:
		_unfold_pad.set_labels("РАЗВЕРНУТЬ", "Пробел")
		_unfold_pad.tooltip_text = "Развернуть 2D-развёртку куба (Пробел)"


func set_unfold_pad_key_pressed(pressed_down: bool) -> void:
	if _unfold_pad != null:
		_unfold_pad.set_external_pressed(pressed_down)


func set_unfold_pad_disabled(is_disabled: bool) -> void:
	if _unfold_pad != null:
		_unfold_pad.disabled = is_disabled
		_unfold_pad.mouse_default_cursor_shape = Control.CURSOR_ARROW if is_disabled else Control.CURSOR_POINTING_HAND
		_unfold_pad.queue_redraw()


func pulse_scramble_pad() -> void:
	if _scramble_pad != null and not _scramble_pad.disabled:
		_scramble_pad.play_press_pulse()


func _on_round_card_hovered() -> void:
	if _boss_preview_tooltip == null or _last_boss_run == null:
		return
	var st := _last_boss_run.current_stage
	var disp := _last_boss_run.get_boss_modifier_display(st, _last_boss_cube)
	var b_col: Color = disp["boss_color"]
	var active_str := "АКТИВНЫЙ БОСС" if _last_boss_run.is_boss_level() else "ПРЕДСТОЯЩИЙ БОСС"
	_boss_preview_swatch.color = b_col
	_boss_preview_header_lbl.text = "%s ЭТАПА %d: %s" % [active_str, st, String(disp["boss_name"])]
	if bool(disp.get("has_modifier", false)):
		var tier := int(disp.get("tier", 1))
		var tier_col := VintageTheme.BRASS_LIGHT if tier == 1 else Color("#F06D5D")
		_boss_preview_mod_lbl.text = "%s %s  [%s]" % [
			String(disp["icon"]),
			String(disp["name"]),
			String(disp["tier_label"]),
		]
		_boss_preview_mod_lbl.add_theme_color_override("font_color", tier_col)
		_boss_preview_tooltip.add_theme_stylebox_override("panel", VintageTheme.make_style(Color(0.15, 0.11, 0.08, 0.98), tier_col, 2, 10, Vector2(3, 4), 1))
	else:
		_boss_preview_mod_lbl.text = "%s %s" % [String(disp["icon"]), String(disp["name"])]
		_boss_preview_mod_lbl.add_theme_color_override("font_color", b_col.lerp(Color("#FFF5DD"), 0.35))
		_boss_preview_tooltip.add_theme_stylebox_override("panel", VintageTheme.make_style(Color(0.15, 0.11, 0.08, 0.98), b_col, 2, 10, Vector2(3, 4), 1))

	_boss_preview_desc_lbl.text = String(disp["desc"])
	_boss_preview_tooltip.reset_size()
	_boss_preview_tooltip.position = Vector2(maxf(16.0, round_card.global_position.x), 104.0)
	_boss_preview_tooltip.visible = true


func _on_round_card_unhovered() -> void:
	if _boss_preview_tooltip != null:
		_boss_preview_tooltip.visible = false


func update_run_stats(run_mgr: RunManager, score: int, target: int, moves_left: int, max_moves: int, cube: CubeLogic = null) -> void:
	_last_boss_run = run_mgr
	if cube != null:
		_last_boss_cube = cube
	round_caption.text = "%s ⓘ" % run_mgr.get_stage_header_text()
	round_label.text = run_mgr.get_hud_level_text()
	target_label.text = str(target)
	_show_score(score)
	moves_label.text = "%d / %d" % [moves_left, max_moves]
	_coins_label.text = str(run_mgr.coins)
	_stage_path.show_level(run_mgr.current_level_in_stage, run_mgr.get_boss_info()["color"])
	_target_bar.set_boss_level(run_mgr.is_boss_level())
	_move_stones.show_moves(moves_left, max_moves)

	if run_mgr.is_endless_mode:
		round_caption.add_theme_color_override("font_color", VintageTheme.INK_PLUM)
	else:
		round_caption.add_theme_color_override("font_color", VintageTheme.INK_MUTED)

	var pair_rule := $Root/LegendPanel/Pad/List/PairRule as RichTextLabel
	var pairs_off := run_mgr.is_perfectionism_active()
	pair_rule.clear()
	_add_icon_line(
		pair_rule,
		ComboIcons.for_type("pair"),
		ComboIcons.SIZE_BODY,
		"Пара (2): [color=#9E2A1C][b]0 (Перфекц.)[/b][/color]" if pairs_off else "Пара (2): %s × %s" % [_fmt_chip_bb("5"), _fmt_mult_bb("1")],
		Color(1, 1, 1, 0.45) if pairs_off else Color.WHITE
	)

	boss_avatar_panel.update_from_run(run_mgr, score, target, _last_boss_cube, moves_left)
	_posters.show_run(run_mgr)
	combo_log_panel.reset_size.call_deferred()
	if run_mgr.is_boss_level():
		var boss := run_mgr.get_boss_info(run_mgr.current_stage, _last_boss_cube)
		var disp := run_mgr.get_boss_modifier_display(run_mgr.current_stage, _last_boss_cube)
		var boss_col: Color = boss["color"]
		var card_bg := boss_col.lerp(VintageTheme.PARCHMENT, 0.78)
		round_card.add_theme_stylebox_override("panel", VintageTheme.make_style(card_bg, VintageTheme.INK, 2, 10, Vector2(2, 2), 1))
		round_label.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)

		var banner_bg := boss_col.lerp(VintageTheme.CHOCOLATE, 0.80)
		var banner_text_col := boss_col.lerp(Color("#FFF5DD"), 0.55)
		var is_entrance := not _boss_banner.visible
		_boss_banner.visible = true
		_boss_banner.add_theme_stylebox_override("panel", VintageTheme.make_style(banner_bg, boss_col.lerp(VintageTheme.BRASS, 0.35), 2, 10, Vector2(3, 4), 1))
		_boss_swatch.color = boss_col
		var b_name := String(boss["name"])
		if bool(disp.get("has_modifier", false)):
			_boss_banner_label.text = "%s БОСС ЭТАПА %d (%s)  •  %s: %s" % [
				String(disp["icon"]),
				run_mgr.current_stage,
				b_name,
				String(disp["name"]),
				String(disp["desc"]),
			]
		else:
			_boss_banner_label.text = "%s БОСС ЭТАПА %d: %s  •  %s" % [
				String(disp["icon"]),
				run_mgr.current_stage,
				b_name,
				String(disp["desc"]),
			]
		_boss_banner_label.add_theme_color_override("font_color", banner_text_col)
		_boss_banner.reset_size()
		_boss_banner.offset_left = -_boss_banner.size.x * 0.5
		_boss_banner.offset_right = _boss_banner.size.x * 0.5
		if is_entrance:
			_play_banner_entrance()
	else:
		round_card.add_theme_stylebox_override("panel", _card_dark_style)
		round_label.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
		_boss_banner.visible = false

	if _boss_preview_tooltip != null and _boss_preview_tooltip.visible:
		_on_round_card_hovered()

	_set_moves_heartbeat(moves_left == 1 and score < target)
	if moves_left <= 1:
		moves_label.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
	elif moves_left <= 2:
		moves_label.add_theme_color_override("font_color", Color("#A85500"))
	else:
		moves_label.add_theme_color_override("font_color", VintageTheme.INK_COBALTSLATE)

	if target > 0 and score >= target:
		set_score_threshold_state(true, false)
	else:
		set_score_threshold_state(false, false)


func _show_score(score: int) -> void:
	score_label.text = str(score)
	_target_bar.show_progress(score, int(target_label.text))


## Quiet details under the numbers of the top bar.
func _add_top_bar_details() -> void:
	for card: Control in [round_label, score_label, moves_label]:
		(card.get_parent() as VBoxContainer).add_theme_constant_override("separation", -1)
	var padding := $Root/TopMargin/TopBarPanel/TopBarPadding as MarginContainer
	padding.add_theme_constant_override("margin_top", 8)
	padding.add_theme_constant_override("margin_bottom", 8)
	_stage_path = HudDetails.StagePath.new()
	round_label.get_parent().add_child(_stage_path)
	_target_bar = HudDetails.TargetBar.new()
	score_label.get_parent().add_child(_target_bar)
	_move_stones = HudDetails.MoveStones.new()
	moves_label.get_parent().add_child(_move_stones)
	_turn_clock = HudDetails.TurnClock.new()
	_turn_clock.position = Vector2(362, 172)
	$Root.add_child(_turn_clock)
	$Root.move_child(_turn_clock, result_overlay.get_index())


## The pocket watch on the mat: seconds left for the move.
func show_turn_clock(is_shown: bool, left: float, total: float) -> void:
	_turn_clock.visible = is_shown
	if is_shown:
		_turn_clock.show_time(left, total)


func _play_banner_entrance() -> void:
	_boss_banner.pivot_offset = _boss_banner.size * 0.5
	_boss_banner.scale = Vector2(0.4, 1.3)
	_boss_banner.rotation = 0.05
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_boss_banner, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_boss_banner, "rotation", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The last move makes the counter beat like a heart until it is spent.
func _set_moves_heartbeat(active: bool) -> void:
	if active == (_heartbeat_tween != null):
		return
	if not active:
		_heartbeat_tween.kill()
		_heartbeat_tween = null
		moves_card.scale = Vector2.ONE
		return
	moves_card.pivot_offset = moves_card.size * 0.5
	_heartbeat_tween = create_tween().set_loops()
	_heartbeat_tween.tween_property(moves_card, "scale", Vector2(1.07, 1.07), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_heartbeat_tween.tween_property(moves_card, "scale", Vector2.ONE, 0.16)
	_heartbeat_tween.tween_property(moves_card, "scale", Vector2(1.04, 1.04), 0.10)
	_heartbeat_tween.tween_property(moves_card, "scale", Vector2.ONE, 0.18)
	_heartbeat_tween.tween_interval(0.55)


func show_boss_phase_transition(new_phase: int, run_mgr: RunManager, cube: CubeLogic = null) -> void:
	if _boss_banner != null and _boss_banner.visible:
		_punch_node(_boss_banner, 1.12)
	var ph_text := RunManager.FINAL_BOSS_NAME
	if run_mgr != null:
		ph_text = "%s → %s!" % [RunManager.FINAL_BOSS_NAME, run_mgr.get_final_boss_phase_label(new_phase)]
	combo_banner.text = "👑 %s" % ph_text
	combo_banner.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
	_punch_node(combo_banner, 1.16)
	if _last_boss_run != null:
		update_run_stats(_last_boss_run, int(score_label.text), int(target_label.text), _get_moves_left_cached(run_mgr), run_mgr.get_level_max_moves(), cube)


func _get_moves_left_cached(run_mgr: RunManager) -> int:
	var txt := moves_label.text.split("/")[0].strip_edges()
	return int(txt) if txt.is_valid_int() else (run_mgr.get_level_max_moves() if run_mgr != null else 5)


func update_stats(round_num: int, score: int, target: int, moves_left: int, max_moves: int) -> void:
	round_caption.text = "ЭТАП %d / 7" % round_num
	round_label.text = "Раунд %d" % round_num
	target_label.text = str(target)
	_show_score(score)
	moves_label.text = "%d / %d" % [moves_left, max_moves]


func update_live_formula(chips: int, mult: float, banner_text: String = "") -> void:
	var chips_changed := (chips != _last_formula_chips)
	var mult_changed := (absf(mult - _last_formula_mult) > 0.01)
	chips_label.text = str(chips)
	mult_label.text = Scorer.format_mult(mult)
	_last_formula_chips = chips
	_last_formula_mult = mult
	if chips_changed and chips_pill != null:
		_punch_node(chips_pill, 1.18)
	if mult_changed and mult_pill != null:
		_punch_node(mult_pill, 1.18)
	if banner_text != "":
		combo_banner.text = banner_text
		combo_banner.add_theme_color_override("font_color", VintageTheme.INK_TEAL)
		_punch_node(combo_banner, 1.07)


func set_score_roll_skip(val: bool) -> void:
	_score_roll_skip = val


func skip_score_roll_animation() -> void:
	_score_roll_skip = true


func set_displayed_coins(amount: int) -> void:
	if _coin_roll_tween != null and _coin_roll_tween.is_valid():
		_coin_roll_tween.kill()
	if _coins_label != null:
		_coins_label.text = str(amount)


func stop_score_animations() -> void:
	_score_roll_skip = true
	if _score_roll_tween != null and _score_roll_tween.is_valid():
		_score_roll_tween.kill()
		_score_roll_tween = null
	_receipt_epoch += 1
	_receipt_animating = false
	_receipt_skip = true
	if _coin_roll_tween != null and _coin_roll_tween.is_valid():
		_coin_roll_tween.kill()
		_coin_roll_tween = null
	reset_score_threshold_glow()


func reset_score_threshold_glow() -> void:
	set_score_threshold_state(false, false)


func set_score_threshold_state(reached: bool, do_punch: bool = false) -> void:
	if score_card == null or score_label == null:
		return
	if not reached:
		_score_threshold_reached = false
		if _score_glow_tween != null and _score_glow_tween.is_valid():
			_score_glow_tween.kill()
			_score_glow_tween = null
		if _card_dark_style != null:
			score_card.add_theme_stylebox_override("panel", _card_dark_style)
		score_card.scale = Vector2.ONE
		score_label.add_theme_color_override("font_color", Color("#155E63"))
		score_label.remove_theme_color_override("font_outline_color")
		score_label.remove_theme_color_override("font_shadow_color")
		score_label.remove_theme_constant_override("outline_size")
		score_label.remove_theme_constant_override("shadow_offset_x")
		score_label.remove_theme_constant_override("shadow_offset_y")
		return

	var newly_crossed := (not _score_threshold_reached)
	_score_threshold_reached = true
	if _score_glow_style == null:
		_score_glow_style = StyleBoxFlat.new()
		_score_glow_style.bg_color = Color("#EBF1D0")
		_score_glow_style.border_color = VintageTheme.BRASS_LIGHT
		_score_glow_style.set_border_width_all(3)
		_score_glow_style.set_corner_radius_all(10)
		_score_glow_style.shadow_color = Color("#2ED573", 0.58)
		_score_glow_style.shadow_size = 7
		_score_glow_style.shadow_offset = Vector2.ZERO
	score_card.add_theme_stylebox_override("panel", _score_glow_style)

	score_label.add_theme_color_override("font_color", Color("#13663B"))
	score_label.add_theme_color_override("font_outline_color", Color("#F8E18C"))
	score_label.add_theme_constant_override("outline_size", 3)
	score_label.add_theme_color_override("font_shadow_color", Color("#D8A23B", 0.75))
	score_label.add_theme_constant_override("shadow_offset_x", 0)
	score_label.add_theme_constant_override("shadow_offset_y", 1)

	if _score_glow_tween == null or not _score_glow_tween.is_valid():
		_score_glow_tween = create_tween()
		_score_glow_tween.set_loops()
		_score_glow_tween.tween_method(func(t: float) -> void:
			if _score_glow_style == null:
				return
			_score_glow_style.bg_color = Color("#E8EFC8").lerp(Color("#F3ECC2"), t)
			_score_glow_style.border_color = VintageTheme.EMERALD_LIGHT.lerp(Color("#F4CE5C"), t)
			_score_glow_style.shadow_color = Color("#2ED573", 0.45).lerp(Color("#F7D774", 0.78), t)
			_score_glow_style.shadow_size = roundi(lerpf(5.0, 9.0, t))
			score_card.queue_redraw()
		, 0.0, 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_score_glow_tween.tween_method(func(t: float) -> void:
			if _score_glow_style == null:
				return
			_score_glow_style.bg_color = Color("#F3ECC2").lerp(Color("#E8EFC8"), t)
			_score_glow_style.border_color = Color("#F4CE5C").lerp(VintageTheme.EMERALD_LIGHT, t)
			_score_glow_style.shadow_color = Color("#F7D774", 0.78).lerp(Color("#2ED573", 0.45), t)
			_score_glow_style.shadow_size = roundi(lerpf(9.0, 5.0, t))
			score_card.queue_redraw()
		, 0.0, 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if do_punch or newly_crossed:
		_punch_node(score_card, 1.22)
		_punch_node(score_label, 1.18)


func animate_score_roll(from_score: int, to_score: int, target: int) -> void:
	if _score_roll_tween != null and _score_roll_tween.is_valid():
		_score_roll_tween.kill()
		_score_roll_tween = null

	if boss_avatar_panel.visible:
		boss_avatar_panel.set_score(to_score, target)

	if to_score <= from_score or _score_roll_skip:
		_show_score(to_score)
		if target > 0 and to_score >= target:
			set_score_threshold_state(true, from_score < target)
		return

	var duration := clampf(0.30 + float(to_score - from_score) * 0.0010, 0.34, 0.54)
	var state := {"done": false}
	_score_roll_tween = create_tween()
	_score_roll_tween.tween_method(func(val: float) -> void:
		var cur := mini(to_score, maxi(from_score, roundi(val)))
		_show_score(cur)
		if target > 0 and cur >= target and not _score_threshold_reached:
			set_score_threshold_state(true, true)
	, float(from_score), float(to_score), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_score_roll_tween.tween_callback(func() -> void:
		state["done"] = true
	)

	var tree := get_tree()
	while not bool(state["done"]) and is_inside_tree():
		if _score_roll_skip:
			if _score_roll_tween != null and _score_roll_tween.is_valid():
				_score_roll_tween.kill()
			break
		await tree.process_frame

	_score_roll_tween = null
	_show_score(to_score)
	if target > 0 and to_score >= target:
		set_score_threshold_state(true, from_score < target and not _score_threshold_reached)
	else:
		_punch_node(score_label, 1.14)


func update_scramble_button(run_mgr: RunManager, locked_by_state: bool = false) -> void:
	if _scramble_pad == null or run_mgr == null:
		return
	var emp_blocked := run_mgr.is_scramble_disabled_by_boss()
	if emp_blocked:
		_scramble_pad.set_labels("ПЕРЕМЕШАТЬ", "ЭМИ: закрыто")
		_scramble_pad.tooltip_text = "Заблокировано модификатором «ЭМИ-помехи»"
	else:
		_scramble_pad.set_labels("ПЕРЕМЕШАТЬ", "%d/%d • R" % [run_mgr.current_scrambles, run_mgr.max_scrambles])
		_scramble_pad.tooltip_text = "Перемешать куб без траты хода (клавиша R)"
	var can_use := run_mgr.can_scramble() and not locked_by_state
	_scramble_pad.disabled = not can_use
	_scramble_pad.set_emp_blocked(emp_blocked)
	_scramble_pad.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_use else Control.CURSOR_ARROW
	_scramble_pad.queue_redraw()


func show_scramble_preview(eval_result: Dictionary, run_mgr: RunManager) -> void:
	var chips: int = eval_result["total_chips"]
	var mult: float = float(eval_result["total_mult"])
	var mult_str := Scorer.format_mult(mult)
	var potential: int = eval_result["total_score"]

	chips_label.text = str(chips)
	mult_label.text = mult_str
	combo_banner.text = "Потенциал: %d (%d/%d)" % [potential, run_mgr.current_scrambles, run_mgr.max_scrambles]
	combo_banner.add_theme_color_override("font_color", VintageTheme.INK_COBALTSLATE)
	_show_combo_log(eval_result)
	_punch_node(combo_banner)


func show_turn_result(eval_result: Dictionary, animate_score_label: bool = true) -> void:
	var chips: int = eval_result["total_chips"]
	var mult: float = float(eval_result["total_mult"])
	var mult_str := Scorer.format_mult(mult)
	var gained: int = eval_result["total_score"]

	var chips_changed := (chips != _last_formula_chips)
	var mult_changed := (absf(mult - _last_formula_mult) > 0.01)
	chips_label.text = str(chips)
	mult_label.text = mult_str
	_last_formula_chips = chips
	_last_formula_mult = mult

	combo_banner.text = "+%d ОЧКОВ (%d × %s)" % [gained, chips, mult_str]
	combo_banner.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	_show_combo_log(eval_result)

	if chips_changed and chips_pill != null:
		_punch_node(chips_pill, 1.18)
	if mult_changed and mult_pill != null:
		_punch_node(mult_pill, 1.18)
	if animate_score_label:
		_punch_node(score_label)
	_punch_node(combo_banner, 1.12)


func _fmt_chip_bb(val_text: String) -> String:
	return "[color=%s][b]%s[/b][/color]" % [VintageTheme.CHIP_BLUE_HEX, val_text]


func _fmt_mult_bb(val_text: String) -> String:
	return "[color=%s][b]%s[/b][/color]" % [VintageTheme.MULT_WINE_HEX, val_text]


## Appends "icon text" to a label. The icon is centred on the line.
func _add_icon_line(lbl: RichTextLabel, icon: Texture2D, icon_size: int, bbcode: String, tint: Color = Color.WHITE) -> void:
	lbl.add_image(icon, icon_size, icon_size, tint, INLINE_ALIGNMENT_CENTER)
	lbl.append_text("[font_size=%d] [/font_size]" % VintageTheme.SIZE_SMALL + bbcode)


func _show_combo_log(eval_result: Dictionary) -> void:
	var lines := _format_combo_log(eval_result)
	_posters.make_room_for(lines.size())
	combo_log_label.clear()
	for i in range(lines.size()):
		if i > 0:
			combo_log_label.newline()
		if lines[i].has("icon"):
			_add_icon_line(combo_log_label, lines[i]["icon"], lines[i].get("size", ComboIcons.SIZE_SMALL), lines[i]["text"])
		else:
			combo_log_label.append_text(lines[i]["text"])


## Lines of the "ПОСЛЕДНИЙ ХОД" card: {text, icon?, size?}.
func _format_combo_log(eval_result: Dictionary) -> Array[Dictionary]:
	var major_list: Array = eval_result.get("major_patterns", [])
	var pair_list: Array = eval_result.get("pair_patterns", [])
	var single_list: Array = eval_result.get("single_cells", [])

	var lines: Array[Dictionary] = []
	for p in major_list:
		lines.append({"icon": ComboIcons.for_pattern(p), "text": "[b]%s[/b] (%s) %s×%s" % [
			p.get("base_label", p["label"]), # extra cells are shown by the icon
			p["face_name"],
			_fmt_chip_bb("+%d" % int(p["chips"])),
			_fmt_mult_bb("+%s" % Scorer.format_mult(float(p["mult"]))),
		]})
	if not pair_list.is_empty():
		var pair_chips := 0
		var pair_mult := 0.0
		for p in pair_list:
			pair_chips += int(p["chips"])
			pair_mult += float(p.get("mult", 0.0))
		if pair_mult > 0.01:
			lines.append({"icon": ComboIcons.for_type("pair"), "text": "[b]Пары ×%d[/b]: %s×%s" % [
				pair_list.size(),
				_fmt_chip_bb("+%d" % pair_chips),
				_fmt_mult_bb("+%s" % Scorer.format_mult(pair_mult)),
			]})
		else:
			lines.append({"icon": ComboIcons.for_type("pair"), "text": "[b]Пары ×%d[/b]: %s×%s" % [
				pair_list.size(),
				_fmt_chip_bb("+%d" % pair_chips),
				_fmt_mult_bb("1"),
			]})
	if not single_list.is_empty():
		var single_chips := single_list.size() * Scorer.SINGLE_CHIPS
		lines.append({"icon": ComboIcons.for_type("single"), "text": "[b]Одиночные ×%d[/b]: %s×%s" % [
			single_list.size(),
			_fmt_chip_bb("+%d" % single_chips),
			_fmt_mult_bb("1"),
		]})

	var sticker_bonuses: Array = eval_result.get("sticker_bonuses", [])
	for sb in sticker_bonuses:
		var sid := String(sb.get("id", ""))
		var col_hex: String = {StickerManager.ID_ROOK: "#1A5276", StickerManager.ID_BISHOP: "#17633B"}.get(sid, "#8A5000")
		var mult_val := float(sb.get("mult", 0.0))
		lines.append({"icon": ItemIcons.texture(sid), "size": 16, "text": "[color=%s][b]%s[/b][/color] (%s): %s%s" % [
			col_hex,
			sb["label"],
			sb["face_name"],
			_fmt_chip_bb("+%d" % int(sb["chips"])),
			"×" + _fmt_mult_bb("+%s" % Scorer.format_mult(mult_val)) if mult_val > 0.01 else "",
		]})

	if eval_result.has("boss_note"):
		lines.append({"text": "[color=#9E2A1C][b]%s[/b][/color]" % eval_result["boss_note"]})
	var debuffed_cnt: int = int(eval_result.get("debuffed_count", 0))
	if lines.is_empty():
		lines.append({"text": "[color=#5D422A]Нет собранных комбинаций (0 очков)[/color]"})
	if debuffed_cnt > 0:
		lines.append({"text": "[color=#9E2A1C]Отключено клеток: %d[/color]" % debuffed_cnt})
	var combo_cells: int = int(eval_result.get("covered_cell_count", 0)) - single_list.size()
	lines.append({"text": "[color=#5D422A]В комбинациях: %d / 27[/color]" % combo_cells})
	return lines


func update_sticker_case(case_items: Array[Dictionary], selected_slot: int) -> void:
	_selected_case_idx = selected_slot
	for i in range(_case_slot_buttons.size()):
		var btn := _case_slot_buttons[i]
		var vis := _case_slot_visuals[i]
		if i < case_items.size():
			var item: Dictionary = case_items[i]
			var sid := String(item.get("id", ""))
			var def := StickerManager.get_sticker_def(sid)
			var rarity_meta := StickerManager.get_sticker_rarity_meta(sid)
			var r_label := String(rarity_meta.get("label", "Обычная"))
			var r_border: Color = rarity_meta["border"]
			var dur_txt := "Постоянная" if StickerManager.is_sticker_permanent(item) else ("Осталось ходов: %d" % int(item.get("timer", 0)))
			var sell_price := StickerManager.get_sticker_sell_price(item)
			var sell_extra := " + 1 «Перемешать»" if sid == StickerManager.ID_MASOCHIST else ""
			var is_sel := (i == selected_slot)
			btn.disabled = false
			btn.tooltip_text = "%s [%s] • %s\n%s\nПродажа из Кейса: %d мон.%s\nНажмите ЛКМ для прицеливания или продажи" % [
				String(item.get("name", "Наклейка")),
				r_label,
				dur_txt,
				String(def.get("short_desc", "")),
				sell_price,
				sell_extra,
			]
			vis.configure(item, is_sel)
			if is_sel:
				_style_button(btn, Color("#5E4114"), Color("#78541A"), VintageTheme.BRASS_LIGHT)
			else:
				_style_button(btn, VintageTheme.PARCHMENT_SLOT, Color("#3E2D20"), r_border.lerp(VintageTheme.INK, 0.25))
		else:
			btn.disabled = true
			btn.tooltip_text = "Пустой слот кейса"
			vis.configure({}, false)
			var empty_sb := VintageTheme.make_style(VintageTheme.PARCHMENT_DEEP, VintageTheme.INK, 2, 8, Vector2(1, 2), 1)
			btn.add_theme_stylebox_override("disabled", empty_sb)
			btn.add_theme_stylebox_override("normal", empty_sb)

	if _case_sell_bar != null:
		if selected_slot >= 0 and selected_slot < case_items.size():
			var sel_item: Dictionary = case_items[selected_slot]
			var sel_sid := String(sel_item.get("id", ""))
			var sel_price := StickerManager.get_sticker_sell_price(sel_item)
			var extra_str := " и +1 Пер." if sel_sid == StickerManager.ID_MASOCHIST else ""
			_case_sell_button.icon = ItemIcons.texture(sel_sid)
			_case_sell_button.text = "Продать «%s» (+%d мон.%s)" % [
				String(sel_item.get("name", "Наклейка")),
				sel_price,
				extra_str,
			]
			_case_sell_bar.visible = true
		else:
			_case_sell_bar.visible = false


func update_tool_slots(tool_items: Array[Dictionary], active_slot: int, locked_by_state: bool = false) -> void:
	for i in range(_tool_slot_buttons.size()):
		var btn := _tool_slot_buttons[i]
		var vis := _tool_slot_visuals[i]
		if i < tool_items.size():
			var item: Dictionary = tool_items[i]
			var tid := String(item.get("id", ""))
			var is_sel := (i == active_slot)
			btn.disabled = locked_by_state and not is_sel
			if tid == RunManager.WORKSHOP_TWEEZERS:
				btn.tooltip_text = "Магнитный пинцет\nМеняет местами 2 соседние клетки на одной грани (цвет, наклейки, +бонус Бомбы) без траты хода.\nНажмите ЛКМ для применения."
			else:
				btn.tooltip_text = "Скребок\nСнимает/продаёт наклейку с куба за 50% (сохраняя цвет) или соскребает цвет в чёрный квадрат.\nНажмите ЛКМ для применения."
			vis.configure(item, is_sel)
			if is_sel:
				var sel_bg := Color("#164663") if tid == RunManager.WORKSHOP_TWEEZERS else Color("#5E4114")
				var sel_hov := Color("#1E5D82") if tid == RunManager.WORKSHOP_TWEEZERS else Color("#78541A")
				_style_button(btn, sel_bg, sel_hov, VintageTheme.BRASS_LIGHT)
			else:
				_style_button(btn, VintageTheme.PARCHMENT_SLOT, Color("#3E2D20"), VintageTheme.INK)
		else:
			btn.disabled = true
			btn.tooltip_text = "Пустой слот инструментов"
			vis.configure({}, false)
			var empty_sb := VintageTheme.make_style(VintageTheme.PARCHMENT_DEEP, VintageTheme.INK, 2, 8, Vector2(1, 2), 1)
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

		var is_deb := (run_mgr != null and run_mgr.is_cell_debuffed(cid))
		count_lbl.text = ("×%d ✕" % cnt) if is_deb else ("×%d" % cnt)
		count_lbl.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON if is_deb else VintageTheme.INK_DEEP)
		var debuff_name := "ВЫПИТ" if run_mgr != null and run_mgr.has_active_boss_modifier(RunManager.MOD_DRAIN) else "ВЫЦВЕЛ"
		color_lbl.text = debuff_name if is_deb else ("Цв. %d" % c_lvl)
		face_lbl.text = "Стор. %d" % f_lvl
		color_lbl.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON if is_deb else (VintageTheme.INK_EMERALD if c_lvl > 1 else VintageTheme.INK_MUTED))
		face_lbl.add_theme_color_override("font_color", VintageTheme.INK_GOLD if f_lvl > 1 else VintageTheme.INK_MUTED)
		t["color_lvl"] = c_lvl
		t["face_lvl"] = f_lvl
		t["debuffed"] = is_deb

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
		_comp_detail_label.add_theme_color_override("font_color", VintageTheme.INK_DEEP)
	color_tile_hovered.emit(color_id)


func _on_comp_tile_unhovered(color_id: int) -> void:
	if _hovered_comp_color != color_id:
		return
	_hovered_comp_color = -1
	_refresh_comp_tile_style(color_id)
	if _comp_detail_label != null:
		_comp_detail_label.text = "Наведите на цвет для деталей"
		_comp_detail_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	color_tile_hovered.emit(-1)


func _refresh_comp_tile_style(color_id: int) -> void:
	if not _comp_tiles.has(color_id):
		return
	var t: Dictionary = _comp_tiles[color_id]
	var tile: PanelContainer = t["panel"]
	var c_lvl: int = int(t.get("color_lvl", 1))
	var f_lvl: int = int(t.get("face_lvl", 1))
	var is_deb := bool(t.get("debuffed", false))
	var upgraded := (c_lvl > 1 or f_lvl > 1)
	var hovered := (_hovered_comp_color == color_id)

	var bg := Color("#FAF1DC") if hovered else (Color("#EAD0C8") if is_deb else (Color("#EFE0BA") if upgraded else VintageTheme.PARCHMENT_INNER))
	var border := VintageTheme.INK_GOLD if hovered else (VintageTheme.INK_CRIMSON if is_deb else (VintageTheme.INK_GOLD if upgraded else VintageTheme.INK))
	var border_w := 3 if hovered else 2
	tile.add_theme_stylebox_override("panel", VintageTheme.make_style(bg, border, border_w, 8, Vector2(2, 2), 1))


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


func set_aim_preview_text(
	active: bool,
	face: int = -1,
	cell_idx: int = -1,
	cube: CubeLogic = null,
	sticker_item: Dictionary = {},
	run_mgr: RunManager = null
) -> void:
	if not active:
		return
	var sid := String(sticker_item.get("id", StickerManager.ID_LIGHTNING))
	var s_name := String(sticker_item.get("name", "Наклейка"))
	if face < 0 or cell_idx < 0:
		combo_banner.text = "Прицел («%s»): выберите клетку" % s_name
		combo_banner.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
		return

	var face_name := str(CubeLogic.FACE_NAMES.get(face, "Грань"))
	var preview := StickerManager.get_aim_preview_info(sid, face, cell_idx, cube, run_mgr)
	var chips: int = int(preview.get("chips", 0))
	var mult: float = float(preview.get("mult", 0.0))

	match sid:
		StickerManager.ID_ROOK:
			combo_banner.text = "%s • %s (+%d) • ЛКМ" % [s_name, face_name, chips]
			combo_banner.add_theme_color_override("font_color", VintageTheme.INK_COBALTSLATE)
		StickerManager.ID_BISHOP:
			combo_banner.text = "%s • %s (+%d) • ЛКМ" % [s_name, face_name, chips]
			combo_banner.add_theme_color_override("font_color", VintageTheme.INK_EMERALD)
		StickerManager.ID_PRISM:
			combo_banner.text = "%s • %s (%d х.) • ЛКМ" % [s_name, face_name, int(sticker_item.get("timer", 10))]
			combo_banner.add_theme_color_override("font_color", VintageTheme.INK_PLUM)
		StickerManager.ID_MASOCHIST:
			combo_banner.text = "%s • %s (при потере +1 ход, +1 Пер.) • ЛКМ" % [s_name, face_name]
			combo_banner.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
		StickerManager.ID_DOUBLET:
			combo_banner.text = "%s • %s (+%d, +%s×) • ЛКМ" % [s_name, face_name, chips, Scorer.format_mult(mult)]
			combo_banner.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
		StickerManager.ID_BOMB:
			var bomb_targets: Array = preview.get("risk_targets", [])
			var bomb_risk := 0
			if cube != null:
				for bt in bomb_targets:
					if cube.has_cell_sticker(int(bt["face"]), int(bt["index"])):
						bomb_risk += 1
			if bomb_risk > 0:
				combo_banner.text = "%s • Срыв: %d!" % [face_name, bomb_risk]
				combo_banner.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
			else:
				combo_banner.text = "%s (5 кл., +5) • ЛКМ" % face_name
				combo_banner.add_theme_color_override("font_color", Color("#9C4500"))
		_:
			var risk_targets: Array = preview.get("risk_targets", [])
			var risk_count := 0
			if cube != null:
				for t in risk_targets:
					if cube.has_cell_sticker(int(t["face"]), int(t["index"])):
						risk_count += 1
			if risk_count > 0:
				combo_banner.text = "%s (+%d, +%s×) • Срыв: %d!" % [face_name, chips, Scorer.format_mult(mult), risk_count]
				combo_banner.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
			else:
				combo_banner.text = "%s (+%d, +%s×) • ЛКМ" % [face_name, chips, Scorer.format_mult(mult)]
				combo_banner.add_theme_color_override("font_color", VintageTheme.INK_GOLD)


func show_status_notice(message: String, is_warning: bool = false) -> void:
	combo_banner.text = message
	combo_banner.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON if is_warning else VintageTheme.INK_EMERALD)
	_punch_node(combo_banner)


func clear_turn_result() -> void:
	_last_formula_chips = 0
	_last_formula_mult = 1.0
	chips_label.text = "0"
	mult_label.text = "1"
	if chips_pill != null:
		chips_pill.scale = Vector2.ONE
	if mult_pill != null:
		mult_pill.scale = Vector2.ONE
	combo_banner.text = "Свайпните слой на кубе"
	combo_banner.add_theme_color_override("font_color", VintageTheme.INK_DEEP)
	_posters.make_room_for(4)
	combo_log_label.clear()
	combo_log_label.append_text("[color=#3A2513]• Свайп ЛКМ — поворот слоя\n• ПКМ / Esc — отмена свайпа\n• ПКМ / WASD — вращение куба\n• Замок / 2× клик — блок грани[/color]")


func _build_receipt_panel() -> void:
	var semi_font := VintageTheme.PIXEL
	var bold_font := VintageTheme.PIXEL_BOLD

	_receipt_panel = PanelContainer.new()
	_receipt_panel.name = "RewardReceiptPanel"
	_receipt_panel.custom_minimum_size = Vector2(454, 0)
	_receipt_panel.add_theme_stylebox_override("panel", VintageTheme.make_style(Color("#FAF0D7"), VintageTheme.INK, 2, 10, Vector2(2, 3), 1))
	result_vbox.add_child(_receipt_panel)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 12)
	_receipt_panel.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	pad.add_child(vbox)

	_receipt_subtitle_lbl = Label.new()
	_receipt_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_receipt_subtitle_lbl.add_theme_font_override("font", bold_font)
	_receipt_subtitle_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	_receipt_subtitle_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	vbox.add_child(_receipt_subtitle_lbl)

	var top_rule := ColorRect.new()
	top_rule.custom_minimum_size = Vector2(0, 1)
	top_rule.color = Color(VintageTheme.INK, 0.35)
	vbox.add_child(top_rule)

	var r_base := _create_receipt_row("Победа на уровне", false)
	_receipt_row_base = r_base["row"]
	_receipt_base_name_lbl = r_base["name_lbl"]
	_receipt_base_val_lbl = r_base["val_lbl"]
	vbox.add_child(_receipt_row_base)

	var r_moves := _create_receipt_row("Непотраченные прокруты (осталось 0)", false)
	_receipt_row_moves = r_moves["row"]
	_receipt_moves_name_lbl = r_moves["name_lbl"]
	_receipt_moves_val_lbl = r_moves["val_lbl"]
	vbox.add_child(_receipt_row_moves)

	var r_int := _create_receipt_row("Процент на капитал (банк)", false)
	_receipt_row_interest = r_int["row"]
	_receipt_interest_val_lbl = r_int["val_lbl"]
	vbox.add_child(_receipt_row_interest)

	_receipt_divider = ColorRect.new()
	_receipt_divider.custom_minimum_size = Vector2(0, 2)
	_receipt_divider.color = VintageTheme.INK
	vbox.add_child(_receipt_divider)

	var r_total := _create_receipt_row("ИТОГО ЗА ЭТАП:", true)
	_receipt_row_total = r_total["row"]
	_receipt_total_val_lbl = r_total["val_lbl"]
	vbox.add_child(_receipt_row_total)

	_receipt_boss_restore_lbl = Label.new()
	_receipt_boss_restore_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_receipt_boss_restore_lbl.visible = false
	_receipt_boss_restore_lbl.add_theme_font_override("font", semi_font)
	_receipt_boss_restore_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	_receipt_boss_restore_lbl.add_theme_color_override("font_color", VintageTheme.INK_EMERALD)
	vbox.add_child(_receipt_boss_restore_lbl)


func _create_receipt_row(title_text: String, is_total: bool) -> Dictionary:
	var semi_font := VintageTheme.PIXEL
	var bold_font := VintageTheme.PIXEL_BOLD

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.custom_minimum_size = Vector2(418, 24 if is_total else 20)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text = title_text
	name_lbl.add_theme_font_override("font", bold_font if is_total else semi_font)
	name_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	name_lbl.add_theme_color_override("font_color", VintageTheme.INK_DEEP if is_total else VintageTheme.INK_TEXT)
	row.add_child(name_lbl)

	var val_lbl := Label.new()
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.text = "+0"
	val_lbl.add_theme_font_override("font", bold_font)
	val_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	val_lbl.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	row.add_child(val_lbl)

	var coin_ic := _CoinIconControl.new()
	var ic_sz := 16 if is_total else 14
	coin_ic.custom_minimum_size = Vector2(ic_sz, ic_sz)
	coin_ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin_ic)

	return {
		"row": row,
		"name_lbl": name_lbl,
		"val_lbl": val_lbl,
		"coin_ic": coin_ic,
	}


func _input(event: InputEvent) -> void:
	if not result_overlay.visible or not _receipt_animating:
		return
	var want_skip := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			want_skip = true
	elif event is InputEventKey and not event.echo:
		var ke := event as InputEventKey
		if ke.pressed and (ke.keycode == Key.KEY_SPACE or ke.keycode == Key.KEY_ENTER):
			want_skip = true
	if want_skip:
		finish_receipt_animation_immediately()
		get_viewport().set_input_as_handled()


func finish_receipt_animation_immediately() -> void:
	_receipt_skip = true
	_receipt_animating = false
	for item: Control in [_receipt_row_base, _receipt_row_moves, _receipt_row_interest, _receipt_divider, _receipt_row_total]:
		if item != null:
			item.modulate.a = 1.0
			item.scale = Vector2.ONE
	if _coin_roll_tween != null and _coin_roll_tween.is_valid():
		_coin_roll_tween.kill()
		_coin_roll_tween = null
	if _receipt_coins_target >= 0 and _coins_label != null:
		_coins_label.text = str(_receipt_coins_target)
		_punch_node(_coins_card, 1.14)


func _build_victory_postcard_panel() -> void:
	_victory_postcard_panel = PanelContainer.new()
	_victory_postcard_panel.name = "VictoryPostcardPanel"
	_victory_postcard_panel.visible = false
	_victory_postcard_panel.custom_minimum_size = Vector2(468, 0)
	_victory_postcard_panel.add_theme_stylebox_override("panel", VintageTheme.make_style(Color("#F6E9C9"), VintageTheme.INK, 3, 10, Vector2(3, 4), 1))
	result_vbox.add_child(_victory_postcard_panel)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 12)
	_victory_postcard_panel.add_child(pad)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pad.add_child(v)

	var masthead := HBoxContainer.new()
	masthead.add_theme_constant_override("separation", 8)
	v.add_child(masthead)

	var mast_lbl := Label.new()
	mast_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mast_lbl.text = "★ ЭКСТРЕННАЯ ГАЗЕТА • СПЕЦВЫПУСК 1930 ★"
	mast_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	mast_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	mast_lbl.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
	masthead.add_child(mast_lbl)

	var stamp := PanelContainer.new()
	stamp.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.BRASS_LIGHT, VintageTheme.INK, 1, 6, Vector2.ZERO, 0))
	masthead.add_child(stamp)
	var st_pad := MarginContainer.new()
	st_pad.add_theme_constant_override("margin_left", 8)
	st_pad.add_theme_constant_override("margin_right", 8)
	st_pad.add_theme_constant_override("margin_top", 1)
	st_pad.add_theme_constant_override("margin_bottom", 1)
	stamp.add_child(st_pad)
	var st_lbl := Label.new()
	st_lbl.text = "ЭТАП 7/7"
	st_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	st_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	st_lbl.add_theme_color_override("font_color", VintageTheme.INK_DEEP)
	st_pad.add_child(st_lbl)

	var rule1 := ColorRect.new()
	rule1.custom_minimum_size = Vector2(0, 2)
	rule1.color = VintageTheme.INK
	v.add_child(rule1)

	_victory_headline_lbl = Label.new()
	_victory_headline_lbl.text = "ВЕЛИКИЙ СКРАМБЛ ПОВЕРЖЕН!"
	_victory_headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_headline_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_victory_headline_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_TITLE)
	_victory_headline_lbl.add_theme_color_override("font_color", VintageTheme.INK_DEEP)
	v.add_child(_victory_headline_lbl)

	_victory_subhead_lbl = Label.new()
	_victory_subhead_lbl.text = "Чемпион стола укротил все три фазы финального куба."
	_victory_subhead_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_subhead_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_subhead_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_victory_subhead_lbl.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_victory_subhead_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	v.add_child(_victory_subhead_lbl)

	var rule2 := ColorRect.new()
	rule2.custom_minimum_size = Vector2(0, 1)
	rule2.color = Color(VintageTheme.INK, 0.4)
	v.add_child(rule2)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)

	_victory_score_val_lbl = _make_postcard_stat_cell(grid, "ОБЩИЙ СЧЁТ", VintageTheme.INK_COBALTSLATE)
	_victory_coins_val_lbl = _make_postcard_stat_cell(grid, "МОНЕТЫ", VintageTheme.INK_GOLD)
	_victory_stage_val_lbl = _make_postcard_stat_cell(grid, "ЭТАП ЗАБЕГА", VintageTheme.INK_EMERALD)
	_victory_best_val_lbl = _make_postcard_stat_cell(grid, "ЛУЧШИЙ ХОД", VintageTheme.INK_CRIMSON)


func _make_postcard_stat_cell(parent_grid: GridContainer, cap_txt: String, val_col: Color) -> Label:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_INNER, VintageTheme.INK, 1, 7, Vector2(1, 2), 1))
	parent_grid.add_child(cell)

	var p := MarginContainer.new()
	p.add_theme_constant_override("margin_left", 10)
	p.add_theme_constant_override("margin_right", 10)
	p.add_theme_constant_override("margin_top", 5)
	p.add_theme_constant_override("margin_bottom", 5)
	cell.add_child(p)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	p.add_child(col)

	var cap := Label.new()
	cap.text = cap_txt
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	cap.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	cap.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	col.add_child(cap)

	var val := Label.new()
	val.text = "—"
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	val.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	val.add_theme_color_override("font_color", val_col)
	col.add_child(val)
	return val


func _configure_and_play_receipt(run_mgr: RunManager, score: int, target: int, moves_left: int, reward_info: Dictionary, header_tag: String) -> void:
	_receipt_panel.visible = true
	_receipt_panel.pivot_offset = _receipt_panel.size * 0.5
	_receipt_panel.scale = Vector2(0.94, 0.94)
	_receipt_panel.modulate.a = 0.0
	var r_tw := create_tween().set_parallel(true)
	r_tw.tween_property(_receipt_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	r_tw.tween_property(_receipt_panel, "modulate:a", 1.0, 0.18)
	_receipt_epoch += 1
	var my_epoch := _receipt_epoch
	_receipt_skip = false
	_receipt_animating = true

	var base_rew: int = int(reward_info.get("base", 3))
	var moves_rew: int = int(reward_info.get("moves", 0))
	var int_rew: int = int(reward_info.get("interest", 0))
	var total_rew: int = int(reward_info.get("total", base_rew + moves_rew + int_rew))
	var coins_before: int = int(reward_info.get("coins_before", run_mgr.coins - total_rew))
	var coins_after: int = int(reward_info.get("coins_after", run_mgr.coins))
	_receipt_coins_target = coins_after

	_receipt_subtitle_lbl.text = "%s  •  Счёт: %d / %d" % [header_tag, score, target]
	_receipt_base_name_lbl.text = "Победа над Боссом" if run_mgr.is_boss_level() else "Победа на уровне"
	_receipt_base_val_lbl.text = "+%d" % base_rew
	_receipt_moves_name_lbl.text = "Непотраченные прокруты (осталось %d)" % moves_left
	_receipt_moves_val_lbl.text = "+%d" % moves_rew
	_receipt_moves_val_lbl.add_theme_color_override("font_color", VintageTheme.INK_GOLD if moves_rew > 0 else VintageTheme.INK_MUTED)
	_receipt_interest_val_lbl.text = "+%d" % int_rew
	_receipt_interest_val_lbl.add_theme_color_override("font_color", VintageTheme.INK_GOLD if int_rew > 0 else VintageTheme.INK_MUTED)
	_receipt_total_val_lbl.text = "+%d" % total_rew

	if run_mgr.is_boss_level():
		var next_scr := maxi(run_mgr.current_scrambles, run_mgr.max_scrambles)
		_receipt_boss_restore_lbl.visible = true
		_receipt_boss_restore_lbl.text = "Заряды перемешивания восстановлены (%d/%d)" % [next_scr, run_mgr.max_scrambles]
	else:
		_receipt_boss_restore_lbl.visible = false

	set_displayed_coins(coins_before)
	_play_receipt_sequence(coins_before, coins_after, my_epoch)


func _play_receipt_sequence(coins_before: int, coins_after: int, my_epoch: int) -> void:
	var seq_items: Array[Control] = [_receipt_row_base, _receipt_row_moves, _receipt_row_interest]
	for item in seq_items:
		item.modulate.a = 0.0
	_receipt_divider.modulate.a = 0.0
	_receipt_row_total.modulate.a = 0.0

	var tree := get_tree()
	await tree.create_timer(0.14).timeout
	if my_epoch != _receipt_epoch or _receipt_skip or not result_overlay.visible:
		return

	for item in seq_items:
		if my_epoch != _receipt_epoch or _receipt_skip or not result_overlay.visible:
			return
		var tw := create_tween()
		tw.tween_property(item, "modulate:a", 1.0, 0.14)
		_punch_node(item, 1.04)
		var elapsed := 0.0
		while elapsed < 0.18:
			if my_epoch != _receipt_epoch or _receipt_skip or not result_overlay.visible:
				return
			var dt := minf(0.025, 0.18 - elapsed)
			await tree.create_timer(dt).timeout
			elapsed += dt

	if my_epoch != _receipt_epoch or _receipt_skip or not result_overlay.visible:
		return

	var div_tw := create_tween()
	div_tw.set_parallel(true)
	div_tw.tween_property(_receipt_divider, "modulate:a", 1.0, 0.12)
	div_tw.tween_property(_receipt_row_total, "modulate:a", 1.0, 0.16)
	_punch_node(_receipt_row_total, 1.07)

	_animate_coins_roll(coins_before, coins_after, my_epoch)
	_receipt_animating = false


func _animate_coins_roll(from_coins: int, to_coins: int, my_epoch: int) -> void:
	if _coin_roll_tween != null and _coin_roll_tween.is_valid():
		_coin_roll_tween.kill()
		_coin_roll_tween = null
	if _coins_label == null:
		return
	if to_coins <= from_coins:
		_coins_label.text = str(to_coins)
		_punch_node(_coins_card, 1.14)
		return
	_punch_node(_coins_card, 1.18)
	_coin_roll_tween = create_tween()
	_coin_roll_tween.tween_method(func(val: float) -> void:
		if my_epoch != _receipt_epoch:
			return
		_coins_label.text = str(mini(to_coins, maxi(from_coins, roundi(val))))
	, float(from_coins), float(to_coins), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_coin_roll_tween.tween_callback(func() -> void:
		if my_epoch == _receipt_epoch and _coins_label != null:
			_coins_label.text = str(to_coins)
	)


func show_level_clear_overlay(run_mgr: RunManager, score: int, target: int, moves_left: int, reward_info: Dictionary) -> void:
	_overlay_mode = OverlayMode.LEVEL_CLEAR
	result_overlay.visible = true
	if _victory_postcard_panel != null:
		_victory_postcard_panel.visible = false
	_secondary_action_button.visible = false
	_stage_progress_widget.visible = true

	var boss := run_mgr.get_boss_info()
	var preview_boss_name := run_mgr.get_stage_boss_preview_name()
	_stage_progress_widget.configure(run_mgr.current_level_in_stage, true, preview_boss_name, boss["color"])

	result_title.text = "НАГРАДА ЗА ЭТАП"
	var header_tag := "БОСС ПОБЕЖДЁН!" if run_mgr.is_boss_level() else ("%s ПРОЙДЕНО!" % run_mgr.get_level_name().to_upper())
	VintageTheme.style_title_plaque(result_title, Color("#6B4712") if run_mgr.is_boss_level() else Color("#1E4D33"))
	result_overlay.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 3, 16, Vector2(4, 5), 1))

	_configure_and_play_receipt(run_mgr, score, target, moves_left, reward_info, header_tag)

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
		next_desc += "\nФинал: %s" % run_mgr.get_stage_boss_preview_name(RunManager.MAX_MAIN_STAGE)

	result_details.text = next_desc
	result_action_button.text = "Перейти в магазин"
	_style_button(result_action_button, VintageTheme.EMERALD, VintageTheme.EMERALD_LIGHT, VintageTheme.INK)
	_animate_overlay_in()


func show_victory_overlay(run_mgr: RunManager, score: int, target: int, _moves_left: int, _reward_info: Dictionary) -> void:
	_overlay_mode = OverlayMode.MAIN_VICTORY
	_receipt_panel.visible = false
	_receipt_animating = false
	result_overlay.visible = true
	_secondary_action_button.visible = true
	_stage_progress_widget.visible = true

	var boss := run_mgr.get_boss_info(RunManager.MAX_MAIN_STAGE)
	_stage_progress_widget.configure(RunManager.LEVELS_PER_STAGE, true, String(boss["name"]), boss["color"])

	result_title.text = "ТРИУМФ! ПОБЕДА В ЗАБЕГЕ!"
	VintageTheme.style_title_plaque(result_title, Color("#6B4712"))
	result_overlay.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 3, 16, Vector2(5, 6), 1))

	if _victory_postcard_panel != null:
		_victory_postcard_panel.visible = true
		_victory_score_val_lbl.text = str(run_mgr.total_run_score)
		_victory_coins_val_lbl.text = str(run_mgr.coins)
		_victory_stage_val_lbl.text = "%d / %d" % [run_mgr.current_stage, RunManager.MAX_MAIN_STAGE]
		_victory_best_val_lbl.text = str(run_mgr.best_turn_score)
		_victory_postcard_panel.pivot_offset = _victory_postcard_panel.size * 0.5
		_victory_postcard_panel.scale = Vector2(0.92, 0.92)
		_victory_postcard_panel.modulate.a = 0.0
		var vtw := create_tween().set_parallel(true)
		vtw.tween_property(_victory_postcard_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.06)
		vtw.tween_property(_victory_postcard_panel, "modulate:a", 1.0, 0.20).set_delay(0.06)

	result_details.text = "Бой с «Великим Скрамблом»: %d / %d\nОткрыт Бесконечный режим!" % [score, target]
	result_action_button.text = "Новый забег"
	_style_button(result_action_button, VintageTheme.EMERALD, VintageTheme.EMERALD_LIGHT, VintageTheme.INK)
	_secondary_action_button.text = "Бесконечный режим"
	_style_button(_secondary_action_button, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK)
	_animate_overlay_in()


func show_defeat_overlay(run_mgr: RunManager, score: int, target: int) -> void:
	_overlay_mode = OverlayMode.DEFEAT
	boss_avatar_panel.gloat()
	_receipt_panel.visible = false
	if _victory_postcard_panel != null:
		_victory_postcard_panel.visible = false
	_receipt_animating = false
	result_overlay.visible = true
	_secondary_action_button.visible = false
	_stage_progress_widget.visible = true

	var boss := run_mgr.get_boss_info()
	var preview_boss_name := run_mgr.get_stage_boss_preview_name()
	_stage_progress_widget.configure(run_mgr.current_level_in_stage, false, preview_boss_name, boss["color"])

	result_title.text = "ПОРАЖЕНИЕ"
	VintageTheme.style_title_plaque(result_title, Color("#6E1F16"))
	result_overlay.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 3, 16, Vector2(4, 5), 1))

	result_details.text = "Достигнут: %s\n%s\nХоды закончились: %d / %d очков\nЛучший ход за забег: %d  •  Монет: %d" % [
		run_mgr.get_stage_header_text(),
		run_mgr.get_level_name(),
		score,
		target,
		run_mgr.best_turn_score,
		run_mgr.coins,
	]
	result_action_button.text = "Попробовать снова"
	_style_button(result_action_button, VintageTheme.TERRACOTTA, VintageTheme.TERRACOTTA_LIGHT, VintageTheme.INK)
	_animate_overlay_in()


func hide_round_overlay() -> void:
	_receipt_epoch += 1
	_receipt_animating = false
	_receipt_skip = true
	_overlay_mode = OverlayMode.NONE
	result_overlay.visible = false


func _on_primary_overlay_action() -> void:
	if _receipt_animating:
		finish_receipt_animation_immediately()
	match _overlay_mode:
		OverlayMode.LEVEL_CLEAR:
			next_round_requested.emit()
		OverlayMode.MAIN_VICTORY:
			restart_run_requested.emit()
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


func _punch_node(ctrl: Control, peak: float = 1.16) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	var prev = _punch_tweens.get(ctrl)
	if prev is Tween and (prev as Tween).is_valid():
		(prev as Tween).kill()
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	_punch_tweens[ctrl] = tw
	tw.tween_property(ctrl, "scale", Vector2(peak, peak), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_CUBIC)


class _GearIconControl extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var col := Color("#FFF3D6")
		for i in range(8):
			var a := float(i) * TAU / 8.0
			var dir := Vector2(cos(a), sin(a))
			draw_line(c + dir * 6.5, c + dir * 10.5, col, 3.0, true)
		draw_circle(c, 7.2, col)
		draw_circle(c, 3.6, Color("#3A2A1E"))
		draw_line(c + Vector2(-7, 7), c + Vector2(7, -7), VintageTheme.BRASS_LIGHT, 2.0, true)


class _CoinIconControl extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.45
		draw_circle(c, r, VintageTheme.INK)
		draw_circle(c, r - 1.2, VintageTheme.BRASS_LIGHT)
		draw_arc(c, r - 2.4, 0.0, TAU, 20, VintageTheme.INK_GOLD, 1.4, true)
		draw_circle(c, r * 0.40, Color("#FFF3C4"))


class _StageProgressWidget extends Control:
	var _current_level: int = 1
	var _current_cleared: bool = true
	var _boss_name: String = "Скелет"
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
		var font := VintageTheme.PIXEL_BOLD

		# Connecting lines between the 4 nodes.
		for i in range(3):
			var x1 := step_w * (float(i) + 0.5) + 18.0
			var x2 := step_w * (float(i) + 1.5) - 18.0
			var link_lit := (i + 1) < _current_level or ((i + 1) == _current_level and _current_cleared and _current_level > 1)
			var line_col := VintageTheme.EMERALD if link_lit else VintageTheme.INK_MUTED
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
				var fill_col := VintageTheme.EMERALD if is_completed else (VintageTheme.TERRACOTTA if is_failed else VintageTheme.PARCHMENT_INNER)
				var border_col := VintageTheme.INK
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
				draw_colored_polygon(right_poly, fill_col.lightened(0.12))
				draw_polyline(left_poly + PackedVector2Array([left_poly[0]]), border_col, 1.8, true)
				draw_polyline(right_poly + PackedVector2Array([right_poly[0]]), border_col, 1.8, true)
			else:
				# Boss Face icon (3x3 mini-grid).
				var boss_fill := _boss_color if is_completed else (VintageTheme.TERRACOTTA if is_failed else _boss_color.darkened(0.45))
				var frame_rect := Rect2(center - Vector2(14, 14), Vector2(28, 28))
				draw_rect(frame_rect, VintageTheme.INK, true)
				draw_rect(frame_rect, VintageTheme.INK, false, 2.0)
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
				var text_col := VintageTheme.INK_TEXT if is_completed else (VintageTheme.INK_CRIMSON if is_failed else VintageTheme.INK_MUTED)
				var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, VintageTheme.SIZE_SMALL).x
				draw_string(font, Vector2(cx - tw * 0.5, icon_y + 34.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, VintageTheme.SIZE_SMALL, text_col)


class _CaseSlotVisual extends Control:
	var _item: Dictionary = {}
	var _selected := false

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func configure(item: Dictionary, selected: bool) -> void:
		_item = item.duplicate(true)
		_selected = selected
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if _item.is_empty():
			ItemIcons.paint(self, ItemIcons.EMPTY_STICKER, Rect2(c - Vector2(12, 12), Vector2(24, 24)), Color.WHITE, Color(1, 1, 1, 0.75))
			return
		var sid := String(_item.get("id", ""))
		# A corner in the colour of the rarity.
		var rarity: Color = StickerManager.get_sticker_rarity_meta(sid)["color"]
		draw_colored_polygon(PackedVector2Array([Vector2(4, 4), Vector2(13, 4), Vector2(4, 13)]), rarity)
		ItemIcons.paint(self, sid, Rect2(c - Vector2(17, 17), Vector2(34, 34)))
		if not StickerManager.is_sticker_permanent(_item):
			ItemIcons.paint_timer(self, c + Vector2(13, 10), int(_item.get("timer", 0)))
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


class _ToolSlotVisual extends Control:
	var _item: Dictionary = {}
	var _selected := false

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func configure(item: Dictionary, selected: bool) -> void:
		_item = item
		_selected = selected
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if _item.is_empty():
			ItemIcons.paint(self, ItemIcons.EMPTY_TOOL, Rect2(c - Vector2(12, 12), Vector2(24, 24)), Color.WHITE, Color(1, 1, 1, 0.75))
			return
		ItemIcons.paint(self, String(_item.get("id", "")), Rect2(c - Vector2(17, 17), Vector2(34, 34)))
		if _selected:
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color("#FFE600", 0.9), false, 1.8)


class _MatPadButton extends BaseButton:
	enum PadKind {
		UNFOLD,
		SCRAMBLE,
	}

	var _kind: int = PadKind.UNFOLD
	var _title: String = "РАЗВЕРНУТЬ"
	var _subtitle: String = "Пробел"
	var _active_toggle := false
	var _emp_blocked := false
	var _hovered := false
	var _ext_pressed := false
	var _press_amt := 0.0
	var _glow_amt := 0.0
	var _tw: Tween

	func _init(kind: int) -> void:
		_kind = kind
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			_hovered = true
			_animate_state()
		)
		mouse_exited.connect(func() -> void:
			_hovered = false
			_animate_state()
		)
		button_down.connect(func() -> void:
			_animate_state()
		)
		button_up.connect(func() -> void:
			_animate_state()
		)

	func set_labels(title_text: String, sub_text: String) -> void:
		_title = title_text
		_subtitle = sub_text
		queue_redraw()

	func set_active_toggle(active: bool) -> void:
		_active_toggle = active
		_animate_state()
		queue_redraw()

	func set_emp_blocked(emp: bool) -> void:
		_emp_blocked = emp
		queue_redraw()

	func set_external_pressed(is_down: bool) -> void:
		_ext_pressed = is_down
		_animate_state()

	func play_press_pulse() -> void:
		if _tw != null and _tw.is_valid():
			_tw.kill()
		_tw = create_tween()
		_tw.tween_method(func(v: float) -> void:
			_press_amt = v
			queue_redraw()
		, _press_amt, 1.0, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw.tween_method(func(v: float) -> void:
			_press_amt = v
			queue_redraw()
		, 1.0, _target_press(), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _target_press() -> float:
		if disabled:
			return 0.35
		if button_pressed or _ext_pressed:
			return 1.0
		if _hovered:
			return -0.20
		return 0.0

	func _target_glow() -> float:
		if disabled:
			return 0.0
		if _active_toggle or _hovered or button_pressed or _ext_pressed:
			return 1.0
		return 0.0

	func _animate_state() -> void:
		if not is_inside_tree():
			_press_amt = _target_press()
			_glow_amt = _target_glow()
			queue_redraw()
			return
		var t_press := _target_press()
		var t_glow := _target_glow()
		if _tw != null and _tw.is_valid():
			_tw.kill()
		_tw = create_tween().set_parallel(true)
		var dur := 0.07 if t_press > 0.5 else 0.15
		var trans := Tween.TRANS_QUAD if t_press > 0.5 else Tween.TRANS_BACK
		_tw.tween_method(func(v: float) -> void:
			_press_amt = v
			queue_redraw()
		, _press_amt, t_press, dur).set_trans(trans).set_ease(Tween.EASE_OUT)
		_tw.tween_method(func(v: float) -> void:
			_glow_amt = v
			queue_redraw()
		, _glow_amt, t_glow, 0.14)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var press_dy := clampf(_press_amt * 3.0, -0.8, 3.0)

		# 1. Stationary recessed socket & shrinking drop shadow when pressed
		var shadow_shrink := clampf(1.0 - maxf(0.0, _press_amt) * 0.72, 0.25, 1.0)
		var socket_sb := StyleBoxFlat.new()
		socket_sb.bg_color = Color("#120D09", 0.88 * shadow_shrink)
		socket_sb.border_color = Color("#080503", 0.92 * shadow_shrink)
		socket_sb.set_border_width_all(2)
		socket_sb.set_corner_radius_all(13)
		var shadow_top := 3.5 + (1.0 - shadow_shrink) * 1.5
		socket_sb.draw(get_canvas_item(), Rect2(Vector2(0, shadow_top), Vector2(w, h - 3.5)))

		# 2. Raised tactile pad body (shifts down physically on press, reducing visible front lip)
		var top_y := 1.0 + press_dy
		var cap_h := h - 5.0
		var cap_rect := Rect2(Vector2(1.0, top_y), Vector2(w - 2.0, cap_h))

		var rim_col := Color("#C9963B")
		var pad_col := Color("#251D17")
		var pad_inner_col := Color("#1E1712")
		var text_col := Color("#F6E9C9")
		var sub_col := Color("#D6AE5E")
		var outline_col := Color("#1F140C")

		if disabled:
			rim_col = Color("#6E332C") if _emp_blocked else Color("#5C4932")
			pad_col = Color("#241412") if _emp_blocked else Color("#1B1510")
			pad_inner_col = Color("#1B0F0E") if _emp_blocked else Color("#15100C")
			text_col = Color("#CF6A5E") if _emp_blocked else Color("#7F6B52")
			sub_col = Color("#A25349") if _emp_blocked else Color("#665642")
		elif _active_toggle:
			rim_col = Color("#58B4C4")
			pad_col = Color("#1C4552")
			pad_inner_col = Color("#163742")
			text_col = Color("#FFF7E4")
			sub_col = Color("#A5DCE6")
		elif _kind == PadKind.SCRAMBLE:
			rim_col = Color("#D6A03E").lerp(Color("#F5D074"), _glow_amt * 0.45)
			pad_col = Color("#1D394F").lerp(Color("#254B68"), _glow_amt * 0.55)
			pad_inner_col = Color("#162C3E").lerp(Color("#1D3B52"), _glow_amt * 0.55)
		else:
			rim_col = Color("#C9963B").lerp(Color("#F2C96B"), _glow_amt * 0.45)
			pad_col = Color("#292019").lerp(Color("#362A20"), _glow_amt * 0.55)
			pad_inner_col = Color("#201812").lerp(Color("#2B2119"), _glow_amt * 0.55)

		# Soft warm contour glow on hover / active
		if _glow_amt > 0.03 and not disabled:
			var glow_sb := StyleBoxFlat.new()
			glow_sb.bg_color = Color(0, 0, 0, 0)
			glow_sb.border_color = Color("#F5D276" if not _active_toggle else "#76D8E8", 0.48 * _glow_amt)
			glow_sb.set_border_width_all(3)
			glow_sb.set_corner_radius_all(13)
			glow_sb.draw(get_canvas_item(), cap_rect.grow(2.0))

		# Beveled front skirt / 3D thickness edge
		var skirt_sb := StyleBoxFlat.new()
		skirt_sb.bg_color = rim_col.darkened(0.45)
		skirt_sb.border_color = outline_col
		skirt_sb.set_border_width_all(2)
		skirt_sb.set_corner_radius_all(12)
		skirt_sb.draw(get_canvas_item(), Rect2(Vector2(1.0, top_y + 2.5), Vector2(w - 2.0, cap_h)))

		# Raised brass outer bezel
		var bezel_sb := StyleBoxFlat.new()
		bezel_sb.bg_color = rim_col
		bezel_sb.border_color = outline_col
		bezel_sb.set_border_width_all(2)
		bezel_sb.set_corner_radius_all(12)
		bezel_sb.draw(get_canvas_item(), cap_rect)

		# Inner recessed dark Stackmat contact pad
		var inner_rect := cap_rect.grow(-3.5)
		var inner_sb := StyleBoxFlat.new()
		inner_sb.bg_color = pad_col
		inner_sb.border_color = pad_inner_col.darkened(0.35)
		inner_sb.set_border_width_all(1)
		inner_sb.set_corner_radius_all(9)
		inner_sb.draw(get_canvas_item(), inner_rect)

		# Top inner specular highlight strip for crisp tactile 3D relief
		if not disabled:
			draw_line(
				Vector2(inner_rect.position.x + 10.0, inner_rect.position.y + 2.0),
				Vector2(inner_rect.end.x - 10.0, inner_rect.position.y + 2.0),
				Color("#FFF6DE", 0.20 + 0.16 * _glow_amt),
				1.4,
				true
			)

		# 3. Crisp Retro Typography
		var font := VintageTheme.PIXEL_BOLD
		if font == null:
			return
		var title_size := VintageTheme.SIZE_SMALL
		var title_w := font.get_string_size(_title, HORIZONTAL_ALIGNMENT_CENTER, -1, title_size).x
		# Ribbed grip marks near the outer sides, unless the title needs that room
		if title_w < inner_rect.size.x - 26.0:
			var grip_col := rim_col.lerp(pad_col, 0.45)
			for gx in [inner_rect.position.x + 8.0, inner_rect.end.x - 8.0]:
				draw_line(Vector2(gx, inner_rect.position.y + 11.0), Vector2(gx, inner_rect.end.y - 11.0), grip_col, 1.5, true)
		var sub_size := VintageTheme.SIZE_SMALL
		var sub_w := font.get_string_size(_subtitle, HORIZONTAL_ALIGNMENT_CENTER, -1, sub_size).x
		var center_x := inner_rect.position.x + inner_rect.size.x * 0.5
		var cy := inner_rect.position.y + inner_rect.size.y * 0.5
		draw_string(font, Vector2(center_x - title_w * 0.5, cy - 1.5), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, text_col)
		draw_string(font, Vector2(center_x - sub_w * 0.5, cy + 12.0), _subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, sub_col)
