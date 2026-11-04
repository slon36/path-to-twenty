extends Node
## Sound effects of the game (T-011, T-012, prototype.md §8, D-024). Registered as autoload
## "Sound" (no class_name: Godot 4.7 forbids a class_name with the same name as an autoload).
## T-012: the sounds are Kenney's CC0 packs (Impact Sounds, Interface Sounds; docs/credits.md),
## files assets/audio/<id>.ogg|wav. Every sound has a tier of importance (Tier): the important ones
## are loud, the routine ones quiet, and auto attack hits (plain and crit) make no sound at all
## (the main scene does not ask for them). Quiet sounds start at most QUIET_LIMIT times in
## QUIET_WINDOW_MS each; the crystal pickup rises in pitch when picked up in a row («chain»).
## Everything plays on the bus "Sound" (default_bus_layout.tres). Its volume, dB, starts at the
## project setting path_to_twenty/audio/sound_volume_db (−10); − and = (actions volume_down,
## volume_up) change it by VOLUME_STEP_DB within MIN_VOLUME_DB..MAX_VOLUME_DB; M (toggle_sound)
## mutes and unmutes. The keys work on pause too (process_mode ALWAYS).
## A small random pitch shift goes through Dice.looks_float_range (a looks-only generator:
## sounds do not change the run's rolls).
## Game code does not call Sound directly from deep nodes: the main scene plays sounds on signals.

## A sound was asked for (also when muted or held back by a limit): id and whether a voice started.
signal requested(id: StringName, started: bool)
## The Sound bus volume changed (− / =), dB.
signal volume_changed(volume_db: float)

## Importance of a sound (T-012 step 1): QUIET — routine, MEDIUM — the hero's actions,
## LOUD — the run's big moments. Auto attack hits are silent and are not in SOUNDS.
enum Tier { QUIET, MEDIUM, LOUD }

const BUS: StringName = &"Sound"
const VOLUME_SETTING: String = "path_to_twenty/audio/sound_volume_db"
## Volume of the Sound bus, dB (T-012: default −10, step 3, from −40 to 0).
const DEFAULT_VOLUME_DB: float = -10.0
const VOLUME_STEP_DB: float = 3.0
const MIN_VOLUME_DB: float = -40.0
const MAX_VOLUME_DB: float = 0.0
## Loudness of each tier, dB (T-012 step 1: quiet −18, medium −8, loud 0).
const TIER_DB: Dictionary[Tier, float] = {Tier.QUIET: -18.0, Tier.MEDIUM: -8.0, Tier.LOUD: 0.0}
## A quiet sound starts at most QUIET_LIMIT times in QUIET_WINDOW_MS of real time, per sound
## (T-012 step 1б: «не чаще 4 раз в 0,25 с»).
const QUIET_LIMIT: int = 4
const QUIET_WINDOW_MS: int = 250
## Crystal chain (T-012 step 1б): a pickup within CHAIN_GAP_MS of the previous one plays
## CHAIN_PITCH_STEP higher, at most CHAIN_MAX_STEPS steps; a longer gap starts again (стартовое).
const CHAIN_SOUND: StringName = &"gem_pickup"
const CHAIN_GAP_MS: int = 400
const CHAIN_PITCH_STEP: float = 0.04
const CHAIN_MAX_STEPS: int = 12
## Players shared by all sounds; a new sound takes a free one or the oldest one.
const POOL_SIZE: int = 24
const AUDIO_DIR: String = "res://assets/audio/"
## Every sound: file in AUDIO_DIR (Kenney's file it came from — docs/credits.md); tier;
## voices — at most this many at once; pitch — random shift ± this share; base_pitch — the
## sound's own pitch (lower = heavier); trim_db — evens out the loudness of the files
## (−16 dB RMS, peak at most 0 dB), added to the tier's dB. Стартовое, owner tunes by ear.
const SOUNDS: Dictionary[StringName, Dictionary] = {
	&"enemy_death": {"file": "enemy_death.ogg", "tier": Tier.QUIET, "voices": 6, "pitch": 0.12, "base_pitch": 1.0, "trim_db": -4.8},
	&"gem_pickup": {"file": "gem_pickup.wav", "tier": Tier.QUIET, "voices": 6, "pitch": 0.0, "base_pitch": 1.0, "trim_db": 1.1},
	&"hero_hurt": {"file": "hero_hurt.ogg", "tier": Tier.QUIET, "voices": 2, "pitch": 0.05, "base_pitch": 1.0, "trim_db": -1.9},
	&"cast_roll": {"file": "cast_roll.ogg", "tier": Tier.MEDIUM, "voices": 2, "pitch": 0.04, "base_pitch": 1.0, "trim_db": -1.8},
	&"thunderwave": {"file": "thunderwave.ogg", "tier": Tier.MEDIUM, "voices": 2, "pitch": 0.05, "base_pitch": 1.0, "trim_db": -2.4},
	&"teleport": {"file": "teleport.wav", "tier": Tier.MEDIUM, "voices": 1, "pitch": 0.04, "base_pitch": 1.0, "trim_db": -1.7},
	&"level_up": {"file": "level_up.wav", "tier": Tier.MEDIUM, "voices": 1, "pitch": 0.0, "base_pitch": 1.0, "trim_db": -0.9},
	&"dm_roll": {"file": "dm_roll.wav", "tier": Tier.MEDIUM, "voices": 1, "pitch": 0.0, "base_pitch": 1.0, "trim_db": 0.6},
	# T-016: the wand's Lightning Bolt (medium, T-012) and the wand crumbling to ash — Kenney files
	# already in the project, pitched up / down (no new files).
	# The spell Lightning Bolt (T-018) uses the same sound.
	&"lightning_bolt": {"file": "thunderwave.ogg", "tier": Tier.MEDIUM, "voices": 2, "pitch": 0.05, "base_pitch": 1.6, "trim_db": -2.4},
	# T-018: Burning Hands — the Fireball file pitched up, medium (not louder than Fireball).
	&"burning_hands": {"file": "fireball.ogg", "tier": Tier.MEDIUM, "voices": 2, "pitch": 0.05, "base_pitch": 1.4, "trim_db": -2.1},
	# T-019 (D-041): the new spells reuse the files already in the project, pitched (no new files):
	# key 1 — medium, key 3 — loud like Fireball.
	&"chromatic_orb": {"file": "fireball.ogg", "tier": Tier.MEDIUM, "voices": 2, "pitch": 0.05, "base_pitch": 1.8, "trim_db": -2.1},
	&"ice_knife": {"file": "enemy_death.ogg", "tier": Tier.MEDIUM, "voices": 2, "pitch": 0.05, "base_pitch": 1.5, "trim_db": -4.8},
	&"grease": {"file": "teleport.wav", "tier": Tier.MEDIUM, "voices": 1, "pitch": 0.04, "base_pitch": 0.6, "trim_db": -1.7},
	&"ice_storm": {"file": "thunderwave.ogg", "tier": Tier.LOUD, "voices": 2, "pitch": 0.05, "base_pitch": 0.75, "trim_db": -2.4},
	&"vitriolic_sphere": {"file": "fireball.ogg", "tier": Tier.LOUD, "voices": 2, "pitch": 0.05, "base_pitch": 0.7, "trim_db": -2.1},
	&"item_crumble": {"file": "enemy_death.ogg", "tier": Tier.MEDIUM, "voices": 1, "pitch": 0.0, "base_pitch": 0.55, "trim_db": -4.8},
	&"natural_20": {"file": "natural_20.ogg", "tier": Tier.LOUD, "voices": 1, "pitch": 0.0, "base_pitch": 1.0, "trim_db": -1.8},
	&"fireball": {"file": "fireball.ogg", "tier": Tier.LOUD, "voices": 2, "pitch": 0.05, "base_pitch": 0.9, "trim_db": -2.1},
	&"ogre_spawn": {"file": "ogre_spawn.ogg", "tier": Tier.LOUD, "voices": 1, "pitch": 0.0, "base_pitch": 0.8, "trim_db": -2.1},
	&"boss_spawn": {"file": "boss_spawn.ogg", "tier": Tier.LOUD, "voices": 1, "pitch": 0.0, "base_pitch": 0.6, "trim_db": -1.8},
	&"victory": {"file": "victory.wav", "tier": Tier.LOUD, "voices": 1, "pitch": 0.0, "base_pitch": 1.0, "trim_db": -4.1},
	&"hero_death": {"file": "hero_death.ogg", "tier": Tier.LOUD, "voices": 1, "pitch": 0.0, "base_pitch": 0.75, "trim_db": -2.0},
}

var muted: bool = false
## Without a window (--headless: tests, smoke run, bot) the audio driver is a dummy that never
## frees finished sounds, and they show up as leaks at exit. Then voices are only counted
## (limits, pitch, requests stay the same) and nothing is sent to the AudioServer.
var silent: bool = false

var _bus: int = 0
var _streams: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
## Per player: sound id it plays and the real time it starts and ends, ms (Time.get_ticks_msec).
var _voice_ids: Array[StringName] = []
var _voice_ends: Array[int] = []
var _voice_starts: Array[int] = []
## How many times each sound was asked for (tests: every event calls its sound).
var _requests: Dictionary[StringName, int] = {}
## How many times each sound really started (tests: limits).
var _starts: Dictionary[StringName, int] = {}
## Quiet sounds: real start times, ms, inside the last QUIET_WINDOW_MS.
var _recent_starts: Dictionary[StringName, Array] = {}
## Crystal chain: steps up and the real time of the last pickup, ms (−1 — none yet).
var _chain_steps: int = 0
var _chain_last_ms: int = -1
## Pitch of the last voice started per sound (tests: the crystal chain).
var _last_pitch: Dictionary[StringName, float] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	silent = DisplayServer.get_name() == "headless"
	_bus = AudioServer.get_bus_index(BUS)
	if _bus < 0:
		AudioServer.add_bus()
		_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus, BUS)
	set_volume_db(float(ProjectSettings.get_setting(VOLUME_SETTING, DEFAULT_VOLUME_DB)))
	for id: StringName in SOUNDS:
		if not ResourceLoader.exists(sound_path(id)):
			continue  # not imported yet (run --import first)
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
	elif event.is_action_pressed(&"volume_down", true):
		volume_down()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"volume_up", true):
		volume_up()
		get_viewport().set_input_as_handled()


static func sound_path(id: StringName) -> String:
	return AUDIO_DIR + String(SOUNDS[id]["file"])


## True when the sound id is known and its stream is loaded.
func has_sound(id: StringName) -> bool:
	return _streams.has(id)


static func tier_of(id: StringName) -> Tier:
	return SOUNDS[id]["tier"]


## Loudness of a sound against the bus, dB: its tier plus its trim.
static func sound_db(id: StringName) -> float:
	return TIER_DB[tier_of(id)] + float(SOUNDS[id]["trim_db"])


## Plays a sound. Returns true when a voice started; false — unknown id, at its voice limit,
## or a quiet sound over QUIET_LIMIT in QUIET_WINDOW_MS.
func play(id: StringName) -> bool:
	_requests[id] = _requests.get(id, 0) + 1
	var started: bool = _start(id)
	if started:
		_starts[id] = _starts.get(id, 0) + 1
	requested.emit(id, started)
	return started


func _start(id: StringName) -> bool:
	if not _streams.has(id):
		return false
	var info: Dictionary = SOUNDS[id]
	var now: int = Time.get_ticks_msec()
	var chain_pitch: float = _advance_chain(now) if id == CHAIN_SOUND else 0.0
	if voices_playing(id) >= int(info["voices"]):
		return false
	if info["tier"] == Tier.QUIET and not _take_quiet_slot(id, now):
		return false
	var index: int = _free_player(now)
	var player: AudioStreamPlayer = _players[index]
	var shift: float = float(info["pitch"])
	var random_shift: float = Dice.looks_float_range(-shift, shift) if shift > 0.0 else 0.0
	player.stream = _streams[id]
	player.pitch_scale = float(info["base_pitch"]) + random_shift + chain_pitch
	player.volume_db = sound_db(id)
	if not silent:
		player.play()
	_last_pitch[id] = player.pitch_scale
	_voice_ids[index] = id
	_voice_starts[index] = now
	_voice_ends[index] = now + ceili(_streams[id].get_length() / player.pitch_scale * 1000.0)
	return true


## Quiet limit: true (and the start is counted) when fewer than QUIET_LIMIT starts of this
## sound happened in the last QUIET_WINDOW_MS.
func _take_quiet_slot(id: StringName, now: int) -> bool:
	var recent: Array = _recent_starts.get(id, [])
	recent = recent.filter(func(at: int) -> bool: return now - at < QUIET_WINDOW_MS)
	if recent.size() >= QUIET_LIMIT:
		_recent_starts[id] = recent
		return false
	recent.append(now)
	_recent_starts[id] = recent
	return true


## Crystal chain: one step higher when the previous pickup was at most CHAIN_GAP_MS ago,
## otherwise back to the bottom. Returns the extra pitch of this pickup.
func _advance_chain(now: int) -> float:
	if _chain_last_ms >= 0 and now - _chain_last_ms <= CHAIN_GAP_MS:
		_chain_steps = mini(_chain_steps + 1, CHAIN_MAX_STEPS)
	else:
		_chain_steps = 0
	_chain_last_ms = now
	return _chain_steps * CHAIN_PITCH_STEP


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


## Times a sound really started since the start (or since reset_counts).
func start_count(id: StringName) -> int:
	return _starts.get(id, 0)


## Requests of every sound together.
func total_requests() -> int:
	var total: int = 0
	for id: StringName in _requests:
		total += _requests[id]
	return total


## Pitch of the last started voice of a sound (1.0 when it has not played).
func last_pitch(id: StringName) -> float:
	return _last_pitch.get(id, 1.0)


## Forgets the counts, limits and the crystal chain and stops every voice (tests).
func reset_counts() -> void:
	_requests.clear()
	_starts.clear()
	_recent_starts.clear()
	_last_pitch.clear()
	_chain_steps = 0
	_chain_last_ms = -1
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


## Volume of the Sound bus, dB, kept within MIN_VOLUME_DB..MAX_VOLUME_DB.
func set_volume_db(value: float) -> void:
	var clamped: float = clampf(value, MIN_VOLUME_DB, MAX_VOLUME_DB)
	AudioServer.set_bus_volume_db(_bus, clamped)
	volume_changed.emit(clamped)


func volume_db() -> float:
	return AudioServer.get_bus_volume_db(_bus)


## −: VOLUME_STEP_DB quieter (not below MIN_VOLUME_DB). Returns the new volume, dB.
func volume_down() -> float:
	set_volume_db(volume_db() - VOLUME_STEP_DB)
	return volume_db()


## =: VOLUME_STEP_DB louder (not above MAX_VOLUME_DB). Returns the new volume, dB.
func volume_up() -> float:
	set_volume_db(volume_db() + VOLUME_STEP_DB)
	return volume_db()
