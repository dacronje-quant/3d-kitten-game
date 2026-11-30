@tool
class_name BadgeWall
extends Node3D
## Wooden trophy plaque mounted inside the cottage showing 9 circular badges
## (one for each Rescuable Hidden Kitten). Dim bronze when locked; glowing gold
## with a coloured gem once earned.

const GEM_COLORS: Array[Color] = [
	Color(1.0, 0.55, 0.68), Color(0.35, 0.8, 1.0), Color(0.45, 0.9, 0.58),
	Color(1.0, 0.72, 0.85), Color(0.7, 0.9, 1.0), Color(0.72, 0.52, 1.0),
	Color(1.0, 0.65, 0.82), Color(0.98, 0.76, 0.3), Color(0.42, 0.55, 1.0),
]


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint() and not Game.badge_unlocked.is_connected(_on_badge_unlocked):
		Game.badge_unlocked.connect(_on_badge_unlocked)


func _exit_tree() -> void:
	if not Engine.is_editor_hint() and is_instance_valid(Game) and Game.badge_unlocked.is_connected(_on_badge_unlocked):
		Game.badge_unlocked.disconnect(_on_badge_unlocked)


func _on_badge_unlocked(_id: String, _t: String, _s: String) -> void:
	_rebuild()


func _rebuild() -> void:
	for c in get_children(true):
		if c.has_meta("_built"):
			remove_child(c)
			c.queue_free()
	var mk := MeshKit.new()
	mk.jitter = 0.0
	var wood := Color(0.66, 0.46, 0.3)
	var trim := Color(0.95, 0.8, 0.42)
	mk.box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(1.15, 1.05, 0.06), wood)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.54, 0.01)), Vector3(1.22, 0.08, 0.08), trim)
	mk.box(Transform3D(Basis.IDENTITY, Vector3(0, -0.54, 0.01)), Vector3(1.22, 0.08, 0.08), trim)

	var gold_mk := MeshKit.new()
	gold_mk.jitter = 0.0
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	for i in RescueKitten.BADGE_ORDER.size():
		var col_i := i % 3
		var row_i := i / 3
		var pos := Vector3((col_i - 1) * 0.34, (1 - row_i) * 0.30, 0.05)
		var earned := not Engine.is_editor_hint() and Game.badges.has(RescueKitten.BADGE_ORDER[i])
		if earned:
			gold_mk.cylinder(Transform3D(b, pos), 0.125, 0.125, 0.04, 14, Color(1.0, 0.82, 0.25))
			gold_mk.sphere(Transform3D(Basis.IDENTITY, pos + Vector3(0, 0, 0.03)), 0.065, GEM_COLORS[i % GEM_COLORS.size()], 4, 8)
		else:
			mk.cylinder(Transform3D(b, pos), 0.115, 0.115, 0.03, 12, Color(0.42, 0.34, 0.3))

	var base_mi := mk.make_instance(self, "Board")
	base_mi.set_meta("_built", true)
	var gm := gold_mk.commit()
	if gm.get_surface_count() > 0:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.85, 0.4)
		mat.emission_energy_multiplier = 0.45
		gm.surface_set_material(0, mat)
		var gi := MeshInstance3D.new()
		gi.name = "EarnedBadges"
		gi.mesh = gm
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.set_meta("_built", true)
		add_child(gi)
