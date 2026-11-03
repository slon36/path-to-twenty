class_name BoneTotem
extends Enemy
## Bone totem of the Bone Warden (T-010, prototype.md §6): while at least one stands, the boss
## takes no damage. An enemy like the others (group "enemies": every spell hits it, auto attacks
## aim at it), but it does not move, does not hit and gives no experience (xp 0).
## Thunderwave does not push it (immovable). Drawn as a narrow white rectangle.

## Totem id (not a row of enemies.csv: its numbers are part of the boss row, attack_pattern).
const TOTEM_ID: String = "bone_totem"
const TOTEM_ROLE: String = "totem"

## Rectangle size, px (T-010: «белые узкие прямоугольники»).
@export var body_size: Vector2 = Vector2(18.0, 56.0)
@export var totem_color: Color = Color(0.96, 0.96, 0.94)
@export var totem_outline_color: Color = Color(0.2, 0.18, 0.16)


func _physics_process(delta: float) -> void:
	tick_status(delta)
	tick_hit_flash(delta)
	velocity = Vector2.ZERO


func _draw() -> void:
	var rect: Rect2 = Rect2(-body_size / 2.0, body_size)
	draw_rect(rect, hit_flash_color if is_hit_flashing() else (slowed_color if is_slowed() else totem_color))
	var line_color: Color = burning_outline_color if is_burning() else totem_outline_color
	draw_rect(rect, line_color, false, burning_outline_width if is_burning() else 2.0)


## Sets the totem up with its health (T-010: 40). Radius for spell hits and auto attack aim —
## half the rectangle height; the collision is the rectangle itself.
func setup_totem(totem_health: float) -> void:
	enemy_id = TOTEM_ID
	role = TOTEM_ROLE
	max_health = totem_health
	health = totem_health
	speed = 0.0
	xp = 0
	save_bonus = 0
	damage_min = 0
	damage_max = 0
	immovable = true
	radius = body_size.y / 2.0
	var collision: CollisionShape2D = get_node_or_null(^"CollisionShape") as CollisionShape2D
	if collision != null:
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = body_size
		collision.shape = rect
	queue_redraw()


## Death particles of a totem are its own white (T-011).
func burst_color() -> Color:
	return totem_color


## A totem never moves: knockback is ignored (immovable), its own speed is 0.
func move(_delta: float) -> void:
	velocity = Vector2.ZERO
