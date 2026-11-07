class_name ItemPanel
extends Control
## Ogre chest screen (T-016, D-039, prototype.md §4a), the game paused (process_mode ALWAYS).
## 1) Identification: a big d20 spins for spin_seconds (as the DM Roll plaque), then shows the face,
##    the line «d20 N + INT M = T vs DC 10» and the result — gold on a natural 20.
## 2) After result_seconds — the choice of 1 from 2 as on the subclass screen: two cards with the
##    item icon, name, one phrase about its role and the charges it comes with (half — rounded up).
##    A card is chosen with the mouse or the keys 1 / 2 (cast_1, cast_2).
##    On a natural 20 both cards are received: any card (or 1 / 2) takes both.
## Texts are rebuilt when the language changes. The spinning faces are a fixed cycle (CastDie),
## not Dice: looks must not change the run's rolls.

## The hero takes these items (one, or both on a natural 20).
signal items_chosen(ids: PackedStringArray)

enum Phase { CLOSED, ROLL, RESULT, CHOICE }

const KEY_ACTIONS: Array[StringName] = [&"cast_1", &"cast_2"]
const RESULT_KEYS: Dictionary[int, String] = {
	ItemChest.Identify.HALF: "UI_IDENTIFY_HALF",
	ItemChest.Identify.FULL: "UI_IDENTIFY_FULL",
	ItemChest.Identify.BOTH: "UI_IDENTIFY_BOTH",
}

## Seconds the die spins, then the result stays result_seconds before the cards (стартовое).
@export var spin_seconds: float = 0.8
@export var result_seconds: float = 0.9
@export var card_size: Vector2 = Vector2(580.0, 480.0)
@export var icon_size: float = 110.0
@export var die_area: float = 190.0
@export var die_size: float = 70.0
@export var die_font_size: int = 64
@export var title_font_size: int = 56
@export var line_font_size: int = 32
@export var name_font_size: int = 40
@export var text_font_size: int = 28
@export var hint_font_size: int = 24
@export var gold_color: Color = Color(1.0, 0.8, 0.15)

var phase: Phase = Phase.CLOSED
var face: int = 0
var modifier: int = 0
var dc: int = 10
var result: ItemChest.Identify = ItemChest.Identify.FULL

var _ids: PackedStringArray = []
var _left: float = 0.0
var _title: Label = null
var _roll_line: Label = null
var _result_line: Label = null
var _row: HBoxContainer = null
var _hint: Label = null
var _die: CastDie = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override("separation", 14)
	list.custom_minimum_size = Vector2(card_size.x * 2.0 + 48.0, 0.0)  # wrapped lines keep their width
	center.add_child(list)
	_title = _label(title_font_size, Color.WHITE)
	list.add_child(_title)
	var die_box: Control = Control.new()
	die_box.custom_minimum_size = Vector2(die_area, die_area)
	die_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	die_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(die_box)
	_die = CastDie.new()
	_die.size = die_size
	_die.font_size = die_font_size
	_die.nat20_size = die_size * 1.4
	_die.nat20_font_size = roundi(die_font_size * 1.3)
	_die.hold_seconds = 3600.0  # stays until the panel closes
	_die.position = Vector2(die_area, die_area) / 2.0
	die_box.add_child(_die)
	_roll_line = _label(line_font_size, Color(1.0, 1.0, 1.0, 0.85))
	list.add_child(_roll_line)
	_result_line = _label(line_font_size, Color.WHITE)
	list.add_child(_result_line)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 48)
	list.add_child(_row)
	_hint = _label(hint_font_size, Color(1.0, 1.0, 1.0, 0.8))
	list.add_child(_hint)
	visible = false


func _process(delta: float) -> void:
	advance(delta)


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


## Opens the chest screen: the d20 face, the INT modifier, the DC, the result and the item ids
## (cards in this order).
func open(roll_face: int, int_modifier: int, roll_dc: int, roll_result: ItemChest.Identify,
		ids: PackedStringArray) -> void:
	face = roll_face
	modifier = int_modifier
	dc = roll_dc
	result = roll_result
	_ids = ids
	phase = Phase.ROLL
	_left = spin_seconds
	visible = true
	_die.start()
	_rebuild()


func is_open() -> bool:
	return visible


func card_count() -> int:
	return _row.get_child_count() if phase == Phase.CHOICE else 0


## Ticks the spin and the result hold (real time: the tree is paused).
func advance(delta: float) -> void:
	if not visible or phase == Phase.CHOICE:
		return
	_left -= delta
	if _left > 0.0:
		return
	if phase == Phase.ROLL:
		reveal()
	elif phase == Phase.RESULT:
		show_choice()


## Shows the face and the result now.
func reveal() -> void:
	if phase != Phase.ROLL:
		return
	phase = Phase.RESULT
	_left = result_seconds
	_die.reveal(face, Dice.is_nat20(face), false)
	_rebuild()


## Shows the cards now (also skips the spin: the bot and tests).
func show_choice() -> void:
	if phase == Phase.CLOSED:
		return
	if phase == Phase.ROLL:
		reveal()
	phase = Phase.CHOICE
	_rebuild()


## Picks card 0..1 (on a natural 20 any card takes both). Ignored before the cards show.
func choose(index: int) -> void:
	if phase != Phase.CHOICE or index < 0 or index >= _ids.size():
		return
	var chosen: PackedStringArray = _ids.duplicate() if result == ItemChest.Identify.BOTH else PackedStringArray([_ids[index]])
	phase = Phase.CLOSED
	visible = false
	items_chosen.emit(chosen)


## Charges an item comes with for this result (half rounded up on HALF).
func charges_for(id: String) -> int:
	var maximum: int = HeroItems.max_charges(id)
	return HeroItems.half_charges(maximum) if result == ItemChest.Identify.HALF else maximum


## «d20 6 + INT 4 = 10 vs DC 10».
func roll_text() -> String:
	return tr("UI_IDENTIFY_ROLL") % [face, modifier, face + modifier, dc]


func result_text() -> String:
	return tr(RESULT_KEYS[result])


## Texts on screen (tests): title, roll line, result line, then name and phrase of each card, hint.
func texts() -> PackedStringArray:
	var shown: PackedStringArray = [_title.text, _roll_line.text, _result_line.text]
	if phase == Phase.CHOICE:
		for id: String in _ids:
			shown.append(tr("ITEM_%s_NAME" % id.to_upper()))
			shown.append(tr("ITEM_%s_DESC" % id.to_upper()))
	shown.append(_hint.text)
	return shown


func _rebuild() -> void:
	_title.text = tr("UI_IDENTIFY_TITLE")
	var revealed: bool = phase == Phase.RESULT or phase == Phase.CHOICE
	_roll_line.text = roll_text() if revealed else ""
	_result_line.text = result_text() if revealed else ""
	var gold: bool = result == ItemChest.Identify.BOTH
	_result_line.add_theme_color_override("font_color", gold_color if gold and revealed else Color.WHITE)
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_hint.text = ""
	if phase != Phase.CHOICE:
		return
	for i: int in _ids.size():
		_row.add_child(_make_card(i))
	_hint.text = hint_text()


## Hint under the cards (T-022: the scroll screen has its own).
func hint_text() -> String:
	return tr("UI_ITEM_BOTH_HINT" if result == ItemChest.Identify.BOTH else "UI_ITEM_HINT")


func _make_card(index: int) -> Button:
	var id: String = _ids[index]
	var button: Button = Button.new()
	button.custom_minimum_size = card_size
	button.focus_mode = Control.FOCUS_NONE
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.pressed.connect(choose.bind(index))
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	button.add_child(margin)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 14)
	margin.add_child(list)
	list.add_child(_label(text_font_size, Color(1, 1, 1, 0.6), "%d" % (index + 1)))
	var icon: ItemIcon = ItemIcon.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.set_item(id)
	list.add_child(icon)
	var color: Color = ItemIcon.COLORS.get(id, Color.WHITE)
	list.add_child(_label(name_font_size, color, tr("ITEM_%s_NAME" % id.to_upper())))
	list.add_child(_label(text_font_size, Color.WHITE, tr("ITEM_%s_DESC" % id.to_upper())))
	var charges: String = tr("UI_ITEM_CHARGES") % [charges_for(id), HeroItems.max_charges(id)]
	list.add_child(_label(text_font_size, Color(1, 1, 1, 0.75), charges))
	return button


func _label(font_size: int, color: Color, text: String = "") -> Label:
	var label: Label = Label.new()
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
