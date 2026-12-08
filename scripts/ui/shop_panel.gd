class_name ShopPanel
extends Control
## Between-level Balatro-style Speedcuber Shop offering special stickers and permanent color/face upgrades.

signal buy_requested(sticker_id: String)
signal pigment_buy_requested(color_id: int)
signal polish_buy_requested(face_color_id: int)
signal continue_requested

var _card: PanelContainer
var _coins_label: Label
var _case_label: Label
var _buy_button: Button
var _continue_button: Button
var _status_label: Label
var _item_card: PanelContainer

var _pigment_ui: Dictionary = {}
var _polish_ui: Dictionary = {}
var _pigment_icon: _PigmentShopIcon
var _polish_icon: _PolishShopIcon

var _pigment_color_id: int = RunManager.COLOR_GREEN
var _polish_face_color_id: int = RunManager.COLOR_RED
var _pigment_purchased: bool = false
var _polish_purchased: bool = false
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
	_card.custom_minimum_size = Vector2(680, 0)
	_card.add_theme_stylebox_override("panel", _make_style(Color("#111B27"), Color("#F9CA24"), 3, 16, 12))
	center.add_child(_card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 24)
	pad.add_theme_constant_override("margin_right", 24)
	pad.add_theme_constant_override("margin_top", 20)
	pad.add_theme_constant_override("margin_bottom", 20)
	_card.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	pad.add_child(vbox)

	# Header Row: Title + Coins + Case Fill
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "МАГАЗИН СПИДКУБЕРА"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#F9CA24"))
	header.add_child(title)

	var coins_pill := PanelContainer.new()
	coins_pill.add_theme_stylebox_override("panel", _make_style(Color("#1C2C3D"), Color("#F9CA24"), 2, 8, 0))
	header.add_child(coins_pill)

	var coins_pad := MarginContainer.new()
	coins_pad.add_theme_constant_override("margin_left", 10)
	coins_pad.add_theme_constant_override("margin_right", 10)
	coins_pad.add_theme_constant_override("margin_top", 4)
	coins_pad.add_theme_constant_override("margin_bottom", 4)
	coins_pill.add_child(coins_pad)

	_coins_label = Label.new()
	_coins_label.text = "Монеты: 8"
	_coins_label.add_theme_font_size_override("font_size", 14)
	_coins_label.add_theme_color_override("font_color", Color("#F9CA24"))
	coins_pad.add_child(_coins_label)

	var case_pill := PanelContainer.new()
	case_pill.add_theme_stylebox_override("panel", _make_style(Color("#1C2C3D"), Color("#39546E"), 2, 8, 0))
	header.add_child(case_pill)

	var case_pad := MarginContainer.new()
	case_pad.add_theme_constant_override("margin_left", 10)
	case_pad.add_theme_constant_override("margin_right", 10)
	case_pad.add_theme_constant_override("margin_top", 4)
	case_pad.add_theme_constant_override("margin_bottom", 4)
	case_pill.add_child(case_pad)

	_case_label = Label.new()
	_case_label.text = "Кейс: 0 / 3"
	_case_label.add_theme_font_size_override("font_size", 14)
	_case_label.add_theme_color_override("font_color", Color("#74EBD5"))
	case_pad.add_child(_case_label)

	# Lightning Sticker Product Card
	_item_card = PanelContainer.new()
	_item_card.name = "LightningItemCard"
	_item_card.add_theme_stylebox_override("panel", _make_style(Color("#182534"), Color("#3D5A80"), 2, 12, 4))
	vbox.add_child(_item_card)

	var item_pad := MarginContainer.new()
	item_pad.add_theme_constant_override("margin_left", 16)
	item_pad.add_theme_constant_override("margin_right", 16)
	item_pad.add_theme_constant_override("margin_top", 14)
	item_pad.add_theme_constant_override("margin_bottom", 14)
	_item_card.add_child(item_pad)

	var item_row := HBoxContainer.new()
	item_row.add_theme_constant_override("separation", 14)
	item_pad.add_child(item_row)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(74, 74)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.add_theme_stylebox_override("panel", _make_style(Color("#101720"), Color("#FFE600"), 2, 10, 0))
	item_row.add_child(icon_box)

	var lightning_icon := _LightningShopIcon.new()
	lightning_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_box.add_child(lightning_icon)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 4)
	item_row.add_child(info_col)

	var def := StickerManager.get_sticker_def(StickerManager.ID_LIGHTNING)

	var item_title := Label.new()
	item_title.text = "Наклейка «%s»" % String(def.get("name", "Молния"))
	item_title.add_theme_font_size_override("font_size", 17)
	item_title.add_theme_color_override("font_color", Color("#FFE600"))
	info_col.add_child(item_title)

	var item_desc := Label.new()
	item_desc.text = String(def.get("full_desc", ""))
	item_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_desc.add_theme_font_size_override("font_size", 13)
	item_desc.add_theme_color_override("font_color", Color("#C8D6E5"))
	info_col.add_child(item_desc)

	_buy_button = Button.new()
	_buy_button.name = "BuyLightningButton"
	_buy_button.custom_minimum_size = Vector2(138, 48)
	_buy_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buy_button.focus_mode = Control.FOCUS_NONE
	_buy_button.add_theme_font_size_override("font_size", 15)
	_buy_button.text = "Купить • %d" % StickerManager.LIGHTNING_COST
	_buy_button.pressed.connect(func() -> void:
		buy_requested.emit(StickerManager.ID_LIGHTNING)
	)
	item_row.add_child(_buy_button)

	# Slot 2: Random Pigment (Color upgrade)
	_pigment_icon = _PigmentShopIcon.new()
	_pigment_ui = _build_upgrade_row(
		vbox,
		"PigmentItemCard",
		"BuyPigmentButton",
		_pigment_icon,
		Color("#74EBD5"),
		func() -> void:
			pigment_buy_requested.emit(_pigment_color_id)
	)

	# Slot 3: Random Polish (Face upgrade)
	_polish_icon = _PolishShopIcon.new()
	_polish_ui = _build_upgrade_row(
		vbox,
		"PolishItemCard",
		"BuyPolishButton",
		_polish_icon,
		Color("#F9CA24"),
		func() -> void:
			polish_buy_requested.emit(_polish_face_color_id)
	)

	# Hint / status label
	_status_label = Label.new()
	_status_label.text = "Купленные наклейки попадают в Кейс внизу экрана."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color("#8395A7"))
	vbox.add_child(_status_label)

	# Continue button
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(footer)

	_continue_button = Button.new()
	_continue_button.name = "ContinueButton"
	_continue_button.custom_minimum_size = Vector2(250, 44)
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.add_theme_font_size_override("font_size", 16)
	_continue_button.text = "Продолжить к уровню"
	_style_button(_continue_button, Color("#1E8449"), Color("#27AE60"), Color("#2ED573"))
	_continue_button.pressed.connect(func() -> void:
		close_shop()
		continue_requested.emit()
	)
	footer.add_child(_continue_button)


func _build_upgrade_row(
	parent_vbox: VBoxContainer,
	card_name: String,
	btn_name: String,
	icon_ctrl: Control,
	border_col: Color,
	on_pressed: Callable
) -> Dictionary:
	var card := PanelContainer.new()
	card.name = card_name
	card.add_theme_stylebox_override("panel", _make_style(Color("#182534"), Color("#3D5A80"), 2, 12, 4))
	parent_vbox.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	card.add_child(pad)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pad.add_child(row)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(68, 68)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.add_theme_stylebox_override("panel", _make_style(Color("#101720"), border_col, 2, 10, 0))
	row.add_child(icon_box)

	icon_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_box.add_child(icon_ctrl)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", 4)
	row.add_child(info_col)

	var title_lbl := Label.new()
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", border_col)
	info_col.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color("#C8D6E5"))
	info_col.add_child(desc_lbl)

	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(146, 46)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 15)
	btn.pressed.connect(on_pressed)
	row.add_child(btn)

	return {
		"card": card,
		"icon_box": icon_box,
		"title": title_lbl,
		"desc": desc_lbl,
		"btn": btn,
	}


func open_shop(run_mgr: RunManager, custom_rng: RandomNumberGenerator = null) -> void:
	visible = true
	var r := custom_rng if custom_rng != null else _rng
	_pigment_color_id = RunManager.COLOR_ORDER[r.randi_range(0, RunManager.COLOR_ORDER.size() - 1)]
	_polish_face_color_id = RunManager.COLOR_ORDER[r.randi_range(0, RunManager.COLOR_ORDER.size() - 1)]
	_pigment_purchased = false
	_polish_purchased = false

	_status_label.text = "Купленные наклейки попадают в Кейс внизу экрана, а улучшения действуют весь забег."
	_status_label.add_theme_color_override("font_color", Color("#8395A7"))
	refresh_shop(run_mgr)

	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.90, 0.90)
	_card.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.18)


func mark_pigment_purchased() -> void:
	_pigment_purchased = true


func mark_polish_purchased() -> void:
	_polish_purchased = true


func is_pigment_purchased() -> bool:
	return _pigment_purchased


func is_polish_purchased() -> bool:
	return _polish_purchased


func get_pigment_color_id() -> int:
	return _pigment_color_id


func get_polish_face_color_id() -> int:
	return _polish_face_color_id


func refresh_shop(run_mgr: RunManager, notice: String = "") -> void:
	if run_mgr == null:
		return
	_coins_label.text = "Монеты: %d" % run_mgr.coins
	_case_label.text = "Кейс: %d / %d" % [run_mgr.sticker_case.size(), RunManager.MAX_STICKER_CASE_SLOTS]

	var cost := StickerManager.LIGHTNING_COST
	if run_mgr.can_buy_sticker(cost):
		_buy_button.disabled = false
		_buy_button.text = "Купить • %d" % cost
		_style_button(_buy_button, Color("#B45309"), Color("#D97706"), Color("#FFE600"))
	else:
		_buy_button.disabled = true
		if run_mgr.is_case_full():
			_buy_button.text = "Кейс полон (3/3)"
		else:
			_buy_button.text = "Нужно %d монет" % cost
		var dis := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 10, 0)
		_buy_button.add_theme_stylebox_override("disabled", dis)
		_buy_button.add_theme_color_override("font_disabled_color", Color("#6B7C93"))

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

	if notice != "":
		_status_label.text = notice
		_status_label.add_theme_color_override("font_color", Color("#2ED573"))


func _refresh_upgrade_button(btn: Button, purchased: bool, can_afford: bool, cost: int) -> void:
	if purchased:
		btn.disabled = true
		btn.text = "Куплено"
		var done_style := _make_style(Color("#152B24"), Color("#2ED573"), 1, 10, 0)
		btn.add_theme_stylebox_override("disabled", done_style)
		btn.add_theme_color_override("font_disabled_color", Color("#2ED573"))
	elif can_afford:
		btn.disabled = false
		btn.text = "Купить • %d" % cost
		_style_button(btn, Color("#1B4F72"), Color("#2471A3"), Color("#74EBD5"))
	else:
		btn.disabled = true
		btn.text = "Нужно %d монет" % cost
		var dis := _make_style(Color("#1A232E"), Color("#394B5E"), 1, 10, 0)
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
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 2, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_style(hover, Color("#F9CA24"), 2, 10, 3))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.2), border, 2, 10, 0))


class _LightningShopIcon extends Control:
	func _draw() -> void:
		var c := size * 0.5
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

		var font := ThemeDB.fallback_font
		if font != null:
			var bp := c + Vector2(19, 19)
			draw_circle(bp, 10.0, Color("#0B1016"))
			draw_arc(bp, 10.0, 0.0, TAU, 16, Color("#FFE600"), 1.6, true)
			draw_string(font, bp + Vector2(-3.5, 4.5), "3", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#FFE600"))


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
		# Sparkle cross at top-right corner
		var sp := c + Vector2(14, -14)
		draw_line(sp + Vector2(-5, 0), sp + Vector2(5, 0), Color("#FFFFFF"), 2.0)
		draw_line(sp + Vector2(0, -5), sp + Vector2(0, 5), Color("#FFFFFF"), 2.0)
