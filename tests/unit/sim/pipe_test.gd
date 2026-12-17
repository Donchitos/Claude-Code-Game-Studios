extends TestBase
## Step 3: pipes, liquids, palletizers and unpackers.


func _sim(size: Vector2i = Vector2i(12, 12)) -> FactorySim:
	return FactorySim.new(real_registry(), size)


func _line(sim: FactorySim, def_id: String, from: Vector2i, to: Vector2i, dir: int = 0) -> void:
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var c := from
	while true:
		sim.place(def_id, c, dir)
		if c == to:
			break
		c += step


func test_adjacent_pipes_form_one_network_and_a_gap_splits_it() -> void:
	var sim := _sim()
	_line(sim, "rohrleitung", Vector2i(1, 1), Vector2i(4, 1))
	check(sim.nets.size() == 1 and sim.nets[0].cells.size() == 4, "Vier Rohre = ein Netz")
	sim.remove_at(Vector2i(2, 1))
	check(sim.nets.size() == 2, "Lücke teilt das Netz")


func test_pipe_may_cross_a_belt_but_not_a_machine() -> void:
	var sim := _sim()
	sim.place("foerderband", Vector2i(3, 3), 0)
	check(sim.placement_error("rohrleitung", Vector2i(3, 3), 0).is_empty(), "Rohr über Band erlaubt")
	sim.place("schraubenpresse", Vector2i(6, 6), 0)
	check(not sim.placement_error("rohrleitung", Vector2i(6, 6), 0).is_empty(), "Rohr durch Maschine verboten")
	sim.place("rohrleitung", Vector2i(3, 3), 0)
	check(not sim.placement_error("hochofen", Vector2i(2, 2), 0).is_empty(), "Maschine auf Rohr verboten")
	check(sim.remove_at(Vector2i(3, 3)) == "rohrleitung" and sim.belts.has(Vector2i(3, 3)), "Abriss nimmt zuerst das Rohr, das Band bleibt")


func test_mixing_two_liquids_is_refused() -> void:
	var sim := _sim()
	sim.place("rohrleitung", Vector2i(2, 2), 0)
	sim.add_spawnbox(Vector2i(1, 2), "rohoel", 600.0)
	sim.place("rohrleitung", Vector2i(4, 2), 0)
	sim.add_spawnbox(Vector2i(5, 2), "milch", 600.0)
	run_sim(sim, 2.0)
	var err := sim.placement_error("rohrleitung", Vector2i(3, 2), 0)
	check(err.contains("mischen"), "Verbinden von Rohöl und Milch verweigert: '%s'" % err)


func test_refinery_runs_from_a_pipe_at_target_rate() -> void:
	var sim := _sim()
	sim.add_spawnbox(Vector2i(2, 5), "rohoel", 6000.0)
	_line(sim, "rohrleitung", Vector2i(3, 5), Vector2i(5, 5))
	sim.place("raffinerie_kunststoff", Vector2i(6, 5), 0)
	_line(sim, "foerderband", Vector2i(8, 5), Vector2i(10, 5))
	sim.place("dock_ausgang", Vector2i(11, 5), 0)
	run_sim(sim, 150.0)
	var target := float(sim.reg.machine_target_rates("raffinerie_kunststoff")["kunststoff_granulat"])
	check_near(float(sim.delivered_per_minute().get("kunststoff_granulat", 0.0)), target, 1.0, "Raffinerie am Rohr liefert Soll-Rate")
	check(sim.nets[0].fluid == "rohoel", "Netz führt Rohöl")


func test_one_pipe_network_caps_the_flow() -> void:
	# Two refineries want 2 x 1000 L/min, one network carries 1200 L/min.
	var sim := _sim()
	sim.add_spawnbox(Vector2i(1, 5), "rohoel", 6000.0)
	# refineries are 3x3: x 4..6, rows 3..5 and 6..8; the pipe touches both at x 3
	_line(sim, "rohrleitung", Vector2i(2, 5), Vector2i(3, 5))
	sim.place("rohrleitung", Vector2i(3, 6), 0)
	sim.place("raffinerie_kunststoff", Vector2i(4, 3), 0)
	sim.place("raffinerie_kunststoff", Vector2i(4, 6), 0)
	for y: int in [3, 6]:
		_line(sim, "foerderband", Vector2i(7, y), Vector2i(10, y))
		sim.place("dock_ausgang", Vector2i(11, y), 0)
	run_sim(sim, 150.0)
	var flow := float(sim.reg.bal("pipe", "max_flow_l_per_min"))
	var per_cycle := float(sim.reg.machines["raffinerie_kunststoff"]["recipe"]["inputs"]["rohoel"])
	var expected := flow / per_cycle
	check_near(float(sim.delivered_per_minute().get("kunststoff_granulat", 0.0)), expected, 1.5, "Ein Rohrnetz begrenzt zwei Raffinerien auf seinen Durchfluss")


func test_long_networks_lose_flow() -> void:
	var reg := real_registry()
	var full := int(reg.bal("pipe", "full_flow_cells"))
	check_near(SimPipeNet.flow_factor(reg, full), 1.0, 0.001, "Bis full_flow_cells voller Durchfluss")
	check(SimPipeNet.flow_factor(reg, full + 10) < 1.0, "Längeres Netz verliert Durchfluss")
	check_near(SimPipeNet.flow_factor(reg, 1000), float(reg.bal("pipe", "min_flow_factor")), 0.001, "Nie unter min_flow_factor")


func test_palletizer_packs_pieces_and_the_dock_counts_pallets() -> void:
	var sim := _sim(Vector2i(10, 10))
	sim.add_spawnbox(Vector2i(1, 5), "stahl", 600.0)
	sim.place("foerderband", Vector2i(2, 5), 0)
	sim.place("palettierer", Vector2i(3, 5), 0)
	_line(sim, "foerderband", Vector2i(4, 5), Vector2i(8, 5))
	sim.place("dock_ausgang", Vector2i(9, 5), 0)
	run_sim(sim, 120.0)
	var dock := sim.dock_at(Vector2i(9, 5))
	var size := sim.reg.pallet_size("stahl")
	check(int(dock.delivered.get("stahl", 0)) >= size, "Dock hat mindestens eine Palette Stahl erhalten")
	check(int(dock.delivered.get("stahl", 0)) % size == 0, "Nur ganze Paletten verladen")
	check(dock.pallet_meter.total(sim.time) >= 1.0, "Paletten werden als Paletten gezählt")


func test_unpacker_turns_pallets_into_pieces() -> void:
	var sim := _sim(Vector2i(10, 10))
	sim.place("dock_eingang", Vector2i(0, 5), 0)
	var entry := sim.dock_at(Vector2i(0, 5))
	sim.set_dock_product(entry.id, "eisenerz")
	sim.set_dock_pallets(entry.id, true)
	_line(sim, "foerderband", Vector2i(1, 5), Vector2i(2, 5))
	sim.place("entpacker", Vector2i(3, 5), 0)
	_line(sim, "foerderband", Vector2i(4, 5), Vector2i(8, 5))
	sim.place("dock_ausgang", Vector2i(9, 5), 0)
	run_sim(sim, 120.0)
	var exit_dock := sim.dock_at(Vector2i(9, 5))
	check_near(float(sim.delivered_per_minute().get("eisenerz", 0.0)), 60.0, 3.0, "Entpacker füllt ein Band (60 Stück/min)")
	check(exit_dock.pallet_meter.total(sim.time) == 0.0, "Ausgang bekommt Einzelstücke, keine Paletten")


func test_machine_refuses_pallets() -> void:
	var sim := _sim()
	sim.place("schraubenpresse", Vector2i(4, 4), 0)
	var m := sim.machine_at(Vector2i(4, 4))
	sim.place("dock_eingang", Vector2i(0, 4), 0)
	var d := sim.dock_at(Vector2i(0, 4))
	sim.set_dock_product(d.id, "stahl")
	sim.set_dock_pallets(d.id, true)
	_line(sim, "foerderband", Vector2i(1, 4), Vector2i(3, 4))
	run_sim(sim, 40.0)
	check(int(m.in_buf["stahl"]) == 0, "Maschine nimmt keine Paletten an")
	check(sim.items_on_belts() > 0, "Palette bleibt auf dem Band stehen")


func test_oil_demo_ships_plastic_and_fuel_pallets() -> void:
	var world := WorldSim.new(real_registry())
	world.freebuild = true
	var plot := world.add_plot("mittel")
	var err := DemoLayouts.oil_refinery(world, plot)
	check(err.is_empty(), "Öl-Demo bauen: " + err)
	plot.edit_mode = false
	for i in 4800:
		world.advance(0.05)
	var reg := world.reg
	var plastic := 0
	var fuel := 0
	for d: SimDock in plot.sim.docks.values():
		if not d.is_input:
			plastic += int(d.delivered.get("kunststoff_granulat", 0))
			fuel += int(d.delivered.get("benzin_diesel", 0))
	check(plastic >= reg.pallet_size("kunststoff_granulat"), "Kunststoff-Granulat geht als Palette raus (%d)" % plastic)
	check(fuel >= reg.pallet_size("benzin_diesel"), "Benzin geht als Flüssig-Palette raus (%d L)" % fuel)
	for m: SimMachine in plot.sim.machines.values():
		check(m.busy_meter.fraction(plot.sim.time) > 0.9, "%s arbeitet durchgehend" % reg.display_name(m.def_id))


func test_flush_unlocks_a_network_and_edits_keep_content() -> void:
	var sim := _sim()
	sim.add_spawnbox(Vector2i(1, 2), "milch", 600.0)
	_line(sim, "rohrleitung", Vector2i(2, 2), Vector2i(4, 2))
	run_sim(sim, 5.0)
	var before := sim.nets[0].content
	check(before > 0.0 and sim.nets[0].fluid == "milch", "Netz füllt sich mit Milch")
	sim.remove_at(Vector2i(1, 2))
	sim.place("rohrleitung", Vector2i(5, 2), 0)
	check(sim.nets[0].fluid == "milch" and sim.nets[0].content > 0.0, "Umbauen behält Flüssigkeit")
	check(sim.flush_net_at(Vector2i(3, 2)), "Leeren klappt")
	check(sim.nets[0].fluid.is_empty() and sim.nets[0].content == 0.0, "Netz ist leer und frei")
