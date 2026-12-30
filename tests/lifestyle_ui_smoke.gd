extends "res://tools/capture_ui.gd"

var folder: String


func _output_dir() -> String:
	return folder + "/"


func _run() -> void:
	folder = OS.get_environment("MYHOMETOWN_BLOCK_TEST_ROOT").replace("\\", "/")
	var user := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not folder.get_file().begins_with("block-test-") or not user.begins_with(folder + "/") or FileAccess.file_exists("user://savegame.json"):
		quit(2)
		return
	root.size = Vector2i(640, 360)
	seed(320640)
	root.get_node("SaveManager").begin_new_game()
	change_scene_to_file("res://scenes/neighborhood_gameplay.tscn")
	await scene_changed
	await create_timer(0.8).timeout
	var game := current_scene
	var life := game.get_node("LifeRpg")
	var screen: Control = game.screen_ui
	var shop := screen.get_node("ShopWindow")
	var wallet := root.get_node("WalletManager")
	var inv := root.get_node("InventoryManager")
	game.world_clock.restore_minutes(540)
	wallet.restore_balance(120000)
	life.spend_energy(78)
	for large: bool in [false, true]:
		_prefix = "large" if large else "standard"
		root.get_node("AudioManager").set_reading_options(large, 1)
		life._open_panel("order")
		await _panel(life, "delivery")
		life.delivery.choose_shop(true)
		await _panel(life, "pho")
		await _pad(JOY_BUTTON_A)
		await _panel(life, "bill")
		await _key(KEY_ESCAPE)
		life._open_panel("pho_menu")
		life.pho.menu.open(false)
		await _panel(life, "dine")
		await _key(KEY_ESCAPE)
		life._open_panel("fish_book")
		await _panel(life, "fish")
		await _key(KEY_ESCAPE)
		var activities := game.get_node("QuestActivities")
		activities._open("festival_board")
		await _shot("festival", true)
		_check(root.get_visible_rect().encloses(activities._panel._panel.get_global_rect()), "festival fits")
		await _key(KEY_ESCAPE)
		if large:
			life.state.relationships["NPC_CoHoa"] = {"points": 3, "day": 1}
		shop.open_shop()
		await _shot("shop", true)
		_check(root.get_visible_rect().encloses(shop.get_node("Backdrop").get_child(0).get_child(0).get_global_rect()), "shop fits")
		_check(shop._price_labels["tra_da"].text == wallet.format_vnd(2400 if large else 3000), "live drink price")
		shop.close_shop()
		life.delivery._nam = false
	shop.open_shop()
	_check(shop.purchase_item("tra_da") and wallet.get_balance() == 117600, "purchase at shown price")
	shop.close_shop()
	wallet.restore_balance(0)
	shop.open_shop()
	await _shot("short", true)
	_check(shop._status_label.text.contains("Chưa mua"), "no purchase prompt if all disabled")
	_check(shop._close_button.has_focus() and not shop.purchase_item("tra_da"), "insufficient funds")
	shop.close_shop()
	var quests := root.get_node("QuestManager")
	quests.start_quest("buy_fish_sauce")
	var reserve: int = quests.get_fish_sauce_reserve()
	wallet.restore_balance(reserve)
	shop.open_shop()
	await _shot("reserve", true)
	_check(reserve > 0 and shop._status_label.text.contains("Bà Sáu"), "reserved funds explained")
	_check(not shop.purchase_item("tra_da") and wallet.get_balance() == reserve, "no spending reserved funds")
	shop.close_shop()
	quests.reset_quest("buy_fish_sauce")
	wallet.restore_balance(117600)
	for id: String in ["banh_bao", "trai_cay", "quay", "banh_trung_thu"]:
		_check(inv.add_item(id, 2), "fill slot " + id)
	shop.open_shop()
	_check(not shop.purchase_item("nuoc_mia") and wallet.get_balance() == 117600, "full bag blocks payment")
	await _shot("full", true)
	shop.close_shop()
	_check(await game.area_manager.teleport_player(Vector2(112, 547)), "door")
	await create_timer(0.35).timeout
	await _key(KEY_E)
	await create_timer(0.65).timeout
	for large: bool in [false, true]:
		_prefix = "large" if large else "standard"
		root.get_node("AudioManager").set_reading_options(large, 1)
		await _key(KEY_I)
		_check(screen.is_inventory_open(), "inventory opens")
		await _shot("home", true)
		_check(root.get_visible_rect().encloses(screen.inventory_window.get_node("WindowPanel").get_global_rect()), "cabinet bounds")
		screen._carry_slots[4].grab_focus()
		await _shot("details", true)
		_check(screen.item_description_label.get_parent().get_global_rect().encloses(screen.item_description_label.get_global_rect()), "item description fits")
		screen._carry_slots[1].grab_focus()
		await _pad(JOY_BUTTON_X)
		screen._inventory_slots[0].grab_focus()
		await _shot("split", true)
		_check(screen._carry_slots[1]._transfer_mark.text == "↗" and screen._carry_slots[0]._transfer_mark.text == "×", "source and blocked target")
		_check(not screen._inventory_slots[0]._transfer_mark.visible, "empty destination allowed")
		await _pad(JOY_BUTTON_B)
		await _pad(JOY_BUTTON_B)
	await _finish_ui()


func _panel(life: Node, label: String) -> void:
	await _shot(label, true)
	_check(root.get_visible_rect().encloses(life._panel._panel.get_global_rect()), label + " fits")
	if label in ["delivery", "pho", "dine"]:
		var last: Control = life._panel._actions.get_child(-1)
		_check(life._panel._scroll.get_global_rect().encloses(last.get_global_rect()), label + " last action visible")
		var price_x := -1.0
		var count := 0
		for row in life._panel._actions.get_children():
			if row is Button and row.get_child_count() and row.get_child(0) is HBoxContainer:
				var tag: Label = row.get_child(0).get_child(-1)
				if count == 0:
					price_x = tag.global_position.x
				_check(is_equal_approx(price_x, tag.global_position.x), "price alignment")
				_check(row.get_global_rect().encloses(tag.get_global_rect()), "price fits button")
				count += 1
		_check(count == (3 if label == "delivery" else 5), "price count")
