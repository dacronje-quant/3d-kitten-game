class_name WhiskerGlyphs
extends RefCounted
## "Whisker Round": the game's own bubbly lettering, drawn for Whisker Isles as
## centre-line strokes. One set of strokes makes everything:
##  - tools/make_font.gd bakes them into the fonts every menu uses
##    (UiTheme.font_bold() and friends, plus the gloss and shade layers that make
##    titles look like jelly sweets);
##  - Text3D blows them up into real 3D balloon letters for arches and signs.
##
## Units: y = 0 is the baseline's centre line, capitals are CAP tall, small
## letters XH. A glyph is [width, [stroke, stroke, ...]]; a stroke is a polyline,
## and a single point is a dot.

const CAP := 8.0
const XH := 5.4
const ASC := 8.3
const DESC := -2.7
## Stroke thickness of the bold cut.
const BOLD := 1.95

static var _cache: Dictionary = {}


## All characters drawn here (anything else falls back to the system font).
static func charset() -> String:
	return "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 .,!?:;'\"-–—+/()%&·×=*#_•…<>[]°→←↑↓★♪@$’"


static func has(ch: String) -> bool:
	return charset().contains(ch)


static func _l(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		out.append(Vector2(float(pts[i]), float(pts[i + 1])))
	return out


## Elliptical arc, degrees, anticlockwise when d1 > d0.
static func _a(cx: float, cy: float, rx: float, ry: float, d0: float, d1: float) -> PackedVector2Array:
	var n := maxi(4, int(absf(d1 - d0) / 12.0))
	var out := PackedVector2Array()
	for i in n + 1:
		var t := deg_to_rad(lerpf(d0, d1, float(i) / n))
		out.append(Vector2(cx + cos(t) * rx, cy + sin(t) * ry))
	return out


static func _j(parts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: PackedVector2Array in parts:
		for v in p:
			if out.is_empty() or out[out.size() - 1].distance_to(v) > 0.02:
				out.append(v)
	return out


static func _star(cx: float, cy: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 11:
		var a := PI * 0.5 + TAU * float(i) / 10.0
		out.append(Vector2(cx, cy) + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.5))
	return out


static func glyph(ch: String) -> Array:
	if not _cache.has(ch):
		_cache[ch] = _make(ch)
	return _cache[ch]


static func _make(ch: String) -> Array:
	match ch:
		"A": return [6.2, [_l([0, 0, 3.1, 8, 6.2, 0]), _l([1.2, 2.5, 5.0, 2.5])]]
		"B": return [5.2, [_j([_l([0, 0, 0, 8, 2.8, 8]), _a(2.8, 6.1, 1.95, 1.9, 90, -90), _l([0, 4.2])]), _j([_l([2.8, 4.2]), _a(3.0, 2.1, 2.2, 2.1, 90, -90), _l([0, 0])])]]
		"C": return [6.3, [_a(3.9, 4, 3.9, 4, 48, 312)]]
		"D": return [5.9, [_j([_l([0, 0, 0, 8, 1.9, 8]), _a(1.9, 4, 4.0, 4, 90, -90), _l([0, 0])])]]
		"E": return [4.6, [_l([4.6, 8, 0, 8, 0, 0, 4.6, 0]), _l([0, 4.1, 3.9, 4.1])]]
		"F": return [4.5, [_l([4.5, 8, 0, 8, 0, 0]), _l([0, 4.0, 3.8, 4.0])]]
		"G": return [7.1, [_j([_a(3.8, 4, 3.8, 4, 50, 332), _l([7.1, 3.7, 4.5, 3.7])])]]
		"H": return [5.8, [_l([0, 0, 0, 8]), _l([5.8, 0, 5.8, 8]), _l([0, 4.1, 5.8, 4.1])]]
		"I": return [0.0, [_l([0, 0, 0, 8])]]
		"J": return [4.1, [_j([_l([4.1, 8]), _a(2.05, 2.2, 2.05, 2.2, 0, -175)])]]
		"K": return [5.3, [_l([0, 0, 0, 8]), _l([5.0, 8, 0.4, 3.6]), _l([2.0, 5.1, 5.3, 0])]]
		"L": return [4.4, [_l([0, 8, 0, 0, 4.4, 0])]]
		"M": return [7.3, [_l([0, 0, 0, 8, 3.65, 3.0, 7.3, 8, 7.3, 0])]]
		"N": return [5.9, [_l([0, 0, 0, 8, 5.9, 0, 5.9, 8])]]
		"O": return [7.6, [_a(3.8, 4, 3.8, 4, 90, 450)]]
		"P": return [5.1, [_j([_l([0, 0, 0, 8, 2.8, 8]), _a(2.8, 5.75, 2.3, 2.25, 90, -90), _l([0, 3.5])])]]
		"Q": return [7.6, [_a(3.8, 4, 3.8, 4, 90, 450), _l([4.8, 2.3, 7.0, -0.4])]]
		"R": return [5.2, [_j([_l([0, 0, 0, 8, 2.8, 8]), _a(2.8, 5.8, 2.3, 2.2, 90, -90), _l([0, 3.6])]), _l([2.8, 3.6, 5.2, 0])]]
		"S": return [5.1, [_j([_a(2.55, 6.0, 2.3, 2.0, 28, 270), _a(2.55, 2.0, 2.55, 2.0, 90, -152)])]]
		"T": return [6.0, [_l([0, 8, 6, 8]), _l([3, 8, 3, 0])]]
		"U": return [5.8, [_j([_l([0, 8]), _a(2.9, 2.9, 2.9, 2.9, 180, 360), _l([5.8, 8])])]]
		"V": return [6.0, [_l([0, 8, 3, 0, 6, 8])]]
		"W": return [8.8, [_l([0, 8, 2.1, 0, 4.4, 6.4, 6.7, 0, 8.8, 8])]]
		"X": return [5.7, [_l([0, 8, 5.7, 0]), _l([5.7, 8, 0, 0])]]
		"Y": return [5.8, [_l([0, 8, 2.9, 3.7, 5.8, 8]), _l([2.9, 3.7, 2.9, 0])]]
		"Z": return [5.4, [_l([0, 8, 5.4, 8, 0, 0, 5.4, 0])]]
		"a": return [5.1, [_a(2.55, 2.7, 2.55, 2.7, 0, 360), _l([5.1, 5.4, 5.1, 0])]]
		"b": return [5.1, [_l([0, ASC, 0, 0]), _a(2.55, 2.7, 2.55, 2.7, 180, 540)]]
		"c": return [4.5, [_a(2.7, 2.7, 2.7, 2.7, 48, 312)]]
		"d": return [5.1, [_a(2.55, 2.7, 2.55, 2.7, 0, 360), _l([5.1, ASC, 5.1, 0])]]
		"e": return [5.2, [_j([_l([0.15, 2.75, 5.2, 2.75]), _a(2.6, 2.7, 2.6, 2.7, 2, 312)])]]
		"f": return [3.1, [_j([_l([1.2, 0]), _a(2.9, 6.5, 1.7, 1.8, 180, 82)]), _l([0, 4.9, 2.9, 4.9])]]
		"g": return [5.1, [_a(2.55, 2.7, 2.55, 2.7, 0, 360), _j([_l([5.1, 5.4]), _a(2.6, -0.5, 2.5, 2.3, 0, -148)])]]
		"h": return [4.8, [_l([0, ASC, 0, 0]), _j([_a(2.4, 3.0, 2.4, 2.4, 180, 0), _l([4.8, 0])])]]
		"i": return [0.0, [_l([0, 5.2, 0, 0]), _l([0, 8.0])]]
		"j": return [1.5, [_j([_l([1.5, 5.2]), _a(0.1, -1.0, 1.4, 1.7, 0, -105)]), _l([1.5, 8.0])]]
		"k": return [4.5, [_l([0, ASC, 0, 0]), _l([4.1, 5.4, 0.3, 2.1]), _l([1.6, 3.2, 4.5, 0])]]
		"l": return [0.0, [_l([0, ASC, 0, 0])]]
		"m": return [7.6, [_l([0, 5.4, 0, 0]), _j([_a(1.9, 3.5, 1.9, 1.9, 180, 0), _l([3.8, 0])]), _j([_a(5.7, 3.5, 1.9, 1.9, 180, 0), _l([7.6, 0])])]]
		"n": return [4.8, [_l([0, 5.4, 0, 0]), _j([_a(2.4, 3.0, 2.4, 2.4, 180, 0), _l([4.8, 0])])]]
		"o": return [5.4, [_a(2.7, 2.7, 2.7, 2.7, 90, 450)]]
		"p": return [5.1, [_l([0, 5.4, 0, DESC]), _a(2.55, 2.7, 2.55, 2.7, 180, 540)]]
		"q": return [5.1, [_a(2.55, 2.7, 2.55, 2.7, 0, 360), _l([5.1, 5.4, 5.1, DESC])]]
		"r": return [2.9, [_l([0, 5.4, 0, 0]), _a(2.4, 3.0, 2.4, 2.4, 180, 78)]]
		"s": return [4.0, [_j([_a(2.0, 4.05, 1.85, 1.35, 22, 270), _a(2.0, 1.35, 2.0, 1.35, 90, -158)])]]
		"t": return [3.0, [_j([_l([1.2, 7.4]), _a(2.8, 1.7, 1.6, 1.7, 180, 275)]), _l([0, 5.1, 2.9, 5.1])]]
		"u": return [4.8, [_j([_l([0, 5.4]), _a(2.4, 2.4, 2.4, 2.4, 180, 360)]), _l([4.8, 5.4, 4.8, 0])]]
		"v": return [4.8, [_l([0, 5.4, 2.4, 0, 4.8, 5.4])]]
		"w": return [7.2, [_l([0, 5.4, 1.8, 0, 3.6, 4.6, 5.4, 0, 7.2, 5.4])]]
		"x": return [4.5, [_l([0, 5.4, 4.5, 0]), _l([4.5, 5.4, 0, 0])]]
		"y": return [4.8, [_l([0, 5.4, 2.4, 0.2]), _l([4.8, 5.4, 1.6, -2.3, 0.6, -2.7])]]
		"z": return [4.2, [_l([0, 5.4, 4.2, 5.4, 0, 0, 4.2, 0])]]
		"0": return [5.6, [_a(2.8, 4, 2.8, 4, 90, 450)]]
		"1": return [2.3, [_l([0, 6.3, 2.1, 8, 2.1, 0])]]
		"2": return [5.1, [_j([_a(2.5, 5.6, 2.45, 2.4, 158, -32), _l([0, 0, 5.1, 0])])]]
		"3": return [4.9, [_j([_a(2.2, 6.0, 2.15, 2.0, 148, -90), _a(2.2, 2.05, 2.6, 2.05, 90, -150)])]]
		"4": return [5.5, [_l([4.0, 0, 4.0, 8, 0, 2.4, 5.5, 2.4])]]
		"5": return [5.0, [_j([_l([4.6, 8, 0.8, 8, 0.45, 4.4]), _a(2.4, 2.6, 2.6, 2.6, 130, -150)])]]
		"6": return [5.2, [_a(2.6, 2.6, 2.6, 2.6, 180, 540), _l([4.2, 8, 2.5, 6.8, 1.0, 5.0, 0.15, 3.4, 0.0, 2.6])]]
		"7": return [5.0, [_l([0, 8, 5, 8, 1.7, 0])]]
		"8": return [5.1, [_a(2.55, 6.05, 2.1, 1.95, -90, 270), _a(2.55, 2.1, 2.55, 2.1, 90, 450)]]
		"9": return [5.2, [_a(2.6, 5.4, 2.6, 2.6, 0, 360), _l([5.2, 5.4, 5.05, 4.5, 4.2, 2.9, 2.8, 1.2, 1.1, 0])]]
		" ": return [1.6, []]
		".": return [0.0, [_l([0, 0])]]
		",": return [0.5, [_l([0.5, 0, 0, -1.5])]]
		"!": return [0.0, [_l([0, 8, 0, 2.9]), _l([0, 0])]]
		"?": return [4.2, [_j([_a(2.1, 6.0, 2.1, 2.0, 158, -55), _l([2.1, 3.6, 2.1, 2.9])]), _l([2.1, 0])]]
		":": return [0.0, [_l([0, 0.5]), _l([0, 4.9])]]
		";": return [0.5, [_l([0.5, 0.3, 0, -1.4]), _l([0.5, 4.9])]]
		"'", "’": return [0.3, [_l([0.3, 8.2, 0, 6.4])]]
		"\"": return [2.4, [_l([0, 8.2, 0, 6.5]), _l([2.4, 8.2, 2.4, 6.5])]]
		"-": return [2.7, [_l([0, 3.1, 2.7, 3.1])]]
		"–": return [4.2, [_l([0, 3.1, 4.2, 3.1])]]
		"—": return [6.6, [_l([0, 3.1, 6.6, 3.1])]]
		"_": return [5.2, [_l([0, -1.2, 5.2, -1.2])]]
		"+": return [4.6, [_l([0, 3.6, 4.6, 3.6]), _l([2.3, 5.9, 2.3, 1.3])]]
		"=": return [4.4, [_l([0, 4.9, 4.4, 4.9]), _l([0, 2.0, 4.4, 2.0])]]
		"×": return [3.6, [_l([0, 5.2, 3.6, 1.6]), _l([3.6, 5.2, 0, 1.6])]]
		"/": return [3.3, [_l([0, -0.6, 3.3, 8.6])]]
		"(": return [1.6, [_l([1.6, 9.0, 0.4, 7.2, 0, 4.0, 0.4, 0.8, 1.6, -1.0])]]
		")": return [1.6, [_l([0, 9.0, 1.2, 7.2, 1.6, 4.0, 1.2, 0.8, 0, -1.0])]]
		"[": return [1.6, [_l([1.6, 8.8, 0, 8.8, 0, -0.8, 1.6, -0.8])]]
		"]": return [1.6, [_l([0, 8.8, 1.6, 8.8, 1.6, -0.8, 0, -0.8])]]
		"<": return [3.4, [_l([3.4, 6.4, 0, 3.6, 3.4, 0.8])]]
		">": return [3.4, [_l([0, 6.4, 3.4, 3.6, 0, 0.8])]]
		"%": return [7.2, [_a(1.3, 6.7, 1.3, 1.3, 0, 360), _a(5.9, 1.3, 1.3, 1.3, 0, 360), _l([6.1, 8, 1.1, 0])]]
		"&": return [6.6, [_j([_l([6.4, 0, 1.2, 5.4]), _a(2.7, 6.35, 1.75, 1.65, 200, -10), _l([3.9, 5.0, 1.0, 3.4]), _a(2.45, 1.9, 2.45, 1.9, 140, 300), _l([5.0, 1.5, 6.1, 3.6])])]]
		"·", "•": return [0.0, [_l([0, 3.4])]]
		"…": return [5.4, [_l([0, 0]), _l([2.7, 0]), _l([5.4, 0])]]
		"*": return [3.4, [_l([1.7, 8.2, 1.7, 5.0]), _l([0.2, 7.4, 3.2, 5.8]), _l([3.2, 7.4, 0.2, 5.8])]]
		"#": return [5.8, [_l([1.9, 7.6, 1.1, 0.4]), _l([4.7, 7.6, 3.9, 0.4]), _l([0.3, 5.4, 5.8, 5.4]), _l([0, 2.6, 5.5, 2.6])]]
		"°": return [2.2, [_a(1.1, 7.0, 1.1, 1.1, 0, 360)]]
		"→": return [6.4, [_l([0, 3.6, 6.4, 3.6]), _l([3.9, 6.2, 6.4, 3.6, 3.9, 1.0])]]
		"←": return [6.4, [_l([0, 3.6, 6.4, 3.6]), _l([2.5, 6.2, 0, 3.6, 2.5, 1.0])]]
		"↑": return [5.2, [_l([2.6, 0.4, 2.6, 7.4]), _l([0, 4.9, 2.6, 7.4, 5.2, 4.9])]]
		"↓": return [5.2, [_l([2.6, 0.4, 2.6, 7.4]), _l([0, 2.9, 2.6, 0.4, 5.2, 2.9])]]
		"★": return [6.8, [_star(3.4, 3.9, 3.5), _star(3.4, 3.9, 2.1), _l([3.4, 3.9])]]
		"♪": return [4.4, [_a(1.3, 0.8, 1.3, 1.0, 0, 360), _l([2.6, 0.8, 2.6, 7.8, 4.4, 5.6])]]
		"@": return [7.6, [_j([_a(4.0, 4.0, 1.9, 1.9, -10, 360), _l([5.9, 2.8]), _a(3.8, 4.0, 3.8, 4.2, -20, 290)])]]
		"$": return [5.1, [_j([_a(2.55, 5.7, 2.3, 1.75, 28, 270), _a(2.55, 2.2, 2.55, 1.75, 90, -152)]), _l([2.55, 9.0, 2.55, -1.1])]]
	return []


## How far the pen moves after a glyph, for a stroke `thick` wide.
static func advance(ch: String, thick := BOLD) -> float:
	var g := glyph(ch)
	if g.is_empty():
		return 5.0
	if ch == " ":
		return 3.5
	return float(g[0]) + thick + 0.85


## Pairs that would leave a hole between them: how much closer to set them.
static func kern(a: String, b: String) -> float:
	const ROUND := "acdegoqsu"
	if a == "T" and (ROUND.contains(b) or "mnprvwxyz.,-".contains(b)):
		return -1.5
	if (a == "V" or a == "W" or a == "Y" or a == "P" or a == "F") and (ROUND.contains(b) or ".,A".contains(b)):
		return -0.95
	if a == "A" and "TVWYvwyt".contains(b):
		return -0.95
	if a == "L" and "TVWYy'’".contains(b):
		return -1.2
	if (a == "r" or a == "f") and (ROUND.contains(b) or ".,".contains(b)):
		return -0.5
	if (a == "K" or a == "k" or a == "R") and ROUND.contains(b):
		return -0.4
	if "vwy".contains(a) and ".,".contains(b):
		return -0.9
	return 0.0
