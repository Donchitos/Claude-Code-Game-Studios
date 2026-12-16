extends TestBase
## Step 5: pallet racks, forklift tracks and forklifts.


func _sim(size: Vector2i = Vector2i(12, 12)) -> FactorySim:
	return FactorySim.new(real_registry(), size)


func _track(sim: FactorySim, from: Vector2i, to: Vector2i) -> void:
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var c := from
	while true:
		sim.place("staplerweg", c, 0)
		if c == to:
			break
		c += step


func _entry(sim: FactorySim, c: Vector2i, product: String) -> SimDock:
	sim.place("dock_eingang", c, 0)
	var d := sim.dock_at(c)
	sim.set_dock_product(d.id, product)
	sim.set_dock_pallets(d.id, true)
	return d


## Places a forklift at [param c] and sets its trip. [param src]/[param dst]
## are station cells, or null for "the racks".
func _forklift(sim: FactorySim, c: Vector2i, src: Variant, dst: Variant) -> SimForklift:
	sim.place("stapler", c, 0)
	var wh := sim.warehouse
	var f := wh.forklift_at(c)
	var sk := ForkliftSystem.RACKS if src == null else wh.key_at(src)
	var dk := ForkliftSystem.RACKS if dst == null else wh.key_at(dst)
	var err := wh.set_job(f, sk, dk)
	check(err.is_empty(), "Auftrag setzen: " + err)
	return f


func _exit_dock(sim: FactorySim, c: Vector2i) -> SimDock:
	sim.place("dock_ausgang", c, 0)
	return sim.dock_at(c)


func _stored(sim: FactorySim) -> int:
	var n := 0
	for r: SimRack in sim.racks.values():
		n += r.items.size()
	return n


func test_placement_rules() -> void:
	var sim := _sim()
	check(not sim.placement_error("stapler", Vector2i(3, 3), 0).is_empty(), "Stapler nicht neben die Strecke")
	_track(sim, Vector2i(1, 3), Vector2i(6, 3))
	check(sim.placement_error("stapler", Vector2i(3, 3), 0).is_empty(), "Stapler auf die Strecke")
	sim.place("stapler", Vector2i(3, 3), 0)
	check(not sim.placement_error("stapler", Vector2i(3, 3), 0).is_empty(), "Nur ein Stapler pro Zelle beim Aufstellen")
	check(sim.placement_error("rohrleitung", Vector2i(4, 3), 0).is_empty(), "Rohr über Strecke erlaubt")
	check(not sim.placement_error("foerderband", Vector2i(4, 3), 0).is_empty(), "Band nicht auf Strecke")
	check(sim.placement_error("palettenregal", Vector2i(2, 4), 0).is_empty(), "Regal neben die Strecke")
	check(sim.remove_at(Vector2i(3, 3)) == "stapler" and sim.tracks.has(Vector2i(3, 3)), "Abriss nimmt zuerst den Stapler")


func test_forklift_without_a_setting_does_nothing() -> void:
	var sim := _sim()
	var d := _entry(sim, Vector2i(0, 3), "eisenerz")
	_track(sim, Vector2i(1, 3), Vector2i(8, 3))
	sim.place("palettenregal", Vector2i(6, 4), 0)
	sim.place("stapler", Vector2i(4, 3), 0)
	run_sim(sim, 60.0)
	check(_stored(sim) == 0 and d.fork_out.size() > 0, "Ohne Auftrag bleibt alles am Dock")
	check(sim.warehouse.forklifts[0].waiting_for == "auftrag", "Stapler meldet: kein Auftrag")
	check(sim.warehouse.unserved_pickups().size() == 1, "Dock ohne zugeteilten Stapler wird gemeldet")


func test_set_job_rules() -> void:
	var sim := _sim()
	_entry(sim, Vector2i(0, 3), "eisenerz")
	_track(sim, Vector2i(1, 3), Vector2i(10, 3))
	sim.place("palettenregal", Vector2i(6, 4), 0)
	var out := _exit_dock(sim, Vector2i(11, 3))
	sim.place("stapler", Vector2i(4, 3), 0)
	var wh := sim.warehouse
	var f := wh.forklift_at(Vector2i(4, 3))
	check(not wh.set_job(f, "dock:%d" % out.id, ForkliftSystem.RACKS).is_empty(), "Am Ausgangs-Dock kann man nichts abholen")
	check(not wh.set_job(f, ForkliftSystem.RACKS, ForkliftSystem.RACKS).is_empty(), "Regal zu Regal geht nicht")
	check(wh.set_job(f, wh.key_at(Vector2i(0, 3)), ForkliftSystem.RACKS).is_empty(), "Dock → Regale geht")


func test_changing_the_trip_while_loaded_keeps_the_pallet() -> void:
	var sim := _sim()
	_entry(sim, Vector2i(0, 3), "eisenerz")
	_track(sim, Vector2i(1, 3), Vector2i(10, 3))
	sim.place("palettenregal", Vector2i(6, 4), 0)
	var out := _exit_dock(sim, Vector2i(11, 3))
	var f := _forklift(sim, Vector2i(2, 3), Vector2i(0, 3), null)
	var t := 0.0
	while f.cargo.is_empty() and t < 60.0:
		sim.step(0.05)
		t += 0.05
	check(not f.cargo.is_empty(), "Stapler hat eine Palette geladen")
	var wh := sim.warehouse
	check(wh.set_job(f, wh.key_at(Vector2i(0, 3)), wh.key_at(Vector2i(11, 3))).is_empty(), "Ziel umstellen auf Ausgangs-Dock")
	check(not f.cargo.is_empty(), "Palette bleibt auf der Gabel")
	run_sim(sim, 20.0)
	check(out.pallet_meter.total(sim.time) >= 1.0, "Geladene Palette kommt am neuen Ziel an")
	check(_stored(sim) == 0, "Nichts ging ins alte Ziel")


func test_forklift_stores_dock_pallets_in_a_rack() -> void:
	var sim := _sim()
	_entry(sim, Vector2i(0, 3), "eisenerz")
	_track(sim, Vector2i(1, 3), Vector2i(8, 3))
	sim.place("palettenregal", Vector2i(6, 4), 0)
	_forklift(sim, Vector2i(4, 3), Vector2i(0, 3), null)
	run_sim(sim, 60.0)
	var n := _stored(sim)
	check(n >= 2, "Stapler hat Paletten ins Regal gebracht (%d)" % n)
	var r: SimRack = sim.racks.values()[0]
	check(String(r.items[0]["p"]) == "eisenerz" and int(r.items[0]["n"]) == sim.reg.pallet_size("eisenerz"), "Ganze Eisenerz-Paletten im Regal")


func test_full_rack_backs_up_to_the_dock() -> void:
	var sim := _sim()
	var d := _entry(sim, Vector2i(0, 3), "kohle")
	_track(sim, Vector2i(1, 3), Vector2i(4, 3))
	sim.place("palettenregal", Vector2i(3, 4), 0)
	_forklift(sim, Vector2i(2, 3), Vector2i(0, 3), null)
	run_sim(sim, 240.0)
	var slots := int(sim.reg.logistics["palettenregal"]["slots"])
	check(_stored(sim) == slots, "Regal ist voll (%d/%d)" % [_stored(sim), slots])
	check(d.fork_out.size() == int(sim.reg.bal("warehouse", "dock_pallet_queue")), "Paletten stauen sich am Dock")
	check(d.blocked, "Dock meldet Rückstau")


func test_stored_pallets_go_out_through_the_exit_dock() -> void:
	var sim := _sim()
	_track(sim, Vector2i(1, 3), Vector2i(10, 3))
	sim.place("palettenregal", Vector2i(5, 4), 0)
	var r: SimRack = sim.racks.values()[0]
	for i in 3:
		r.items.append(SimBelt.pallet("stahl", 40))
	sim.place("dock_ausgang", Vector2i(11, 3), 0)
	_forklift(sim, Vector2i(2, 3), null, Vector2i(11, 3))
	run_sim(sim, 90.0)
	check(r.items.is_empty(), "Regal geleert")
	check(int(sim.dock_at(Vector2i(11, 3)).delivered.get("stahl", 0)) == 120, "Drei Paletten Stahl verladen")


func test_palletizer_to_unpacker_by_forklift() -> void:
	var sim := _sim()
	sim.add_spawnbox(Vector2i(1, 5), "schrauben", 600.0)
	sim.place("foerderband", Vector2i(2, 5), 0)
	sim.place("palettierer", Vector2i(3, 5), 0)
	_track(sim, Vector2i(3, 4), Vector2i(8, 4))
	sim.place("entpacker", Vector2i(8, 5), 0)
	sim.place("foerderband", Vector2i(9, 5), 0)
	sim.place("foerderband", Vector2i(10, 5), 0)
	sim.place("dock_ausgang", Vector2i(11, 5), 0)
	_forklift(sim, Vector2i(5, 4), Vector2i(3, 5), Vector2i(8, 5))
	run_sim(sim, 180.0)
	check(float(sim.delivered_per_minute().get("schrauben", 0.0)) > 30.0, "Schrauben kommen über Palettierer → Stapler → Entpacker an (%.1f/min)" % float(sim.delivered_per_minute().get("schrauben", 0.0)))


func test_oncoming_forklifts_pass_and_same_lane_never_overlaps() -> void:
	# One straight track from an entry dock to an exit dock: loaded forklifts
	# drive right while empty ones come back left, all the time.
	var sim := _sim(Vector2i(16, 8))
	_entry(sim, Vector2i(0, 3), "eisenerz")
	_track(sim, Vector2i(1, 3), Vector2i(14, 3))
	var out := _exit_dock(sim, Vector2i(15, 3))
	for x: int in [3, 6, 9, 12]:
		_forklift(sim, Vector2i(x, 3), Vector2i(0, 3), Vector2i(15, 3))
	var overlap := false
	var met := false
	for i in 2400:
		sim.step(0.05)
		var lanes := {}
		var dirs := {}
		# Only driving forklifts count: a parked one (waiting for a pallet or
		# just given a trip) may be passed, like a parked car.
		for f: SimForklift in sim.warehouse.forklifts:
			if not f.on_track() or not f.moving:
				continue
			var key := "%s|%d" % [f.next, f.dir]
			if lanes.has(key) and lanes[key] != f.id:
				overlap = true
			lanes[key] = f.id
			if dirs.has(f.next) and int(dirs[f.next]) == (f.dir + 2) % 4:
				met = true
			dirs[f.next] = f.dir
	check(not overlap, "Nie zwei Stapler in gleicher Richtung auf derselben Zelle")
	check(met, "Stapler sind sich im Gegenverkehr begegnet")
	# The entry dock hands out 4 pallets per minute; nearly all must arrive.
	check(out.pallet_meter.per_minute(sim.time) >= 3.0, "Paletten kommen trotz Gegenverkehr an (%.1f pro min)" % out.pallet_meter.per_minute(sim.time))


func test_crossing_traffic_does_not_deadlock() -> void:
	# A plus-shaped crossing: left dock → right dock, top dock → bottom dock.
	var sim := _sim(Vector2i(13, 13))
	_track(sim, Vector2i(1, 6), Vector2i(11, 6))
	_track(sim, Vector2i(6, 1), Vector2i(6, 11))
	_entry(sim, Vector2i(0, 6), "eisenerz")
	_entry(sim, Vector2i(6, 0), "bauxit")
	var right := _exit_dock(sim, Vector2i(12, 6))
	var bottom := _exit_dock(sim, Vector2i(6, 12))
	_forklift(sim, Vector2i(2, 6), Vector2i(0, 6), Vector2i(12, 6))
	_forklift(sim, Vector2i(4, 6), Vector2i(0, 6), Vector2i(12, 6))
	_forklift(sim, Vector2i(6, 2), Vector2i(6, 0), Vector2i(6, 12))
	_forklift(sim, Vector2i(6, 4), Vector2i(6, 0), Vector2i(6, 12))
	run_sim(sim, 120.0)
	var a := right.pallet_meter.total(sim.time) + bottom.pallet_meter.total(sim.time)
	run_sim(sim, 60.0)
	check(right.pallet_meter.per_minute(sim.time) >= 2.0 and bottom.pallet_meter.per_minute(sim.time) >= 2.0, "Beide Richtungen fahren über die Kreuzung (rechts %.1f, unten %.1f pro min)" % [right.pallet_meter.per_minute(sim.time), bottom.pallet_meter.per_minute(sim.time)])
	check(a > 0.0, "Schon in den ersten zwei Minuten kam etwas an")


func test_warehouse_demo_buffers_and_ships() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var p := w.add_plot("mittel")
	var err := DemoLayouts.warehouse(w, p)
	check(err.is_empty(), "Lager-Demo bauen: " + err)
	p.edit_mode = false
	for i in 4800:
		w.advance(0.05)
	check(_stored(p.sim) > 10, "Lager füllt sich (%d Paletten)" % _stored(p.sim))
	check(p.sim.dock_at(Vector2i(19, 9)).pallet_meter.per_minute(p.sim.time) >= 4.0, "Ausgangs-Dock verlädt Paletten")


func test_blueprint_keeps_the_warehouse() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var p := w.add_plot("mittel")
	DemoLayouts.warehouse(w, p)
	var err: Array[String] = []
	var copy := w.place_blueprint(w.capture_blueprint(p, "Lager"), err)
	check(copy != null and err.is_empty(), "Blueprint platziert: %s" % ", ".join(err))
	check(copy.sim.racks.size() == p.sim.racks.size(), "Regale kopiert")
	check(copy.sim.tracks.size() == p.sim.tracks.size(), "Strecken kopiert")
	check(copy.sim.warehouse.forklifts.size() == p.sim.warehouse.forklifts.size(), "Stapler kopiert")
	var set_ok := true
	for f: SimForklift in copy.sim.warehouse.forklifts:
		if f.src_key.is_empty() or f.dst_key.is_empty():
			set_ok = false
	check(set_ok, "Stapler-Aufträge kopiert")
