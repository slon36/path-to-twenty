class_name SpellChoicePanel
extends Control
## Spell choice when a manual button opens (T-018, D-040, prototype.md §4b «Книга заклинаний»):
## a pause screen like the subclass choice — two big cards, each with the spell name (in the
## colour of its damage type) and one phrase of its role (SPELL_<ID>_NAME / SPELL_<ID>_ROLE).
## Level 1 — button 1: Thunderwave / Burning Hands; level 5 — button 3: Fireball / Lightning Bolt.
## A card is chosen with the mouse or the keys 1 / 2 (actions cast_1, cast_2). Works while the tree
## is paused (process_mode ALWAYS). Texts are rebuilt when the language changes.

signal spell_chosen(button: int, spell_id: String)

const KEY_ACTIONS: Array[StringName] = [&"cast_1", &"cast_2"]
## Name colour by damage type (looks).
const TYPE_COLORS: Dictionary[String, Color] = {
	"thunder": Color(0.7, 0.8, 1.0),
	"fire": Color(1.0, 0.6, 0.2),
	"lightning": Color(0.75, 0.9, 1.0),
}

@export var card_size: Vector2 = Vector2(600.0, 360.0)
@export var title_font_size: int = 56
@export var name_font_size: int = 48
@export var text_font_size: int = 28
@export var hint_font_size: int = 24

var _level: int = 0
var _button: int = 0
var _ids: PackedStringArray = []

var _title: Label = null
var _hint: Label = null
var _row: HBoxContainer = null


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
	list.add_theme_constant_override("separation", 32)
	center.add_child(list)
	_title = _label(title_font_size, Color.WHITE)
	list.add_child(_title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 48)
	list.add_child(_row)
	_hint = _label(hint_font_size, Color(1.0, 1.0, 1.0, 0.8))
	list.add_child(_hint)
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


## Shows the choice for a button (0..2) on a level between spell ids (cards in this order).
func open(level: int, button: int, ids: PackedStringArray) -> void:
	_level = level
	_button = button
	_ids = ids
	visible = true
	_rebuild()


func is_open() -> bool:
	return visible


func button() -> int:
	return _button


func card_count() -> int:
	return _ids.size()


func spell_ids() -> PackedStringArray:
	return _ids.duplicate()


## Picks card 0..1. Ignored when closed or the index has no card.
func choose(index: int) -> void:
	if not visible or index < 0 or index >= _ids.size():
		return
	visible = false
	spell_chosen.emit(_button, _ids[index])


## Texts on screen: title, then name and role of each card, then the hint (for tests).
func texts() -> PackedStringArray:
	var result: PackedStringArray = [_title.text]
	for id: String in _ids:
		result.append(tr("SPELL_%s_NAME" % id.to_upper()))
		result.append(tr("SPELL_%s_ROLE" % id.to_upper()))
	result.append(_hint.text)
	return result


func _rebuild() -> void:
	_title.text = tr("UI_SPELL_CHOICE_TITLE") % [_level, _button + 1]
	_hint.text = tr("UI_SPELL_CHOICE_HINT")
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for i: int in _ids.size():
		_row.add_child(_make_card(i))


func _make_card(index: int) -> Button:
	var id: String = _ids[index]
	var card: Button = Button.new()
	card.custom_minimum_size = card_size
	card.focus_mode = Control.FOCUS_NONE
	card.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	card.pressed.connect(choose.bind(index))
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	card.add_child(margin)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 18)
	margin.add_child(list)
	list.add_child(_label(text_font_size, Color(1, 1, 1, 0.6), "%d" % (index + 1)))
	var damage_type: String = str(Data.spells.get(id, {}).get("damage_type", ""))
	var color: Color = TYPE_COLORS.get(damage_type, Color.WHITE)
	list.add_child(_label(name_font_size, color, tr("SPELL_%s_NAME" % id.to_upper())))
	list.add_child(_label(text_font_size, Color.WHITE, tr("SPELL_%s_ROLE" % id.to_upper())))
	return card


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
