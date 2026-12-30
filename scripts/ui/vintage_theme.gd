class_name VintageTheme
extends RefCounted
## Shared 1930s vintage parchment/ink card styling, color palette, and Rubber Hose button bounce.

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

const CHIP_PILL_BG := Color("#F2E4C6")
const CHIP_BLUE_TEXT := Color("#195EC9")
const CHIP_BLUE_POPUP := Color("#45A6FF")
const CHIP_BLUE_HEX := "#195EC9"

const MULT_PILL_BG := Color("#F2E4C6")
const MULT_WINE_TEXT := Color("#CC4812")
const MULT_ORANGE_POPUP := Color("#FF7D33")
const MULT_WINE_HEX := "#CC4812"
const MULT_CREAM_OUTLINE := Color("#FAF0D2")
const MULT_OUTLINE_HEX := "#F8E5B8"

## One pixel typeface. Its pixels land exactly on screen pixels in Full HD at these three sizes.
const PIXEL := preload("res://fonts/craft.ttf")
const PIXEL_BOLD := preload("res://fonts/craft_bold.ttf")
const SIZE_SMALL := 12
const SIZE_BODY := 18
const SIZE_TITLE := 24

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


static func make_style(
	bg: Color,
	border: Color = INK,
	border_w: int = 3,
	radius: int = 12,
	shadow_offset: Vector2 = Vector2(3, 4),
	shadow_size: int = 1
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow_size > 0 and shadow_offset.length_squared() > 0.0:
		sb.shadow_color = Color("#18100A", 0.90)
		sb.shadow_size = shadow_size
		sb.shadow_offset = shadow_offset
	elif shadow_size > 0:
		sb.shadow_color = Color("#18100A", 0.72)
		sb.shadow_size = shadow_size
	return sb


static func style_chip_label(lbl: Label, on_dark_bg: bool = false, _outline_sz: int = 0) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", PIXEL_BOLD)
	lbl.remove_theme_color_override("font_outline_color")
	lbl.add_theme_constant_override("outline_size", 0)
	if on_dark_bg:
		lbl.add_theme_color_override("font_color", CHIP_BLUE_POPUP)
		lbl.add_theme_color_override("font_shadow_color", Color("#0C0805", 0.94))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	else:
		lbl.add_theme_color_override("font_color", CHIP_BLUE_TEXT)
		lbl.add_theme_color_override("font_shadow_color", Color("#18100A", 0.28))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)


static func style_mult_label(lbl: Label, on_dark_bg: bool = false, _outline_sz: int = 0) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", PIXEL_BOLD)
	lbl.remove_theme_color_override("font_outline_color")
	lbl.add_theme_constant_override("outline_size", 0)
	if on_dark_bg:
		lbl.add_theme_color_override("font_color", MULT_ORANGE_POPUP)
		lbl.add_theme_color_override("font_shadow_color", Color("#0C0805", 0.94))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	else:
		lbl.add_theme_color_override("font_color", MULT_WINE_TEXT)
		lbl.add_theme_color_override("font_shadow_color", Color("#18100A", 0.28))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)


static func attach_cartoon_frame(panel: Control, add_inner_line: bool = true, add_rivets: bool = true, inner_inset: float = 5.5) -> void:
	if panel == null or panel.has_node("_VintageFrameOverlay"):
		return
	var deco := _VintageFrameOverlay.new()
	deco.name = "_VintageFrameOverlay"
	deco.draw_inner_line = add_inner_line
	deco.draw_rivets = add_rivets
	deco.inset = inner_inset
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.z_index = 2
	deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(deco)
	panel.resized.connect(deco.queue_redraw)


## The wooden signboard from the shop, for any screen title.
static func style_title_plaque(lbl: Label, wood: Color = Color("#3C2415"), font_size: int = SIZE_TITLE) -> void:
	var board := make_style(wood, INK, 3, 10, Vector2(2, 3), 1)
	board.content_margin_left = 24.0
	board.content_margin_right = 24.0
	board.content_margin_top = 8.0
	board.content_margin_bottom = 6.0
	lbl.add_theme_stylebox_override("normal", board)
	lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lbl.add_theme_font_override("font", PIXEL_BOLD)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color("#FCE6A8"))
	lbl.add_theme_color_override("font_shadow_color", INK)
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	attach_cartoon_frame(lbl, true, true, 3.5)


## Ink outline for a plain colour swatch, so a white boss is visible on parchment.
static func outline_swatch(swatch: ColorRect) -> void:
	swatch.draw.connect(func() -> void:
		swatch.draw_rect(Rect2(Vector2.ZERO, swatch.size), INK, false, 2.0)
	)


class _VintageFrameOverlay extends Control:
	var draw_inner_line: bool = true
	var draw_rivets: bool = true
	var inset: float = 5.5

	func _draw() -> void:
		var parent_ctrl := get_parent() as Control
		if parent_ctrl == null:
			return
		var full := Rect2(-position, parent_ctrl.size)
		if full.size.x < 24.0 or full.size.y < 24.0:
			return
		var inner := full.grow(-inset)
		if draw_inner_line:
			var r_col := Color(INK.r, INK.g, INK.b, 0.28)
			var pts := PackedVector2Array([
				inner.position,
				Vector2(inner.end.x, inner.position.y),
				inner.end,
				Vector2(inner.position.x, inner.end.y),
				inner.position,
			])
			draw_polyline(pts, r_col, 1.3, true)
			# Subtle corner cartoon ink ticks
			var tick := minf(8.0, minf(inner.size.x, inner.size.y) * 0.22)
			var t_col := Color(INK.r, INK.g, INK.b, 0.58)
			var c_tl := inner.position
			var c_tr := Vector2(inner.end.x, inner.position.y)
			var c_br := inner.end
			var c_bl := Vector2(inner.position.x, inner.end.y)
			draw_line(c_tl, c_tl + Vector2(tick, 0.0), t_col, 1.8, true)
			draw_line(c_tl, c_tl + Vector2(0.0, tick), t_col, 1.8, true)
			draw_line(c_tr, c_tr + Vector2(-tick, 0.0), t_col, 1.8, true)
			draw_line(c_tr, c_tr + Vector2(0.0, tick), t_col, 1.8, true)
			draw_line(c_br, c_br + Vector2(-tick, 0.0), t_col, 1.8, true)
			draw_line(c_br, c_br + Vector2(0.0, -tick), t_col, 1.8, true)
			draw_line(c_bl, c_bl + Vector2(tick, 0.0), t_col, 1.8, true)
			draw_line(c_bl, c_bl + Vector2(0.0, -tick), t_col, 1.8, true)

		if draw_rivets:
			var r_off := inset + 4.0
			var corners: Array[Vector2] = [
				full.position + Vector2(r_off, r_off),
				Vector2(full.end.x - r_off, full.position.y + r_off),
				full.end - Vector2(r_off, r_off),
				Vector2(full.position.x + r_off, full.end.y - r_off),
			]
			for c in corners:
				draw_circle(c, 2.7, INK)
				draw_circle(c, 1.5, BRASS_LIGHT)
				draw_circle(c - Vector2(0.4, 0.4), 0.6, Color("#FFF7DD"))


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
	if not btn.has_theme_font_override("font"):
		btn.add_theme_font_override("font", PIXEL_BOLD)
	var states := {
		"normal": make_style(bg, border, border_w, radius, Vector2(3, 3), 1),
		"hover": make_style(hover, INK, border_w, radius, Vector2(4, 4), 1),
		"pressed": make_style(bg.darkened(0.16), INK, border_w, radius, Vector2(1, 1), 1),
	}
	for state: String in states:
		var sb: StyleBoxFlat = states[state]
		sb.content_margin_left = 11.0
		sb.content_margin_right = 11.0
		btn.add_theme_stylebox_override(state, sb)
	attach_rubber_hose(btn)


static func style_gold_button(btn: Button, radius: int = 10) -> void:
	style_button(btn, BRASS, BRASS_LIGHT, INK, INK_TEXT, radius, 2)


static func style_disabled_button(btn: Button, border: Color = Color("#7D6347"), text_col: Color = Color("#6B533B"), bg: Color = Color("#D7C39B"), radius: int = 10) -> void:
	btn.add_theme_stylebox_override("disabled", make_style(bg, border, 2, radius, Vector2(1, 2), 1))
	btn.add_theme_color_override("font_disabled_color", text_col)


static func style_slider(slider: HSlider) -> void:
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var track := make_style(UMBER, INK, 2, 5, Vector2.ZERO, 0)
	track.content_margin_top = 4.0
	track.content_margin_bottom = 4.0
	var fill := make_style(BRASS, INK, 2, 5, Vector2.ZERO, 0)
	fill.content_margin_top = 4.0
	fill.content_margin_bottom = 4.0
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", make_style(BRASS_LIGHT, INK, 2, 5, Vector2.ZERO, 0))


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
