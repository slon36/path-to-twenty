extends Node2D
## Entry point (T-001): hero in the center, camera follows, grid background,
## title and hints; toggle_language switches en/ru.

const LOCALES: PackedStringArray = ["en", "ru"]

@onready var _grid: Node2D = $Grid
@onready var _player: Player = $Player
@onready var _title_label: Label = %TitleLabel
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	_player.global_position = Vector2.ZERO
	_grid.set_center(_player.global_position)
	_update_texts()


func _process(_delta: float) -> void:
	_grid.set_center(_player.global_position)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_language"):
		toggle_language()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_texts()


## Switches between English and Russian.
func toggle_language() -> void:
	var is_russian: bool = TranslationServer.get_locale().begins_with("ru")
	TranslationServer.set_locale(LOCALES[0] if is_russian else LOCALES[1])


func _update_texts() -> void:
	_title_label.text = tr("GAME_TITLE")
	_hint_label.text = tr("UI_HINT_MOVE") + "\n" + tr("UI_HINT_LANGUAGE")
