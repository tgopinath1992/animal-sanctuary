extends Node
## Opens the real game without a screen and uses every tab and pop-up.
func _ready() -> void:
	var main: BTShell = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.game.wallet.add("coins", 1e9)
	for i in 900:
		if i % 100 == 99:
			main._move()
			main._protect()
		main._process(0.1)
		main.view._process(0.1)
		main.air._process(0.1)
		main.close_popup()
	main._queue.clear()
	main.close_popup()
	var ok: bool = main.game.stats.value("freed") > 3 and main.game.stats.value("buys") > 0 and main.game.wild == 4 and main.goals.number > 0
	main.air._gift = {}
	main.air.bring_gift()
	ok = ok and main.air.touch(main.air.gift_place())
	main.set_speed(4)
	main.set_speed(1)
	# One animal by hand, with the keyboard and with touches.
	var a: Dictionary = main.game.pens[0]
	a.rest = 0.0
	a.at = 0
	main.view._who[a.id].born = 2.0
	main.view.pick = a.id
	main.view.touch(main.view.tray_at(main.game.cfg.needs.find(a.needs[0])))
	ok = ok and a.at == 1
	a.at = a.needs.size()
	a.rest = 0.0
	var n: int = main.game.pens.size()
	main.view.touch(main.view.place_of(a) - Vector2(0, 30))
	ok = ok and main.game.pens.size() == n - 1
	main._key(KEY_SPACE)
	main._key(KEY_Q)
	main._queue.clear()
	main.close_popup()
	for t in main.tabs:
		main.open_tab(t)
		main._update()
		await get_tree().process_frame
		ok = ok and main.list.get_child_count() > 0
	main._came_back(4000.0)
	main.ask_reset()
	await get_tree().process_frame
	main.close_popup()
	BT.settings.set_value("high_contrast", true)
	BT.settings.set_value("large_text", true)
	BT.settings.set_value("reduced_motion", true)
	await get_tree().process_frame
	await get_tree().process_frame
	main.view._process(0.1)
	main.open_tab("more")
	ok = ok and main.list.get_child_count() > 4
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
