class_name CritterModels
extends RefCounted
## Builds any of the 100 critters by id: the recipes live in `world/critters/models/`,
## one file per place. Safe on a worker thread.


## The critter's model, scaled to its size in the catalog: a Node3D called "Model"
## whose children are its parts (body, head, tail, wing_l, wing_r), each turning about
## its own middle. Meta: "height", "bottom", "scale" and "verts".
static func build(id: String) -> Node3D:
	var info := CritterCatalog.by_id(id)
	var k := CritterKit.new(id)
	if not (CrittersMeadow.make(id, k) or CrittersBeach.make(id, k) or CrittersForest.make(id, k)
			or CrittersCandy.make(id, k) or CrittersSnow.make(id, k) or CrittersTower.make(id, k)
			or CrittersFairy.make(id, k) or CrittersJungle.make(id, k) or CrittersSky.make(id, k)
			or CrittersSea.make(id, k)):
		push_warning("No model for critter '%s'" % id)
		k.round_body({"col": Color(0.8, 0.8, 0.85)})
	var node := k.finish(info.get("size", 1.0))
	node.set_meta("verts", k.vertex_count())
	return node


## A cancelled load can leave worker-built nodes outside the scene tree.
## Dropping a Dictionary of Nodes does not free them.
static func free_unplaced(models: Dictionary) -> void:
	for m: Node3D in models.values():
		if is_instance_valid(m) and m.get_parent() == null:
			m.free()
	models.clear()
