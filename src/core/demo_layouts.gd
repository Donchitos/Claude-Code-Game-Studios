class_name DemoLayouts
extends RefCounted
## Ready-made layouts for quick testing (/demo). Coordinates are plot-local cells.

## Iron ore + coal -> Hochofen -> Stahlwerk -> Blechwalzwerk -> exit dock.
## Needs a plot of at least 20x10. Returns "" or an error text.
static func steel_chain(world: WorldSim, plot: FactoryPlot) -> String:
	var steps: Array = [
		["dock_eingang", Vector2i(0, 3), 0],
		["dock_eingang", Vector2i(0, 5), 0],
		["dock_eingang", Vector2i(0, 8), 0],
		["hochofen", Vector2i(4, 3), 0],
		["stahlwerk", Vector2i(9, 3), 0],
		["blechwalzwerk", Vector2i(15, 3), 0],
		["dock_ausgang", Vector2i(19, 3), 0],
	]
	var belt_runs: Array = [
		[Vector2i(1, 3), Vector2i(3, 3), 0],
		[Vector2i(1, 5), Vector2i(2, 5), 0],
		[Vector2i(3, 5), Vector2i(3, 5), 3],
		[Vector2i(3, 4), Vector2i(3, 4), 0],
		[Vector2i(6, 3), Vector2i(8, 3), 0],
		[Vector2i(1, 8), Vector2i(7, 8), 0],
		[Vector2i(8, 8), Vector2i(8, 5), 3],
		[Vector2i(8, 4), Vector2i(8, 4), 0],
		[Vector2i(12, 3), Vector2i(14, 3), 0],
		[Vector2i(18, 3), Vector2i(18, 3), 0],
	]
	plot.sim.clear()
	for s: Array in steps:
		var err := world.build(plot, s[0], s[1], s[2])
		if not err.is_empty():
			return "%s bei %s: %s" % [s[0], s[1], err]
	for r: Array in belt_runs:
		var a: Vector2i = r[0]
		var b: Vector2i = r[1]
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var c := a
		while true:
			var err := world.build(plot, "foerderband", c, r[2])
			if not err.is_empty():
				return "Band bei %s: %s" % [c, err]
			if c == b:
				break
			c += step
	var raws := ["eisenerz", "kohle", "kohle"]
	var i := 0
	for d: SimDock in plot.sim.docks.values():
		if d.is_input:
			plot.sim.set_dock_product(d.id, raws[i])
			i += 1
	return ""
