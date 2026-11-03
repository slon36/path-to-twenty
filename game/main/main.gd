extends Node2D
## Entry point: hero in the center, camera follows, grid background (T-001).
## Run (T-003): new Dice seed, spawner, hero health in the HUD, game over and «Play again».
## toggle_language switches en/ru.

const LOCALES: PackedStringArray = ["en", "ru"]

## Seed of this run's Dice (from the system time).
var run_seed: int = 0

var _game_over: bool = false
var _restarting: bool = false

@onready var _grid: Node2D = $Grid
@onready var _player: Player = $Player
@onready var _spawner: Spawner = $Spawner
@onready var _hud: Hud = $Hud


func _ready() -> void:
	run_seed = new_run_seed()
	Dice.set_seed(run_seed)
	_player.global_position = Vector2.ZERO
	_grid.set_center(_player.global_position)
	_spawner.target = _player
	_player.health_changed.connect(_hud.set_health)
	_player.died.connect(_on_player_died)
	_hud.play_again_pressed.connect(play_again)
	_player.reset_health()
	_hud.set_time(_spawner.run_time)


func _process(_delta: float) -> void:
	_grid.set_center(_player.global_position)
	_hud.set_time(_spawner.run_time)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_language"):
		toggle_language()
		get_viewport().set_input_as_handled()
	elif _game_over and event.is_action_pressed(&"play_again"):
		get_viewport().set_input_as_handled()
		play_again()


## Seed from the system time, milliseconds (T-003: new seed every run).
static func new_run_seed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


## Switches between English and Russian.
func toggle_language() -> void:
	var is_russian: bool = TranslationServer.get_locale().begins_with("ru")
	TranslationServer.set_locale(LOCALES[0] if is_russian else LOCALES[1])


func is_game_over() -> bool:
	return _game_over


## Starts a new run: reloads the main scene (new seed, full health, timer 0:00).
func play_again() -> void:
	if _restarting:
		return
	_restarting = true
	get_tree().reload_current_scene()


func _on_player_died() -> void:
	_game_over = true
	_spawner.stop()
	_hud.show_game_over(_spawner.run_time)
