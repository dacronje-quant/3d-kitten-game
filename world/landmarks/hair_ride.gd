class_name HairRide
extends Interactable
## Up and down Rapunzel's braid. At the bottom she pulls the cat up, paw over paw, and over
## the railing; at the top the cat slides down along it onto the soft coil. Jump lets go.

const UP_SPEED := 7.6
const DOWN_SPEED := 14.0

var home: Rapunzel
var down := false

var _t := 0.0
var _y := 0.0
var _v := 0.0
var _from := Vector3.ZERO
var _over := -1.0      # over the railing: 0 to 1, or not yet (-1)
var _note := 0.0


func _ready() -> void:
	if down:
		icon = Icon.SLIDE
		active_icon = Icon.SLIDE
		position = Vector3(0.1, Rapunzel.DECK, 2.35)
		zone_radius = 0.95
	else:
		icon = Icon.BRAID
		active_icon = Icon.BRAID
		position = Rapunzel.COIL
		zone_radius = 3.1
		prompt_height = 2.4
	zone_height = 2.6
	super()


func begin(p: KittenPlayer) -> void:
	_t = 0.0
	_v = 2.0
	_note = 0.0
	_from = p.global_position
	_y = Rapunzel.RAIL_TOP - 0.6 if down else clampf(home.to_local(_from).y + 0.3, 0.4, 1.6)
	_over = 0.0 if down else -1.0
	if p.camera:
		p.camera.ride_distance = 2.2
	if down:
		p.set_facing(_yaw(1.0))
		Sfx.play("whee", p.global_position)
	else:
		p.set_facing(_yaw(-1.0))
		home.cat.kitten.meow()
		Sfx.play("meow", p.global_position + Vector3.UP * 4.0, 1.4, -5.0)
	p.kitten.rotation.y = _yaw(1.0 if down else -1.0)
	# The tower behind her, both ways (and her happy face on the way down).
	if p.camera:
		p.camera.vista(_yaw(1.0), 12.0)


func finish(p: KittenPlayer) -> void:
	if p.camera:
		p.camera.ride_distance = 0.0
		p.camera.vista(_yaw(1.0), 0.6)
	# The light that went with her runs on by itself.
	home.light_from(_y, 9.0 if down else -9.0, 0.8)


func _yaw(dir: float) -> float:
	var f := home.outward() * dir
	return atan2(f.x, f.z)


## On the outside of the braid at height `y`.
func _on_braid(y: float) -> Vector3:
	return home.braid_at(y) + home.outward() * 0.46


func drive(p: KittenPlayer, delta: float) -> void:
	_t += delta
	if down:
		_slide(p, delta)
	else:
		_climb(p, delta)


func _climb(p: KittenPlayer, delta: float) -> void:
	if _over >= 0.0:
		# Over the railing and down on the tiles, turning to her.
		_over = minf(_over + delta / 0.75, 1.0)
		var to := home.to_global(Rapunzel.WELCOME)
		var at := _from.lerp(to, smoothstep(0.0, 1.0, _over))
		at.y += 1.5 * sin(_over * PI) * (1.0 - 0.3 * _over)
		p.global_position = at
		p.velocity = Vector3.ZERO
		var look := home.cat.global_position - to
		var turn := lerp_angle(_yaw(-1.0), atan2(look.x, look.z), smoothstep(0.3, 1.0, _over))
		p.set_facing(turn)
		p.kitten.rotation = Vector3(lerpf(-1.2, 0.0, smoothstep(0.0, 0.5, _over)), turn, 0.0)
		p.kitten.anim = Kitten.Anim.JUMP
		if _over >= 1.0:
			p.end_activity()
			home.welcome(p)
		return
	# Heave-ho: she pulls in long, soft tugs.
	_v = lerpf(_v, UP_SPEED * (1.0 - 0.28 * cos(_t * 4.4)), 1.0 - exp(-delta * 6.0))
	_y += _v * delta
	var k := smoothstep(0.0, 0.35, _t)
	p.global_position = _from.lerp(_on_braid(_y), k)
	p.velocity = Vector3.ZERO
	var yaw := _yaw(-1.0)
	p.set_facing(yaw)
	p.kitten.rotation = Vector3(-1.28 * k, yaw + 0.07 * sin(_t * 4.4) * k, 0.06 * sin(_t * 4.4))
	p.kitten.anim = Kitten.Anim.WALK
	p.kitten.gait_speed = 1.6
	home.light_from(_y + 0.6, 0.0, 0.8)
	_note -= _v * delta
	if _note <= 0.0:
		_note = 3.1
		Sfx.note(clampi(int(_y / 3.6), 0, 9), p.global_position)
	if _y > Rapunzel.RAIL_TOP - 0.55:
		_over = 0.0
		_from = p.global_position
		home.light_from(_y, -9.0, 0.8)
		Sfx.play("swoosh", p.global_position, 1.2, -4.0)


func _slide(p: KittenPlayer, delta: float) -> void:
	var yaw := _yaw(1.0)
	if _over < 1.0:
		_over = minf(_over + delta / 0.6, 1.0)
		var at := _from.lerp(_on_braid(_y), smoothstep(0.0, 1.0, _over))
		at.y += 1.15 * sin(_over * PI)
		p.global_position = at
		p.velocity = Vector3.ZERO
		p.set_facing(yaw)
		p.kitten.rotation = Vector3(0.0, yaw, 0.0)
		p.kitten.anim = Kitten.Anim.JUMP
		return
	_v = minf(_v + 11.0 * delta, DOWN_SPEED)
	_y -= _v * delta
	p.global_position = _on_braid(_y) - Vector3.UP * 0.2
	p.velocity = Vector3.ZERO
	p.set_facing(yaw)
	p.kitten.rotation = Vector3(-0.16, yaw, 0.09 * sin(_t * 5.0))
	p.kitten.anim = Kitten.Anim.SIT
	home.light_from(_y, 0.0, 0.8)
	if _y < Rapunzel.COIL_TOP + 0.25:
		# Boing, off the soft coil.
		Sfx.play("boing", p.global_position, 1.1)
		p.kitten.set_face(Kitten.Face.HAPPY, 2.0)
		p.end_activity(home.outward() * 4.2 + Vector3.UP * 7.5)


## She lets go (with wings on she can fly from here).
func on_jump(p: KittenPlayer) -> void:
	if _over >= 0.0 and _over < 1.0:
		return
	p.end_activity(home.outward() * 4.0 + Vector3.UP * 4.0)


func on_action(_p: KittenPlayer) -> void:
	pass


func on_cancel(p: KittenPlayer) -> void:
	on_jump(p)
