extends TestBase
## Sound and music: every file the data names exists, every machine has a
## sound profile, and the factory ambience hears working machines near the
## camera only.


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(SoundBoard.DATA_PATH))


func _exists(d: Dictionary, rel: String) -> bool:
	return ResourceLoader.exists(String(d.get("root", "")) + rel)


func test_every_sound_file_named_in_the_data_exists() -> void:
	var d := _data()
	for ev: String in d["effects"]:
		var files: Array = d["effects"][ev]["files"]
		check(not files.is_empty(), "Effekt %s hat Dateien" % ev)
		for f: String in files:
			check(_exists(d, f), "Datei für %s: %s" % [ev, f])
		check(String(d["effects"][ev].get("bus", "")) in d["buses"], "Bus von %s ist bekannt" % ev)
	for pr: String in d["profiles"]:
		check(_exists(d, String(d["profiles"][pr]["loop"])), "Dauerklang von Profil %s" % pr)
		var cyc := String(d["profiles"][pr].get("cycle", ""))
		check(cyc.is_empty() or d["effects"].has(cyc), "Arbeitsgang-Klang von %s ist ein Effekt" % pr)
	for t: String in d["music"]["tracks"]:
		check(_exists(d, t), "Musikstück " + t)


func test_loops_are_ogg_streams_with_length() -> void:
	var d := _data()
	var s: AudioStream = load(String(d["root"]) + String(d["ambience"]["hall"]["loop"]))
	check(s is AudioStreamOggVorbis, "Ogg-Datei")
	check(s.get_length() > 4.0, "Hallenklang ist ein längerer Loop (%.1f s)" % s.get_length())


func test_every_machine_has_a_known_sound_profile() -> void:
	var d := _data()
	var reg := real_registry()
	for id: String in reg.machines:
		var prof := FactoryAmbience.profile_for(id, String(reg.machines[id].get("sector", "")), d)
		check(d["profiles"].has(prof), "Profil für %s (%s)" % [id, prof])
	for id: String in d["machine_profile"]["machines"]:
		check(reg.machines.has(id), "Ausnahme nennt eine echte Maschine: " + id)


func test_belts_and_pipes_get_their_own_build_sound() -> void:
	var main_script: GDScript = load("res://src/main.gd")
	check(main_script.build_sound("belt") == "band_legen", "Band")
	check(main_script.build_sound("pipe") == "rohr_legen", "Rohr")
	check(main_script.build_sound("") == "bauen", "Maschine")


func test_ambience_hears_working_machines_near_the_camera() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var p := w.add_plot("mittel")
	check(DemoLayouts.steel_chain(w, p).is_empty(), "Stahlkette gebaut")
	p.edit_mode = false
	for i in 400:
		w.advance(0.05)
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	var st := GameSettings.new("")
	var board := SoundBoard.new()
	root.add_child(board)
	board.setup(st)
	var rig := CameraRig.new()
	root.add_child(rig)
	var amb := FactoryAmbience.new()
	root.add_child(amb)
	amb.setup(w, rig, board)
	rig.focus(Vector3((p.origin.x + 8) * VisualFactory.CELL, 0, (p.origin.y + 8) * VisualFactory.CELL), 40.0)
	amb.scan(0.25)
	check(not amb.heard_machines.is_empty(), "Laufende Maschinen in der Nähe klingen")
	check(amb.heard_machines.size() <= int(_data()["ambience"]["voices"]), "Höchstens so viele Stimmen wie eingestellt")
	rig.focus(Vector3(-5000, 0, -5000), 40.0)
	amb.scan(0.25)
	check(amb.heard_machines.is_empty(), "Weit weg klingt nichts")
	p.edit_mode = true
	rig.focus(Vector3((p.origin.x + 8) * VisualFactory.CELL, 0, (p.origin.y + 8) * VisualFactory.CELL), 40.0)
	amb.scan(0.25)
	check(amb.heard_machines.is_empty(), "Im Edit-Modus steht die Fabrik still")
	amb.free()
	rig.free()
	board.free()


func test_settings_keep_all_volumes() -> void:
	var path := "user://test_settings_sound.json"
	var a := GameSettings.new(path)
	a.master = 0.4
	a.ambience = 0.25
	a.ui = 0.1
	a.save()
	var b := GameSettings.new(path)
	check_near(b.master, 0.4, 0.001, "Gesamt")
	check_near(b.ambience, 0.25, 0.001, "Fabrik")
	check_near(b.ui, 0.1, 0.001, "Klicks")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
