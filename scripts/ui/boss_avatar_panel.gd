class_name BossAvatarPanel
extends PanelContainer
## Boss character card: art slot, name, active modifier and an HP bar driven by the level score.
## Art is not limited by the card: it may rise above the window or reach the cube mat.
## Set it in scenes/boss_avatar_panel.tscn: "Boss Scenes" holds living bosses by id
## (see BossActor), "Boss Art" is one picture for all the others.

const HP_DRAIN_DURATION := 0.5
const HIT_FLASH := Color(1.9, 1.25, 1.15)
const DEFEATED_TINT := Color(0.62, 0.58, 0.54)

## A boss has brought its own place (or null: back to the cafe).
signal scenery_changed(scenery: BossScenery)

## A layer above the card frame and below the buttons on the cube mat.
const ACTOR_Z := 2
const DEEP_WATER := Color("#16272E")

@export var boss_art: Texture2D
@export var boss_scenes: Dictionary[String, PackedScene] = {}

@onready var art_frame: Control = $Pad/VBox/ArtFrame
@onready var placeholder_label: Label = $Pad/VBox/ArtFrame/Body/Placeholder/Label
@onready var window_view: SceneryPainting = $Pad/VBox/ArtFrame/Body/Placeholder/WindowView
@onready var art_body: Control = $Pad/VBox/ArtFrame/Body
@onready var placeholder: Panel = $Pad/VBox/ArtFrame/Body/Placeholder
@onready var art_texture: TextureRect = $Pad/VBox/ArtFrame/Body/ArtTexture
@onready var name_label: Label = $Pad/VBox/NameLabel
@onready var modifier_label: Label = $Pad/VBox/ModifierLabel
@onready var hp_bar: ProgressBar = $Pad/VBox/HpBar
@onready var hp_trail: ProgressBar = $Pad/VBox/HpBar/HpTrail
@onready var defeat_stamp: Label = $Pad/VBox/ArtFrame/DefeatStamp
@onready var phase_marks: Control = $Pad/VBox/HpBar/PhaseMarks
@onready var hp_label: Label = $Pad/VBox/HpBar/HpLabel

var _actor: BossActor
var _actor_id := ""
var _mat_needed := false
## The player has run out of moves.
var _is_gloating := false
var _max_hp := 0
var _current_hp := 0
var _hp_tween: Tween
var _trail_tween: Tween
var _hit_tween: Tween
var _idle_tween: Tween


func _ready() -> void:
	visible = false
	art_texture.texture = boss_art
	placeholder.visible = boss_art == null
	_apply_styles()
	_place_phase_marks()
	art_frame.resized.connect(_place_actor)
	defeat_stamp.z_index = ACTOR_Z + 1


func update_from_run(run_mgr: RunManager, score: int, target: int, cube: CubeLogic = null, moves_left: int = -1) -> void:
	var was_visible := visible
	visible = run_mgr.is_boss_level()
	if not visible:
		_set_actor("")
		return
	_set_actor(run_mgr.get_stage_boss_id())
	if not was_visible:
		_play_entrance()
	var disp := run_mgr.get_boss_modifier_display(-1, cube)
	var phase := int(disp.get("phase", 0))
	name_label.text = String(disp["boss_name"])
	if phase > 0:
		name_label.text += " — Фаза %d/3" % phase
	modifier_label.visible = bool(disp["has_modifier"])
	if modifier_label.visible:
		var modifier := RunManager.get_modifier_def(String(disp["id"]))
		modifier_label.text = "%s %s" % [modifier["icon"], modifier["name"]]
	# A boss with a trick says what it is going to do.
	var hint := BossTricks.hint(run_mgr, target) if moves_left > 0 else {}
	if not hint.is_empty():
		modifier_label.text = hint["text"]
	modifier_label.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON if hint.get("is_danger", false) else VintageTheme.INK_TEXT)
	phase_marks.visible = phase > 0
	var boss_color: Color = disp["boss_color"]
	var window_color := DEEP_WATER if _actor != null else boss_color.lerp(VintageTheme.PARCHMENT_DEEP, 0.55)
	placeholder.add_theme_stylebox_override("panel", VintageTheme.make_style(window_color, VintageTheme.INK, 3, 8, Vector2.ZERO, 0))
	_is_gloating = false
	set_score(score, target)
	_refresh_mood()


## The boss shows its signature move.
func perform() -> void:
	if visible and _actor != null:
		_actor.act()


## The player has lost to this boss.
func gloat() -> void:
	_is_gloating = visible and _current_hp > 0
	_refresh_mood()


static func mood_for(hp: int, max_hp: int) -> BossActor.Mood:
	if hp * 3 < max_hp:
		return BossActor.Mood.SAD
	if hp * 3 <= max_hp * 2:
		return BossActor.Mood.ANGRY
	return BossActor.Mood.CALM


func _refresh_mood() -> void:
	if _actor != null and _current_hp > 0:
		_actor.set_mood(BossActor.Mood.LAUGHING if _is_gloating else mood_for(_current_hp, _max_hp))


## The unfolded net needs the whole mat, so the boss has to pull back.
func set_mat_needed(needed: bool) -> void:
	_mat_needed = needed
	if _actor != null:
		_actor.set_mat_needed(needed)


## Puts the living boss into the window. An unknown id leaves the picture.
func _set_actor(id: String) -> void:
	if id == _actor_id:
		return
	_actor_id = id
	if _actor != null:
		_actor.queue_free()
		_actor = null
	var scenery: BossScenery = null
	if boss_scenes.has(id):
		_actor = boss_scenes[id].instantiate() as BossActor
		_actor.z_index = ACTOR_Z
		add_child(_actor)
		_actor.set_mat_needed(_mat_needed)
		_place_actor()
		_actor.enter()
		scenery = _actor.make_scenery()
	window_view.show_window_of(scenery)
	scenery_changed.emit(scenery)
	placeholder.visible = _actor != null or boss_art == null
	placeholder_label.visible = _actor == null
	# The stamp must not cover the face of a living boss.
	defeat_stamp.position.y = (art_frame.size.y - defeat_stamp.size.y) * (0.5 if _actor == null else 0.92)
	art_texture.visible = _actor == null


func _place_actor() -> void:
	if _actor != null:
		_actor.position = art_frame.get_global_transform() * Vector2(art_frame.size.x * 0.5, art_frame.size.y - 3.0) - global_position


## HP is whatever is left of the level target. A drop drains smoothly with a hit reaction;
## a new boss or a restarted level snaps straight to its value.
func set_score(score: int, target: int) -> void:
	var hp := maxi(0, target - score)
	if target == _max_hp and hp == _current_hp:
		return
	var is_hit := target == _max_hp and hp < _current_hp
	var damage := _current_hp - hp
	_max_hp = target
	_current_hp = hp
	if _hp_tween != null:
		_hp_tween.kill()
	hp_bar.max_value = maxi(1, target)
	hp_trail.max_value = hp_bar.max_value
	if _trail_tween != null:
		_trail_tween.kill()
	_refresh_mood()
	if not is_hit:
		_show_hp(hp)
		hp_trail.value = hp
		_reset_art()
		return
	_hp_tween = create_tween()
	_hp_tween.tween_method(_show_hp, hp_bar.value, float(hp), HP_DRAIN_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# The pale trail shows how much this hit took before it catches up.
	_trail_tween = create_tween()
	_trail_tween.tween_property(hp_trail, "value", float(hp), 0.45).set_delay(0.45).set_trans(Tween.TRANS_CUBIC)
	_play_hit()
	if _actor != null:
		_actor.hit(float(damage) / maxi(1, target))
	_pop_damage(damage)
	if hp == 0:
		_play_defeat()


func _show_hp(value: float) -> void:
	hp_bar.value = value
	hp_label.text = "HP: %d / %d" % [ceili(value), _max_hp]


func _play_hit() -> void:
	if _hit_tween != null:
		_hit_tween.kill()
	art_body.modulate = HIT_FLASH
	_hit_tween = create_tween()
	_hit_tween.tween_property(art_body, "position:x", 8.0, 0.04)
	_hit_tween.parallel().tween_property(art_body, "rotation", 0.035, 0.04)
	_hit_tween.tween_property(art_body, "position:x", -6.0, 0.06)
	_hit_tween.parallel().tween_property(art_body, "rotation", -0.025, 0.06)
	_hit_tween.tween_property(art_body, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hit_tween.parallel().tween_property(art_body, "rotation", 0.0, 0.18)
	_hit_tween.parallel().tween_property(art_body, "modulate", DEFEATED_TINT if _current_hp == 0 else Color.WHITE, 0.22)


func _play_entrance() -> void:
	var rest_x := position.x
	create_tween().tween_property(self, "position:x", rest_x, 0.5).from(rest_x + 300.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pop_damage(amount: int) -> void:
	var number := Label.new()
	number.text = "-%d" % amount
	number.z_index = ACTOR_Z + 1
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	number.add_theme_font_size_override("font_size", VintageTheme.SIZE_TITLE)
	number.add_theme_color_override("font_color", Color("#FFE9B8"))
	number.add_theme_color_override("font_outline_color", VintageTheme.INK)
	number.add_theme_constant_override("outline_size", 8)
	art_body.get_parent().add_child(number)
	# A living boss is taller than the window: its number flies off the top of the head.
	var from_y := 18.0 if _actor == null else -58.0
	number.position = Vector2((art_body.size.x - number.get_minimum_size().x) * 0.5, from_y)
	var tw := number.create_tween()
	tw.tween_property(number, "position:y", from_y - (14.0 if _actor == null else 44.0), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(number, "modulate:a", 0.0, 0.3).set_delay(0.55)
	tw.tween_callback(number.queue_free)


func _play_defeat() -> void:
	if _actor != null:
		_actor.defeat()
	_idle_tween.kill()
	art_body.scale = Vector2.ONE
	defeat_stamp.visible = true
	defeat_stamp.pivot_offset = defeat_stamp.size * 0.5
	defeat_stamp.modulate.a = 0.0
	defeat_stamp.scale = Vector2(2.6, 2.6)
	var tw := defeat_stamp.create_tween().set_parallel(true)
	tw.tween_property(defeat_stamp, "scale", Vector2.ONE, 0.16).set_delay(HP_DRAIN_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(defeat_stamp, "modulate:a", 1.0, 0.08).set_delay(HP_DRAIN_DURATION)


## Back to a living boss: no stamp, natural colours, slow breathing from the bottom edge.
func _reset_art() -> void:
	if _actor != null and defeat_stamp.visible:
		_actor.enter()
	defeat_stamp.visible = false
	art_body.modulate = Color.WHITE
	art_body.pivot_offset = Vector2(art_body.size.x * 0.5, art_body.size.y)
	if _idle_tween != null:
		_idle_tween.kill()
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(art_body, "scale", Vector2(1.012, 0.965), 0.8).set_trans(Tween.TRANS_SINE)
	_idle_tween.tween_property(art_body, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)


## Phases start at a share of the score, so on a draining bar the marks count from the right edge.
func _place_phase_marks() -> void:
	var thresholds: Array[float] = [RunManager.FINAL_BOSS_PHASE1_END, RunManager.FINAL_BOSS_PHASE2_END]
	for i in range(thresholds.size()):
		var mark := phase_marks.get_child(i) as ColorRect
		mark.anchor_left = 1.0 - thresholds[i]
		mark.anchor_right = mark.anchor_left


func _apply_styles() -> void:
	add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 3, 12, Vector2(4, 5), 1))
	VintageTheme.attach_cartoon_frame(self, true, true, 5.5)
	name_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	name_label.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
	modifier_label.add_theme_font_override("font", VintageTheme.PIXEL)
	modifier_label.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	hp_label.add_theme_font_override("font", VintageTheme.PIXEL_BOLD)
	hp_label.add_theme_color_override("font_color", Color("#FFF7E6"))
	hp_label.add_theme_color_override("font_outline_color", VintageTheme.INK)
	hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	hp_trail.add_theme_stylebox_override("background", VintageTheme.make_style(VintageTheme.UMBER, VintageTheme.INK, 2, 5, Vector2.ZERO, 0))
	hp_trail.add_theme_stylebox_override("fill", VintageTheme.make_style(Color("#F3D9A0"), VintageTheme.INK, 2, 5, Vector2.ZERO, 0))
	var stamp := VintageTheme.make_style(Color("#F6E9C9", 0.92), VintageTheme.TERRACOTTA, 3, 6, Vector2.ZERO, 0)
	defeat_stamp.add_theme_stylebox_override("normal", stamp)
	var fill := VintageTheme.make_style(VintageTheme.TERRACOTTA, VintageTheme.INK, 2, 5, Vector2.ZERO, 0)
	fill.set_content_margin_all(0.0)
	hp_bar.add_theme_stylebox_override("fill", fill)
