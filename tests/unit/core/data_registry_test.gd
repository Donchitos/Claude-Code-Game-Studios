extends TestBase


func test_data_files_load_without_errors() -> void:
	var reg := DataRegistry.new()
	var ok := reg.load_from_dir()
	check(ok, "Datendateien laden: %s" % ", ".join(reg.errors))
	check(reg.machines.has("hochofen"), "Hochofen fehlt in den Daten")


func test_unknown_product_in_recipe_is_reported() -> void:
	var reg := DataRegistry.new()
	var ok := reg.load_from_dicts(
		{"products": [{"id": "a", "name": "A", "kind": "raw"}]},
		{"machines": [{"id": "m", "name": "M", "size": [1, 1], "recipe": {"inputs": {"a": 1}, "outputs": {"zzz": 1}, "craft_time": 1.0}}]},
		{}, {"plot_sizes": [{"id": "s", "name": "S", "size": [5, 5]}]})
	check(not ok, "Unbekanntes Produkt muss als Fehler gemeldet werden")


func test_footprint_rotates() -> void:
	var reg := real_registry()
	check(reg.footprint("stahlwerk", 0) == Vector2i(3, 2), "Stahlwerk 3x2")
	check(reg.footprint("stahlwerk", 1) == Vector2i(2, 3), "Stahlwerk gedreht 2x3")


func test_target_rate_from_recipe() -> void:
	var reg := real_registry()
	var r := reg.machine_target_rates("hochofen")
	check_near(float(r["eisen"]), 15.0, 0.01, "Hochofen Soll-Rate Eisen/min")
