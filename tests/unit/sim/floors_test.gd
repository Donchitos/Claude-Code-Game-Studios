extends TestBase
## Step 6a: multi-floor factories and floor connections.


func _world(free: bool = true) -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = free
	return w


func _run(w: WorldSim, seconds: float) -> void:
	for i in int(seconds / 0.05):
		w.advance(0.05)


func _line(w: WorldSim, p: FactoryPlot, from: Vector2i, to: Vector2i, def_id: String = "foerderband", dir: int = 0) -> void:
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var c := from
	while true:
		var err := w.build(p, def_id, c, dir)
		check(err.is_empty(), "%s bei %s: %s" % [def_id, c, err])
		if c == to:
			break
		c += step


func test_floors_cost_money_and_have_a_limit() -> void:
	var w := _world(false)
	var p := w.add_plot("klein")
	var before := w.money
	check(w.add_floor(p).is_empty(), "OG 1 bauen")
	check(is_equal_approx(before - w.money, w.floor_cost(p)), "Stockwerk kostet %s" % WorldSim.format_money(w.floor_cost(p)))
	var max_f := int(w.reg.bal("floors", "max", 4))
	while p.floors.size() < max_f:
		w.add_floor(p)
	check(not w.add_floor(p).is_empty(), "Nicht mehr als %d Stockwerke" % max_f)
	check(p.floors[1].size == p.floors[0].size, "Jedes Stockwerk hat das Raster des Grundstücks")
	p.current_floor = p.floors.size() - 1
	w.build(p, "foerderband", Vector2i(2, 2), 0)
	check(not w.remove_top_floor(p).is_empty(), "Volles Stockwerk bleibt stehen")
	w.demolish(p, Vector2i(2, 2))
	var m := w.money
	check(w.remove_top_floor(p).is_empty(), "Leeres oberstes Stockwerk abreissen")
	check(is_equal_approx(w.money - m, w.floor_cost(p)), "Abriss gibt den Preis zurück")
	check(p.current_floor == p.floors.size() - 1, "Ansicht springt aufs neue oberste Stockwerk")


func test_docks_only_on_the_ground_floor() -> void:
	var w := _world()
	var p := w.add_plot("klein")
	w.add_floor(p)
	p.current_floor = 1
	check(not w.build(p, "dock_eingang", Vector2i(0, 3), 0).is_empty(), "Kein Lkw-Dock im OG")
	check(w.build(p, "hochofen", Vector2i(3, 3), 0).is_empty(), "Maschinen gehen im OG")
	check(p.floors[0].machines.is_empty(), "Die Maschine steht nur im OG")


func test_vertical_needs_a_floor_above_and_takes_both_cells() -> void:
	var w := _world()
	var p := w.add_plot("klein")
	check(not w.build(p, "vertikalband", Vector2i(3, 3), 0).is_empty(), "Ohne Stockwerk darüber geht es nicht")
	w.add_floor(p)
	p.current_floor = 1
	w.build(p, "foerderband", Vector2i(3, 3), 0)
	p.current_floor = 0
	check(not w.build(p, "vertikalband", Vector2i(3, 3), 0).is_empty(), "Zelle oben belegt")
	check(w.build(p, "vertikalband", Vector2i(4, 3), 0).is_empty(), "Vertikal-Förderband EG → OG 1")
	check(p.floors[0].dock_at(Vector2i(4, 3)) != null and p.floors[1].dock_at(Vector2i(4, 3)) != null, "Belegt die Zelle auf beiden Stockwerken")
	p.current_floor = 1
	w.demolish(p, Vector2i(4, 3))
	check(p.verticals.is_empty() and p.floors[0].dock_at(Vector2i(4, 3)) == null, "Abriss oben entfernt beide Enden")


func test_vertical_belt_carries_pieces_up_and_down() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	w.add_floor(p)
	# EG: ore dock -> belt -> shaft up. OG 1: shaft -> belts -> shaft down.
	# EG: shaft -> belts -> exit dock.
	w.build(p, "dock_eingang", Vector2i(0, 3), 0)
	p.ground().set_dock_product(p.ground().dock_at(Vector2i(0, 3)).id, "eisenerz")
	_line(w, p, Vector2i(1, 3), Vector2i(1, 3))
	w.build(p, "vertikalband", Vector2i(2, 3), 0)
	w.build(p, "vertikalband", Vector2i(8, 3), 0)
	p.set_vertical_up(p.vertical_at(0, Vector2i(8, 3)), false)
	_line(w, p, Vector2i(9, 3), Vector2i(18, 3))
	w.build(p, "dock_ausgang", Vector2i(19, 3), 0)
	p.current_floor = 1
	_line(w, p, Vector2i(3, 3), Vector2i(7, 3))
	p.edit_mode = false
	_run(w, 90.0)
	var out := p.ground().dock_at(Vector2i(19, 3))
	var rate := out.meter.per_minute(p.ground().time)
	check(rate >= 40.0, "Erz fährt rauf, oben übers Band und wieder runter zum Dock (%.0f pro min)" % rate)
	check(p.ground().delivered_per_minute().get("eisenerz", 0.0) >= 40.0, "Output zählt nur das Lkw-Dock")
	check(p.floors[1].delivered_per_minute().is_empty(), "Das Vertikalband zählt nicht als Output")


func test_freight_lift_takes_pallets_to_a_forklift_upstairs() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	w.add_floor(p)
	w.build(p, "dock_eingang", Vector2i(0, 3), 0)
	var dk := p.ground().dock_at(Vector2i(0, 3))
	p.ground().set_dock_product(dk.id, "eisenerz")
	p.ground().set_dock_pallets(dk.id, true)
	_line(w, p, Vector2i(1, 3), Vector2i(2, 3))
	check(w.build(p, "lastenaufzug", Vector2i(3, 3), 0).is_empty(), "Lastenaufzug bauen")
	p.current_floor = 1
	_line(w, p, Vector2i(4, 3), Vector2i(9, 3), "staplerweg")
	w.build(p, "palettenregal", Vector2i(7, 4), 0)
	w.build(p, "stapler", Vector2i(6, 3), 0)
	var wh := p.floors[1].warehouse
	var f := wh.forklift_at(Vector2i(6, 3))
	var lift_key := wh.key_at(Vector2i(3, 3))
	check(wh.pickup_places().has(lift_key), "Aufzug oben ist ein Abholort für Stapler")
	check(wh.set_job(f, lift_key, ForkliftSystem.RACKS).is_empty(), "Stapler: Aufzug → Regale")
	p.edit_mode = false
	_run(w, 120.0)
	var stored := 0
	for r: SimRack in p.floors[1].racks.values():
		stored += r.items.size()
	check(stored >= 4, "Paletten kommen oben an und landen im Regal (%d)" % stored)


func test_shaft_refuses_pallets_and_lift_refuses_pieces() -> void:
	var w := _world()
	var p := w.add_plot("klein")
	w.add_floor(p)
	w.build(p, "vertikalband", Vector2i(3, 3), 0)
	w.build(p, "lastenaufzug", Vector2i(3, 5), 0)
	var shaft := p.ground().dock_at(Vector2i(3, 3))
	var lift := p.ground().dock_at(Vector2i(3, 5))
	shaft.refill(30.0)
	lift.refill(30.0)
	check(not shaft.try_accept(SimBelt.pallet("eisenerz", 20), 0.0), "Vertikalband nimmt keine Paletten")
	check(shaft.try_accept(SimBelt.piece("eisenerz"), 0.0), "Vertikalband nimmt Stückgut")
	check(not lift.try_accept(SimBelt.piece("eisenerz"), 0.0), "Aufzug nimmt kein Stückgut")
	check(lift.try_accept(SimBelt.pallet("eisenerz", 20), 0.0), "Aufzug nimmt Paletten")


func test_riser_pumps_liquid_to_the_floor_above() -> void:
	var w := _world()
	var p := w.add_plot("klein")
	w.add_floor(p)
	p.ground().add_spawnbox(Vector2i(1, 3), "rohoel", 600.0)
	_line(w, p, Vector2i(2, 3), Vector2i(3, 3), "rohrleitung")
	check(w.build(p, "steigleitung", Vector2i(4, 3), 0).is_empty(), "Steigleitung bauen")
	p.current_floor = 1
	_line(w, p, Vector2i(5, 3), Vector2i(8, 3), "rohrleitung")
	p.edit_mode = false
	_run(w, 30.0)
	var net: SimPipeNet = p.floors[1].net_of.get(Vector2i(6, 3))
	check(net != null and net.fluid == "rohoel" and net.content > 100.0, "Rohöl kommt im OG 1 an (%.0f L)" % (net.content if net else 0.0))


func test_blueprint_keeps_floors_and_connections() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	check(DemoLayouts.two_floors(w, p).is_empty(), "Stockwerk-Demo bauen")
	var layout := Blueprint.capture(p, "Zwei Stockwerke")
	check(layout["upper_floors"].size() == 1 and layout["verticals"].size() == 3, "Blueprint hat OG 1 und 3 Vertikalbänder")
	var cost := Blueprint.cost(w.reg, layout)
	check(cost > w.floor_cost(p), "Preis enthält das Stockwerk")
	var err: Array[String] = []
	var q := w.place_blueprint(JSON.parse_string(JSON.stringify(layout)), err)
	check(q != null and err.is_empty(), "Blueprint platzieren: %s" % [err])
	if q == null:
		return
	check(q.floors.size() == 2 and q.verticals.size() == 3, "Kopie hat 2 Stockwerke und 3 Verbindungen")
	check(q.floors[1].machines.size() == 1, "Hochofen steht in der Kopie im OG 1")
	var down := q.vertical_at(0, Vector2i(7, 3))
	check(not down.is_empty() and not bool(down["up"]), "Richtung runter bleibt erhalten")


func test_two_floor_demo_makes_iron() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	check(DemoLayouts.two_floors(w, p).is_empty(), "Stockwerk-Demo bauen")
	p.edit_mode = false
	_run(w, 150.0)
	var got := float(p.ground().delivered_per_minute().get("eisen", 0.0))
	check(got > 0.0, "Eisen aus dem OG 1 kommt unten am Dock an (%.1f pro min)" % got)
