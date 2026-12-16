extends SceneTree
## Integration check of the editor's mouse handling: loads the real main scene,
## clicks a machine down, drags a belt with a turn, right-clicks to demolish.
## Run (needs a window, e.g. under xvfb-run): godot --path . -s res://tests/integration/editor_input_check.gd
## Exits 0 when everything happened, 1 otherwise.

var _fails: Array[String] = []


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var cam: Camera3D = main.get("_rig").camera
	var plot: FactoryPlot = main.get("current_plot")
	var sc := func(c: Vector2i) -> Vector2:
		return cam.unproject_position(Vector3((c.x + 0.5) * 2.0, 0, (c.y + 0.5) * 2.0))
	var start_money: float = main.get("world").money

	main.call("set_tool", "build", "hochofen")
	main.call("_on_hover", sc.call(Vector2i(8, 10)))
	main.call("_on_primary_pressed", sc.call(Vector2i(8, 10)))
	main.set("_dragging", false)
	_check(plot.sim.machine_at(Vector2i(8, 10)) != null, "Hochofen per Klick platziert")
	_check(main.get("world").money < start_money, "Baukosten abgezogen")

	main.call("set_tool", "build", "foerderband")
	main.call("_on_hover", sc.call(Vector2i(2, 15)))
	main.call("_on_primary_pressed", sc.call(Vector2i(2, 15)))
	for c: Vector2i in [Vector2i(3, 15), Vector2i(4, 15), Vector2i(6, 15), Vector2i(6, 17)]:
		main.call("_on_hover", sc.call(c))
		main.call("_on_primary_dragged", sc.call(c))
	main.set("_dragging", false)
	var belts: Dictionary = plot.sim.belts
	_check(belts.size() == 7, "7 Bänder gezogen (ist %d)" % belts.size())
	_check(belts.has(Vector2i(5, 15)) and (belts[Vector2i(5, 15)] as SimBelt).dir == 0, "Band zeigt nach rechts")
	_check(belts.has(Vector2i(6, 15)) and (belts[Vector2i(6, 15)] as SimBelt).dir == 1, "Eckband zeigt nach unten")

	# Pipe drag with a turn, crossing the belt at (4, 15).
	main.call("set_tool", "build", "rohrleitung")
	main.call("_on_hover", sc.call(Vector2i(4, 12)))
	main.call("_on_primary_pressed", sc.call(Vector2i(4, 12)))
	for c: Vector2i in [Vector2i(4, 14), Vector2i(4, 16), Vector2i(2, 16)]:
		main.call("_on_hover", sc.call(c))
		main.call("_on_primary_dragged", sc.call(c))
	main.set("_dragging", false)
	_check(plot.sim.pipes.size() == 7, "7 Rohre gezogen (ist %d)" % plot.sim.pipes.size())
	_check(plot.sim.pipes.has(Vector2i(4, 15)) and plot.sim.belts.has(Vector2i(4, 15)), "Rohr läuft über das Band")
	_check(plot.sim.nets.size() == 1, "Gezogene Rohre bilden ein Netz")

	main.call("set_tool", "select", "")
	main.call("_on_hover", sc.call(Vector2i(4, 13)))
	main.call("_on_primary_pressed", sc.call(Vector2i(4, 13)))
	main.set("_dragging", false)
	_check(main.get("selection").get("kind", "") == "pipe", "Klick auf Rohr wählt das Rohrnetz")

	main.call("_on_hover", sc.call(Vector2i(9, 11)))
	main.call("_on_secondary_clicked", sc.call(Vector2i(9, 11)))
	_check(plot.sim.machine_at(Vector2i(8, 10)) == null, "Rechtsklick reisst ab")

	for f in _fails:
		print("FAIL " + f)
	print("editor_input_check: %s" % ("OK" if _fails.is_empty() else "%d Fehler" % _fails.size()))
	quit(0 if _fails.is_empty() else 1)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
