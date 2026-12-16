extends TestBase


func test_build_costs_money_and_demolish_refunds_full_price() -> void:
	var world := WorldSim.new(real_registry())
	var plot := world.add_plot("mittel")
	var start := world.money
	check(world.build(plot, "hochofen", Vector2i(3, 3), 0).is_empty(), "Hochofen bauen")
	check_near(world.money, start - world.cost_of("hochofen"), 0.01, "Baukosten abgezogen")
	world.demolish(plot, Vector2i(3, 3))
	check_near(world.money, start, 0.01, "Voller Preis zurück")


func test_edit_mode_pauses_plot_time() -> void:
	var world := WorldSim.new(real_registry())
	var plot := world.add_plot("klein")
	plot.edit_mode = true
	world.advance(5.0)
	check_near(plot.sim.time, 0.0, 0.001, "Edit-Modus pausiert die Zeit")
	plot.edit_mode = false
	world.advance(5.0)
	check_near(plot.sim.time, 5.0, 0.001, "Live-Modus läuft")


func test_demo_chain_produces_sheets_and_shows_bottleneck() -> void:
	var world := WorldSim.new(real_registry())
	var plot := world.add_plot("mittel")
	world.freebuild = true
	var err := DemoLayouts.steel_chain(world, plot)
	check(err.is_empty(), "Demo-Kette bauen: " + err)
	plot.edit_mode = false
	for i in 4800:
		world.advance(0.05)
	var rate := float(plot.sim.delivered_per_minute().get("stahlbleche", 0.0))
	check(rate > 20.0, "Demo liefert Stahlbleche (%.1f/min)" % rate)
	var stahlwerk: SimMachine = plot.sim.machine_at(Vector2i(9, 3))
	check(stahlwerk.state == SimMachine.State.STARVED or stahlwerk.busy_meter.fraction(plot.sim.time) < 0.9,
		"Stahlwerk wartet auf Eisen (Hochofen ist der Engpass)")


func test_console_spawnbox_and_god() -> void:
	var world := WorldSim.new(real_registry())
	var plot := world.add_plot("klein")
	var con := ConsoleCommands.new(world)
	var out := con.run("/spawnbox eisenerz 999", plot, Vector2i(2, 2))
	check(plot.sim.dock_at(Vector2i(2, 2)) != null, "Spawnbox gesetzt: " + out)
	con.run("/god", plot, Vector2i(-1, -1))
	check(world.freebuild and world.infinite_money, "/god schaltet Freebuild und Geld frei")
	check(con.run("/foo", plot, Vector2i.ZERO).begins_with("Unbekannter"), "Unbekannter Befehl wird gemeldet")
