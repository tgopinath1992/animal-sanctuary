class_name SanctuaryStage
extends BTStage3D
## The sanctuary in 3D: animals in care, six things to give, and the gate to the wild beyond it.

signal given(a: Dictionary, thing: String, where: Vector3)
signal opened(a: Dictionary, where: Vector3)
signal chosen(a: Dictionary)

const TEAM := ["vet", "keeper", "helper", "helper2"]
const GATE := Vector3(3.5, 0, -3.3)
## How big each kind stands in its pen.
const BIG := {"hedgehog": 1.5, "owl": 1.2, "squirrel": 1.2, "fawn": 1.35, "fox": 1.5, "redpanda": 1.5, "pangolin": 1.6, "otter": 1.75, "flamingo": 1.0, "elephant": 1.25, "snowleopard": 1.45, "tiger": 1.5}
var game: SanctuaryGame
## The id of the animal that gets the next thing.
var pick := 0
var _thing := {}
## id -> {p, born, hop, glad, slot, seed}
var _who := {}
## Animals on their way out: {who, p, t}
var _going: Array = []
var _hearts: Array = []
## Things that fly from the tray or the team to an animal.
var _fly: Array = []
var _press := {}
var _built := ""
var _staff: Array = []

func _ready() -> void:
	super()
	models("res://assets/models.bin")
	for n in game.cfg.needs + ["heart"]:
		_thing[n] = load("res://assets/things/%s.webp" % n)
	for i in 4:
		_staff.append({"p": Vector3(-3.0 + i * 1.4, 0, -1.9), "yaw": 0.0, "to": Vector3.ZERO, "wait": 0.0})
	idle_turn = 0.0
	idle_swing = 0.5
	yaw = 0.22
	pitch = 0.5
	lift = -0.075
	turn_hint_at = 0.25
	_build()

func tray_size() -> float:
	return minf(size.x / 6.6, size.y * 0.17)

func tray_at(i: int) -> Vector2:
	return Vector2(size.x * 0.5 + (i - 2.5) * tray_size() * 1.06, size.y - tray_size() * 0.58 - 28.0)

func columns() -> int:
	var n := game.space()
	return n if n <= 3 else (ceili(n / 2.0))

func slot_at(i: int) -> Vector3:
	var c := columns()
	@warning_ignore("integer_division")
	var r := i / c
	var two := game.space() > 3
	var x := i - r * c - (c - 1) * 0.5
	return Vector3((x + (0.0 if not two else (0.16 if r else -0.16))) * 2.25, 0, (-0.35 + 2.35 * r if two else 0.5) - 0.08 * x * x)

func gate_at() -> Vector3:
	return GATE

func chosen_animal() -> Dictionary:
	for a in game.pens:
		if a.id == pick:
			return a
	return {}

func place_of(a: Dictionary) -> Vector3:
	return _who[a.id].p if _who.has(a.id) else Vector3.ZERO

func head_of(a: Dictionary) -> Vector3:
	return place_of(a) + Vector3(0, {"flamingo": 1.95, "squirrel": 1.45, "fawn": 1.6, "elephant": 1.65, "owl": 1.55}.get(a.who, 1.25), 0)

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

func love(at: Vector3, n := 6) -> void:
	if BT.motion():
		for k in n:
			_hearts.append({"p": at + Vector3(randf_range(-0.5, 0.5), randf_range(-0.2, 0.3), randf_range(-0.5, 0.5)), "t": -0.07 * k, "s": randf_range(0.6, 1.1)})

func give(a: Dictionary, thing: String) -> void:
	_press[thing] = 1.0
	if BT.motion():
		var from: Vector3 = _staff[0].p + Vector3(0, 1.2, 0)
		for s in _staff.slice(0, _team()):
			if s.p.distance_to(place_of(a)) < from.distance_to(place_of(a)):
				from = s.p + Vector3(0, 1.2, 0)
		_fly.append({"thing": thing, "a": from, "b": place_of(a) + Vector3(0, 0.7, 0), "t": 0.0})
	if _who.has(a.id):
		_who[a.id].glad = 1.0

func leave(a: Dictionary, from: Vector3) -> void:
	_going.append({"who": a.who, "a": from, "p": from, "t": 0.0, "yaw": 0.0})
	love(from + Vector3(0, 1.2, 0), 9)

func _team() -> int:
	return clampi(1 + game.upgrades.level("nurse") + int(game.upgrades.level("keepers") > 2), 1, 4)

# ---- the place ----
func _build() -> void:
	var key := "%d:%d" % [game.place, game.wild]
	if key == _built:
		return
	_built = key
	fit = [Vector2(7.9, 7.2), Vector2(8.0, 7.6), Vector2(8.9, 8.4), Vector2(10.6, 9.6)][game.place]
	target = Vector3(0, 0.6, 0.3)
	clear_still()
	var s: String = game.cfg.places[game.place].scene
	var land: Color = {"yard": Color("6aa048"), "river": Color("68a050"), "reserve": Color("9c9450")}[s]
	match s:
		"yard": air(Color("3f94e0"), Color("d8f2ff"), Color("78b04e"), 0.7)
		"river": air(Color("3a9ad8"), Color("dff6ff"), Color("78b04e"), 0.6)
		_: air(Color("4a8ce0"), Color("ffe6b8"), Color("b0a850"), 0.5)
	light(Vector3(-50, 34, 0), Color("fff0cc"), 0.74, Color("c8dcf0"), 0.43)
	slab(Vector3(0, -0.12, 0), Vector3(150, 1, 150), land)
	still_t("disc", Transform3D(Basis.from_scale(Vector3(fit.x * 0.58, 0.3, fit.x * 0.5)), Vector3(0, -0.03, 0.3)), land.lightened(0.1))
	still_t("disc", Transform3D(Basis.from_scale(Vector3(fit.x * 0.5, 0.3, fit.x * 0.38)), Vector3(0, 0.0, 0.4)), Color("ccb480"))
	# Every pen has its own soft place.
	for i in game.space():
		still_t("disc", Transform3D(Basis.from_scale(Vector3(0.98, 0.3, 0.9)), slot_at(i) + Vector3(0, 0.03, 0)), [Color("a8d878"), Color("98cc6c")][i % 2])
	# The fence, with the gate to the wild at the back.
	for i in 15:
		var x := -7.5 + i * 1.07
		if absf(x + 0.5 - GATE.x) > 1.5:
			still("rail", Vector3(x + 0.5, 0, GATE.z), 0.0, 1.07)
			still("post", Vector3(x, 0, GATE.z))
	for i in 7:
		slab(Vector3(GATE.x - 0.1 * i, 0.0, GATE.z + 0.2 + i * 0.5), Vector3(0.9, 0.1, 0.4), Color("f2e4bc"))
	still("clinic" if game.place else "barn", Vector3(-3.9, -0.03, -2.3), 0.55, 1.0)
	still("van", Vector3(-4.9, -0.1, 0.9), 1.3, 0.85)
	if s == "river":
		for i in 12:
			still_t("disc", Transform3D(Basis.from_scale(Vector3(3.0, 0.3, 1.5)), Vector3(-22 + i * 4.0, -0.09, -6.4 + sin(i * 0.8) * 1.0)), Color("5cc4ec"))
			still(["lily", "reed"][i % 2], Vector3(-16 + i * 2.7, -0.08, -5.6 + sin(i * 2.0) * 0.8), i, 1.4)
	for i in 70:
		var a := i * 2.4
		var r := 7.8 + sqrt(i) * 1.9
		var p := Vector3(sin(a) * r, -0.12, cos(a) * r)
		if s == "river" and absf(p.z + 6.4) < 2.6:
			continue
		var what: String = {"yard": ["tree", "flower", "pine", "bush", "appletree", "grass", "flower2"], "river": ["tree", "reed", "bush", "flower", "pine", "grass", "berries"], "reserve": ["acacia", "grass", "rock", "acacia", "bush", "flower2", "grass"]}[s][i % 7]
		still(what, p, a, {"tree": 1.7, "appletree": 1.7, "pine": 1.8, "acacia": 2.0, "rock": 1.5}.get(what, 1.0))
	for i in 24:
		var a := i * TAU / 24.0
		var tall := i % 3 == 0
		still("mount" if tall else "hill", Vector3(sin(a) * 40.0, -0.5, cos(a) * 40.0), a, 9.0 if tall else 8.0, land.lightened(0.2) if not tall else Color.WHITE)
	keep()

func _scene(real: float) -> void:
	var delta := real * Engine.time_scale
	var calm := 1.0 if BT.motion() else 0.0
	sync()
	_build()
	for id in _who:
		var w: Dictionary = _who[id]
		w.born += delta
		w.hop = maxf(w.hop - delta * 1.5, 0.0)
		w.glad = maxf(w.glad - delta * 0.9, 0.0)
		w.p = slot_at(w.slot)
	for a in game.pens:
		if _who.has(a.id):
			_animal(a, calm)
	# Out through the gate and away over the meadow.
	for g in _going:
		g.t += delta * 0.42
		var was: Vector3 = g.p
		var u: float = g.t
		g.p = g.a.lerp(GATE + Vector3(0, 0, 0.4), minf(u * 1.7, 1.0)) if u < 0.59 else (GATE + Vector3(0, 0, 0.4)).lerp(GATE + Vector3(1.5, 0, -7.0), (u - 0.59) / 0.41)
		var go: Vector3 = g.p - was
		if go.length() > 0.001:
			g.yaw = atan2(go.x, go.z)
		put(g.who, g.p + Vector3(0, absf(sin(_clock * 11.0)) * 0.22 * calm, 0), g.yaw, BIG[g.who] * (1.0 - 0.4 * maxf(u - 0.6, 0.0)), Color(_clock * 13.0, calm, 0, 0))
	_going = _going.filter(func(g: Dictionary) -> bool: return g.t < 1.0)
	put("gate", GATE, 0.0, 1.0)
	var wide := 1.35 if not _going.is_empty() else 0.15
	put("door", GATE + Vector3(-1.05, 0, 0), wide, 1.0)
	put("door", GATE + Vector3(1.05, 0, 0), PI - wide, 1.0)
	_people(delta, calm)
	_wild(calm)
	for f in _fly:
		f.t += real * 2.2
		put(f.thing, f.a.lerp(f.b, f.t) + Vector3(0, sin(f.t * PI) * 1.3, 0), f.t * 5.0, 1.0)
	_fly = _fly.filter(func(f: Dictionary) -> bool: return f.t < 1.0)
	for h in _hearts:
		h.t += real
		if h.t > 0.0:
			put("heart", h.p + Vector3(0, h.t * 1.3, 0), yaw + 0.4 * sin(h.t * 6.0), h.s * 0.75 * sin(clampf(h.t, 0.0, 1.0) * PI), Color(0, 0, 0.2, 0))
	_hearts = _hearts.filter(func(h: Dictionary) -> bool: return h.t < 1.0)
	for k in _press.keys():
		_press[k] = _press[k] - real * 3.0
		if _press[k] <= 0.0:
			_press.erase(k)

## The team walks to whoever is next, and looks after the others in between.
func _people(delta: float, calm: float) -> void:
	for i in _team():
		var s: Dictionary = _staff[i]
		s.wait -= delta
		var who := chosen_animal() if i == 0 else {}
		if not who.is_empty() and game.need(who) != "":
			s.to = place_of(who) + Vector3(0.95, 0, -0.75)
		elif s.wait <= 0.0:
			s.wait = randf_range(2.0, 5.0)
			s.to = Vector3(randf_range(-3.6, 3.6), 0, randf_range(-2.3, -1.4)) if game.pens.is_empty() or randf() < 0.4 else place_of(game.pens.pick_random()) + Vector3([-1.0, 1.0].pick_random(), 0, -0.8)
		var way: Vector3 = s.to - s.p
		var go := way.length() > 0.12 and calm > 0.0
		if go:
			s.p += way.normalized() * minf(delta * 1.7, way.length())
			s.yaw = lerp_angle(s.yaw, atan2(way.x, way.z), 0.14)
		else:
			s.yaw = lerp_angle(s.yaw, -0.9 if i == 0 else 0.3, 0.06)
		put(TEAM[i], s.p, s.yaw, 0.95, Color(_clock * 9.0 + i, float(go), 0, 0))

## Everybody who was set free lives out there, round the whole place.
func _wild(calm: float) -> void:
	var kinds: Array = game.free.keys()
	var n := 0
	for k in kinds.size():
		for j in mini(int(game.free[kinds[k]]), 3):
			var dir := 1.0 if n % 2 else -1.0
			var w := _clock * (0.03 + 0.008 * (n % 3)) * calm * dir + n * 2.4
			var p := Vector3(sin(w) * (8.3 + n % 4), -0.1, cos(w) * (7.4 + n % 4))
			n += 1
			if (p - target).dot(cam.basis.z) > 1.0:
				continue
			put(kinds[k], p, w + PI * 0.5 * dir, float(BIG[kinds[k]]) * 0.95, Color(_clock * 6.0 + n, calm * 0.8, 0, 0))
	for i in 1 + game.wild:
		var a := i * 1.7 + 2.6 + _clock * 0.01 * calm
		var p := Vector3(sin(a) * 15.0, 5.0 + i * 0.9 + 0.3 * sin(_clock * 0.6 + i), cos(a) * 15.0)
		if not hides(p):
			put("balloon", p, _clock * 0.1, 1.2, Color(0, 0, 0.05, 0), [Color("ffd24a"), Color("8ad8ff"), Color("ff9ac0"), Color("b0f08a"), Color("d0a8ff")][i % 5])
	for i in 6:
		var a := i * 1.1 + _clock * 0.012 * calm
		var p := Vector3(sin(a) * 22.0, 8.0 + i % 3 * 1.5, cos(a) * 22.0)
		if not hides(p):
			put("cloud", p, a, 2.6)
	for i in 7:
		var t := _clock * 0.5 * calm + i * 2.0
		put("butterfly", Vector3(sin(t + i) * 3.6, 1.1 + 0.5 * sin(t * 2.3), cos(t * 0.8 + i * 2) * 2.6 + 0.3), t * 2.0, 1.1, Color(_clock * 9.0 + i, calm, 0.1, 0), [Color("ff8ac0"), Color("ffd24a"), Color("8ad0ff")][i % 3])

func _animal(a: Dictionary, calm: float) -> void:
	var w: Dictionary = _who[a.id]
	var p: Vector3 = w.p
	if w.born < 1.0:
		# The crate lands, and then it opens.
		var u := clampf(w.born / 0.45, 0.0, 1.0)
		put_t("crate", Transform3D(Basis(Vector3.BACK, sin(_clock * 30.0) * 0.05 * calm if u >= 1.0 else 0.0), p + Vector3(0, (1.0 - u * u) * 5.0 * calm, 0)))
		return
	var k: float = BIG[a.who] * lerpf(0.4, 1.0, minf((w.born - 1.0) * 4.0, 1.0))
	var n := game.need(a)
	var strong := game.is_strong(a)
	var tt: float = _clock + w.seed
	var st := Vector3(1.0, 1.0 + 0.016 * sin(_clock * 2.2 + w.seed) * calm, 1.0)
	var turn: float = yaw * 0.6 + 0.3 * sin(w.seed * 5.0) + 0.2 * sin(tt * 0.7) * calm
	var roll := 0.0
	var tilt := 0.0
	var walk := 0.0
	var had: Array = a.needs.slice(0, a.at)
	match n:
		"blanket": p.x += sin(_clock * 46.0) * 0.035 * calm
		"water": tilt = 0.12 + 0.06 * sin(tt * 9.0) * calm
		"bandage": roll = 0.16 + 0.05 * sin(tt * 4.0) * calm
		"food":
			p.y += absf(sin(tt * 5.0)) * 0.08 * calm
			tilt = -0.14
		"bed": st *= Vector3(1.06, 0.82 + 0.02 * sin(tt * 1.6) * calm, 1.06)
		"ball":
			var t := tt * 1.5
			p += Vector3(sin(t), 0, cos(t)) * 0.28 * calm
			turn = t + PI * 0.5
			walk = calm
	if strong or w.glad > 0.0:
		p.y += absf(sin(_clock * 7.0 + w.seed)) * 0.28 * calm
		roll = 0.07 * sin(_clock * 7.0 + w.seed) * calm
		walk = 0.6 * calm
	if w.hop > 0.0:
		p.y += absf(sin(w.hop * PI * 2.0)) * 0.3 * calm
	if "bed" in had:
		put("bed", w.p + Vector3(0, 0.02, 0), 0.0, 1.5)
		p.y += 0.16
	var pale := Color.WHITE.lerp(Color(0.66, 0.68, 0.74), clampf(0.7 - float(a.at) / a.needs.size(), 0.0, 0.7))
	var b := (Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, roll)).scaled_local(st * k)
	put_t(a.who, Transform3D(b, p), Color(_clock * 8.0 + w.seed, walk, 0.03 + 0.15 * w.glad, 0), pale)
	# What it was given stays with it.
	var fwd := Vector3(sin(turn), 0, cos(turn))
	var side := Vector3(fwd.z, 0, -fwd.x)
	if "food" in had:
		put("food", w.p + side * 0.85 + fwd * 0.35 + Vector3(0, 0.03, 0), 0.0, 0.8)
	if "water" in had:
		put("water", w.p - side * 0.85 + fwd * 0.35 + Vector3(0, 0.03, 0), 0.0, 0.8)
	if "ball" in had:
		var q := tt * 1.3
		put_t("ball", Transform3D(Basis(Vector3(1, 0, 0), q * 2.0), w.p + Vector3(sin(q) * 0.5, 0.2 + absf(sin(q * 3.0)) * 0.3 * calm, 0.95)))
	if "blanket" in had and not a.who in ["flamingo", "owl", "squirrel"]:
		var high: float = {"hedgehog": 0.5, "fawn": 0.72, "fox": 0.56, "redpanda": 0.56, "pangolin": 0.55, "otter": 0.44, "elephant": 0.92, "snowleopard": 0.6, "tiger": 0.6}.get(a.who, 0.6)
		var broad := 1.15 if a.who == "elephant" else (1.0 if a.who in ["hedgehog", "pangolin"] else 0.72)
		put_t("blanket", Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.BACK, roll)).scaled_local(Vector3(broad * 0.86, 0.5, 0.52) * k), p + Vector3(0, high * k * st.y - 0.02, 0) - fwd * 0.1 * k))
	if "bandage" in had and not a.who in ["flamingo", "owl", "squirrel", "hedgehog", "pangolin"]:
		put("bandage", p + (fwd * 0.27 + side * 0.13 + Vector3(0, 0.16, 0)) * k, turn, 0.55 * (1.7 if a.who == "elephant" else 1.0))
	if a.id == pick and not strong:
		for i in 10:
			var q := i * TAU / 10.0 + _clock * 0.8 * calm
			put("bit", w.p + Vector3(sin(q) * 1.05, 0.1 + 0.04 * sin(_clock * 5.0 + i), cos(q) * 0.98), q, 1.2, Color(0, 0, 0.9, 0), Color("ffe06a"))

func _over() -> void:
	var calm := 1.0 if BT.motion() else 0.0
	for a in game.pens:
		if not _who.has(a.id) or _who[a.id].born < 1.0:
			continue
		# One dot for each step, and a ring while it rests.
		var at := head_of(a)
		var top := spot(at) - Vector2(0, 12)
		var gap := clampf(scale_at(at) * 0.26, 11.0, 20.0)
		for i in a.needs.size():
			var c := top + Vector2((i - (a.needs.size() - 1) * 0.5) * gap, 0)
			over.draw_circle(c, gap * 0.45, Color(0.08, 0.14, 0.06, 0.85))
			over.draw_circle(c, gap * 0.32, Color("8fe06a") if i < a.at else Color(1, 1, 1, 0.7))
		if game.is_strong(a):
			var g := gap * 2.4 * (1.0 + 0.08 * sin(_clock * 6.0) * calm)
			over.draw_texture_rect(_thing.heart, Rect2(top - Vector2(g * 0.5, g * 1.25), Vector2(g, g)), false)
		elif a.rest > 0.0:
			var z := fmod(_clock * 0.7 + _who[a.id].seed, 1.0)
			word(top + Vector2(24 + z * 14.0, -10 - z * 30.0), "z", 30, Color(1, 1, 1, 1.0 - z), Color(0.08, 0.14, 0.06))
	_tray()

func _tray() -> void:
	var s := tray_size()
	var a := chosen_animal()
	var n := game.need(a) if not a.is_empty() else ""
	over.draw_style_box(BTUI.box(Color(0.08, 0.14, 0.06, 0.62), 26, 0), Rect2(size.x * 0.5 - s * 3.24, size.y - s * 1.16 - 28.0, s * 6.48, s * 1.16))
	for i in 6:
		var id: String = game.cfg.needs[i]
		var on := n != "" and game.is_marked(a) and id == n
		var z := s * 0.47 * (1.0 - 0.12 * float(_press.get(id, 0.0)) + (0.05 * sin(_clock * 7.0) if on and BT.motion() else 0.0))
		var c := tray_at(i)
		over.draw_circle(c, z, Color("fff6d8") if on else Color(1, 1, 1, 0.9 if n != "" else 0.45))
		if on:
			over.draw_arc(c, z, 0, TAU, 40, Color("f2b632"), 5.0, true)
		over.draw_texture_rect(_thing[id], Rect2(c - Vector2(z, z) * 0.82, Vector2(z, z) * 1.64), false, Color(1, 1, 1, 1.0 if n != "" else 0.5))

# ---- fingers ----
func _tray_hit(at: Vector2) -> int:
	for i in 6:
		if at.distance_to(tray_at(i)) < tray_size() * 0.53:
			return i
	return -1

func _grab(at: Vector2) -> bool:
	var i := _tray_hit(at)
	if i >= 0:
		touch(at)
	return i >= 0

func _tap(at: Vector2) -> void:
	touch(at)

func touch(at: Vector2) -> void:
	var i := _tray_hit(at)
	if i >= 0:
		var a := chosen_animal()
		if not a.is_empty() and game.need(a) != "":
			given.emit(a, game.cfg.needs[i], head_of(a))
		return
	var best := {}
	var near := INF
	for a in game.pens:
		var p := place_of(a) + Vector3(0, 0.6, 0)
		var d := at.distance_to(spot(p))
		if d < near and d < maxf(scale_at(p) * 1.05, 44.0):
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
