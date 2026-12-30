class_name SceneryBackdrop
extends Node2D
## The room of a boss behind the table: a painted picture and the moving things on top of it.

var _scenery: BossScenery
var _picture: SceneryPainting
var _live: Node2D
var _time := 0.0


func _init() -> void:
	visible = false
	_picture = SceneryPainting.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.size = BossScenery.ROOM
	add_child(_picture)
	_live = Node2D.new()
	_live.draw.connect(func() -> void:
		if _scenery != null:
			_scenery.paint_live(_live, _time)
	)
	add_child(_live)


func show_room_of(scenery: BossScenery) -> void:
	_scenery = scenery
	visible = scenery != null
	if scenery != null:
		_picture.show_picture(scenery.paint_room, BossScenery.ROOM)


func set_room_size(room: Vector2) -> void:
	scale = room / BossScenery.ROOM


func _process(delta: float) -> void:
	if visible:
		_time += delta
		_live.queue_redraw()
