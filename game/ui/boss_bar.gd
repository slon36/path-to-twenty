class_name BossBar
extends Control
## Boss health bar at the top of the screen (T-010): the boss name (ENEMY_<ID>_NAME), a health
## bar, and — while the shield is down — the seconds of the vulnerability window above the bar.
## Shielded: the bar is grey-blue with a shield edge; vulnerable: red. Hidden until bind().
## Drawn in code; texts through tr() at draw time, so L switches the language at once.

@export var panel_size: Vector2 = Vector2(900.0, 92.0)
## Distance from the top of the screen, px (under the run timer and the DM Roll plaque).
@export var top_offset: float = 262.0
@export var bar_height: float = 26.0
@export var name_font_size: int = 32
@export var timer_font_size: int = 30
@export var back_color: Color = Color(0.08, 0.09, 0.12, 0.85)
@export var health_color: Color = Color(0.85, 0.22, 0.18)
@export var shielded_color: Color = Color(0.55, 0.62, 0.72)
@export var shield_edge_color: Color = Color(0.55, 0.85, 1.0)
@export var text_color: Color = Color(0.95, 0.93, 0.88)
@export var timer_color: Color = Color(1.0, 0.85, 0.35)

var boss: BoneWarden = null

var _font: Font = null


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -panel_size.x / 2.0
	offset_right = panel_size.x / 2.0
	offset_top = top_offset
	offset_bottom = top_offset + panel_size.y
	visible = false


func _process(_delta: float) -> void:
	if visible:
		if not is_instance_valid(boss):
			boss = null
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


## Shows the bar for a boss.
func bind(target_boss: BoneWarden) -> void:
	boss = target_boss
	visible = true
	queue_redraw()


func is_shown() -> bool:
	return visible


## Share of health left, 0..1 (0 when the boss is gone).
func health_ratio() -> float:
	if boss == null or not is_instance_valid(boss) or boss.max_health <= 0.0:
		return 0.0
	return clampf(boss.health / boss.max_health, 0.0, 1.0)


## Boss name through its translation key: «Bone Warden».
func name_text() -> String:
	return tr("ENEMY_%s_NAME" % boss.enemy_id.to_upper()) if is_instance_valid(boss) else ""


## Vulnerability timer, whole seconds rounded up: «12 s»; "" while shielded.
func timer_text() -> String:
	if not is_instance_valid(boss) or not boss.is_vulnerable():
		return ""
	return tr("UI_BOSS_WINDOW") % ceili(boss.window_left() - Enemy.TIME_EPSILON)


func _draw() -> void:
	var shielded: bool = is_instance_valid(boss) and boss.is_shielded()
	var bar: Rect2 = Rect2(Vector2(0.0, panel_size.y - bar_height), Vector2(panel_size.x, bar_height))
	_draw_text(name_text(), Vector2(0.0, bar.position.y - 12.0), name_font_size, text_color)
	var timer: String = timer_text()
	if not timer.is_empty():
		var width: float = _font.get_string_size(timer, HORIZONTAL_ALIGNMENT_LEFT, -1, timer_font_size).x
		_draw_text(timer, Vector2(panel_size.x - width, bar.position.y - 12.0), timer_font_size, timer_color)
	draw_rect(bar, back_color)
	var fill: Rect2 = Rect2(bar.position, Vector2(bar.size.x * health_ratio(), bar.size.y))
	draw_rect(fill, shielded_color if shielded else health_color)
	draw_rect(bar, shield_edge_color if shielded else Color(text_color, 0.6), false, 3.0 if shielded else 2.0)


func _draw_text(text: String, at: Vector2, text_size: int, color: Color) -> void:
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, 6, Color(0, 0, 0, 0.9))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)
