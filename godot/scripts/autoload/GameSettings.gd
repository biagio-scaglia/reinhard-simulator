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
