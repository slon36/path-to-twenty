class_name ItemBar
extends VBoxContainer
## Magic items in the HUD (T-016, prototype.md §4a): next to the spell buttons, one row per held
## item — its icon, «4 · Wand of Lightning Bolts» and the charges as dots. Hidden without items.
## A press of 4 that did nothing blinks the rows red (as CastBar).
## T-017: the staff row reads «Hold 4 · Staff of Power» and shows its passive «−16%» (UI_ITEM_STAFF_WARD).

@export var icon_size: float = 56.0
@export var name_font_size: int = 24
@export var ward_font_size: int = 26
@export var ward_color: Color = Color(0.8, 0.65, 1.0)
@export var blink_color: Color = Color(1.0, 0.25, 0.25)
@export var blink_seconds: float = 0.3

var _items: HeroItems = null
## Per row: {"id", "panel", "name", "pips", "ward"} (ward — the staff's «−16%» label or null).
var _rows: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 6)
	visible = false


func _process(_delta: float) -> void:
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Shows the items of a hero.
func bind(items: HeroItems) -> void:
	if _items != null and _items.items_changed.is_connected(rebuild):
		_items.items_changed.disconnect(rebuild)
		_items.use_failed.disconnect(_on_use_failed)
	_items = items
	_items.items_changed.connect(rebuild)
	_items.use_failed.connect(_on_use_failed)
	rebuild()


## Items shown, in order (tests).
func items_shown() -> PackedStringArray:
	var ids: PackedStringArray = []
	for item_row: Dictionary in _rows:
		ids.append(item_row["id"])
	return ids


## Charges of a shown item as text «●●○» (tests); "" when not shown.
func charges_shown(id: String) -> String:
	for item_row: Dictionary in _rows:
		if item_row["id"] == id:
			return (item_row["pips"] as ChargePips).text()
	return ""


## The staff passive shown in its row (tests): «−16%»; "" when not shown.
func ward_shown(id: String) -> String:
	for item_row: Dictionary in _rows:
		if item_row["id"] == id and item_row["ward"] != null:
			return (item_row["ward"] as Label).text
	return ""


func name_shown(id: String) -> String:
	for item_row: Dictionary in _rows:
		if item_row["id"] == id:
			return (item_row["name"] as Label).text
	return ""


## Rebuilds the rows when the held items change.
func rebuild() -> void:
	if _items == null:
		return
	if items_shown() != _items.held():
		for item_row: Dictionary in _rows:
			(item_row["panel"] as Node).queue_free()
		_rows.clear()
		for id: String in _items.held():
			_build_row(id)
	visible = not _rows.is_empty()
	refresh()


func refresh() -> void:
	if _items == null:
		return
	for item_row: Dictionary in _rows:
		var id: String = item_row["id"]
		(item_row["pips"] as ChargePips).set_charges(_items.charges(id), HeroItems.max_charges(id))
		var key_text: String = "4 · " if id == HeroItems.WAND else tr("UI_ITEM_HOLD_KEY") + " · "
		(item_row["name"] as Label).text = key_text + tr("ITEM_%s_NAME" % id.to_upper())
		if item_row["ward"] != null:
			(item_row["ward"] as Label).text = tr("UI_ITEM_STAFF_WARD") % HeroItems.staff_reduction_percent()


func is_blinking() -> bool:
	return _rows.any(func(item_row: Dictionary) -> bool:
		return (item_row["panel"] as PanelContainer).self_modulate != Color.WHITE)


func _on_use_failed(_reason: HeroItems.Result) -> void:
	for item_row: Dictionary in _rows:
		var panel: PanelContainer = item_row["panel"]
		panel.self_modulate = blink_color
		var tween: Tween = panel.create_tween()
		tween.tween_property(panel, "self_modulate", Color.WHITE, blink_seconds)


func _build_row(id: String) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	panel.add_child(margin)
	var line: HBoxContainer = HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 10)
	margin.add_child(line)
	var icon: ItemIcon = ItemIcon.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.set_item(id)
	line.add_child(icon)
	var list: VBoxContainer = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(list)
	var name_label: Label = Label.new()
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_size_override("font_size", name_font_size)
	list.add_child(name_label)
	var pips: ChargePips = ChargePips.new()
	pips.color = ItemIcon.COLORS.get(id, Color.WHITE)
	list.add_child(pips)
	var ward: Label = null
	if id == HeroItems.STAFF:
		ward = Label.new()
		ward.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		ward.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ward.add_theme_font_size_override("font_size", ward_font_size)
		ward.add_theme_color_override("font_color", ward_color)
		ward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(ward)
	_rows.append({"id": id, "panel": panel, "name": name_label, "pips": pips, "ward": ward})
