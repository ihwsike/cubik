class_name CrumpledPaper
extends FoldSkin
## A sheet of parchment that was crumpled once: open it keeps its folds, folded it is a creased scrap.
## Its edges are worn in both states.

const SHADER := preload("res://shaders/crumpled_paper.gdshader")
const PAPER := Color("#F4E6C8")
## The sheet is a little larger than the card, so the worn edges stay away from the text.
const OVERHANG := 3.0

var _seed := 1.0


func _init(p_seed: float = 1.0) -> void:
	super()
	_seed = p_seed
	var paper_material := ShaderMaterial.new()
	paper_material.shader = SHADER
	paper_material.set_shader_parameter("seed", Vector2(_seed * 3.7, _seed * 1.9))
	material = paper_material
	refresh()


func folded_margins() -> Vector4:
	return Vector4(5, 1, 4, 1)


func refresh() -> void:
	if material == null:
		return
	var m := material as ShaderMaterial
	m.set_shader_parameter("sheet_size", size)
	m.set_shader_parameter("facet_size", 30.0 if is_folded else 84.0)
	m.set_shader_parameter("sheet_folds", 0.0 if is_folded else 0.12)
	m.set_shader_parameter("roundness", 0.6 if is_folded else 0.0)
	_on_squeeze()
	queue_redraw()


func _on_squeeze() -> void:
	if material == null:
		return
	var m := material as ShaderMaterial
	m.set_shader_parameter("shade", (0.13 if is_folded else 0.075) + squeeze * 0.10)
	m.set_shader_parameter("crease", (0.13 if is_folded else 0.035) + squeeze * 0.12)


func _draw() -> void:
	var outline := _worn_outline(Rect2(Vector2.ZERO, size).grow(OVERHANG), 15.0 if is_folded else 11.0)
	var shadow := PackedVector2Array()
	for p in outline:
		shadow.append(p + Vector2(4.0, 5.0))
	draw_colored_polygon(shadow, Color(VintageTheme.INK, 0.85))
	draw_colored_polygon(outline, PAPER)
	# The first edge is repeated, so the line has no gap in the corner.
	outline.append(outline[0])
	outline.append(outline[1])
	draw_polyline(outline, VintageTheme.INK, 2.8, true)


func _rand(i: float) -> float:
	return fposmod(sin(i * 12.9898 + _seed * 78.233) * 43758.5453, 1.0)


## A rectangle with sharp corners and uneven sides: small dents everywhere and a torn notch here and there.
func _worn_outline(sheet: Rect2, step: float) -> PackedVector2Array:
	var corners: Array[Vector2] = [sheet.position, Vector2(sheet.end.x, sheet.position.y), sheet.end, Vector2(sheet.position.x, sheet.end.y)]
	var dent := 4.0 if is_folded else 2.0
	var points := PackedVector2Array()
	var n := 0.0
	for side in 4:
		var from := corners[side]
		var to := corners[(side + 1) % 4]
		var along := (to - from).normalized()
		var inward := -along.orthogonal()
		var length := from.distance_to(to)
		var steps := maxi(3, roundi(length / step))
		for i in steps:
			n += 1.0
			var p := from + along * length * (i + (_rand(n + 50.0) - 0.5) * 0.6 * signf(i)) / steps
			points.append(p + inward * _rand(n) * dent)
			if not is_folded and i > 1 and i < steps - 2 and _rand(n + 90.0) > 0.88:
				var depth := 4.0 + 3.0 * _rand(n + 130.0)
				points.append(p + along * 2.0 + inward * depth)
				points.append(p + along * 4.5 + inward * _rand(n + 7.0))
	return points
