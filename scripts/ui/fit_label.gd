class_name FitLabel
extends Label
## A one-line label that steps down through the pixel font sizes until the text fits its width.

const EDGE_GAP := 6.0

var _fitted_for := ""
var _large_size := 0


func _draw() -> void:
	# Changing the font while drawing would not repaint the label, so it happens right after.
	if _fitted_for != _fit_key():
		_fit.call_deferred()


func _fit_key() -> String:
	return "%s|%d" % [text, int(size.x)]


func _fit() -> void:
	_fitted_for = _fit_key()
	if _large_size == 0:
		_large_size = get_theme_font_size("font_size")
	var steps: Array[Array] = [
		[VintageTheme.PIXEL_BOLD, _large_size],
		[VintageTheme.PIXEL, _large_size],
		[VintageTheme.PIXEL_BOLD, VintageTheme.SIZE_SMALL],
		[VintageTheme.PIXEL, VintageTheme.SIZE_SMALL],
	]
	for step in steps:
		add_theme_font_override("font", step[0])
		add_theme_font_size_override("font_size", step[1])
		if (step[0] as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, step[1]).x <= size.x - EDGE_GAP:
			return
