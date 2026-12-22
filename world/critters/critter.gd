class_name Critter
extends Node3D
## One of the 100 hidden critters (docs/CRITTERS_PLAN.md; its rules are in CritterSpots).
##
## Out in the open it idles where it lives and calls every few seconds: walking up to it
## (close enough, and with it on screen) finds it. One that needs something first (a meow,
## a sit, a nap, a dance, a ride) or whose time of day it isn't stays tucked away: a
## rustling tuft or bubbles show where, Zzz if it's asleep, and a little word says what
## to do once she's close. Every meow is answered by every hiding critter within 30 m
## with its call and a puff of notes drawn on top of everything.
##
## Found: it pops out with a hop and a spin, her photo of it goes into the Critter Book
## (Game.find_critter) and it's a friend from then on: it says hello with hearts when she
## comes by, and she can pet it.

enum State { HIDING, REVEAL, FRIEND }

## Past this it stops moving (the sea's big ones a bit further).
const SLEEP_DIST := 48.0
const SONAR := 30.0
const SONAR_EASY := 45.0
const REVEAL_SECS := 1.3
## How long a need has to be kept up before it comes out.
const HOLD := {"sit": 1.2, "nap": 2.0, "play": 0.3, "emote": 0.6}
## The needs that get a picture bubble over it (CritterHints draws them).
const HINTS := ["meow", "sit", "nap", "play", "ride", "emote:wave", "emote:dance", "emote:sit",
	"emote:roll", "emote:purr", "all"]
## How near she has to be to see what time it comes out (when it's asleep).
const TIME_HINT := 12.0

var critter_id := ""
## What she could do just now to bring it out, as a picture over it (CritterHints):
## one of HINTS, "time:night" (or day, sunset) while it sleeps, or "" for nothing.
var hint := ""
## Built on a worker thread by whoever places it (else here, on the spot).
var model: Node3D
## Swims (or flies) round in a circle this wide about where it was placed.
var swim_radius := 0.0
## Sits up on a climb: she has to be up there too.
var perched := false
## How far it sinks into the water (a share of its height).
var sink := 0.0
## The climb platform it sits on, if any. The Wizard's Tower conjures its floors as she
## climbs, so until that floor appears the critter waits out of sight too.
var perch_on: ClimbPlatform

var info: Dictionary
var rule: Dictionary
var state := State.HIDING
var _player: KittenPlayer
var _dn: DayNight
var _parts: Array = []        # [part node, its rest transform, its name]
var _t := 0.0
var _phase := 0.0
var _call_in := 2.0
var _meow_at := -100.0
var _emote := ""
var _emote_at := -100.0
var _hold := 0.0
var _anim_t := 0.0
var _excite := 0.0
var _hello_cd := 0.0
var _radius := 3.0
var _height := 0.5
var _center := Vector3.ZERO
var _swim_a := 0.0
var _yaw := 0.0
var _was_hidden := true
var _lift := 0.0
var _tell: Node3D
var _tell_rest := Vector3.ZERO
var _zzz: Label3D
var _notes: Node3D
var _notes_t := 10.0
var _hearts: CPUParticles3D
var _pet: CritterPet
var _shadow: MeshInstance3D
var _shadow_scale := Vector3.ONE
## Where the shadow lies when the critter faces forward, the ground's up there, and how
## far it was turned last (it turns with the critter, and shrinks as it pops out).
var _shadow_rest := Transform3D.IDENTITY
var _shadow_up := Vector3.UP
var _shadow_turn := 0.0

static var _note_mesh: ArrayMesh
const SHADOW_SHADER := preload("res://world/critters/critter_shadow.gdshader")
static var _shadow_mat: ShaderMaterial
var _fluffy := false
var _fluff_wait := 0.0


func _ready() -> void:
	# Moved in _process, so not physics-interpolated (that would lag a tick).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("critters")
	info = CritterCatalog.by_id(critter_id)
	rule = CritterSpots.spot(critter_id)
	_phase = float(absi(hash(critter_id)) % 1000) * 0.01
	_call_in = 1.0 + fmod(_phase, 4.0)
	_swim_a = _phase
	if model == null:
		model = CritterModels.build(critter_id)
	add_child(model)
	_height = maxf(0.2, float(model.get_meta("height", 0.5)))
	var shape := model.get_node_or_null("Shape")
	if shape:
		for c in shape.get_children():
			_parts.append([c, (c as Node3D).transform, String(c.name)])
	var size := float(info.get("size", 0.5))
	var far := 55.0 + size * 7.0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var g := mi as GeometryInstance3D
		g.visibility_range_end = far
		g.visibility_range_end_margin = 6.0
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if size < 1.0:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if rule.has("prop"):
		var pr := CritterPlaces.prop(str(rule.prop))
		add_child(pr[0] as Node3D)
		_lift = float(pr[1])
	model.position.y = _base_y()
	_center = position
	_yaw = rotation.y
	if size < 1.0:
		_make_shadow()
	var need := need_of()
	# How close she has to come to find it: right up to it (about its own size
	# from its middle, a little more up on a perch or out at sea on a ride).
	var base := 6.0 if need == "ride" or swim_radius > 0.0 else (2.0 if perched else 1.4)
	_radius = float(rule.get("r", base + size * 0.6))
	_build_tell()
	_hearts = Seat.make_hearts()
	_hearts.position = Vector3.UP * (_lift + _height + 0.2)
	add_child(_hearts)
	_notes = _make_notes()
	add_child(_notes)
	if Game.has_critter(critter_id):
		_become_friend()
	_hook_up.call_deferred()


func _hook_up() -> void:
	if not is_inside_tree():
		return
	_player = get_tree().get_first_node_in_group("player") as KittenPlayer
	_dn = get_tree().get_first_node_in_group("day_night") as DayNight
	if _player:
		_player.meowed.connect(_on_meow)
		_player.emoted.connect(_on_emote)
	_lay_shadow()


## A soft dark patch on the ground under it: small critters cast no real shadow
## (that's cheaper on the tablet), and without one they look like they float.
func _make_shadow() -> void:
	var at := str(rule.get("at", ""))
	if swim_radius > 0.0 or sink > 0.0 or bool(rule.get("water", false)) or at.begins_with("water"):
		return
	if _shadow_mat == null:
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = SHADOW_SHADER
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_shadow = MeshInstance3D.new()
	_shadow.name = "Shadow"
	_shadow.mesh = plane
	_shadow.material_override = _shadow_mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.visibility_range_end = 36.0
	var foot: Vector2 = model.get_meta("foot", Vector2(_height, _height))
	var mid: Vector2 = model.get_meta("foot_at", Vector2.ZERO)
	_shadow_scale = Vector3(maxf(foot.x * 1.5 + 0.2, 0.36), 1.0, maxf(foot.y * 1.35 + 0.2, 0.36))
	_shadow.scale = _shadow_scale
	_shadow.position = Vector3(mid.x, _lift + 0.03, mid.y)
	# Fainter under one that hovers (a firefly, a butterfly).
	_shadow.transparency = clampf(float(model.get_meta("bottom", 0.0)) / 1.2, 0.0, 0.7)
	add_child(_shadow)
	_shadow_rest = _shadow.transform


## Lies the shadow along the ground (a slope), once the world is there to look at.
func _lay_shadow() -> void:
	if _shadow == null or _lift > 0.0 or perched or not is_inside_tree():
		return
	var top := _shadow.global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 1.2, Layers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var n: Vector3 = hit.normal
	if n.y < 0.5:
		return
	var fwd := global_transform.basis.z
	var x := n.cross(fwd).normalized()
	_shadow.global_transform = Transform3D(Basis(x * _shadow_scale.x, n, x.cross(n) * _shadow_scale.z), (hit.position as Vector3) + n * 0.03)
	_shadow_rest = _shadow.transform
	_shadow_up = _shadow_rest.basis.y.normalized()


func _follow_shadow() -> void:
	if _shadow.visible != model.visible:
		_shadow.visible = model.visible
	var turn := model.rotation.y
	if state == State.REVEAL or absf(turn - _shadow_turn) > 0.01:
		_shadow_turn = turn
		var b := Basis(_shadow_up, turn) * _shadow_rest.basis
		_shadow.transform = Transform3D(b * maxf(model.scale.x, 0.01), _shadow_rest.origin)


## What she has to do before it comes out (see CritterSpots.SPOTS).
func need_of() -> String:
	return str(rule.get("need", ""))


## Its legendary quest's tokens are all touched (or it has none).
func quest_ready() -> bool:
	var pr := CritterSpots.quest_progress(critter_id)
	return pr.x >= pr.y


func found() -> bool:
	return state != State.HIDING


## Where it stands now (swimmers move): its middle, for camera and distance checks.
func middle() -> Vector3:
	return global_position + Vector3.UP * (_lift + _height * (0.5 - sink))


## Where the model rests: up on its prop, or down in the water.
func _base_y() -> float:
	return _lift - sink * _height


func height() -> float:
	return _height


## How close she has to be.
func find_radius() -> float:
	return _radius


## Where its picture bubble floats: just over its head.
func hint_point() -> Vector3:
	return global_position + Vector3.UP * (_lift + maxf(_height, 0.5) + 0.55)


## Puts it somewhere else (the Wizard's Tower climb is new every visit).
func move_to(xf: Transform3D) -> void:
	transform = xf
	_center = xf.origin
	_yaw = xf.basis.get_euler().y
	_tell_rest = Vector3.ZERO


# ---------------------------------------------------------------------------
# Every frame
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _player == null:
		return
	if perch_on != null:
		var up := is_instance_valid(perch_on) and perch_on.is_visible_in_tree()
		if visible != up:
			visible = up
		if not up:
			hint = ""
			return
	if swim_radius > 0.0:
		_swim(delta)
	var d := middle().distance_to(_player.global_position + Vector3.UP * 0.4)
	_notes_t += delta
	_update_notes()
	if d > SLEEP_DIST + swim_radius + float(info.get("size", 0.5)) and state != State.REVEAL:
		hint = ""
		return
	_t += delta
	_hello_cd -= delta
	_excite = maxf(0.0, _excite - delta)
	_animate()
	_fluff_wait -= delta
	if _fluff_wait <= 0.0:
		_fluff_wait = 0.2
		_groom()
	match state:
		State.HIDING:
			_seek(delta, d)
		State.REVEAL:
			_reveal(delta)
		State.FRIEND:
			_friend(d)
	if _shadow:
		_follow_shadow()


## Its fluff is only drawn while it's near enough to see: every layer costs a little. The
## fur itself gets shorter with the distance, so there is nothing to see of the change.
func _groom() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var lens := tan(deg_to_rad(cam.fov) * 0.5)
	var far := cam.global_position.distance_to(global_position) * lens / maxf(float(model.get_meta("scale", 1.0)), 0.01)
	var near := far < (9.5 if _fluffy else 8.5) and visible
	if near != _fluffy:
		_fluffy = near
		CritterKit.fluff_up(model, near)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Its time of day (any, if it doesn't mind).
func time_ok() -> bool:
	var when := str(rule.get("when", ""))
	if when == "" or _dn == null:
		return true
	match when:
		"day":
			return _dn.phase == DayNight.Phase.DAY
		"sunset":
			return _dn.phase == DayNight.Phase.SUNSET
		"night":
			return _dn.phase == DayNight.Phase.NIGHT
	return true


## Out in the open while hiding (walk up to it), rather than tucked away.
func shows() -> bool:
	if not time_ok():
		return false
	var need := need_of()
	if need == "quest":
		return quest_ready() and str(CritterSpots.quest(critter_id).get("then", "")) == ""
	return need == "" or need == "ride"


## How close a need has to be done (a seat or a slide nearby counts).
func _reach() -> float:
	return maxf(_radius * 2.2, 7.0)


## Playing on something: the slide, a swing, riding or pushing the roundabout,
## the dance stage, or bouncing on a trampoline (a plain jump isn't playing).
static func is_playing(p: KittenPlayer) -> bool:
	var act := p.activity
	if act is SlideRide or act is Swing or act is DanceStage:
		return true
	if act == null and p.floor_collider() is Roundabout:
		return true
	return Time.get_ticks_msec() / 1000.0 - p.played_at < 1.5


## How far her playing is from it: from her, or from what she plays on (a long
## slide carries her well away from where it starts).
func _play_dist(d: float) -> float:
	var act := _player.activity
	if act == null:
		return d
	var best := minf(d, act.global_position.distance_to(middle()))
	var host := act.get_parent() as Node3D
	if host:
		best = minf(best, host.global_position.distance_to(middle()))
	return best


func _need_ok(need: String, d: float) -> bool:
	var act := _player.activity
	match need:
		"":
			return true
		"meow":
			return _now() - _meow_at < 4.0 and d < _reach()
		"sit":
			return act is Seat and d < _reach()
		"nap":
			return act is Bed and d < _reach()
		"play":
			return is_playing(_player) and _play_dist(d) < _reach()
		"ride":
			return act is Dolphin and d < _radius
		"all":
			var others := Game.critters.size() - (1 if Game.has_critter(critter_id) else 0)
			return others >= CritterCatalog.ALL.size() - 1 and d < _reach()
		"quest":
			var then := str(CritterSpots.quest(critter_id).get("then", ""))
			return quest_ready() and (then == "" or _need_ok(then, d))
	if need.begins_with("emote:"):
		var e := need.substr(6)
		return (_player.active_emote == e or (_emote == e and _now() - _emote_at < 4.0)) and d < _reach()
	return false


func _seek(delta: float, d: float) -> void:
	var show := shows()
	var awake := time_ok()
	var need := need_of()
	var quest_wait := need == "quest" and not quest_ready()
	model.visible = show
	_tell.visible = not show and awake and not quest_wait
	_zzz.visible = not show and not awake and not quest_wait
	if _tell.visible:
		_tell.position = _tell_rest + Vector3(sin(_t * 40.0), 0.0, cos(_t * 33.0)) * 0.03 * _excite
	# Its call now and then (Zzz: a little snore instead).
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = randf_range(4.0, 8.0)
		if d < 28.0 and not quest_wait:
			if awake:
				call_out()
			else:
				Sfx.play("purr", middle(), 1.6, -10.0)
	if show:
		# (One ray from the camera, so only once she is close enough to find it.)
		var met := _player.activity is Dolphin if need == "ride" else (d < _radius and _on_screen())
		if d < _radius and met:
			start_reveal()
		hint = "ride" if need == "ride" and d < _radius * 1.8 and not met else ""
		return
	var ok := awake and _need_ok(need, d)
	if ok:
		_hold += delta
		var key := need.get_slice(":", 0)
		if need == "quest":
			key = str(CritterSpots.quest(critter_id).get("then", "")).get_slice(":", 0)
		if _hold >= float(HOLD.get(key, 0.0)):
			start_reveal()
	else:
		_hold = 0.0
	var word := need
	if need == "quest":
		word = str(CritterSpots.quest(critter_id).get("then", ""))
	if quest_wait or ok:
		hint = ""
	elif not awake:
		hint = "time:" + str(rule.get("when", "")) if d < TIME_HINT else ""
	else:
		hint = word if d < _reach() * 1.2 and HINTS.has(word) else ""


## On screen and not behind a wall: one ray from the camera.
func _on_screen() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var at := middle()
	if not cam.is_position_in_frustum(at):
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, at, Layers.WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(at) < _height + 0.6


## Its own sound, from where it is.
func call_out(louder := false) -> void:
	var c := CritterSpots.call_of(critter_id)
	Sfx.play(str(c[0]), middle(), float(c[1]) * randf_range(0.95, 1.05), 0.0 if louder else -4.0)
	_excite = 1.0


# ---------------------------------------------------------------------------
# Found!
# ---------------------------------------------------------------------------

func start_reveal() -> void:
	if state != State.HIDING:
		return
	_was_hidden = not model.visible
	state = State.REVEAL
	_anim_t = 0.0
	model.visible = true
	_tell.visible = false
	_zzz.visible = false
	hint = ""
	Game.find_critter(critter_id)
	Sfx.play("shutter")
	Sfx.play("sparkle", middle(), 1.1)
	call_out(true)
	_hearts.restart()
	Game.hit_stop(0.05, 0.3)
	Game.rumble(0.25, 0.35, 0.15)
	if _player:
		_player.kitten.set_face(Kitten.Face.HAPPY, 3.0)
		if _player.activity == null:
			_player.celebrate()
	var p := _player
	get_tree().create_timer(1.8).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(p):
			CritterRewards.after_find(self, p))


func _reveal(delta: float) -> void:
	_anim_t += delta
	var k := clampf(_anim_t / REVEAL_SECS, 0.0, 1.0)
	var size := float(info.get("size", 0.5))
	var hop := sin(PI * minf(1.0, k * 1.3)) * clampf(0.6 / maxf(size, 0.4), 0.15, 0.7) * minf(size, 1.5)
	model.position.y = _base_y() + hop
	model.rotation.y = TAU * smoothstep(0.08, 0.85, k)
	var s := UiTheme.ease_out_back(minf(1.0, _anim_t / 0.4)) if _was_hidden else 1.0 + 0.12 * sin(PI * minf(1.0, k * 2.0))
	model.scale = Vector3.ONE * maxf(0.01, s)
	_excite = 1.0
	if k >= 1.0:
		_become_friend()


func _become_friend() -> void:
	state = State.FRIEND
	model.visible = true
	model.scale = Vector3.ONE
	model.rotation.y = 0.0
	model.position.y = _base_y()
	_tell.visible = false
	_zzz.visible = false
	hint = ""
	if _pet == null and swim_radius <= 0.0 and need_of() != "ride":
		_pet = CritterPet.new()
		_pet.critter = self
		_pet.zone_radius = 0.9 + float(info.get("size", 0.5)) * 0.45
		_pet.prompt_height = _lift + _height + 0.6
		add_child(_pet)


func _friend(d: float) -> void:
	var near := d < 6.0 and (_player.activity == null or _player.activity is CritterPet)
	var want := 0.0
	if near:
		# It looks at her, and says hello when she comes by.
		var to := to_local(_player.global_position)
		want = atan2(to.x, to.z)
		if _hello_cd <= 0.0:
			_hello_cd = 12.0
			call_out()
			_hearts.restart()
	elif d > 10.0:
		_hello_cd = minf(_hello_cd, 0.0)
	model.rotation.y = lerp_angle(model.rotation.y, want, 0.06 if near else 0.03)
	# Being petted: a little bounce.
	model.position.y = _base_y() + absf(sin(_t * 9.0)) * 0.08 * maxf(0.0, _excite - 1.0)


## Petted: a happy wiggle, its call and hearts.
func petted() -> void:
	_excite = 2.0
	_anim_t = 0.0
	call_out(true)
	_hearts.restart()


# ---------------------------------------------------------------------------
# Moving
# ---------------------------------------------------------------------------

func _swim(delta: float) -> void:
	var size := float(info.get("size", 1.0))
	var speed := clampf(1.0 + size * 0.22, 1.0, 4.5)
	_swim_a += delta * speed / swim_radius
	var dir := Vector3(-sin(_swim_a), 0.0, cos(_swim_a))
	position = _center + Vector3(cos(_swim_a), 0.0, sin(_swim_a)) * swim_radius
	position.y = _center.y + sin(_t * 1.3 + _phase) * 0.06 * minf(size, 3.0)
	rotation.y = atan2(dir.x, dir.z)


## Breathing, a looking-about head, a wagging tail and flapping wings (each part turns
## about its own middle). Quicker and bigger while it's excited.
func _animate() -> void:
	var t := _t + _phase
	var ex := minf(_excite, 1.0)
	for e: Array in _parts:
		var n := e[0] as Node3D
		var rest: Transform3D = e[1]
		var turn := Basis.IDENTITY
		match str(e[2]):
			"body":
				var b := 1.0 + 0.025 * sin(t * 2.3)
				n.transform = Transform3D(rest.basis * Basis.from_scale(Vector3(1.0, b, 1.0)), rest.origin)
				continue
			"head":
				turn = Basis(Vector3.UP, sin(t * 0.7) * 0.2 * (1.0 - ex) + sin(t * 9.0) * 0.12 * ex) * Basis(Vector3.RIGHT, sin(t * 2.1) * 0.06)
			"tail":
				turn = Basis(Vector3.UP, sin(t * lerpf(4.0, 14.0, ex)) * lerpf(0.18, 0.4, ex))
			"wing_l":
				turn = Basis(Vector3.FORWARD, sin(t * lerpf(3.0, 22.0, ex)) * lerpf(0.06, 0.5, ex))
			"wing_r":
				turn = Basis(Vector3.FORWARD, -sin(t * lerpf(3.0, 22.0, ex)) * lerpf(0.06, 0.5, ex))
			_:
				continue
		n.transform = Transform3D(rest.basis * turn, rest.origin)


# ---------------------------------------------------------------------------
# Meow sonar
# ---------------------------------------------------------------------------

func _on_meow() -> void:
	if not is_inside_tree() or _player == null:
		return
	_meow_at = _now()
	var d := middle().distance_to(_player.global_position)
	var reach := SONAR_EASY if Game.is_easy_mode() else SONAR
	if d > reach + swim_radius:
		return
	if need_of() == "quest" and not quest_ready() and state == State.HIDING:
		return
	# It answers a moment later, the further the later.
	get_tree().create_timer(0.25 + d / 40.0).timeout.connect(_answer)


func _answer() -> void:
	if not is_inside_tree():
		return
	if state == State.HIDING and not time_ok():
		Sfx.play("purr", middle(), 1.6, -6.0)
		return
	call_out(true)
	if state == State.FRIEND:
		_hearts.restart()
	elif state == State.HIDING:
		_notes_t = 0.0


func _on_emote(id: String) -> void:
	_emote = id
	_emote_at = _now()


## Three notes that rise from where it hides, drawn over walls and trees.
func _make_notes() -> Node3D:
	if _note_mesh == null:
		var mk := MeshKit.new()
		mk.sphere(Transform3D(Basis.from_scale(Vector3(1.25, 0.95, 0.3)), Vector3.ZERO), 0.12, Color.WHITE, 4, 10)
		mk.box(Transform3D(Basis.IDENTITY, Vector3(0.13, 0.24, 0.0)), Vector3(0.035, 0.5, 0.03), Color.WHITE)
		mk.box(Transform3D(Basis(Vector3.BACK, -0.5), Vector3(0.21, 0.42, 0.0)), Vector3(0.16, 0.06, 0.03), Color.WHITE)
		_note_mesh = mk.commit()
	var root := Node3D.new()
	root.name = "Notes"
	root.visible = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.86, 0.32)
	mat.render_priority = 10
	var s := clampf(0.8 + _height * 0.4, 1.0, 3.0)
	for k in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = _note_mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * s
		root.add_child(mi)
	return root


func _update_notes() -> void:
	var k := _notes_t / 1.5
	_notes.visible = k < 1.0
	if not _notes.visible:
		return
	_notes.position = (_tell.position if _tell.visible else Vector3.UP * _height * 0.6) + Vector3.UP * 0.3
	var i := 0
	for mi: MeshInstance3D in _notes.get_children():
		var kk := clampf(k * 1.3 - float(i) * 0.15, 0.0, 1.0)
		mi.position = Vector3((float(i) - 1.0) * 0.45 + sin(kk * 6.0 + float(i)) * 0.15, kk * 2.2 + float(i) * 0.2, 0.0) * mi.scale.x
		mi.transparency = clampf(smoothstep(0.55, 1.0, kk) + (1.0 - smoothstep(0.0, 0.12, kk)), 0.0, 1.0)
		i += 1


# ---------------------------------------------------------------------------
# Tells
# ---------------------------------------------------------------------------

func _build_tell() -> void:
	var size := float(info.get("size", 0.5))
	var place := str(info.get("place", ""))
	var at := str(rule.get("at", ""))
	var wet := place == "whisker_sea" or at.begins_with("water") or bool(rule.get("water", false))
	_tell = Node3D.new()
	_tell.name = "Tell"
	if wet:
		var b := CPUParticles3D.new()
		b.amount = 6
		b.lifetime = 1.4
		b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		b.emission_sphere_radius = 0.3 + size * 0.15
		b.direction = Vector3.UP
		b.spread = 12.0
		b.gravity = Vector3(0, 0.5, 0)
		b.initial_velocity_min = 0.2
		b.initial_velocity_max = 0.5
		b.scale_amount_min = 0.6
		b.scale_amount_max = 1.2
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		sm.radial_segments = 8
		sm.rings = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.85, 0.96, 1.0, 0.8)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.material = mat
		b.mesh = sm
		_tell.add_child(b)
		_tell.position = Vector3.UP * 0.05
	else:
		# A little leafy tuft in the island's colours, which shakes when it calls.
		var col: Color = Color(0.42, 0.74, 0.36)
		match place:
			"snowy_peaks":
				col = Color(0.9, 0.95, 1.0)
			"candy_clouds":
				col = Color(1.0, 0.72, 0.86)
			"wizards_tower":
				col = Color(0.56, 0.5, 0.86)
			"sky_castle":
				col = Color(0.98, 0.96, 1.0)
			"fairy_ballet":
				col = Color(0.96, 0.7, 0.9)
		var r := clampf(0.18 + size * 0.22, 0.22, 0.7)
		var mk := MeshKit.new()
		for k in 4:
			var a := TAU * k / 4.0 + 0.4
			var off := Vector3(cos(a), 0.0, sin(a)) * r * 0.6 if k < 3 else Vector3.ZERO
			mk.sphere(Transform3D(Basis.IDENTITY, off + Vector3.UP * r * (0.55 if k < 3 else 0.95)), r * (0.75 if k < 3 else 0.7), col.lerp(Color.WHITE, 0.08 * k), 4, 8, 0.2, float(k))
		var mi := mk.make_instance(_tell, "Tuft", false)
		mi.visibility_range_end = 50.0
	_tell_rest = _tell.position
	add_child(_tell)
	_zzz = Label3D.new()
	_zzz.text = "Zzz"
	UiTheme.tag3d(_zzz, 0.32, 30.0)
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.modulate = Color(0.72, 0.8, 1.0)
	_zzz.outline_modulate = Color(0.16, 0.18, 0.42)
	_zzz.position = Vector3.UP * (0.5 + size * 0.3)
	_zzz.visible = false
	add_child(_zzz)
