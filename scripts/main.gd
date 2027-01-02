extends BTShell
## Screen and controls of Animal Sanctuary.

const UP_ART := {"keepers": "stethoscope", "comfort": "bed", "van": "crate", "nurse": "lens", "fame": "heart"}
var game: SanctuaryGame
var view: SanctuaryStage
var _money: PanelContainer
var _coins: Label
var _rate: Label
var _where: PanelContainer
var _name: Label
var _room: Label
var _hint: Label
var _seen := ""
var _coin_wait := 3.0

func _ready() -> void:
	tabs = ["pens", "team", "book", "home", "more"]
	tab_icons = {"pens": "things/heart.webp", "team": "things/stethoscope.webp", "book": "animals/fox.webp", "home": "things/gate.webp", "more": "things/tree.webp"}
	save_name = "animal_sanctuary"
	save_version = SanctuaryGame.SAVE_VERSION
	stage_share = 0.58
	lively = true
	gift_icon = "things/heart.webp"
	goal_defs = [{"stat": "cared", "step": 6, "growth": 1.5}, {"stat": "freed", "step": 2, "growth": 1.4}, {"stat": "buys", "step": 3, "growth": 1.2}, {"stat": "kinds", "step": 1, "top": 12}, {"stat": "trusted", "step": 2, "growth": 1.3}]
	colors.merge({"paper": Color("eaf1dc"), "card": Color("fdfff8"), "ink": Color("1f3312"), "soft": Color("536844"), "line": Color("c8d8ad"), "accent": Color("3f7d23"), "good": Color("b3541e"), "night": Color("14240f")}, true)
	for s in ["tap", "care", "gate", "buy", "good", "no"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("air", "res://audio/air.wav")
	start()
	BT.audio.music("air")

func _new_game() -> void:
	game = SanctuaryGame.new()
	_seen = ""
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))
	game.freed.connect(_on_freed)

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)

func _save_game() -> Dictionary:
	return game.to_dict()

func _animal_name(who: String) -> String:
	return BT.t("animal." + who)

func _on_freed(a: Dictionary, coins: float, first: bool) -> void:
	var p := view.place_of(a)
	view.leave(a, p)
	view.say(p + Vector3(0, 1.6, 0), "+" + BTNumber.short(coins), Color("ffe08a"))
	fly_coins(view.spot(p + Vector3(0, 0.8, 0)), 8)
	BT.audio.play("gate", 1.0, 0.7)
	BT.haptics.pulse(25)
	if first:
		later(popup.bind(load("res://assets/animals/%s.webp" % a.who), BT.t("free.new"), _animal_name(a.who), BT.t("animal.%s.fact" % a.who) + ("\n" + BT.t("free.first") if game.stats.value("freed") == 1 else "")))
	else:
		toast(BT.t("free.toast", {"n": _animal_name(a.who).to_lower()}))

func _make_stage() -> Control:
	view = SanctuaryStage.new()
	view.game = game
	view.font = heading
	view.given.connect(func(a: Dictionary, thing: String, p: Vector3) -> void: _give(a, thing, p))
	view.opened.connect(func(a: Dictionary, _p: Vector3) -> void: game.let_go(a))
	view.chosen.connect(func(_a: Dictionary) -> void:
		if tab == "pens" and not is_busy():
			open_tab(tab))
	return view

func _give(a: Dictionary, thing: String, p: Vector3) -> void:
	if game.care(a, thing):
		view.give(a, thing)
		view.say(p, BT.t("care.good"), Color("c6ff9e"))
		view.love(p, 3)
		BT.audio.play("care", randf_range(0.95, 1.1), 0.7)
		BT.haptics.pulse(10)
	else:
		view.say(p, BT.t("care.wrong"), Color("ffd0b8"))
		BT.audio.play("no", 1.0, 0.5)

func _worth() -> float:
	return maxf(game.rate(), float(game.cfg.places[game.place].worth) * 1.2 * game.bonus())

func _auto() -> void:
	var did := game.help(0.35)
	if did.get("did", "") == "care":
		view.give(did.a, did.thing)
		view.love(view.head_of(did.a), 2)
		BT.audio.play("care", randf_range(0.95, 1.1), 0.25)
	if auto_buy(game.upgrades, 0.4):
		game.stats.add("buys")

func _big() -> Callable:
	var coins := game.wallet.get_amount("coins")
	if game.can_move():
		return _move if coins >= float(game.cfg.places[game.place + 1].cost) else Callable()
	return _protect if game.can_protect() and coins >= float(game.cfg.wild[game.wild].cost) else Callable()

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10)
	_money.add_child(v)
	_coins = title("0", 38, Color("ffe08a"))
	v.add_child(_coins)
	_rate = BTUI.label("", 20, Color("e3efd6"))
	v.add_child(_rate)
	_where = dark_panel()
	hud.add_child(_where)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", -6)
	_where.add_child(w)
	_name = title("", 27, Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_name)
	_room = BTUI.label("", 20, Color("e3efd6"))
	_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_room)
	_hint = title("", 25, Color("fff2b8"))
	_hint.add_theme_color_override("font_outline_color", col("night"))
	_hint.add_theme_constant_override("outline_size", 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(_hint)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	_hint.position = Vector2(20, 118 + inset)
	_hint.size = Vector2(hud.size.x - 40, 40)

func _tick(delta: float) -> void:
	game.tick(delta)

func _update() -> void:
	var own := game.wallet.get_amount("coins")
	_coins.text = BTNumber.short(floorf(own))
	_rate.text = BT.t("hud.rate", {"n": BTNumber.short(game.rate())})
	_money.reset_size()
	_name.text = BT.t("place." + game.cfg.places[game.place].id)
	_room.text = BT.t("hud.pens", {"a": game.pens.size(), "b": game.space()})
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	air.kind = ["petals", "leaves", "motes", "motes"][game.place]
	air.color = [Color("ffd1e0"), Color("d8b04a"), Color("ffffff"), Color("fff0b0")][game.place]
	var strong := game.pens.any(game.is_strong)
	_hint.text = BT.t("hint.free") if strong and game.stats.value("freed") < 2 else (BT.t("hint.care") if game.stats.value("cared") < 4 and not game.pens.is_empty() else "")
	_coin_wait -= 0.1
	if _coin_wait <= 0.0 and game.rate() > 0.0:
		# Visitors at the gate give something.
		_coin_wait = 2.4
		fly_coins(view.spot(view.gate_at() + Vector3(0, 1.5, 0)), 2)
	var seen := ""
	for a in game.pens:
		seen += "%d:%d:%d:%s," % [a.id, a.at, int(a.rest > 0.0), a.id == view.pick]
	if seen != _seen:
		_seen = seen
		if tab == "pens" and not is_busy():
			open_tab(tab)
	badge("pens", strong)
	badge("team", game.cfg.upgrades.any(func(u: Dictionary) -> bool: return not game.upgrades.is_maxed(u.id) and own >= game.upgrades.next_cost(u.id)))
	badge("home", (game.can_move() and own >= float(game.cfg.places[game.place + 1].cost)) or (game.can_protect() and own >= float(game.cfg.wild[game.wild].cost)))

func _fill_tab(id: String) -> void:
	match id:
		"pens": _tab_pens()
		"team": _tab_team()
		"book": _tab_book()
		"home": _tab_home()
		"more": _tab_more()

func _tab_pens() -> void:
	if game.pens.is_empty():
		list.add_child(BTUI.label(BT.t("care.empty"), 23, col("soft"), true))
	for a in game.pens:
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/animals/%s.webp" % a.who), 92))
		var n := game.need(a)
		var text := BT.t("care.strong") if game.is_strong(a) else (BT.t("care.rest") if n == "" else BT.t("clue." + n))
		if n != "" and game.is_marked(a):
			text += " " + BT.t("care.help", {"n": BT.t("need." + n).to_lower()})
		words(h, _animal_name(a.who) + ("  ◀" if a.id == view.pick and not game.is_strong(a) else ""), text + "\n" + BT.t("care.trust", {"n": roundi(a.trust * 100)}))
		if game.is_strong(a):
			side_button(h, BT.t("care.free"), col("good"), func() -> void: game.let_go(a))
		elif n != "" and a.id != view.pick:
			side_button(h, BT.t("need." + n) if game.is_marked(a) else "?", col("accent"), func() -> void:
				if game.is_marked(a):
					_give(a, n, view.head_of(a))
				else:
					view.pick = a.id
					open_tab("pens"))

func _tab_team() -> void:
	for u in game.cfg.upgrades:
		var id: String = u.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/things/%s.webp" % UP_ART[id]), 84))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass)
		b.pressed.connect(func() -> void:
			if game.upgrades.buy(id, game.wallet):
				game.stats.add("buys")
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			var n := game.upgrades.level(id)
			var full := game.upgrades.is_maxed(id)
			w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": n})]
			w[1].text = BT.t("up.nurse.%d" % n) if id == "nurse" else BT.t("up.%s.info" % id, {"n": {"keepers": snappedf(game.hand_time(), 0.1), "comfort": snappedf(game.rest_time(), 0.1), "van": snappedf(game.arrive_time(), 0.1), "fame": n * 25}[id]})
			b.text = BT.t("ui.max") if full else BTNumber.short(game.upgrades.next_cost(id))
			b.disabled = full or game.wallet.get_amount("coins") < game.upgrades.next_cost(id))

func _tab_book() -> void:
	list.add_child(title(BT.t("book.title", {"a": game.free.size(), "b": game.cfg.animals.size()}), 25, col("ink")))
	list.add_child(BTUI.label(BT.t("book.info"), 22, col("soft"), true))
	for x in game.cfg.animals:
		var n: int = game.free.get(x.id, 0)
		var h := card()
		var i := BTUI.icon(load("res://assets/animals/%s.webp" % x.id), 96)
		if n == 0:
			i.modulate = Color(0, 0, 0, 0.3)
		h.add_child(i)
		if n == 0:
			words(h, "?", BT.t("book.unknown"))
		else:
			words(h, _animal_name(x.id), BT.t("animal.%s.fact" % x.id) + "\n" + BT.t("book.count", {"n": n}))
			h.add_child(_stars(game.stars(x.id)))

func _tab_home() -> void:
	if game.can_move():
		var p: Dictionary = game.cfg.places[game.place + 1]
		var new: Array = game.cfg.animals.filter(func(a: Dictionary) -> bool: return int(a.place) == game.place + 1).map(func(a: Dictionary) -> String: return _animal_name(a.id).to_lower())
		var h := card()
		words(h, BT.t("place.next", {"n": BT.t("place." + p.id)}), BT.t("place.next.info", {"s": int(p.space), "a": ", ".join(new)}))
		var b := side_button(h, BTNumber.short(p.cost), col("good"), _move)
		live.append(func() -> void: b.disabled = game.wallet.get_amount("coins") < float(p.cost))
	list.add_child(title(BT.t("wild.title", {"a": game.wild, "b": game.cfg.wild.size()}), 25, col("ink")))
	list.add_child(BTUI.label(BT.t("wild.locked" if game.can_move() else "wild.info"), 22, col("soft"), true))
	for i in game.cfg.wild.size():
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/things/tree.webp"), 80))
		words(h, BT.t("wild." + game.cfg.wild[i].id), BT.t("wild.done") if i < game.wild else "")
		if i < game.wild:
			h.add_child(title(BT.t("ui.done"), 24, col("good")))
		elif i == game.wild and not game.can_move():
			var b := side_button(h, BTNumber.short(game.cfg.wild[i].cost), col("good"), _protect)
			live.append(func() -> void: b.disabled = game.wallet.get_amount("coins") < float(game.cfg.wild[i].cost))
		else:
			h.modulate.a = 0.55

func _move() -> void:
	if game.move():
		BT.audio.play("good", 0.8)
		BT.haptics.pulse(50)
		store()
		open_tab("home")
		var id: String = game.cfg.places[game.place].id
		popup(load("res://assets/places/%s.webp" % game.cfg.places[game.place].scene), BT.t("place.moved"), BT.t("place." + id), BT.t("place.%s.info" % id), [], 300.0)

func _protect() -> void:
	if game.protect():
		BT.audio.play("good")
		BT.haptics.pulse(50)
		store()
		open_tab("home")
		popup(load("res://assets/things/tree.webp"), BT.t("wild.done"), BT.t("wild." + game.cfg.wild[game.wild - 1].id), BT.t("wild.info"))
		if game.wild == game.cfg.wild.size():
			later(popup.bind(load("res://assets/things/heart.webp"), "", BT.t("win.title"), BT.t("win.info")))

func _tab_more() -> void:
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("accent") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	if v > 0.0:
		later(popup.bind(load("res://assets/things/heart.webp"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

func _key(code: Key) -> void:
	if code == KEY_SPACE:
		# The next animal: open the gate, or look at somebody else.
		for a in game.pens:
			if game.is_strong(a):
				game.let_go(a)
				return
		for i in game.pens.size():
			if game.pens[i].id == view.pick:
				view.pick = game.pens[(i + 1) % game.pens.size()].id
				view.chosen.emit(game.pens[(i + 1) % game.pens.size()])
				return
	var i := [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y].find(code)
	if i >= 0 and not view.chosen_animal().is_empty():
		view.touch(view.tray_at(i))

## The font has no star, so the three stars of an animal are drawn.
func _stars(n: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(96, 40)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		for i in 3:
			var star := PackedVector2Array()
			for k in 10:
				star.append(Vector2(16 + i * 32, c.size.y * 0.5) + Vector2.from_angle(k * PI / 5.0 - PI * 0.5) * (14.0 if k % 2 == 0 else 6.0))
			c.draw_colored_polygon(star, Color("e9a21b") if i < n else col("line")))
	return c
