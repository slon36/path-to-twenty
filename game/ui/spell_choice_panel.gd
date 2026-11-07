class_name SpellChoicePanel
extends Control
## Spell choice when a manual button opens (T-018, D-040, prototype.md §4b «Книга заклинаний»):
## a pause screen like the subclass choice — two big cards, each with the spell name (in the
## colour of its damage type) and one phrase of its role (SPELL_<ID>_NAME / SPELL_<ID>_ROLE).
## Level 1 — button 1, level 5 — button 3 (T-018 had two cards each; T-019 — below).
## A card is chosen with the mouse or the number keys (actions cast_1, …). Works while the tree
## is paused (process_mode ALWAYS). Texts are rebuilt when the language changes.
## T-019 (D-041): three cards for button 1 (Chromatic Orb / Ice Knife / Grease), four for button 3
## (Fireball / Lightning Bolt / Ice Storm / Vitriolic Sphere): keys 1–4 (cast_1..cast_3, use_item —
## key 4 is free while the items are off, D-040); cards shrink to fit the screen. The Chromatic Orb card
## has 4 element icons (ManualCaster.ORB_ELEMENTS, fire by default): a click or ← / → picks one;
## element() is the pick, read by the main scene when the card is chosen.

signal spell_chosen(button: int, spell_id: String)
## The Chromatic Orb element picked on the card changed (T-019).
signal element_changed(element: String)

const KEY_ACTIONS: Array[StringName] = [&"cast_1", &"cast_2", &"cast_3", &"use_item"]
const ORB_ID: String = "chromatic_orb"
## Name colour by damage type (looks).
const TYPE_COLORS: Dictionary[String, Color] = {
	"thunder": Color(0.7, 0.8, 1.0),
	"fire": Color(1.0, 0.6, 0.2),
	"lightning": Color(0.75, 0.9, 1.0),
	"cold": Color(0.6, 0.88, 1.0),
	"acid": Color(0.55, 0.95, 0.25),
	"piercing": Color(0.6, 0.88, 1.0),
	"bludgeoning": Color(0.6, 0.88, 1.0),
}
## Look type of a card name when its damage type is not the point (T-019: Grease has none).
const NAME_TYPES: Dictionary[String, String] = {"grease": "grease", "ice_knife": "cold", "ice_storm": "cold"}
const GREASE_COLOR: Color = Color(0.95, 0.85, 0.45)

@export var card_size: Vector2 = Vector2(600.0, 360.0)
## Width the row of cards may take at most, px (T-019: four cards fit in 1920).
@export var row_width: float = 1800.0
@export var row_gap: float = 48.0
@export var element_icon_size: Vector2 = Vector2(84.0, 56.0)
@export var element_font_size: int = 20
@export var title_font_size: int = 56
@export var name_font_size: int = 48
@export var text_font_size: int = 28
@export var hint_font_size: int = 24

var _level: int = 0
var _button: int = 0
var _ids: PackedStringArray = []
var _element: String = ManualCaster.ORB_ELEMENTS[0]
var _element_buttons: Array[Button] = []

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
	if _ids.has(ORB_ID):
		for step: int in [-1, 1]:
			if event.is_action_pressed(&"move_left" if step < 0 else &"move_right"):
				get_viewport().set_input_as_handled()
				step_element(step)
				return


## Shows the choice for a button (0..2) on a level between spell ids (cards in this order).
func open(level: int, button: int, ids: PackedStringArray) -> void:
	_level = level
	_button = button
	_ids = ids
	_element = ManualCaster.ORB_ELEMENTS[0]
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


## Chromatic Orb element picked on its card (T-019; fire until another icon is picked).
func element() -> String:
	return _element


## Picks an element of the Chromatic Orb card. Returns false for an unknown element.
func set_element(element_id: String) -> bool:
	if not ManualCaster.ORB_ELEMENTS.has(element_id):
		return false
	_element = element_id
	_refresh_elements()
	element_changed.emit(_element)
	return true


## ← / →: the previous / next element, round.
func step_element(step: int) -> void:
	set_element(element_after(_element, step))


## Element icons shown now (T-019 tests): their element ids in order; empty without the orb card.
func element_icons() -> PackedStringArray:
	var result: PackedStringArray = []
	for icon: Button in _element_buttons:
		if is_instance_valid(icon):
			result.append(str(icon.get_meta(&"element")))
	return result


## Picks card 0..3. Ignored when closed or the index has no card.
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
	for element_id: String in element_icons():
		result.append(tr("ELEMENT_%s_NAME" % element_id.to_upper()))
	result.append(_hint.text)
	return result


func _rebuild() -> void:
	_title.text = tr("UI_SPELL_CHOICE_TITLE") % [_level, _button + 1]
	_hint.text = tr("UI_SPELL_CHOICE_HINT") % _ids.size()
	if _ids.has(ORB_ID):
		_hint.text += "  ·  " + tr("UI_SPELL_CHOICE_ELEMENT_HINT")
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_element_buttons.clear()
	for i: int in _ids.size():
		_row.add_child(_make_card(i))
	_refresh_elements()


func _make_card(index: int) -> Button:
	var id: String = _ids[index]
	var card: Button = Button.new()
	var count: int = maxi(_ids.size(), 1)
	var width: float = minf(card_size.x, (row_width - row_gap * (count - 1)) / count)
	card.custom_minimum_size = Vector2(width, card_size.y)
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
	var damage_type: String = NAME_TYPES.get(id, str(Data.spells.get(id, {}).get("damage_type", "")))
	var color: Color = GREASE_COLOR if damage_type == "grease" else TYPE_COLORS.get(damage_type, Color.WHITE)
	list.add_child(_label(name_font_size, color, tr("SPELL_%s_NAME" % id.to_upper())))
	list.add_child(_label(text_font_size, Color.WHITE, tr("SPELL_%s_ROLE" % id.to_upper())))
	if id == ORB_ID:
		list.add_child(_make_elements())
	return card


## The 4 element icons of the Chromatic Orb card (T-019): a click picks one (the card is not chosen).
func _make_elements() -> HBoxContainer:
	return make_element_row(element_icon_size, element_font_size, set_element, _element_buttons)


## The picked element icon is bright and framed, the others dim.
func _refresh_elements() -> void:
	paint_element_icons(_element_buttons, _element)


## A row of the 4 Chromatic Orb element icons (T-019; T-023: also on the scroll card). on_pick gets the
## element id of a clicked icon; the icons are appended to icons.
static func make_element_row(icon_size: Vector2, font_size: int, on_pick: Callable, icons: Array[Button]) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for element_id: String in ManualCaster.ORB_ELEMENTS:
		var icon: Button = Button.new()
		icon.custom_minimum_size = icon_size
		icon.focus_mode = Control.FOCUS_NONE
		icon.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		icon.text = TranslationServer.translate("ELEMENT_%s_NAME" % element_id.to_upper())
		icon.add_theme_font_size_override("font_size", font_size)
		icon.add_theme_color_override("font_color", TYPE_COLORS.get(element_id, Color.WHITE))
		icon.set_meta(&"element", element_id)
		icon.pressed.connect(on_pick.bind(element_id))
		row.add_child(icon)
		icons.append(icon)
	return row


## The picked element icon is bright and framed, the others dim.
static func paint_element_icons(icons: Array[Button], picked_id: String) -> void:
	for icon: Button in icons:
		if not is_instance_valid(icon):
			continue
		var picked: bool = str(icon.get_meta(&"element")) == picked_id
		icon.modulate.a = 1.0 if picked else 0.45
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.1, 0.12, 0.9)
		box.set_border_width_all(3 if picked else 1)
		box.border_color = TYPE_COLORS.get(str(icon.get_meta(&"element")), Color.WHITE)
		box.set_corner_radius_all(6)
		for state: String in ["normal", "hover", "pressed"]:
			icon.add_theme_stylebox_override(state, box)


## Element after a step of ← (−1) / → (+1) from `from`, round (T-019).
static func element_after(from: String, step: int) -> String:
	var elements: PackedStringArray = ManualCaster.ORB_ELEMENTS
	return elements[posmod(elements.find(from) + step, elements.size())]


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
