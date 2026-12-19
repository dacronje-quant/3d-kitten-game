class_name KittenCrowd
extends Node3D
## Fills an island with randomly made kittens so it feels lively. Every
## kitten gets a random natural coat (or a playful twist on a real breed, and
## now and then a sparkly special coat), a name tag, sometimes an outfit, and
## the roaming brain in NpcKitten: they stroll, nap, zoom about, play chase,
## and come over when she meows.
##
## A fresh crowd is rolled every time the island loads (unless `seed` is set).
## Kittens are spawned one per frame so loading never hitches all at once.

@export var count := 5
## Where they roam: a circle of this radius round the node (local x, z).
@export var radius := 26.0
## Places they keep out of: (x, z, radius) circles, local to this node.
@export var avoid: Array[Vector3] = []
## Lowest ground they walk on, above this node (keeps them out of the sea).
@export var min_height := 0.45
## 0 = a new random crowd every visit.
@export var seed := 0
@export_range(0.0, 1.0) var outfit_chance := 0.65

const NAMES := ["Mittens", "Pumpkin", "Biscuit", "Cocoa", "Pebbles", "Noodle", "Muffin", "Ziggy", "Luna", "Toffee",
	"Pickle", "Waffles", "Sprinkles", "Bean", "Clover", "Marble", "Nugget", "Pippin", "Sushi", "Taco", "Maple",
	"Peaches", "Olive", "Bubbles", "Cupcake", "Socks", "Whiskers", "Tinker", "Pudding", "Jellybean", "Coco",
	"Sunny", "Hazel", "Poppy", "Domino", "Snickers", "Button", "Fudge", "Kiwi", "Momo", "Dumpling", "Ginger",
	"Smudge", "Twinkle", "Paws", "Ollie", "Rosie", "Truffle", "Mango", "Fluffy", "Tofu", "Bramble", "Sprout"]

var kittens: Array[NpcKitten] = []
var min_y := -INF
var _rng := RandomNumberGenerator.new()
var _decor: MeadowDecor
var _elbow_room := SphereShape3D.new()   # (half a metre round her)


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if seed != 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	min_y = global_position.y + min_height
	_spawn_all.call_deferred()


func _spawn_all() -> void:
	# Let the terrain finish building first.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var names: Array = NAMES.duplicate()
	for i in count:
		if not is_inside_tree():
			return
		var p := random_point(Vector3.INF, 0.0)
		if p == Vector3.INF:
			continue
		var name_i := _rng.randi() % names.size()
		var breed := random_breed()
		var outfit := random_outfit()
		# Sailing away can unload this crowd while the coat is building.
		# Only create the node once we can give it a parent.
		await Kitten.warm(breed)
		if not is_inside_tree():
			return
		var k := NpcKitten.new()
		k.mode = NpcKitten.Mode.ROAM
		k.crowd = self
		k.display_name = names[name_i]
		names.remove_at(name_i)
		k.name = "Crowd_" + k.display_name
		k.breed = breed
		k.outfit = outfit
		k.rotation.y = _rng.randf() * TAU
		add_child(k)
		k.global_position = p
		kittens.append(k)
		await get_tree().process_frame


## A natural random coat, a twist on a real breed, or (rarely) a special skin.
func random_breed() -> KittenBreed:
	var b: KittenBreed
	if _rng.randf() < 0.5:
		b = KittenBreed.random(_rng)
	else:
		var paths := MagicMirror.breed_paths()
		var base := load(paths[_rng.randi() % paths.size()]) as KittenBreed
		b = base.varied(_rng, 0.6)
	b.size = clampf(b.size * _rng.randf_range(0.8, 1.05), 0.6, 1.4)
	if _rng.randf() < 0.07:
		b.skin = _rng.randi_range(1, 7) as KittenBreed.SkinType
	return b


func random_outfit() -> PackedStringArray:
	var out := PackedStringArray()
	if _rng.randf() > outfit_chance:
		return out
	var items := OutfitCatalog.items()
	var used := {}
	for k in _rng.randi_range(1, 2):
		for attempt in 10:
			var it: Dictionary = items[_rng.randi() % items.size()]
			if it.slot == OutfitCatalog.Slot.COAT or used.has(it.slot):
				continue
			used[it.slot] = true
			out.append(it.id)
			break
	return out


## A walkable spot (world space) inside the roam circle; near `around` if given.
## Returns Vector3.INF if none was found.
func random_point(around: Vector3, max_dist: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	for attempt in 24:
		var local: Vector2
		if around != Vector3.INF and max_dist > 0.0:
			var a := _rng.randf() * TAU
			var d := _rng.randf_range(2.0, max_dist)
			var l := to_local(around)
			local = Vector2(l.x, l.z) + Vector2(cos(a), sin(a)) * d
			if local.length() > radius:
				continue
		else:
			var a := _rng.randf() * TAU
			local = Vector2(cos(a), sin(a)) * sqrt(_rng.randf()) * radius
		var bad := false
		for c in avoid:
			if local.distance_to(Vector2(c.x, c.y)) < c.z:
				bad = true
				break
		if bad:
			continue
		var top := to_global(Vector3(local.x, 40.0, local.y))
		var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 80.0, Layers.WORLD | Layers.PLATFORM)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.8:
			continue
		var p: Vector3 = hit.position
		var col := hit.collider as Node
		if p.y < min_y or col == null or not (col.get_parent() is IslandTerrain):
			continue
		# Only open ground: nothing sitting on the spot or right beside it.
		if p.y > global_position.y + 12.0 or in_a_bush(p):
			continue
		var near := PhysicsShapeQueryParameters3D.new()
		near.shape = _elbow_room
		near.transform.origin = p + Vector3.UP * 0.7
		near.collision_mask = Layers.WORLD | Layers.PLATFORM
		near.exclude = [hit.rid]
		if not space.intersect_shape(near, 1).is_empty():
			continue
		return p
	return Vector3.INF


## Bushes and low branches stop nobody, but a kitten sitting in one can't be seen.
func in_a_bush(p: Vector3) -> bool:
	if _decor == null:
		for c in get_parent().get_children():
			if c is MeadowDecor:
				_decor = c
		if _decor == null:
			return false
	var l := _decor.to_local(p)
	for t in _decor.thick:
		if Vector2(l.x - t.x, l.z - t.y).length() < t.z + 0.35:
			return true
	return false


## Another roaming kitten that's free to play chase.
func pick_friend(me: NpcKitten) -> NpcKitten:
	var best: NpcKitten = null
	var best_d := 22.0
	for k in kittens:
		if k == me or not is_instance_valid(k) or k.act != NpcKitten.Act.REST:
			continue
		var d := k.global_position.distance_to(me.global_position)
		if d < best_d:
			best_d = d
			best = k
	return best
