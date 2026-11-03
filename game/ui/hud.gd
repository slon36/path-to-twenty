class_name Hud
extends CanvasLayer
## Battle HUD (T-003): title and hints (T-001), hero health, run timer m:ss,
## game over panel with survived time and «Play again». All texts through tr().
## T-005: experience bar, «Lv. N» and the level-up panel (LevelUpPanel).

signal play_again_pressed

var _health: int = 0
var _max_health: int = 0
var _survived_seconds: float = 0.0
var _level: int = 1

@onready var _title_label: Label = %TitleLabel
@onready var _hint_label: Label = %HintLabel
@onready var _hp_label: Label = %HpLabel
@onready var _time_label: Label = %TimeLabel
@onready var _game_over: Control = %GameOver
@onready var _game_over_label: Label = %GameOverLabel
@onready var _survived_label: Label = %SurvivedLabel
@onready var _play_again_button: Button = %PlayAgainButton
@onready var _play_again_hint: Label = %PlayAgainHint
@onready var _xp_bar: ProgressBar = %XpBar
@onready var _level_label: Label = %LevelLabel
@onready var level_up_panel: LevelUpPanel = %LevelUpPanel


func _ready() -> void:
	_game_over.visible = false
	_play_again_button.pressed.connect(play_again_pressed.emit)
	set_time(0.0)
	_update_texts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_texts()


## Run time as m:ss: 65.7 → "1:05".
static func format_time(seconds: float) -> String:
	var total: int = maxi(floori(seconds), 0)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


func set_health(current: int, maximum: int) -> void:
	_health = current
	_max_health = maximum
	_hp_label.text = hp_text()


## Experience bar (progress 0..1 inside the level) and «Lv. N».
func set_experience(_total: int, level: int, progress: float) -> void:
	_level = level
	_xp_bar.value = progress
	_level_label.text = level_text()


func xp_progress() -> float:
	return _xp_bar.value


func level_text() -> String:
	return tr("UI_LEVEL") % _level


func set_time(seconds: float) -> void:
	_time_label.text = format_time(seconds)


## Shows the game over panel with the survived time.
func show_game_over(survived_seconds: float) -> void:
	_survived_seconds = survived_seconds
	_game_over.visible = true
	_update_texts()


func is_game_over_shown() -> bool:
	return _game_over.visible


func hp_text() -> String:
	return tr("UI_HP") % [_health, _max_health]


func _update_texts() -> void:
	_title_label.text = tr("GAME_TITLE")
	_hint_label.text = tr("UI_HINT_MOVE") + "\n" + tr("UI_HINT_LANGUAGE")
	_hp_label.text = hp_text()
	_level_label.text = level_text()
	_game_over_label.text = tr("UI_GAME_OVER")
	_survived_label.text = tr("UI_TIME_SURVIVED") % format_time(_survived_seconds)
	_play_again_button.text = tr("UI_PLAY_AGAIN")
	_play_again_hint.text = tr("UI_HINT_PLAY_AGAIN")
