class_name BossAvatarPanel
extends PanelContainer
## Boss character card: art slot, name, active modifier and an HP bar driven by the level score.
## To swap the placeholder for a drawing, open scenes/boss_avatar_panel.tscn and assign "Boss Art".

const HP_DRAIN_DURATION := 0.5
const HIT_FLASH := Color(1.9, 1.25, 1.15)

@export var boss_art: Texture2D

@onready var art_body: Control = $Pad/VBox/ArtFrame/Body
@onready var placeholder: Panel = $Pad/VBox/ArtFrame/Body/Placeholder
@onready var art_texture: TextureRect = $Pad/VBox/ArtFrame/Body/ArtTexture
@onready var name_label: Label = $Pad/VBox/NameLabel
@onready var modifier_label: Label = $Pad/VBox/ModifierLabel
@onready var desc_label: Label = $Pad/VBox/DescLabel
@onready var hp_bar: ProgressBar = $Pad/VBox/HpBar
@onready var phase_marks: Control = $Pad/VBox/HpBar/PhaseMarks
@onready var hp_label: Label = $Pad/VBox/HpBar/HpLabel

var _max_hp := 0
var _current_hp := 0
var _hp_tween: Tween
var _hit_tween: Tween


func _ready() -> void:
	visible = false
	art_texture.texture = boss_art
	placeholder.visible = boss_art == null
	_apply_styles()
	_place_phase_marks()


func update_from_run(run_mgr: RunManager, score: int, target: int, cube: CubeLogic = null) -> void:
	visible = run_mgr.is_boss_level()
	if not visible:
		return
	var disp := run_mgr.get_boss_modifier_display(-1, cube)
	var phase := int(disp.get("phase", 0))
	name_label.text = String(disp["boss_name"])
	if phase > 0:
		name_label.text += " — Фаза %d/3" % phase
	modifier_label.visible = bool(disp["has_modifier"])
	if modifier_label.visible:
		var modifier := RunManager.get_modifier_def(String(disp["id"]))
		modifier_label.text = "%s %s" % [modifier["icon"], modifier["name"]]
	desc_label.text = String(disp["desc"])
	phase_marks.visible = phase > 0
	var boss_color: Color = disp["boss_color"]
	placeholder.add_theme_stylebox_override("panel", VintageTheme.make_flat(boss_color.lerp(VintageTheme.PARCHMENT_DEEP, 0.55)))
	set_score(score, target)


## HP is whatever is left of the level target. A drop drains smoothly with a hit reaction;
## a new boss or a restarted level snaps straight to its value.
func set_score(score: int, target: int) -> void:
	var hp := maxi(0, target - score)
	if target == _max_hp and hp == _current_hp:
		return
	var is_hit := target == _max_hp and hp < _current_hp
	_max_hp = target
	_current_hp = hp
	if _hp_tween != null:
		_hp_tween.kill()
	hp_bar.max_value = maxi(1, target)
	if not is_hit:
		_show_hp(hp)
		return
	_hp_tween = create_tween()
	_hp_tween.tween_method(_show_hp, hp_bar.value, float(hp), HP_DRAIN_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_play_hit()


func _show_hp(value: float) -> void:
	hp_bar.value = value
	hp_label.text = "HP: %d / %d" % [ceili(value), _max_hp]


func _play_hit() -> void:
	if _hit_tween != null:
		_hit_tween.kill()
	art_body.pivot_offset = art_body.size * 0.5
	art_body.modulate = HIT_FLASH
	_hit_tween = create_tween()
	_hit_tween.tween_property(art_body, "position:x", 8.0, 0.04)
	_hit_tween.parallel().tween_property(art_body, "rotation", 0.035, 0.04)
	_hit_tween.tween_property(art_body, "position:x", -6.0, 0.06)
	_hit_tween.parallel().tween_property(art_body, "rotation", -0.025, 0.06)
	_hit_tween.tween_property(art_body, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hit_tween.parallel().tween_property(art_body, "rotation", 0.0, 0.18)
	_hit_tween.parallel().tween_property(art_body, "modulate", Color.WHITE, 0.22)


## Phases start at a share of the score, so on a draining bar the marks count from the right edge.
func _place_phase_marks() -> void:
	var thresholds: Array[float] = [RunManager.FINAL_BOSS_PHASE1_END, RunManager.FINAL_BOSS_PHASE2_END]
	for i in range(thresholds.size()):
		var mark := phase_marks.get_child(i) as ColorRect
		mark.anchor_left = 1.0 - thresholds[i]
		mark.anchor_right = mark.anchor_left


func _apply_styles() -> void:
	add_theme_stylebox_override("panel", VintageTheme.make_style(VintageTheme.PARCHMENT, VintageTheme.INK, 2, 12))
	name_label.add_theme_font_override("font", VintageTheme.FONT_BOLD)
	name_label.add_theme_color_override("font_color", VintageTheme.INK_CRIMSON)
	modifier_label.add_theme_font_override("font", VintageTheme.FONT_TEXT)
	modifier_label.add_theme_color_override("font_color", VintageTheme.INK_TEXT)
	desc_label.add_theme_color_override("font_color", VintageTheme.INK_MUTED)
	hp_label.add_theme_font_override("font", VintageTheme.FONT_NUMBER)
	hp_label.add_theme_color_override("font_color", Color("#FFF7E6"))
	hp_label.add_theme_color_override("font_outline_color", VintageTheme.INK)
	hp_bar.add_theme_stylebox_override("background", VintageTheme.make_style(VintageTheme.UMBER, VintageTheme.INK, 2, 5, false))
	var fill := VintageTheme.make_style(VintageTheme.TERRACOTTA, VintageTheme.INK, 2, 5, false)
	fill.set_content_margin_all(0.0)
	hp_bar.add_theme_stylebox_override("fill", fill)
