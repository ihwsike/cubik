class_name WantedPosters
extends Control
## Small WANTED posters with the bosses of all stages. A beaten boss is crossed out.

const BOSSES: Array[String] = ["skeleton", "mouse", "goblin", "ghost", "witch", "dragon", "cthulhu"]
## Nobody knows the final boss until the player gets there.
const SECRET := preload("res://art/posters/secret.svg")
## The longest note that fits above a boss together with the posters.
const NOTE_LINES := 7
const TILT: Array[float] = [-3.5, 2.0, -1.5, 4.0, 2.5, -3.0, 3.0]
const DROP: Array[float] = [0.0, 3.0, 1.0, 3.0, 2.0, 0.0, 2.0]

var stage := 1
## One row of small posters: a boss fight needs the room below.
var is_compact := false

var _has_room := true
var _note_lines := 0
var _textures: Array[Texture2D] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id in BOSSES:
		_textures.append(load("res://art/posters/%s.svg" % id))
	show_stage(1, false)


func show_stage(p_stage: int, compact: bool) -> void:
	stage = p_stage
	is_compact = compact
	make_room_for(_note_lines)


## A long note takes the place of the small posters.
func make_room_for(note_lines: int) -> void:
	_note_lines = note_lines
	_has_room = not is_compact or note_lines <= NOTE_LINES
	custom_minimum_size = Vector2(0, (48 if _has_room else 0) if is_compact else 154)
	queue_redraw()


func _draw() -> void:
	if not _has_room:
		return
	var columns := 7 if is_compact else 4
	var poster := Vector2(32, 42.7) if is_compact else Vector2(51, 68)
	var column := size.x / columns
	var target := (stage - 1) % BOSSES.size()
	for i in BOSSES.size():
		@warning_ignore("integer_division")
		var row := i / columns
		# The lower row is shorter, so it hangs in the middle
		var indent := 0.5 * (columns - mini(columns, BOSSES.size() - row * columns))
		var center := Vector2(column * (i % columns + 0.5 + indent), (row + 0.5) * (poster.y + 9.0) - 3.0 + DROP[i] * poster.x / 60.0)
		draw_set_transform(center, deg_to_rad(TILT[i]))
		var area := Rect2(-poster * 0.5, poster)
		draw_rect(Rect2(area.position + Vector2(3, 4), area.size - Vector2(2, 2)), Color(VintageTheme.INK, 0.55))
		var is_target := i == target
		var is_beaten := i + 1 < stage and not is_target
		var is_secret := i == BOSSES.size() - 1 and stage < BOSSES.size()
		draw_texture_rect(SECRET if is_secret else _textures[i], area, false, Color("#B7A687") if is_beaten else Color.WHITE)
		if is_beaten:
			var r := poster.x * 0.33
			for d: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(-d * r + Vector2(0, -4), d * r + Vector2(0, -4), Color("#B3261A", 0.92), poster.x * 0.085, true)
		# The current target hangs on a red pin, the others on nails
		var pin := Vector2(0, area.position.y + 4.0)
		draw_circle(pin, 3.6 if is_target else 2.6, VintageTheme.INK, true, -1.0, true)
		draw_circle(pin, 2.4 if is_target else 1.4, Color("#E2392B") if is_target else Color("#A9A296"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
