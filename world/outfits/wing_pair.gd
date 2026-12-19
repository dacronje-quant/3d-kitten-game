class_name WingPair
extends Node3D
## The two wings of a wings outfit, hinged at her shoulders so they move: folded back
## and barely stirring while she walks about, wide open and beating when she flies.

var kitten: Kitten
## Nobody wears them (a gift on show): half open, beating slowly.
var showing := false

var _hinges: Array[Node3D] = []
var _open := 0.0
var _power := 0.0
var _phase := 0.0


## `meshes` are the left and the right wing, built round the same origin as the harness.
func setup(k: Kitten, meshes: Array[ArrayMesh], hinge: Vector3) -> void:
	kitten = k
	_phase = randf() * TAU
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var at := Vector3(hinge.x * side, hinge.y, hinge.z)
		var h := Node3D.new()
		h.position = at
		add_child(h)
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i]
		mi.position = -at
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(mi)
		_hinges.append(h)
	_pose()


func _process(delta: float) -> void:
	var flying := kitten != null and is_instance_valid(kitten) and kitten.air_flying
	_open = lerpf(_open, 1.0 if flying else (0.45 if showing else 0.0), 1.0 - exp(-delta * 9.0))
	_power = lerpf(_power, kitten.fly_up if flying else 0.0, 1.0 - exp(-delta * 8.0))
	# One full beat takes 0.36 s going up (FairyFlight's sound keeps time with it).
	_phase = fmod(_phase + delta * lerpf(1.5, lerpf(7.5, TAU / 0.36, _power), _open), TAU)
	if kitten:
		kitten.wing_phase = _phase
	_pose()


func _pose() -> void:
	# Down fast, up slower.
	var beat := sin(_phase + 0.45 * sin(_phase))
	var swing := lerpf(0.05, lerpf(0.24, 0.62, _power), _open) * beat
	var up := lerpf(0.11, 0.02, _open) + swing
	var back := (-0.62 if showing else lerpf(0.0, -0.42, _open)) - 0.16 * _open * cos(_phase) * _power
	for i in _hinges.size():
		var side := -1.0 if i == 0 else 1.0
		var b := Basis(Vector3.BACK, up * side) * Basis(Vector3.UP, back * side)
		# Magic: open they are half as big again.
		_hinges[i].basis = b.scaled(Vector3.ONE * lerpf(1.18, 1.6, _open))
