class_name FeelDirector
extends Node
## Rules of the «big» effects (T-015, D-035, prototype.md §8; game-feel-juice brought to Godot):
## - the game state changes first, the effect only shows it (callers hit, then ask for the effect);
## - at most one big effect (camera shake, slow motion) at a time; when two meet, the more important
##   one by Level wins, a less important request is dropped (no queue: a late shake means nothing);
## - only the natural 20 (D-033) slows time: while its slow motion runs, no other big effect starts;
## - screen shake can be switched off (F6, `toggle_shake`) and is off when the system asks for
##   reduced motion (DisplayServer.accessibility_should_reduce_animation, Godot 4.5+);
## - limiter: when more than SHAKE_LIMIT shakes were asked for within SHAKE_WINDOW seconds, a new
##   one starts only if it is at least as strong as the strongest of them (a higher level counts as
##   stronger: a Fireball shake is never dropped for a run of hurt shakes).
## Levels of importance follow the sound tiers of T-012 (conventions.md §5 has the table).
## Clock: game time of its own (advance), so slow motion and the pause slow it like the world.

## 0 — auto attack hit; 1 — enemy death, crystal, damage to the hero; 2 — cast, Thunderwave,
## teleport, hero level, DM Roll, Fate crit; 3 — natural 20, Fireball, ogre, boss, victory, death.
enum Level { HIT, MINOR, MEDIUM, MAJOR }

## Limiter (T-015 step 4: «за 1 с запрошено больше 3 тряски — дальше только самая сильная»).
const SHAKE_WINDOW: float = 1.0
const SHAKE_LIMIT: int = 3

## Screen shake on / off for this session (F6); survives «play again» like the dice mode.
static var shake_enabled: bool = true

## Camera that shakes; without it shakes are only counted (tests).
var camera: ShakeCamera = null
## The system asks for reduced motion (read once in _ready; tests may set it).
var reduce_motion: bool = false

var _now: float = 0.0
## Shakes asked for inside the last SHAKE_WINDOW: [time, level, strength].
var _recent: Array[Vector3] = []
## Level of the shake running now (−1 — none).
var _shake_level: int = -1
var _natural_20: bool = false
## Seconds left of the shake running now, when there is no camera (tests).
var _shake_left: float = 0.0
var _shake_power: float = 0.0
## Shakes that really started (tests).
var shakes_started: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	reduce_motion = system_reduces_motion()


func _process(delta: float) -> void:
	advance(delta)


## True when the OS asks apps for less animation (macOS «Reduce motion»). Without a window
## (tests, bot) — false.
static func system_reduces_motion() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if not DisplayServer.has_method(&"accessibility_should_reduce_animation"):
		return false
	return bool(DisplayServer.call(&"accessibility_should_reduce_animation"))


func advance(delta: float) -> void:
	_now += delta
	while not _recent.is_empty() and _now - _recent[0].x > SHAKE_WINDOW:
		_recent.pop_front()
	_shake_left = maxf(_shake_left - delta, 0.0)
	if _shake_level >= 0 and not _camera_shaking():
		_shake_level = -1


## Shake is allowed by the settings (F6 and the system's reduced motion).
func shake_allowed() -> bool:
	return shake_enabled and not reduce_motion


## F6: switches the shake and stops a running one. Returns the new state.
func toggle_shake() -> bool:
	shake_enabled = not shake_enabled
	if not shake_enabled:
		stop_shake()
	return shake_enabled


func stop_shake() -> void:
	_shake_level = -1
	_shake_left = 0.0
	if camera != null:
		camera.stop()


## Asks for a camera shake of a level. Returns true when it started.
func request_shake(level: Level, strength: float, seconds: float) -> bool:
	if not shake_allowed() or _natural_20:
		return false
	var limited: bool = _recent.size() >= SHAKE_LIMIT and _weaker_than_recent(level, strength)
	_recent.append(Vector3(_now, level, strength))
	if limited:
		return false
	if is_shaking() and level < _shake_level:
		return false  # a more important shake is running
	if is_shaking() and level == _shake_level and current_power() > strength:
		return false  # the same level: the stronger one stays
	_shake_level = level
	shakes_started += 1
	_shake_left = seconds
	_shake_power = strength
	if camera != null:
		camera.shake(strength, seconds, true)
	return true


## Natural 20 slow motion starts (D-033): it is the top big effect — a running shake stops,
## nothing else big starts until end_natural_20().
func begin_natural_20() -> void:
	_natural_20 = true
	stop_shake()


func end_natural_20() -> void:
	_natural_20 = false


func is_natural_20() -> bool:
	return _natural_20


func is_shaking() -> bool:
	return _shake_level >= 0 and _camera_shaking()


## A big effect runs now: the natural 20 slow motion or a shake.
func is_big_effect_running() -> bool:
	return _natural_20 or is_shaking()


## Level of the big effect running now, −1 when none.
func big_effect_level() -> int:
	if _natural_20:
		return Level.MAJOR
	return _shake_level if is_shaking() else -1


func current_power() -> float:
	if camera != null:
		return camera.current_power()
	return _shake_power if _shake_left > 0.0 else 0.0


func _camera_shaking() -> bool:
	return camera.is_shaking() if camera != null else _shake_left > 0.0


## True when some shake asked for in the window is stronger: a higher level, or the same level
## and more px.
func _weaker_than_recent(level: int, strength: float) -> bool:
	for entry: Vector3 in _recent:
		if int(entry.y) > level or (int(entry.y) == level and entry.z > strength):
			return true
	return false
