extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [4]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 6:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if "achievements" in main.game:
				main._tick(0.001)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: SanctuaryGame = main.game
	if i < 5:
		g.place = [0, 1, 2, 3, 2][i]
		g.wild = 2 if i == 3 else 0
		var who := [["hedgehog", "fawn", "owl"], ["fox", "redpanda", "squirrel", "pangolin"], ["otter", "flamingo", "fox", "owl", "otter", "redpanda"], ["elephant", "tiger", "snowleopard", "flamingo", "fawn", "otter", "pangolin"], ["otter", "flamingo", "squirrel", "fox"]]
		g._next = 99.0
		for k in who[i].size():
			var a := g.add(who[i][k])
			a.at = [1, a.needs.size(), 0, 1, 2, 1, 1][k] if k != 1 else a.needs.size()
			a.rest = 9.0 if k == 3 else 0.0
			a.trust = 0.7
		var kinds: Array = g.cfg.animals.filter(func(x: Dictionary) -> bool: return int(x.place) <= g.place).map(func(x: Dictionary) -> String: return x.id)
		for k in kinds.size() if i else 2:
			g.free[kinds[k]] = [3, 7, 18, 1, 6][(k + i) % 5]
		g.stats.values.merge({"freed": 40, "cared": 80, "kinds": g.free.size(), "buys": 9}, true)
		g.upgrades.levels = {"nurse": mini(i, 3), "keepers": i * 2, "comfort": i, "van": i, "fame": i * 2}
		g.wallet.add("coins", [140.0, 2900.0, 41000.0, 3.2e6, 12000.0][i])
		g._hand = 99.0
	main.open_tab(["pens", "team", "pens", "home", "book", "pens"][i])
	await get_tree().create_timer(1.6).timeout
	if i == 4:
		main.popup(load("res://assets/animals/otter.webp"), BT.t("free.new"), BT.t("animal.otter"), BT.t("animal.otter.fact"))
