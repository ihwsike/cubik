class_name ShopPanel
extends Control
## Between-level 1930s Vintage Speedcuber Kiosk ("Лавка спидкубера"):
## striped wavy cloth awning, timber display shelves with compact showcase items,
## and click-to-inspect countertop panel for full descriptions and purchase.

signal buy_requested(sticker_id: String)
signal pigment_buy_requested(color_id: int)
signal polish_buy_requested(face_color_id: int)
signal workshop_pick_requested(tool_id: String, color_id: int)
signal scraper_buy_requested
signal tool_buy_requested(tool_id: String)
signal tool_slot_use_requested(slot_index: int)
signal sell_case_sticker_requested(slot_index: int)
signal reroll_requested
signal continue_requested

const CATEGORY_KEYS: Array[String] = ["stickers", "paint", "tools", "parts"]
const CATEGORY_TITLES: Dictionary = {
	"stickers": "НАКЛЕЙКИ",
	"paint": "КРАСКА",
	"tools": "ИНСТРУМЕНТЫ",
	"parts": "ДЕТАЛИ",
}

var _card: PanelContainer
var _coins_label: Label
var _case_label: Label
var _reroll_button: Button
var _continue_button: Button
var _status_label: Label

# Interactive shelf showcase slots (category_key -> Dictionary of nodes)
var _shelf_slots: Dictionary = {}
var _selected_item_key: String = "stickers"
var _last_run_mgr: RunManager = null
var _last_cube_ref: CubeLogic = null

# Countertop Inspector Panel (expanded details + single buy button for clicked item)
var _insp_card: PanelContainer
var _insp_icon_box: PanelContainer
var _insp_icon_holder: Control
var _insp_title_label: Label
var _insp_rarity_badge: PanelContainer
var _insp_rarity_label: Label
var _insp_desc_label: Label
var _insp_note_label: Label
var _insp_buy_button: Button

var _insp_sticker_icon: _StickerShopIcon
var _insp_pigment_icon: _PigmentShopIcon
var _insp_polish_icon: _PolishShopIcon
var _insp_plate_icon: _WorkshopShopIcon
var _insp_corner_icon: _WorkshopShopIcon
var _insp_scraper_icon: _WorkshopShopIcon
var _insp_tweezers_icon: _WorkshopShopIcon

var _boss_preview_box: PanelContainer
var _boss_preview_swatch: ColorRect
var _boss_preview_label: Label
var _sell_box: PanelContainer
var _sell_list: HFlowContainer
var _sell_empty_label: Label
var _sell_cube_pick_btn: Button

var _offered_sticker_id: String = StickerManager.ID_ROOK
var _offered_paint_kind: String = "pigment" # "pigment" (~50%) or "plate" (~50%)
var _offered_tool_id: String = RunManager.WORKSHOP_SCRAPER # "scraper" (4 coins) or "tweezers" (5 coins)
var _offered_part_kind: String = "polish"   # "polish" (~78%) or "corner" (~22%, РЕДКАЯ ДЕТАЛЬ)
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
var _tweezers_purchased: bool = false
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
	backdrop.color = VintageTheme.BACKDROP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	# Outer Kiosk Cabinet Frame (strict fixed size so switching items never jumps layout)
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.custom_minimum_size = Vector2(1068, 580)
	_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 2, 12))
	center.add_child(_card)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 0)
	_card.add_child(outer_vbox)

	# --- 1. Striped 1930s Fabric Awning + Signboard Header ---
	var awning_wrap := Control.new()
	awning_wrap.name = "AwningHeader"
	awning_wrap.custom_minimum_size = Vector2(0, 74)
	awning_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(awning_wrap)

	var awning_art := _KioskAwningControl.new()
	awning_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	awning_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	awning_wrap.add_child(awning_art)

	var hdr_margin := MarginContainer.new()
	hdr_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	hdr_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_margin.add_theme_constant_override("margin_left", 18)
	hdr_margin.add_theme_constant_override("margin_right", 18)
	hdr_margin.add_theme_constant_override("margin_top", 8)
	hdr_margin.add_theme_constant_override("margin_bottom", 28)
	awning_wrap.add_child(hdr_margin)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_margin.add_child(header)

	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(left_spacer)

	# Mounted Wooden Signboard Plaque
	var sign_plaque := PanelContainer.new()
	sign_plaque.name = "KioskSignPlaque"
	sign_plaque.add_theme_stylebox_override("panel", VintageTheme.make_style(Color("#3C2415")))
	header.add_child(sign_plaque)

	var sign_pad := MarginContainer.new()
	sign_pad.add_theme_constant_override("margin_left", 22)
	sign_pad.add_theme_constant_override("margin_right", 22)
	sign_pad.add_theme_constant_override("margin_top", 4)
	sign_pad.add_theme_constant_override("margin_bottom", 4)
	sign_plaque.add_child(sign_pad)

	var title := Label.new()
	title.text = "ЛАВКА СПИДКУБЕРА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", VintageTheme.FONT_NUMBER)
	title.add_theme_font_size_override("font_size", VintageTheme.SIZE_XL)
	title.add_theme_color_override("font_color", Color("#FCE6A8"))
	sign_pad.add_child(title)

	var right_pills := HBoxContainer.new()
	right_pills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pills.alignment = BoxContainer.ALIGNMENT_END
	right_pills.add_theme_constant_override("separation", 8)
	header.add_child(right_pills)

	var coins_pill := PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 2, 8))
	right_pills.add_child(coins_pill)

	var coins_pad := MarginContainer.new()
	coins_pad.add_theme_constant_override("margin_left", 10)
	coins_pad.add_theme_constant_override("margin_right", 10)
	coins_pad.add_theme_constant_override("margin_top", 3)
	coins_pad.add_theme_constant_override("margin_bottom", 3)
	coins_pill.add_child(coins_pad)

	_coins_label = Label.new()
	_coins_label.text = "Монеты: 4"
	_coins_label.add_theme_font_override("font", VintageTheme.FONT_BOLD)
	_coins_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_M)
	_coins_label.add_theme_color_override("font_color", VintageTheme.INK_GOLD)
	coins_pad.add_child(_coins_label)

	var case_pill := PanelContainer.new()
	case_pill.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 2, 8))
	right_pills.add_child(case_pill)

	var case_pad := MarginContainer.new()
	case_pad.add_theme_constant_override("margin_left", 10)
	case_pad.add_theme_constant_override("margin_right", 10)
	case_pad.add_theme_constant_override("margin_top", 3)
	case_pad.add_theme_constant_override("margin_bottom", 3)
	case_pill.add_child(case_pad)

	_case_label = Label.new()
	_case_label.text = "Кейс: 0 / 3"
	_case_label.add_theme_font_override("font", VintageTheme.FONT_BOLD)
	_case_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_M)
	_case_label.add_theme_color_override("font_color", VintageTheme.INK_TEAL)
	case_pad.add_child(_case_label)

	# --- 2. Main Kiosk Body: Timber Shelves + Interactive Counter Inspector ---
	var body_pad := MarginContainer.new()
	body_pad.add_theme_constant_override("margin_left", 16)
	body_pad.add_theme_constant_override("margin_right", 16)
	body_pad.add_theme_constant_override("margin_top", 8)
	body_pad.add_theme_constant_override("margin_bottom", 16)
	outer_vbox.add_child(body_pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	body_pad.add_child(vbox)

	var main_row := HBoxContainer.new()
	main_row.name = "KioskMainRow"
	main_row.add_theme_constant_override("separation", 12)
	vbox.add_child(main_row)

	# LEFT ZONE: Timber Display Case with 2 Wooden Shelves (4 signed category slots)
	var showcase_cabinet := PanelContainer.new()
	showcase_cabinet.name = "WoodenShowcaseCabinet"
	showcase_cabinet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	showcase_cabinet.size_flags_vertical = Control.SIZE_FILL
	showcase_cabinet.custom_minimum_size = Vector2(656, 348)
	showcase_cabinet.add_theme_stylebox_override("panel", VintageTheme.make_style(Color("#5E3A20"), VintageTheme.INK, 2, 12))
	main_row.add_child(showcase_cabinet)

	var wood_bg := _TimberCabinetBackground.new()
	wood_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	showcase_cabinet.add_child(wood_bg)

	var cab_pad := MarginContainer.new()
	cab_pad.add_theme_constant_override("margin_left", 14)
	cab_pad.add_theme_constant_override("margin_right", 14)
	cab_pad.add_theme_constant_override("margin_top", 8)
	cab_pad.add_theme_constant_override("margin_bottom", 10)
	showcase_cabinet.add_child(cab_pad)

	var shelves_vbox := VBoxContainer.new()
	shelves_vbox.add_theme_constant_override("separation", 5)
	cab_pad.add_child(shelves_vbox)

	var shelf1_row := HBoxContainer.new()
	shelf1_row.add_theme_constant_override("separation", 12)
	shelves_vbox.add_child(shelf1_row)

	_shelf_slots["stickers"] = _build_shelf_slot(shelf1_row, "stickers", {
		"sticker": _StickerShopIcon.new(),
	})
	var plate_ic := _WorkshopShopIcon.new()
	plate_ic.set_mode(RunManager.WORKSHOP_PLATE)
	_shelf_slots["paint"] = _build_shelf_slot(shelf1_row, "paint", {
		"pigment": _PigmentShopIcon.new(),
		"plate": plate_ic,
	})

	# Wooden Shelf Ledge 1
	shelves_vbox.add_child(_WoodenShelfLedge.new())

	var shelf2_row := HBoxContainer.new()
	shelf2_row.add_theme_constant_override("separation", 12)
	shelves_vbox.add_child(shelf2_row)

	var scraper_ic := _WorkshopShopIcon.new()
	scraper_ic.set_mode(RunManager.WORKSHOP_SCRAPER)
	var tweezers_ic := _WorkshopShopIcon.new()
	tweezers_ic.set_mode(RunManager.WORKSHOP_TWEEZERS)
	_shelf_slots["tools"] = _build_shelf_slot(shelf2_row, "tools", {
		"scraper": scraper_ic,
		"tweezers": tweezers_ic,
	})
	var corner_ic := _WorkshopShopIcon.new()
	corner_ic.set_mode(RunManager.WORKSHOP_CORNER)
	_shelf_slots["parts"] = _build_shelf_slot(shelf2_row, "parts", {
		"polish": _PolishShopIcon.new(),
		"corner": corner_ic,
	})

	# Wooden Shelf Ledge 2
	shelves_vbox.add_child(_WoodenShelfLedge.new())

	# RIGHT ZONE: Interactive Counter Inspector + Boss Preview (strict fixed dimensions)
	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(368, 348)
	right_col.size_flags_vertical = Control.SIZE_FILL
	right_col.add_theme_constant_override("separation", 8)
	main_row.add_child(right_col)

	_insp_card = PanelContainer.new()
	_insp_card.name = "CounterInspectorCard"
	_insp_card.custom_minimum_size = Vector2(368, 252)
	_insp_card.size_flags_vertical = Control.SIZE_FILL
	_insp_card.add_theme_stylebox_override("panel", VintageTheme.make_flat(VintageTheme.PARCHMENT_INNER, 10))
	right_col.add_child(_insp_card)

	var insp_pad := MarginContainer.new()
	insp_pad.add_theme_constant_override("margin_left", 14)
	insp_pad.add_theme_constant_override("margin_right", 14)
	insp_pad.add_theme_constant_override("margin_top", 8)
	insp_pad.add_theme_constant_override("margin_bottom", 10)
	_insp_card.add_child(insp_pad)

	var insp_vbox := VBoxContainer.new()
	insp_vbox.add_theme_constant_override("separation", 6)
	insp_pad.add_child(insp_vbox)

	var insp_hdr := HBoxContainer.new()
	insp_hdr.custom_minimum_size = Vector2(0, 58)
	insp_hdr.add_theme_constant_override("separation", 10)
	insp_vbox.add_child(insp_hdr)

	_insp_icon_box = PanelContainer.new()
	_insp_icon_box.custom_minimum_size = Vector2(56, 56)
	_insp_icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_insp_icon_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 10, false))
	insp_hdr.add_child(_insp_icon_box)

	_insp_icon_holder = Control.new()
	_insp_icon_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_insp_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_insp_icon_box.add_child(_insp_icon_holder)

	_insp_sticker_icon = _StickerShopIcon.new()
	_insp_pigment_icon = _PigmentShopIcon.new()
	_insp_polish_icon = _PolishShopIcon.new()
	_insp_plate_icon = _WorkshopShopIcon.new()
	_insp_plate_icon.set_mode(RunManager.WORKSHOP_PLATE)
	_insp_corner_icon = _WorkshopShopIcon.new()
	_insp_corner_icon.set_mode(RunManager.WORKSHOP_CORNER)
	_insp_scraper_icon = _WorkshopShopIcon.new()
	_insp_scraper_icon.set_mode(RunManager.WORKSHOP_SCRAPER)
	_insp_tweezers_icon = _WorkshopShopIcon.new()
	_insp_tweezers_icon.set_mode(RunManager.WORKSHOP_TWEEZERS)
	for ic: Control in [_insp_sticker_icon, _insp_pigment_icon, _insp_polish_icon, _insp_plate_icon, _insp_corner_icon, _insp_scraper_icon, _insp_tweezers_icon]:
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.visible = false
		_insp_icon_holder.add_child(ic)

	var insp_title_col := VBoxContainer.new()
	insp_title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	insp_title_col.add_theme_constant_override("separation", 4)
	insp_hdr.add_child(insp_title_col)

	_insp_title_label = Label.new()
	_insp_title_label.custom_minimum_size = Vector2(268, 22)
	_insp_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_insp_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_insp_title_label.add_theme_font_override("font", VintageTheme.FONT_BOLD)
	_insp_title_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_L)
	_insp_title_label.add_theme_color_override("font_color", VintageTheme.INK_DEEP)
	insp_title_col.add_child(_insp_title_label)

	var badges_row := HBoxContainer.new()
	badges_row.custom_minimum_size = Vector2(0, 22)
	badges_row.add_theme_constant_override("separation", 6)
	insp_title_col.add_child(badges_row)

	_insp_rarity_badge = PanelContainer.new()
	badges_row.add_child(_insp_rarity_badge)
	var ir_pad := MarginContainer.new()
	ir_pad.add_theme_constant_override("margin_left", 7)
	ir_pad.add_theme_constant_override("margin_right", 7)
	ir_pad.add_theme_constant_override("margin_top", 2)
	ir_pad.add_theme_constant_override("margin_bottom", 2)
	_insp_rarity_badge.add_child(ir_pad)
	_insp_rarity_label = Label.new()
	_insp_rarity_label.add_theme_font_override("font", VintageTheme.FONT_BOLD)
	_insp_rarity_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	ir_pad.add_child(_insp_rarity_label)

	var insp_rule := ColorRect.new()
	insp_rule.custom_minimum_size = Vector2(0, 1)
	insp_rule.color = Color(VintageTheme.INK, 0.28)
	insp_vbox.add_child(insp_rule)

	_insp_desc_label = Label.new()
	_insp_desc_label.custom_minimum_size = Vector2(336, 72)
	_insp_desc_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_insp_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc_label.clip_text = true
	_insp_desc_label.add_theme_font_override("font", VintageTheme.FONT_TEXT)
	_insp_desc_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	_insp_desc_label.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	insp_vbox.add_child(_insp_desc_label)

	_insp_note_label = Label.new()
	_insp_note_label.custom_minimum_size = Vector2(336, 28)
	_insp_note_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_insp_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_note_label.clip_text = true
	_insp_note_label.add_theme_font_override("font", VintageTheme.FONT_TEXT)
	_insp_note_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	_insp_note_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	insp_vbox.add_child(_insp_note_label)

	_insp_buy_button = Button.new()
	_insp_buy_button.name = "InspectorBuyButton"
	_insp_buy_button.custom_minimum_size = Vector2(0, 40)
	_insp_buy_button.focus_mode = Control.FOCUS_NONE
	_insp_buy_button.add_theme_font_override("font", VintageTheme.FONT_BOLD)
	_insp_buy_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_L)
	_insp_buy_button.pressed.connect(_on_inspector_buy_pressed)
	insp_vbox.add_child(_insp_buy_button)

	# Boss Preview Box cleanly below Inspector (locked height so text changes never resize Shop)
	_boss_preview_box = PanelContainer.new()
	_boss_preview_box.name = "BossPreviewCard"
	_boss_preview_box.custom_minimum_size = Vector2(368, 88)
	_boss_preview_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_col.add_child(_boss_preview_box)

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
	_boss_preview_label.custom_minimum_size = Vector2(320, 74)
	_boss_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_preview_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_preview_label.clip_text = true
	_boss_preview_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	_boss_preview_label.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	bp_row.add_child(_boss_preview_label)

	# --- 3. Compact Sell Stickers Bar (locked height) ---
	_sell_box = PanelContainer.new()
	_sell_box.name = "SellStickersCard"
	_sell_box.custom_minimum_size = Vector2(0, 44)
	_sell_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_sell_box.add_theme_stylebox_override("panel", VintageTheme.make_flat(VintageTheme.PARCHMENT_INNER, 10))
	vbox.add_child(_sell_box)

	var sell_pad := MarginContainer.new()
	sell_pad.add_theme_constant_override("margin_left", 12)
	sell_pad.add_theme_constant_override("margin_right", 12)
	sell_pad.add_theme_constant_override("margin_top", 5)
	sell_pad.add_theme_constant_override("margin_bottom", 5)
	_sell_box.add_child(sell_pad)

	var sell_row := HBoxContainer.new()
	sell_row.add_theme_constant_override("separation", 12)
	sell_pad.add_child(sell_row)

	var sell_title := Label.new()
	sell_title.text = "Продать за полцены:"
	sell_title.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	sell_title.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	sell_row.add_child(sell_title)

	_sell_list = HFlowContainer.new()
	_sell_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_list.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sell_list.add_theme_constant_override("h_separation", 8)
	sell_row.add_child(_sell_list)

	_sell_empty_label = Label.new()
	_sell_empty_label.text = "кейс пуст"
	_sell_empty_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	_sell_empty_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	_sell_list.add_child(_sell_empty_label)

	_sell_cube_pick_btn = Button.new()
	_sell_cube_pick_btn.name = "UseToolScraperButton"
	_sell_cube_pick_btn.text = "Использовать Скребок (0/2)"
	_sell_cube_pick_btn.focus_mode = Control.FOCUS_NONE
	_sell_cube_pick_btn.custom_minimum_size = Vector2(215, 28)
	_sell_cube_pick_btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	_sell_cube_pick_btn.pressed.connect(func() -> void:
		tool_slot_use_requested.emit(0)
	)
	sell_row.add_child(_sell_cube_pick_btn)

	# Status + Footer Actions (locked height so text changes never resize Shop)
	_status_label = Label.new()
	_status_label.custom_minimum_size = Vector2(0, 18)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
	_status_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	vbox.add_child(_status_label)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	vbox.add_child(footer)

	_reroll_button = Button.new()
	_reroll_button.name = "RerollButton"
	_reroll_button.custom_minimum_size = Vector2(220, 38)
	_reroll_button.focus_mode = Control.FOCUS_NONE
	_reroll_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_M)
	_reroll_button.text = "Реролл • 1"
	_reroll_button.pressed.connect(func() -> void:
		reroll_requested.emit()
	)
	footer.add_child(_reroll_button)

	_continue_button = Button.new()
	_continue_button.name = "ContinueButton"
	_continue_button.custom_minimum_size = Vector2(260, 38)
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_L)
	_continue_button.text = "Следующий уровень"
	_style_button(_continue_button, VintageTheme.EMERALD, VintageTheme.EMERALD_LIGHT, VintageTheme.INK)
	_continue_button.pressed.connect(func() -> void:
		close_shop()
		continue_requested.emit()
	)
	footer.add_child(_continue_button)


func _build_shelf_slot(parent_row: HBoxContainer, category_key: String, icon_map: Dictionary) -> Dictionary:
	var slot_wrap := Control.new()
	slot_wrap.name = "ShelfSlotWrap_%s" % category_key
	slot_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_wrap.custom_minimum_size = Vector2(296, 142)
	slot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_row.add_child(slot_wrap)

	var btn := Button.new()
	btn.name = "ShelfSlotBtn_%s" % category_key
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(func() -> void:
		_select_shelf_item(category_key, true)
	)
	slot_wrap.add_child(btn)
	VintageTheme.attach_rubber_hose(btn, 1.03)

	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 7)
	btn.add_child(pad)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	pad.add_child(row)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(64, 64)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_box)

	var icon_holder := Control.new()
	icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(icon_holder)

	for icon_k in icon_map.keys():
		var ic := icon_map[icon_k] as Control
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_holder.add_child(ic)

	var text_col := VBoxContainer.new()
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 2)
	row.add_child(text_col)

	var title_lbl := Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.add_theme_font_override("font", VintageTheme.FONT_BOLD)
	title_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_L)
	title_lbl.add_theme_color_override("font_color", VintageTheme.INK_DEEP)
	text_col.add_child(title_lbl)

	var kind_lbl := Label.new()
	kind_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kind_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_M)
	kind_lbl.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	text_col.add_child(kind_lbl)

	var price_lbl := Label.new()
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_lbl.add_theme_font_override("font", VintageTheme.FONT_NUMBER)
	price_lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_L)
	text_col.add_child(price_lbl)

	return {
		"wrap": slot_wrap,
		"btn": btn,
		"icon_box": icon_box,
		"icons": icon_map,
		"kind": kind_lbl,
		"price_lbl": price_lbl,
		"title": title_lbl,
	}


func _select_shelf_item(category_key: String, animate_card: bool = true) -> void:
	if not CATEGORY_KEYS.has(category_key):
		return
	_selected_item_key = category_key
	_apply_shelf_selection_visuals()
	_refresh_inspector(_last_run_mgr)
	if animate_card and _insp_card != null and is_inside_tree():
		_insp_card.pivot_offset = _insp_card.size * 0.5
		_insp_card.scale = Vector2(0.97, 0.97)
		var tw := create_tween()
		tw.tween_property(_insp_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_inspector_buy_pressed() -> void:
	match _selected_item_key:
		"stickers":
			buy_requested.emit(_offered_sticker_id)
		"paint":
			if _offered_paint_kind == "pigment":
				pigment_buy_requested.emit(_pigment_color_id)
			else:
				workshop_pick_requested.emit(RunManager.WORKSHOP_PLATE, _plate_color_id)
		"tools":
			tool_buy_requested.emit(_offered_tool_id)
			if _offered_tool_id == RunManager.WORKSHOP_SCRAPER:
				scraper_buy_requested.emit()
		"parts":
			if _offered_part_kind == "polish":
				polish_buy_requested.emit(_polish_face_color_id)
			else:
				workshop_pick_requested.emit(RunManager.WORKSHOP_CORNER, _corner_color_id)


func open_shop(run_mgr: RunManager, custom_rng: RandomNumberGenerator = null, cube: CubeLogic = null) -> void:
	_last_run_mgr = run_mgr
	_last_cube_ref = cube
	visible = true
	if run_mgr != null:
		run_mgr.reset_shop_reroll_cost()
	_roll_offers(run_mgr, custom_rng, false)
	_selected_item_key = "stickers"

	_status_label.text = ""
	_status_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	refresh_shop(run_mgr, "", cube)

	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.90, 0.90)
	_card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.18)


func reroll_offers(run_mgr: RunManager, custom_rng: RandomNumberGenerator = null, cube: CubeLogic = null) -> void:
	_last_run_mgr = run_mgr
	if cube != null:
		_last_cube_ref = cube
	_roll_offers(run_mgr, custom_rng, true)
	var next_cost := run_mgr.shop_reroll_cost if run_mgr != null else 2
	refresh_shop(run_mgr, "Ассортимент обновлён! Следующий реролл: %d мон." % next_cost, _last_cube_ref)


## Rolls 1 offer in each of the 4 kiosk categories (usable directly in tests).
func roll_shop_categories(run_mgr: RunManager = null, custom_rng: RandomNumberGenerator = null, prefer_new_sticker: bool = false) -> Dictionary:
	_roll_offers(run_mgr, custom_rng, prefer_new_sticker)
	return {
		"stickers": _offered_sticker_id,
		"paint": _offered_paint_kind,
		"tools": _offered_tool_id,
		"parts": _offered_part_kind,
	}


func _roll_offers(run_mgr: RunManager = null, custom_rng: RandomNumberGenerator = null, prefer_new_sticker: bool = false) -> void:
	var r := custom_rng if custom_rng != null else _rng
	# 1. НАКЛЕЙКИ: random tactical sticker with stage-uniqueness + rarity weights
	if run_mgr != null:
		var extra: Array[String] = []
		if prefer_new_sticker and _offered_sticker_id != "":
			extra.append(_offered_sticker_id)
		_offered_sticker_id = run_mgr.roll_shop_sticker_for_stage(r, extra)
	else:
		var exclude_id := _offered_sticker_id if prefer_new_sticker else ""
		_offered_sticker_id = StickerManager.roll_shop_sticker(r, exclude_id)

	# 2. КРАСКА: ~50% Улучшение Пигмента / ~50% Цветная пластина
	_offered_paint_kind = "pigment" if r.randi_range(0, 1) == 0 else "plate"

	# 3. ИНСТРУМЕНТЫ: случайный инструмент ("Скребок" 4 мон. / "Магнитный пинцет" 5 мон.)
	_offered_tool_id = RunManager.WORKSHOP_SCRAPER if r.randi_range(0, 1) == 0 else RunManager.WORKSHOP_TWEEZERS

	# 4. ДЕТАЛИ: ~78% Полироль / ~22% Редкая деталь Целый уголок (3x1)
	_offered_part_kind = "polish" if r.randf() < 0.78 else "corner"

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
	_tweezers_purchased = false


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
		RunManager.WORKSHOP_TWEEZERS:
			_tweezers_purchased = true


func is_workshop_purchased(tool_id: String) -> bool:
	match tool_id:
		RunManager.WORKSHOP_PLATE:
			return _plate_purchased
		RunManager.WORKSHOP_CORNER:
			return _corner_purchased
		RunManager.WORKSHOP_SCRAPER:
			return _scraper_purchased
		RunManager.WORKSHOP_TWEEZERS:
			return _tweezers_purchased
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


func get_offered_paint_kind() -> String:
	return _offered_paint_kind


func get_offered_part_kind() -> String:
	return _offered_part_kind


func get_offered_tool_id() -> String:
	return _offered_tool_id


func get_selected_category_key() -> String:
	return _selected_item_key


func refresh_shop(run_mgr: RunManager, notice: String = "", cube: CubeLogic = null) -> void:
	if run_mgr == null:
		return
	_last_run_mgr = run_mgr
	if cube != null:
		_last_cube_ref = cube
	_coins_label.text = "Монеты: %d" % run_mgr.coins
	_case_label.text = "Кейс: %d / %d" % [run_mgr.sticker_case.size(), RunManager.MAX_STICKER_CASE_SLOTS]

	# Populate all 4 signed category shelf slots (НАКЛЕЙКИ, КРАСКА, ИНСТРУМЕНТЫ, ДЕТАЛИ)
	# 1. НАКЛЕЙКИ
	var st_slot: Dictionary = _shelf_slots["stickers"]
	var st_icons: Dictionary = st_slot["icons"]
	var st_ic := st_icons["sticker"] as _StickerShopIcon
	st_ic.visible = true
	if _offered_sticker_id == "":
		st_ic.set_sticker("")
		(st_slot["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 8, false))
		(st_slot["title"] as Label).text = "Витрина этапа пуста"
		(st_slot["kind"] as Label).text = "Новая после босса"
		_set_price(st_slot["price_lbl"], "После Босса", false, false)
	else:
		var def := StickerManager.get_sticker_def(_offered_sticker_id)
		var rarity_meta := StickerManager.get_sticker_rarity_meta(_offered_sticker_id)
		var r_color: Color = rarity_meta["color"]
		var r_border: Color = rarity_meta["border"]
		var r_bg: Color = rarity_meta["bg"]
		var cost := int(def.get("cost", 4))
		st_ic.set_sticker(_offered_sticker_id)
		(st_slot["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, r_border.lerp(VintageTheme.INK, 0.2), 2, 8, false))
		(st_slot["title"] as Label).text = "Наклейка «%s»" % String(def.get("name", "Наклейка"))
		(st_slot["kind"] as Label).text = String(rarity_meta.get("label", "Обычная"))
		if _sticker_purchased:
			_set_price(st_slot["price_lbl"], "Куплено", true, true)
		else:
			_set_price(st_slot["price_lbl"], "%d мон." % cost, false, run_mgr.can_buy_sticker(cost, _offered_sticker_id))

	# 2. КРАСКА (~50% Пигмент / ~50% Цветная пластина)
	var pa_slot: Dictionary = _shelf_slots["paint"]
	var pa_icons: Dictionary = pa_slot["icons"]
	var pg_ic := pa_icons["pigment"] as _PigmentShopIcon
	var pl_ic := pa_icons["plate"] as _WorkshopShopIcon
	if _offered_paint_kind == "pigment":
		pg_ic.visible = true
		pl_ic.visible = false
		pg_ic.set_tint_color(CubeLogic.get_color(_pigment_color_id))
		(pa_slot["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 8, false))
		(pa_slot["title"] as Label).text = "Пигмент: %s" % RunManager.get_color_display_name(_pigment_color_id)
		(pa_slot["kind"] as Label).text = "Усиливает цвет"
		if _pigment_purchased:
			_set_price(pa_slot["price_lbl"], "Куплено", true, true)
		else:
			_set_price(pa_slot["price_lbl"], "%d мон." % RunManager.UPGRADE_COST, false, run_mgr.can_buy_upgrade())
	else:
		pg_ic.visible = false
		pl_ic.visible = true
		pl_ic.set_tint_color(CubeLogic.get_color(_plate_color_id))
		(pa_slot["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 8, false))
		(pa_slot["title"] as Label).text = "Пластина: %s" % RunManager.get_color_display_name(_plate_color_id)
		(pa_slot["kind"] as Label).text = "Красит 1 клетку"
		if _plate_purchased:
			_set_price(pa_slot["price_lbl"], "Применено", true, true)
		else:
			_set_price(pa_slot["price_lbl"], "%d мон." % RunManager.WORKSHOP_PLATE_COST, false, run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_PLATE, _last_cube_ref))

	# 3. ИНСТРУМЕНТЫ (Скребок или Магнитный пинцет)
	var to_slot: Dictionary = _shelf_slots["tools"]
	var to_icons: Dictionary = to_slot["icons"]
	var sc_ic := to_icons["scraper"] as _WorkshopShopIcon
	var tw_ic := to_icons["tweezers"] as _WorkshopShopIcon
	var is_tweezers := (_offered_tool_id == RunManager.WORKSHOP_TWEEZERS)
	sc_ic.visible = not is_tweezers
	tw_ic.visible = is_tweezers
	sc_ic.set_tint_color(Color("#E8923A"))
	tw_ic.set_tint_color(Color("#38BDF8"))
	(to_slot["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 8, false))
	var tool_cost := RunManager.WORKSHOP_TWEEZERS_COST if is_tweezers else RunManager.WORKSHOP_SCRAPER_COST
	var tool_title := "Магнитный пинцет" if is_tweezers else "Скребок"
	(to_slot["title"] as Label).text = tool_title
	(to_slot["kind"] as Label).text = "Инструмент, занято %d из %d" % [run_mgr.tool_slots.size(), RunManager.MAX_TOOL_SLOTS]
	var tool_bought := _tweezers_purchased if is_tweezers else _scraper_purchased
	if tool_bought:
		_set_price(to_slot["price_lbl"], "Куплено", true, true)
	elif run_mgr.is_tool_slots_full():
		_set_price(to_slot["price_lbl"], "Занято", false, false)
	else:
		_set_price(to_slot["price_lbl"], "%d мон." % tool_cost, false, run_mgr.can_buy_tool_to_slot(_offered_tool_id))

	# 4. ДЕТАЛИ (~78% Полироль / ~22% Редкая деталь Целый уголок 3x1)
	var pr_slot: Dictionary = _shelf_slots["parts"]
	var pr_icons: Dictionary = pr_slot["icons"]
	var po_ic := pr_icons["polish"] as _PolishShopIcon
	var co_ic := pr_icons["corner"] as _WorkshopShopIcon
	if _offered_part_kind == "polish":
		po_ic.visible = true
		co_ic.visible = false
		po_ic.set_tint_color(CubeLogic.get_color(_polish_face_color_id))
		(pr_slot["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 8, false))
		(pr_slot["title"] as Label).text = "Полироль: %s" % RunManager.get_face_display_name(_polish_face_color_id)
		(pr_slot["kind"] as Label).text = "Усиливает грань"
		if _polish_purchased:
			_set_price(pr_slot["price_lbl"], "Куплено", true, true)
		else:
			_set_price(pr_slot["price_lbl"], "%d мон." % RunManager.UPGRADE_COST, false, run_mgr.can_buy_upgrade())
	else:
		po_ic.visible = false
		co_ic.visible = true
		co_ic.set_tint_color(CubeLogic.get_color(_corner_color_id))
		(pr_slot["icon_box"] as PanelContainer).add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.BRASS, 2, 8, false))
		(pr_slot["title"] as Label).text = "Уголок 3×1: %s" % RunManager.get_color_display_name(_corner_color_id)
		(pr_slot["kind"] as Label).text = "Редкая деталь"
		if _corner_purchased:
			_set_price(pr_slot["price_lbl"], "Применено", true, true)
		else:
			_set_price(pr_slot["price_lbl"], "%d мон." % RunManager.WORKSHOP_CORNER_COST, false, run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_CORNER, _last_cube_ref))

	_apply_shelf_selection_visuals()
	_refresh_inspector(run_mgr)

	# Refresh Progressive Reroll button
	var rr_cost := run_mgr.shop_reroll_cost
	if run_mgr.can_reroll_shop():
		_reroll_button.disabled = false
		_reroll_button.text = "Обновить товар • %d мон." % rr_cost
		VintageTheme.style_quiet_button(_reroll_button)
	else:
		_reroll_button.disabled = true
		_reroll_button.text = "Обновить товар • %d мон." % rr_cost
		VintageTheme.style_disabled_button(_reroll_button)

	if notice != "":
		_status_label.text = notice
		_status_label.add_theme_color_override("font_color", VintageTheme.INK_EMERALD)

	if _boss_preview_box != null and _boss_preview_label != null:
		var preview_stage := (run_mgr.current_stage + 1) if run_mgr.is_boss_level() else run_mgr.current_stage
		var b_disp := run_mgr.get_boss_modifier_display(preview_stage, _last_cube_ref)
		var b_col: Color = b_disp["boss_color"]
		_boss_preview_swatch.color = b_col
		_boss_preview_box.add_theme_stylebox_override("panel", VintageTheme.make_flat(b_col.lerp(VintageTheme.PARCHMENT_INNER, 0.82), 10))
		_boss_preview_label.text = "Босс этапа %d: %s %s\n%s" % [preview_stage, b_disp["icon"], b_disp["name"], b_disp["desc"]]
		_boss_preview_label.add_theme_color_override("font_color", VintageTheme.INK_TEXT)

	_rebuild_sell_section(run_mgr, _last_cube_ref)


func _apply_shelf_selection_visuals() -> void:
	for k in CATEGORY_KEYS:
		var slot: Dictionary = _shelf_slots[k]
		var btn: Button = slot["btn"] as Button
		var selected := (k == _selected_item_key)
		var purchased := _is_item_key_purchased(k)
		var base_bg := Color("#FFF7E0") if selected else (Color("#E4EBD9") if purchased else Color("#F3E5C7"))
		var hover_bg := Color("#FFFBE8") if selected else Color("#FAF0D6")
		var border_col := VintageTheme.BRASS_LIGHT if selected else VintageTheme.INK
		var border_w := 3
		var normal_sb := VintageTheme.make_style(base_bg, border_col, border_w, 10, true)
		var hover_sb := VintageTheme.make_style(hover_bg, VintageTheme.BRASS if selected else VintageTheme.INK, border_w, 10)
		var press_sb := VintageTheme.make_style(base_bg.darkened(0.08), VintageTheme.INK, border_w, 10)
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", press_sb)
		var target_y := -5.0 if selected else 0.0
		if absf(btn.position.y - target_y) > 0.5:
			if is_inside_tree():
				var tw := create_tween()
				tw.tween_property(btn, "position:y", target_y, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				btn.position.y = target_y


func _is_item_key_purchased(category_key: String) -> bool:
	match category_key:
		"stickers":
			return _sticker_purchased
		"paint":
			return _pigment_purchased if _offered_paint_kind == "pigment" else _plate_purchased
		"tools":
			return _tweezers_purchased if _offered_tool_id == RunManager.WORKSHOP_TWEEZERS else _scraper_purchased
		"parts":
			return _polish_purchased if _offered_part_kind == "polish" else _corner_purchased
		_:
			return false


func _set_badge(badge: PanelContainer, lbl: Label, text_str: String, bg: Color, txt_col: Color) -> void:
	badge.add_theme_stylebox_override("panel", VintageTheme.make_flat(bg, 5))
	lbl.text = text_str
	lbl.add_theme_color_override("font_color", txt_col)


func _set_price(lbl: Label, text_str: String, bought: bool, affordable: bool) -> void:
	lbl.text = text_str
	lbl.add_theme_color_override("font_color", VintageTheme.INK_EMERALD if bought else (VintageTheme.INK_GOLD if affordable else Color("#6B533B")))


func _refresh_inspector(run_mgr: RunManager) -> void:
	for ic: Control in [_insp_sticker_icon, _insp_pigment_icon, _insp_polish_icon, _insp_plate_icon, _insp_corner_icon, _insp_scraper_icon, _insp_tweezers_icon]:
		ic.visible = false
	_insp_icon_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 10, false))

	match _selected_item_key:
		"stickers":
			_insp_sticker_icon.visible = true
			_insp_sticker_icon.set_sticker(_offered_sticker_id)
			if _offered_sticker_id == "":
				_insp_title_label.text = "Витрина этапа пуста"
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ЭТАП", VintageTheme.CHOCOLATE, Color("#E8D6B5"))
				_insp_desc_label.text = "Все уникальные наклейки этого этапа уже встречались."
				_insp_note_label.text = "Новые копии откроются после победы над Боссом."
				_insp_buy_button.disabled = true
				_insp_buy_button.text = "После Босса"
				VintageTheme.style_disabled_button(_insp_buy_button)
			else:
				var def := StickerManager.get_sticker_def(_offered_sticker_id)
				var rarity_meta := StickerManager.get_sticker_rarity_meta(_offered_sticker_id)
				var r_color: Color = rarity_meta["color"]
				var r_border: Color = rarity_meta["border"]
				var r_bg: Color = rarity_meta["bg"]
				var cost := int(def.get("cost", 4))
				var sell_p := StickerManager.get_sticker_sell_price(_offered_sticker_id)
				_insp_icon_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, r_border.lerp(VintageTheme.INK, 0.25), 2, 10, false))
				_insp_title_label.text = "Наклейка «%s»" % String(def.get("name", "Наклейка"))
				_set_badge(_insp_rarity_badge, _insp_rarity_label, String(rarity_meta.get("badge", "ОБЫЧНАЯ")), r_bg.lerp(VintageTheme.CHOCOLATE, 0.45), r_color.lerp(Color("#FFF5DD"), 0.25))
				_insp_desc_label.text = String(def.get("full_desc", ""))
				_insp_note_label.text = "Продажа из Кейса: %d мон. • Уникально до Босса." % sell_p
				if _sticker_purchased:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Куплено"
					VintageTheme.style_disabled_button(_insp_buy_button, true)
				elif run_mgr != null and run_mgr.can_buy_sticker(cost, _offered_sticker_id):
					_insp_buy_button.disabled = false
					_insp_buy_button.text = "Купить в Кейс • %d мон." % cost
					_style_gold_button(_insp_buy_button)
				else:
					_insp_buy_button.disabled = true
					if run_mgr != null and run_mgr.is_case_full():
						_insp_buy_button.text = "Кейс полон (3/3)"
					elif run_mgr != null and run_mgr.is_sticker_bought_in_stage(_offered_sticker_id):
						_insp_buy_button.text = "Уже куплено на этапе"
					else:
						_insp_buy_button.text = "Нужно %d мон." % cost
					VintageTheme.style_disabled_button(_insp_buy_button)

		"paint":
			if _offered_paint_kind == "pigment":
				_insp_pigment_icon.visible = true
				_insp_pigment_icon.set_tint_color(CubeLogic.get_color(_pigment_color_id))
				_insp_title_label.text = "Пигмент: %s" % RunManager.get_color_display_name(_pigment_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "КРАСКА • ПИГМЕНТ", Color("#1D5C6E"), Color("#E6FAFF"))
				var cur_c_lvl := run_mgr.get_color_level(_pigment_color_id) if run_mgr != null else 1
				if _pigment_purchased:
					_insp_desc_label.text = "Активен ур. %d: +%d фишек и +%s× к каждой комбинации цвета «%s»." % [
						cur_c_lvl,
						run_mgr.get_color_bonus_chips(_pigment_color_id) if run_mgr != null else 0,
						Scorer.format_mult(run_mgr.get_color_bonus_mult(_pigment_color_id) if run_mgr != null else 0.0),
						RunManager.get_color_display_name(_pigment_color_id),
					]
				else:
					_insp_desc_label.text = "Ур. %d → Ур. %d: каждая комбинация цвета «%s» получает +%d фишек и +%s×." % [
						cur_c_lvl,
						cur_c_lvl + 1,
						RunManager.get_color_display_name(_pigment_color_id),
						RunManager.COLOR_UPGRADE_CHIPS,
						Scorer.format_mult(RunManager.COLOR_UPGRADE_MULT),
					]
				_insp_note_label.text = "Постоянный бонус пигмента до конца забега."
				_refresh_buy_button(_insp_buy_button, _pigment_purchased, run_mgr != null and run_mgr.can_buy_upgrade(), RunManager.UPGRADE_COST, "Купить", "Куплено")
			else:
				_insp_plate_icon.visible = true
				_insp_plate_icon.set_tint_color(CubeLogic.get_color(_plate_color_id))
				_insp_title_label.text = "Пластина: %s" % RunManager.get_color_display_name(_plate_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "КРАСКА • ПЛАСТИНА", VintageTheme.COBALT, Color("#EAF4FF"))
				_insp_desc_label.text = "Перекрашивает 1 выбранную клетку на 3D-кубе в «%s» цвет навсегда." % RunManager.get_color_display_name(_plate_color_id)
				_insp_note_label.text = "При выборе лавка свернётся — кликните по клетке."
				var can_pl := run_mgr != null and run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_PLATE, _last_cube_ref)
				_refresh_buy_button(_insp_buy_button, _plate_purchased, can_pl, RunManager.WORKSHOP_PLATE_COST, "Выбрать на кубе", "Применено")

		"tools":
			var is_tw := (_offered_tool_id == RunManager.WORKSHOP_TWEEZERS)
			var t_cnt := run_mgr.tool_slots.size() if run_mgr != null else 0
			if is_tw:
				_insp_tweezers_icon.visible = true
				_insp_tweezers_icon.set_tint_color(Color("#38BDF8"))
				_insp_title_label.text = "Магнитный пинцет (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ИНСТРУМЕНТ", Color("#1D5C6E"), Color("#E6FAFF"))
				_insp_desc_label.text = "Меняет местами 2 соседние клетки на одной грани (цвет, наклейки, +бонус Бомбы) БЕЗ траты хода."
				_insp_note_label.text = "Применяется в любой момент: в лавке и во время уровня."
				if _tweezers_purchased:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Куплено"
					VintageTheme.style_disabled_button(_insp_buy_button, true)
				elif run_mgr != null and run_mgr.is_tool_slots_full():
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Нет места в инструментах (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
					VintageTheme.style_disabled_button(_insp_buy_button)
				elif run_mgr != null and run_mgr.can_buy_tweezers_to_slot():
					_insp_buy_button.disabled = false
					_insp_buy_button.text = "Купить в слот • %d мон." % RunManager.WORKSHOP_TWEEZERS_COST
					_style_button(_insp_buy_button, VintageTheme.COBALT, VintageTheme.COBALT_LIGHT, VintageTheme.INK)
				else:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Нужно %d мон." % RunManager.WORKSHOP_TWEEZERS_COST
					VintageTheme.style_disabled_button(_insp_buy_button)
			else:
				_insp_scraper_icon.visible = true
				_insp_scraper_icon.set_tint_color(Color("#E8923A"))
				_insp_title_label.text = "Скребок (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ИНСТРУМЕНТ", VintageTheme.TERRACOTTA, Color("#FFF1DF"))
				_insp_desc_label.text = "В слот Инструментов: снимает наклейку за 50% цены ИЛИ стирает цвет в чёрный квадрат."
				_insp_note_label.text = "Применяется в лавке и прямо во время хода."
				if _scraper_purchased:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Куплено"
					VintageTheme.style_disabled_button(_insp_buy_button, true)
				elif run_mgr != null and run_mgr.is_tool_slots_full():
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Нет места в инструментах (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
					VintageTheme.style_disabled_button(_insp_buy_button)
				elif run_mgr != null and run_mgr.can_buy_scraper_to_slot():
					_insp_buy_button.disabled = false
					_insp_buy_button.text = "Купить в слот • %d мон." % RunManager.WORKSHOP_SCRAPER_COST
					_style_button(_insp_buy_button, VintageTheme.TERRACOTTA, VintageTheme.TERRACOTTA_LIGHT, VintageTheme.INK)
				else:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Нужно %d мон." % RunManager.WORKSHOP_SCRAPER_COST
					VintageTheme.style_disabled_button(_insp_buy_button)

		"parts":
			if _offered_part_kind == "polish":
				_insp_polish_icon.visible = true
				_insp_polish_icon.set_tint_color(CubeLogic.get_color(_polish_face_color_id))
				_insp_title_label.text = "Полироль: %s сторона" % RunManager.get_face_display_name(_polish_face_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ДЕТАЛИ • ПОЛИРОЛЬ", Color("#5E2D79"), Color("#F6EAFF"))
				var cur_f_lvl := run_mgr.get_face_level(_polish_face_color_id) if run_mgr != null else 1
				if _polish_purchased:
					_insp_desc_label.text = "Активен ур. %d: +%d фишек и +%s× к любой комбинации на стороне с центром «%s»." % [
						cur_f_lvl,
						run_mgr.get_face_bonus_chips(_polish_face_color_id) if run_mgr != null else 0,
						Scorer.format_mult(run_mgr.get_face_bonus_mult(_polish_face_color_id) if run_mgr != null else 0.0),
						RunManager.get_face_display_name(_polish_face_color_id),
					]
				else:
					_insp_desc_label.text = "Ур. %d → Ур. %d: любая комбинация на стороне с центром «%s» даёт +%d фишек и +%s×." % [
						cur_f_lvl,
						cur_f_lvl + 1,
						RunManager.get_face_display_name(_polish_face_color_id),
						RunManager.FACE_UPGRADE_CHIPS,
						Scorer.format_mult(RunManager.FACE_UPGRADE_MULT),
					]
				_insp_note_label.text = "Складывается с бонусом Пигмента."
				_refresh_buy_button(_insp_buy_button, _polish_purchased, run_mgr != null and run_mgr.can_buy_upgrade(), RunManager.UPGRADE_COST, "Купить", "Куплено")
			else:
				_insp_corner_icon.visible = true
				_insp_corner_icon.set_tint_color(CubeLogic.get_color(_corner_color_id))
				_insp_icon_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.BRASS, 2, 10, false))
				_insp_title_label.text = "Уголок 3×1: %s" % RunManager.get_color_display_name(_corner_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "РЕДКАЯ ДЕТАЛЬ", Color("#6E4412"), Color("#FFE59A"))
				_insp_desc_label.text = "Перекрашивает сразу все 3 цветные грани одного углового кубика в «%s»." % RunManager.get_color_display_name(_corner_color_id)
				_insp_note_label.text = "Редкая деталь для быстрой сборки линий и колец."
				var can_co := run_mgr != null and run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_CORNER, _last_cube_ref)
				_refresh_buy_button(_insp_buy_button, _corner_purchased, can_co, RunManager.WORKSHOP_CORNER_COST, "Выбрать на кубе", "Применено")


func _rebuild_sell_section(run_mgr: RunManager, _cube: CubeLogic) -> void:
	if _sell_list == null:
		return
	for ch in _sell_list.get_children():
		if ch != _sell_empty_label:
			ch.queue_free()

	var total_entries := 0
	for idx in range(run_mgr.sticker_case.size()):
		var item: Dictionary = run_mgr.sticker_case[idx]
		var sid := String(item.get("id", ""))
		var def := StickerManager.get_sticker_def(sid)
		var sell_p := StickerManager.get_sticker_sell_price(item)
		var short_n := String(def.get("name", "Наклейка"))
		var extra := " +1 пер." if sid == StickerManager.ID_MASOCHIST else ""
		var btn := Button.new()
		btn.name = "SellCase_%d" % idx
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 26)
		btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_S)
		btn.text = "%s %s +%d мон.%s" % [_get_sticker_emoji(sid), short_n, sell_p, extra]
		btn.tooltip_text = "Продать «%s» из Кейса за %d мон.%s" % [
			short_n,
			sell_p,
			" (+1 «Перемешать»)" if sid == StickerManager.ID_MASOCHIST else "",
		]
		VintageTheme.style_quiet_button(btn, 8)
		var captured_idx := idx
		btn.pressed.connect(func() -> void:
			sell_case_sticker_requested.emit(captured_idx)
		)
		_sell_list.add_child(btn)
		total_entries += 1

	_sell_empty_label.visible = (total_entries == 0)
	if _sell_cube_pick_btn != null:
		_sell_cube_pick_btn.visible = not run_mgr.tool_slots.is_empty()
		if _sell_cube_pick_btn.visible:
			var is_tweezers := String((run_mgr.tool_slots[0] as Dictionary).get("id", "")) == RunManager.WORKSHOP_TWEEZERS
			_sell_cube_pick_btn.text = "🧲 Применить пинцет" if is_tweezers else "🔧 Применить скребок"
			VintageTheme.style_quiet_button(_sell_cube_pick_btn, 8)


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


func _refresh_buy_button(btn: Button, purchased: bool, can_buy: bool, cost: int, buy_text: String, done_text: String) -> void:
	btn.disabled = purchased or not can_buy
	if purchased:
		btn.text = done_text
		VintageTheme.style_disabled_button(btn, true)
	elif can_buy:
		btn.text = "%s • %d мон." % [buy_text, cost]
		_style_gold_button(btn)
	else:
		btn.text = "Нужно %d мон." % cost
		VintageTheme.style_disabled_button(btn)


func close_shop() -> void:
	visible = false


func _style_button(btn: Button, bg: Color, hover: Color, border: Color) -> void:
	VintageTheme.style_button(btn, bg, hover, border)


func _style_gold_button(btn: Button) -> void:
	VintageTheme.style_gold_button(btn)


class _KioskAwningControl extends Control:
	## Striped 1930s canopy with a scalloped edge.
	const STRIPES := 14
	const INSET := 4.0

	const SCALLOP_DEPTH := 13.0

	func _draw() -> void:
		var stripe_w := (size.x - INSET * 2.0) / STRIPES
		var edge_y := size.y - SCALLOP_DEPTH - 4.0
		for i in range(STRIPES):
			var x := INSET + i * stripe_w
			var color := Color("#A82F24") if i % 2 == 0 else Color("#E9D6AE")
			var scallop := PackedVector2Array()
			for k in range(17):
				var a := PI * k / 16.0
				scallop.append(Vector2(x + stripe_w * (0.5 + 0.5 * cos(a)), edge_y + SCALLOP_DEPTH * sin(a)))
			draw_colored_polygon(scallop, color)
			draw_rect(Rect2(x, INSET, stripe_w + 0.5, edge_y - INSET + 0.5), color)


class _TimberCabinetBackground extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if r.size.x < 20.0:
			return
		var plank_w := r.size.x / 7.0
		for i in range(1, 7):
			var x := plank_w * float(i)
			draw_line(Vector2(x, 4.0), Vector2(x, r.size.y - 4.0), Color("#3A2110", 0.55), 2.0)


class _WoodenShelfLedge extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(0, 14)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 10.0:
			return
		# Shelf top bevel + dark front face + cast drop shadow below
		draw_rect(Rect2(0.0, h - 4.0, w, 4.0), Color("#18100A", 0.42), true)
		draw_rect(Rect2(0.0, 0.0, w, 5.0), Color("#A46B3E"), true)
		draw_rect(Rect2(0.0, 5.0, w, 6.0), Color("#734523"), true)
		draw_rect(Rect2(0.0, 0.0, w, 11.0), VintageTheme.INK, false, 2.4)


class _StickerShopIcon extends Control:
	var _sticker_id: String = StickerManager.ID_ROOK

	func set_sticker(sticker_id: String) -> void:
		_sticker_id = sticker_id
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var s := clampf(minf(size.x, size.y) / 60.0, 0.70, 1.0)
		match _sticker_id:
			StickerManager.ID_ROOK:
				var tower := PackedVector2Array([
					c + Vector2(-14, -20) * s,
					c + Vector2(-7, -20) * s,
					c + Vector2(-7, -13) * s,
					c + Vector2(-3, -13) * s,
					c + Vector2(-3, -20) * s,
					c + Vector2(3, -20) * s,
					c + Vector2(3, -13) * s,
					c + Vector2(7, -13) * s,
					c + Vector2(7, -20) * s,
					c + Vector2(14, -20) * s,
					c + Vector2(14, -8) * s,
					c + Vector2(10, -4) * s,
					c + Vector2(11, 13) * s,
					c + Vector2(16, 17) * s,
					c + Vector2(16, 22) * s,
					c + Vector2(-16, 22) * s,
					c + Vector2(-16, 17) * s,
					c + Vector2(-11, 13) * s,
					c + Vector2(-10, -4) * s,
					c + Vector2(-14, -8) * s,
				])
				draw_polyline(tower + PackedVector2Array([tower[0]]), Color("#080C12"), 3.2, true)
				draw_colored_polygon(tower, Color("#94E2FF"))
			StickerManager.ID_BISHOP:
				draw_circle(c + Vector2(0, -19) * s, 4.0 * s, Color("#2ED573"))
				var mitre := PackedVector2Array([
					c + Vector2(0, -15) * s,
					c + Vector2(11, -3) * s,
					c + Vector2(9, 12) * s,
					c + Vector2(15, 17) * s,
					c + Vector2(15, 22) * s,
					c + Vector2(-15, 22) * s,
					c + Vector2(-15, 17) * s,
					c + Vector2(-9, 12) * s,
					c + Vector2(-11, -3) * s,
				])
				draw_polyline(mitre + PackedVector2Array([mitre[0]]), Color("#080C12"), 3.2, true)
				draw_colored_polygon(mitre, Color("#2ED573"))
				draw_line(c + Vector2(-5, -7) * s, c + Vector2(6, 4) * s, Color("#0B1016"), 2.4, true)
			StickerManager.ID_PRISM:
				var outer := PackedVector2Array([
					c + Vector2(0, -23) * s,
					c + Vector2(19, 0) * s,
					c + Vector2(0, 23) * s,
					c + Vector2(-19, 0) * s,
				])
				draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#080C12"), 3.4, true)
				draw_colored_polygon(PackedVector2Array([c, outer[0], outer[1]]), Color("#E0B0FF"))
				draw_colored_polygon(PackedVector2Array([c, outer[1], outer[2]]), Color("#74EBD5"))
				draw_colored_polygon(PackedVector2Array([c, outer[2], outer[3]]), Color("#C084FC"))
				draw_colored_polygon(PackedVector2Array([c, outer[3], outer[0]]), Color("#FF9FF3"))
				draw_polyline(outer + PackedVector2Array([outer[0]]), Color("#FFFFFF", 0.75), 1.4, true)
				_draw_timer_pill(c + Vector2(16, 16) * s, str(StickerManager.PRISM_LIFETIME), Color("#C084FC"))
			StickerManager.ID_BOMB:
				var bc := c + Vector2(-2, 4) * s
				draw_circle(bc, 16.0 * s, Color("#080C12"))
				draw_circle(bc, 13.5 * s, Color("#242B35"))
				draw_arc(bc + Vector2(-4, -4) * s, 8.0 * s, PI * 1.05, PI * 1.65, 10, Color("#95A5A6", 0.55), 2.2, true)
				var cap := PackedVector2Array([
					bc + Vector2(4, -14) * s,
					bc + Vector2(11, -17) * s,
					bc + Vector2(14, -12) * s,
					bc + Vector2(7, -9) * s,
				])
				draw_polyline(cap + PackedVector2Array([cap[0]]), Color("#080C12"), 2.2, true)
				draw_colored_polygon(cap, Color("#636E72"))
				var fuse := PackedVector2Array([
					bc + Vector2(10, -14) * s,
					bc + Vector2(15, -21) * s,
					bc + Vector2(20, -19) * s,
				])
				draw_polyline(fuse, Color("#B2BEC3"), 2.4, true)
				var spark := bc + Vector2(20, -19) * s
				draw_circle(spark, 5.5 * s, Color("#FF6B6B", 0.45))
				draw_circle(spark, 3.8 * s, Color("#FF9F43"))
				draw_circle(spark, 2.0 * s, Color("#FFF3B0"))
				_draw_timer_pill(c + Vector2(16, 16) * s, str(StickerManager.BOMB_LIFETIME), Color("#FF9F43"))
			StickerManager.ID_MASOCHIST:
				var heart := PackedVector2Array([
					c + Vector2(0, -8) * s,
					c + Vector2(9, -21) * s,
					c + Vector2(20, -17) * s,
					c + Vector2(22, -4) * s,
					c + Vector2(14, 4) * s,
					c + Vector2(20, 10) * s,
					c + Vector2(0, 22) * s,
					c + Vector2(-20, 10) * s,
					c + Vector2(-14, 4) * s,
					c + Vector2(-22, -4) * s,
					c + Vector2(-20, -17) * s,
					c + Vector2(-9, -21) * s,
				])
				draw_polyline(heart + PackedVector2Array([heart[0]]), Color("#080C12"), 3.2, true)
				draw_colored_polygon(heart, Color("#FF4D6D"))
				draw_polyline(heart + PackedVector2Array([heart[0]]), Color("#FFB3C1", 0.8), 1.3, true)
				draw_circle(c + Vector2(-8, -7) * s, 2.5 * s, Color("#0F172A"))
				draw_circle(c + Vector2(8, -7) * s, 2.5 * s, Color("#0F172A"))
				draw_line(c + Vector2(-6, 5) * s, c + Vector2(6, 5) * s, Color("#0F172A"), 2.2, true)
			StickerManager.ID_DOUBLET:
				var dsz := 21.0 * s
				var die1 := Rect2(c + Vector2(-19, -19) * s, Vector2(dsz, dsz))
				var die2 := Rect2(c + Vector2(-2, -2) * s, Vector2(dsz, dsz))
				draw_rect(die1, Color("#080C12"), true)
				draw_rect(die1.grow(-1.5), Color("#F8FAFC"), true)
				draw_rect(die1.grow(-1.5), Color("#74EBD5"), false, 1.6)
				draw_circle(c + Vector2(-14, -14) * s, 2.3 * s, Color("#0F172A"))
				draw_circle(c + Vector2(-4, -4) * s, 2.3 * s, Color("#0F172A"))
				draw_rect(die2, Color("#080C12"), true)
				draw_rect(die2.grow(-1.5), Color("#F8FAFC"), true)
				draw_rect(die2.grow(-1.5), Color("#74EBD5"), false, 1.6)
				draw_circle(c + Vector2(4, 4) * s, 2.3 * s, Color("#0F172A"))
				draw_circle(c + Vector2(14, 14) * s, 2.3 * s, Color("#0F172A"))
			"":
				draw_arc(c, 12.0 * s, 0.0, TAU, 16, Color("#7D6347"), 2.0, true)
			_:
				var bolt := PackedVector2Array([
					c + Vector2(6, -24) * s,
					c + Vector2(-15, 2) * s,
					c + Vector2(-2, 2) * s,
					c + Vector2(-9, 24) * s,
					c + Vector2(15, -3) * s,
					c + Vector2(2, -3) * s,
				])
				draw_polyline(bolt + PackedVector2Array([bolt[0]]), Color("#080C12"), 3.6, true)
				draw_colored_polygon(bolt, Color("#FFE600"))
				_draw_timer_pill(c + Vector2(16, 16) * s, str(StickerManager.LIGHTNING_LIFETIME), Color("#FFE600"))

	func _draw_timer_pill(bp: Vector2, txt: String, col: Color) -> void:
		var font := ThemeDB.fallback_font
		if font == null:
			return
		draw_circle(bp, 8.8, Color("#0B1016"))
		draw_arc(bp, 8.8, 0.0, TAU, 16, col, 1.5, true)
		var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		draw_string(font, bp + Vector2(-ts.x * 0.5, ts.y * 0.34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


class _PigmentShopIcon extends Control:
	var _color := Color("#0BE881")

	func set_tint_color(c: Color) -> void:
		_color = c
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var s := clampf(minf(size.x, size.y) / 56.0, 0.72, 1.0)
		var drop := PackedVector2Array([
			c + Vector2(0, -19) * s,
			c + Vector2(14, 2) * s,
			c + Vector2(9, 15) * s,
			c + Vector2(0, 19) * s,
			c + Vector2(-9, 15) * s,
			c + Vector2(-14, 2) * s,
		])
		draw_colored_polygon(drop, _color)
		draw_polyline(drop + PackedVector2Array([drop[0]]), Color("#080C12"), 2.8, true)
		var glint := PackedVector2Array([
			c + Vector2(-5, -3) * s,
			c + Vector2(-2, -9) * s,
			c + Vector2(-1, -1) * s,
		])
		draw_colored_polygon(glint, Color(1, 1, 1, 0.60))


class _PolishShopIcon extends Control:
	var _color := Color("#FF3F34")

	func set_tint_color(c: Color) -> void:
		_color = c
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var s := clampf(minf(size.x, size.y) / 56.0, 0.72, 1.0)
		var frame := Rect2(c - Vector2(18, 18) * s, Vector2(36, 36) * s)
		draw_rect(frame, Color("#0B1016"), true)
		draw_rect(frame, _color.lightened(0.2), false, 2.0)
		for gy in range(3):
			for gx in range(3):
				var cell := Rect2(c + Vector2(-14.5 + gx * 10.0, -14.5 + gy * 10.0) * s, Vector2(9, 9) * s)
				var fill := _color if (gx == 1 and gy == 1) else _color.darkened(0.55)
				draw_rect(cell, fill, true)
		var sp := c + Vector2(13, -13) * s
		draw_line(sp + Vector2(-4, 0) * s, sp + Vector2(4, 0) * s, Color("#FFFFFF"), 2.0)
		draw_line(sp + Vector2(0, -4) * s, sp + Vector2(0, 4) * s, Color("#FFFFFF"), 2.0)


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
		var s := clampf(minf(size.x, size.y) / 52.0, 0.78, 1.05)
		match _mode:
			RunManager.WORKSHOP_PLATE:
				var q := PackedVector2Array([
					c + Vector2(0, -14) * s,
					c + Vector2(14, 0) * s,
					c + Vector2(0, 14) * s,
					c + Vector2(-14, 0) * s,
				])
				draw_colored_polygon(q, _color)
				draw_polyline(q + PackedVector2Array([q[0]]), Color("#080C12"), 2.6, true)
				draw_polyline(q + PackedVector2Array([q[0]]), _color.lightened(0.4), 1.2, true)
			RunManager.WORKSHOP_CORNER:
				var top_f := PackedVector2Array([c + Vector2(0, -16) * s, c + Vector2(14, -8) * s, c + Vector2(0, 0), c + Vector2(-14, -8) * s])
				var left_f := PackedVector2Array([c + Vector2(-14, -8) * s, c + Vector2(0, 0), c + Vector2(0, 16) * s, c + Vector2(-14, 8) * s])
				var right_f := PackedVector2Array([c + Vector2(0, 0), c + Vector2(14, -8) * s, c + Vector2(14, 8) * s, c + Vector2(0, 16) * s])
				draw_colored_polygon(top_f, _color)
				draw_colored_polygon(left_f, _color.darkened(0.16))
				draw_colored_polygon(right_f, _color.darkened(0.30))
				for poly: PackedVector2Array in [top_f, left_f, right_f]:
					draw_polyline(poly + PackedVector2Array([poly[0]]), Color("#080C12"), 1.8, true)
			RunManager.WORKSHOP_TWEEZERS:
				# Vintage crimson/steel U-shaped Magnetic Tweezers with glowing cyan magnet tips
				var arm_l := PackedVector2Array([c + Vector2(-4, -15) * s, c + Vector2(-9, 6) * s, c + Vector2(-14, 13) * s, c + Vector2(-8, 15) * s, c + Vector2(-2, 4) * s, c + Vector2(1, -13) * s])
				var arm_r := PackedVector2Array([c + Vector2(4, -15) * s, c + Vector2(9, 6) * s, c + Vector2(14, 13) * s, c + Vector2(8, 15) * s, c + Vector2(2, 4) * s, c + Vector2(-1, -13) * s])
				draw_colored_polygon(arm_l, Color("#C0392B"))
				draw_colored_polygon(arm_r, Color("#E2E8F0"))
				draw_polyline(arm_l + PackedVector2Array([arm_l[0]]), Color("#080C12"), 1.8, true)
				draw_polyline(arm_r + PackedVector2Array([arm_r[0]]), Color("#080C12"), 1.8, true)
				draw_circle(c + Vector2(0, -14) * s, 4.2 * s, Color("#F9CA24"))
				draw_arc(c + Vector2(0, -14) * s, 4.2 * s, 0.0, TAU, 14, Color("#080C12"), 1.8, true)
				draw_circle(c + Vector2(-11, 14) * s, 3.0 * s, Color("#38BDF8"))
				draw_circle(c + Vector2(11, 14) * s, 3.0 * s, Color("#38BDF8"))
			_:
				var handle := PackedVector2Array([c + Vector2(3, -15) * s, c + Vector2(12, -10) * s, c + Vector2(4, 2) * s, c + Vector2(-4, -3) * s])
				var blade := PackedVector2Array([c + Vector2(-8, -5) * s, c + Vector2(5, 3) * s, c + Vector2(-4, 15) * s, c + Vector2(-16, 7) * s])
				draw_colored_polygon(handle, Color("#FF9F43"))
				draw_polyline(handle + PackedVector2Array([handle[0]]), Color("#080C12"), 2.0, true)
				draw_colored_polygon(blade, Color("#E2E8F0"))
				draw_polyline(blade + PackedVector2Array([blade[0]]), Color("#080C12"), 2.0, true)
				draw_line(c + Vector2(-13, 8) * s, c + Vector2(-5, 14) * s, Color("#74EBD5"), 2.2, true)
