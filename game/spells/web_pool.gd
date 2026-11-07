class_name WebPool
extends Node2D
## Web (T-021, D-041, SRD 5.2.1, prototype.md §4b): a square of size × size px for duration seconds.
## An enemy whose circle touches it makes a DEX save against dc when it enters and then once every
## save_every seconds while it stays free; a failed save — Restrained (speed 0, DEX saves with
## Disadvantage) for as long as the web lasts. Fire on an enemy in the web (Enemy.FIRE_GROUP: Fire Bolt,
## a fire Chromatic Orb, Fireball, a Burning tick) sets it alight: no more saves, it burns burn_seconds,
## then burn_dice fire hits everyone in it once (source web_fire), Restrained ends and the web is gone.
## The ManualCaster creates it; it ticks itself (pausable with the world) or by advance() in tests.

## An enemy made its save against the web (tests and the bot).
signal save_made(enemy: Enemy, saved: bool)
## The web caught fire (the first fire hit inside it).
signal ignited(web: WebPool)
## The web is gone: burned — it burned down (false — its time ran out); restrained — enemies it held
## over its life (bot «BOT web restrained N …»).
signal finished(web: WebPool, burned: bool, restrained: int)

## HOLDING — saves and Restrained; BURNING — on fire, burns down; GONE — finished.
enum State { HOLDING, BURNING, GONE }

## Float slack for timers that step by 1/60 s.
const TIME_EPSILON: float = 0.0001
## Damage source of the burning web (T-021, DamageStats).
const FIRE_SOURCE: String = "web_fire"

## Side of the square, px (SRD 20-foot cube = 150 px; prototype.md §4b).
var size: float = 150.0
var duration: float = 10.0
var save_every: float = 1.0
## Burning time, s, and the fire damage at its end (prototype.md §4b: 1 s, 2d4).
var burn_seconds: float = 1.0
var burn_dice: DamageDice = null
## Save DC of the hero at cast time.
var dc: int = 13
## Looks: grey threads; a burning web turns orange and flickers.
var thread_color: Color = Color(0.82, 0.82, 0.82, 0.55)
var fill_color: Color = Color(0.75, 0.75, 0.75, 0.1)
var fire_color: Color = Color(1.0, 0.55, 0.15, 0.75)
## Threads across the square on each side (looks).
var strands: int = 5
## The last fade_seconds the web fades out (looks).
var fade_seconds: float = 0.5

var _left: float = 0.0
var _burn_left: float = 0.0
var _state: State = State.HOLDING
## Enemies on the web that are free: instance id → seconds until their next save (as GreasePool).
var _next_save: Dictionary[int, float] = {}
## Enemies this web made Restrained (to free them when it burns).
var _held: Array[Enemy] = []
var _restrained_count: int = 0


func _ready() -> void:
	_left = duration
	add_to_group(Enemy.FIRE_GROUP)


func _physics_process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var half: float = size / 2.0
	var alpha: float = 1.0 if fade_seconds <= 0.0 or is_burning() else clampf(_left / fade_seconds, 0.0, 1.0)
	var line: Color = thread_color
	if is_burning():
		var t: float = 1.0 - clampf(_burn_left / maxf(burn_seconds, TIME_EPSILON), 0.0, 1.0)
		line = thread_color.lerp(fire_color, 0.6 + 0.4 * t)
		draw_rect(Rect2(-half, -half, size, size), Color(fire_color, 0.25 * (1.0 - t * 0.5)), true)
	else:
		draw_rect(Rect2(-half, -half, size, size), Color(fill_color, fill_color.a * alpha), true)
	line = Color(line, line.a * alpha)
	for i: int in strands + 1:
		var at: float = -half + size * i / strands
		draw_line(Vector2(at, -half), Vector2(at, half), line, 1.0, true)
		draw_line(Vector2(-half, at), Vector2(half, at), line, 1.0, true)
	draw_line(Vector2(-half, -half), Vector2(half, half), line, 1.5, true)
	draw_line(Vector2(-half, half), Vector2(half, -half), line, 1.5, true)


func time_left() -> float:
	return _left


func is_burning() -> bool:
	return _state == State.BURNING


func is_done() -> bool:
	return _state == State.GONE


## Enemies this web made Restrained over its life.
func restrained_count() -> int:
	return _restrained_count


## Webs burn (SRD; GreasePool does not).
static func is_flammable() -> bool:
	return true


## Living enemies on this web now.
func enemies_inside() -> Array[Enemy]:
	return GreasePool.enemies_on(get_tree(), global_position, size)


## Fire hit an enemy whose circle is (center, radius) (Enemy.FIRE_GROUP): inside the web — it catches fire.
func on_fire_hit(center: Vector2, radius: float) -> void:
	if _state != State.HOLDING:
		return
	if GreasePool.square_touches_circle(global_position, size, center, radius):
		ignite()


## Sets the web alight: no more saves; Restrained stays until it burns down in burn_seconds.
func ignite() -> void:
	if _state != State.HOLDING:
		return
	_state = State.BURNING
	_burn_left = burn_seconds
	_next_save.clear()
	for enemy: Enemy in _held:
		if is_instance_valid(enemy) and enemy.is_restrained():
			enemy.apply_restrained(burn_seconds + TIME_EPSILON)
	queue_redraw()
	ignited.emit(self)


## One step: saves on entering and every save_every seconds for free enemies; a burning web counts
## down its burn. Returns the saves made in this step: [{"enemy", "save", "saved"}].
func advance(delta: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _state == State.GONE:
		return result
	if _state == State.BURNING:
		_burn_left -= delta
		queue_redraw()
		if _burn_left <= TIME_EPSILON:
			burn_down()
		return result
	_left -= delta
	var waits: Dictionary[int, float] = {}
	for enemy: Enemy in enemies_inside():
		if enemy.is_restrained():
			continue
		var id: int = enemy.get_instance_id()
		var wait: float = _next_save[id] - delta if _next_save.has(id) else 0.0
		if wait <= TIME_EPSILON:
			result.append(_save(enemy))
			wait += save_every
		waits[id] = wait
	_next_save = waits
	if fade_seconds > 0.0 and _left < fade_seconds:
		queue_redraw()
	if _left <= TIME_EPSILON:
		_finish(false)
	return result


## The web burns down: burn_dice fire once to everyone in it (no save), Restrained ends, it is gone.
## Returns [{"enemy", "amount"}].
func burn_down() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _state == State.GONE:
		return result
	_state = State.GONE  # first: the fire below must not light this web again
	var amount: int = burn_dice.roll() if burn_dice != null else 0
	_free_held()
	for enemy: Enemy in enemies_inside():
		enemy.clear_restrained()
		result.append({"enemy": enemy, "amount": amount})
		enemy.take_damage(amount, false, Enemy.HitStyle.NORMAL, FIRE_SOURCE, "fire")
	_finish(true)
	return result


func _finish(burned: bool) -> void:
	_state = State.GONE
	_left = 0.0
	_next_save.clear()
	_free_held()
	remove_from_group(Enemy.FIRE_GROUP)
	finished.emit(self, burned, _restrained_count)
	queue_free()


func _free_held() -> void:
	for enemy: Enemy in _held:
		if is_instance_valid(enemy):
			enemy.clear_restrained()
	_held.clear()


func _save(enemy: Enemy) -> Dictionary:
	var throw: Dictionary = enemy.save_against("DEX", dc)
	if not throw["saved"]:
		# Held for as long as the web lasts (prototype.md §4b), a little over so it does not slip a frame.
		enemy.apply_restrained(_left + TIME_EPSILON)
		_held.append(enemy)
		_restrained_count += 1
	save_made.emit(enemy, throw["saved"])
	return {"enemy": enemy, "save": throw["save"], "saved": throw["saved"]}
