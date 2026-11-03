extends Node
## Sound effects of the game (T-011, prototype.md §8, D-024): short generated sounds (gdfxr,
## sources in assets/audio/*.sfxr, made by tools/make_sounds.gd). Registered as autoload "Sound"
## (no class_name: Godot 4.7 forbids a class_name with the same name as an autoload).
## Everything plays on the bus "Sound" (default_bus_layout.tres); its volume comes from the
## project setting path_to_twenty/audio/sound_volume (0..1). M (action toggle_sound) mutes and
## unmutes the bus; works on pause too (process_mode ALWAYS).
## Each sound has a voice limit (frequent hits — at most 8 at once) and a small random pitch shift
## through Dice.looks_float_range (a looks-only generator: sounds do not change the run's rolls).
## Game code does not call Sound directly from deep nodes: the main scene plays sounds on signals.

## A sound was asked for (also when muted or at its voice limit): id and whether a voice started.
signal requested(id: StringName, started: bool)

const BUS: StringName = &"Sound"
const VOLUME_SETTING: String = "path_to_twenty/audio/sound_volume"
## Volume of the Sound bus when the setting is missing, 0..1 (стартовое).
const DEFAULT_VOLUME: float = 0.8
## Players shared by all sounds; a new sound takes a free one or the oldest one.
const POOL_SIZE: int = 24
const AUDIO_DIR: String = "res://assets/audio/"
## Every sound: voices — at most this many at once; pitch — random shift ± this share;
## volume_db — loudness of this sound against the others (стартовое, owner tunes by ear).
const SOUNDS: Dictionary[StringName, Dictionary] = {
	&"hit": {"voices": 8, "pitch": 0.1, "volume_db": -8.0},
	&"crit": {"voices": 4, "pitch": 0.06, "volume_db": -3.0},
	&"enemy_death": {"voices": 6, "pitch": 0.12, "volume_db": -7.0},
	&"hero_hurt": {"voices": 2, "pitch": 0.05, "volume_db": 0.0},
	&"gem_pickup": {"voices": 4, "pitch": 0.08, "volume_db": -9.0},
	&"level_up": {"voices": 1, "pitch": 0.0, "volume_db": 0.0},
	&"cast_roll": {"voices": 2, "pitch": 0.04, "volume_db": -4.0},
	&"natural_20": {"voices": 1, "pitch": 0.0, "volume_db": 2.0},
	&"thunderwave": {"voices": 2, "pitch": 0.05, "volume_db": 0.0},
	&"fireball": {"voices": 2, "pitch": 0.05, "volume_db": 0.0},
	&"dm_roll": {"voices": 1, "pitch": 0.0, "volume_db": -2.0},
	&"ogre_spawn": {"voices": 1, "pitch": 0.0, "volume_db": 0.0},
	&"boss_spawn": {"voices": 1, "pitch": 0.0, "volume_db": 2.0},
	&"victory": {"voices": 1, "pitch": 0.0, "volume_db": 0.0},
	&"hero_death": {"voices": 1, "pitch": 0.0, "volume_db": 0.0},
}

var muted: bool = false
## Without a window (--headless: tests, smoke run, bot) the audio driver is a dummy that never
## frees finished sounds, and they show up as leaks at exit. Then voices are only counted
## (limits, pitch, requests stay the same) and nothing is sent to the AudioServer.
var silent: bool = false

var _bus: int = 0
var _streams: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
## Per player: sound id it plays and the real time it ends, ms (Time.get_ticks_msec).
var _voice_ids: Array[StringName] = []
var _voice_ends: Array[int] = []
var _voice_starts: Array[int] = []
## How many times each sound was asked for (tests: every event calls its sound).
var _requests: Dictionary[StringName, int] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	silent = DisplayServer.get_name() == "headless"
	_bus = AudioServer.get_bus_index(BUS)
	if _bus < 0:
		AudioServer.add_bus()
		_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus, BUS)
	set_volume(float(ProjectSettings.get_setting(VOLUME_SETTING, DEFAULT_VOLUME)))
	for id: StringName in SOUNDS:
		if not ResourceLoader.exists(sound_path(id)):
			continue  # sources not imported yet (tools/make_sounds.gd before --import)
		var stream: AudioStream = load(sound_path(id)) as AudioStream
		if stream != null:
			_streams[id] = stream
	for i: int in POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_players.append(player)
		_voice_ids.append(&"")
		_voice_ends.append(0)
		_voice_starts.append(0)


## Quitting: stop every voice and drop the streams, or the playing sounds outlive the engine
## (leak warnings at exit).
func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players:
		player.stop()
		player.stream = null
	_streams.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_sound"):
		toggle_mute()
		get_viewport().set_input_as_handled()


static func sound_path(id: StringName) -> String:
	return AUDIO_DIR + String(id) + ".sfxr"


## True when the sound id is known and its stream is loaded.
func has_sound(id: StringName) -> bool:
	return _streams.has(id)


## Plays a sound. Returns true when a voice started; false — unknown id or at its voice limit.
func play(id: StringName) -> bool:
	_requests[id] = _requests.get(id, 0) + 1
	var started: bool = _start(id)
	requested.emit(id, started)
	return started


func _start(id: StringName) -> bool:
	if not _streams.has(id):
		return false
	var info: Dictionary = SOUNDS[id]
	var now: int = Time.get_ticks_msec()
	if voices_playing(id) >= int(info["voices"]):
		return false
	var index: int = _free_player(now)
	var player: AudioStreamPlayer = _players[index]
	var shift: float = float(info["pitch"])
	player.stream = _streams[id]
	player.pitch_scale = 1.0 + (Dice.looks_float_range(-shift, shift) if shift > 0.0 else 0.0)
	player.volume_db = float(info["volume_db"])
	if not silent:
		player.play()
	_voice_ids[index] = id
	_voice_starts[index] = now
	_voice_ends[index] = now + ceili(_streams[id].get_length() / player.pitch_scale * 1000.0)
	return true


## A player that is not playing, otherwise the one that started first.
func _free_player(now: int) -> int:
	var oldest: int = 0
	for i: int in _players.size():
		if _voice_ends[i] <= now:
			return i
		if _voice_starts[i] < _voice_starts[oldest]:
			oldest = i
	return oldest


## Voices of a sound playing now.
func voices_playing(id: StringName) -> int:
	var now: int = Time.get_ticks_msec()
	var count: int = 0
	for i: int in _players.size():
		if _voice_ids[i] == id and _voice_ends[i] > now:
			count += 1
	return count


## Times a sound was asked for since the start (or since reset_counts).
func request_count(id: StringName) -> int:
	return _requests.get(id, 0)


## Forgets the request counts and stops every voice (tests).
func reset_counts() -> void:
	_requests.clear()
	for i: int in _players.size():
		_players[i].stop()
		_voice_ids[i] = &""
		_voice_ends[i] = 0


## M: mutes or unmutes the Sound bus. Returns the new muted state.
func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(_bus, muted)


func is_bus_muted() -> bool:
	return AudioServer.is_bus_mute(_bus)


## Volume of the Sound bus, 0..1 (0 — silence).
func set_volume(linear: float) -> void:
	AudioServer.set_bus_volume_db(_bus, linear_to_db(clampf(linear, 0.0, 1.0)))


func volume() -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(_bus))
