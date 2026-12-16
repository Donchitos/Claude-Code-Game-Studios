extends TestBase
## Step 6b: saving and loading the test area (in memory, through JSON text
## like the save file).


func _world() -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	return w


func _run(w: WorldSim, seconds: float) -> void:
	for i in int(seconds / 0.05):
		w.advance(0.05)


## Saves [param w] and loads it into a fresh world, through JSON text.
func _reload(w: WorldSim) -> WorldSim:
	var text := JSON.stringify(SaveGame.capture(w))
	var w2 := WorldSim.new(real_registry())
	var err := SaveGame.apply(w2, JSON.parse_string(text))
	check(err.is_empty(), "Laden ohne Fehler: " + err)
	return w2


func _stored(sim: FactorySim) -> int:
	var n := 0
	for r: SimRack in sim.racks.values():
		n += r.items.size()
	return n


func test_warehouse_with_its_stock_survives_save_and_load() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	DemoLayouts.warehouse(w, p)
	p.edit_mode = false
	_run(w, 120.0)
	w.freebuild = false
	w.set_money(12345.0)
	var stored := _stored(p.sim)
	var on_belts := p.sim.items_on_belts()
	var w2 := _reload(w)
	check(w2.plots.size() == 1, "Eine Fabrik geladen")
	var q := w2.plots[0]
	check(q.name == p.name and q.size_id == p.size_id and q.origin == p.origin, "Name, Grösse und Platz bleiben")
	check(is_equal_approx(w2.money, 12345.0) and not w2.freebuild, "Geld und Einstellungen bleiben")
	check(not q.edit_mode, "Live-Modus bleibt")
	check(stored > 0 and _stored(q.sim) == stored, "Regale behalten ihre Paletten (%d / %d)" % [_stored(q.sim), stored])
	check(q.sim.items_on_belts() == on_belts, "Ware auf den Bändern bleibt (%d / %d)" % [q.sim.items_on_belts(), on_belts])
	check(q.sim.warehouse.forklifts.size() == p.sim.warehouse.forklifts.size(), "Alle Stapler da")
	var jobs_ok := true
	for i in q.sim.warehouse.forklifts.size():
		var a := p.sim.warehouse.forklifts[i]
		var b := q.sim.warehouse.forklifts[i]
		jobs_ok = jobs_ok and (a.src_key == ForkliftSystem.RACKS) == (b.src_key == ForkliftSystem.RACKS) and not b.src_key.is_empty() and not b.dst_key.is_empty()
	check(jobs_ok, "Stapler-Aufträge bleiben eingestellt")
	check(is_equal_approx(q.sim.time, p.sim.time), "Fabrik-Zeit läuft weiter, wo sie war")
	_run(w2, 60.0)
	check(q.sim.dock_at(Vector2i(19, 9)).pallet_meter.per_minute(q.sim.time) > 0.0, "Geladenes Lager verlädt weiter")


func test_floors_couplings_and_pipes_survive() -> void:
	var w := _world()
	var a := w.add_plot("mittel")
	DemoLayouts.two_floors(w, a)
	a.current_floor = 1
	var b := w.add_plot("mittel")
	DemoLayouts.oil_refinery(w, b)
	var c := w.add_plot("klein")
	w.build(c, "dock_eingang", Vector2i(0, 4), 0)
	check(w.link_docks(a, a.ground().dock_at(Vector2i(19, 3)).id, c, c.ground().dock_at(Vector2i(0, 4)).id).is_empty(), "Koppeln")
	for p: FactoryPlot in w.plots:
		p.edit_mode = false
	_run(w, 40.0)
	var litres := 0.0
	for n: SimPipeNet in b.sim.nets:
		litres += n.content
	var w2 := _reload(w)
	var a2 := w2.plot_by_id(a.id)
	var b2 := w2.plot_by_id(b.id)
	check(a2.floors.size() == 2 and a2.verticals.size() == 3 and a2.current_floor == 1, "Stockwerke, Verbindungen und gewähltes Stockwerk bleiben")
	check(not bool(a2.vertical_at(0, Vector2i(7, 3))["up"]), "Richtung runter bleibt")
	check(a2.floors[1].machines.size() == 1, "Hochofen im OG 1")
	check(w2.links.size() == 1, "Dock-Kopplung bleibt")
	var litres2 := 0.0
	for n: SimPipeNet in b2.sim.nets:
		litres2 += n.content
	check(litres > 0.0 and is_equal_approx(litres, litres2), "Rohre behalten ihren Inhalt (%.0f / %.0f L)" % [litres2, litres])
	var p3 := w2.add_plot("klein")
	check(p3.id > c.id, "Neue Fabriken bekommen neue Nummern")


func test_bad_save_leaves_the_world_alone() -> void:
	var w := _world()
	w.add_plot("klein")
	check(not SaveGame.apply(w, {"schema_version": 99}).is_empty(), "Fremdes Format wird abgelehnt")
	check(w.plots.size() == 1, "Testareal bleibt unverändert")
	check(not SaveGame.apply(w, {"schema_version": SaveGame.SCHEMA, "plots": [{"size_id": "riesig"}]}).is_empty(), "Unbekannte Grösse wird abgelehnt")
	check(w.plots.size() == 1, "Testareal bleibt unverändert")
