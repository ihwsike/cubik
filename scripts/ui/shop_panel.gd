class_name ShopPanel
extends Control
## Between-level Balatro-style Speedcuber Shop offering weighted-rarity stickers,
## progressive rerolls (1 -> 2 -> 3...), and permanent color/face upgrades.

signal buy_requested(sticker_id: String)
signal pigment_buy_requested(color_id: int)
signal polish_buy_requested(face_color_id: int)
signal workshop_pick_requested(tool_id: String, color_id: int)
signal sell_case_sticker_requested(slot_index: int)
signal sell_cube_sticker_requested(face: int, cell_index: int)
signal sell_from_cube_mode_requested
signal reroll_requested
signal continue_requested

var _card: PanelContainer
var _coins_label: Label
var _case_label: Label
var _buy_button: Button
var _reroll_button: Button
var _continue_button: Button
var _status_label: Label
var _item_card: PanelContainer
var _item_icon_box: PanelContainer
var _item_title_label: Label
var _item_desc_label: Label
var _rarity_badge: PanelContainer
var _rarity_label: Label
var _sticker_icon: _StickerShopIcon

var _pigment_ui: Dictionary = {}
var _polish_ui: Dictionary = {}
var _plate_ui: Dictionary = {}
var _corner_ui: Dictionary = {}
var _scraper_ui: Dictionary = {}
var _pigment_icon: _PigmentShopIcon
var _polish_icon: _PolishShopIcon
var _plate_icon: _WorkshopShopIcon
var _corner_icon: _WorkshopShopIcon
var _scraper_icon: _WorkshopShopIcon
var _boss_preview_box: PanelContainer
var _boss_preview_swatch: ColorRect
var _boss_preview_label: Label
var _sell_box: PanelContainer
var _sell_list: HFlowContainer
var _sell_empty_label: Label
var _sell_cube_pick_btn: Button
var _last_cube_ref: CubeLogic = null

var _offered_sticker_id: String = StickerManager.ID_ROOK
var _pigment_color_id: int = RunManager.COLOR_GREEN
var _polish_face_color_id: int = RunManager.COLOR_RED
var _plate_color_id: int = RunManager.COLOR_BLUE
var _corner_color_id: int = RunManager.COLOR_YELLOW
var _sticker_purchased: bool = false
var _pigment_purchased: bool = false
var _polish_purchased: bool = false
var _plate_purchased: bool = false
var _corner_purchased: bool = false
var _scraper_purchased: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	visible = false
	_rng.randomize()
	_build_ui()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.027, 0.043, 0.063, 0.78)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	_card.name = "Card"
	_card.custom_minimum_size = Vector2(1070, 0)
	_card.add_theme_stylebox_override("panel", _make_style(Color("#111B27"), Color("#F9CA24"), 3, 16, 12))
	center.add_child(_card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	_card.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	pad.add_child(vbox)

	# Header Row: Title + Coins + Case Fill
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "МАГАЗИН СПИДКУБЕРА"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color("#F9CA24"))
	header.add_child(title)

	var coins_pill := PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", _make_style(Color("#1C2C3D"), Color("#F9CA24"), 2, 8, 0))
	header.add_child(coins_pill)

	var coins_pad := MarginContainer.new()
	coins_pad.add_theme_constant_override("margin_left", 10)
	coins_pad.add_theme_constant_override("margin_right", 10)
	coins_pad.add_theme_constant_override("margin_top", 3)
	coins_pad.add_theme_constant_override("margin_bottom", 3)
	coins_pill.add_child(coins_pad)

	_coins_label = Label.new()
	_coins_label.text = "Монеты: 4"
	_coins_label.add_theme_font_size_override("font_size", 14)
	_coins_label.add_theme_color_override("font_color", Color("#F9CA24"))
	coins_pad.add_child(_coins_label)

	var case_pill := PanelContainer.new()
	case_pill.add_theme_stylebox_override("panel", _make_style(Color("#1C2C3D"), Color("#39546E"), 2, 8, 0))
	header.add_child(case_pill)

	var case_pad := MarginContainer.new()
	case_pad.add_theme_constant_override("margin_left", 10)
	case_pad.add_theme_constant_override("margin_right", 10)
	case_pad.add_theme_constant_override("margin_top", 3)
	case_pad.add_theme_constant_override("margin_bottom", 3)
	case_pill.add_child(case_pad)

	_case_label = Label.new()
	_case_label.text = "Кейс: 0 / 3"
	_case_label.add_theme_font_size_override("font_size", 14)
	_case_label.add_theme_color_override("font_color", Color("#74EBD5"))
	case_pad.add_child(_case_label)

	# 3-Column Horizontal Showcase Row
	var cols_row := HBoxContainer.new()
	cols_row.name = "ShopColumns"
	cols_row.add_theme_constant_override("separation", 10)
	vbox.add_child(cols_row)

	# --- SECTION 1: Tactical Stickers (for Case) ---
	var col_stickers := _make_section_column(cols_row, "StickersColumn", "ТАКТИЧЕСКИЕ НАКЛЕЙКИ", Color("#FFE600"), 315)
	_item_card = PanelContainer.new()
	_item_card.name = "StickerItemCard"
	_item_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_card.add_theme_stylebox_override("panel", _make_style(Color("#182534"), Color("#3D5A80"), 2, 10, 2))
	col_stickers.add_child(_item_card)

	var item_pad := MarginContainer.new()
	item_pad.add_theme_constant_override("margin_left", 12)
	item_pad.add_theme_constant_override("margin_right", 12)
	item_pad.add_theme_constant_override("margin_top", 10)
	item_pad.add_theme_constant_override("margin_bottom", 10)
	_item_card.add_child(item_pad)

	var item_vbox := VBoxContainer.new()
	item_vbox.add_theme_constant_override("separation", 8)
	item_pad.add_child(item_vbox)

	var item_top := HBoxContainer.new()
	item_top.add_theme_constant_override("separation", 10)
	item_vbox.add_child(item_top)

	_item_icon_box = PanelContainer.new()
	_item_icon_box.custom_minimum_size = Vector2(62, 62)
	_item_icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_item_icon_box.add_theme_stylebox_override("panel", _make_style(Color("#101720"), Color("#94A3B8"), 2, 10, 0))
	item_top.add_child(_item_icon_box)

	_sticker_icon = _StickerShopIcon.new()
	_sticker_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_item_icon_box.add_child(_sticker_icon)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 4)
	item_top.add_child(title_col)

	_item_title_label = Label.new()
	_item_title_label.text = "Наклейка «Ладья»"
	_item_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_title_label.add_theme_font_size_override("font_size", 16)
	_item_title_label.add_theme_color_override("font_color", Color("#F5F6FA"))
	title_col.add_child(_item_title_label)

	var badge_wrap := HBoxContainer.new()
	title_col.add_child(badge_wrap)

	_rarity_badge = PanelContainer.new()
	_rarity_badge.name = "RarityBadge"
	_rarity_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_wrap.add_child(_rarity_badge)

	var r_pad := MarginContainer.new()
	r_pad.add_theme_constant_override("margin_left", 8)
	r_pad.add_theme_constant_override("margin_right", 8)
	r_pad.add_theme_constant_override("margin_top", 2)
	r_pad.add_theme_constant_override("margin_bottom", 2)
	_rarity_badge.add_child(r_pad)

	_rarity_label = Label.new()
	_rarity_label.text = "ОБЫЧНАЯ"
	_rarity_label.add_theme_font_size_override("font_size", 10)
	r_pad.add_child(_rarity_label)

	_item_desc_label = Label.new()
	_item_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item_desc_label.add_theme_font_size_override("font_size", 12)
	_item_desc_label.add_theme_color_override("font_color", Color("#C8D6E5"))
	item_vbox.add_child(_item_desc_label)

	_buy_button = Button.new()
	_buy_button.name = "BuyStickerButton"
	_buy_button.custom_minimum_size = Vector2(0, 40)
	_buy_button.focus_mode = Control.FOCUS_NONE
	_buy_button.add_theme_font_size_override("font_size", 14)
	_buy_button.pressed.connect(func() -> void:
		buy_requested.emit(_offered_sticker_id)
	)
	item_vbox.add_child(_buy_button)

	var unique_hint := Label.new()
	unique_hint.text = "Уникально для этапа: повторов нет до победы над Боссом."
	unique_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unique_hint.add_theme_font_size_override("font_size", 11)
	unique_hint.add_theme_color_override("font_color", Color("#7F8FA6"))
	col_stickers.add_child(unique_hint)

	# --- SECTION 2: Cube Parts Workshop (Plate, Whole Corner 3x1, Scraper) ---
	var col_workshop := _make_section_column(cols_row, "WorkshopColumn", "МАСТЕРСКАЯ ДЕТАЛЕЙ КУБА", Color("#74EBD5"), 360)
	_plate_icon = _WorkshopShopIcon.new()
	_plate_icon.set_mode(RunManager.WORKSHOP_PLATE)
	_plate_ui = _build_compact_item_row(
		col_workshop,
		"PlateItemCard",
		"BuyPlateButton",
		_plate_icon,
		Color("#74EBD5"),
		func() -> void:
			workshop_pick_requested.emit(RunManager.WORKSHOP_PLATE, _plate_color_id)
	)
	_corner_icon = _WorkshopShopIcon.new()
	_corner_icon.set_mode(RunManager.WORKSHOP_CORNER)
	_corner_ui = _build_compact_item_row(
		col_workshop,
		"CornerItemCard",
		"BuyCornerButton",
		_corner_icon,
		Color("#F9CA24"),
		func() -> void:
			workshop_pick_requested.emit(RunManager.WORKSHOP_CORNER, _corner_color_id)
	)
	_scraper_icon = _WorkshopShopIcon.new()
	_scraper_icon.set_mode(RunManager.WORKSHOP_SCRAPER)
	_scraper_ui = _build_compact_item_row(
		col_workshop,
		"ScraperItemCard",
		"BuyScraperButton",
		_scraper_icon,
		Color("#FF9F43"),
		func() -> void:
			workshop_pick_requested.emit(RunManager.WORKSHOP_SCRAPER, -1)
	)

	# --- SECTION 3: Pigment & Polish + Boss Preview ---
	var col_upgrades := _make_section_column(cols_row, "UpgradesColumn", "ПИГМЕНТ И ПОЛИРОЛЬ", Color("#C084FC"), 335)
	_pigment_icon = _PigmentShopIcon.new()
	_pigment_ui = _build_compact_item_row(
		col_upgrades,
		"PigmentItemCard",
		"BuyPigmentButton",
		_pigment_icon,
		Color("#74EBD5"),
		func() -> void:
			pigment_buy_requested.emit(_pigment_color_id)
	)
	_polish_icon = _PolishShopIcon.new()
	_polish_ui = _build_compact_item_row(
		col_upgrades,
		"PolishItemCard",
		"BuyPolishButton",
		_polish_icon,
		Color("#F9CA24"),
		func() -> void:
			polish_buy_requested.emit(_polish_face_color_id)
	)

	_boss_preview_box = PanelContainer.new()
	_boss_preview_box.name = "BossPreviewCard"
	_boss_preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col_upgrades.add_child(_boss_preview_box)

	var bp_pad := MarginContainer.new()
	bp_pad.add_theme_constant_override("margin_left", 10)
	bp_pad.add_theme_constant_override("margin_right", 10)
	bp_pad.add_theme_constant_override("margin_top", 6)
	bp_pad.add_theme_constant_override("margin_bottom", 6)
	_boss_preview_box.add_child(bp_pad)

	var bp_row := HBoxContainer.new()
	bp_row.add_theme_constant_override("separation", 8)
	bp_pad.add_child(bp_row)

	_boss_preview_swatch = ColorRect.new()
	_boss_preview_swatch.custom_minimum_size = Vector2(12, 12)
	_boss_preview_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bp_row.add_child(_boss_preview_swatch)

	_boss_preview_label = Label.new()
	_boss_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_preview_label.add_theme_font_size_override("font_size", 11)
	_boss_preview_label.add_theme_color_override("font_color", Color("#C8D6E5"))
	bp_row.add_child(_boss_preview_label)

	# Full-Width Compact Sell Owned Stickers Bar
	_sell_box = PanelContainer.new()
	_sell_box.name = "SellStickersCard"
	_sell_box.add_theme_stylebox_override("panel", _make_style(Color("#152130"), Color("#3D5A80"), 1, 10, 0))
	vbox.add_child(_sell_box)

	var sell_pad := MarginContainer.new()
	sell_pad.add_theme_constant_override("margin_left", 12)
	sell_pad.add_theme_constant_override("margin_right", 12)
	sell_pad.add_theme_constant_override("margin_top", 6)
	sell_pad.add_theme_constant_override("margin_bottom", 6)
	_sell_box.add_child(sell_pad)

	var sell_vbox := VBoxContainer.new()
	sell_vbox.add_theme_constant_override("separation", 4)
	sell_pad.add_child(sell_vbox)

	var sell_hdr := HBoxContainer.new()
	sell_hdr.add_theme_constant_override("separation", 8)
	sell_vbox.add_child(sell_hdr)

	var sell_title := Label.new()
	sell_title.text = "ПРОДАЖА НАКЛЕЕК (50% цены):"
	sell_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_title.add_theme_font_size_override("font_size", 12)
	sell_title.add_theme_color_override("font_color", Color("#F9CA24"))
	sell_hdr.add_child(sell_title)

	_sell_cube_pick_btn = Button.new()
	_sell_cube_pick_btn.name = "SellFromCubePickButton"
	_sell_cube_pick_btn.text = "Продать кликом по кубу"
	_sell_cube_pick_btn.focus_mode = Control.FOCUS_NONE
	_sell_cube_pick_btn.custom_minimum_size = Vector2(180, 24)
	_sell_cube_pick_btn.add_theme_font_size_override("font_size", 11)
	_sell_cube_pick_btn.pressed.connect(func() -> void:
		sell_from_cube_mode_requested.emit()
	)
	sell_hdr.add_child(_sell_cube_pick_btn)

	var sell_scroll := ScrollContainer.new()
	sell_scroll.custom_minimum_size = Vector2(0, 32)
	sell_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sell_vbox.add_child(sell_scroll)

	_sell_list = HFlowContainer.new()
	_sell_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_list.add_theme_constant_override("h_separation", 6)
	_sell_list.add_theme_constant_override("v_separation", 4)
	sell_scroll.add_child(_sell_list)

	_sell_empty_label = Label.new()
	_sell_empty_label.text = "В Кейсе и на кубе нет наклеек для продажи."
	_sell_empty_label.add_theme_font_size_override("font_size", 11)
	_sell_empty_label.add_theme_color_override("font_color", Color("#6B7C93"))
	_sell_list.add_child(_sell_empty_label)

	# Hint / status label
	_status_label = Label.new()
	_status_label.text = "Купленные наклейки попадают в Кейс внизу экрана."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color("#8395A7"))
	vbox.add_child(_status_label)

	# Footer Row: Progressive Reroll + Next Level
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	vbox.add_child(footer)

	_reroll_button = Button.new()
	_reroll_button.name = "RerollButton"
	_reroll_button.custom_minimum_size = Vector2(220, 38)
	_reroll_button.focus_mode = Control.FOCUS_NONE
	_reroll_button.add_theme_font_size_override("font_size", 14)
	_reroll_button.text = "Реролл • 1"
	_reroll_button.pressed.connect(func() -> void:
		reroll_requested.emit()
	)
	footer.add_child(_reroll_button)

	_continue_button = Button.new()
	_continue_button.name = "ContinueButton"
	_continue_button.custom_minimum_size = Vector2(260, 38)
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.add_theme_font_size_override("font_size", 15)
	_continue_button.text = "Следующий уровень"
	_style_button(_continue_button, Color("#1E8449"), Color("#27AE60"), Color("#2ED573"))
	_continue_button.pressed.connect(func() -> void:
		close_shop()
		continue_requested.emit()
	)
	footer.add_child(_continue_button)


func _make_section_column(parent_row: HBoxContainer, col_name: String, title_text: String, accent: Color, min_w: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = col_name
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(min_w, 0)
	panel.add_theme_stylebox_override("panel", _make_style(Color("#141F2C"), Color("#2E445C"), 1, 12, 0))
	parent_row.add_child(panel)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(m)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 7)
	m.add_child(inner)

	var hdr := Label.new()
	hdr.text = title_text
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", accent)
	inner.add_child(hdr)

	return inner


func _build_compact_item_row(
	parent_vbox: VBoxContainer,
	card_name: String,
	btn_name: String,
	icon_ctrl: Control,
	border_col: Color,
	on_pressed: Callable
) -> Dictionary:
	var card := PanelContainer.new()
	card.name = card_name
	card.add_theme_stylebox_override("panel", _make_style(Color("#182534"), Color("#3D5A80"), 1, 10, 2))
	parent_vbox.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_top", 7)
	pad.add_theme_constant_override("margin_bottom", 7)
	card.add_child(pad)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	pad.add_child(row)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(46, 46)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.add_theme_stylebox_override("panel", _make_style(Color("#101720"), border_col, 2, 8, 0))
	row.add_child(icon_box)

	icon_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_box.add_child(icon_ctrl)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", 2)
	row.add_child(info_col)

	var title_lbl := Label.new()
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", border_col)
	info_col.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.add_theme_color_override("font_color", Color("#C8D6E5"))
	info_col.add_child(desc_lbl)

	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(96, 38)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
	btn.pressed.connect(on_pressed)
	row.add_child(btn)

	return {
		"card": card,
		"icon_box": icon_box,
		"title": title_lbl,
		"desc": desc_lbl,
		"btn": btn,
	}


func open_shop(run_mgr: RunManager, custom_rng: RandomNumberGenerator = null, cube: CubeLogic = null) -> void:
	_last_cube_ref = cube
	visible = true
	if run_mgr != null:
		run_mgr.reset_shop_reroll_cost()
	_roll_offers(run_mgr, custom_rng, false)

	_status_label.text = "Купленные наклейки попадают в Кейс внизу экрана; детали Мастерской применяются прямо к кубу."
	_status_label.add_theme_color_override("font_color", Color("#8395A7"))
	refresh_shop(run_mgr, "", cube)

	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.90, 0.90)
	_card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.18)


func reroll_offers(run_mgr: RunManager, custom_rng: RandomNumberGenerator = null, cube: CubeLogic = null) -> void:
	if cube != null:
		_last_cube_ref = cube
	_roll_offers(run_mgr, custom_rng, true)
	var next_cost := run_mgr.shop_reroll_cost if run_mgr != null else 2
	refresh_shop(run_mgr, "Ассортимент обновлён! Следующий реролл: %d мон." % next_cost, _last_cube_ref)


func _roll_offers(run_mgr: RunManager = null, custom_rng: RandomNumberGenerator = null, prefer_new_sticker: bool = false) -> void:
	var r := custom_rng if custom_rng != null else _rng
	if run_mgr != null:
		var extra: Array[String] = []
		if prefer_new_sticker and _offered_sticker_id != "":
			extra.append(_offered_sticker_id)
		_offered_sticker_id = run_mgr.roll_shop_sticker_for_stage(r, extra)
	else:
		var exclude_id := _offered_sticker_id if prefer_new_sticker else ""
		_offered_sticker_id = StickerManager.roll_shop_sticker(r, exclude_id)
	_pigment_color_id = RunManager.COLOR_ORDER[r.randi_range(0, RunManager.COLOR_ORDER.size() - 1)]
	_polish_face_color_id = RunManager.COLOR_ORDER[r.randi_range(0, RunManager.COLOR_ORDER.size() - 1)]
	_plate_color_id = RunManager.COLOR_ORDER[r.randi_range(0, RunManager.COLOR_ORDER.size() - 1)]
	_corner_color_id = RunManager.COLOR_ORDER[r.randi_range(0, RunManager.COLOR_ORDER.size() - 1)]
	_sticker_purchased = false
	_pigment_purchased = false
	_polish_purchased = false
	_plate_purchased = false
	_corner_purchased = false
	_scraper_purchased = false


func mark_sticker_purchased() -> void:
	_sticker_purchased = true


func mark_pigment_purchased() -> void:
	_pigment_purchased = true


func mark_polish_purchased() -> void:
	_polish_purchased = true


func mark_workshop_purchased(tool_id: String) -> void:
	match tool_id:
		RunManager.WORKSHOP_PLATE:
			_plate_purchased = true
		RunManager.WORKSHOP_CORNER:
			_corner_purchased = true
		RunManager.WORKSHOP_SCRAPER:
			_scraper_purchased = true


func is_workshop_purchased(tool_id: String) -> bool:
	match tool_id:
		RunManager.WORKSHOP_PLATE:
			return _plate_purchased
		RunManager.WORKSHOP_CORNER:
			return _corner_purchased
		RunManager.WORKSHOP_SCRAPER:
			return _scraper_purchased
		_:
			return false


func is_sticker_purchased() -> bool:
	return _sticker_purchased


func is_pigment_purchased() -> bool:
	return _pigment_purchased


func is_polish_purchased() -> bool:
	return _polish_purchased


func get_offered_sticker_id() -> String:
	return _offered_sticker_id


func get_pigment_color_id() -> int:
	return _pigment_color_id


func get_polish_face_color_id() -> int:
	return _polish_face_color_id


func refresh_shop(run_mgr: RunManager, notice: String = "", cube: CubeLogic = null) -> void:
	if run_mgr == null:
		return
	if cube != null:
		_last_cube_ref = cube
	_coins_label.text = "Монеты: %d" % run_mgr.coins
	_case_label.text = "Кейс: %d / %d" % [run_mgr.sticker_case.size(), RunManager.MAX_STICKER_CASE_SLOTS]

	# Refresh Sticker Slot with Stage Uniqueness & Rarity Badge
	if _offered_sticker_id == "":
		_sticker_icon.set_sticker("")
		_item_card.add_theme_stylebox_override("panel", _make_style(Color("#15202C"), Color("#394B5E"), 2, 10, 0))
		_item_icon_box.add_theme_stylebox_override("panel", _make_style(Color("#101720"), Color("#394B5E"), 2, 8, 0))
		_item_title_label.text = "Витрина этапа пуста"
		_item_title_label.add_theme_color_override("font_color", Color("#8395A7"))
		_rarity_badge.add_theme_stylebox_override("panel", _make_style(Color("#18222F"), Color("#394B5E"), 1, 6, 0))
		_rarity_label.text = "ЭТАП"
		_rarity_label.add_theme_color_override("font_color", Color("#8395A7"))
		_item_desc_label.text = "Все уникальные наклейки этого этапа уже встречались. Новые копии откроются после победы над Боссом!"
		_buy_button.disabled = true
		_buy_button.text = "После Босса"
		var exh := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 10, 0)
		_buy_button.add_theme_stylebox_override("disabled", exh)
		_buy_button.add_theme_color_override("font_disabled_color", Color("#6B7C93"))
	else:
		var def := StickerManager.get_sticker_def(_offered_sticker_id)
		var rarity_meta := StickerManager.get_sticker_rarity_meta(_offered_sticker_id)
		var r_color: Color = rarity_meta["color"]
		var r_border: Color = rarity_meta["border"]
		var r_bg: Color = rarity_meta["bg"]
		var cost := int(def.get("cost", 4))

		_sticker_icon.set_sticker(_offered_sticker_id)
		_item_card.add_theme_stylebox_override("panel", _make_style(Color("#182534"), r_border.darkened(0.15), 2, 10, 2))
		_item_icon_box.add_theme_stylebox_override("panel", _make_style(Color("#101720"), r_border, 2, 8, 0))
		_item_title_label.text = "Наклейка «%s»" % String(def.get("name", "Наклейка"))
		_item_title_label.add_theme_color_override("font_color", r_color.lerp(Color.WHITE, 0.25))
		var sell_p := StickerManager.get_sticker_sell_price(_offered_sticker_id)
		_rarity_badge.add_theme_stylebox_override("panel", _make_style(r_bg, r_border, 1, 6, 0))
		_rarity_label.text = String(rarity_meta.get("badge", "ОБЫЧНАЯ"))
		_rarity_label.add_theme_color_override("font_color", r_color)
		_item_desc_label.text = "%s (Продажа: %d мон.)" % [String(def.get("full_desc", "")), sell_p]

		if _sticker_purchased:
			_buy_button.disabled = true
			_buy_button.text = "Куплено"
			var done_style := _make_style(Color("#152B24"), Color("#2ED573"), 1, 10, 0)
			_buy_button.add_theme_stylebox_override("disabled", done_style)
			_buy_button.add_theme_color_override("font_disabled_color", Color("#2ED573"))
		elif run_mgr.can_buy_sticker(cost, _offered_sticker_id):
			_buy_button.disabled = false
			_buy_button.text = "Купить • %d" % cost
			_style_gold_button(_buy_button)
		else:
			_buy_button.disabled = true
			if run_mgr.is_case_full():
				_buy_button.text = "Кейс полон (3/3)"
			elif run_mgr.is_sticker_bought_in_stage(_offered_sticker_id):
				_buy_button.text = "Уже на этапе"
			else:
				_buy_button.text = "Нужно %d мон." % cost
			var dis := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 10, 0)
			_buy_button.add_theme_stylebox_override("disabled", dis)
			_buy_button.add_theme_color_override("font_disabled_color", Color("#6B7C93"))

	# Refresh Workshop Section (Plate, Whole Corner 3x1, Scraper)
	var plate_swatch := CubeLogic.get_color(_plate_color_id)
	var plate_acc := plate_swatch.lerp(Color.WHITE, 0.30)
	_plate_icon.set_tint_color(plate_swatch)
	(_plate_ui["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", _make_style(Color("#101720"), plate_acc, 2, 8, 0))
	(_plate_ui["title"] as Label).text = "Пластина: %s" % RunManager.get_color_display_name(_plate_color_id)
	(_plate_ui["title"] as Label).add_theme_color_override("font_color", plate_acc)
	(_plate_ui["desc"] as Label).text = "Перекрашивает 1 клетку на кубе в этот цвет."
	_refresh_workshop_button(
		_plate_ui["btn"] as Button,
		_plate_purchased,
		run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_PLATE, _last_cube_ref),
		RunManager.WORKSHOP_PLATE_COST,
		Color("#1B4F72"),
		Color("#2471A3"),
		Color("#74EBD5"),
		""
	)

	var corner_swatch := CubeLogic.get_color(_corner_color_id)
	var corner_acc := corner_swatch.lerp(Color.WHITE, 0.30)
	_corner_icon.set_tint_color(corner_swatch)
	(_corner_ui["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", _make_style(Color("#101720"), corner_acc, 2, 8, 0))
	(_corner_ui["title"] as Label).text = "Уголок 3×1: %s" % RunManager.get_color_display_name(_corner_color_id)
	(_corner_ui["title"] as Label).add_theme_color_override("font_color", corner_acc)
	(_corner_ui["desc"] as Label).text = "Красит все 3 наклейки одного угла в этот цвет."
	_refresh_workshop_button(
		_corner_ui["btn"] as Button,
		_corner_purchased,
		run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_CORNER, _last_cube_ref),
		RunManager.WORKSHOP_CORNER_COST,
		Color("#463912"),
		Color("#614F18"),
		Color("#F9CA24"),
		""
	)

	_scraper_icon.set_tint_color(Color("#FF9F43"))
	(_scraper_ui["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", _make_style(Color("#101720"), Color("#FF9F43"), 2, 8, 0))
	(_scraper_ui["title"] as Label).text = "Скребок"
	(_scraper_ui["title"] as Label).add_theme_color_override("font_color", Color("#FF9F43"))
	(_scraper_ui["desc"] as Label).text = "Снимает наклейку с куба в свободный слот Кейса."
	var scraper_disabled_reason := ""
	if run_mgr.is_case_full():
		scraper_disabled_reason = "Кейс полон"
	elif _last_cube_ref != null and not _last_cube_ref.has_any_cell_sticker():
		scraper_disabled_reason = "Нет накл."
	_refresh_workshop_button(
		_scraper_ui["btn"] as Button,
		_scraper_purchased,
		run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_SCRAPER, _last_cube_ref),
		RunManager.WORKSHOP_SCRAPER_COST,
		Color("#4D2B16"),
		Color("#6A3B1D"),
		Color("#FF9F43"),
		scraper_disabled_reason
	)

	# Refresh Pigment Slot
	var c_swatch := CubeLogic.get_color(_pigment_color_id)
	var c_accent := c_swatch.lerp(Color.WHITE, 0.30)
	_pigment_icon.set_tint_color(c_swatch)
	(_pigment_ui["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", _make_style(Color("#101720"), c_accent, 2, 10, 0))
	(_pigment_ui["title"] as Label).text = "Пигмент: %s" % RunManager.get_color_display_name(_pigment_color_id)
	(_pigment_ui["title"] as Label).add_theme_color_override("font_color", c_accent)
	var cur_c_lvl := run_mgr.get_color_level(_pigment_color_id)
	var next_c_lvl := cur_c_lvl if _pigment_purchased else (cur_c_lvl + 1)
	if _pigment_purchased:
		(_pigment_ui["desc"] as Label).text = "Ур. %d активен (+%d фишек, +%s× к комбинациям этого цвета)" % [
			cur_c_lvl,
			run_mgr.get_color_bonus_chips(_pigment_color_id),
			Scorer.format_mult(run_mgr.get_color_bonus_mult(_pigment_color_id)),
		]
	else:
		(_pigment_ui["desc"] as Label).text = "Ур. %d → Ур. %d: +%d фишек, +%s× к комбинациям этого цвета" % [
			cur_c_lvl,
			next_c_lvl,
			RunManager.COLOR_UPGRADE_CHIPS,
			Scorer.format_mult(RunManager.COLOR_UPGRADE_MULT),
		]
	_refresh_upgrade_button(_pigment_ui["btn"] as Button, _pigment_purchased, run_mgr.can_buy_upgrade(), RunManager.UPGRADE_COST)

	# Refresh Polish Slot
	var f_swatch := CubeLogic.get_color(_polish_face_color_id)
	var f_accent := f_swatch.lerp(Color.WHITE, 0.30)
	_polish_icon.set_tint_color(f_swatch)
	(_polish_ui["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", _make_style(Color("#101720"), f_accent, 2, 10, 0))
	(_polish_ui["title"] as Label).text = "Полироль: %s сторона" % RunManager.get_face_display_name(_polish_face_color_id)
	(_polish_ui["title"] as Label).add_theme_color_override("font_color", f_accent)
	var cur_f_lvl := run_mgr.get_face_level(_polish_face_color_id)
	if _polish_purchased:
		(_polish_ui["desc"] as Label).text = "Ур. %d активен (+%d фишек, +%s× к комбинациям на этой стороне)" % [
			cur_f_lvl,
			run_mgr.get_face_bonus_chips(_polish_face_color_id),
			Scorer.format_mult(run_mgr.get_face_bonus_mult(_polish_face_color_id)),
		]
	else:
		(_polish_ui["desc"] as Label).text = "Ур. %d → Ур. %d: +%d фишек, +%s× к любым комбинациям на этой стороне" % [
			cur_f_lvl,
			cur_f_lvl + 1,
			RunManager.FACE_UPGRADE_CHIPS,
			Scorer.format_mult(RunManager.FACE_UPGRADE_MULT),
		]
	_refresh_upgrade_button(_polish_ui["btn"] as Button, _polish_purchased, run_mgr.can_buy_upgrade(), RunManager.UPGRADE_COST)

	# Refresh Progressive Reroll button
	var rr_cost := run_mgr.shop_reroll_cost
	if run_mgr.can_reroll_shop():
		_reroll_button.disabled = false
		_reroll_button.text = "Реролл • %d мон." % rr_cost
		_style_button(_reroll_button, Color("#3B2854"), Color("#4E3570"), Color("#C084FC"))
	else:
		_reroll_button.disabled = true
		_reroll_button.text = "Реролл • %d мон." % rr_cost
		var dis_rr := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 10, 0)
		_reroll_button.add_theme_stylebox_override("disabled", dis_rr)
		_reroll_button.add_theme_color_override("font_disabled_color", Color("#6B7C93"))

	if notice != "":
		_status_label.text = notice
		_status_label.add_theme_color_override("font_color", Color("#2ED573"))

	if _boss_preview_box != null and _boss_preview_label != null:
		var preview_stage := (run_mgr.current_stage + 1) if run_mgr.is_boss_level() else run_mgr.current_stage
		var b_disp := run_mgr.get_boss_modifier_display(preview_stage, _last_cube_ref)
		var b_col: Color = b_disp["boss_color"]
		_boss_preview_swatch.color = b_col
		_boss_preview_box.add_theme_stylebox_override("panel", _make_style(b_col.lerp(Color("#121C28"), 0.86), b_col, 1, 10, 0))
		if bool(b_disp.get("has_modifier", false)):
			var tier_tag := "[%s]" % String(b_disp.get("tier_label", ""))
			_boss_preview_label.text = "Босс этапа %d (%s): %s %s %s — %s" % [
				preview_stage,
				String(b_disp["boss_name"]),
				String(b_disp["icon"]),
				String(b_disp["name"]),
				tier_tag,
				String(b_disp["desc"]),
			]
		else:
			_boss_preview_label.text = "Босс этапа %d (%s): %s" % [
				preview_stage,
				String(b_disp["boss_name"]),
				String(b_disp["desc"]),
			]
		_boss_preview_label.add_theme_color_override("font_color", b_col.lerp(Color.WHITE, 0.35))

	_rebuild_sell_section(run_mgr, _last_cube_ref)


func _rebuild_sell_section(run_mgr: RunManager, cube: CubeLogic) -> void:
	if _sell_list == null:
		return
	for ch in _sell_list.get_children():
		if ch != _sell_empty_label:
			ch.queue_free()

	var total_entries := 0
	var cube_entries := 0

	# 1. Case stickers
	for idx in range(run_mgr.sticker_case.size()):
		var item: Dictionary = run_mgr.sticker_case[idx]
		var sid := String(item.get("id", ""))
		var def := StickerManager.get_sticker_def(sid)
		var sell_p := StickerManager.get_sticker_sell_price(item)
		var short_n := String(def.get("name", "Наклейка"))
		var extra := "+1п" if sid == StickerManager.ID_MASOCHIST else ""
		var btn := Button.new()
		btn.name = "SellCase_%d" % idx
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 28)
		btn.add_theme_font_size_override("font_size", 11)
		btn.text = "%s %s [Кейс %d] +%dм%s" % [_get_sticker_emoji(sid), short_n, idx + 1, sell_p, extra]
		btn.tooltip_text = "Продать «%s» из Кейса за %d мон.%s" % [
			short_n,
			sell_p,
			" (+1 «Перемешать»)" if sid == StickerManager.ID_MASOCHIST else "",
		]
		var border_col := Color("#FF4D6D") if sid == StickerManager.ID_MASOCHIST else Color("#F9CA24")
		_style_button(btn, Color("#242936"), Color("#323B4E"), border_col)
		var captured_idx := idx
		btn.pressed.connect(func() -> void:
			sell_case_sticker_requested.emit(captured_idx)
		)
		_sell_list.add_child(btn)
		total_entries += 1

	# 2. Cube stickers
	if cube != null:
		const FACE_TAGS := ["U", "D", "F", "B", "L", "R"]
		for f in range(CubeLogic.FACE_COUNT):
			for ci in range(CubeLogic.CELLS_PER_FACE):
				var st := cube.get_cell_sticker(f, ci)
				if st.is_empty():
					continue
				var sid := String(st.get("id", ""))
				var def := StickerManager.get_sticker_def(sid)
				var sell_p := StickerManager.get_sticker_sell_price(st)
				var short_n := String(def.get("name", "Наклейка"))
				var dur := "" if StickerManager.is_sticker_permanent(st) else (" (%dх)" % int(st.get("timer", 0)))
				var extra := "+1п" if sid == StickerManager.ID_MASOCHIST else ""
				var btn := Button.new()
				btn.name = "SellCube_%d_%d" % [f, ci]
				btn.focus_mode = Control.FOCUS_NONE
				btn.custom_minimum_size = Vector2(0, 28)
				btn.add_theme_font_size_override("font_size", 11)
				btn.text = "%s %s (%s.%d)%s +%dм%s" % [_get_sticker_emoji(sid), short_n, FACE_TAGS[f], ci + 1, dur, sell_p, extra]
				btn.tooltip_text = "Продать «%s» с куба (%s) за %d мон.%s" % [
					short_n,
					CubeLogic.FACE_NAMES[f],
					sell_p,
					" (+1 «Перемешать»)" if sid == StickerManager.ID_MASOCHIST else "",
				]
				var border_col := Color("#FF4D6D") if sid == StickerManager.ID_MASOCHIST else Color("#74EBD5")
				_style_button(btn, Color("#1D2D3E"), Color("#294159"), border_col)
				var cf := f
				var cidx := ci
				btn.pressed.connect(func() -> void:
					sell_cube_sticker_requested.emit(cf, cidx)
				)
				_sell_list.add_child(btn)
				total_entries += 1
				cube_entries += 1

	_sell_empty_label.visible = (total_entries == 0)
	if _sell_cube_pick_btn != null:
		if cube_entries > 0:
			_sell_cube_pick_btn.disabled = false
			_style_button(_sell_cube_pick_btn, Color("#3B2B14"), Color("#543D1C"), Color("#F9CA24"))
		else:
			_sell_cube_pick_btn.disabled = true
			var dis := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 8, 0)
			_sell_cube_pick_btn.add_theme_stylebox_override("disabled", dis)
			_sell_cube_pick_btn.add_theme_color_override("font_disabled_color", Color("#6B7C93"))


func _get_sticker_emoji(sid: String) -> String:
	match sid:
		StickerManager.ID_ROOK:
			return "♜"
		StickerManager.ID_BISHOP:
			return "♝"
		StickerManager.ID_LIGHTNING:
			return "⚡"
		StickerManager.ID_PRISM:
			return "💎"
		StickerManager.ID_BOMB:
			return "💣"
		StickerManager.ID_MASOCHIST:
			return "🎭"
		StickerManager.ID_DOUBLET:
			return "🎲"
		_:
			return "★"


func _refresh_upgrade_button(btn: Button, purchased: bool, can_afford: bool, cost: int) -> void:
	if purchased:
		btn.disabled = true
		btn.text = "Куплено"
		var done_style := _make_style(Color("#152B24"), Color("#2ED573"), 1, 8, 0)
		btn.add_theme_stylebox_override("disabled", done_style)
		btn.add_theme_color_override("font_disabled_color", Color("#2ED573"))
	elif can_afford:
		btn.disabled = false
		btn.text = "Купить • %d" % cost
		_style_button(btn, Color("#1B4F72"), Color("#2471A3"), Color("#74EBD5"))
	else:
		btn.disabled = true
		btn.text = "Нужно %d" % cost
		var dis := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 8, 0)
		btn.add_theme_stylebox_override("disabled", dis)
		btn.add_theme_color_override("font_disabled_color", Color("#6B7C93"))


func _refresh_workshop_button(
	btn: Button,
	purchased: bool,
	can_use: bool,
	cost: int,
	bg: Color,
	hover: Color,
	border: Color,
	disabled_reason: String
) -> void:
	if purchased:
		btn.disabled = true
		btn.text = "Применено"
		var done_style := _make_style(Color("#152B24"), Color("#2ED573"), 1, 8, 0)
		btn.add_theme_stylebox_override("disabled", done_style)
		btn.add_theme_color_override("font_disabled_color", Color("#2ED573"))
	elif can_use:
		btn.disabled = false
		btn.text = "Выбрать • %d" % cost
		_style_button(btn, bg, hover, border)
	else:
		btn.disabled = true
		btn.text = disabled_reason if disabled_reason != "" else ("Нужно %d" % cost)
		var dis := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 8, 0)
		btn.add_theme_stylebox_override("disabled", dis)
		btn.add_theme_color_override("font_disabled_color", Color("#6B7C93"))


func close_shop() -> void:
	visible = false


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
	btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#F9CA24"), 2, 10, 3))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.2), border, 2, 10, 0))


func _style_gold_button(btn: Button) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_color_override("font_color", Color("#0F172A"))
	btn.add_theme_color_override("font_hover_color", Color("#090D16"))
	btn.add_theme_color_override("font_pressed_color", Color("#090D16"))
	btn.add_theme_stylebox_override("normal", _make_style(Color("#F9CA24"), Color("#FFF3B0"), 2, 10, 3))
	btn.add_theme_stylebox_override("hover", _make_style(Color("#FFE066"), Color("#FFFFFF"), 2, 10, 4))
	btn.add_theme_stylebox_override("pressed", _make_style(Color("#D4A017"), Color("#F9CA24"), 2, 10, 1))


class _StickerShopIcon extends Control:
	var _sticker_id: String = StickerManager.ID_ROOK

	func set_sticker(sticker_id: String) -> void:
		_sticker_id = sticker_id
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		match _sticker_id:
			StickerManager.ID_ROOK:
				var tower := PackedVector2Array([
					c + Vector2(-14, -20),
					c + Vector2(-7, -20),
					c + Vector2(-7, -13),
					c + Vector2(-3, -13),
					c + Vector2(-3, -20),
					c + Vector2(3, -20),
					c + Vector2(3, -13),
					c + Vector2(7, -13),
					c + Vector2(7, -20),
					c + Vector2(14, -20),
					c + Vector2(14, -8),
					c + Vector2(10, -4),
					c + Vector2(11, 13),
					c + Vector2(16, 17),
					c + Vector2(16, 22),
					c + Vector2(-16, 22),
					c + Vector2(-16, 17),
					c + Vector2(-11, 13),
					c + Vector2(-10, -4),
					c + Vector2(-14, -8),
				])
				draw_polyline(tower + PackedVector2Array([tower[0]]), Color("#080C12"), 3.6, true)
				draw_colored_polygon(tower, Color("#94E2FF"))
			StickerManager.ID_BISHOP:
				draw_circle(c + Vector2(0, -19), 4.0, Color("#2ED573"))
				var mitre := PackedVector2Array([
					c + Vector2(0, -15),
					c + Vector2(11, -3),
					c + Vector2(9, 12),
					c + Vector2(15, 17),
					c + Vector2(15, 22),
					c + Vector2(-15, 22),
					c + Vector2(-15, 17),
					c + Vector2(-9, 12),
					c + Vector2(-11, -3),
				])
				draw_polyline(mitre + PackedVector2Array([mitre[0]]), Color("#080C12"), 3.6, true)
				draw_colored_polygon(mitre, Color("#2ED573"))
				draw_line(c + Vector2(-5, -7), c + Vector2(6, 4), Color("#0B1016"), 2.8, true)
			StickerManager.ID_PRISM:
				var outer := PackedVector2Array([
					c + Vector2(0, -23),
					c + Vector2(19, 0),
					c + Vector2(0, 23),
					c + Vector2(-19, 0),
				])
				draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#080C12"), 3.8, true)
				draw_colored_polygon(PackedVector2Array([c, outer[0], outer[1]]), Color("#E0B0FF"))
				draw_colored_polygon(PackedVector2Array([c, outer[1], outer[2]]), Color("#74EBD5"))
				draw_colored_polygon(PackedVector2Array([c, outer[2], outer[3]]), Color("#C084FC"))
				draw_colored_polygon(PackedVector2Array([c, outer[3], outer[0]]), Color("#FF9FF3"))
				draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#FFFFFF", 0.75), 1.6, true)
				_draw_timer_pill(c + Vector2(19, 19), str(StickerManager.PRISM_LIFETIME), Color("#C084FC"))
			StickerManager.ID_BOMB:
				var bc := c + Vector2(-2, 4)
				draw_circle(bc, 17.0, Color("#080C12"))
				draw_circle(bc, 14.5, Color("#242B35"))
				draw_arc(bc + Vector2(-4, -4), 8.5, PI * 1.05, PI * 1.65, 10, Color("#95A5A6", 0.55), 2.4, true)
				var cap := PackedVector2Array([
					bc + Vector2(4, -14),
					bc + Vector2(11, -17),
					bc + Vector2(14, -12),
					bc + Vector2(7, -9),
				])
				draw_polyline(cap + PackedVector2Array([cap[0]]), Color("#080C12"), 2.4, true)
				draw_colored_polygon(cap, Color("#636E72"))
				var fuse := PackedVector2Array([
					bc + Vector2(10, -14),
					bc + Vector2(15, -21),
					bc + Vector2(21, -19),
				])
				draw_polyline(fuse, Color("#B2BEC3"), 2.6, true)
				var spark := bc + Vector2(21, -19)
				draw_circle(spark, 6.2, Color("#FF6B6B", 0.45))
				draw_circle(spark, 4.2, Color("#FF9F43"))
				draw_circle(spark, 2.2, Color("#FFF3B0"))
				_draw_timer_pill(c + Vector2(19, 19), str(StickerManager.BOMB_LIFETIME), Color("#FF9F43"))
			StickerManager.ID_MASOCHIST:
				var heart := PackedVector2Array([
					c + Vector2(0, -8),
					c + Vector2(9, -21),
					c + Vector2(20, -17),
					c + Vector2(22, -4),
					c + Vector2(14, 4),
					c + Vector2(20, 10),
					c + Vector2(0, 22),
					c + Vector2(-20, 10),
					c + Vector2(-14, 4),
					c + Vector2(-22, -4),
					c + Vector2(-20, -17),
					c + Vector2(-9, -21),
				])
				draw_polyline(heart + PackedVector2Array([heart[0]]), Color("#080C12"), 3.6, true)
				draw_colored_polygon(heart, Color("#FF4D6D"))
				draw_polyline(heart + PackedVector2Array([heart[0]]), Color("#FFB3C1", 0.8), 1.4, true)
				draw_circle(c + Vector2(-8, -7), 2.8, Color("#0F172A"))
				draw_circle(c + Vector2(8, -7), 2.8, Color("#0F172A"))
				draw_line(c + Vector2(-6, 5), c + Vector2(6, 5), Color("#0F172A"), 2.4, true)
			StickerManager.ID_DOUBLET:
				var die1 := Rect2(c + Vector2(-21, -21), Vector2(23, 23))
				var die2 := Rect2(c + Vector2(-2, -2), Vector2(23, 23))
				draw_rect(die1, Color("#080C12"), true)
				draw_rect(die1.grow(-1.5), Color("#F8FAFC"), true)
				draw_rect(die1.grow(-1.5), Color("#74EBD5"), false, 1.8)
				draw_circle(c + Vector2(-15, -15), 2.5, Color("#0F172A"))
				draw_circle(c + Vector2(-4, -4), 2.5, Color("#0F172A"))
				draw_rect(die2, Color("#080C12"), true)
				draw_rect(die2.grow(-1.5), Color("#F8FAFC"), true)
				draw_rect(die2.grow(-1.5), Color("#74EBD5"), false, 1.8)
				draw_circle(c + Vector2(4, 4), 2.5, Color("#0F172A"))
				draw_circle(c + Vector2(15, 15), 2.5, Color("#0F172A"))
			_:
				var bolt := PackedVector2Array([
					c + Vector2(6, -24),
					c + Vector2(-15, 2),
					c + Vector2(-2, 2),
					c + Vector2(-9, 24),
					c + Vector2(15, -3),
					c + Vector2(2, -3),
				])
				draw_polyline(bolt + PackedVector2Array([bolt[0]]), Color("#080C12"), 4.0, true)
				draw_colored_polygon(bolt, Color("#FFE600"))
				_draw_timer_pill(c + Vector2(19, 19), str(StickerManager.LIGHTNING_LIFETIME), Color("#FFE600"))

	func _draw_timer_pill(bp: Vector2, txt: String, col: Color) -> void:
		var font := ThemeDB.fallback_font
		if font == null:
			return
		draw_circle(bp, 10.5, Color("#0B1016"))
		draw_arc(bp, 10.5, 0.0, TAU, 16, col, 1.6, true)
		var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		draw_string(font, bp + Vector2(-ts.x * 0.5, ts.y * 0.34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)


class _PigmentShopIcon extends Control:
	var _color := Color("#0BE881")

	func set_tint_color(c: Color) -> void:
		_color = c
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var drop := PackedVector2Array([
			c + Vector2(0, -21),
			c + Vector2(15, 2),
			c + Vector2(10, 16),
			c + Vector2(0, 21),
			c + Vector2(-10, 16),
			c + Vector2(-15, 2),
		])
		draw_colored_polygon(drop, _color)
		draw_polyline(drop + PackedVector2Array([drop[0]]), Color("#080C12"), 3.0, true)
		var glint := PackedVector2Array([
			c + Vector2(-6, -3),
			c + Vector2(-2, -10),
			c + Vector2(-1, -1),
		])
		draw_colored_polygon(glint, Color(1, 1, 1, 0.60))


class _PolishShopIcon extends Control:
	var _color := Color("#FF3F34")

	func set_tint_color(c: Color) -> void:
		_color = c
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var frame := Rect2(c - Vector2(20, 20), Vector2(40, 40))
		draw_rect(frame, Color("#0B1016"), true)
		draw_rect(frame, _color.lightened(0.2), false, 2.0)
		for gy in range(3):
			for gx in range(3):
				var cell := Rect2(c + Vector2(-16 + gx * 11, -16 + gy * 11), Vector2(10, 10))
				var fill := _color if (gx == 1 and gy == 1) else _color.darkened(0.55)
				draw_rect(cell, fill, true)
		var sp := c + Vector2(14, -14)
		draw_line(sp + Vector2(-5, 0), sp + Vector2(5, 0), Color("#FFFFFF"), 2.0)
		draw_line(sp + Vector2(0, -5), sp + Vector2(0, 5), Color("#FFFFFF"), 2.0)


class _WorkshopShopIcon extends Control:
	var _mode: String = RunManager.WORKSHOP_PLATE
	var _color := Color("#3B82F6")

	func set_mode(mode: String) -> void:
		_mode = mode
		queue_redraw()

	func set_tint_color(c: Color) -> void:
		_color = c
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		match _mode:
			RunManager.WORKSHOP_PLATE:
				var q := PackedVector2Array([
					c + Vector2(0, -14),
					c + Vector2(14, 0),
					c + Vector2(0, 14),
					c + Vector2(-14, 0),
				])
				draw_colored_polygon(q, _color)
				draw_polyline(q + PackedVector2Array([q[0]]), Color("#080C12"), 2.6, true)
				draw_polyline(q + PackedVector2Array([q[0]]), _color.lightened(0.4), 1.2, true)
			RunManager.WORKSHOP_CORNER:
				var top_f := PackedVector2Array([c + Vector2(0, -16), c + Vector2(14, -8), c + Vector2(0, 0), c + Vector2(-14, -8)])
				var left_f := PackedVector2Array([c + Vector2(-14, -8), c + Vector2(0, 0), c + Vector2(0, 16), c + Vector2(-14, 8)])
				var right_f := PackedVector2Array([c + Vector2(0, 0), c + Vector2(14, -8), c + Vector2(14, 8), c + Vector2(0, 16)])
				draw_colored_polygon(top_f, _color)
				draw_colored_polygon(left_f, _color.darkened(0.16))
				draw_colored_polygon(right_f, _color.darkened(0.30))
				for poly: PackedVector2Array in [top_f, left_f, right_f]:
					draw_polyline(poly + PackedVector2Array([poly[0]]), Color("#080C12"), 1.8, true)
			_:
				var handle := PackedVector2Array([c + Vector2(3, -15), c + Vector2(12, -10), c + Vector2(4, 2), c + Vector2(-4, -3)])
				var blade := PackedVector2Array([c + Vector2(-8, -5), c + Vector2(5, 3), c + Vector2(-4, 15), c + Vector2(-16, 7)])
				draw_colored_polygon(handle, Color("#FF9F43"))
				draw_polyline(handle + PackedVector2Array([handle[0]]), Color("#080C12"), 2.0, true)
				draw_colored_polygon(blade, Color("#E2E8F0"))
				draw_polyline(blade + PackedVector2Array([blade[0]]), Color("#080C12"), 2.0, true)
				draw_line(c + Vector2(-13, 8), c + Vector2(-5, 14), Color("#74EBD5"), 2.2, true)
