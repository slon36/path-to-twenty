class_name Ground
extends Node2D
## Ground of the endless field (T-018, D-040 variant A3): a repeating pattern of tiles and rare
## landmarks (stones, grass, bones) drawn in world space around the hero, so the ground «slides»
## under the camera when the hero moves. Replaces the T-001 grid.
## Looks only: no bodies, no collisions, no Dice rolls. Everything comes from a cosmetic hash of
## (cell, run seed) — the same seed gives the same ground, the run's rolls are not touched
## (conventions.md §4). Landmarks are fainter than enemies (game-bible §8: threats read first).

enum Landmark { NONE, STONE, GRASS, BONES }

## Tile size, px (looks).
@export var tile_size: float = 128.0
## Two tile tones of the checker pattern over the background colour, plus a small per-tile shift.
@export var tile_color_a: Color = Color(1.0, 1.0, 1.0, 0.025)
@export var tile_color_b: Color = Color(1.0, 1.0, 1.0, 0.05)
@export var tile_tone_jitter: float = 0.015
@export var seam_color: Color = Color(0.0, 0.0, 0.0, 0.18)
@export var seam_width: float = 2.0
## Landmarks: one chance per chunk of chunk_size px (looks).
@export var chunk_size: float = 256.0
@export_range(0.0, 1.0) var landmark_chance: float = 0.18
## Opacity of every landmark: well below the enemies (they are opaque).
@export_range(0.0, 1.0) var landmark_alpha: float = 0.35
@export var stone_color: Color = Color(0.55, 0.55, 0.6)
@export var grass_color: Color = Color(0.4, 0.6, 0.35)
@export var bones_color: Color = Color(0.85, 0.82, 0.7)
## Extra tiles drawn past the screen edge on every side.
@export var margin_tiles: int = 2

## Seed of the cosmetic hash (the run seed; set by the main scene).
var run_seed: int = 0

var _center_cell: Vector2i = Vector2i(2147483647, 0)


## Sets the seed of the cosmetic hash and redraws.
func set_run_seed(value: int) -> void:
	run_seed = value
	queue_redraw()


## Moves the drawn area to follow a world position. Redraws only when the tile changes.
func set_center(world_position: Vector2) -> void:
	var cell: Vector2i = Vector2i((world_position / tile_size).floor())
	if cell != _center_cell:
		_center_cell = cell
		queue_redraw()


func center_cell() -> Vector2i:
	return _center_cell


## Cosmetic hash of a cell and a seed → 0 .. 2^31-1 (integer mix, no RandomNumberGenerator).
static func cell_hash(x: int, y: int, seed_value: int, salt: int = 0) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (seed_value * 83492791) ^ (salt * 2654435761)
	h = (h ^ (h >> 16)) * 0x45d9f3b
	h = (h ^ (h >> 16)) * 0x45d9f3b
	h = h ^ (h >> 16)
	return h & 0x7fffffff


## Hash as a float in [0, 1).
static func cell_unit(x: int, y: int, seed_value: int, salt: int = 0) -> float:
	return float(cell_hash(x, y, seed_value, salt) % 1000000) / 1000000.0


## Landmark of a chunk for this seed (NONE in most chunks).
func landmark_at(chunk: Vector2i) -> Landmark:
	if cell_unit(chunk.x, chunk.y, run_seed, 1) >= landmark_chance:
		return Landmark.NONE
	return (1 + cell_hash(chunk.x, chunk.y, run_seed, 2) % 3) as Landmark


## World position of a chunk's landmark (inside the chunk, away from its border).
func landmark_position(chunk: Vector2i) -> Vector2:
	var inner: float = chunk_size * 0.7
	var offset: Vector2 = Vector2(cell_unit(chunk.x, chunk.y, run_seed, 3), cell_unit(chunk.x, chunk.y, run_seed, 4))
	return (Vector2(chunk) * chunk_size) + Vector2.ONE * chunk_size * 0.15 + offset * inner


func _draw() -> void:
	var half: Vector2 = get_viewport_rect().size * 0.5
	var cells_x: int = ceili(half.x / tile_size) + margin_tiles
	var cells_y: int = ceili(half.y / tile_size) + margin_tiles
	for i: int in range(_center_cell.x - cells_x, _center_cell.x + cells_x + 1):
		for j: int in range(_center_cell.y - cells_y, _center_cell.y + cells_y + 1):
			var base: Color = tile_color_a if (i + j) % 2 == 0 else tile_color_b
			var shift: float = (cell_unit(i, j, run_seed) - 0.5) * 2.0 * tile_tone_jitter
			var rect: Rect2 = Rect2(Vector2(i, j) * tile_size, Vector2.ONE * tile_size)
			draw_rect(rect, Color(base, clampf(base.a + shift, 0.0, 1.0)))
			draw_rect(rect, seam_color, false, seam_width)
	var top_left: Vector2 = Vector2(_center_cell.x - cells_x, _center_cell.y - cells_y) * tile_size
	var bottom_right: Vector2 = Vector2(_center_cell.x + cells_x + 1, _center_cell.y + cells_y + 1) * tile_size
	var first: Vector2i = Vector2i((top_left / chunk_size).floor())
	var last: Vector2i = Vector2i((bottom_right / chunk_size).floor())
	for cx: int in range(first.x, last.x + 1):
		for cy: int in range(first.y, last.y + 1):
			var chunk: Vector2i = Vector2i(cx, cy)
			var kind: Landmark = landmark_at(chunk)
			if kind != Landmark.NONE:
				_draw_landmark(kind, landmark_position(chunk), cell_unit(cx, cy, run_seed, 5))


func _draw_landmark(kind: Landmark, at: Vector2, variety: float) -> void:
	match kind:
		Landmark.STONE:
			var color: Color = Color(stone_color, landmark_alpha)
			var size: float = 14.0 + variety * 14.0
			draw_circle(at, size, color)
			draw_circle(at + Vector2(size * 0.8, size * 0.35), size * 0.55, color)
		Landmark.GRASS:
			var color: Color = Color(grass_color, landmark_alpha)
			for k: int in 5:
				var base: Vector2 = at + Vector2((k - 2) * 7.0, 0.0)
				var lean: float = (k - 2) * 0.25 + (variety - 0.5) * 0.4
				draw_line(base, base + Vector2.UP.rotated(lean) * (16.0 + variety * 10.0), color, 3.0, true)
		Landmark.BONES:
			var color: Color = Color(bones_color, landmark_alpha)
			var angle: float = variety * TAU
			var along: Vector2 = Vector2.from_angle(angle) * 16.0
			var across: Vector2 = Vector2.from_angle(angle + PI * 0.5) * 12.0
			draw_line(at - along, at + along, color, 4.0, true)
			draw_line(at - across, at + across * 0.8, color, 4.0, true)
			for end: Vector2 in [at - along, at + along]:
				draw_circle(end, 4.0, color)
