class_name VintageTheme
extends RefCounted
## Shared 1930s parchment-and-ink palette, type scale, card styling and Rubber Hose button bounce.
## Rule of thumb: one ink outline per object. Anything inside a card uses make_flat().

const PARCHMENT := Color("#F2E4C6")
const PARCHMENT_INNER := Color("#E5D2AB")
const PARCHMENT_DEEP := Color("#D8C196")
const PARCHMENT_SLOT := Color("#2B1F16")

const CHOCOLATE := Color("#261C14")
const CHOCOLATE_LIGHT := Color("#36281D")

const INK := Color("#18100A")
const INK_DEEP := Color("#18100A")
const INK_TEXT := Color("#23170D")
const INK_MUTED := Color("#4A321E")

const CHIP_BLUE_TEXT := Color("#195EC9")
const CHIP_BLUE_POPUP := Color("#45A6FF")
const CHIP_BLUE_HEX := "#195EC9"

const MULT_WINE_TEXT := Color("#CC4812")
const MULT_ORANGE_POPUP := Color("#FF7D33")
const MULT_WINE_HEX := "#CC4812"
const MULT_CREAM_OUTLINE := Color("#FAF0D2")
const MULT_OUTLINE_HEX := "#F8E5B8"

## One typeface, three cuts. Number uses tabular figures so counters do not jitter.
const FONT_TEXT := preload("res://fonts/jost_text.tres")
const FONT_BOLD := preload("res://fonts/jost_bold.tres")
const FONT_NUMBER := preload("res://fonts/jost_number.tres")

## The whole UI uses these four text sizes.
const SIZE_S := 12
const SIZE_M := 14
const SIZE_L := 17
const SIZE_XL := 22

const INK_GOLD := Color("#8A5000")
const INK_EMERALD := Color("#17633B")
const INK_TEAL := Color("#155E63")
const INK_CRIMSON := Color("#9E2A1C")
const INK_COBALTSLATE := Color("#1A5276")
const INK_PLUM := Color("#5E2D79")

const BRASS := Color("#D8A23B")
const BRASS_LIGHT := Color("#EAC05C")
const TERRACOTTA := Color("#B53D2E")
const TERRACOTTA_LIGHT := Color("#CC4F3F")
const EMERALD := Color("#267549")
const EMERALD_LIGHT := Color("#338F5C")
const COBALT := Color("#215A87")
const COBALT_LIGHT := Color("#2C73AB")
const UMBER := Color("#4D3928")
const UMBER_LIGHT := Color("#664C36")

const BACKDROP := Color(0.08, 0.05, 0.03, 0.80)


## A card or button lying on the table: ink outline and, when raised, a soft shadow.
static func make_style(bg: Color, border: Color = INK, border_w: int = 2, radius: int = 10, raised: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if raised:
		sb.shadow_color = Color(INK, 0.30)
		sb.shadow_size = 5
		sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


## A tinted area inside a card: no outline, no shadow.
static func make_flat(bg: Color, radius: int = 8) -> StyleBoxFlat:
	return make_style(bg, bg, 0, radius, false)


static func style_chip_label(lbl: Label, on_dark_bg: bool = false) -> void:
	lbl.add_theme_font_override("font", FONT_NUMBER)
	lbl.add_theme_color_override("font_color", CHIP_BLUE_POPUP if on_dark_bg else CHIP_BLUE_TEXT)
	if on_dark_bg:
		_lift_label(lbl)


static func style_mult_label(lbl: Label, on_dark_bg: bool = false) -> void:
	lbl.add_theme_font_override("font", FONT_NUMBER)
	lbl.add_theme_color_override("font_color", MULT_ORANGE_POPUP if on_dark_bg else MULT_WINE_TEXT)
	if on_dark_bg:
		_lift_label(lbl)


## Numbers that pop up over the cube have no card behind them, so they carry their own shadow.
static func _lift_label(lbl: Label) -> void:
	lbl.add_theme_color_override("font_shadow_color", Color("#0C0805", 0.94))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)


static func style_button(
	btn: Button,
	bg: Color,
	hover: Color,
	border: Color = INK,
	text_col: Color = Color("#FFF7E6"),
	radius: int = 10,
	border_w: int = 2
) -> void:
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	var styles := {"normal": bg, "hover": hover, "pressed": bg.darkened(0.12)}
	for state: String in styles:
		var sb := make_style(styles[state], border, border_w, radius, state != "pressed")
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		btn.add_theme_stylebox_override(state, sb)
	attach_rubber_hose(btn)


## For everything that is not the main action on screen.
static func style_quiet_button(btn: Button, radius: int = 10) -> void:
	style_button(btn, PARCHMENT_INNER, PARCHMENT_DEEP, INK, INK_TEXT, radius)


static func style_gold_button(btn: Button, radius: int = 10) -> void:
	style_button(btn, BRASS, BRASS_LIGHT, INK, INK_TEXT, radius, 2)


## [param done] marks something already bought or applied rather than unavailable.
static func style_disabled_button(btn: Button, done: bool = false) -> void:
	btn.add_theme_stylebox_override("disabled", make_flat(Color("#D5E7CE") if done else PARCHMENT_DEEP, 10))
	btn.add_theme_color_override("font_disabled_color", INK_EMERALD if done else INK_MUTED)


static func style_slider(slider: HSlider) -> void:
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var track := make_flat(Color("#BFA577"), 4)
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0
	var fill := make_flat(BRASS, 4)
	fill.content_margin_top = 4.0
	fill.content_margin_bottom = 4.0
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", make_flat(BRASS_LIGHT, 4))


static func attach_rubber_hose(btn: Control, hover_scale: float = 1.055) -> void:
	if btn == null or btn.has_meta("_rubber_hose_bound"):
		return
	btn.set_meta("_rubber_hose_bound", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.mouse_entered.connect(func() -> void:
		if btn is BaseButton and (btn as BaseButton).disabled:
			return
		_tween_rubber_scale(btn, Vector2(hover_scale, hover_scale), 0.16, Tween.TRANS_BACK, Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		_tween_rubber_scale(btn, Vector2.ONE, 0.14, Tween.TRANS_BACK, Tween.EASE_OUT)
	)
	if btn is BaseButton:
		var base_btn := btn as BaseButton
		base_btn.button_down.connect(func() -> void:
			if base_btn.disabled:
				return
			_tween_rubber_scale(btn, Vector2(0.93, 1.05), 0.07, Tween.TRANS_QUAD, Tween.EASE_OUT)
		)
		base_btn.button_up.connect(func() -> void:
			var target := Vector2(hover_scale, hover_scale) if Rect2(Vector2.ZERO, btn.size).has_point(btn.get_local_mouse_position()) else Vector2.ONE
			_tween_rubber_scale(btn, target, 0.18, Tween.TRANS_BACK, Tween.EASE_OUT)
		)


static func _tween_rubber_scale(ctrl: Control, target: Vector2, duration: float, trans: int, ease_mode: int) -> void:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	if ctrl.has_meta("_rh_tween"):
		var prev = ctrl.get_meta("_rh_tween")
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "scale", target, duration).set_trans(trans).set_ease(ease_mode)
	ctrl.set_meta("_rh_tween", tw)
