class_name Hud
extends CanvasLayer
## Battle HUD (T-003): title and hints (T-001), hero health, run timer m:ss,
## game over panel with survived time and «Play again». All texts through tr().
## T-005: experience bar, «Lv. N» and the level-up panel (LevelUpPanel).
## T-006: manual spell buttons with slots (CastBar), cast die mode notice for 2 s (F2),
## white screen flash on a natural 20.
## T-008: plaque «An ogre approaches!» (UI_ELITE_INCOMING) for elite_seconds when the elite comes.
## T-009: DM Roll plaque at the top centre (DmRollBanner; the main scene binds it to the DmRoll).

signal play_again_pressed

## Seconds the dice mode notice stays (T-006: 2 s).
@export var dice_mode_seconds: float = 2.0
## Seconds the elite plaque stays (T-008: 2 s).
@export var elite_seconds: float = 2.0
## White flash of a natural 20: start alpha and fade time (prototype.md §8).
@export var flash_alpha: float = 0.8
@export var flash_seconds: float = 0.3

var _health: int = 0
var _max_health: int = 0
var _survived_seconds: float = 0.0
var _level: int = 1
var _dice_mode: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY
var _dice_mode_left: float = 0.0
var _flash_left: float = 0.0
var _elite_left: float = 0.0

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
@onready var cast_bar: CastBar = %CastBar
@onready var _dice_mode_label: Label = %DiceModeLabel
@onready var _flash: ColorRect = %Flash
@onready var _elite_label: Label = %EliteLabel
@onready var dm_roll_banner: DmRollBanner = %DmRollBanner


func _ready() -> void:
	_game_over.visible = false
	_play_again_button.pressed.connect(play_again_pressed.emit)
	set_time(0.0)
	_update_texts()


func _process(delta: float) -> void:
	advance(delta)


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


## Shows «Cast die: only up» / «both ways» for dice_mode_seconds (F2, T-006).
func show_dice_mode(mode: ManualCaster.DiceMode) -> void:
	_dice_mode = mode
	_dice_mode_left = dice_mode_seconds
	_dice_mode_label.text = dice_mode_text()
	_elite_label.text = tr("UI_ELITE_INCOMING")
	_dice_mode_label.visible = true


func dice_mode_text() -> String:
	return tr("UI_DICE_MODE_CHANGED") % tr(ManualCaster.dice_mode_key(_dice_mode))


func is_dice_mode_shown() -> bool:
	return _dice_mode_label.visible


## Shows «An ogre approaches!» for elite_seconds (T-008).
func show_elite_incoming() -> void:
	_elite_left = elite_seconds
	_elite_label.text = tr("UI_ELITE_INCOMING")
	_elite_label.visible = true


func is_elite_incoming_shown() -> bool:
	return _elite_label.visible


## White screen flash (natural 20 on a cast, prototype.md §8).
func flash() -> void:
	_flash_left = flash_seconds
	_flash.color = Color(1.0, 1.0, 1.0, flash_alpha)
	_flash.visible = true


func is_flashing() -> bool:
	return _flash.visible


## Ticks the notice and the flash (scaled time: the flash holds during the hit-stop).
func advance(delta: float) -> void:
	if _dice_mode_left > 0.0:
		_dice_mode_left -= delta
		if _dice_mode_left <= 0.0:
			_dice_mode_label.visible = false
	if _elite_left > 0.0:
		_elite_left -= delta
		if _elite_left <= 0.0:
			_elite_label.visible = false
	if _flash_left > 0.0:
		_flash_left -= delta
		_flash.color.a = flash_alpha * clampf(_flash_left / flash_seconds, 0.0, 1.0)
		if _flash_left <= 0.0:
			_flash.visible = false


func hp_text() -> String:
	return tr("UI_HP") % [_health, _max_health]


func _update_texts() -> void:
	_title_label.text = tr("GAME_TITLE")
	_hint_label.text = tr("UI_HINT_MOVE") + "\n" + tr("UI_HINT_LANGUAGE") + "\n" + tr("UI_HINT_DICE_MODE")
	_hp_label.text = hp_text()
	_level_label.text = level_text()
	_game_over_label.text = tr("UI_GAME_OVER")
	_survived_label.text = tr("UI_TIME_SURVIVED") % format_time(_survived_seconds)
	_play_again_button.text = tr("UI_PLAY_AGAIN")
	_play_again_hint.text = tr("UI_HINT_PLAY_AGAIN")
	_dice_mode_label.text = dice_mode_text()
