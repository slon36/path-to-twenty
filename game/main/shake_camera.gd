class_name ShakeCamera
extends Camera2D
## Hero camera with a short shake (T-006: natural 20 on a cast, prototype.md §8).
## The shake is a fixed wobble that fades out, not Dice: looks must not change the run's rolls
## (conventions.md §4).

## Shake strength, px, and time, s (looks; T-011 may tune).
@export var shake_strength: float = 18.0
@export var shake_seconds: float = 0.35
## Wobble speed, radians per second.
@export var shake_speed: float = 70.0

var _left: float = 0.0
var _age: float = 0.0


func _process(delta: float) -> void:
	advance(delta)


func shake() -> void:
	_left = shake_seconds
	_age = 0.0


func is_shaking() -> bool:
	return _left > 0.0


func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	_age += delta
	var power: float = shake_strength * (_left / shake_seconds)
	offset = Vector2(sin(_age * shake_speed), cos(_age * shake_speed * 0.83)) * power
	if _left == 0.0:
		offset = Vector2.ZERO
