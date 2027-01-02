extends BTTest

func test_care_step_by_step() -> void:
	var g := SanctuaryGame.new()
	var a := g.add("owl")
	eq(g.need(a), "", "it arrives tired")
	a.rest = 0.0
	var wrong: String = "food" if g.need(a) != "food" else "water"
	ok(not g.care(a, wrong), "wrong thing")
	eq(a.at, 0)
	ok(a.trust < 0.4, "costs a little trust")
	for i in a.needs.size():
		a.rest = 0.0
		ok(g.care(a, g.need(a)), "right thing")
	ok(not g.is_strong(a), "rests first")
	a.rest = 0.0
	ok(g.is_strong(a), "strong")

func test_going_free_pays_for_good() -> void:
	var g := SanctuaryGame.new()
	var a := g.add("fox")
	ok(not g.let_go(a), "not before it is strong")
	a.at = a.needs.size()
	a.rest = 0.0
	a.trust = 1.0
	eq(g.rate(), 0.0)
	ok(g.let_go(a), "goes home")
	near(g.wallet.get_amount("coins"), 130.0, 0.01)
	ok(g.rate() > 0.0, "donations begin")
	eq(g.pens.size(), 0)
	eq(g.stats.value("trusted"), 1.0)

func test_stars_double() -> void:
	var g := SanctuaryGame.new()
	g.free = {"owl": 4}
	var r := g.rate()
	g.free = {"owl": 5}
	ok(g.rate() > r * 2.0, "a second star doubles it")
	eq(g.stars("owl"), 2)

func test_needs_never_repeat_at_once() -> void:
	var g := SanctuaryGame.new()
	g.place = 3
	for i in 60:
		var a := g.add("tiger")
		for k in range(1, a.needs.size()):
			ok(a.needs[k] != a.needs[k - 1], "changes")
		g.pens.clear()

func test_arrivals_fill_the_pens_only() -> void:
	var g := SanctuaryGame.new()
	for i in 2000:
		g.tick(0.1)
	eq(g.pens.size(), g.space())

func test_keepers_work_once_hired() -> void:
	seed(2)
	var g := SanctuaryGame.new()
	for i in 900:
		g.tick(0.1)
		g.help(0.1)
	eq(g.stats.value("freed"), 0, "without keepers nobody helps")
	g.upgrades.levels["keepers"] = 1
	for i in 900:
		g.tick(0.1)
		g.help(0.1)
	ok(g.stats.value("freed") > 3, "%d free in 90 seconds" % g.stats.value("freed"))

func test_vet_marks() -> void:
	var g := SanctuaryGame.new()
	var a := g.add("owl")
	var b := g.add("otter")
	ok(not g.is_marked(a), "no vet yet")
	g.upgrades.levels["nurse"] = 1
	ok(g.is_marked(a) and not g.is_marked(b), "backyard first")
	g.upgrades.levels["nurse"] = 3
	ok(g.is_marked(b), "then all")

func test_save() -> void:
	var g := SanctuaryGame.new()
	g.place = 2
	g.free = {"owl": 3, "fox": 1}
	g.add("otter")
	g.wallet.add("coins", 55.0)
	var h := SanctuaryGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.pens[0].who, "otter")
	near(h.rate(), g.rate(), 0.001)
	var odd := SanctuaryGame.new()
	odd.from_dict({"place": 40, "wild": -3, "free": {"dragon": 4, "owl": -2}, "pens": [{"who": "robot"}, {"who": "owl", "needs": ["cake"]}]})
	eq(odd.place, 3)
	eq(odd.wild, 0)
	eq(odd.free.size() + odd.pens.size(), 0)

## A steady player who helps every two seconds and takes the big steps, at normal speed.
func test_pacing() -> void:
	seed(5)
	var g := SanctuaryGame.new()
	var t := 0.0
	var marks := []
	while t < 7200.0 and g.wild < 4:
		t += 0.25
		g.tick(0.25)
		g.help(0.25)
		if fmod(t, 2.0) == 0.0:
			g.work()
		var own := g.wallet.get_amount("coins")
		for u in g.cfg.upgrades:
			if not g.upgrades.is_maxed(u.id) and g.upgrades.next_cost(u.id) <= own * 0.4:
				g.upgrades.buy(u.id, g.wallet)
				break
		if g.move() or g.protect():
			marks.append(snappedf(t / 60.0, 0.1))
	print("     places and wild places: ", marks, "  freed: ", g.stats.value("freed"), " kinds ", g.free.size())
	eq(marks.size(), 7, "protects all four wild places")
	eq(g.free.size(), 12, "frees every kind")
	if marks.size() == 7:
		ok(marks[0] > 1.5 and marks[0] < 5.0, "first move at %.1f" % marks[0])
		ok(marks[6] > 22.0 and marks[6] < 70.0, "ends at %.1f" % marks[6])
