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

	# Forklift track drag with a turn, then a forklift on it.
	main.call("set_tool", "build", "staplerweg")
	main.call("_on_hover", sc.call(Vector2i(10, 2)))
	main.call("_on_primary_pressed", sc.call(Vector2i(10, 2)))
	for c: Vector2i in [Vector2i(14, 2), Vector2i(14, 5)]:
		main.call("_on_hover", sc.call(c))
		main.call("_on_primary_dragged", sc.call(c))
	main.set("_dragging", false)
	_check(plot.sim.tracks.size() == 8, "8 Strecken gezogen (ist %d)" % plot.sim.tracks.size())
	main.call("set_tool", "build", "stapler")
	main.call("_on_hover", sc.call(Vector2i(12, 2)))
	main.call("_on_primary_pressed", sc.call(Vector2i(12, 2)))
	main.set("_dragging", false)
	_check(plot.sim.warehouse.forklifts.size() == 1, "Stapler auf die Strecke gestellt")
	main.call("set_tool", "build", "palettenregal")
	main.set("rotation_idx", 0)
	main.call("_on_hover", sc.call(Vector2i(12, 3)))
	main.call("_on_primary_pressed", sc.call(Vector2i(12, 3)))
	main.set("_dragging", false)
	_check(plot.sim.racks.size() == 1, "Regal neben die Strecke gestellt: " + plot.sim.placement_error("palettenregal", Vector2i(12, 3), 0))

	# Select the forklift and set "Bringen zu: Regale" in its info panel.
	main.call("set_tool", "select", "")
	main.call("_on_hover", sc.call(Vector2i(12, 2)))
	main.call("_on_primary_pressed", sc.call(Vector2i(12, 2)))
	main.set("_dragging", false)
	_check(main.get("selection").get("kind", "") == "forklift", "Klick auf Stapler wählt ihn")
	var hud: Node = main.get("_hud")
	hud.call("refresh")
	var pickers: Array[OptionButton] = []
	for c in (hud.get("_info_extra") as Node).get_children():
		if c is OptionButton and not c.is_queued_for_deletion():
			pickers.append(c)
	_check(pickers.size() == 2, "Stapler-Infofeld hat Abholen bei / Bringen zu (%d)" % pickers.size())
	if pickers.size() == 2:
		var dst := pickers[1]
		for i in dst.item_count:
			if String(dst.get_item_metadata(i)) == ForkliftSystem.RACKS:
				dst.select(i)
				dst.item_selected.emit(i)
		_check(plot.sim.warehouse.forklifts[0].dst_key == ForkliftSystem.RACKS, "Ziel Regale eingestellt")

	main.call("set_tool", "select", "")
	main.call("_on_hover", sc.call(Vector2i(4, 13)))
	main.call("_on_primary_pressed", sc.call(Vector2i(4, 13)))
	main.set("_dragging", false)
	_check(main.get("selection").get("kind", "") == "pipe", "Klick auf Rohr wählt das Rohrnetz")

	# Floors: "+ Stockwerk" in the floor panel, build a vertical belt from
	# EG, then click on OG 1 (the click plane rises with the floor).
	var hud2: Node = main.get("_hud")
	hud2.emit_signal("floor_add_requested", false)
	_check(plot.floors.size() == 2 and plot.current_floor == 1, "+ Stockwerk baut OG 1 und zeigt es")
	main.call("_on_action", "floor_down")
	_check(plot.current_floor == 0, "Bild ab: zurück ins EG")
	main.call("set_tool", "build", "vertikalband")
	main.call("_on_hover", sc.call(Vector2i(16, 8)))
	main.call("_on_primary_pressed", sc.call(Vector2i(16, 8)))
	main.set("_dragging", false)
	_check(plot.verticals.size() == 1, "Vertikal-Förderband gebaut")
	main.call("_on_action", "floor_up")
	main.call("set_tool", "build", "foerderband")
	var og := func(c: Vector2i) -> Vector2:
		return cam.unproject_position(Vector3((plot.origin.x + c.x + 0.5) * 2.0, PlotView.floor_height(plot.ground().reg), (plot.origin.y + c.y + 0.5) * 2.0))
	main.call("_on_hover", og.call(Vector2i(17, 8)))
	main.call("_on_primary_pressed", og.call(Vector2i(17, 8)))
	main.set("_dragging", false)
	_check(plot.floors[1].belts.has(Vector2i(17, 8)), "Klick im OG 1 baut auf dem OG 1")
	_check(not plot.floors[0].belts.has(Vector2i(17, 8)), "und nicht im EG")
	main.call("_on_action", "floor_down")
	main.call("set_tool", "select", "")

	main.call("_on_hover", sc.call(Vector2i(9, 11)))
	main.call("_on_secondary_clicked", sc.call(Vector2i(9, 11)))
	_check(plot.sim.machine_at(Vector2i(8, 10)) == null, "Rechtsklick reisst ab")

	# Save button, change something, load button: the change is undone.
	var path := "user://_editor_input_check_save.json"
	main.set("save_path", path)
	var tracks_before := plot.ground().tracks.size()
	hud2.emit_signal("save_requested")
	_check(FileAccess.file_exists(path), "Speichern-Knopf schreibt den Spielstand")
	main.get("world").demolish(plot, Vector2i(10, 2))
	_check(plot.ground().tracks.size() == tracks_before - 1, "Strecke abgerissen")
	hud2.emit_signal("load_requested")
	var loaded: FactoryPlot = main.get("current_plot")
	_check(loaded != plot and loaded.floors.size() == 2, "Laden-Knopf baut die Fabrik mit beiden Stockwerken neu")
	_check(tracks_before > 0 and loaded.ground().tracks.size() == tracks_before, "Abgerissene Strecke ist nach dem Laden wieder da")
	var views: Dictionary = main.get("_views")
	_check(views.size() == 1 and (views[loaded.id] as Array).size() == 2, "Ansicht neu: 1 Fabrik, 2 Stockwerke")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	for f in _fails:
		print("FAIL " + f)
	print("editor_input_check: %s" % ("OK" if _fails.is_empty() else "%d Fehler" % _fails.size()))
	quit(0 if _fails.is_empty() else 1)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
