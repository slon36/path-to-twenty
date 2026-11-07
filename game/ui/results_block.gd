class_name ResultsBlock
extends HBoxContainer
## Results of a run on the game over and victory panels (T-023, D-027, simple numbers D-030): left — level
## (game over only: victory has its own line), subclass, the spells of buttons 1–3 (with the orb element),
## natural 20s (casts, DM Roll, chest), the cast die mode, who hurt the hero most; right — the 5 biggest
## damage sources with their share. The tempo line is the panel's own (T-020). All texts through tr(),
## rebuilt when the language changes. Made in code by the Hud.

@export var font_size: int = 24
@export var title_font_size: int = 26
@export var line_gap: int = 6
@export var column_gap: int = 56
@export var dim_color: Color = Color(1.0, 1.0, 1.0, 0.75)
@export var title_color: Color = Color(1.0, 0.85, 0.35)

## Run summary (Main.run_summary): level, subclass, buttons, nat20, damage_top, dice_mode, hurt_by.
var summary: Dictionary = {}
## Game over shows the level here; the victory panel has its own «Hero level» line.
var show_level: bool = true

var _left: VBoxContainer = null
var _right: VBoxContainer = null


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", column_gap)
	_left = _column()
	_right = _column()
	_rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild()


## Shows a run summary (empty — nothing).
func show_summary(run_summary: Dictionary, with_level: bool) -> void:
	summary = run_summary.duplicate(true)
	show_level = with_level
	if is_node_ready():
		_rebuild()


## Translation key of a damage source or an attacker: a spell, an enemy, else UI_SOURCE_<ID>.
static func source_name_key(source: String) -> String:
	if Data.spells.has(source):
		return "SPELL_%s_NAME" % source.to_upper()
	if Data.enemies.has(source):
		return "ENEMY_%s_NAME" % source.to_upper()
	return "UI_SOURCE_%s" % source.to_upper()


## «Chromatic Orb (Fire)», «Fireball»; «—» for a closed button.
static func button_name(button: Dictionary) -> String:
	if not button.get("unlocked", false):
		return TranslationServer.translate("UI_RESULTS_NONE")
	var spell: String = TranslationServer.translate("SPELL_%s_NAME" % str(button.get("id", "")).to_upper())
	var element: String = str(button.get("element", ""))
	if element.is_empty():
		return spell
	return TranslationServer.translate("UI_RESULTS_SPELL_ELEMENT") % [spell,
		TranslationServer.translate("ELEMENT_%s_NAME" % element.to_upper())]


## Lines of the left column, in order.
func left_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	if summary.is_empty():
		return lines
	if show_level:
		lines.append(tr("UI_RESULTS_LEVEL") % int(summary.get("level", 1)))
	var subclass: String = str(summary.get("subclass", ""))
	lines.append(tr("UI_RESULTS_SUBCLASS") % (tr("UI_RESULTS_NONE") if subclass.is_empty()
		else tr("SUBCLASS_%s_NAME" % subclass.to_upper())))
	var buttons: Array = summary.get("buttons", [])
	for i: int in buttons.size():
		lines.append(tr("UI_RESULTS_BUTTON") % [i + 1, button_name(buttons[i])])
	var nat20: Dictionary = summary.get("nat20", {})
	var total: int = 0
	for where: String in nat20:
		total += int(nat20[where])
	lines.append(tr("UI_RESULTS_NAT20") % total)
	lines.append(tr("UI_RESULTS_NAT20_PARTS") % [int(nat20.get(RunJournal.NAT20_CAST, 0)),
		int(nat20.get(RunJournal.NAT20_DM_ROLL, 0)), int(nat20.get(RunJournal.NAT20_CHEST, 0))])
	lines.append(tr("UI_DICE_MODE_CHANGED") % tr(ManualCaster.dice_mode_key(int(summary.get("dice_mode", 0)) as ManualCaster.DiceMode)))
	var hurt_by: Array = summary.get("hurt_by", [])
	if hurt_by.is_empty():
		lines.append(tr("UI_RESULTS_HURT_BY") % tr("UI_RESULTS_NONE"))
	else:
		lines.append(tr("UI_RESULTS_HURT_BY") % (tr("UI_RESULTS_HURT_SOURCE") % [
			tr(source_name_key(str(hurt_by[0]))), int(hurt_by[1])]))
	return lines


## Lines of the right column: the title, then «Fireball — 41%» for the top sources.
func right_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	if summary.is_empty():
		return lines
	lines.append(tr("UI_RESULTS_DAMAGE"))
	var top: Array = summary.get("damage_top", [])
	if top.is_empty():
		lines.append(tr("UI_RESULTS_NONE"))
	for pair: Array in top:
		lines.append(tr("UI_RESULTS_DAMAGE_LINE") % [tr(source_name_key(str(pair[0]))), roundi(float(pair[1]))])
	return lines


## All lines on screen (tests): left column, then right column.
func texts() -> PackedStringArray:
	var result: PackedStringArray = left_lines()
	result.append_array(right_lines())
	return result


func _rebuild() -> void:
	for column: VBoxContainer in [_left, _right]:
		for child: Node in column.get_children():
			column.remove_child(child)
			child.queue_free()
	visible = not summary.is_empty()
	for line: String in left_lines():
		_left.add_child(_label(line, font_size, dim_color))
	var right: PackedStringArray = right_lines()
	for i: int in right.size():
		_right.add_child(_label(right[i], title_font_size if i == 0 else font_size, title_color if i == 0 else dim_color))


func _column() -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", line_gap)
	add_child(column)
	return column


func _label(text: String, size_px: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
