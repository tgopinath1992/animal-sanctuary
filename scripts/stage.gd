class_name SanctuaryStage
extends Control
## The sanctuary on screen: animals in care, six things to give, and the gate to the wild.

signal given(a: Dictionary, thing: String, where: Vector2)
signal opened(a: Dictionary, where: Vector2)
signal chosen(a: Dictionary)

var game: SanctuaryGame
var font: Font
## The id of the animal that gets the next thing.
var pick := 0
var _back := {}
var _art := {}
var _thing := {}
var _time := 0.0
## id -> {p, born, hop, glad, slot, seed}
var _who := {}
## Animals on their way out: {who, p, t, w}
var _going: Array = []
## Free animals that pass by in the distance: {who, x, v, seed}
var _far: Array = []
var _far_wait := 3.0
var _float: Array = []
var _hearts: Array = []
## Things that fly from the tray or the team to an animal.
var _fly: Array = []
var _press := {}

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for n in ["yard", "river", "reserve"]:
		_back[n] = load("res://assets/places/%s.webp" % n)
	for a in game.cfg.animals:
		_art[a.id] = load("res://assets/animals/%s.webp" % a.id)
	for n in game.cfg.needs + ["gate", "crate", "heart"]:
		_thing[n] = load("res://assets/things/%s.webp" % n)

func tray_size() -> float:
	return minf(size.x / 6.6, size.y * 0.17)

func tray_at(i: int) -> Vector2:
	return Vector2(size.x * 0.5 + (i - 2.5) * tray_size() * 1.06, size.y - tray_size() * 0.58 - 28.0)

func columns() -> int:
	var n := game.space()
	return n if n <= 3 else (ceili(n / 2.0))

func animal_size() -> float:
	var rows := 1 if game.space() <= 3 else 2
	return minf(size.x / columns() * 0.9, size.y * (0.36 if rows == 1 else 0.29))

func slot_at(i: int) -> Vector2:
	var c := columns()
	@warning_ignore("integer_division")
	var r := i / c
	var rows := 1 if game.space() <= 3 else 2
	var shift := 0.16 * (1.0 if r % 2 else -1.0) if rows == 2 else 0.0
	return Vector2(size.x * 0.5 + (i - r * c - (c - 1) * 0.5 + shift) * size.x / (c + (0.25 if rows == 1 else 0.5)), size.y * (0.7 if rows == 1 else 0.54 + 0.225 * r))

func gate_at() -> Vector2:
	return Vector2(size.x * 0.86, size.y * 0.42)

func chosen_animal() -> Dictionary:
	for a in game.pens:
		if a.id == pick:
			return a
	return {}

func place_of(a: Dictionary) -> Vector2:
	return _who[a.id].p if _who.has(a.id) else size * 0.5

func sync() -> void:
	var here := {}
	for a in game.pens:
		here[a.id] = true
		if not _who.has(a.id):
			var used := _who.values().map(func(w: Dictionary) -> int: return w.slot)
			var slot := 0
			while used.has(slot):
				slot += 1
			_who[a.id] = {"p": slot_at(slot), "born": 0.0, "hop": 0.0, "glad": 0.0, "slot": slot, "seed": randf() * TAU}
	for id in _who.keys():
		if not here.has(id):
			_who.erase(id)
	# Somebody who needs help is always chosen.
	var now := chosen_animal()
	if now.is_empty() or (game.need(now) == "" and not game.is_strong(now)):
		for a in game.pens:
			if game.need(a) != "" and _who[a.id].born > 1.0:
				pick = a.id
				chosen.emit(a)
				break

func say(at: Vector2, text: String, color := Color.WHITE) -> void:
	_float.append({"p": at, "text": text, "c": color, "t": 0.0})

func love(at: Vector2, n := 6) -> void:
	if BT.motion():
		for k in n:
			_hearts.append({"p": at + Vector2(randf_range(-40, 40), randf_range(-20, 20)), "t": -0.07 * k, "s": randf_range(22, 40)})

func give(a: Dictionary, thing: String, from := Vector2.INF) -> void:
	var to := place_of(a) - Vector2(0, animal_size() * 0.4)
	var at := tray_at(game.cfg.needs.find(thing)) if from == Vector2.INF else from
	_press[thing] = 1.0
	if BT.motion():
		_fly.append({"thing": thing, "a": at, "b": to, "t": 0.0})
	if _who.has(a.id):
		_who[a.id].glad = 1.0

func leave(a: Dictionary, from: Vector2) -> void:
	_going.append({"who": a.who, "p": from, "a": from, "t": 0.0})
	love(from - Vector2(0, animal_size() * 0.6), 9)

func _process(delta: float) -> void:
	_time += delta
	sync()
	for id in _who:
		var w: Dictionary = _who[id]
		w.born += delta
		w.hop = maxf(w.hop - delta * 1.5, 0.0)
		w.glad = maxf(w.glad - delta * 0.9, 0.0)
		w.p = slot_at(w.slot)
	for g in _going:
		g.t += delta * 0.55
		g.p = g.a.lerp(gate_at() + Vector2(0, size.y * 0.02), ease(minf(g.t, 1.0), 1.4))
	_going = _going.filter(func(g: Dictionary) -> bool: return g.t < 1.0)
	_far_wait -= delta
	if _far_wait <= 0.0 and not game.free.is_empty() and BT.motion():
		_far_wait = randf_range(2.5, 6.0)
		var side := 1.0 if randf() < 0.5 else -1.0
		_far.append({"who": game.free.keys().pick_random(), "x": -60.0 if side > 0 else size.x + 60.0, "v": side * randf_range(40, 80), "seed": randf() * TAU, "y": randf_range(0.36, 0.41)})
	for f in _far:
		f.x += f.v * delta
	_far = _far.filter(func(f: Dictionary) -> bool: return f.x > -90.0 and f.x < size.x + 90.0)
	for f in _float:
		f.t += delta / Engine.time_scale
	_float = _float.filter(func(f: Dictionary) -> bool: return f.t < 1.2)
	for h in _hearts:
		h.t += delta / Engine.time_scale
	_hearts = _hearts.filter(func(h: Dictionary) -> bool: return h.t < 1.0)
	for f in _fly:
		f.t += delta * 2.4
	_fly = _fly.filter(func(f: Dictionary) -> bool: return f.t < 1.0)
	for k in _press.keys():
		_press[k] = _press[k] - delta * 3.0
		if _press[k] <= 0.0:
			_press.erase(k)
	queue_redraw()

func _shade(at: Vector2, w: float, a := 0.25) -> void:
	draw_set_transform(at, 0.0, Vector2(w * 0.5, w * 0.12))
	draw_circle(Vector2.ZERO, 1.0, Color(0.05, 0.1, 0.03, a))
	draw_set_transform(Vector2.ZERO)

func _put(t: Texture2D, at: Vector2, w: float, flip := false, turn := 0.0, stretch := Vector2.ONE, tint := Color.WHITE) -> void:
	draw_set_transform(at, turn, Vector2(-1.0 if flip else 1.0, 1.0) * stretch)
	draw_texture_rect(t, Rect2(-w * 0.5, -w * 0.98, w, w), false, tint)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var t: Texture2D = _back[game.cfg.places[game.place].scene]
	var k := maxf(size.x / t.get_width(), size.y / t.get_height())
	var ts := t.get_size() * k
	draw_texture_rect(t, Rect2((size - ts) * 0.5, ts), false)
	var calm := 1.0 if BT.motion() else 0.0
	for f in _far:
		var step := sin(_time * 9.0 + f.seed)
		_put(_art[f.who], Vector2(f.x, size.y * f.y - absf(step) * 4.0), size.y * 0.075, f.v > 0.0, step * 0.07, Vector2.ONE, Color(0.93, 0.97, 1.0, 0.9))
	var gw := size.y * 0.24
	var wide := 1.0 + (0.06 * sin(_time * 7.0) if not _going.is_empty() else 0.0) * calm
	_shade(gate_at() + Vector2(0, gw * 0.02), gw)
	_put(_thing.gate, gate_at() + Vector2(0, gw * 0.05), gw, false, 0.0, Vector2(wide, 1.0))
	var order := game.pens.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return place_of(a).y < place_of(b).y)
	for a in order:
		if _who.has(a.id):
			_animal(a, calm)
	for g in _going:
		var w := animal_size() * lerpf(1.0, 0.4, g.t)
		var step := sin(_time * 14.0) * calm
		_shade(g.p, w * 0.6)
		_put(_art[g.who], g.p - Vector2(0, absf(step) * w * 0.09), w, g.a.x < gate_at().x, step * 0.07)
	_tray()
	for f in _fly:
		var p: Vector2 = f.a.lerp(f.b, f.t) - Vector2(0, sin(f.t * PI) * 90.0)
		var s := tray_size() * lerpf(0.9, 0.6, f.t)
		draw_set_transform(p, f.t * 3.0)
		draw_texture_rect(_thing[f.thing], Rect2(-s * 0.5, -s * 0.5, s, s), false)
		draw_set_transform(Vector2.ZERO)
	for h in _hearts:
		if h.t > 0.0:
			var s: float = h.s * (0.6 + 0.4 * minf(h.t * 4.0, 1.0))
			draw_texture_rect(_thing.heart, Rect2(h.p - Vector2(s * 0.5, s * 0.5 + h.t * 90.0), Vector2(s, s)), false, Color(1, 1, 1, 1.0 - h.t))
	for f in _float:
		var a := clampf((1.2 - f.t) * 2.5, 0.0, 1.0)
		var w := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var p: Vector2 = f.p - Vector2(w * 0.5, 20 + f.t * 56.0)
		p.x = clampf(p.x, 8, size.x - w - 8)
		draw_string_outline(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 10, Color(0.08, 0.14, 0.06, a))
		draw_string(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(f.c, a))

func _animal(a: Dictionary, calm: float) -> void:
	var w: Dictionary = _who[a.id]
	var s := animal_size()
	var p: Vector2 = w.p
	if w.born < 1.0:
		# The crate lands, and then it opens.
		var u := clampf(w.born / 0.45, 0.0, 1.0)
		_shade(p, s * 0.7 * u)
		_put(_thing.crate, p - Vector2(0, (1.0 - u * u) * size.y * 0.5 * calm), s * 0.72, false, sin(_time * 30.0) * 0.05 * calm if u >= 1.0 else 0.0)
		return
	var grow := minf((w.born - 1.0) * 4.0, 1.0)
	var n := game.need(a)
	var strong := game.is_strong(a)
	var turn := 0.0
	var st := Vector2(1.0, 1.0 + 0.014 * sin(_time * 2.2 + w.seed) * calm) * lerpf(0.5, 1.0, grow)
	var flip := false
	var tint := Color.WHITE.lerp(Color(0.72, 0.74, 0.78), clampf(0.7 - float(a.at) / a.needs.size(), 0.0, 0.7))
	var tt: float = _time + w.seed
	match n:
		"blanket": p.x += sin(_time * 46.0) * 2.6 * calm
		"water": st *= Vector2(1.0 + 0.035 * sin(tt * 9.0) * calm, 1.0 - 0.03 * sin(tt * 9.0) * calm)
		"bandage": turn = 0.13 + 0.05 * sin(tt * 4.0) * calm
		"food": p.y -= absf(sin(tt * 5.0)) * 5.0 * calm
		"bed": st *= Vector2(1.06, 0.84 + 0.02 * sin(tt * 1.6) * calm)
		"ball":
			var x := sin(tt * 1.5)
			p.x += x * s * 0.16 * calm
			flip = cos(tt * 1.5) > 0.0
			turn = 0.05 * sin(tt * 10.0) * calm
	if strong or w.glad > 0.0:
		p.y -= absf(sin(_time * 7.0 + w.seed)) * s * 0.09 * calm
		turn = 0.06 * sin(_time * 7.0 + w.seed) * calm
	if a.id == pick and not strong:
		draw_set_transform(w.p, 0.0, Vector2(s * 0.5, s * 0.15))
		draw_arc(Vector2.ZERO, 1.0 + 0.04 * sin(_time * 5.0) * calm, 0, TAU, 40, Color(1.0, 0.93, 0.5, 0.95), 0.09, true)
		draw_set_transform(Vector2.ZERO)
	_shade(w.p, s * 0.75)
	_put(_art[a.who], p, s, flip, turn, st, tint)
	# One dot for each step, and a ring while it rests.
	var top: Vector2 = w.p - Vector2(0, s * 1.02)
	var gap := minf(20.0, s * 0.14)
	for i in a.needs.size():
		var c := top + Vector2((i - (a.needs.size() - 1) * 0.5) * gap, 0)
		draw_circle(c, gap * 0.42, Color(0.08, 0.14, 0.06, 0.8))
		draw_circle(c, gap * 0.3, Color("8fe06a") if i < a.at else Color(1, 1, 1, 0.55))
	if strong:
		var g := gap * 2.2 * (1.0 + 0.08 * sin(_time * 6.0) * calm)
		draw_texture_rect(_thing.heart, Rect2(top - Vector2(g * 0.5, g * 1.25), Vector2(g, g)), false)
	elif a.rest > 0.0:
		var z := fmod(_time * 0.7 + w.seed, 1.0)
		draw_string_outline(font, top + Vector2(18 + z * 14.0, -10 - z * 30.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0.08, 0.14, 0.06, 1.0 - z))
		draw_string(font, top + Vector2(18 + z * 14.0, -10 - z * 30.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 1, 1, 1.0 - z))

func _tray() -> void:
	var s := tray_size()
	var a := chosen_animal()
	var n := game.need(a) if not a.is_empty() else ""
	draw_style_box(BTUI.box(Color(0.08, 0.14, 0.06, 0.62), 26, 0), Rect2(size.x * 0.5 - s * 3.24, size.y - s * 1.16 - 28.0, s * 6.48, s * 1.16))
	for i in 6:
		var id: String = game.cfg.needs[i]
		var on := n != "" and game.is_marked(a) and id == n
		var z := s * 0.47 * (1.0 - 0.12 * float(_press.get(id, 0.0)) + (0.05 * sin(_time * 7.0) if on and BT.motion() else 0.0))
		var c := tray_at(i)
		draw_circle(c, z, Color("fff6d8") if on else Color(1, 1, 1, 0.9 if n != "" else 0.45))
		if on:
			draw_arc(c, z, 0, TAU, 40, Color("f2b632"), 5.0, true)
		draw_texture_rect(_thing[id], Rect2(c - Vector2(z, z) * 0.82, Vector2(z, z) * 1.64), false, Color(1, 1, 1, 1.0 if n != "" else 0.5))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		touch(event.position)

func touch(at: Vector2) -> void:
	for i in 6:
		if at.distance_to(tray_at(i)) < tray_size() * 0.53:
			var a := chosen_animal()
			if not a.is_empty() and game.need(a) != "":
				given.emit(a, game.cfg.needs[i], place_of(a) - Vector2(0, animal_size() * 0.9))
			return
	var best := {}
	var near := animal_size() * 0.72
	for a in game.pens:
		var d := at.distance_to(place_of(a) - Vector2(0, animal_size() * 0.45))
		if d < near:
			near = d
			best = a
	if best.is_empty():
		return
	if game.is_strong(best):
		opened.emit(best, place_of(best))
	else:
		pick = best.id
		_who[best.id].hop = 1.0
		chosen.emit(best)
