extends Control
## Modular Options Menu usable from both MainMenu and PauseOverlay.

signal closed

@onready var volume_label: Label = $Center/Panel/Margin/VBox/VolumeRow/VolumeLabel
@onready var volume_slider: HSlider = $Center/Panel/Margin/VBox/VolumeRow/VolumeSlider
@onready var mute_check: CheckButton = $Center/Panel/Margin/VBox/MuteCheck
@onready var music_label: Label = $Center/Panel/Margin/VBox/MusicRow/MusicLabel
@onready var music_slider: HSlider = $Center/Panel/Margin/VBox/MusicRow/MusicSlider
@onready var music_mute_check: CheckButton = $Center/Panel/Margin/VBox/MusicMuteCheck
@onready var shake_check: CheckButton = $Center/Panel/Margin/VBox/ShakeCheck
@onready var dmg_check: CheckButton = $Center/Panel/Margin/VBox/DamageNumbersCheck
@onready var respawn_check: CheckButton = $Center/Panel/Margin/VBox/AutoRespawnCheck
@onready var touch_check: CheckButton = $Center/Panel/Margin/VBox/TouchControlsCheck
@onready var back_btn: Button = $Center/Panel/Margin/VBox/BackButton


func _ready() -> void:
	theme = LugunicaTheme.get_theme()
	SimSettings.load_once()
	_sync_from_settings()
	# Persist whenever the panel is closed (Back button or ESC from the pause menu).
	visibility_changed.connect(func():
		if visible:
			_sync_from_settings()
			back_btn.grab_focus()
		else:
			SimSettings.save()
	)
	volume_slider.value_changed.connect(_on_volume_changed)
	mute_check.toggled.connect(_on_mute_toggled)
	music_slider.value_changed.connect(_on_music_volume_changed)
	music_mute_check.toggled.connect(_on_music_mute_toggled)
	shake_check.toggled.connect(_on_shake_toggled)
	dmg_check.toggled.connect(_on_dmg_toggled)
	respawn_check.toggled.connect(_on_respawn_toggled)
	touch_check.toggled.connect(_on_touch_toggled)
	touch_check.visible = false  # mobile-only build: touch controls are always on
	back_btn.pressed.connect(_on_back_pressed)


func _sync_from_settings() -> void:
	volume_slider.set_value_no_signal(SimSettings.sfx_volume)
	volume_label.text = "SFX Volume: %d%%" % int(round(SimSettings.sfx_volume * 100.0))
	mute_check.set_pressed_no_signal(SimSettings.sfx_muted)
	music_slider.set_value_no_signal(SimSettings.music_volume)
	music_label.text = "Music Volume: %d%%" % int(round(SimSettings.music_volume * 100.0))
	music_mute_check.set_pressed_no_signal(SimSettings.music_muted)
	shake_check.set_pressed_no_signal(SimSettings.screen_shake)
	dmg_check.set_pressed_no_signal(SimSettings.damage_numbers)
	respawn_check.set_pressed_no_signal(SimSettings.auto_respawn)
	touch_check.set_pressed_no_signal(SimSettings.show_touch_controls)


func _on_volume_changed(val: float) -> void:
	SimSettings.sfx_volume = val
	volume_label.text = "SFX Volume: %d%%" % int(round(val * 100.0))


func _on_mute_toggled(toggled: bool) -> void:
	SimSettings.sfx_muted = toggled


func _on_music_volume_changed(val: float) -> void:
	SimSettings.music_volume = val
	music_label.text = "Music Volume: %d%%" % int(round(val * 100.0))
	MusicManager.update_volume(get_tree())


func _on_music_mute_toggled(toggled: bool) -> void:
	SimSettings.music_muted = toggled
	MusicManager.update_volume(get_tree())


func _on_shake_toggled(toggled: bool) -> void:
	SimSettings.screen_shake = toggled


func _on_dmg_toggled(toggled: bool) -> void:
	SimSettings.damage_numbers = toggled


func _on_respawn_toggled(toggled: bool) -> void:
	SimSettings.auto_respawn = toggled


func _on_touch_toggled(toggled: bool) -> void:
	SimSettings.show_touch_controls = toggled


func _on_back_pressed() -> void:
	visible = false
	closed.emit()
