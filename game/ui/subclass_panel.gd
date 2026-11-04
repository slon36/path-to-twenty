class_name SubclassPanel
extends Control
## Subclass choice on level 3 (T-013, D-034): pause screen with two big cards — Ruin and Fate,
## each with its icon, name and one phrase (SUBCLASS_<ID>_NAME / _DESC). A card is chosen with
## the mouse or the keys 1 / 2 (actions cast_1, cast_2). Shown before the usual cards of level 3.
## Works while the tree is paused (process_mode ALWAYS). Texts are rebuilt when the language changes.

signal subclass_chosen(id: String)

const KEY_ACTIONS: Array[StringName] = [&"cast_1", &"cast_2"]

@export var card_size: Vector2 = Vector2(600.0, 440.0)
@export var icon_size: float = 120.0
@export var title_font_size: int = 56
@export var name_font_size: int = 48
@export var text_font_size: int = 28
@export var hint_font_size: int = 24

var _level: int = 0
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


## Shows the choice of a level between subclass ids (cards in this order).
func open(level: int, ids: PackedStringArray) -> void:
	_level = level
	_ids = ids
	visible = true
	_rebuild()


func is_open() -> bool:
	return visible


func card_count() -> int:
	return _ids.size()


## Picks card 0..1. Ignored when closed or the index has no card.
func choose(index: int) -> void:
	if not visible or index < 0 or index >= _ids.size():
		return
	visible = false
	subclass_chosen.emit(_ids[index])


## Texts on screen: title, then name and phrase of each card (for tests).
func texts() -> PackedStringArray:
	var result: PackedStringArray = [_title.text]
	for id: String in _ids:
		result.append(tr("SUBCLASS_%s_NAME" % id.to_upper()))
		result.append(tr("SUBCLASS_%s_DESC" % id.to_upper()))
	result.append(_hint.text)
	return result


func _rebuild() -> void:
	_title.text = tr("UI_SUBCLASS_TITLE") % _level
	_hint.text = tr("UI_SUBCLASS_HINT")
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for i: int in _ids.size():
		_row.add_child(_make_card(i))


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
		margin.add_theme_constant_override("margin_" + side, 28)
	button.add_child(margin)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 18)
	margin.add_child(list)
	list.add_child(_label(text_font_size, Color(1, 1, 1, 0.6), "%d" % (index + 1)))
	var icon: SubclassBadge = SubclassBadge.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.set_subclass(id)
	list.add_child(icon)
	var color: Color = SubclassBadge.COLORS.get(id, Color.WHITE)
	list.add_child(_label(name_font_size, color, tr("SUBCLASS_%s_NAME" % id.to_upper())))
	list.add_child(_label(text_font_size, Color.WHITE, tr("SUBCLASS_%s_DESC" % id.to_upper())))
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
