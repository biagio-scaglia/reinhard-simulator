class_name MusicManager
extends RefCounted
## Persistent background OST attached to SceneTree.root, so music survives scene
## changes and pause. Each scene asks for its track ("menu" / "battle") and the
## manager crossfades between them.

const TRACKS := {
	"menu": "res://assets/audio/ost_menu.wav",
	"battle": "res://assets/audio/ost_battle.wav",
}
const FADE_TIME := 1.4
const SILENT := 0.001

static var _players: Dictionary = {}  # track -> AudioStreamPlayer
static var _fades: Dictionary = {}  # track -> current fade factor 0..1
static var _current: String = ""


static func ensure_playing(tree: SceneTree, track: String = "battle") -> void:
	if tree == null or tree.root == null or not TRACKS.has(track):
		return
	if track == _current and is_instance_valid(_players.get(track)):
		update_volume(tree)
		return

	var incoming := _get_or_create_player(tree, track)
	var outgoing: AudioStreamPlayer = _players.get(_current) if _current != "" else null
	var previous := _current
	_current = track

	var tw := tree.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_method(_set_fade.bind(track), float(_fades.get(track, 0.0)), 1.0, FADE_TIME)
	if is_instance_valid(outgoing) and previous != track:
		tw.tween_method(_set_fade.bind(previous), float(_fades.get(previous, 1.0)), 0.0, FADE_TIME)
		tw.chain().tween_callback(func():
			if is_instance_valid(outgoing) and _current != previous:
				outgoing.stop()
		)
	if not incoming.playing and incoming.is_inside_tree():
		incoming.play()


static func _get_or_create_player(tree: SceneTree, track: String) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = _players.get(track)
	if is_instance_valid(player):
		if player.is_inside_tree() and not player.playing:
			player.play()
		return player
	player = AudioStreamPlayer.new()
	player.name = "Bgm_" + track
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	var stream := load(TRACKS[track])
	if stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		player.stream = wav
	elif stream is AudioStream:
		player.stream = stream
	player.volume_db = linear_to_db(SILENT)
	# The root is usually busy adding the current scene when this runs from
	# _ready(): add deferred and let autoplay start the music once inside.
	player.autoplay = true
	_players[track] = player
	_fades[track] = 0.0
	tree.root.add_child.call_deferred(player)
	return player


static func _set_fade(value: float, track: String) -> void:
	_fades[track] = value
	var player: AudioStreamPlayer = _players.get(track)
	if is_instance_valid(player):
		player.volume_db = SimSettings.get_music_db() + linear_to_db(maxf(value, SILENT))


static func update_volume(_tree: SceneTree = null) -> void:
	for track in _players.keys():
		_set_fade(float(_fades.get(track, 0.0)), track)
