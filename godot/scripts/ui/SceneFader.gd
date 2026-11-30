class_name SceneFader
extends RefCounted
## Fade-to-black scene transitions. The overlay lives on the root so it survives
## the scene change and fades back in on the new scene.

const LAYER_NAME := "SceneFaderLayer"
const FADE_OUT := 0.28
const FADE_IN := 0.38


static func change_scene(tree: SceneTree, path: String) -> void:
	var rect := _get_rect(tree)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP  # block clicks during the fade
	var tw := tree.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(rect, "color:a", 1.0, FADE_OUT)
	tw.tween_callback(func():
		tree.paused = false
		Engine.time_scale = 1.0
		tree.change_scene_to_file(path)
	)
	tw.tween_interval(0.06)
	tw.tween_property(rect, "color:a", 0.0, FADE_IN)
	tw.tween_callback(func(): rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)


static func _get_rect(tree: SceneTree) -> ColorRect:
	var layer := tree.root.get_node_or_null(LAYER_NAME) as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = LAYER_NAME
		layer.layer = 100
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		var rect := ColorRect.new()
		rect.name = "Fade"
		rect.color = Color(0.02, 0.02, 0.04, 0.0)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(rect)
		tree.root.add_child(layer)
	return layer.get_node("Fade") as ColorRect
