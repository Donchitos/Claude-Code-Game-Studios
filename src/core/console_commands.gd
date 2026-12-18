class_name ConsoleCommands
extends RefCounted
## In-game debug console commands (see concept: "Debug- & Testing-Commands").
## [method run] parses one line and returns the text to print.

const HELP := {
	"/save": "Spielstand speichern (wie der Knopf unten rechts)",
	"/load": "Gespeicherten Spielstand laden",
	"/spawnbox <ressource> <rate|infinite>": "Testquelle am Cursor, liefert die Ressource mit fixer Rate pro Minute (Flüssigkeiten: Liter pro Minute in angrenzende Rohre)",
	"/money <betrag|infinite>": "Kontostand setzen oder Geld-Beschränkung aus",
	"/freebuild": "Baukosten ignorieren (an/aus)",
	"/clearfactory": "Aktuelle Fabrik komplett leeren",
	"/unlockall": "Alles freischalten (Phase 0: alles ist schon frei)",
	"/speed <1|2|4>": "Spielgeschwindigkeit setzen",
	"/pause, /resume": "Zeit anhalten oder weiterlaufen lassen",
	"/debugstats": "Live-Zahlen über jeder Maschine (an/aus)",
	"/showbottlenecks": "Blockierte und wartende Maschinen markieren (an/aus)",
	"/god": "/money infinite + /freebuild + /unlockall",
	"/demo [stahl|pc|oel|kette|lager|stockwerke|musterhalle|bahn|halle|baukasten]": "Beispiel bauen: Stahlkette, PC-Endmontage mit Zulieferungen, Raffinerie mit Rohrleitungen und Paletten, zwei gekoppelte Fabriken (Stahl → Rohrwerk), Lagerhaus mit Regalen und Staplern, Hochofen im OG 1 mit Vertikal-Förderbändern, je Sektor eine Maschine in Stufe I–III (Gross), oder Zug-Docks mit Band-Kreuzungen, oder die Stahlkette in einer eingerichteten Halle mit Büro und Hof-Deko, oder alle Deko-Teile aus dem Gebäude-Baukasten",
	"/demo referenz <produkt>": "Ganze Kette eines Referenzprodukts ab Rohstoff-Docks bauen, eine Fabrik pro Maschine, gekoppelt (pc, auto, elektroauto, smartphone, windkraftanlage, flugzeug, frachtschiff)",
	"/blueprint save <name>": "Aktuelle Fabrik als Blueprint speichern",
	"/blueprint place <name>": "Blueprint als neue Fabrik ins Testareal setzen",
	"/blueprint list, /blueprint delete <name>": "Blueprints anzeigen oder löschen",
	"/unlink": "Kopplung des Docks unter dem Cursor lösen",
	"/flush": "Rohrnetz unter dem Cursor leeren (Flüssigkeit wieder frei wählbar)",
	"/addplot <klein|mittel|gross>": "Weiteres Fabrik-Grundstück ins Testareal setzen",
	"/sell <produkt> [anzahl]": "Paletten aus dem Lager der aktuellen Fabrik an den Händler verkaufen (ohne Anzahl: alle)",
	"/preis <produkt>": "Festen Preis und Händlerpreis eines Produkts zeigen",
	"/help": "Diese Liste",
}

var world: WorldSim
## Plot the last command wants the camera on (e.g. after /demo referenz), or null.
var focus_plot: FactoryPlot = null


func _init(w: WorldSim) -> void:
	world = w


## Runs [param line]. [param plot] is the current plot, [param cursor] the
## plot-local cell under the mouse (or Vector2i(-1, -1)).
func run(line: String, plot: FactoryPlot, cursor: Vector2i) -> String:
	var parts := line.strip_edges().split(" ", false)
	if parts.is_empty():
		return ""
	var cmd := parts[0].to_lower()
	if not cmd.begins_with("/"):
		cmd = "/" + cmd
	var args := parts.slice(1)
	match cmd:
		"/help":
			var lines: Array[String] = []
			for k: String in HELP:
				lines.append("%s  –  %s" % [k, HELP[k]])
			return "\n".join(lines)
		"/spawnbox":
			return _spawnbox(args, plot, cursor)
		"/money":
			if args.is_empty():
				return "Kontostand: %s" % WorldSim.format_money(world.money)
			if args[0] == "infinite":
				world.infinite_money = true
				return "Geld unbegrenzt."
			if not args[0].is_valid_float():
				return "Betrag ist keine Zahl: %s" % args[0]
			world.infinite_money = false
			world.set_money(float(args[0]))
			return "Kontostand gesetzt: %s" % WorldSim.format_money(world.money)
		"/freebuild":
			world.freebuild = not world.freebuild
			return "Freebuild %s." % ("an" if world.freebuild else "aus")
		"/clearfactory":
			if plot == null:
				return "Keine Fabrik ausgewählt."
			for f: FactorySim in plot.floors:
				f.clear()
			plot.verticals.clear()
			return "%s geleert (alle Stockwerke)." % plot.name
		"/unlockall":
			world.unlock_all = true
			return "Alles freigeschaltet."
		"/speed":
			if args.is_empty() or not args[0].is_valid_int() or not [1, 2, 4].has(int(args[0])):
				return "Benutzung: /speed <1|2|4>"
			world.speed = int(args[0])
			world.paused = false
			return "Geschwindigkeit %dx." % world.speed
		"/pause":
			world.paused = true
			return "Pausiert."
		"/resume":
			world.paused = false
			return "Läuft weiter."
		"/debugstats":
			world.show_debugstats = not world.show_debugstats
			return "Debug-Stats %s." % ("an" if world.show_debugstats else "aus")
		"/showbottlenecks":
			world.show_bottlenecks = not world.show_bottlenecks
			return "Engpass-Markierung %s." % ("an" if world.show_bottlenecks else "aus")
		"/god":
			world.infinite_money = true
			world.freebuild = true
			world.unlock_all = true
			return "God-Modus: Geld unbegrenzt, Freebuild, alles frei."
		"/demo":
			if plot == null:
				return "Keine Fabrik ausgewählt."
			var which := args[0].to_lower() if not args.is_empty() else "stahl"
			if which == "referenz" or which == "ref":
				return _reference(args)
			plot.current_floor = 0
			var err := ""
			match which:
				"stahl":
					err = DemoLayouts.steel_chain(world, plot)
				"pc":
					err = DemoLayouts.pc_assembly(world, plot)
				"oel", "öl":
					err = DemoLayouts.oil_refinery(world, plot)
				"kette":
					err = DemoLayouts.coupled_chain(world, plot)
				"lager":
					err = DemoLayouts.warehouse(world, plot)
				"stockwerke", "stock":
					err = DemoLayouts.two_floors(world, plot)
				"musterhalle":
					err = DemoLayouts.showroom(world, plot)
				"halle", "deko":
					err = DemoLayouts.furnished_hall(world, plot)
				"baukasten":
					err = DemoLayouts.decor_kit(world, plot)
				"bahn":
					if plot.sim.size.x < 20:
						return "Braucht mindestens ein mittleres Grundstück."
					err = DemoLayouts.train_and_crossings(world, plot)
				_:
					return "Unbekanntes Beispiel. Möglich: stahl, pc, oel, kette, lager, stockwerke, musterhalle, bahn, halle, baukasten, referenz <produkt>"
			return err if not err.is_empty() else "Beispiel gebaut. Mit Tab in den Live-Modus wechseln."
		"/blueprint":
			return _blueprint(args, plot)
		"/unlink":
			var d := plot.sim.dock_at(cursor) if plot != null else null
			if d == null or not d.linked:
				return "Maus über ein gekoppeltes Dock halten."
			world.unlink_dock(plot, d.id)
			return "Kopplung gelöst."
		"/flush":
			if plot == null or not plot.sim.flush_net_at(cursor):
				return "Maus über eine Rohrleitung halten."
			return "Rohrnetz geleert."
		"/sell", "/verkaufen":
			if plot == null or args.is_empty():
				return "Welches Produkt? Im Lager: %s" % ", ".join(world.sellable_pallets(plot).keys()) if plot else "Keine Fabrik."
			var pid := world.reg.find_product(args[0])
			if pid.is_empty():
				return "Produkt unbekannt: %s" % args[0]
			var r: Array = world.sell_pallets(plot, pid, int(args[1]) if args.size() > 1 else -1)
			if int(r[0]) == 0:
				return "Keine freien Paletten %s im Lager." % world.reg.display_name(pid)
			return "%d Paletten %s verkauft: +%s" % [int(r[0]), world.reg.display_name(pid), WorldSim.format_money(float(r[1]))]
		"/preis", "/price":
			var pid := world.reg.find_product(args[0]) if not args.is_empty() else ""
			if pid.is_empty():
				return "Produkt unbekannt."
			return "%s: Preis %.2f $ pro %s, Händler zahlt %.2f $ (Palette: %s)" % [world.reg.display_name(pid), world.reg.price(pid), "Liter" if world.reg.is_liquid(pid) else "Stück", world.reg.trader_price(pid), WorldSim.format_money(world.reg.trader_price(pid) * world.reg.pallet_size(pid))]
		"/addplot":
			var sid := args[0].to_lower() if not args.is_empty() else "mittel"
			if not world.reg.plot_sizes.has(sid):
				return "Grösse unbekannt. Möglich: %s" % ", ".join(world.reg.plot_order)
			var p := world.add_plot(sid)
			return "%s (%s) hinzugefügt." % [p.name, world.reg.plot_sizes[sid]["name"]]
	return "Unbekannter Befehl: %s  (/help zeigt alle)" % cmd


func _reference(args: Array) -> String:
	if args.size() < 2:
		return "Welches Produkt? Möglich: %s" % ", ".join(ChainBuilder.REFERENCE)
	var product: String = args[1].to_lower()
	if not world.reg.products.has(product):
		return "Produkt unbekannt: %s" % product
	var cb := ChainBuilder.new(world)
	var fin := cb.build(product)
	if fin == null:
		return "Kette nicht gebaut: %s" % cb.error
	focus_plot = fin
	return "%s: %d Fabriken mit %d Maschinenarten gebaut und gekoppelt. Mit Tab in den Live-Modus; das Endprodukt verlässt %s am Ausgangs-Dock rechts." % [
		world.reg.display_name(product), cb.plots.size(), cb.machines_for(product).size(), fin.name]


func _spawnbox(args: Array, plot: FactoryPlot, cursor: Vector2i) -> String:
	if args.size() < 1:
		return "Benutzung: /spawnbox <ressource> <rate|infinite>"
	var rate := -1.0
	var infinite := false
	var name_parts := args.duplicate()
	var last: String = args[args.size() - 1]
	if args.size() >= 2 and (last == "infinite" or last.is_valid_float()):
		infinite = last == "infinite"
		rate = float(last) if not infinite else -1.0
		name_parts.pop_back()
	var name := " ".join(name_parts)
	var prod := world.reg.find_product(name)
	if prod.is_empty():
		return "Unbekannte Ressource: %s" % name
	var liquid := world.reg.is_liquid(prod)
	if infinite:
		rate = float(world.reg.bal("spawnbox_infinite_l_per_minute" if liquid else "spawnbox_infinite_per_minute", "", 6000.0 if liquid else 600.0))
	elif rate < 0.0:
		rate = 1200.0 if liquid else 60.0
	if plot == null or not plot.sim.in_bounds(cursor):
		return "Maus über eine freie Zelle einer Fabrik halten."
	if plot.sim.add_spawnbox(cursor, prod, rate) < 0:
		return "Zelle %s ist belegt." % cursor
	if liquid:
		return "Spawnbox %s mit %s L/min bei %s (speist angrenzende Rohrleitungen)." % [world.reg.display_name(prod), rate, cursor]
	return "Spawnbox %s mit %s/min bei %s." % [world.reg.display_name(prod), rate, cursor]


func _blueprint(args: Array, plot: FactoryPlot) -> String:
	var sub: String = args[0].to_lower() if not args.is_empty() else "list"
	var name := " ".join(args.slice(1)).strip_edges()
	match sub:
		"list":
			var names := world.blueprints.names()
			return "Keine Blueprints gespeichert." if names.is_empty() else "Blueprints: " + ", ".join(names)
		"save":
			if plot == null or name.is_empty():
				return "Benutzung: /blueprint save <name>"
			world.blueprints.put(world.capture_blueprint(plot, name))
			return "Blueprint \"%s\" gespeichert (%s)." % [name, WorldSim.format_money(Blueprint.cost(world.reg, world.blueprints.get_layout(name)))]
		"place":
			if not world.blueprints.has(name):
				return "Blueprint unbekannt: %s" % name
			var err: Array[String] = []
			var p := world.place_blueprint(world.blueprints.get_layout(name), err)
			if p == null:
				return err[0]
			return "%s gebaut.%s" % [p.name, (" Hinweis: " + err[0]) if not err.is_empty() else ""]
		"delete":
			return "Blueprint gelöscht." if world.blueprints.remove(name) else "Blueprint unbekannt: %s" % name
	return "Benutzung: /blueprint save|place|list|delete <name>"
