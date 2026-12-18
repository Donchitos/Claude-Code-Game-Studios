extends TestBase
## Checks on the full recipe data from the concept's canonical list.

const REFERENCE := ["pc", "smartphone", "auto", "elektroauto", "windkraftanlage", "flugzeug", "frachtschiff"]


func test_every_product_except_raw_has_a_producer() -> void:
	var reg := real_registry()
	var made := _producers(reg)
	for id in reg.product_order:
		if reg.products[id]["kind"] != "raw":
			check(made.has(id), "Kein Rezept stellt %s her" % id)


func test_reference_products_exist() -> void:
	var reg := real_registry()
	for id: String in REFERENCE:
		check(reg.products.has(id), "Referenzprodukt fehlt: %s" % id)


func test_pc_buildable_from_raw_materials() -> void:
	# Step 3: plastic granulate now comes from crude oil through pipes.
	var reg := real_registry()
	var made := _producers(reg)
	var missing: Array[String] = []
	_reach(reg, made, "pc", {}, missing, {})
	check(missing.is_empty(), "PC nicht aus Rohstoffen baubar, fehlt: %s" % ", ".join(missing))


func test_liquid_machines_are_placeable_now() -> void:
	var reg := real_registry()
	var sim := FactorySim.new(reg, Vector2i(20, 20))
	var n := 0
	for id in reg.machine_order:
		if reg.needs_pipes(id):
			n += 1
			check(sim.placement_error(id, Vector2i(5, 5), 0).is_empty(), "%s ist baubar" % id)
	check(n == 12, "12 Maschinen mit Flüssigkeiten (ist %d)" % n)


func test_every_liquid_machine_crafts_when_fed_by_pipes() -> void:
	var reg := real_registry()
	for id in reg.machine_order:
		if not reg.needs_pipes(id):
			continue
		var sim := FactorySim.new(reg, Vector2i(24, 24))
		var origin := Vector2i(8, 8)
		check(sim.place(id, origin, 0) > 0, "%s platzieren" % id)
		var m: SimMachine = sim.machine_at(origin)
		var i := 0
		var side := 0
		for slot: String in reg.machines[id]["recipe"]["inputs"]:
			var prod: String = slot.split("|")[0]
			if reg.is_liquid(prod):
				var x := origin.x - 1 if side == 0 else origin.x + m.size.x
				var out_x := x - 1 if side == 0 else x + 1
				sim.place("rohrleitung", Vector2i(x, origin.y), 0)
				sim.add_spawnbox(Vector2i(out_x, origin.y), prod, 6000.0)
				side += 1
				continue
			var top := i % 2 == 0
			var bx := origin.x + i / 2
			var belt := Vector2i(bx, origin.y - 1) if top else Vector2i(bx, origin.y + m.size.y)
			var box := belt + (Vector2i(0, -1) if top else Vector2i(0, 1))
			sim.place("foerderband", belt, 1 if top else 3)
			sim.add_spawnbox(box, prod, 600.0)
			i += 1
		run_sim(sim, 40.0)
		check(m.out_meter.total(sim.time) > 0.0, "%s produziert nichts, obwohl versorgt (fehlt %s)" % [id, m.missing])


func test_every_solid_machine_crafts_when_fed() -> void:
	var reg := real_registry()
	for id in reg.machine_order:
		if reg.needs_pipes(id):
			continue  # covered by test_every_liquid_machine_crafts_when_fed_by_pipes
		var sim := FactorySim.new(reg, Vector2i(24, 24))
		var origin := Vector2i(8, 8)
		check(sim.place(id, origin, 0) > 0, "%s platzieren" % id)
		var m: SimMachine = sim.machine_at(origin)
		var i := 0
		for slot: String in reg.machines[id]["recipe"]["inputs"]:
			var prod: String = slot.split("|")[0]
			var top := i % 2 == 0
			var x := origin.x + i / 2
			var belt := Vector2i(x, origin.y - 1) if top else Vector2i(x, origin.y + m.size.y)
			var box := belt + (Vector2i(0, -1) if top else Vector2i(0, 1))
			sim.place("foerderband", belt, 1 if top else 3)
			sim.add_spawnbox(box, prod, 600.0)
			i += 1
		run_sim(sim, 40.0)
		check(m.out_meter.total(sim.time) > 0.0, "%s produziert nichts, obwohl versorgt (Zustand %d, fehlt %s)" % [id, m.state, m.missing])


func test_pc_demo_assembles_pcs() -> void:
	var world := WorldSim.new(real_registry())
	world.freebuild = true
	var plot := world.add_plot("mittel")
	var err := DemoLayouts.pc_assembly(world, plot)
	check(err.is_empty(), "PC-Demo bauen: " + err)
	plot.edit_mode = false
	for i in 2400:
		world.advance(0.05)
	var rate := float(plot.sim.delivered_per_minute().get("pc", 0.0))
	check_near(rate, 4.0, 0.6, "PC-Endmontage liefert 4 PC pro Minute")


func test_upgrade_speeds_up_and_refund_includes_it() -> void:
	var world := WorldSim.new(real_registry())
	var plot := world.add_plot("mittel")
	var start := world.money
	world.build(plot, "kupferschmelze", Vector2i(4, 4), 0)
	var m := plot.sim.machine_at(Vector2i(4, 4))
	plot.edit_mode = false
	check(not world.upgrade(plot, m.id).is_empty(), "Upgrade nur im Edit-Modus")
	plot.edit_mode = true
	check(world.upgrade(plot, m.id).is_empty(), "Upgrade auf Stufe II")
	check(m.tier == 1, "Stufe II gesetzt")
	check_near(world.reg.tier_speed("kupferschmelze", m.tier), 1.5, 0.001, "Stufe II ist 1.5x schneller")
	world.demolish(plot, Vector2i(4, 4))
	check_near(world.money, start, 0.01, "Abriss gibt Grundpreis plus Ausbau zurück")


func test_spawnbox_accepts_names_with_spaces() -> void:
	var world := WorldSim.new(real_registry())
	var plot := world.add_plot("klein")
	var con := ConsoleCommands.new(world)
	con.run("/spawnbox Geröstete Kaffeebohnen 30", plot, Vector2i(2, 2))
	var d := plot.sim.dock_at(Vector2i(2, 2))
	check(d != null and d.product == "geroestete_kaffeebohnen" and is_equal_approx(d.rate_per_min, 30.0), "Spawnbox mit Leerzeichen im Namen")


func _producers(reg: DataRegistry) -> Dictionary:
	var made := {}
	for mid in reg.machine_order:
		for p: String in reg.machines[mid]["recipe"]["outputs"]:
			if not made.has(p):
				made[p] = []
			made[p].append(mid)
	return made


func _reach(reg: DataRegistry, made: Dictionary, product: String, docks: Dictionary, missing: Array[String], seen: Dictionary) -> void:
	if seen.has(product):
		return
	seen[product] = true
	if reg.products[product]["kind"] == "raw" or docks.has(product):
		return
	var ok_machine := ""
	for mid: String in made.get(product, []):
		ok_machine = mid
		break
	if ok_machine.is_empty():
		missing.append(product)
		return
	for slot: String in reg.machines[ok_machine]["recipe"]["inputs"]:
		_reach(reg, made, slot.split("|")[0], docks, missing, seen)
