class_name ScrollPanel
extends ItemPanel
## Ogre chest with spell scrolls (T-022, D-040, prototype.md §4b), the game paused. The identification is
## the one of T-016 (ItemPanel: d20 + INT vs DC 10, the die spins, then the result), then up to two cards
## «Scroll: <spell>» with the button number, the spell's role phrase and «replaces the spell on button N».
## Result: 1–5 (HALF) — a random scroll of the two (drawn by the main scene; the other card is dimmed and
## any card or key takes the random one); 6–19 — the choice; 20 — the choice, all slots restored and the
## golden world (the main scene). Keys 1 / 2 or the mouse.
## T-023 (prototype.md §4b): the Chromatic Orb scroll card has the 4 element icons of the level 1 card —
## ← / → or a click picks one (fire by default); element() is the pick, read by the main scene.

## The hero takes this scroll: its button 0..2 and spell id.
signal scroll_chosen(button: int, spell_id: String)

const SCROLL_RESULT_KEYS: Dictionary[int, String] = {
	ItemChest.Identify.HALF: "UI_IDENTIFY_SCROLL_HALF",
	ItemChest.Identify.FULL: "UI_IDENTIFY_SCROLL_FULL",
	ItemChest.Identify.BOTH: "UI_IDENTIFY_SCROLL_BOTH",
}

@export var scroll_color: Color = Color(0.95, 0.86, 0.62)
## Opacity of the card the random scroll did not take (HALF).
@export var other_card_alpha: float = 0.35
## Element icons of the Chromatic Orb scroll (T-023: as on the level 1 card).
@export var element_icon_size: Vector2 = Vector2(84.0, 56.0)
@export var element_font_size: int = 20

## Scrolls on the cards: {"button", "id"}.
var scrolls: Array[Dictionary] = []
## Card the random scroll takes on HALF (−1 — the hero chooses).
var random_index: int = -1
## Spells on the buttons now (for «replaces …»).
var current_spells: PackedStringArray = []
## Chromatic Orb element picked on its scroll card (T-023).
var _element: String = ManualCaster.ORB_ELEMENTS[0]
var _element_buttons: Array[Button] = []


## Opens the scroll chest: the identification roll, the scrolls (cards in this order), the card a HALF
## result takes, the spells on the buttons now.
func open_scrolls(roll_face: int, int_modifier: int, roll_dc: int, roll_result: ItemChest.Identify,
		chest_scrolls: Array[Dictionary], half_index: int, button_spells: PackedStringArray) -> void:
	scrolls = chest_scrolls.duplicate()
	random_index = clampi(half_index, 0, maxi(scrolls.size() - 1, 0)) if roll_result == ItemChest.Identify.HALF else -1
	current_spells = button_spells.duplicate()
	_element = ManualCaster.ORB_ELEMENTS[0]
	var ids: PackedStringArray = []
	for scroll: Dictionary in scrolls:
		ids.append(str(scroll["id"]))
	open(roll_face, int_modifier, roll_dc, roll_result, ids)


func _unhandled_input(event: InputEvent) -> void:
	if visible and phase == Phase.CHOICE and has_orb_scroll():
		for step: int in [-1, 1]:
			if event.is_action_pressed(&"move_left" if step < 0 else &"move_right"):
				get_viewport().set_input_as_handled()
				step_element(step)
				return
	super._unhandled_input(event)


## True when a card is the Chromatic Orb scroll (it has the element icons).
func has_orb_scroll() -> bool:
	for scroll: Dictionary in scrolls:
		if str(scroll["id"]) == SpellChoicePanel.ORB_ID:
			return true
	return false


## Chromatic Orb element picked on its scroll card (fire until another is picked).
func element() -> String:
	return _element


## Picks the element of the Chromatic Orb scroll. Returns false for an unknown element.
func set_element(element_id: String) -> bool:
	if not ManualCaster.ORB_ELEMENTS.has(element_id):
		return false
	_element = element_id
	SpellChoicePanel.paint_element_icons(_element_buttons, _element)
	return true


## ← / →: the previous / next element, round.
func step_element(step: int) -> void:
	set_element(SpellChoicePanel.element_after(_element, step))


## Element icons shown now (tests): their ids in order; empty without the orb scroll.
func element_icons() -> PackedStringArray:
	var result: PackedStringArray = []
	for icon: Button in _element_buttons:
		if is_instance_valid(icon) and not icon.is_queued_for_deletion():
			result.append(str(icon.get_meta(&"element")))
	return result


## Index the press of card `index` takes: the random one on HALF, else that card.
func taken_index(index: int) -> int:
	return random_index if random_index >= 0 else index


## Takes a scroll (HALF: the random one whatever card). Ignored before the cards show.
func choose(index: int) -> void:
	if phase != Phase.CHOICE or index < 0 or index >= scrolls.size():
		return
	var scroll: Dictionary = scrolls[taken_index(index)]
	phase = Phase.CLOSED
	visible = false
	scroll_chosen.emit(int(scroll["button"]), str(scroll["id"]))


func result_text() -> String:
	return tr(SCROLL_RESULT_KEYS[result])


## «Scroll: Ice Knife».
func scroll_title(index: int) -> String:
	return tr("UI_SCROLL_NAME") % tr(SpellScroll.name_key(scrolls[index]))


## «Replaces the spell on button 1: Chromatic Orb».
func replaces_text(index: int) -> String:
	var button: int = int(scrolls[index]["button"])
	var old: String = current_spells[button] if button < current_spells.size() else ""
	return tr("UI_SCROLL_REPLACES") % [button + 1, tr("SPELL_%s_NAME" % old.to_upper())]


## Texts on screen (tests): title, roll line, result line, then per card its title, button, role and
## «replaces», then the hint.
func texts() -> PackedStringArray:
	var shown: PackedStringArray = [_title.text, _roll_line.text, _result_line.text]
	if phase == Phase.CHOICE:
		for i: int in scrolls.size():
			shown.append(scroll_title(i))
			shown.append(tr("UI_SCROLL_BUTTON") % (int(scrolls[i]["button"]) + 1))
			shown.append(tr("SPELL_%s_ROLE" % str(scrolls[i]["id"]).to_upper()))
			shown.append(replaces_text(i))
	shown.append(_hint.text)
	return shown


func hint_text() -> String:
	var hint: String = tr("UI_SCROLL_RANDOM_HINT" if random_index >= 0 else "UI_SCROLL_HINT")
	if has_orb_scroll():
		hint += "  ·  " + tr("UI_SPELL_CHOICE_ELEMENT_HINT")
	return hint


func _rebuild() -> void:
	_element_buttons.clear()
	super._rebuild()
	SpellChoicePanel.paint_element_icons(_element_buttons, _element)


func _make_card(index: int) -> Button:
	var scroll: Dictionary = scrolls[index]
	var button: Button = Button.new()
	button.custom_minimum_size = card_size
	button.focus_mode = Control.FOCUS_NONE
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.pressed.connect(choose.bind(index))
	if random_index >= 0 and index != random_index:
		button.modulate.a = other_card_alpha
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	button.add_child(margin)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_theme_constant_override("separation", 18)
	margin.add_child(list)
	list.add_child(_label(text_font_size, Color(1, 1, 1, 0.6), "%d" % (index + 1)))
	list.add_child(_label(name_font_size, scroll_color, scroll_title(index)))
	list.add_child(_label(text_font_size, Color(1, 1, 1, 0.85), tr("UI_SCROLL_BUTTON") % (int(scroll["button"]) + 1)))
	list.add_child(_label(text_font_size, Color.WHITE, tr("SPELL_%s_ROLE" % str(scroll["id"]).to_upper())))
	list.add_child(_label(text_font_size, Color(1, 1, 1, 0.75), replaces_text(index)))
	if str(scroll["id"]) == SpellChoicePanel.ORB_ID:
		list.add_child(SpellChoicePanel.make_element_row(element_icon_size, element_font_size, set_element,
			_element_buttons))
	return button
