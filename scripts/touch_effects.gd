class_name TouchEffects
extends RefCounted
## Small reactions to a touch. Each lasts under 0.4 seconds and only changes how
## something looks, so the player can keep typing while it plays.

const LONGEST: float = 0.36


## Like a hanging sign that was nudged.
static func swing(target: Control, degrees: float) -> void:
	target.pivot_offset = Vector2(target.size.x / 2.0, 0.0)
	_wobble(target, degrees)


## Like leaves that were brushed: they turn around their middle and spring back.
static func rustle(target: Control) -> void:
	target.pivot_offset = target.size / 2.0
	target.scale = Vector2.ONE * 1.18
	_wobble(target, 14.0).parallel().tween_property(target, "scale", Vector2.ONE, 0.12)


static func petals(parent: Node, where: Vector2) -> void:
	var burst: CPUParticles2D = CPUParticles2D.new()
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 12
	burst.lifetime = LONGEST
	burst.direction = Vector2.UP
	burst.spread = 180.0
	burst.initial_velocity_min = 220.0
	burst.initial_velocity_max = 420.0
	burst.gravity = Vector2(0, 700)
	burst.scale_amount_min = 10.0
	burst.scale_amount_max = 18.0
	burst.angle_max = 360.0
	var colours: Gradient = Gradient.new()
	colours.colors = PackedColorArray(Palette.PETALS)
	colours.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	burst.color_initial_ramp = colours
	parent.add_child(burst)
	burst.global_position = where
	burst.finished.connect(burst.queue_free)
	burst.emitting = true


## Stops the previous wobble first, so quick repeated taps cannot leave it crooked.
static func _wobble(target: Control, degrees: float) -> Tween:
	if target.has_meta("wobble") and target.get_meta("wobble").is_valid():
		target.get_meta("wobble").kill()
	var tween: Tween = target.create_tween().set_trans(Tween.TRANS_SINE)
	target.set_meta("wobble", tween)
	for turn: float in [degrees, -degrees * 0.5, 0.0]:
		tween.tween_property(target, "rotation_degrees", turn, LONGEST / 3.0)
	return tween
