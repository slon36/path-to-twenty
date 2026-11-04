class_name ShakeCamera
extends Camera2D
## Hero camera with a short shake (T-006: natural 20 on a cast, prototype.md §8;
## T-007: Fireball explosion — stronger than the natural 20 shake).
## The shake is a fixed wobble that fades out, not Dice: looks must not change the run's rolls
## (conventions.md §4).
## T-015: the main scene asks for shakes through FeelDirector (levels, F6, limiter); the director
## passes force = true, because it has already decided which shake wins.

## Shake strength, px, and time, s (looks; T-011 may tune).
@export var shake_strength: float = 18.0
@export var shake_seconds: float = 0.35
## Wobble speed, radians per second.
@export var shake_speed: float = 70.0

var _left: float = 0.0
## Strength and length of the shake in progress.
var _strength: float = 0.0
var _seconds: float = 0.0
var _age: float = 0.0


func _process(delta: float) -> void:
	advance(delta)


## Starts a shake; strength / seconds below 0 mean the defaults. A weaker shake does not cut
## a stronger one that is still running (Fireball with a natural 20, T-007) unless force.
func shake(strength: float = -1.0, seconds: float = -1.0, force: bool = false) -> void:
	var new_strength: float = shake_strength if strength < 0.0 else strength
	var new_seconds: float = shake_seconds if seconds < 0.0 else seconds
	if not force and is_shaking() and current_power() > new_strength:
		return
	_strength = new_strength
	_seconds = new_seconds
	_left = new_seconds
	_age = 0.0


## Stops the shake at once (F6, the natural 20 slow motion, T-015).
func stop() -> void:
	_left = 0.0
	offset = Vector2.ZERO


## Shake offset size now, px.
func current_power() -> float:
	return _strength * (_left / _seconds) if _left > 0.0 and _seconds > 0.0 else 0.0


func is_shaking() -> bool:
	return _left > 0.0


func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	_age += delta
	var power: float = current_power()
	offset = Vector2(sin(_age * shake_speed), cos(_age * shake_speed * 0.83)) * power
	if _left == 0.0:
		offset = Vector2.ZERO
