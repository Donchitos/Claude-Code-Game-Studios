extends TestBase
## Step 4: coupling exit docks to entry docks of other plots.


func _world() -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	return w


func _run(w: WorldSim, seconds: float) -> void:
	for i in int(seconds / 0.05):
		w.advance(0.05)


## Plot A: spawnbox -> belt -> exit dock. Plot B: entry dock -> belts -> exit dock.
func _pair(w: WorldSim, rate: float) -> Array[FactoryPlot]:
	var a := w.add_plot("klein")
	var b := w.add_plot("klein")
	a.sim.add_spawnbox(Vector2i(6, 4), "stahl", rate)
	w.build(a, "foerderband", Vector2i(7, 4), 0)
	w.build(a, "foerderband", Vector2i(8, 4), 0)
	w.build(a, "dock_ausgang", Vector2i(9, 4), 0)
	w.build(b, "dock_eingang", Vector2i(0, 4), 0)
	for x in range(1, 9):
		w.build(b, "foerderband", Vector2i(x, 4), 0)
	w.build(b, "dock_ausgang", Vector2i(9, 4), 0)
	a.edit_mode = false
	b.edit_mode = false
	return [a, b]


func test_goods_travel_from_one_factory_to_the_next() -> void:
	var w := _world()
	var ab := _pair(w, 30.0)
	var a := ab[0]
	var b := ab[1]
	var err := w.link_docks(a, a.sim.dock_at(Vector2i(9, 4)).id, b, b.sim.dock_at(Vector2i(0, 4)).id)
	check(err.is_empty(), "Koppeln: " + err)
	_run(w, 150.0)
	check_near(float(b.sim.delivered_per_minute().get("stahl", 0.0)), 30.0, 2.0, "Stahl kommt in Fabrik B mit 30/min an")


func test_travel_time_delays_the_first_delivery() -> void:
	var w := _world()
	var ab := _pair(w, 60.0)
	var a := ab[0]
	var b := ab[1]
	w.link_docks(a, a.sim.dock_at(Vector2i(9, 4)).id, b, b.sim.dock_at(Vector2i(0, 4)).id)
	var travel := float(w.reg.bal("dock_link", "travel_s"))
	_run(w, travel)   # spawnbox + 2 belts take a few seconds, so nothing can be there yet
	check(b.sim.dock_at(Vector2i(0, 4)).meter.total(b.sim.time) == 0.0, "Vor Ablauf der Fahrzeit kommt nichts an")
	_run(w, 10.0)
	check(b.sim.dock_at(Vector2i(0, 4)).meter.total(b.sim.time) > 0.0, "Nach der Fahrzeit kommt Ware an")


func test_paused_receiver_backs_up_the_sender() -> void:
	var w := _world()
	var ab := _pair(w, 60.0)
	var a := ab[0]
	var b := ab[1]
	w.link_docks(a, a.sim.dock_at(Vector2i(9, 4)).id, b, b.sim.dock_at(Vector2i(0, 4)).id)
	b.edit_mode = true
	_run(w, 120.0)
	var out := a.sim.dock_at(Vector2i(9, 4))
	var cap := int(w.reg.bal("dock_link", "buffer_items"))
	check(out.meter.total(a.sim.time) <= 2.0 * cap + 0.5, "Sender verlädt höchstens zwei Puffer voll, wenn der Empfänger steht")
	check(out.meter.per_minute(a.sim.time) < 5.0, "Danach staut es sich beim Sender")


func test_unlink_and_demolish_clear_the_coupling() -> void:
	var w := _world()
	var ab := _pair(w, 30.0)
	var a := ab[0]
	var b := ab[1]
	var out := a.sim.dock_at(Vector2i(9, 4))
	var inn := b.sim.dock_at(Vector2i(0, 4))
	w.link_docks(a, out.id, b, inn.id)
	check(out.linked and inn.linked and w.links.size() == 1, "Kopplung gesetzt")
	w.unlink_dock(b, inn.id)
	check(not out.linked and not inn.linked and w.links.is_empty(), "Lösen über das Eingangs-Dock")
	w.link_docks(a, out.id, b, inn.id)
	b.edit_mode = true
	w.demolish(b, Vector2i(0, 4))
	check(w.links.is_empty() and not out.linked, "Abriss eines Docks löst die Kopplung")


func test_link_rules() -> void:
	var w := _world()
	var ab := _pair(w, 30.0)
	var a := ab[0]
	var b := ab[1]
	var out := a.sim.dock_at(Vector2i(9, 4))
	check(not w.link_docks(a, out.id, a, out.id).is_empty(), "Nicht innerhalb derselben Fabrik")
	check(not w.link_docks(b, b.sim.dock_at(Vector2i(0, 4)).id, a, out.id).is_empty(), "Nur Ausgang → Eingang")
	var b2 := w.add_plot("klein")
	w.build(b2, "dock_eingang", Vector2i(0, 2), 0)
	w.link_docks(a, out.id, b, b.sim.dock_at(Vector2i(0, 4)).id)
	w.link_docks(a, out.id, b2, b2.sim.dock_at(Vector2i(0, 2)).id)
	check(w.links.size() == 1 and not b.sim.dock_at(Vector2i(0, 4)).linked, "Neues Koppeln ersetzt die alte Kopplung")


func test_coupled_demo_makes_tubes_in_the_second_factory() -> void:
	var w := _world()
	var plot := w.add_plot("mittel")
	var err := DemoLayouts.coupled_chain(w, plot)
	check(err.is_empty(), "Demo kette bauen: " + err)
	for p in w.plots:
		p.edit_mode = false
	_run(w, 240.0)
	var tubes := w.plots[1]
	check(float(tubes.sim.delivered_per_minute().get("stahlrohre", 0.0)) > 1.0, "Zweite Fabrik macht Stahlrohre aus dem Stahl der ersten")
