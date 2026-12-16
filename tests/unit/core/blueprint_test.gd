extends TestBase
## Step 4: blueprints of whole factories.


func test_blueprint_copy_is_equal_and_independent() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var src := w.add_plot("mittel")
	check(DemoLayouts.oil_refinery(w, src).is_empty(), "Öl-Demo als Vorlage")
	var m := src.sim.machine_at(Vector2i(7, 3))
	src.sim.set_machine_tier(m.id, 2)
	var layout := w.capture_blueprint(src, "Raffinerie")
	var err: Array[String] = []
	var copy := w.place_blueprint(layout, err)
	check(copy != null and err.is_empty(), "Blueprint platziert: %s" % ", ".join(err))
	check(copy.sim.machines.size() == src.sim.machines.size(), "Gleich viele Maschinen")
	check(copy.sim.belts.size() == src.sim.belts.size(), "Gleich viele Bänder")
	check(copy.sim.pipes.size() == src.sim.pipes.size(), "Gleich viele Rohre")
	check(copy.sim.converters.size() == src.sim.converters.size(), "Gleich viele Umwandler")
	check(copy.sim.machine_at(Vector2i(7, 3)).tier == 2, "Ausbaustufe übernommen")
	var dock := copy.sim.dock_at(Vector2i(0, 3))
	check(dock.product == "rohoel" and dock.as_pallets, "Dock-Einstellung übernommen")
	copy.sim.remove_at(Vector2i(7, 3))
	check(src.sim.machine_at(Vector2i(7, 3)) != null, "Kopie ist unabhängig vom Original")


func test_blueprint_costs_money_and_survives_json() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var src := w.add_plot("mittel")
	DemoLayouts.steel_chain(w, src)
	w.freebuild = false
	var layout: Dictionary = JSON.parse_string(JSON.stringify(w.capture_blueprint(src, "Stahl")))
	var cost := Blueprint.cost(w.reg, layout)
	check(cost > 0.0, "Blueprint hat einen Preis")
	w.set_money(cost - 1.0)
	var err: Array[String] = []
	check(w.place_blueprint(layout, err) == null and err[0].begins_with("Nicht genug"), "Zu wenig Geld wird abgelehnt")
	w.set_money(cost + 100.0)
	err.clear()
	var copy := w.place_blueprint(layout, err)
	check(copy != null and err.is_empty(), "Blueprint aus JSON platziert")
	check_near(w.money, 100.0, 0.01, "Genau der Blueprint-Preis abgezogen")
	copy.edit_mode = false
	for i in 1200:
		w.advance(0.05)
	check(float(copy.sim.delivered_per_minute().get("stahlbleche", 0.0)) > 0.0, "Kopie produziert")


func test_console_blueprint_commands() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var p := w.add_plot("mittel")
	DemoLayouts.steel_chain(w, p)
	var con := ConsoleCommands.new(w)
	check(con.run("/blueprint save Stahl Kette", p, Vector2i(-1, -1)).contains("gespeichert"), "Speichern")
	check(con.run("/blueprint list", p, Vector2i(-1, -1)).contains("Stahl Kette"), "Liste")
	check(con.run("/blueprint place Stahl Kette", p, Vector2i(-1, -1)).contains("gebaut"), "Platzieren")
	check(w.plots.size() == 2, "Neue Fabrik im Testareal")
	check(con.run("/blueprint delete Stahl Kette", p, Vector2i(-1, -1)).contains("gelöscht"), "Löschen")
