class_name CritterPop
extends Control
## "NEW!": a polaroid of a critter she has just found slides in over the play view
## (its photo, its name, the new count), then flies into the Critter Book's button.
## It never stops the game and never needs a tap. Finds close together queue up.

const SIZE := Vector2(236, 300)
const IN := 0.42
const HOLD := 2.1
const FLY := 0.6
## Lets the critter's own reveal (its hop and spin) be seen first.
const DELAY := 0.7

static var _free_at := 0.0

var critter_id := ""
var first := false
var _t := -1.0
var _start := 0.0
var _whooshed := false
var _landed := false
var _trail: Array[Vector3] = []   # x, y, age


## Shows the pop for `id` on `parent` (the HUD).
static func spawn(parent: Control, id: String) -> CritterPop:
	var p := CritterPop.new()
	p.critter_id = id
	p.first = Game.critters.size() == 1
	var now := Time.get_ticks_msec() * 0.001
	p._start = maxf(now + DELAY, _free_at)
	_free_at = p._start + IN + HOLD + FLY
	parent.add_child(p)
	return p


func _ready() -> void:
	# (Offsets too: in the tree already, anchors alone would keep it 0 x 0.)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t = Time.get_ticks_msec() * 0.001 - _start
	for i in range(_trail.size() - 1, -1, -1):
		_trail[i].z += delta
		if _trail[i].z > 0.5:
			_trail.remove_at(i)
	if _t < 0.0:
		return
	if not _whooshed:
		_whooshed = true
		Sfx.play("swoosh", null, 1.4, -10.0)
	if _t >= IN + HOLD and not _landed:
		var u := clampf((_t - IN - HOLD) / FLY, 0.0, 1.0)
		var at := _where(u)
		_trail.append(Vector3(at.x + randf_range(-10, 10), at.y + randf_range(-10, 10), 0.0))
		if u >= 1.0:
			_landed = true
			Sfx.play("pop", null, 1.3, -4.0)
			var tc := _controls()
			if tc:
				tc.bump_book()
	if _landed and _trail.is_empty():
		queue_free()
		return
	queue_redraw()


func _controls() -> TouchControls:
	var p := get_tree().get_first_node_in_group("player") as KittenPlayer
	return p.controls if p and is_instance_valid(p.controls) else null


## Where the polaroid rests, on the right of the play view.
func _rest() -> Vector2:
	return Vector2(size.x - SIZE.x * 0.5 - 70.0, size.y * 0.46)


## Where it flies to: the book button (the top right corner if there's no dock).
func _target() -> Vector2:
	var tc := _controls()
	if tc and tc.is_visible_in_tree() and not tc.hide_dock and tc.has_book():
		return tc.book_center() + tc.get_global_rect().position - get_global_rect().position
	return Vector2(size.x - 60.0, 50.0)


## Along a little arc from where it rests to the book.
func _where(u: float) -> Vector2:
	var e := u * u * (3.0 - 2.0 * u)
	return _rest().lerp(_target(), e) + Vector2(0, -sin(e * PI) * 90.0)


## The polaroid's place, turn and size this frame.
func _xf() -> Transform2D:
	var c := _rest()
	var sc := 1.0
	var rot := -0.07
	if _t < IN:
		var u := _t / IN
		c.x = lerpf(size.x + SIZE.x, c.x, UiTheme.ease_out_back(u))
		rot = lerpf(0.3, -0.07, u)
	elif _t >= IN + HOLD:
		var u := clampf((_t - IN - HOLD) / FLY, 0.0, 1.0)
		c = _where(u)
		sc = lerpf(1.0, 0.16, u * u)
		rot = lerpf(-0.07, 0.6, u)
	else:
		# A gentle breath while it's held up.
		sc = 1.0 + sin((_t - IN) * 5.0) * 0.012
	return Transform2D(0.0, c) * Transform2D(rot, Vector2.ONE * sc, 0.0, Vector2.ZERO) * Transform2D(0.0, -SIZE * 0.5)


func _draw() -> void:
	for p in _trail:
		var k := 1.0 - p.z / 0.5
		UiTheme.draw_disc(self, Vector2(p.x, p.y), 5.0 * k + 1.0, Color(1.0, 0.86, 0.36, 0.85 * k))
	if _t < 0.0 or _landed:
		return
	var a := 1.0
	if _t >= IN + HOLD:
		a = 1.0 - smoothstep(0.75, 1.0, clampf((_t - IN - HOLD) / FLY, 0.0, 1.0))
	var xf := _xf()
	draw_set_transform_matrix(xf)
	_draw_polaroid(a, xf)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_polaroid(a: float, xf: Transform2D) -> void:
	var c := CritterCatalog.by_id(critter_id)
	if c.is_empty():
		return
	var col := Color.WHITE
	for p in CritterCatalog.PLACES:
		if p.id == c.place:
			col = p.col
	var r := Rect2(Vector2.ZERO, SIZE)
	UiTheme.draw_story_rect(self, r, Color(1, 1, 1, a), Color(0.94, 0.90, 0.86, a), 18, 6.0, {"border_w": 3, "shadow": 18})
	var photo := Rect2(Vector2(16, 16), Vector2(SIZE.x - 32.0, SIZE.x - 32.0))
	UiTheme.draw_story_rect(self, photo, Color(col.lerp(Color.WHITE, 0.5), a), Color(0, 0, 0, 0), 10, 0.0, {"border_w": 0, "shadow": 0, "sheen": 0.0})
	var t := UiStage.shot("critter:" + critter_id)
	if t:
		draw_texture_rect(t, photo.grow(-4.0), false, Color(1, 1, 1, a))
	else:
		KidUi.draw_icon(self, "paw", photo.get_center(), 40.0, Color(1, 1, 1, a))
	# Gold photo corners snap round it as it lands.
	var snap := clampf((_t - IN) / 0.35, 0.0, 1.0)
	if snap > 0.0 and snap < 1.0:
		var g := Color(UiTheme.GOLD, (1.0 - snap) * a)
		var pr := photo.grow(snap * 14.0)
		var arm := 26.0
		for corner in 4:
			var p := Vector2(pr.position.x if corner % 2 == 0 else pr.end.x, pr.position.y if corner < 2 else pr.end.y)
			var dx := arm if corner % 2 == 0 else -arm
			var dy := arm if corner < 2 else -arm
			draw_polyline(PackedVector2Array([p + Vector2(dx, 0), p, p + Vector2(0, dy)]), g, 5.0, true)
	# Its name and the new count.
	var name := str(c.name)
	var fs := UiTheme.fit_size(name, 26, SIZE.x - 28.0)
	UiTheme.draw_puffy(self, Vector2(14, photo.end.y + 34.0), name, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 28.0, fs, Color(col.lerp(Color.WHITE, 0.2), a), Color(col.darkened(0.6), a), {"shadow": 0.1})
	var n := Game.critter_count()
	draw_string(UiTheme.font_bold(), Vector2(14, SIZE.y - 14.0), "%d / %d" % [n.x, n.y], HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 28.0, 20, Color(0.40, 0.22, 0.12, 0.8 * a))
	# NEW! (and on the very first find, the book itself).
	var pop := UiTheme.ease_out_back(clampf((_t - IN) / 0.3, 0.0, 1.0))
	if pop > 0.01:
		var np := Vector2(SIZE.x - 18.0, 14.0)
		draw_set_transform_matrix(xf * Transform2D(0.0, np) * Transform2D(0.3, Vector2.ONE * pop, 0.0, Vector2.ZERO) * Transform2D(0.0, -np))
		UiTheme.draw_puffy(self, np + Vector2(-50, 10), "NEW!", HORIZONTAL_ALIGNMENT_CENTER, 100, 30, Color(1, 1, 1, a), Color(UiTheme.CORAL.darkened(0.3), a), {"sticker": true, "shadow": 0.1})
		draw_set_transform_matrix(xf)
	if first:
		UiTheme.draw_puffy(self, Vector2(-40, -24), "Critter Book!", HORIZONTAL_ALIGNMENT_CENTER, SIZE.x + 80.0, 34, Color(1.0, 0.74, 0.38, a), Color(0.52, 0.24, 0.06, a), {"sticker": true})
