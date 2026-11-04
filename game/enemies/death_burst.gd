class_name DeathBurst
extends GPUParticles2D
## Short burst of particles in the enemy's colour when it dies (T-011, prototype.md §8).
## One shot; frees itself when done (finished, or a backup timer of lifetime + 0.2 s of game time
## in case the renderer reports nothing, e.g. without a window).
## Looks only: GPU particles have their own randomness, not Dice (conventions.md §4: looks
## must not change the run's rolls).

## Particles of a burst; bigger enemies get more (стартовое, looks).
@export var base_amount: int = 14
@export var amount_per_radius_px: float = 0.5
## T-015 step 1в: particles live at most 0.3 s.
@export var burst_seconds: float = 0.3
@export var speed_min: float = 90.0
@export var speed_max: float = 260.0
## Dot size, px (the texture is a soft 16 px dot).
@export var dot_scale_min: float = 0.35
@export var dot_scale_max: float = 0.75

var _left: float = 0.0


## Sets the burst up for an enemy colour and radius; call before adding it to the tree.
func setup(color: Color, enemy_radius: float) -> void:
	amount = base_amount + roundi(enemy_radius * amount_per_radius_px)
	lifetime = burst_seconds
	one_shot = true
	explosiveness = 1.0
	local_coords = false
	z_index = 4
	texture = dot_texture()
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.particle_flag_disable_z = true
	process.direction = Vector3(1.0, 0.0, 0.0)
	process.spread = 180.0
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = speed_min
	process.initial_velocity_max = speed_max
	process.damping_min = speed_min
	process.damping_max = speed_max
	process.scale_min = dot_scale_min
	process.scale_max = dot_scale_max
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = enemy_radius * 0.6
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(color, 1.0))
	fade.set_color(1, Color(color, 0.0))
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	process_material = process
	_left = burst_seconds + 0.2
	emitting = true


func _ready() -> void:
	finished.connect(queue_free)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()


## Soft white dot of a burst (a new small texture per burst: a static one would outlive the
## engine at exit and show up as a leak).
static func dot_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var dot: GradientTexture2D = GradientTexture2D.new()
	dot.gradient = gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 16
	dot.height = 16
	return dot
