class_name HudDetails
extends RefCounted
## Small drawn helpers of the top bar: the path through the stage, the way to the target, the moves.


## Three edges and the boss of the stage. The current level is lit, the finished ones are ticked off.
class StagePath extends Control:
	var _level := 1
	var _boss_color := Color.WHITE
	var _time := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(150, 14)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_level(level: int, boss_color: Color) -> void:
		_level = level
		_boss_color = boss_color
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var y := size.y * 0.5
		var count := RunManager.LEVELS_PER_STAGE
		var step := (size.x - 16.0) / (count - 1)
		draw_line(Vector2(8, y), Vector2(size.x - 8, y), Color(VintageTheme.INK, 0.35), 3.0)
		if _level > 1:
			draw_line(Vector2(8, y), Vector2(8 + step * (_level - 1), y), VintageTheme.EMERALD, 3.0)
		for i in range(count):
			var c := Vector2(8 + step * i, y)
			var is_boss := i == count - 1
			var is_current := i + 1 == _level
			var r := 5.6 if is_boss else 4.4
			if is_current:
				r += 0.9 + 0.7 * sin(_time * 4.0)
			var fill := VintageTheme.PARCHMENT_DEEP
			if i + 1 < _level:
				fill = VintageTheme.EMERALD_LIGHT
			elif is_boss:
				fill = _boss_color
			elif is_current:
				fill = VintageTheme.BRASS_LIGHT
			if is_boss: # the face of a cube
				draw_rect(Rect2(c - Vector2.ONE * (r + 1.8), Vector2.ONE * (r + 1.8) * 2.0), VintageTheme.INK)
				for k in range(9):
					var cell := r * 2.0 / 3.0
					draw_rect(Rect2(c - Vector2(r, r) + Vector2(k % 3, floori(k / 3.0)) * cell, Vector2.ONE * (cell - 0.9)), fill)
			else:
				_diamond(c, r + 2.2, VintageTheme.INK)
				_diamond(c, r, fill)

	func _diamond(c: Vector2, r: float, color: Color) -> void:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), color)


## How much of the target is done. On a boss level the notches show where its mood changes.
class TargetBar extends Control:
	var _share := 0.0
	var _shown := 0.0
	var _has_notches := false

	func _init() -> void:
		custom_minimum_size = Vector2(0, 9)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_progress(score: int, target: int) -> void:
		_share = clampf(float(score) / maxf(1.0, target), 0.0, 1.0)

	func set_boss_level(is_boss: bool) -> void:
		_has_notches = is_boss
		queue_redraw()

	func _process(delta: float) -> void:
		if absf(_shown - _share) > 0.001:
			_shown = lerpf(_shown, _share, 1.0 - exp(-12.0 * delta))
			if absf(_shown - _share) <= 0.001:
				_shown = _share
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(4, 0), size - Vector2(8, 0))
		draw_rect(r, VintageTheme.INK)
		var inside := r.grow(-1.8)
		draw_rect(inside, Color("#5A4632"))
		var fill := VintageTheme.EMERALD_LIGHT if _shown >= 0.999 else VintageTheme.BRASS.lerp(VintageTheme.BRASS_LIGHT, _shown)
		var done := Rect2(inside.position, Vector2(inside.size.x * _shown, inside.size.y))
		draw_rect(done, fill)
		draw_rect(Rect2(done.position, Vector2(done.size.x, 1.4)), fill.lightened(0.45))
		if _has_notches:
			for share: float in [1.0 / 3.0, 2.0 / 3.0]:
				var x := inside.position.x + inside.size.x * share
				draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), VintageTheme.INK, 2.0)


## One stone per move: spent ones are empty.
class MoveStones extends Control:
	const MOST := 10

	var _left := 0
	var _total := 0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 9)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_moves(left: int, total: int) -> void:
		_left = left
		_total = maxi(left, total)
		queue_redraw()

	func _draw() -> void:
		if _total <= 0 or _total > MOST:
			return
		var step := minf(13.0, (size.x - 14.0) / _total)
		var x := size.x * 0.5 - step * (_total - 1) * 0.5
		for i in range(_total):
			var c := Vector2(x + step * i, size.y * 0.5)
			var is_left := i < _left
			draw_circle(c, 3.9, VintageTheme.INK, true, -1.0, true)
			var color := VintageTheme.TERRACOTTA_LIGHT if _left <= 1 else VintageTheme.COBALT_LIGHT
			draw_circle(c, 2.4, color if is_left else Color("#C9B48C"), true, -1.0, true)


## A pocket watch that counts the seconds of a move. The last five are red and make it tremble.
class TurnClock extends Control:
	const HURRY := 5.0

	var _left := 1.0
	var _total := 1.0

	func _init() -> void:
		custom_minimum_size = Vector2(72, 84)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func show_time(left: float, total: float) -> void:
		_left = left
		_total = total
		queue_redraw()

	func _draw() -> void:
		var is_late := _left <= HURRY
		var c := Vector2(36, 48)
		if is_late:
			c += Vector2(sin(_left * 47.0), cos(_left * 39.0)) * 1.6
		draw_circle(c + Vector2(3, 5), 33.0, Color(VintageTheme.INK, 0.55), true, -1.0, true)
		draw_arc(c + Vector2(0, -38), 6.5, 0.0, TAU, 20, VintageTheme.INK, 7.0, true)
		draw_arc(c + Vector2(0, -38), 6.5, 0.0, TAU, 20, VintageTheme.BRASS, 3.0, true)
		draw_circle(c, 33.0, VintageTheme.INK, true, -1.0, true)
		draw_circle(c, 30.0, VintageTheme.BRASS, true, -1.0, true)
		draw_circle(c, 25.5, VintageTheme.INK, true, -1.0, true)
		draw_circle(c, 24.0, Color("#FBF3DB"), true, -1.0, true)
		# The rest of the time is a coloured slice that melts away
		var share := clampf(_left / _total, 0.0, 1.0)
		if share > 0.005:
			var slice := PackedVector2Array([c])
			var steps := maxi(2, ceili(40.0 * share))
			for i in range(steps + 1):
				slice.append(c + Vector2.UP.rotated(-TAU * share * (1.0 - float(i) / steps)) * 24.0)
			if share < 0.995:
				draw_colored_polygon(slice, Color("#E2604E") if is_late else Color("#7FC9B4"))
			else:
				draw_circle(c, 24.0, Color("#7FC9B4"), true, -1.0, true)
		for i in range(12):
			var d := Vector2.from_angle(TAU * i / 12.0)
			draw_line(c + d * 23.0, c + d * (18.0 if i % 3 == 0 else 20.5), VintageTheme.INK, 2.0, true)
		draw_circle(c, 14.5, Color("#FBF3DB"), true, -1.0, true)
		draw_arc(c, 14.5, 0.0, TAU, 28, VintageTheme.INK, 1.8, true)
		var text := str(ceili(maxf(0.0, _left)))
		var width := VintageTheme.PIXEL_BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, VintageTheme.SIZE_BODY).x
		draw_string(VintageTheme.PIXEL_BOLD, c + Vector2(-width * 0.5, 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, VintageTheme.SIZE_BODY, VintageTheme.INK_CRIMSON if is_late else VintageTheme.INK)
