class_name MusicManager
extends RefCounted
## Persistent background OST player attached to SceneTree.root so music plays
## seamlessly across MainMenu and Arena scenes.

const OST_PATH := "res://assets/audio/ost_lugunica.wav"
const NODE_NAME := "BgmPlayer"


static func ensure_playing(tree: SceneTree) -> void:
	if tree == null or tree.root == null:
		return
	var player := tree.root.get_node_or_null(NODE_NAME) as AudioStreamPlayer
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = NODE_NAME
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		var stream := load(OST_PATH)
		if stream is AudioStreamWAV:
			var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
			player.stream = wav
		elif stream is AudioStream:
			player.stream = stream
		tree.root.add_child(player)
		player.play()
	update_volume(tree)


static func update_volume(tree: SceneTree) -> void:
	if tree == null or tree.root == null:
		return
	var player := tree.root.get_node_or_null(NODE_NAME) as AudioStreamPlayer
	if player != null:
		player.volume_db = SimSettings.get_music_db()
