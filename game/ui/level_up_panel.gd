class_name LevelUpPanel
extends Control
## Level-up choice 1 of 3 (T-005): pause screen with up to three cards and the
## «Received: …» plaque of special rewards (levels 3, 4, 5). A card is chosen with the mouse
## or the keys 1 / 2 / 3 (actions cast_1…cast_3). Works while the tree is paused
## (process_mode ALWAYS). Texts — CardText, rebuilt when the language changes (L).

signal card_chosen(index: int)

const KEY_ACTIONS: Array[StringName] = [&"cast_1", &"cast_2", &"cast_3"]
@export var card_size: Vector2 = Vector2(460.0, 380.0)
@export var title_font_size: int = 34
@export var text_font_size: int = 24
@export var tag_color: Color = Color(1.0, 0.85, 0.35)

var _level: int = 0
var _cards: Array[Dictionary] = []
var _rewards: Array[Dictionary] = []
var _caster: SpellCaster = null

@onready var _title_label: Label = %LevelUpTitle
@onready var _hint_label: Label = %LevelUpHint
@onready var _reward_plaque: Control = %RewardPlaque
@onready var _reward_label: Label = %RewardLabel
@onready var _card_row: HBoxContainer = %CardRow


func _ready() -> void:
	visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for i: int in KEY_ACTIONS.size():
		if event.is_action_pressed(KEY_ACTIONS[i]):
			get_viewport().set_input_as_handled()
			choose(i)
			return


## Shows the cards of a level. caster gives the current numbers of the spells.
func open(level: int, cards: Array[Dictionary], rewards: Array[Dictionary], caster: SpellCaster) -> void:
	_level = level
	_cards = cards
	_rewards = rewards
	_caster = caster
	visible = true
	_rebuild()


func is_open() -> bool:
	return visible


func card_count() -> int:
	return _cards.size()


## Picks a card by index 0..2. Ignored when closed or the index has no card.
func choose(index: int) -> void:
	if not visible or index < 0 or index >= _cards.size():
		return
	visible = false
	card_chosen.emit(index)


## Text shown on the plaque (for tests and the bot log).
func reward_text() -> String:
	return _reward_label.text


## Texts of card i: {"title", "tag", "lines"} (for tests).
func card_texts(index: int) -> Dictionary:
	return CardText.describe(_cards[index], _caster)


func _rebuild() -> void:
	_title_label.text = tr("UI_LEVEL_UP_TITLE") % _level
	_hint_label.text = tr("UI_LEVEL_UP_HINT")
	var reward_lines: PackedStringArray = []
	for reward: Dictionary in _rewards:
		reward_lines.append(CardText.reward_line(reward))
	_reward_label.text = "\n".join(reward_lines)
	_reward_plaque.visible = not reward_lines.is_empty()
	for child: Node in _card_row.get_children():
		_card_row.remove_child(child)
		child.queue_free()
	for i: int in _cards.size():
		_card_row.add_child(_make_card(i))


func _make_card(index: int) -> Button:
	var texts: Dictionary = CardText.describe(_cards[index], _caster)
	var button: Button = Button.new()
	button.custom_minimum_size = card_size
	button.focus_mode = Control.FOCUS_NONE
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.pressed.connect(choose.bind(index))
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	button.add_child(margin)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 12)
	margin.add_child(list)
	list.add_child(_label("%d" % (index + 1), text_font_size, Color(1, 1, 1, 0.6)))
	list.add_child(_label(texts["title"], title_font_size, Color.WHITE))
	list.add_child(_label(texts["tag"], text_font_size, tag_color))
	for line: String in texts["lines"]:
		list.add_child(_label(line, text_font_size, Color.WHITE))
	return button


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
