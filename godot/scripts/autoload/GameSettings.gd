class_name SimSettings
extends RefCounted
## Global static settings store for Reinhard Simulator (works without autoload),
## persisted to user://settings.cfg.

const SAVE_PATH := "user://settings.cfg"

static var sfx_volume: float = 0.85
static var sfx_muted: bool = false
static var music_volume: float = 0.55
static var music_muted: bool = false
static var screen_shake: bool = true
static var damage_numbers: bool = true
static var auto_respawn: bool = true
static var show_touch_controls: bool = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
static var best_combo: int = 0

static var _loaded: bool = false

const _KEYS := ["sfx_volume", "sfx_muted", "music_volume", "music_muted", "screen_shake",
		"damage_numbers", "auto_respawn", "show_touch_controls", "best_combo"]


static func get_sfx_db() -> float:
	if sfx_muted or sfx_volume <= 0.01:
		return -80.0
	return linear_to_db(sfx_volume)


static func get_music_db() -> float:
	if music_muted or music_volume <= 0.01:
		return -80.0
	return linear_to_db(music_volume) - 6.0


## Loads saved settings once per session (safe to call from every scene).
static func load_once() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key in _KEYS:
		if cfg.has_section_key("settings", key):
			_set_value(key, cfg.get_value("settings", key))


static func save() -> void:
	var cfg := ConfigFile.new()
	for key in _KEYS:
		cfg.set_value("settings", key, _get_value(key))
	cfg.save(SAVE_PATH)


static func _get_value(key: String) -> Variant:
	match key:
		"sfx_volume": return sfx_volume
		"sfx_muted": return sfx_muted
		"music_volume": return music_volume
		"music_muted": return music_muted
		"screen_shake": return screen_shake
		"damage_numbers": return damage_numbers
		"auto_respawn": return auto_respawn
		"show_touch_controls": return show_touch_controls
		"best_combo": return best_combo
	return null


static func _set_value(key: String, v: Variant) -> void:
	match key:
		"sfx_volume": sfx_volume = clampf(float(v), 0.0, 1.0)
		"sfx_muted": sfx_muted = bool(v)
		"music_volume": music_volume = clampf(float(v), 0.0, 1.0)
		"music_muted": music_muted = bool(v)
		"screen_shake": screen_shake = bool(v)
		"damage_numbers": damage_numbers = bool(v)
		"auto_respawn": auto_respawn = bool(v)
		"show_touch_controls": show_touch_controls = bool(v)
		"best_combo": best_combo = maxi(0, int(v))
