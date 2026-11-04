class_name ThreatWarning
extends Node2D
## Red warning of an enemy attack (T-015 step 1л, game-bible.md §8 «эффекты не мешают видеть
## угрозы»): a translucent red fill, a bright red edge and a thin dark contour outside it, so it
## reads on any background (dark grid, red ogre, a crowd, the orange Fireball). Drawn above the
## hero's spell effects (z_index), below damage numbers. Two shapes: CIRCLE (boss slam) and LANE
## (ogre charge: a strip as wide as the ogre from its edge along `direction`, with a round end).
## The owner shows and hides it (visible).

enum Kind { CIRCLE, LANE }

## Above FadeRing / LightningArc (5) and FireballShot (6), below DamageNumber (10).
const Z: int = 7

@export var fill_color: Color = Color(1.0, 0.15, 0.1, 0.28)
@export var edge_color: Color = Color(1.0, 0.15, 0.1, 0.95)
@export var edge_width: float = 4.0
@export var contour_color: Color = Color(0.0, 0.0, 0.0, 0.7)
@export var contour_width: float = 2.0

var kind: Kind = Kind.CIRCLE
## CIRCLE: radius, px.
var radius: float = 100.0
## LANE: unit direction, start distance from the owner's centre, length and half-width, px.
var direction: Vector2 = Vector2.RIGHT
var start: float = 0.0
var length: float = 300.0
var half_width: float = 16.0


func _ready() -> void:
	z_index = Z
	z_as_relative = false
	visible = false


func show_circle(circle_radius: float) -> void:
	kind = Kind.CIRCLE
	radius = circle_radius
	visible = true
	queue_redraw()


func show_lane(lane_direction: Vector2, from: float, lane_length: float, lane_half_width: float) -> void:
	kind = Kind.LANE
	direction = lane_direction
	start = from
	length = lane_length
	half_width = lane_half_width
	visible = true
	queue_redraw()


func _draw() -> void:
	if kind == Kind.CIRCLE:
		draw_circle(Vector2.ZERO, radius, fill_color)
		draw_arc(Vector2.ZERO, radius + edge_width / 2.0 + contour_width / 2.0, 0.0, TAU, 64, contour_color, contour_width, true)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, edge_color, edge_width, true)
		return
	var side: Vector2 = direction.orthogonal() * half_width
	var a: Vector2 = direction * start
	var b: Vector2 = direction * (start + length)
	var outline: PackedVector2Array = lane_outline(a, b, side)
	draw_colored_polygon(outline, fill_color)
	var closed: PackedVector2Array = outline.duplicate()
	closed.append(outline[0])
	draw_polyline(closed, contour_color, edge_width + contour_width * 2.0, true)
	draw_polyline(closed, edge_color, edge_width, true)


## Points of the lane: the strip from a to b with a half-circle end at b.
static func lane_outline(a: Vector2, b: Vector2, side: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = [a + side]
	var steps: int = 10
	var base: float = side.angle()
	# The end bulges forward: the half-circle turns from +side through the lane direction to −side.
	var turn: float = signf(angle_difference(base, (b - a).angle()))
	if turn == 0.0:
		turn = 1.0
	for i: int in steps + 1:
		points.append(b + Vector2.from_angle(base + turn * PI * i / steps) * side.length())
	points.append(a - side)
	return points
