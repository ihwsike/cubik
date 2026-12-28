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
const CONFIG_VERSION := 3

const TURN_SPEED_MIN := 0.12
const TURN_SPEED_MAX := 0.55
const TURN_SPEED_DEFAULT := 0.35

const TENSION_PRESET_DEFAULT := TensionPreset.TIGHT

const DRAG_THRESHOLD_MIN := 25.0
const DRAG_THRESHOLD_MAX := 65.0
const DRAG_THRESHOLD_DEFAULT := 45.0

const PIXELATION_MIN := 0.25
const PIXELATION_MAX := 1.0
const PIXELATION_DEFAULT := 1.0

const SCREEN_SHAKE_MIN := 0.0
const SCREEN_SHAKE_MAX := 2.5
const SCREEN_SHAKE_DEFAULT := 1.5

## Window sizes offered in the settings menu. The UI layout stays at the project's
## base viewport size and is scaled to the window, so only sharpness changes.
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]
const RESOLUTION_DEFAULT := Vector2i(1920, 1080)

const VIGNETTE_ENABLED_DEFAULT := true
const DEV_MODE_DEFAULT := false

var turn_speed: float = TURN_SPEED_DEFAULT
var tension_preset: int = TENSION_PRESET_DEFAULT
var tension_stiffness: float = 1.0
var drag_threshold: float = DRAG_THRESHOLD_DEFAULT
var pixelation_scale: float = PIXELATION_DEFAULT
var screen_shake_scale: float = SCREEN_SHAKE_DEFAULT
var resolution: Vector2i = RESOLUTION_DEFAULT
var vignette_enabled: bool = VIGNETTE_ENABLED_DEFAULT
var dev_mode_enabled: bool = DEV_MODE_DEFAULT


func _ready() -> void:
	load_settings()
	apply_resolution()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SETTINGS_PATH)
	if err == OK and int(cfg.get_value(SECTION, "config_version", 1)) >= CONFIG_VERSION:
		turn_speed = clampf(float(cfg.get_value(SECTION, "turn_speed", TURN_SPEED_DEFAULT)), TURN_SPEED_MIN, TURN_SPEED_MAX)
		tension_preset = clampi(int(cfg.get_value(SECTION, "tension_preset", TENSION_PRESET_DEFAULT)), 0, 2)
		tension_stiffness = _preset_to_stiffness(tension_preset)
		drag_threshold = clampf(float(cfg.get_value(SECTION, "drag_threshold", DRAG_THRESHOLD_DEFAULT)), DRAG_THRESHOLD_MIN, DRAG_THRESHOLD_MAX)
		pixelation_scale = clampf(snappedf(float(cfg.get_value(SECTION, "pixelation_scale", PIXELATION_DEFAULT)), 0.05), PIXELATION_MIN, PIXELATION_MAX)
		screen_shake_scale = clampf(snappedf(float(cfg.get_value(SECTION, "screen_shake_scale", SCREEN_SHAKE_DEFAULT)), 0.05), SCREEN_SHAKE_MIN, SCREEN_SHAKE_MAX)
		resolution = _supported_resolution(cfg.get_value(SECTION, "resolution", RESOLUTION_DEFAULT))
		vignette_enabled = bool(cfg.get_value(SECTION, "vignette_enabled", VIGNETTE_ENABLED_DEFAULT))
		dev_mode_enabled = bool(cfg.get_value(SECTION, "dev_mode_enabled", DEV_MODE_DEFAULT))
	else:
		reset_defaults()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "config_version", CONFIG_VERSION)
	cfg.set_value(SECTION, "turn_speed", turn_speed)
	cfg.set_value(SECTION, "tension_preset", tension_preset)
	cfg.set_value(SECTION, "tension_stiffness", tension_stiffness)
	cfg.set_value(SECTION, "drag_threshold", drag_threshold)
	cfg.set_value(SECTION, "pixelation_scale", pixelation_scale)
	cfg.set_value(SECTION, "screen_shake_scale", screen_shake_scale)
	cfg.set_value(SECTION, "resolution", resolution)
	cfg.set_value(SECTION, "vignette_enabled", vignette_enabled)
	cfg.set_value(SECTION, "dev_mode_enabled", dev_mode_enabled)
	cfg.save(SETTINGS_PATH)


func reset_defaults() -> void:
	turn_speed = TURN_SPEED_DEFAULT
	tension_preset = TENSION_PRESET_DEFAULT
	tension_stiffness = _preset_to_stiffness(tension_preset)
	drag_threshold = DRAG_THRESHOLD_DEFAULT
	pixelation_scale = PIXELATION_DEFAULT
	screen_shake_scale = SCREEN_SHAKE_DEFAULT
	resolution = RESOLUTION_DEFAULT
	vignette_enabled = VIGNETTE_ENABLED_DEFAULT
	dev_mode_enabled = DEV_MODE_DEFAULT
	apply_resolution()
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


func set_pixelation_scale(value: float) -> void:
	pixelation_scale = clampf(snappedf(value, 0.05), PIXELATION_MIN, PIXELATION_MAX)
	save_settings()
	settings_changed.emit()


func set_screen_shake_scale(value: float) -> void:
	screen_shake_scale = clampf(snappedf(value, 0.05), SCREEN_SHAKE_MIN, SCREEN_SHAKE_MAX)
	save_settings()
	settings_changed.emit()


func set_resolution(value: Vector2i) -> void:
	resolution = _supported_resolution(value)
	apply_resolution()
	save_settings()
	settings_changed.emit()


## Resizes the game window. A size that does not fit the monitor's work area would
## push the title bar off screen, so it switches to fullscreen instead.
func apply_resolution() -> void:
	if not is_inside_tree() or Engine.is_editor_hint() or Engine.is_embedded_in_editor():
		return
	var window := get_window()
	var work_area := DisplayServer.screen_get_usable_rect(window.current_screen).size
	if resolution.x > work_area.x or resolution.y > work_area.y:
		window.mode = Window.MODE_FULLSCREEN
		return
	if window.mode == Window.MODE_WINDOWED and window.size == resolution:
		return
	window.mode = Window.MODE_WINDOWED
	window.size = resolution
	window.move_to_center()


func set_vignette_enabled(enabled: bool) -> void:
	vignette_enabled = enabled
	save_settings()
	settings_changed.emit()


func set_dev_mode_enabled(enabled: bool) -> void:
	dev_mode_enabled = enabled
	save_settings()
	settings_changed.emit()


func get_finish_duration() -> float:
	if tension_preset == TensionPreset.LOOSE:
		return clampf(turn_speed * 1.35, 0.12, 0.72)
	return turn_speed


func get_snap_back_duration() -> float:
	if tension_preset == TensionPreset.TIGHT:
		return clampf(turn_speed * 0.75, 0.10, 0.42)
	if tension_preset == TensionPreset.LOOSE:
		return clampf(turn_speed * 1.65, 0.16, 0.85)
	return clampf(turn_speed * 1.10, 0.12, 0.62)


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


static func _supported_resolution(value: Variant) -> Vector2i:
	if value is Vector2i and RESOLUTIONS.has(value):
		return value
	return RESOLUTION_DEFAULT


static func _preset_to_stiffness(preset: int) -> float:
	match preset:
		TensionPreset.TIGHT:
			return 1.0
		TensionPreset.LOOSE:
			return 0.0
		_:
			return 0.5
