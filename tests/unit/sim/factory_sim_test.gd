extends TestBase


func _line_sim(corner: bool) -> FactorySim:
	# spawnbox -> belts -> hochofen-free test: spawnbox -> belt line -> exit dock
	var reg := real_registry()
	var sim := FactorySim.new(reg, Vector2i(10, 10))
	if corner:
		sim.add_spawnbox(Vector2i(1, 1), "eisenerz", 600.0)
		sim.place("foerderband", Vector2i(2, 1), 0)
		sim.place("foerderband", Vector2i(3, 1), 1)  # corner: turns down
		sim.place("foerderband", Vector2i(3, 2), 1)
		sim.place("foerderband", Vector2i(3, 3), 1)
		sim.place("foerderband", Vector2i(3, 4), 0)  # corner: turns right
		sim.place("foerderband", Vector2i(4, 4), 0)
		sim.place("foerderband", Vector2i(5, 4), 0)
		sim.place("foerderband", Vector2i(6, 4), 0)
		sim.place("foerderband", Vector2i(7, 4), 0)
		sim.place("foerderband", Vector2i(8, 4), 0)
		sim.place("dock_ausgang", Vector2i(9, 4), 0)
	else:
		sim.add_spawnbox(Vector2i(1, 4), "eisenerz", 600.0)
		for x in range(2, 9):
			sim.place("foerderband", Vector2i(x, 4), 0)
		sim.place("dock_ausgang", Vector2i(9, 4), 0)
	# exit dock must not be the limit for this test
	for d: SimDock in sim.docks.values():
		if not d.is_input:
			d.rate_per_min = 1000.0
	return sim


func test_straight_belt_carries_60_per_minute() -> void:
	var sim := _line_sim(false)
	run_sim(sim, 120.0)
	var rate := float(sim.delivered_per_minute().get("eisenerz", 0.0))
	check_near(rate, 60.0, 3.0, "Gerades Band: Stück/min")


func test_corners_reduce_throughput() -> void:
	var straight := _line_sim(false)
	var curved := _line_sim(true)
	run_sim(straight, 120.0)
	run_sim(curved, 120.0)
	var a := float(straight.delivered_per_minute().get("eisenerz", 0.0))
	var b := float(curved.delivered_per_minute().get("eisenerz", 0.0))
	check(b < a * 0.8, "Kurven müssen den Durchsatz senken (gerade %.1f, mit Kurven %.1f)" % [a, b])
	check_near(b, 36.0, 3.0, "Kurve: 60% von 60/min")


func test_machine_reaches_target_rate_when_fed() -> void:
	var reg := real_registry()
	var sim := FactorySim.new(reg, Vector2i(12, 8))
	sim.add_spawnbox(Vector2i(0, 1), "eisenerz", 600.0)
	sim.place("foerderband", Vector2i(1, 1), 0)
	sim.place("foerderband", Vector2i(2, 1), 0)
	sim.add_spawnbox(Vector2i(0, 2), "kohle", 600.0)
	sim.place("foerderband", Vector2i(1, 2), 0)
	sim.place("foerderband", Vector2i(2, 2), 0)
	sim.place("hochofen", Vector2i(3, 1), 0)
	for x in range(5, 11):
		sim.place("foerderband", Vector2i(x, 1), 0)
	check(sim.place("dock_ausgang", Vector2i(11, 1), 0) > 0, "Ausgangs-Dock am Rand")
	run_sim(sim, 120.0)
	var m: SimMachine = sim.machine_at(Vector2i(3, 1))
	check_near(m.out_meter.per_minute(sim.time), 15.0, 1.0, "Hochofen Ist-Rate bei voller Versorgung")
	check(m.busy_meter.fraction(sim.time) > 0.9, "Hochofen Auslastung > 90%")


func test_machine_without_exit_gets_blocked() -> void:
	var reg := real_registry()
	var sim := FactorySim.new(reg, Vector2i(10, 8))
	sim.add_spawnbox(Vector2i(0, 1), "eisenerz", 600.0)
	sim.place("foerderband", Vector2i(1, 1), 0)
	sim.add_spawnbox(Vector2i(0, 2), "kohle", 600.0)
	sim.place("foerderband", Vector2i(1, 2), 0)
	sim.place("hochofen", Vector2i(2, 1), 0)
	run_sim(sim, 60.0)
	var m: SimMachine = sim.machine_at(Vector2i(2, 1))
	check(m.state == SimMachine.State.BLOCKED, "Ohne Abnehmer muss der Hochofen blockieren")


func test_machine_missing_input_is_starved() -> void:
	var reg := real_registry()
	var sim := FactorySim.new(reg, Vector2i(10, 8))
	sim.add_spawnbox(Vector2i(0, 1), "eisenerz", 600.0)
	sim.place("foerderband", Vector2i(1, 1), 0)
	sim.place("hochofen", Vector2i(2, 1), 0)
	run_sim(sim, 20.0)
	var m: SimMachine = sim.machine_at(Vector2i(2, 1))
	check(m.state == SimMachine.State.STARVED and m.missing == "kohle", "Ohne Kohle wartet der Hochofen auf Kohle")


func test_dock_only_on_edge() -> void:
	var sim := FactorySim.new(real_registry(), Vector2i(10, 10))
	check(not sim.placement_error("dock_eingang", Vector2i(4, 4), 0).is_empty(), "Dock in der Mitte muss abgelehnt werden")
	check(sim.placement_error("dock_eingang", Vector2i(0, 4), 0).is_empty(), "Dock am Rand ist erlaubt")


func test_overlap_rejected_and_remove_frees_cells() -> void:
	var sim := FactorySim.new(real_registry(), Vector2i(10, 10))
	sim.place("stahlwerk", Vector2i(2, 2), 0)
	check(not sim.placement_error("foerderband", Vector2i(4, 3), 0).is_empty(), "Belegte Zelle muss abgelehnt werden")
	check(sim.remove_at(Vector2i(4, 3)) == "stahlwerk", "Abriss über beliebige Zelle der Maschine")
	check(sim.placement_error("foerderband", Vector2i(4, 3), 0).is_empty(), "Nach Abriss frei")
