class_name DmRoll
extends Node
## DM Roll (Бросок Мастера, T-009, prototype.md §7, D-028, glossary: dm_roll).
## At 0:30 of every minute of the run (0:30, 1:30, 2:30, …) one Dice.d20() picks an event from
## data/dm_rolls.csv by its faces (face_from…face_to). The game does not pause.
## An event with duration_s > 0 lasts that long in run time (a level-up pause does not count),
## then everything goes back. A new roll ends the previous event first, so events never stack
## (with 15 s events and 60 s between rolls they never meet anyway).
## The effect column holds what the event does, numbers included (templates.md, conventions.md §3):
##   spawn_rate=1.5    — enemies come 1.5 times more often (Spawner.spawn_rate_multiplier);
##   enemy_speed=1.2   — alive and new enemies are 20% faster (Spawner.set_enemy_speed_multiplier);
##   xp=2              — experience of new crystals ×2 (xp_multiplier, read by the main scene);
##   refill_slots=true — every spell slot is full at once (SpellSlots.refill_all);
##   empty             — nothing happens.
## Texts: DM_<ID>_NAME and DM_<ID>_DESC in data/translations.csv.

## A roll happened: the face and the event id (the banner shows them).
signal rolled(face: int, event_id: String)
## A timed event ended and its effect is gone.
signal event_ended(event_id: String)

## Run time of the first roll, s (prototype.md §7: 0:30).
@export var first_roll_seconds: float = 30.0
## Seconds between rolls (prototype.md §7: every minute).
@export var roll_interval: float = 60.0

## Run clock to follow (Main/Spawner). Without it the node does nothing by itself.
var spawner: Spawner = null
## Hero spell slots (Inspiration).
var slots: SpellSlots = null
## Experience multiplier of new crystals now (Golden Hour: 2).
var xp_multiplier: float = 1.0
## Id of the timed event in progress, "" when none.
var current_event: String = ""
## Face and event of the last roll (0 and "" before the first one).
var last_face: int = 0
var last_event: String = ""
## Every roll of this run: {"at": run time, "face": int, "id": String} (for tests and the bot log).
var history: Array[Dictionary] = []

var _next_roll_at: float = 0.0
var _last_time: float = 0.0
var _event_left: float = 0.0
var _event_duration: float = 0.0


func _ready() -> void:
	_next_roll_at = first_roll_seconds


func _physics_process(_delta: float) -> void:
	if spawner != null:
		update(spawner.run_time)


## Event id for a d20 face by the table; "" when no row covers the face.
static func event_for_face(face: int) -> String:
	for id: String in Data.dm_rolls:
		var row: Dictionary = Data.dm_rolls[id]
		if face >= int(row["face_from"]) and face <= int(row["face_to"]):
			return id
	return ""


## Translation keys of an event: DM_<ID>_NAME, DM_<ID>_DESC.
static func name_key(id: String) -> String:
	return "DM_%s_NAME" % id.to_upper()


static func desc_key(id: String) -> String:
	return "DM_%s_DESC" % id.to_upper()


## Seconds the event lasts (0 — at once or nothing).
static func duration_of(id: String) -> float:
	return float(Data.dm_rolls.get(id, {}).get("duration_s", "0"))


## Tone of the event: bad / neutral / good (the banner colour).
static func tone_of(id: String) -> String:
	return str(Data.dm_rolls.get(id, {}).get("tone", "neutral"))


## Run time of the next roll, s.
func next_roll_at() -> float:
	return _next_roll_at


## Follows the run clock: ends the event whose time is out, rolls when a roll is due.
func update(run_time: float) -> void:
	var delta: float = maxf(run_time - _last_time, 0.0)
	_last_time = run_time
	if not current_event.is_empty():
		_event_left -= delta
		if _event_left <= Enemy.TIME_EPSILON:
			end_event()
	while run_time + Enemy.TIME_EPSILON >= _next_roll_at:
		_next_roll_at += roll_interval
		roll()


## Rolls the d20 now and starts the event of the face. Returns the face.
func roll() -> int:
	var face: int = Dice.d20()
	start_event(event_for_face(face), face)
	return face


## Starts an event (ending the one in progress). face is only shown and logged.
func start_event(id: String, face: int = 0) -> void:
	end_event()
	last_face = face
	last_event = id
	history.append({"at": _last_time, "face": face, "id": id})
	if not Data.dm_rolls.has(id):
		push_error("DmRoll: no event for face %d" % face)
		return
	var effect: Dictionary = Data.dm_rolls[id]["effect"]
	if spawner != null:
		spawner.spawn_rate_multiplier = float(effect.get("spawn_rate", 1.0))
		spawner.set_enemy_speed_multiplier(float(effect.get("enemy_speed", 1.0)))
	xp_multiplier = float(effect.get("xp", 1.0))
	if effect.get("refill_slots", false) and slots != null:
		slots.refill_all()
	_event_duration = duration_of(id)
	if _event_duration > 0.0:
		current_event = id
		_event_left = _event_duration
	rolled.emit(face, id)


## Ends the timed event in progress: every multiplier goes back to 1.
func end_event() -> void:
	if spawner != null:
		spawner.spawn_rate_multiplier = 1.0
		spawner.set_enemy_speed_multiplier(1.0)
	xp_multiplier = 1.0
	if current_event.is_empty():
		return
	var ended: String = current_event
	current_event = ""
	_event_left = 0.0
	event_ended.emit(ended)


func is_event_active() -> bool:
	return not current_event.is_empty()


## Seconds left of the event in progress (0 when none).
func time_left() -> float:
	return _event_left if is_event_active() else 0.0


## Share of the event time left, 1..0 (the banner bar); 0 when none.
func time_left_ratio() -> float:
	if not is_event_active() or _event_duration <= 0.0:
		return 0.0
	return clampf(_event_left / _event_duration, 0.0, 1.0)
