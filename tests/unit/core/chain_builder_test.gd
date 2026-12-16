extends TestBase
## Step 6d: every reference product of the concept can be built from raw
## material docks with the normal building blocks and actually gets made.

const MAX_SIM_S := 600.0   ## generous: the slowest chain delivers after ~230 s


func _deliver_time(product: String) -> Dictionary:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var cb := ChainBuilder.new(w)
	var fin := cb.build(product)
	if fin == null:
		return {"error": cb.error}
	for p in w.plots:
		p.edit_mode = false
	var out := fin.ground().dock_at(cb._exit_cell(fin))
	if out == null or out.is_input:
		return {"error": "kein Ausgangs-Dock"}
	var t := 0.0
	while t < MAX_SIM_S:
		w.advance(0.05)
		t += 0.05
		if out.delivered.has(product):
			return {"t": t, "plots": w.plots.size(), "overlap": _overlap(w)}
	return {"error": "nach %d s nichts geliefert" % int(MAX_SIM_S)}


func _overlap(w: WorldSim) -> bool:
	for a in w.plots:
		for b in w.plots:
			if a == b:
				continue
			var ra := Rect2i(a.origin, a.sim.size)
			if ra.intersects(Rect2i(b.origin, b.sim.size)):
				return true
	return false


func test_every_reference_product_is_delivered() -> void:
	for product in ChainBuilder.REFERENCE:
		var r := _deliver_time(product)
		check(not r.has("error"), "%s: %s" % [product, r.get("error", "")])
		if not r.has("error"):
			check(not bool(r["overlap"]), "%s: Grundstücke überlappen nicht" % product)


func test_reference_chain_uses_coupled_docks_and_raw_inputs_only() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var cb := ChainBuilder.new(w)
	var fin := cb.build("windkraftanlage")
	check(fin != null, "Kette gebaut")
	check(w.links.size() == cb.plots.size() - 1, "Jede Zuliefer-Fabrik ist an genau ein Eingangs-Dock gekoppelt (%d Kopplungen, %d Fabriken)" % [w.links.size(), cb.plots.size()])
	var reg := w.reg
	for p in cb.plots:
		for d: SimDock in p.ground().docks.values():
			if d.is_input and not d.linked and not d.product.is_empty():
				check(reg.products[d.product].get("kind", "") == "raw", "Freies Eingangs-Dock liefert nur Rohstoffe (%s)" % d.product)


func test_unknown_product_gives_error() -> void:
	var w := WorldSim.new(real_registry())
	var cb := ChainBuilder.new(w)
	check(cb.build("gibtsnicht") == null and not cb.error.is_empty(), "Fehlermeldung statt Absturz")
	check(w.plots.is_empty(), "Keine Fabrik angelegt")
