extends TestBase
## Decoration (concept "Deko-Elemente"): cosmetic pieces that only take
## their cells, cost money, turn with R and travel in blueprints.


func _world() -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	return w


func test_decor_takes_its_cells_and_can_be_removed() -> void:
	var w := _world()
	var p := w.add_plot("klein")
	check(w.build(p, "deko_container_stapel", Vector2i(3, 3), 1).is_empty(), "Container-Stapel gebaut")
	check(p.sim.decor.size() == 1, "eine Deko")
	var e: Dictionary = p.sim.decor.values()[0]
	check(e["size"] == Vector2i(2, 1), "gedreht: 2 x 1 Zellen (%s)" % e["size"])
	check(p.sim.occupancy.has(Vector2i(4, 3)) and not p.sim.occupancy.has(Vector2i(3, 4)), "belegt genau die gedrehten Zellen")
	check(not w.build(p, "foerderband", Vector2i(4, 3), 0).is_empty(), "Band auf Deko geht nicht")
	w.demolish(p, Vector2i(4, 3))
	check(p.sim.decor.is_empty() and not p.sim.occupancy.has(Vector2i(3, 3)), "Abreissen gibt beide Zellen frei")


func test_decor_has_no_effect_on_production_but_costs_money() -> void:
	var w := WorldSim.new(real_registry())
	var p := w.add_plot("klein")
	var before := w.money
	check(w.build(p, "deko_pflanze", Vector2i(2, 2), 0).is_empty(), "Pflanze gebaut")
	check(is_equal_approx(before - w.money, float(w.reg.get_def("deko_pflanze")["cost"])), "kostet ihren Preis")


func test_blueprint_keeps_the_decor() -> void:
	var w := _world()
	var p := w.add_plot("klein")
	w.build(p, "deko_buero_kabine", Vector2i(1, 1), 0)
	w.build(p, "deko_silo", Vector2i(6, 6), 2)
	var bp := Blueprint.capture(p, "deko")
	var q := w.add_plot("klein")
	check(Blueprint.build_into(q, bp).is_empty(), "Blueprint passt")
	check(q.sim.decor.size() == 2, "beide Deko-Teile übernommen")
	check(Blueprint.cost(w.reg, bp) >= 2500.0, "Blueprint-Preis zählt die Deko mit")


func test_furnished_hall_demo_builds_and_still_produces() -> void:
	var w := WorldSim.new(real_registry())
	w.infinite_money = true
	var p := w.add_plot("mittel")
	check(DemoLayouts.furnished_hall(w, p).is_empty(), "Beispiel Halle baut ohne Fehler")
	check(p.sim.decor.size() >= 15, "Deko steht (%d Teile)" % p.sim.decor.size())
	p.edit_mode = false
	for i in 2400:
		w.advance(0.05)
	check(float(p.sim.delivered_per_minute().get("stahlbleche", 0.0)) > 0.0, "Stahlkette liefert trotz Deko")


func test_decor_kit_demo_places_every_kit_piece() -> void:
	var w := WorldSim.new(real_registry())
	w.infinite_money = true
	var p := w.add_plot("mittel")
	check(DemoLayouts.decor_kit(w, p).is_empty(), "Beispiel Baukasten baut ohne Fehler")
	check(p.sim.decor.size() >= 21, "alle Baukasten-Deko-Teile stehen (%d)" % p.sim.decor.size())
