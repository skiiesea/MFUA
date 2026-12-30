extends SceneTree


func _initialize() -> void:
	call_deferred("_run_smoke_test")


func _run_smoke_test() -> void:
	_remove_test_save()
	if not _check(_write_legacy_save(), "Legacy version 1 save could not be written."):
		return

	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if not _check(packed_scene != null, "Main scene could not be loaded."):
		return

	var first_world := packed_scene.instantiate()
	root.add_child(first_world)
	await process_frame

	var first_player: Variant = first_world.get_node_or_null("Player")
	if not _check(first_player != null, "Player node is missing."):
		return
	if not _check(int(first_player.inventory.get("wood", 0)) == 2, "Legacy inventory was not loaded."):
		return
	if not _check(int(first_player.inventory.get("stone", 0)) == 1, "Legacy stone count was not loaded."):
		return

	var berry_pickup: Variant = first_world.get_node_or_null("BerryCluster_01")
	if not _check(berry_pickup != null, "Berry pickup was not created."):
		return

	berry_pickup.interact(first_player)
	if not _check(int(first_player.inventory["berries"]) == 3, "Berry pickup did not update inventory."):
		return
	if not _check(first_player.collected_pickups.has("BerryCluster_01"), "Collected pickup ID was not recorded."):
		return

	var failed_placement: bool = bool(first_player.call("try_place_campfire_at", Vector3(0.0, 0.0, 5.0)))
	if not _check(not failed_placement, "Campfire was placed without enough materials."):
		return
	if not _check(int(first_player.inventory["wood"]) == 2, "Failed placement consumed wood."):
		return
	if not _check(int(first_player.inventory["stone"]) == 1, "Failed placement consumed stone."):
		return

	first_player.add_resource("wood", 2)
	first_player.add_resource("stone", 1)
	var successful_placement: bool = bool(first_player.call("try_place_campfire_at", Vector3(0.0, 0.0, 5.0)))
	if not _check(successful_placement, "Campfire placement failed with enough materials."):
		return
	if not _check(int(first_player.inventory["wood"]) == 1, "Campfire recipe did not consume exactly 3 wood."):
		return
	if not _check(int(first_player.inventory["stone"]) == 0, "Campfire recipe did not consume exactly 2 stone."):
		return
	if not _check(first_world.get_node_or_null("Campfire_01") != null, "Placed campfire node is missing."):
		return
	if not _check(first_player.placed_campfires.size() == 1, "Campfire position was not recorded."):
		return
	first_player.time_of_day = 12.0
	first_player.day_number = 1
	first_player.hunger = 70.0
	first_player.thirst = 70.0
	if not _check(not first_player.rest_at_campfire(), "Daytime rest should be rejected."):
		return
	if not _check(first_player.day_number == 1 and is_equal_approx(first_player.time_of_day, 12.0), "Rejected daytime rest changed the clock."):
		return
	if not _check(is_equal_approx(first_player.hunger, 70.0) and is_equal_approx(first_player.thirst, 70.0), "Rejected daytime rest consumed survival resources."):
		return

	first_player.time_of_day = 22.0
	first_player.hunger = 10.0
	if not _check(not first_player.rest_at_campfire(), "Rest should be rejected when food is insufficient."):
		return
	if not _check(is_equal_approx(first_player.hunger, 10.0) and is_equal_approx(first_player.thirst, 70.0), "Rejected rest consumed survival resources."):
		return

	first_player.day_number = 1
	first_player.time_of_day = 23.99
	first_player._process(1.0)
	if not _check(first_player.day_number == 2 and first_player.time_of_day < 1.0, "Clock did not advance the day at midnight."):
		return

	first_player.time_of_day = 22.0
	first_player.day_number = 1
	first_player.hunger = 70.0
	first_player.thirst = 70.0
	first_player.stamina = 35.0
	if not _check(first_player.rest_at_campfire(), "Night rest should succeed at a campfire."):
		return
	if not _check(first_player.day_number == 2 and is_equal_approx(first_player.time_of_day, 6.0), "Rest did not advance to the next morning."):
		return
	if not _check(is_equal_approx(first_player.hunger, 52.0) and is_equal_approx(first_player.thirst, 48.0), "Rest did not apply the food and water costs."):
		return
	if not _check(is_equal_approx(first_player.stamina, 100.0), "Rest did not restore stamina."):
		return
	if not _check(first_player.save_game(), "Save file could not be written."):
		return

	first_world.queue_free()
	await process_frame

	var second_world := packed_scene.instantiate()
	root.add_child(second_world)
	await process_frame
	await process_frame

	var second_player: Variant = second_world.get_node_or_null("Player")
	if not _check(second_player != null, "Player node was not recreated."):
		return
	if not _check(int(second_player.inventory["berries"]) == 3, "Berry inventory was not restored from save."):
		return
	if not _check(int(second_player.inventory["wood"]) == 1, "Wood inventory was not restored from save."):
		return
	if not _check(int(second_player.inventory["stone"]) == 0, "Stone inventory was not restored from save."):
		return
	if not _check(second_player.placed_campfires.size() == 1, "Placed campfire position was not restored."):
		return
	if not _check(second_player.day_number == 2 and second_player.time_of_day >= 6.0 and second_player.time_of_day < 6.1, "Day and time were not restored."):
		return
	if not _check(is_equal_approx(second_player.hunger, 52.0) and is_equal_approx(second_player.thirst, 48.0), "Rest survival costs were not restored."):
		return
	if not _check(second_world.get_node_or_null("Campfire_01") != null, "Placed campfire was not recreated after loading."):
		return

	var restored_berry: Variant = second_world.get_node_or_null("BerryCluster_01")
	if restored_berry != null and not restored_berry.is_queued_for_deletion():
		_check(false, "Collected berry pickup respawned after loading.")
		return

	second_world.queue_free()
	await process_frame
	_remove_test_save()
	print("AFTERLIGHT Godot campfire and save smoke test passed.")
	quit()


func _write_legacy_save() -> bool:
	var config := ConfigFile.new()
	config.set_value("meta", "version", 1)
	config.set_value("player", "position", Vector3(0.0, 0.03, 8.0))
	config.set_value("player", "inventory", {
		"wood": 2,
		"stone": 1,
		"berries": 0
	})
	return config.save("user://afterlight_save.cfg") == OK


func _check(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		_remove_test_save()
		quit(1)
		return false
	return true


func _remove_test_save() -> void:
	var save_path := ProjectSettings.globalize_path("user://afterlight_save.cfg")
	if FileAccess.file_exists("user://afterlight_save.cfg"):
		DirAccess.remove_absolute(save_path)
