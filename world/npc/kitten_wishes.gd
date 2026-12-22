class_name KittenWishes
extends Node
## Now and then a kitten near her wishes for something: a picture bubble over its head shows
## the button to press (the same bubbles as over hidden critters, CritterHints). A meow, a
## cuddle, or to be waved at, danced with, rolled about with. If she does it, the kitten is
## over the moon: hearts, a little dance, and three fish. Every third wish she grants, all
## the kittens around join in and dance.
##
## A wish she doesn't notice just fades away. Nobody minds.

const FIRST := 14.0
const EVERY := Vector2(12.0, 22.0)
const LASTS := 24.0
const NEAR := 3.0
const FAR := 13.0
const HEAR := 9.0
const PARTY := 3
## What they wish for. (The easy ones more often.)
const WISHES: Array[String] = ["meow", "meow", "meow", "pet", "pet", "pet", "emote:wave", "emote:dance", "emote:roll", "emote:sit"]

var player: KittenPlayer:
	set(v):
		player = v
		if player:
			player.meowed.connect(func() -> void: _did("meow"))
			player.emoted.connect(func(id: String) -> void: _did("emote:" + id))
var granted := 0
var wish: Wish
var _wait := FIRST
var _last := ""
var _bye: Callable


## What the bubble hangs on: CritterHints reads `hint` and `hint_point()`.
class Wish:
	extends Node3D
	var npc: NpcKitten
	var hint := ""
	var left := LASTS

	func _init(who: NpcKitten, what: String) -> void:
		npc = who
		hint = what
		add_to_group("wishes")

	func hint_point() -> Vector3:
		return global_position + Vector3.UP * 1.5 * npc.size


func _process(delta: float) -> void:
	if player == null:
		return
	if wish != null:
		if not is_instance_valid(wish) or not is_instance_valid(wish.npc):
			wish = null
			return
		wish.left -= delta
		if wish.left <= 0.0 or wish.npc.global_position.distance_to(player.global_position) > FAR + 8.0 or RaceArena.is_active():
			_end()
		else:
			wish.npc.wait_for_her()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.5
	if player.activity != null or player.has_overlay_open() or RaceArena.is_active() or SchoolArena.active != null:
		return
	var who := _pick()
	if who:
		make_wish(who, _choose())


func _choose() -> String:
	var w := WISHES[randi() % WISHES.size()]
	# (Not the same twice running.)
	while w == _last:
		w = WISHES[randi() % WISHES.size()]
	_last = w
	return w


## A kitten close by, in view, that isn't busy.
func _pick() -> NpcKitten:
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return null
	var all: Array[NpcKitten] = []
	for n in get_tree().get_nodes_in_group("npc_kittens"):
		var k := n as NpcKitten
		if k == null or not k.can_wish():
			continue
		var d := k.global_position.distance_to(player.global_position)
		if d < NEAR or d > FAR or absf(k.global_position.y - player.global_position.y) > 2.5:
			continue
		if cam.is_position_in_frustum(k.global_position + Vector3.UP * 0.6):
			all.append(k)
	return all.pick_random() if not all.is_empty() else null


func make_wish(who: NpcKitten, what: String) -> void:
	_end()
	wish = Wish.new(who, what)
	who.add_child(wish)
	who.kitten.meow()
	Sfx.play("meow", who.global_position + Vector3.UP, 1.45, -8.0)
	if what == "pet":
		_bye = func(_p: KittenPlayer) -> void: _did("pet")
		who.was_petted.connect(_bye)


func _end() -> void:
	if wish != null and is_instance_valid(wish):
		if _bye.is_valid() and is_instance_valid(wish.npc) and wish.npc.was_petted.is_connected(_bye):
			wish.npc.was_petted.disconnect(_bye)
		wish.queue_free()
		wish.remove_from_group("wishes")
	_bye = Callable()
	wish = null
	_wait = randf_range(EVERY.x, EVERY.y)


## She did something: is it what the kitten wished for?
func _did(what: String) -> void:
	if wish == null or not is_instance_valid(wish) or wish.hint != what:
		return
	var who := wish.npc
	if who.global_position.distance_to(player.global_position) > HEAR:
		return
	_end()
	granted += 1
	# (Once the kittens have done what they do anyway when she meows or waves.)
	_cheer.call_deferred(who, granted % PARTY == 0)


func _cheer(who: NpcKitten, party: bool) -> void:
	if not is_instance_valid(who):
		return
	who.rejoice(3.2)
	player.kitten.set_face(Kitten.Face.HAPPY, 2.5)
	Sfx.play("chime", null, 1.2, -6.0)
	Game.add_xp(10)
	Game.add_coins(3, false)
	for k in 3:
		HudFx.fly(who.global_position + Vector3.UP * (0.8 + 0.25 * k), 1, 0.12 * k)
	if not party:
		return
	Sfx.play("whee", null, 1.1, -6.0)
	var b := KittycornMagic.make_burst(60, 0.24)
	who.add_child(b)
	b.position = Vector3.UP * 1.4
	b.finished.connect(b.queue_free)
	b.emitting = true
	for n in get_tree().get_nodes_in_group("npc_kittens"):
		var k := n as NpcKitten
		if k and k != who and k.can_wish() and k.global_position.distance_to(who.global_position) < 14.0:
			k.rejoice(randf_range(3.5, 4.5))
