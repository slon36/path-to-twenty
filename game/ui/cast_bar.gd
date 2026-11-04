class_name CastBar
extends HBoxContainer
## Three manual spell buttons at the bottom of the screen with the slots of their circle on top
## (T-006, prototype.md §5: «ячейки ●●○» and buttons 1/2/3 with the recharge).
## Each column: slots «●●○», a thin recharge bar, a panel «1 · Thunderwave» + status line.
## A closed button is dim with «from Lv. 3» (Fireball: «from Lv. 5»; from level 5 it works, T-007).
## A failed cast blinks the button red. Texts — translation keys; digits are not words.
## T-013: a slot given back by a Fate crit flashes the pips of its circle (and is full again).
## T-016: the magic items (ItemBar: icon, «4 · name», charges as dots) are the last column.
## T-018: a button shows the spell chosen for it (ManualCaster.spell_of); the item column is hidden
## while the items are off (D-040). T-019: «?» until the spell of a button with a choice is chosen.

@export var column_width: float = 260.0
@export var name_font_size: int = 28
@export var status_font_size: int = 20
@export var slot_color: Color = Color(0.6, 0.8, 1.0)
@export var dim_alpha: float = 0.4
@export var blink_color: Color = Color(1.0, 0.25, 0.25)
@export var blink_seconds: float = 0.3

var _caster: ManualCaster = null
var _slot_pips: Array[SlotPips] = []
var _recharge_bars: Array[ProgressBar] = []
var _panels: Array[PanelContainer] = []
var _name_labels: Array[Label] = []
var _status_labels: Array[Label] = []
## Magic items next to the slots (T-016); the main scene binds it to the hero's HeroItems.
var item_bar: ItemBar = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 24)
	for i: int in ManualCaster.BUTTON_SPELLS.size():
		_build_column(i)
	item_bar = ItemBar.new()
	add_child(item_bar)
	item_bar.visible = false
	visible = false


func _process(_delta: float) -> void:
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Shows the buttons of a hero's manual caster.
func bind(caster: ManualCaster) -> void:
	if _caster != null and _caster.cast_failed.is_connected(_on_cast_failed):
		_caster.cast_failed.disconnect(_on_cast_failed)
		_caster.slot_refunded.disconnect(_on_slot_refunded)
	_caster = caster
	_caster.cast_failed.connect(_on_cast_failed)
	_caster.slot_refunded.connect(_on_slot_refunded)
	visible = true
	refresh()


## Slots over a button as text, 1 of 2 → "●○" (for tests).
func slots_shown(button: int) -> String:
	return _slot_pips[button].text()


func name_shown(button: int) -> String:
	return _name_labels[button].text


func status_shown(button: int) -> String:
	return _status_labels[button].text


func is_dimmed(button: int) -> bool:
	return _panels[button].modulate.a < 1.0


## Updates slots, recharge and states from the caster.
func refresh() -> void:
	if _caster == null or _caster.slots == null:
		return
	for i: int in ManualCaster.BUTTON_SPELLS.size():
		var circle: int = ManualCaster.circle_of(i)
		var maximum: int = _caster.slots.maximum(circle)
		var current: int = _caster.slots.current(circle)
		_slot_pips[i].set_slots(current, maximum)
		_recharge_bars[i].value = _caster.slots.recharge_progress(circle)
		_recharge_bars[i].modulate.a = 1.0 if current < maximum else 0.0
		_name_labels[i].text = "%d · %s" % [i + 1, spell_name_shown(i)]
		var status: String = ""
		var dimmed: bool = false
		if not _caster.is_unlocked(i):
			status = tr("UI_CAST_FROM_LEVEL") % _caster.unlock_level(i)
			dimmed = true
		_status_labels[i].text = status
		var alpha: float = dim_alpha if dimmed else 1.0
		if not is_equal_approx(_panels[i].modulate.a, alpha):
			_panels[i].modulate.a = alpha


## Name on a button: the chosen spell; «?» while a button with a choice has none yet (T-019, D-041:
## buttons 1 and 3 until their choice screen).
func spell_name_shown(button: int) -> String:
	if ManualCaster.options(button).size() > 1 and not _caster.is_chosen(button):
		return tr("UI_CAST_UNKNOWN")
	return tr("SPELL_%s_NAME" % _caster.spell_of(button).to_upper())


## Red blink of a button (no slot, closed, no target for Fireball).
func blink(button: int) -> void:
	var panel: PanelContainer = _panels[button]
	panel.self_modulate = blink_color
	var tween: Tween = panel.create_tween()
	tween.tween_property(panel, "self_modulate", Color.WHITE, blink_seconds)


## True while the slots over a button flash (T-013).
func is_slot_flashing(button: int) -> bool:
	return _slot_pips[button].is_flashing()


func _on_slot_refunded(circle: int) -> void:
	refresh()
	for i: int in ManualCaster.BUTTON_SPELLS.size():
		if ManualCaster.circle_of(i) == circle:
			_slot_pips[i].flash()


func is_blinking(button: int) -> bool:
	return _panels[button].self_modulate != Color.WHITE


func _on_cast_failed(button: int, _reason: ManualCaster.Result) -> void:
	blink(button)


func _build_column(index: int) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(column_width, 0.0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	var pips: SlotPips = SlotPips.new()
	pips.color = slot_color
	column.add_child(pips)
	_slot_pips.append(pips)
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0.0, 6.0)
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bar)
	_recharge_bars.append(bar)
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(panel)
	_panels.append(panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(list)
	var name_label: Label = _label(name_font_size, Color.WHITE)
	list.add_child(name_label)
	_name_labels.append(name_label)
	var status: Label = _label(status_font_size, Color(1.0, 1.0, 1.0, 0.75))
	list.add_child(status)
	_status_labels.append(status)


func _label(font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
