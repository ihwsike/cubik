class_name SceneryPainting
extends TextureRect
## One painted picture of a BossScenery. It is painted once at the real screen resolution and then
## costs nothing.

const PAINT := preload("res://shaders/scenery_paint.gdshader")

var _view: SubViewport
var _canvas: Node2D
var _painter := Callable()
var _paint_size := Vector2.ONE


func show_window_of(scenery: BossScenery) -> void:
	visible = scenery != null
	if scenery != null:
		show_picture(scenery.paint_window, BossScenery.WINDOW, 6.0)


## [param painter] draws on a canvas of [param paint_size]; the picture is stretched to this rect.
func show_picture(painter: Callable, paint_size: Vector2, corner: float = 0.0) -> void:
	if _view == null:
		_build()
	_painter = painter
	_paint_size = paint_size
	(material as ShaderMaterial).set_shader_parameter("area", paint_size)
	(material as ShaderMaterial).set_shader_parameter("corner", corner)
	_repaint()


func _build() -> void:
	_view = SubViewport.new()
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.msaa_2d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_canvas = Node2D.new()
	_canvas.draw.connect(func() -> void:
		if _painter.is_valid():
			_painter.call(_canvas)
	)
	_view.add_child(_canvas)
	texture = _view.get_texture()
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = PAINT
	get_viewport().size_changed.connect(_repaint)


func _repaint() -> void:
	if not _painter.is_valid():
		return
	var zoom := maxf(1.0, get_viewport().get_screen_transform().get_scale().x)
	_view.size = Vector2i((_paint_size * zoom).ceil())
	_view.canvas_transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, Vector2.ZERO)
	_canvas.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
