class_name QuestBoard
extends FoldSkin
## A fantasy notice board: posts, planks, a small roof, a signboard for the title and a pinned note.
## Folded, only the signboard is left.

const WOOD: Array[Color] = [Color("#7A4E2C"), Color("#6E4526"), Color("#83562F"), Color("#734A29")]
const POST := Color("#5A3820")
const SIGN := Color("#8E5C31")
const INK := VintageTheme.INK
const EDGE := 3.0

var _title: Label
var _content: Control
var _note: CrumpledPaper


func _init(title: Label, content: Control) -> void:
	super()
	_title = title
	_content = content
	_note = CrumpledPaper.new(4.0)
	add_child(_note)
	_content.resized.connect(refresh)
	refresh()


func folded_margins() -> Vector4:
	return Vector4(4, 1, 2, 1)


func refresh() -> void:
	if _note != null:
		_note.visible = not is_folded
		_place_note.call_deferred()
	queue_redraw()


func _place_note() -> void:
	if not is_inside_tree() or is_folded:
		return
	var area := _area_of(_content).grow_individual(3, 5, 3, 5)
	_note.position = area.position
	_note.size = area.size
	queue_redraw()


func _area_of(c: Control) -> Rect2:
	var to_local := get_global_transform().affine_inverse() * c.get_global_transform()
	return Rect2(to_local.origin, c.size)


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size).grow(EDGE)
	if is_folded:
		_draw_sign(full.grow_individual(-1, -4, -1, -4))
		return
	_draw_posts(full)
	_draw_planks(Rect2(full.position + Vector2(7, 8), full.size - Vector2(14, 12)))
	_draw_roof(full)
	var title := _area_of(_title)
	var board := Rect2(title.position - Vector2(6, 3), title.size + Vector2(10, 6))
	for x: float in [board.position.x + 18.0, board.end.x - 18.0]:
		draw_line(Vector2(x, full.position.y + 10.0), Vector2(x, board.position.y + 3.0), INK, 4.4, true)
		draw_line(Vector2(x, full.position.y + 10.0), Vector2(x, board.position.y + 3.0), Color("#C9A66B"), 1.8, true)
	_draw_sign(board)
	_draw_ivy(full)


func _box(r: Rect2, fill: Color, width := 2.4) -> void:
	draw_rect(r, fill)
	draw_rect(r, INK, false, width)


func _grain(r: Rect2, i: int) -> void:
	for k in 3:
		var y := r.position.y + r.size.y * (0.25 + 0.25 * k)
		var x := r.position.x + fposmod(i * 47.0 + k * 83.0, r.size.x * 0.55)
		var to := minf(r.end.x - 4.0, x + 34.0 + fposmod(i * 31.0 + k * 19.0, 60.0))
		draw_polyline(PackedVector2Array([Vector2(x, y), Vector2(lerpf(x, to, 0.5), y + (1.4 if k % 2 == 0 else -1.4)), Vector2(to, y)]), Color(INK, 0.28), 1.2, true)


func _draw_posts(full: Rect2) -> void:
	for x: float in [full.position.x, full.end.x - 13.0]:
		var post := Rect2(x, full.position.y + 4.0, 13.0, full.size.y + 3.0)
		draw_rect(Rect2(post.position + Vector2(4, 5), post.size), Color(INK, 0.85))
		_box(post, POST)
		draw_line(post.position + Vector2(3.6, 6), Vector2(post.position.x + 3.6, post.end.y - 4), Color("#8A5A34"), 1.8)


func _draw_planks(area: Rect2) -> void:
	draw_rect(Rect2(area.position + Vector2(4, 6), area.size), Color(INK, 0.85))
	var count := maxi(2, roundi(area.size.y / 27.0))
	var h := area.size.y / count
	for i in count:
		# Planks are not equally long
		var slack := fposmod(i * 2.7, 4.0)
		var plank := Rect2(area.position.x - 3.0 + slack, area.position.y + h * i, area.size.x + 4.0 - slack + fposmod(i * 1.9, 3.0), h)
		draw_rect(plank, WOOD[i % WOOD.size()])
		draw_line(plank.position + Vector2(2, 2.4), Vector2(plank.end.x - 2, plank.position.y + 2.4), Color(1.0, 0.85, 0.6, 0.20), 1.6)
		_grain(plank, i)
		draw_rect(plank, INK, false, 2.2)
		for x: float in [plank.position.x + 6.0, plank.end.x - 6.0]:
			draw_circle(Vector2(x, plank.get_center().y), 2.1, INK, true, -1.0, true)
			draw_circle(Vector2(x - 0.4, plank.get_center().y - 0.5), 1.0, Color("#B7AC9A"), true, -1.0, true)


func _draw_roof(full: Rect2) -> void:
	var top := full.position.y - 4.0
	var low := full.position.y + 11.0
	var roof := PackedVector2Array([Vector2(full.position.x + 7, top), Vector2(full.end.x - 7, top), Vector2(full.end.x + 5, low), Vector2(full.position.x - 5, low)])
	var shadow := PackedVector2Array()
	for p in roof:
		shadow.append(p + Vector2(2, 5))
	draw_colored_polygon(shadow, Color(INK, 0.55))
	draw_colored_polygon(roof, Color("#7C3B2A"))
	# Two rows of shingles
	for row in 2:
		var y0 := lerpf(top, low, row * 0.5)
		var y1 := lerpf(top, low, (row + 1) * 0.5)
		var inset := lerpf(7.0, -5.0, (row + 0.5) * 0.5)
		var from := full.position.x + inset
		var width := full.size.x - inset * 2.0
		var count := 19 + row
		for i in range(1, count):
			var x := from + width * i / count
			draw_line(Vector2(x, y0), Vector2(x, y1), Color(INK, 0.75), 1.4, true)
			if (i * 7 + row * 3) % 5 == 0:
				draw_rect(Rect2(x + 1, y0 + 1, width / count - 2, y1 - y0 - 1), Color("#9B4C34"))
		draw_line(Vector2(from, y1), Vector2(from + width, y1), INK, 1.6, true)
	roof.append(roof[0])
	draw_polyline(roof, INK, 2.8, true)


func _draw_sign(r: Rect2) -> void:
	var notch := 4.0
	var sign_shape := PackedVector2Array([
		r.position, Vector2(r.end.x - 2, r.position.y + 1), Vector2(r.end.x - notch, r.position.y + r.size.y * 0.35), Vector2(r.end.x, r.position.y + r.size.y * 0.6), Vector2(r.end.x - 1, r.end.y),
		Vector2(r.position.x + 2, r.end.y - 1), Vector2(r.position.x + notch, r.position.y + r.size.y * 0.7), Vector2(r.position.x - 1, r.position.y + r.size.y * 0.4),
	])
	var shadow := PackedVector2Array()
	for p in sign_shape:
		shadow.append(p + Vector2(3, 4))
	draw_colored_polygon(shadow, Color(INK, 0.80))
	draw_colored_polygon(sign_shape, SIGN)
	_grain(r.grow_individual(-8, 0, -8, 0), 3)
	draw_line(r.position + Vector2(3, 3), Vector2(r.end.x - 5, r.position.y + 3), Color(1.0, 0.88, 0.62, 0.35), 1.8)
	sign_shape.append(sign_shape[0])
	draw_polyline(sign_shape, INK, 2.6, true)


func _draw_ivy(full: Rect2) -> void:
	var root := Vector2(full.position.x + 3.0, full.end.y + 3.0)
	var stem := PackedVector2Array([root, root + Vector2(3, -16), root + Vector2(-2, -34), root + Vector2(4, -52)])
	draw_polyline(stem, INK, 4.2, true)
	draw_polyline(stem, Color("#3F6B36"), 2.0, true)
	for leaf: Array in [[Vector2(6, -8), 0.5], [Vector2(-3, -17), 3.6], [Vector2(6, -25), -0.3], [Vector2(-5, -35), 3.0], [Vector2(6, -44), -0.6], [Vector2(3, -56), -1.5]]:
		_leaf(root + (leaf[0] as Vector2), leaf[1])


func _leaf(at: Vector2, angle: float) -> void:
	var shape := PackedVector2Array()
	for p: Vector2 in [Vector2(-5, 0), Vector2(-2, -4.6), Vector2(1.5, -3.6), Vector2(6.5, 0), Vector2(1.5, 3.6), Vector2(-2, 4.6)]:
		shape.append(at + p.rotated(angle))
	draw_colored_polygon(shape, Color("#5C9448"))
	draw_line(at + Vector2(-3, 0).rotated(angle), at + Vector2(4, 0).rotated(angle), Color("#34592C"), 1.2, true)
	shape.append(shape[0])
	draw_polyline(shape, INK, 1.8, true)
