class_name Ogre
extends Enemy
## Ogre, the elite (T-008, prototype.md §6): walks to the hero like others, and once per
## charge_interval charges: for warning_seconds it stands and shows a red line towards the hero
## (the warning), then rushes along that line at charge_speed for charge_seconds; the line does
## not follow the hero, so a moving hero can step aside. A charge hits the hero once for the
## damage column (6). While charging it passes through other enemies (mask: hero only).
## T-015: the warning is a ThreatWarning lane as wide as the ogre (red fill, red edge, dark
## contour), drawn above the hero's spell effects so it reads on any background.

enum State { CHASE, WARNING, CHARGE }

## One charge per this many seconds, warning and rush included (T-008: 6 s).
@export var charge_interval: float = 6.0
## Red line before the rush, s (T-008: 1 s).
@export var warning_seconds: float = 1.0
## Rush speed, px/s, and time, s (T-008: 600 px/s for 0.5 s → 300 px).
@export var charge_speed: float = 600.0
@export var charge_seconds: float = 0.5
@export var warning_color: Color = Color(1.0, 0.15, 0.1, 0.85)

var state: State = State.CHASE
## Unit direction of the current warning / rush (locked when the warning starts).
var charge_direction: Vector2 = Vector2.RIGHT

var _state_left: float = 0.0
var _charge_hit: bool = false
var _chase_mask: int = 0
var _warning: ThreatWarning = null


func _ready() -> void:
	_chase_mask = collision_mask
	_state_left = chase_seconds()
	_warning = ThreatWarning.new()
	_warning.name = "Warning"
	_warning.edge_color = warning_color
	add_child(_warning)


## The warning lane (T-015; tests and screenshots).
func warning() -> ThreatWarning:
	return _warning


## Rush length, px (600 × 0.5 = 300).
func charge_length() -> float:
	return charge_speed * charge_seconds


## Walking time between charges, s (6 − 1 − 0.5 = 4.5).
func chase_seconds() -> float:
	return maxf(charge_interval - warning_seconds - charge_seconds, 0.0)


func move(delta: float) -> void:
	match state:
		State.CHASE:
			super.move(delta)
			_state_left -= delta
			if _state_left <= TIME_EPSILON:
				start_warning()
		State.WARNING:
			velocity = Vector2.ZERO
			_state_left -= delta
			if _state_left <= TIME_EPSILON:
				start_charge()
		State.CHARGE:
			velocity = charge_direction * charge_speed
			move_and_slide()
			if not _charge_hit and is_touching(target):
				_charge_hit = true
				_contact_cooldown = CONTACT_INTERVAL  # no second contact hit right away
				target.take_damage(damage_min, enemy_id)
			_state_left -= delta
			if _state_left <= TIME_EPSILON:
				end_charge()


## Locks the direction towards the hero and shows the red line for warning_seconds.
func start_warning() -> void:
	state = State.WARNING
	_state_left = warning_seconds
	if is_instance_valid(target) and not target.global_position.is_equal_approx(global_position):
		charge_direction = (target.global_position - global_position).normalized()
	if _warning != null:
		_warning.show_lane(charge_direction, radius, charge_length(), radius)
	queue_redraw()


func start_charge() -> void:
	state = State.CHARGE
	_state_left = charge_seconds
	_charge_hit = false
	collision_mask = 1  # only the hero: the rush goes through the crowd
	if _warning != null:
		_warning.visible = false
	queue_redraw()


func end_charge() -> void:
	state = State.CHASE
	_state_left = chase_seconds()
	collision_mask = _chase_mask
	queue_redraw()


func is_warning() -> bool:
	return state == State.WARNING


func is_charging() -> bool:
	return state == State.CHARGE
