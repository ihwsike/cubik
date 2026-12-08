extends Node
## Global speedcube physics & feel settings persisted to user://settings.cfg.

signal settings_changed

enum TensionPreset {
	TIGHT = 0,   ## Тугие винты (TRANS_QUAD, no bounce, firmer drag)
	BALANCE = 1, ## Баланс (TRANS_BACK, gentle spring)
	LOOSE = 2,   ## Свободный ход (TRANS_ELASTIC, strong bounce, light drag)
}

const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "cube_physics"

const TURN_SPEED_MIN := 0.05
const TURN_SPEED_MAX := 0.35
const TURN_SPEED_DEFAULT := 0.14

const DRAG_THRESHOLD_MIN := 20.0
const DRAG_THRESHOLD_MAX := 45.0
const DRAG_THRESHOLD_DEFAULT := 35.0

var turn_speed: float = TURN_SPEED_DEFAULT
var tension_preset: int = TensionPreset.BALANCE
var tension_stiffness: float = 0.5
var drag_threshold: float = DRAG_THRESHOLD_DEFAULT


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	if err == OK:
		turn_speed = clampf(float(cfg.get_value(SECTION, "turn_speed", TURN_SPEED_DEFAULT)), TURN_SPEED_MIN, TURN_SPEED_MAX)
		tension_preset = clampi(int(cfg.get_value(SECTION, "tension_preset", TensionPreset.BALANCE)), 0, 2)
		tension_stiffness = _preset_to_stiffness(tension_preset)
		drag_threshold = clampf(float(cfg.get_value(SECTION, "drag_threshold", DRAG_THRESHOLD_DEFAULT)), DRAG_THRESHOLD_MIN, DRAG_THRESHOLD_MAX)
	else:
		reset_defaults()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "turn_speed", turn_speed)
	cfg.set_value(SECTION, "tension_preset", tension_preset)
	cfg.set_value(SECTION, "tension_stiffness", tension_stiffness)
	cfg.set_value(SECTION, "drag_threshold", drag_threshold)
	cfg.save(SETTINGS_PATH)


func reset_defaults() -> void:
	turn_speed = TURN_SPEED_DEFAULT
	tension_preset = TensionPreset.BALANCE
	tension_stiffness = _preset_to_stiffness(tension_preset)
	drag_threshold = DRAG_THRESHOLD_DEFAULT
	save_settings()
	settings_changed.emit()


func set_turn_speed(value: float) -> void:
	turn_speed = clampf(snappedf(value, 0.01), TURN_SPEED_MIN, TURN_SPEED_MAX)
	save_settings()
	settings_changed.emit()


func set_tension_preset(preset: int) -> void:
	tension_preset = clampi(preset, 0, 2)
	tension_stiffness = _preset_to_stiffness(tension_preset)
	save_settings()
	settings_changed.emit()


func set_drag_threshold(deg: float) -> void:
	drag_threshold = clampf(snappedf(deg, 1.0), DRAG_THRESHOLD_MIN, DRAG_THRESHOLD_MAX)
	save_settings()
	settings_changed.emit()


func get_finish_duration() -> float:
	if tension_preset == TensionPreset.LOOSE:
		return clampf(turn_speed * 1.45, 0.08, 0.48)
	return turn_speed


func get_snap_back_duration() -> float:
	if tension_preset == TensionPreset.TIGHT:
		return clampf(turn_speed * 0.85, 0.07, 0.25)
	if tension_preset == TensionPreset.LOOSE:
		return clampf(turn_speed * 1.9, 0.14, 0.55)
	return clampf(turn_speed * 1.15, 0.09, 0.36)


func get_tween_transition() -> Tween.TransitionType:
	match tension_preset:
		TensionPreset.TIGHT:
			return Tween.TRANS_QUAD
		TensionPreset.LOOSE:
			return Tween.TRANS_ELASTIC
		_:
			return Tween.TRANS_BACK


func get_drag_sensitivity() -> float:
	match tension_preset:
		TensionPreset.TIGHT:
			return 0.78 # Firmer screw tension requires slightly more pull
		TensionPreset.LOOSE:
			return 1.24 # Loose screws glide effortlessly
		_:
			return 1.0


static func _preset_to_stiffness(preset: int) -> float:
	match preset:
		TensionPreset.TIGHT:
			return 1.0
		TensionPreset.LOOSE:
			return 0.0
		_:
			return 0.5
