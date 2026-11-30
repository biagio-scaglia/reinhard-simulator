extends Control
## Start Menu for Reinhard Simulator with live animated Reinhard preview:
## god-ray backdrop, entrance animation and a rotating showcase of his skills.

const ARENA_SCENE := "res://scenes/Main.tscn"
const SHOWCASE_SKILLS := ["attack1", "skill1", "skill2", "skill5", "cast"]

@onready var play_btn: Button = $LeftPanel/Margin/VBox/PlayButton
@onready var options_btn: Button = $LeftPanel/Margin/VBox/OptionsButton
@onready var quit_btn: Button = $LeftPanel/Margin/VBox/QuitButton
@onready var options_menu: Control = $OptionsMenu
@onready var title_lbl: Label = $LeftPanel/Margin/VBox/Title
@onready var showcase: ReinhardController = $ShowcaseReinhard

var _rays: Node2D = null
var _showcase_index := 0
var _showcase_home_x := 0.0


func _ready() -> void:
	SimSettings.load_once()
	theme = LugunicaTheme.get_theme()
	MusicManager.ensure_playing(get_tree(), "menu")
	options_menu.visible = false
	options_menu.closed.connect(_on_options_closed)
	play_btn.pressed.connect(_on_play_pressed)
	options_btn.pressed.connect(_on_options_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	play_btn.grab_focus()


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(ARENA_SCENE)


func _on_options_pressed() -> void:
	options_menu.visible = true


func _on_options_closed() -> void:
	play_btn.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
