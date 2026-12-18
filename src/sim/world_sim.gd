class_name WorldSim
extends RefCounted
## The Phase-0 test area: several factory plots, money, game speed and debug
## flags. Steps every plot with a fixed time step. Exit docks can be coupled
## to entry docks of other plots; goods then travel across directly.

signal plots_changed
signal money_changed(value: float)
signal links_changed

var reg: DataRegistry
var plots: Array[FactoryPlot] = []
var money := 0.0
var trader_income := 0.0       ## total money from trader sales (this session)
var speed := 1
var paused := false
var freebuild := false
var infinite_money := false
var unlock_all := false
var show_debugstats := false
var show_bottlenecks := false
var _acc := 0.0
var _step: float
var _hist_interval: float
var _hist_max: int
var _hist_acc := 0.0
var _next_plot_id := 1
var blueprints := BlueprintStore.new("")  ## main replaces it with the file-backed store
var links: Array[Dictionary] = []   ## {"from": [plot_id, dock_id], "to": [plot_id, dock_id]}
var _travel_s: float
var _link_cap: int


func _init(registry: DataRegistry) -> void:
	reg = registry
	money = float(reg.bal("start_money", "", 50000.0))
	_step = float(reg.bal("sim_step_s", "", 0.05))
	_hist_interval = float(reg.bal("history_interval_s", "", 2.0))
	_hist_max = int(reg.bal("history_samples", "", 60))
	_travel_s = float(reg.bal("dock_link", "travel_s", 8.0))
	_link_cap = int(reg.bal("dock_link", "buffer_items", 30))


## Adds a plot of [param size_id] to the right of the existing ones, or at
## [param at] when given (the caller keeps plots from overlapping).
func add_plot(size_id: String, at := Vector2i(-1, -1)) -> FactoryPlot:
	var ps: Dictionary = reg.plot_sizes[size_id]
	var sz := Vector2i(int(ps["size"][0]), int(ps["size"][1]))
	var pos := at
	if pos.x < 0:
		pos = Vector2i(right_edge(), 0)
	var plot := FactoryPlot.new(_next_plot_id, "Fabrik %d" % _next_plot_id, size_id, pos, FactorySim.new(reg, sz))
	_next_plot_id += 1
	plots.append(plot)
	plots_changed.emit()
	return plot


## First free x cell right of all plots (with the usual gap).
func right_edge() -> int:
	var x := 0
	for p in plots:
		x = maxi(x, p.origin.x + p.sim.size.x + reg.plot_gap_cells)
	return x


## Removes every plot and coupling (before loading a save).
func reset() -> void:
	plots.clear()
	links.clear()
	_next_plot_id = 1
	_acc = 0.0
	links_changed.emit()


## Adds a plot with a given id, name and place (loading a save).
func restore_plot(id: int, p_name: String, size_id: String, origin: Vector2i) -> FactoryPlot:
	var ps: Dictionary = reg.plot_sizes[size_id]
	var sz := Vector2i(int(ps["size"][0]), int(ps["size"][1]))
	var plot := FactoryPlot.new(id, p_name, size_id, origin, FactorySim.new(reg, sz))
	plots.append(plot)
	_next_plot_id = maxi(_next_plot_id, id + 1)
	return plot


func next_plot_id() -> int:
	return _next_plot_id


func set_next_plot_id(n: int) -> void:
	_next_plot_id = maxi(_next_plot_id, n)


func plot_by_id(id: int) -> FactoryPlot:
	for p in plots:
		if p.id == id:
			return p
	return null


func plot_at(world_cell: Vector2i) -> FactoryPlot:
	for p in plots:
		if p.contains_world_cell(world_cell):
			return p
	return null


func cost_of(def_id: String) -> float:
	return float(reg.get_def(def_id).get("cost", 0.0))


## Builds on the current floor of [param plot]; checks money. Returns ""
## or an error text. Floor connections join this floor and the one above.
func build(plot: FactoryPlot, def_id: String, local: Vector2i, rotation: int) -> String:
	var vertical := reg.logistics_kind(def_id) == "vertical"
	var err := plot.vertical_error(def_id, local, plot.current_floor) if vertical else plot.sim.placement_error(def_id, local, rotation)
	if err.is_empty() and reg.docks.has(def_id) and plot.current_floor != 0:
		err = "Docks nur im Erdgeschoss"
	if not err.is_empty():
		return err
	var cost := cost_of(def_id)
	if not _free() and money < cost:
		return "Nicht genug Geld (%s benötigt)" % format_money(cost)
	if vertical:
		err = plot.place_vertical(def_id, local, plot.current_floor)
		if not err.is_empty():
			return err
	elif plot.sim.place(def_id, local, rotation) < 0:
		return "Platzieren fehlgeschlagen"
	if not _free():
		_set_money(money - cost)
	return ""


## Upgrades a machine one tier. Returns "" or an error text.
func upgrade(plot: FactoryPlot, machine_id: int) -> String:
	var m: SimMachine = plot.sim.machines.get(machine_id)
	if m == null:
		return "Keine Maschine"
	if not plot.edit_mode:
		return "Ausbauen nur im Edit-Modus (Tab)"
	var cost := reg.upgrade_cost(m.def_id, m.tier)
	if cost < 0.0:
		return "Schon auf höchster Stufe"
	if not _free() and money < cost:
		return "Nicht genug Geld (%s benötigt)" % format_money(cost)
	plot.sim.set_machine_tier(machine_id, m.tier + 1)
	if not _free():
		_set_money(money - cost)
	return ""


## Everything paid for a machine: base price plus its upgrades.
func invested(m: SimMachine) -> float:
	var total := cost_of(m.def_id)
	for t in m.tier:
		total += maxf(reg.upgrade_cost(m.def_id, t), 0.0)
	return total


## Demolishes at [param local]; refunds the full price (with upgrades).
## Returns the removed def id.
func demolish(plot: FactoryPlot, local: Vector2i) -> String:
	var v := plot.vertical_at(plot.current_floor, local)
	if not v.is_empty() and not plot.sim.pipes.has(local):
		var vid := plot.remove_vertical(v)
		if not _free():
			_set_money(money + cost_of(vid) * float(reg.bal("refund_factor", "", 1.0)))
		return vid
	var m := plot.sim.machine_at(local)
	var refund := invested(m) if m != null else 0.0
	var dk := plot.sim.dock_at(local)
	if dk != null and plot.current_floor == 0 and not plot.sim.pipes.has(local):
		unlink_dock(plot, dk.id)
	var removed := plot.sim.remove_at(local)
	if m == null and not removed.is_empty():
		refund = cost_of(removed)
	if not removed.is_empty() and removed != FactorySim.SPAWNBOX_ID and not _free():
		_set_money(money + refund * float(reg.bal("refund_factor", "", 1.0)))
	return removed


## Price of one more floor on [param plot] ([param office]: furnished
## office floor, office_cost_factor of a production floor).
func floor_cost(plot: FactoryPlot, office: bool = false) -> float:
	var sz := plot.ground().size
	var c := float(reg.bal("floors", "cost_per_cell", 20.0)) * sz.x * sz.y
	return c * float(reg.bal("floors", "office_cost_factor", 0.6)) if office else c


## Adds a floor on top of [param plot]; [param office] adds the cosmetic
## office floor, already furnished. Returns "" or an error text.
func add_floor(plot: FactoryPlot, office: bool = false) -> String:
	var cost := floor_cost(plot, office)
	if not _free() and money < cost:
		return "Nicht genug Geld (%s benötigt)" % format_money(cost)
	var err := plot.add_floor(int(reg.bal("floors", "max", 4)), office)
	if not err.is_empty():
		return err
	if office:
		OfficeLayout.furnish(plot.floors[-1])
	if not _free():
		_set_money(money - cost)
	plots_changed.emit()
	return ""


## Removes the empty top floor of [param plot] and refunds it.
func remove_top_floor(plot: FactoryPlot) -> String:
	var office := plot.floors[-1].office
	var err := plot.remove_top_floor()
	if not err.is_empty():
		return err
	if not _free():
		_set_money(money + floor_cost(plot, office) * float(reg.bal("refund_factor", "", 1.0)))
	plots_changed.emit()
	return ""


## Couples the exit dock [param exit_id] of [param a] to the entry dock
## [param entry_id] of another plot [param b]. Returns "" or an error text.
func link_docks(a: FactoryPlot, exit_id: int, b: FactoryPlot, entry_id: int) -> String:
	if a == b:
		return "Nur Docks verschiedener Fabriken lassen sich koppeln"
	var out: SimDock = a.ground().docks.get(exit_id)
	var inn: SimDock = b.ground().docks.get(entry_id)
	if out == null or out.is_input:
		return "Kein Ausgangs-Dock"
	if inn == null or not inn.is_input or inn.is_spawnbox:
		return "Kein Eingangs-Dock"
	unlink_dock(a, exit_id)
	unlink_dock(b, entry_id)
	out.linked = true
	out.link_cap = _link_cap
	inn.linked = true
	links.append({"from": [a.id, exit_id], "to": [b.id, entry_id]})
	links_changed.emit()
	a.ground().layout_changed.emit()
	b.ground().layout_changed.emit()
	return ""


## Removes the coupling of a dock (either end). Goods on the way are lost.
func unlink_dock(plot: FactoryPlot, dock_id: int) -> void:
	for l: Dictionary in links.duplicate():
		if (l["from"] == [plot.id, dock_id]) or (l["to"] == [plot.id, dock_id]):
			_drop_link(l)


## The coupling a dock takes part in, or an empty dictionary.
func link_of(plot: FactoryPlot, dock_id: int) -> Dictionary:
	for l: Dictionary in links:
		if l["from"] == [plot.id, dock_id] or l["to"] == [plot.id, dock_id]:
			return l
	return {}


## Dock at one end of a link: [param side] is "from" or "to".
func link_dock(l: Dictionary, side: String) -> SimDock:
	var p := plot_by_id(int(l[side][0]))
	return p.ground().docks.get(int(l[side][1])) if p != null else null


func _drop_link(l: Dictionary) -> void:
	links.erase(l)
	for side: String in ["from", "to"]:
		var d := link_dock(l, side)
		if d != null:
			d.linked = false
			d.outbox.clear()
			d.inbox.clear()
			plot_by_id(int(l[side][0])).ground().layout_changed.emit()
	links_changed.emit()


## Moves loaded goods from coupled exit docks to their entry docks.
func _transfer() -> void:
	for l: Dictionary in links.duplicate():
		var out := link_dock(l, "from")
		var inn := link_dock(l, "to")
		if out == null or inn == null:
			_drop_link(l)
			continue
		while not out.outbox.is_empty() and inn.inbox.size() < _link_cap:
			inn.inbox.append({"item": out.outbox.pop_front(), "wait": _travel_s})


## Saves [param plot] as a blueprint layout.
func capture_blueprint(plot: FactoryPlot, name: String) -> Dictionary:
	return Blueprint.capture(plot, name)


## Places a blueprint as a new plot next to the others. Checks and takes the
## total price. Returns the new plot, or null with [param err] filled.
func place_blueprint(layout: Dictionary, err: Array[String]) -> FactoryPlot:
	var size_id := String(layout.get("size_id", ""))
	if not reg.plot_sizes.has(size_id):
		err.append("Unbekannte Grundstücksgrösse im Blueprint")
		return null
	var total := Blueprint.cost(reg, layout)
	if not _free() and money < total:
		err.append("Nicht genug Geld (%s benötigt)" % format_money(total))
		return null
	var plot := add_plot(size_id)
	plot.name = "%s (%s)" % [plot.name, layout.get("name", "Blueprint")]
	var e := Blueprint.build_into(plot, layout)
	if not e.is_empty():
		err.append(e)
	if not _free():
		_set_money(money - total)
	plots_changed.emit()
	return plot


func _free() -> bool:
	return freebuild or infinite_money


## Pallets of [param product] in the racks of [param plot] (all floors)
## that a trader could take now (not promised to a forklift).
func sellable_pallets(plot: FactoryPlot) -> Dictionary:
	var out := {}
	for sim: FactorySim in plot.floors:
		for r: SimRack in sim.racks.values():
			for it: Dictionary in r.items:
				if not bool(it.get("res", false)):
					var p := String(it["p"])
					out[p] = int(out.get(p, 0)) + 1
	return out


## Value one pallet [param pallet] brings at the trader.
func pallet_value(pallet: Dictionary) -> float:
	return reg.trader_price(String(pallet["p"])) * float(pallet.get("n", 1))


## Händler-Notausgang: sells up to [param count] pallets of [param product]
## from the racks of [param plot] (all floors, -1 = all) at the trader price.
## Only [param rack_id] >= 0 on floor [param floor_idx] limits it to one
## rack. Returns [pallets sold, money earned].
func sell_pallets(plot: FactoryPlot, product: String, count: int = -1, floor_idx: int = -1, rack_id: int = -1) -> Array:
	var sold := 0
	var earned := 0.0
	for f in plot.floors.size():
		if floor_idx >= 0 and f != floor_idx:
			continue
		var sim: FactorySim = plot.floors[f]
		for r: SimRack in sim.racks.values():
			if rack_id >= 0 and r.id != rack_id:
				continue
			var i := 0
			while i < r.items.size():
				if count >= 0 and sold >= count:
					break
				var it: Dictionary = r.items[i]
				if String(it["p"]) == product and not bool(it.get("res", false)):
					earned += pallet_value(it)
					r.items.remove_at(i)
					sold += 1
				else:
					i += 1
	if sold > 0:
		_set_money(money + earned)
		trader_income += earned
	return [sold, earned]


func _set_money(v: float) -> void:
	money = v
	money_changed.emit(money)


func set_money(v: float) -> void:
	_set_money(v)


## Real-time tick from the game loop.
func tick(real_dt: float) -> void:
	if paused:
		return
	_acc += real_dt * float(speed)
	var guard := 0
	while _acc >= _step and guard < 400:
		_acc -= _step
		guard += 1
		advance(_step)


## Advances all running plots by [param dt] game seconds.
func advance(dt: float) -> void:
	for p in plots:
		if not p.edit_mode:
			p.step(dt)
	if not links.is_empty():
		_transfer()
	_hist_acc += dt
	if _hist_acc >= _hist_interval:
		_hist_acc = 0.0
		for p in plots:
			if p.edit_mode:
				continue
			for f: FactorySim in p.floors:
				for m: SimMachine in f.machines.values():
					m.history.append(m.out_meter.per_minute(f.time))
					if m.history.size() > _hist_max:
						m.history = m.history.slice(m.history.size() - _hist_max)


static func format_money(v: float) -> String:
	var n := int(round(v))
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "'" + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out + " $"
