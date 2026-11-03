extends Node2D
## Entry point: hero in the center, camera follows, grid background (T-001).
## Run (T-003): new Dice seed, spawner, hero health in the HUD, game over and «Play again».
## Auto spells (T-004): projectiles go to Attacks, damage numbers to Effects; F4 learns the next spell.
## toggle_language switches en/ru.

const LOCALES: PackedStringArray = ["en", "ru"]
const DAMAGE_NUMBER_SCRIPT: GDScript = preload("res://game/spells/damage_number.gd")
## Damage number appears this high above the enemy centre, px.
const DAMAGE_NUMBER_OFFSET: float = 20.0

## Seed of this run's Dice (from the system time).
var run_seed: int = 0

var _game_over: bool = false
var _restarting: bool = false

@onready var _grid: Node2D = $Grid
@onready var _player: Player = $Player
@onready var _spawner: Spawner = $Spawner
@onready var _attacks: Node2D = $Attacks
@onready var _effects: Node2D = $Effects
@onready var _hud: Hud = $Hud


func _ready() -> void:
	run_seed = new_run_seed()
	Dice.set_seed(run_seed)
	_player.global_position = Vector2.ZERO
	_grid.set_center(_player.global_position)
	_spawner.target = _player
	_spawner.enemy_spawned.connect(_on_enemy_spawned)
	_player.spell_caster.world = _attacks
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
	elif event.is_action_pressed(&"debug_learn_spell"):
		_player.spell_caster.learn_next_debug()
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


## Shows a damage number over a point (T-004).
func show_damage_number(at: Vector2, amount: int, is_crit: bool) -> DamageNumber:
	var number: DamageNumber = DAMAGE_NUMBER_SCRIPT.new() as DamageNumber
	number.position = at + Vector2(0.0, -DAMAGE_NUMBER_OFFSET)
	number.setup(amount, is_crit)
	_effects.add_child(number)
	return number


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.damaged.connect(_on_enemy_damaged)


func _on_enemy_damaged(enemy: Enemy, amount: int, is_crit: bool) -> void:
	show_damage_number(enemy.global_position, amount, is_crit)


func _on_player_died() -> void:
	_game_over = true
	_spawner.stop()
	_player.spell_caster.active = false
	_hud.show_game_over(_spawner.run_time)
