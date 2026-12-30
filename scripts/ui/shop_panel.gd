class_name ShopPanel
extends Control
## Between-level 1930s Vintage Speedcuber Kiosk ("Лавка спидкубера"):
## striped cloth awning, a show case with four lit niches, a click-to-inspect card
## with the full description and the buy button, and a counter with the player's case.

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
var _insp_price_badge: PanelContainer
var _insp_price_label: Label
var _insp_price_coin: Control
var _insp_desc_label: Label
var _insp_note_label: Label
var _insp_zone: TextureRect
var _insp_facts: HBoxContainer
var _insp_buy_button: Button

var _insp_sticker_icon: ItemIcons.Icon
var _insp_pigment_icon: ItemIcons.Icon
var _insp_polish_icon: ItemIcons.Icon
var _insp_plate_icon: ItemIcons.Icon
var _insp_corner_icon: ItemIcons.Icon
var _insp_scraper_icon: ItemIcons.Icon
var _insp_tweezers_icon: ItemIcons.Icon

var _boss_preview_box: PanelContainer
var _boss_preview_swatch: ColorRect
var _boss_preview_label: Label
var _sell_box: PanelContainer
var _sell_list: HBoxContainer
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

	# Kiosk frame (strict fixed size so switching items never jumps layout)
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.custom_minimum_size = Vector2(1068, 608)
	_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card.add_theme_stylebox_override("panel", VintageTheme.make_style(ShopDecor.WOOD_DARK, VintageTheme.INK, 3, 6, Vector2(5, 6), 1))
	center.add_child(_card)
	_card.add_child(ShopDecor.Body.new())

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 0)
	_card.add_child(outer_vbox)
	outer_vbox.add_child(_build_header())

	var body_pad := ShopDecor.margins(16, 4, 16, 5)
	outer_vbox.add_child(body_pad)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 9)
	body_pad.add_child(vbox)

	var main_row := HBoxContainer.new()
	main_row.name = "KioskMainRow"
	main_row.add_theme_constant_override("separation", 14)
	vbox.add_child(main_row)
	main_row.add_child(_build_show_case())

	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(368, 360)
	right_col.add_theme_constant_override("separation", 8)
	main_row.add_child(right_col)
	right_col.add_child(_build_inspector())
	right_col.add_child(_build_boss_board())

	vbox.add_child(_build_case_tray())

	_status_label = Label.new()
	_status_label.custom_minimum_size = Vector2(0, 16)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ShopDecor.style_label(_status_label, ShopDecor.CREAM_TEXT, VintageTheme.SIZE_SMALL, true)
	vbox.add_child(_status_label)
	vbox.add_child(_build_footer())


## The awning with the signboard, coins and case counter.
func _build_header() -> Control:
	var header_wrap := Control.new()
	header_wrap.name = "AwningHeader"
	header_wrap.custom_minimum_size = Vector2(0, 62)
	header_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_wrap.z_index = 1 # hangs over the show case
	var awning := ShopDecor.Awning.new()
	awning.set_anchors_preset(Control.PRESET_FULL_RECT)
	awning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_wrap.add_child(awning)

	var pad := ShopDecor.margins(14, 0, 14, 16)
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	header_wrap.add_child(pad)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	pad.add_child(header)
	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(left_spacer)

	var title := Label.new()
	title.text = "ЛАВКА СПИДКУБЕРА"
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	VintageTheme.style_title_plaque(title)
	header.add_child(title)

	var right_pills := HBoxContainer.new()
	right_pills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pills.alignment = BoxContainer.ALIGNMENT_END
	right_pills.add_theme_constant_override("separation", 8)
	header.add_child(right_pills)
	_coins_label = _add_header_pill(right_pills, VintageTheme.INK_GOLD, ShopDecor.Coin.new(20.0))
	_coins_label.tooltip_text = "Монеты"
	_case_label = _add_header_pill(right_pills, VintageTheme.INK_TEAL)
	return header_wrap


func _add_header_pill(parent: Control, color: Color, icon: Control = null) -> Label:
	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 2, 8, Vector2(2, 3), 1))
	parent.add_child(pill)
	var pad := ShopDecor.margins(10, 5, 10, 5)
	pill.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pad.add_child(row)
	if icon != null:
		row.add_child(icon)
	var lbl := Label.new()
	ShopDecor.style_label(lbl, color, VintageTheme.SIZE_BODY)
	row.add_child(lbl)
	return lbl


func _build_show_case() -> Control:
	var cabinet := PanelContainer.new()
	cabinet.name = "WoodenShowcaseCabinet"
	cabinet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabinet.custom_minimum_size = Vector2(652, 360)
	cabinet.add_theme_stylebox_override("panel", VintageTheme.make_style(ShopDecor.WOOD_DARK, VintageTheme.INK, 3, 6, Vector2(4, 5), 1))
	VintageTheme.attach_cartoon_frame(cabinet, false, true, 2.0)
	var pad := ShopDecor.margins(16, 14, 16, 8)
	cabinet.add_child(pad)
	var shelves := GridContainer.new()
	shelves.columns = 2
	shelves.add_theme_constant_override("h_separation", 16)
	shelves.add_theme_constant_override("v_separation", 8)
	pad.add_child(shelves)

	_shelf_slots["stickers"] = _build_shelf_slot(shelves, "stickers", {"sticker": ItemIcons.Icon.new()})
	_shelf_slots["paint"] = _build_shelf_slot(shelves, "paint", {
		"pigment": ItemIcons.Icon.new("pigment"),
		"plate": ItemIcons.Icon.new(RunManager.WORKSHOP_PLATE),
	})
	_shelf_slots["tools"] = _build_shelf_slot(shelves, "tools", {
		"scraper": ItemIcons.Icon.new(RunManager.WORKSHOP_SCRAPER),
		"tweezers": ItemIcons.Icon.new(RunManager.WORKSHOP_TWEEZERS),
	})
	_shelf_slots["parts"] = _build_shelf_slot(shelves, "parts", {
		"polish": ItemIcons.Icon.new("polish"),
		"corner": ItemIcons.Icon.new(RunManager.WORKSHOP_CORNER),
	})
	return cabinet


func _build_shelf_slot(parent: Control, category_key: String, icon_map: Dictionary) -> Dictionary:
	var slot_wrap := Control.new()
	slot_wrap.name = "ShelfSlotWrap_%s" % category_key
	slot_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_wrap.custom_minimum_size = Vector2(296, 178)
	slot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot_wrap)

	var btn := Button.new()
	btn.name = "ShelfSlotBtn_%s" % category_key
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		btn.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	btn.pressed.connect(func() -> void:
		_select_shelf_item(category_key, true)
	)
	slot_wrap.add_child(btn)
	VintageTheme.attach_rubber_hose(btn, 1.012)

	var niche := ShopDecor.Niche.new()
	niche.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(niche)
	btn.mouse_entered.connect(func() -> void: niche.hovered = true)
	btn.mouse_exited.connect(func() -> void: niche.hovered = false)

	var goods := Control.new()
	goods.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goods.size = Vector2(98, 98)
	goods.pivot_offset = Vector2(49, 92)
	niche.goods = goods
	niche.goods_home = Vector2(ShopDecor.Niche.GOODS_X - 49.0, 41.0)
	goods.position = niche.goods_home
	niche.add_child(goods)
	for ic: Control in icon_map.values():
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		goods.add_child(ic)

	var meta := VBoxContainer.new()
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meta.offset_left = 152.0
	meta.offset_top = 14.0
	meta.offset_right = -10.0
	meta.offset_bottom = -44.0
	meta.add_theme_constant_override("separation", 8)
	niche.add_child(meta)

	var category := Label.new()
	category.text = String(CATEGORY_TITLES.get(category_key, category_key.to_upper()))
	ShopDecor.style_label(category, ShopDecor.CREAM_TEXT, VintageTheme.SIZE_SMALL, true)
	meta.add_child(category)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	meta.add_child(badge)
	var badge_pad := ShopDecor.margins(7, 3, 7, 3)
	badge.add_child(badge_pad)
	var badge_lbl := Label.new()
	ShopDecor.style_label(badge_lbl, ShopDecor.CREAM_TEXT)
	badge_pad.add_child(badge_lbl)

	var price := ShopDecor.PriceTag.new()
	price.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	meta.add_child(price)
	var price_row := HBoxContainer.new()
	price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_row.add_theme_constant_override("separation", 5)
	price.add_child(price_row)
	var price_lbl := Label.new()
	ShopDecor.style_label(price_lbl, VintageTheme.INK_DEEP, VintageTheme.SIZE_BODY)
	price_row.add_child(price_lbl)
	price_row.add_child(ShopDecor.Coin.new(18.0))

	# The name plate is screwed to the shelf board.
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 2, 4, Vector2.ZERO, 0))
	plate.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	plate.offset_left = 12.0
	plate.offset_right = -12.0
	plate.offset_top = -32.0
	plate.offset_bottom = -6.0
	niche.add_child(plate)
	var title_lbl := FitLabel.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.custom_minimum_size = Vector2(256, 22)
	ShopDecor.style_label(title_lbl, VintageTheme.INK_DEEP, VintageTheme.SIZE_BODY)
	plate.add_child(title_lbl)

	return {
		"wrap": slot_wrap,
		"btn": btn,
		"niche": niche,
		"goods": goods,
		"icons": icon_map,
		"badge": badge,
		"badge_lbl": badge_lbl,
		"price_pill": price,
		"price_lbl": price_lbl,
		"title": title_lbl,
	}


## The parchment card with the details of the chosen thing.
func _build_inspector() -> Control:
	_insp_card = PanelContainer.new()
	_insp_card.name = "CounterInspectorCard"
	_insp_card.custom_minimum_size = Vector2(368, 274)
	_insp_card.add_theme_stylebox_override("panel", VintageTheme.make_style(Color("#FAF0D7"), VintageTheme.INK, 3, 12, Vector2(4, 5), 1))
	VintageTheme.attach_cartoon_frame(_insp_card, true, true, 5.0)
	var pad := ShopDecor.margins(16, 10, 16, 11)
	_insp_card.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	pad.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	_insp_icon_box = PanelContainer.new()
	_insp_icon_box.custom_minimum_size = Vector2(60, 60)
	top.add_child(_insp_icon_box)
	_insp_icon_holder = Control.new()
	_insp_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_insp_icon_box.add_child(_insp_icon_holder)
	_insp_sticker_icon = ItemIcons.Icon.new()
	_insp_pigment_icon = ItemIcons.Icon.new("pigment")
	_insp_polish_icon = ItemIcons.Icon.new("polish")
	_insp_plate_icon = ItemIcons.Icon.new(RunManager.WORKSHOP_PLATE)
	_insp_corner_icon = ItemIcons.Icon.new(RunManager.WORKSHOP_CORNER)
	_insp_scraper_icon = ItemIcons.Icon.new(RunManager.WORKSHOP_SCRAPER)
	_insp_tweezers_icon = ItemIcons.Icon.new(RunManager.WORKSHOP_TWEEZERS)
	for ic: Control in [_insp_sticker_icon, _insp_pigment_icon, _insp_polish_icon, _insp_plate_icon, _insp_corner_icon, _insp_scraper_icon, _insp_tweezers_icon]:
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.visible = false
		_insp_icon_holder.add_child(ic)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_col.add_theme_constant_override("separation", 7)
	top.add_child(title_col)
	_insp_title_label = FitLabel.new()
	_insp_title_label.custom_minimum_size = Vector2(250, 22)
	_insp_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ShopDecor.style_label(_insp_title_label, VintageTheme.INK_DEEP, VintageTheme.SIZE_BODY)
	title_col.add_child(_insp_title_label)

	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 10)
	title_col.add_child(badges)
	_insp_rarity_badge = PanelContainer.new()
	_insp_rarity_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badges.add_child(_insp_rarity_badge)
	var rarity_pad := ShopDecor.margins(7, 3, 7, 3)
	_insp_rarity_badge.add_child(rarity_pad)
	_insp_rarity_label = Label.new()
	ShopDecor.style_label(_insp_rarity_label, ShopDecor.CREAM_TEXT)
	rarity_pad.add_child(_insp_rarity_label)
	_insp_price_badge = PanelContainer.new()
	_insp_price_badge.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	badges.add_child(_insp_price_badge)
	var price_row := HBoxContainer.new()
	price_row.add_theme_constant_override("separation", 5)
	_insp_price_badge.add_child(price_row)
	_insp_price_label = Label.new()
	ShopDecor.style_label(_insp_price_label, VintageTheme.INK_GOLD, VintageTheme.SIZE_BODY)
	price_row.add_child(_insp_price_label)
	_insp_price_coin = ShopDecor.Coin.new(18.0)
	price_row.add_child(_insp_price_coin)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(VintageTheme.INK, 0.22)
	col.add_child(rule)

	_insp_desc_label = Label.new()
	_insp_desc_label.custom_minimum_size = Vector2(330, 97)
	_insp_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_insp_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc_label.clip_text = true
	_insp_desc_label.add_theme_constant_override("line_spacing", 1)
	ShopDecor.style_label(_insp_desc_label, VintageTheme.INK_TEXT)
	col.add_child(_insp_desc_label)

	# What it does in signs: the cells it works on, the gain, how long it lasts.
	var effect_row := HBoxContainer.new()
	effect_row.add_theme_constant_override("separation", 10)
	col.add_child(effect_row)
	_insp_zone = TextureRect.new()
	_insp_zone.custom_minimum_size = Vector2(42, 42)
	_insp_zone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_zone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_insp_zone.tooltip_text = "На какие клетки грани действует"
	effect_row.add_child(_insp_zone)
	var effect_col := VBoxContainer.new()
	effect_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effect_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	effect_col.add_theme_constant_override("separation", 3)
	effect_row.add_child(effect_col)
	_insp_facts = HBoxContainer.new()
	_insp_facts.custom_minimum_size = Vector2(0, 22)
	_insp_facts.add_theme_constant_override("separation", 6)
	effect_col.add_child(_insp_facts)

	_insp_note_label = Label.new()
	_insp_note_label.custom_minimum_size = Vector2(276, 16)
	_insp_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_note_label.clip_text = true
	_insp_note_label.add_theme_font_override("font", VintageTheme.PIXEL)
	_insp_note_label.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_insp_note_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	effect_col.add_child(_insp_note_label)

	_insp_buy_button = Button.new()
	_insp_buy_button.name = "InspectorBuyButton"
	_insp_buy_button.custom_minimum_size = Vector2(0, 40)
	_insp_buy_button.focus_mode = Control.FOCUS_NONE
	_insp_buy_button.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_insp_buy_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	_insp_buy_button.pressed.connect(_on_inspector_buy_pressed)
	col.add_child(_insp_buy_button)
	return _insp_card


## A chalkboard with the next boss (locked height so text changes never resize the shop).
func _build_boss_board() -> Control:
	_boss_preview_box = PanelContainer.new()
	_boss_preview_box.name = "BossPreviewCard"
	_boss_preview_box.custom_minimum_size = Vector2(368, 96)
	_boss_preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var board := VintageTheme.make_style(Color("#26332F"), ShopDecor.WOOD_LIGHT, 5, 6, Vector2(4, 5), 1)
	_boss_preview_box.add_theme_stylebox_override("panel", board)
	_boss_preview_box.draw.connect(func() -> void: # ink around the wooden frame and chalk dust
		_boss_preview_box.draw_rect(Rect2(Vector2.ZERO, _boss_preview_box.size), VintageTheme.INK, false, 3.0)
		_boss_preview_box.draw_rect(Rect2(Vector2.ZERO, _boss_preview_box.size).grow(-5.5), VintageTheme.INK, false, 2.0)
		for i in range(3):
			_boss_preview_box.draw_line(Vector2(30 + i * 105, 80 - i * 18), Vector2(118 + i * 96, 66 - i * 18), Color(1, 1, 1, 0.035), 16.0, true)
	)
	var pad := ShopDecor.margins(9, 2, 8, 2)
	_boss_preview_box.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	pad.add_child(row)
	_boss_preview_swatch = ColorRect.new()
	_boss_preview_swatch.custom_minimum_size = Vector2(14, 14)
	_boss_preview_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_boss_preview_swatch)
	VintageTheme.outline_swatch(_boss_preview_swatch)
	_boss_preview_label = Label.new()
	_boss_preview_label.custom_minimum_size = Vector2(310, 82)
	_boss_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_preview_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_preview_label.clip_text = true
	_boss_preview_label.add_theme_constant_override("line_spacing", 0)
	ShopDecor.style_label(_boss_preview_label, Color("#EFEBDC"))
	row.add_child(_boss_preview_label)
	return _boss_preview_box


## The player's case on the counter: every sticker is a button that sells it.
func _build_case_tray() -> Control:
	_sell_box = PanelContainer.new()
	_sell_box.name = "SellStickersCard"
	_sell_box.custom_minimum_size = Vector2(0, 62)
	_sell_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_INNER, VintageTheme.INK, 2, 8, Vector2(3, 4), 1))
	var pad := ShopDecor.margins(14, 7, 12, 7)
	_sell_box.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	pad.add_child(row)

	var caption := Label.new()
	caption.text = "ПРОДАТЬ ИЗ КЕЙСА\nза половину цены"
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ShopDecor.style_label(caption, VintageTheme.INK_GOLD)
	row.add_child(caption)

	_sell_list = HBoxContainer.new()
	_sell_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_list.add_theme_constant_override("separation", 10)
	row.add_child(_sell_list)

	_sell_cube_pick_btn = Button.new()
	_sell_cube_pick_btn.name = "UseToolScraperButton"
	_sell_cube_pick_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sell_cube_pick_btn.add_theme_constant_override("icon_max_width", 26)
	_sell_cube_pick_btn.focus_mode = Control.FOCUS_NONE
	_sell_cube_pick_btn.custom_minimum_size = Vector2(232, 34)
	_sell_cube_pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sell_cube_pick_btn.add_theme_font_size_override("font_size", VintageTheme.SIZE_SMALL)
	_sell_cube_pick_btn.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	_sell_cube_pick_btn.pressed.connect(func() -> void:
		tool_slot_use_requested.emit(0)
	)
	row.add_child(_sell_cube_pick_btn)
	return _sell_box


func _build_footer() -> Control:
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 18)
	_reroll_button = Button.new()
	_reroll_button.name = "RerollButton"
	_reroll_button.custom_minimum_size = Vector2(240, 40)
	_reroll_button.focus_mode = Control.FOCUS_NONE
	_reroll_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	_reroll_button.pressed.connect(func() -> void:
		reroll_requested.emit()
	)
	footer.add_child(_reroll_button)

	_continue_button = Button.new()
	_continue_button.name = "ContinueButton"
	_continue_button.custom_minimum_size = Vector2(280, 40)
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY)
	_continue_button.text = "Следующий уровень"
	_style_button(_continue_button, VintageTheme.EMERALD, VintageTheme.EMERALD_LIGHT, VintageTheme.INK)
	_continue_button.pressed.connect(func() -> void:
		close_shop()
		continue_requested.emit()
	)
	footer.add_child(_continue_button)
	return footer


func _show_sticker(icon: ItemIcons.Icon, sticker_id: String) -> void:
	var def := StickerManager.get_sticker_def(sticker_id)
	icon.show_item(sticker_id if sticker_id != "" else ItemIcons.EMPTY_STICKER, Color.WHITE, 0 if sticker_id == "" else maxi(0, int(def.get("timer", 0))))


## Fresh goods land on the shelves one after another.
func _land_goods() -> void:
	if not is_inside_tree():
		return
	for i in range(CATEGORY_KEYS.size()):
		var goods: Control = _shelf_slots[CATEGORY_KEYS[i]]["goods"]
		goods.scale = Vector2.ZERO
		var tw := goods.create_tween()
		tw.tween_interval(0.10 + 0.07 * i)
		tw.tween_property(goods, "scale", Vector2(0.86, 1.18), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(goods, "scale", Vector2(1.14, 0.88), 0.09).set_trans(Tween.TRANS_SINE)
		tw.tween_property(goods, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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

	_status_label.text = "Нажмите на товар, чтобы рассмотреть его и купить."
	_status_label.add_theme_color_override("font_color", ShopDecor.CREAM_TEXT)
	refresh_shop(run_mgr, "", cube)
	_land_goods()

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
	_land_goods()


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
	_coins_label.text = str(run_mgr.coins)
	_case_label.text = "Кейс: %d / %d" % [run_mgr.sticker_case.size(), RunManager.MAX_STICKER_CASE_SLOTS]

	# Populate all 4 signed category shelf slots (НАКЛЕЙКИ, КРАСКА, ИНСТРУМЕНТЫ, ДЕТАЛИ)
	# 1. НАКЛЕЙКИ
	var st_slot: Dictionary = _shelf_slots["stickers"]
	var st_icons: Dictionary = st_slot["icons"]
	var st_ic := st_icons["sticker"] as ItemIcons.Icon
	st_ic.visible = true
	if _offered_sticker_id == "":
		_show_sticker(st_ic, "")
		(st_slot["title"] as Label).text = "Витрина этапа пуста"
		_set_badge(st_slot["badge"], st_slot["badge_lbl"], "ЭТАП", VintageTheme.CHOCOLATE, Color("#E8D6B5"))
		_set_price_pill(st_slot["price_pill"], st_slot["price_lbl"], "После Босса", false, false)
	else:
		var def := StickerManager.get_sticker_def(_offered_sticker_id)
		var rarity_meta := StickerManager.get_sticker_rarity_meta(_offered_sticker_id)
		var r_color: Color = rarity_meta["color"]
		var r_bg: Color = rarity_meta["bg"]
		var cost := int(def.get("cost", 4))
		_show_sticker(st_ic, _offered_sticker_id)
		(st_slot["title"] as Label).text = "Наклейка «%s»" % String(def.get("name", "Наклейка"))
		_set_badge(st_slot["badge"], st_slot["badge_lbl"], String(rarity_meta.get("badge", "ОБЫЧНАЯ")), r_bg.lerp(VintageTheme.CHOCOLATE, 0.45), r_color.lerp(Color("#FFF5DD"), 0.25))
		if _sticker_purchased:
			_set_price_pill(st_slot["price_pill"], st_slot["price_lbl"], "Куплено", true, true)
		else:
			_set_price_pill(st_slot["price_pill"], st_slot["price_lbl"], str(cost), false, run_mgr.can_buy_sticker(cost, _offered_sticker_id))

	# 2. КРАСКА (~50% Пигмент / ~50% Цветная пластина)
	var pa_slot: Dictionary = _shelf_slots["paint"]
	var pa_icons: Dictionary = pa_slot["icons"]
	var pg_ic := pa_icons["pigment"] as ItemIcons.Icon
	var pl_ic := pa_icons["plate"] as ItemIcons.Icon
	if _offered_paint_kind == "pigment":
		pg_ic.visible = true
		pl_ic.visible = false
		pg_ic.show_item(pg_ic.id, CubeLogic.get_color(_pigment_color_id))
		(pa_slot["title"] as Label).text = "Пигмент: %s" % RunManager.get_color_display_name(_pigment_color_id)
		_set_badge(pa_slot["badge"], pa_slot["badge_lbl"], "ПИГМЕНТ", Color("#1D5C6E"), Color("#E6FAFF"))
		if _pigment_purchased:
			_set_price_pill(pa_slot["price_pill"], pa_slot["price_lbl"], "Куплено", true, true)
		else:
			_set_price_pill(pa_slot["price_pill"], pa_slot["price_lbl"], str(RunManager.UPGRADE_COST), false, run_mgr.can_buy_upgrade())
	else:
		pg_ic.visible = false
		pl_ic.visible = true
		pl_ic.show_item(pl_ic.id, CubeLogic.get_color(_plate_color_id))
		(pa_slot["title"] as Label).text = "Пластина: %s" % RunManager.get_color_display_name(_plate_color_id)
		_set_badge(pa_slot["badge"], pa_slot["badge_lbl"], "ПОКРАСКА 1 КЛ.", VintageTheme.COBALT, Color("#EAF4FF"))
		if _plate_purchased:
			_set_price_pill(pa_slot["price_pill"], pa_slot["price_lbl"], "Применено", true, true)
		else:
			_set_price_pill(pa_slot["price_pill"], pa_slot["price_lbl"], str(RunManager.WORKSHOP_PLATE_COST), false, run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_PLATE, _last_cube_ref))

	# 3. ИНСТРУМЕНТЫ (Скребок или Магнитный пинцет)
	var to_slot: Dictionary = _shelf_slots["tools"]
	var to_icons: Dictionary = to_slot["icons"]
	var sc_ic := to_icons["scraper"] as ItemIcons.Icon
	var tw_ic := to_icons["tweezers"] as ItemIcons.Icon
	var is_tweezers := (_offered_tool_id == RunManager.WORKSHOP_TWEEZERS)
	sc_ic.visible = not is_tweezers
	tw_ic.visible = is_tweezers
	sc_ic.show_item(sc_ic.id, Color("#E8923A"))
	tw_ic.show_item(tw_ic.id, Color("#38BDF8"))
	var tool_cost := RunManager.WORKSHOP_TWEEZERS_COST if is_tweezers else RunManager.WORKSHOP_SCRAPER_COST
	var tool_title := "Магнитный пинцет (%d/%d)" if is_tweezers else "Скребок (%d/%d)"
	(to_slot["title"] as Label).text = tool_title % [run_mgr.tool_slots.size(), RunManager.MAX_TOOL_SLOTS]
	_set_badge(
		to_slot["badge"],
		to_slot["badge_lbl"],
		"ИНСТРУМЕНТ",
		Color("#1D5C6E") if is_tweezers else VintageTheme.TERRACOTTA,
		Color("#E6FAFF") if is_tweezers else Color("#FFF1DF")
	)
	var tool_bought := _tweezers_purchased if is_tweezers else _scraper_purchased
	if tool_bought:
		_set_price_pill(to_slot["price_pill"], to_slot["price_lbl"], "Куплено", true, true)
	elif run_mgr.is_tool_slots_full():
		_set_price_pill(to_slot["price_pill"], to_slot["price_lbl"], "Занято", false, false)
	else:
		_set_price_pill(to_slot["price_pill"], to_slot["price_lbl"], str(tool_cost), false, run_mgr.can_buy_tool_to_slot(_offered_tool_id))

	# 4. ДЕТАЛИ (~78% Полироль / ~22% Редкая деталь Целый уголок 3x1)
	var pr_slot: Dictionary = _shelf_slots["parts"]
	var pr_icons: Dictionary = pr_slot["icons"]
	var po_ic := pr_icons["polish"] as ItemIcons.Icon
	var co_ic := pr_icons["corner"] as ItemIcons.Icon
	if _offered_part_kind == "polish":
		po_ic.visible = true
		co_ic.visible = false
		po_ic.show_item(po_ic.id, CubeLogic.get_color(_polish_face_color_id))
		(pr_slot["title"] as Label).text = "Полироль: %s" % RunManager.get_face_display_name(_polish_face_color_id)
		_set_badge(pr_slot["badge"], pr_slot["badge_lbl"], "ПОЛИРОЛЬ", Color("#5E2D79"), Color("#F6EAFF"))
		if _polish_purchased:
			_set_price_pill(pr_slot["price_pill"], pr_slot["price_lbl"], "Куплено", true, true)
		else:
			_set_price_pill(pr_slot["price_pill"], pr_slot["price_lbl"], str(RunManager.UPGRADE_COST), false, run_mgr.can_buy_upgrade())
	else:
		po_ic.visible = false
		co_ic.visible = true
		co_ic.show_item(co_ic.id, CubeLogic.get_color(_corner_color_id))
		(pr_slot["title"] as Label).text = "Уголок 3×1: %s" % RunManager.get_color_display_name(_corner_color_id)
		_set_badge(pr_slot["badge"], pr_slot["badge_lbl"], "РЕДКАЯ ДЕТАЛЬ", Color("#6E4412"), Color("#FFE59A"))
		if _corner_purchased:
			_set_price_pill(pr_slot["price_pill"], pr_slot["price_lbl"], "Применено", true, true)
		else:
			_set_price_pill(pr_slot["price_pill"], pr_slot["price_lbl"], str(RunManager.WORKSHOP_CORNER_COST), false, run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_CORNER, _last_cube_ref))

	_apply_shelf_selection_visuals()
	_refresh_inspector(run_mgr)

	# Refresh Progressive Reroll button
	var rr_cost := run_mgr.shop_reroll_cost
	if run_mgr.can_reroll_shop():
		_reroll_button.disabled = false
		_reroll_button.text = "Реролл • %d мон." % rr_cost
		_style_button(_reroll_button, Color("#5E2D79"), Color("#753996"), VintageTheme.INK)
	else:
		_reroll_button.disabled = true
		_reroll_button.text = "Реролл • %d мон." % rr_cost
		VintageTheme.style_disabled_button(_reroll_button)

	if notice != "":
		_status_label.text = notice
		_status_label.add_theme_color_override("font_color", ShopDecor.GOOD_TEXT)

	if _boss_preview_box != null and _boss_preview_label != null:
		var preview_stage := (run_mgr.current_stage + 1) if run_mgr.is_boss_level() else run_mgr.current_stage
		var b_disp := run_mgr.get_boss_modifier_display(preview_stage, _last_cube_ref)
		var b_col: Color = b_disp["boss_color"]
		_boss_preview_swatch.color = b_col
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

	_rebuild_sell_section(run_mgr, _last_cube_ref)


func _apply_shelf_selection_visuals() -> void:
	for k in CATEGORY_KEYS:
		var niche: ShopDecor.Niche = _shelf_slots[k]["niche"]
		niche.selected = k == _selected_item_key
		niche.is_sold = _is_item_key_purchased(k)
		niche.queue_redraw()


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
	badge.add_theme_stylebox_override("panel", VintageTheme.make_style(bg, VintageTheme.INK, 1, 5, Vector2.ZERO, 0))
	lbl.text = text_str
	lbl.add_theme_color_override("font_color", txt_col)


func _set_price_pill(tag: ShopDecor.PriceTag, lbl: Label, text_str: String, bought: bool, affordable: bool) -> void:
	var ink := VintageTheme.INK_DEEP
	if bought:
		tag.set_look(Color("#CFE8C4"), VintageTheme.INK)
		ink = VintageTheme.INK_EMERALD
	elif affordable:
		tag.set_look(Color("#FFE08A"), VintageTheme.INK)
	else: # too expensive or no room for it
		tag.set_look(Color("#CDBB99"), VintageTheme.INK)
		ink = Color("#7A3B2A")
	lbl.text = text_str
	lbl.add_theme_color_override("font_color", ink)
	var is_price := text_str.is_valid_int()
	lbl.add_theme_font_size_override("font_size", VintageTheme.SIZE_BODY if is_price else VintageTheme.SIZE_SMALL)
	(lbl.get_parent().get_child(1) as Control).visible = is_price


func _refresh_inspector(run_mgr: RunManager) -> void:
	for ic: Control in [_insp_sticker_icon, _insp_pigment_icon, _insp_polish_icon, _insp_plate_icon, _insp_corner_icon, _insp_scraper_icon, _insp_tweezers_icon]:
		ic.visible = false
	_insp_icon_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.INK, 2, 10, Vector2.ZERO, 0))

	match _selected_item_key:
		"stickers":
			_insp_sticker_icon.visible = true
			_show_sticker(_insp_sticker_icon, _offered_sticker_id)
			if _offered_sticker_id == "":
				_insp_title_label.text = "Витрина этапа пуста"
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ЭТАП", VintageTheme.CHOCOLATE, Color("#E8D6B5"))
				_insp_price_label.text = "—"
				_insp_desc_label.text = "Все уникальные наклейки этого этапа уже встречались."
				_insp_note_label.text = "Новые появятся после Босса."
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
				_insp_icon_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, r_border.lerp(VintageTheme.INK, 0.25), 2, 10, Vector2.ZERO, 0))
				_insp_title_label.text = "Наклейка «%s»" % String(def.get("name", "Наклейка"))
				_set_badge(_insp_rarity_badge, _insp_rarity_label, String(rarity_meta.get("badge", "ОБЫЧНАЯ")), r_bg.lerp(VintageTheme.CHOCOLATE, 0.45), r_color.lerp(Color("#FFF5DD"), 0.25))
				_insp_price_label.text = str(cost)
				_insp_desc_label.text = String(def.get("full_desc", ""))
				_insp_note_label.text = "Продать потом можно за %d мон." % sell_p
				if _sticker_purchased:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Куплено"
					VintageTheme.style_disabled_button(_insp_buy_button, VintageTheme.INK_EMERALD, VintageTheme.INK_EMERALD, Color("#D5E7CE"))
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
				_insp_pigment_icon.show_item(_insp_pigment_icon.id, CubeLogic.get_color(_pigment_color_id))
				_insp_title_label.text = "Пигмент: %s" % RunManager.get_color_display_name(_pigment_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "КРАСКА • ПИГМЕНТ", Color("#1D5C6E"), Color("#E6FAFF"))
				_insp_price_label.text = str(RunManager.UPGRADE_COST)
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
				_insp_note_label.text = "Действует до конца забега."
				_refresh_upgrade_button(_insp_buy_button, _pigment_purchased, run_mgr != null and run_mgr.can_buy_upgrade(), RunManager.UPGRADE_COST)
			else:
				_insp_plate_icon.visible = true
				_insp_plate_icon.show_item(_insp_plate_icon.id, CubeLogic.get_color(_plate_color_id))
				_insp_title_label.text = "Пластина: %s" % RunManager.get_color_display_name(_plate_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "КРАСКА • ПЛАСТИНА", VintageTheme.COBALT, Color("#EAF4FF"))
				_insp_price_label.text = str(RunManager.WORKSHOP_PLATE_COST)
				_insp_desc_label.text = "Перекрашивает 1 выбранную клетку на 3D-кубе в «%s» цвет навсегда." % RunManager.get_color_display_name(_plate_color_id)
				_insp_note_label.text = "Клетку выберете прямо на кубе."
				var can_pl := run_mgr != null and run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_PLATE, _last_cube_ref)
				_refresh_workshop_button(_insp_buy_button, _plate_purchased, can_pl, RunManager.WORKSHOP_PLATE_COST, VintageTheme.COBALT, VintageTheme.COBALT_LIGHT, VintageTheme.INK, "")

		"tools":
			var is_tw := (_offered_tool_id == RunManager.WORKSHOP_TWEEZERS)
			var t_cnt := run_mgr.tool_slots.size() if run_mgr != null else 0
			if is_tw:
				_insp_tweezers_icon.visible = true
				_insp_tweezers_icon.show_item(_insp_tweezers_icon.id, Color("#38BDF8"))
				_insp_title_label.text = "Магнитный пинцет (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ИНСТРУМЕНТ", Color("#1D5C6E"), Color("#E6FAFF"))
				_insp_price_label.text = str(RunManager.WORKSHOP_TWEEZERS_COST)
				_insp_desc_label.text = "Меняет местами 2 соседние клетки на одной грани (цвет, наклейки, +бонус Бомбы) БЕЗ траты хода."
				_insp_note_label.text = "Можно применить в лавке и на уровне."
				if _tweezers_purchased:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Куплено"
					VintageTheme.style_disabled_button(_insp_buy_button, VintageTheme.INK_EMERALD, VintageTheme.INK_EMERALD, Color("#D5E7CE"))
				elif run_mgr != null and run_mgr.is_tool_slots_full():
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Нет места (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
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
				_insp_scraper_icon.show_item(_insp_scraper_icon.id, Color("#E8923A"))
				_insp_title_label.text = "Скребок (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ИНСТРУМЕНТ", VintageTheme.TERRACOTTA, Color("#FFF1DF"))
				_insp_price_label.text = str(RunManager.WORKSHOP_SCRAPER_COST)
				_insp_desc_label.text = "В слот Инструментов: снимает наклейку за 50% цены ИЛИ стирает цвет в чёрный квадрат."
				_insp_note_label.text = "Можно применить в лавке и на уровне."
				if _scraper_purchased:
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Куплено"
					VintageTheme.style_disabled_button(_insp_buy_button, VintageTheme.INK_EMERALD, VintageTheme.INK_EMERALD, Color("#D5E7CE"))
				elif run_mgr != null and run_mgr.is_tool_slots_full():
					_insp_buy_button.disabled = true
					_insp_buy_button.text = "Нет места (%d/%d)" % [t_cnt, RunManager.MAX_TOOL_SLOTS]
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
				_insp_polish_icon.show_item(_insp_polish_icon.id, CubeLogic.get_color(_polish_face_color_id))
				_insp_title_label.text = "Полироль: %s сторона" % RunManager.get_face_display_name(_polish_face_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "ДЕТАЛИ • ПОЛИРОЛЬ", Color("#5E2D79"), Color("#F6EAFF"))
				_insp_price_label.text = str(RunManager.UPGRADE_COST)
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
				_refresh_upgrade_button(_insp_buy_button, _polish_purchased, run_mgr != null and run_mgr.can_buy_upgrade(), RunManager.UPGRADE_COST)
			else:
				_insp_corner_icon.visible = true
				_insp_corner_icon.show_item(_insp_corner_icon.id, CubeLogic.get_color(_corner_color_id))
				_insp_icon_box.add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT_SLOT, VintageTheme.BRASS, 2, 10, Vector2.ZERO, 0))
				_insp_title_label.text = "Уголок 3×1: %s" % RunManager.get_color_display_name(_corner_color_id)
				_set_badge(_insp_rarity_badge, _insp_rarity_label, "РЕДКАЯ ДЕТАЛЬ", Color("#6E4412"), Color("#FFE59A"))
				_insp_price_label.text = str(RunManager.WORKSHOP_CORNER_COST)
				_insp_desc_label.text = "Перекрашивает сразу все 3 цветные грани одного углового кубика в «%s»." % RunManager.get_color_display_name(_corner_color_id)
				_insp_note_label.text = "Угол выберете прямо на кубе."
				var can_co := run_mgr != null and run_mgr.can_buy_workshop_item(RunManager.WORKSHOP_CORNER, _last_cube_ref)
				_refresh_workshop_button(_insp_buy_button, _corner_purchased, can_co, RunManager.WORKSHOP_CORNER_COST, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK, "")
	_insp_price_coin.visible = _insp_price_label.text.is_valid_int()
	_refresh_effect()


func _refresh_effect() -> void:
	var icon: ItemIcons.Icon = null
	for ic: ItemIcons.Icon in _insp_icon_holder.get_children():
		if ic.visible:
			icon = ic
	var effect := ItemEffects.of(icon.id if icon != null else "", icon.tint if icon != null else Color.WHITE)
	_insp_zone.texture = ComboIcons.draw(effect["cells"], effect["color"], effect["extra"])
	for old in _insp_facts.get_children():
		_insp_facts.remove_child(old)
		old.queue_free()
	for fact: Array in effect["facts"]:
		var plate := PanelContainer.new()
		plate.add_theme_stylebox_override("panel", VintageTheme.make_style(Color("#FFF8E6"), fact[1], 2, 5, Vector2.ZERO, 0))
		var pad := ShopDecor.margins(6, 2, 6, 2)
		plate.add_child(pad)
		var lbl := Label.new()
		lbl.text = fact[0]
		ShopDecor.style_label(lbl, fact[1])
		pad.add_child(lbl)
		_insp_facts.add_child(plate)


func _rebuild_sell_section(run_mgr: RunManager, _cube: CubeLogic) -> void:
	if _sell_list == null:
		return
	for ch in _sell_list.get_children():
		(ch as Control).visible = false # still in the tree: it may be the button being clicked
		ch.queue_free()

	for idx in range(RunManager.MAX_STICKER_CASE_SLOTS):
		if idx >= run_mgr.sticker_case.size():
			var place := ShopDecor.EmptyPlace.new()
			place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_sell_list.add_child(place)
			continue
		var item: Dictionary = run_mgr.sticker_case[idx]
		var sid := String(item.get("id", ""))
		var short_n := String(StickerManager.get_sticker_def(sid).get("name", "Наклейка"))
		var sell_p := StickerManager.get_sticker_sell_price(item)
		var btn := Button.new()
		btn.name = "SellCase_%d" % idx
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.tooltip_text = "Продать «%s» из Кейса за %d мон.%s" % [
			short_n,
			sell_p,
			" (+1 «Перемешать»)" if sid == StickerManager.ID_MASOCHIST else "",
		]
		_style_button(btn, VintageTheme.UMBER, VintageTheme.UMBER_LIGHT, VintageTheme.INK)
		btn.pressed.connect(func() -> void:
			sell_case_sticker_requested.emit(idx)
		)
		_sell_list.add_child(btn)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 5.0
		row.offset_right = -10.0
		row.add_theme_constant_override("separation", 5)
		btn.add_child(row)
		var icon := ItemIcons.Icon.new()
		icon.custom_minimum_size = Vector2(40, 40)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_show_sticker(icon, sid)
		row.add_child(icon)
		var name_lbl := FitLabel.new()
		name_lbl.text = short_n
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.size_flags_vertical = Control.SIZE_FILL
		name_lbl.clip_text = true
		ShopDecor.style_label(name_lbl, ShopDecor.CREAM_TEXT)
		row.add_child(name_lbl)
		var gain := Label.new()
		gain.text = "+%d" % sell_p
		gain.size_flags_vertical = Control.SIZE_FILL
		gain.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ShopDecor.style_label(gain, Color("#FFD976"), VintageTheme.SIZE_BODY)
		row.add_child(gain)
		row.add_child(ShopDecor.Coin.new(16.0))

	if _sell_cube_pick_btn != null:
		var tool_cnt := run_mgr.tool_slots.size()
		if tool_cnt > 0:
			var first_id := String((run_mgr.tool_slots[0] as Dictionary).get("id", ""))
			var first_lbl := "Использовать Пинцет" if first_id == RunManager.WORKSHOP_TWEEZERS else "Использовать Скребок"
			_sell_cube_pick_btn.icon = ItemIcons.texture(first_id)
			_sell_cube_pick_btn.disabled = false
			_sell_cube_pick_btn.text = "%s (%d/%d)" % [first_lbl, tool_cnt, RunManager.MAX_TOOL_SLOTS]
			_style_button(_sell_cube_pick_btn, VintageTheme.COBALT if first_id == RunManager.WORKSHOP_TWEEZERS else VintageTheme.TERRACOTTA, VintageTheme.COBALT_LIGHT if first_id == RunManager.WORKSHOP_TWEEZERS else VintageTheme.TERRACOTTA_LIGHT, VintageTheme.INK)
		else:
			_sell_cube_pick_btn.disabled = true
			_sell_cube_pick_btn.icon = null
			_sell_cube_pick_btn.text = "Нет инструментов (0/%d)" % RunManager.MAX_TOOL_SLOTS
			VintageTheme.style_disabled_button(_sell_cube_pick_btn, Color("#7D6347"), Color("#6B533B"), Color("#D7C39B"), 8)


func _refresh_upgrade_button(btn: Button, purchased: bool, can_afford: bool, cost: int) -> void:
	if purchased:
		btn.disabled = true
		btn.text = "Куплено"
		VintageTheme.style_disabled_button(btn, VintageTheme.INK_EMERALD, VintageTheme.INK_EMERALD, Color("#D5E7CE"), 8)
	elif can_afford:
		btn.disabled = false
		btn.text = "Купить • %d мон." % cost
		_style_button(btn, VintageTheme.COBALT, VintageTheme.COBALT_LIGHT, VintageTheme.INK)
	else:
		btn.disabled = true
		btn.text = "Нужно %d мон." % cost
		VintageTheme.style_disabled_button(btn, Color("#7D6347"), Color("#6B533B"), Color("#D7C39B"), 8)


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
		VintageTheme.style_disabled_button(btn, VintageTheme.INK_EMERALD, VintageTheme.INK_EMERALD, Color("#D5E7CE"), 8)
	elif can_use:
		btn.disabled = false
		btn.text = "Выбрать на кубе • %d мон." % cost
		_style_button(btn, bg, hover, border)
	else:
		btn.disabled = true
		btn.text = disabled_reason if disabled_reason != "" else ("Нужно %d мон." % cost)
		VintageTheme.style_disabled_button(btn, Color("#7D6347"), Color("#6B533B"), Color("#D7C39B"), 8)


func close_shop() -> void:
	visible = false


func _make_style(bg: Color, border: Color, border_w: int, radius: int, shadow: int) -> StyleBoxFlat:
	var offset_vec := Vector2(2, 3) if shadow > 0 else Vector2.ZERO
	var sh := 1 if shadow > 0 else 0
	return VintageTheme.make_style(bg, border, border_w, radius, offset_vec, sh)


func _style_button(btn: Button, bg: Color, hover: Color, border: Color) -> void:
	VintageTheme.style_button(btn, bg, hover, border)


func _style_gold_button(btn: Button) -> void:
	VintageTheme.style_gold_button(btn)
