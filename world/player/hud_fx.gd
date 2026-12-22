class_name HudFx
extends Control
## The lively part of the HUD, on a layer of its own so that the counters needn't be drawn
## again for it: fish that were caught fly into the counter, which jumps and counts up when
## they land, and the FishFrenzy count bounces underneath with a ring that runs out.
## Draws nothing at all, and costs nothing, while nothing is going on.

const FLY := 0.55
## Most fish in the air at once. (The rest are counted all the same.)
const MOST := 24

static var live: HudFx
static var _in_air := 0

var hud: Hud
var _fish: Array[Dictionary] = []      # from, to, t, n, side
var _sparks: Array[Dictionary] = []    # at, v, t, col
var _shown := 0
var _pop := 0.0
var _in := 0.0
var _t := 0.0
var _busy := false


func _enter_tree() -> void:
	live = self
	_in_air = 0


func _exit_tree() -> void:
	if live == self:
		live = null
		_in_air = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `n` fish from a spot in the world to the counter, after `wait` seconds.
static func fly(from: Vector3, n := 1, wait := 0.0) -> void:
	if live == null or not live.is_visible_in_tree() or live._fish.size() >= MOST or RaceArena.is_active():
		return
	var cam := live.get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(from):
		return
	var at := cam.unproject_position(from)
	if not live.get_rect().grow(80.0).has_point(at):
		return
	live._fish.append({"from": at, "t": -wait, "n": n, "side": randf_range(-1.0, 1.0)})
	_in_air += n


## Fish that are counted but not there yet: the counter leaves them out until they land.
static func in_air() -> int:
	return _in_air


func _counter() -> Vector2:
	return hud.fish_spot() if hud else Vector2(60, 52)


func _process(delta: float) -> void:
	var count := FishFrenzy.combo if FishFrenzy.combo >= 3 else 0
	if _fish.is_empty() and _sparks.is_empty() and count == 0 and _in <= 0.0:
		if _busy:
			_busy = false
			queue_redraw()
		return
	_busy = true
	_t += delta
	for i in range(_fish.size() - 1, -1, -1):
		var f := _fish[i]
		f.t += delta
		if f.t >= FLY:
			_land(f)
			_fish.remove_at(i)
	for i in range(_sparks.size() - 1, -1, -1):
		var s := _sparks[i]
		s.t += delta
		s.at += s.v * delta
		s.v += Vector2(0.0, 520.0) * delta
		if s.t > 0.5:
			_sparks.remove_at(i)
	if count > 0:
		if count != _shown:
			_shown = count
			_pop = 1.0
		_in = minf(1.0, _in + delta * 5.0)
	else:
		_in = maxf(0.0, _in - delta * 4.0)
	_pop = maxf(0.0, _pop - delta * 4.5)
	queue_redraw()


func _land(f: Dictionary) -> void:
	_in_air = maxi(0, _in_air - int(f.n))
	if hud:
		hud.fish_landed()
	for k in 5:
		var a := randf() * TAU
		_sparks.append({"at": _counter(), "v": Vector2.from_angle(a) * randf_range(90.0, 230.0) + Vector2(0, -90), "t": 0.0,
			"col": [Color(1.0, 0.86, 0.36), Color(1, 1, 1), Color(1.0, 0.66, 0.30)][k % 3]})


func _draw() -> void:
	var goal := _counter()
	for s in _sparks:
		var k := 1.0 - float(s.t) / 0.5
		UiTheme.draw_disc(self, s.at, 2.0 + 5.0 * k, Color(s.col, k))
	for f in _fish:
		if f.t < 0.0 or hud == null:
			continue
		var u := clampf(float(f.t) / FLY, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		# First it hops up, then it shoots off to the counter in an arc.
		var from: Vector2 = f.from
		var side := (goal - from).orthogonal().normalized() * float(f.side) * 90.0
		var at := from.lerp(goal, e * e) + side * sin(u * PI) + Vector2(0, -70.0 * sin(minf(u * 2.2, 1.0) * PI))
		for k in 3:
			var b := maxf(0.0, u - 0.05 * (k + 1))
			var be := b * b * (3.0 - 2.0 * b)
			var ba := from.lerp(goal, be * be) + side * sin(b * PI) + Vector2(0, -70.0 * sin(minf(b * 2.2, 1.0) * PI))
			UiTheme.draw_disc(self, ba, 8.0 - 2.0 * k, Color(1.0, 0.88, 0.42, 0.5 - 0.13 * k))
		hud.draw_fish(at, lerpf(1.25, 0.9, u), 1.0, self)
	if _in > 0.0:
		_draw_count()


func _draw_count() -> void:
	var wild := FishFrenzy.on()
	var k := UiTheme.ease_out_back(clampf(_in, 0.0, 1.0)) * (1.0 + 0.32 * _pop * _pop)
	if k < 0.05:
		return
	var c := goal_below() + Vector2(58.0, 62.0)
	if wild:
		c += Vector2(sin(_t * 31.0), cos(_t * 27.0)) * 1.5
	var r := 46.0 * k
	var rest := FishFrenzy.frenzy / FishFrenzy.LENGTH if wild else FishFrenzy.left / FishFrenzy.PATIENCE
	if wild:
		# Rainbow rays turning behind it.
		for i in 12:
			var a := TAU * i / 12.0 + _t * 0.9
			var col := Color.from_hsv(fmod(i / 12.0 + _t * 0.25, 1.0), 0.55, 1.0, 0.65)
			draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * r * 1.95, c + Vector2.from_angle(a + 0.27) * r * 1.95]), col)
	UiTheme.draw_gloss_circle(self, c, r, Color(0.62, 0.42, 1.0) if wild else Color(1.0, 0.66, 0.26), Color.WHITE)
	var ring := Color.from_hsv(fmod(_t * 0.5, 1.0), 0.5, 1.0) if wild else Color(1.0, 0.93, 0.55)
	draw_arc(c, r + 8.0 * k, -PI * 0.5, -PI * 0.5 + TAU * clampf(rest, 0.0, 1.0), 40, ring, 7.0 * k, true)
	if hud:
		hud.draw_fish(c + Vector2(0, -3.0 * k), 0.98 * k, 1.0, self)
	var face := Color(1.0, 0.95, 0.60) if wild else Color.WHITE
	var edge := Color(0.42, 0.16, 0.62) if wild else Color(0.55, 0.24, 0.10)
	UiTheme.draw_puffy(self, c + Vector2(r + 16.0 * k, 22.0 * k), "x%d" % maxi(_shown, 3), HORIZONTAL_ALIGNMENT_LEFT, -1, int(62.0 * k), face, edge, {"sticker": wild})


## Just under the counters.
func goal_below() -> Vector2:
	return (hud.fish_spot() if hud else Vector2(60, 52)) + Vector2(-40.0, 192.0)
