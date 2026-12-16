class_name WorldSim
extends RefCounted
## The Phase-0 test area: several factory plots, money, game speed and debug
## flags. Steps every plot with a fixed time step.

signal plots_changed
signal money_changed(value: float)

var reg: DataRegistry
var plots: Array[FactoryPlot] = []
var money := 0.0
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


func _init(registry: DataRegistry) -> void:
	reg = registry
	money = float(reg.bal("start_money", "", 50000.0))
	_step = float(reg.bal("sim_step_s", "", 0.05))
	_hist_interval = float(reg.bal("history_interval_s", "", 2.0))
	_hist_max = int(reg.bal("history_samples", "", 60))


## Adds a plot of [param size_id] to the right of the existing ones.
func add_plot(size_id: String) -> FactoryPlot:
	var ps: Dictionary = reg.plot_sizes[size_id]
	var sz := Vector2i(int(ps["size"][0]), int(ps["size"][1]))
	var x := 0
	for p in plots:
		x = maxi(x, p.origin.x + p.sim.size.x + reg.plot_gap_cells)
	var plot := FactoryPlot.new(_next_plot_id, "Fabrik %d" % _next_plot_id, size_id, Vector2i(x, 0), FactorySim.new(reg, sz))
	_next_plot_id += 1
	plots.append(plot)
	plots_changed.emit()
	return plot


func plot_at(world_cell: Vector2i) -> FactoryPlot:
	for p in plots:
		if p.contains_world_cell(world_cell):
			return p
	return null


func cost_of(def_id: String) -> float:
	return float(reg.get_def(def_id).get("cost", 0.0))


## Builds on [param plot]; checks money. Returns "" or an error text.
func build(plot: FactoryPlot, def_id: String, local: Vector2i, rotation: int) -> String:
	var err := plot.sim.placement_error(def_id, local, rotation)
	if not err.is_empty():
		return err
	var cost := cost_of(def_id)
	if not _free() and money < cost:
		return "Nicht genug Geld (%s benötigt)" % format_money(cost)
	if plot.sim.place(def_id, local, rotation) < 0:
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
	var m := plot.sim.machine_at(local)
	var refund := invested(m) if m != null else 0.0
	var removed := plot.sim.remove_at(local)
	if m == null and not removed.is_empty():
		refund = cost_of(removed)
	if not removed.is_empty() and removed != FactorySim.SPAWNBOX_ID and not _free():
		_set_money(money + refund * float(reg.bal("refund_factor", "", 1.0)))
	return removed


func _free() -> bool:
	return freebuild or infinite_money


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
			p.sim.step(dt)
	_hist_acc += dt
	if _hist_acc >= _hist_interval:
		_hist_acc = 0.0
		for p in plots:
			if p.edit_mode:
				continue
			for m: SimMachine in p.sim.machines.values():
				m.history.append(m.out_meter.per_minute(p.sim.time))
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
