extends TestBase
## Step 6c: central notification list and generated sounds.


func _world() -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	return w


func _run(w: WorldSim, seconds: float) -> void:
	for i in int(seconds / 0.05):
		w.advance(0.05)


func test_blocked_machine_is_a_production_stop_listed_first() -> void:
	# Ore and coal into a blast furnace whose output goes nowhere -> stop.
	# A forklift without a trip -> warning.
	var w := _world()
	var p := w.add_plot("mittel")
	p.sim.add_spawnbox(Vector2i(2, 3), "eisenerz", 120.0)
	p.sim.add_spawnbox(Vector2i(2, 4), "kohle", 120.0)
	w.build(p, "foerderband", Vector2i(3, 3), 0)
	w.build(p, "foerderband", Vector2i(3, 4), 0)
	w.build(p, "hochofen", Vector2i(4, 3), 0)
	for x in range(1, 6):
		w.build(p, "staplerweg", Vector2i(x, 10), 0)
	w.build(p, "stapler", Vector2i(2, 10), 0)
	var probs := Problems.new()
	check(probs.scan(w, 0.0).is_empty(), "Edit-Modus: keine Meldungen")
	p.edit_mode = false
	_run(w, 90.0)
	var fresh := probs.scan(w, 1.0)
	check(not probs.items.is_empty(), "Es gibt Meldungen")
	check(String(probs.items[0]["kind"]) == "stopp" and int(probs.items[0]["cell"].x) == 4, "Hochofen steht ganz oben (%s)" % [probs.items[0] if not probs.items.is_empty() else ""])
	var kinds := {}
	for e: Dictionary in probs.items:
		kinds[e["kind"]] = true
	check(kinds.has("warnung"), "Stapler ohne Auftrag ist eine Warnung")
	check(fresh.size() == probs.items.size(), "Beim ersten Mal sind alle neu")
	check(probs.scan(w, 2.0).is_empty(), "Beim zweiten Scan ist nichts neu")
	for i in range(1, probs.items.size()):
		check(int(probs.items[i - 1]["sev"]) >= int(probs.items[i]["sev"]), "Nach Schwere sortiert")


func test_effect_sounds_are_built_from_the_data() -> void:
	var def := {"wave": "sine", "notes": [440, 880], "dur": 0.2, "vol": 0.5, "decay": 5}
	var s := SoundBoard.synth_effect(def, 8000)
	check(s.size() == 1600, "Länge = Dauer × Rate")
	var peak := 0.0
	for v in s:
		peak = maxf(peak, absf(v))
	check(peak > 0.2 and peak <= 0.5 + 0.0001, "Lautstärke aus den Daten (%.2f)" % peak)
	check(absf(s[s.size() - 1]) < 0.01, "Kein Knacken am Ende")
	var wav := SoundBoard.to_wav(s, 8000, false)
	check(wav.data.size() == 3200 and wav.mix_rate == 8000, "16-Bit-WAV")


func test_settings_keep_muted_alarms() -> void:
	var st := GameSettings.new("")
	check(st.alarm_on("stopp"), "Alarme an zu Beginn")
	st.muted_alarms["engpass"] = true
	check(not st.alarm_on("engpass") and st.alarm_on("stopp"), "Einzeln stummschaltbar")
