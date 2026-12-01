@tool
class_name MagicPortal
extends Area3D
## A swirling magic ring. Walking through it pops her out of its partner
## portal (Wizard's Tower), with a sparkle and a chime.

@export var partner: MagicPortal
@export var color := Color(0.65, 0.45, 1.0)

var _cooldown := 0.0
var _ring: Node3D


func _ready() -> void:
	# Moved or animated in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = 0
	collision_mask = Layers.PLAYER
	monitorable = false
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var segs := 24
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		var c := color if k % 2 == 0 else color.lightened(0.4)
		mk.cylinder(Transform3D(BuiltLandmark.basis_y(Vector3(cos(a1) - cos(a0), sin(a1) - sin(a0), 0)), Vector3(cos(a0), sin(a0), 0) * 1.3), 0.12, 0.12, (Vector3(cos(a1), sin(a1), 0) - Vector3(cos(a0), sin(a0), 0)).length() * 1.3, 6, c, false)
	var mesh := mk.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	mesh.surface_set_material(0, mat)
	_ring = MeshInstance3D.new()
	(_ring as MeshInstance3D).mesh = mesh
	# Built round its own centre so it spins in place (not round the floor).
	_ring.position.y = 1.5
	add_child(_ring, false, Node.INTERNAL_MODE_BACK)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.2
	dm.bottom_radius = 1.2
	dm.height = 0.02
	disc.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(color.r, color.g, color.b, 0.35)
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	disc.material_override = dmat
	disc.rotation.x = PI * 0.5
	disc.position.y = 1.5
	add_child(disc, false, Node.INTERNAL_MODE_BACK)
	var cs := CollisionShape3D.new()
	var sp := CylinderShape3D.new()
	sp.radius = 0.9
	sp.height = 2.6
	cs.shape = sp
	cs.position.y = 1.3
	add_child(cs, false, Node.INTERNAL_MODE_BACK)
	if Engine.is_editor_hint():
		return
	body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _ring:
		_ring.rotation.z += delta * 1.5


func _on_body(b: Node) -> void:
	var p := b as KittenPlayer
	if p == null or partner == null or _cooldown > 0.0 or p.activity:
		return
	_cooldown = 1.5
	partner._cooldown = 1.5
	var out := partner.global_transform.basis.z
	p.place_at(partner.global_position + out * 1.6 + Vector3.UP * 0.2, atan2(out.x, out.z))
	p.celebrate()
	Sfx.play("sparkle", partner.global_position)
