extends TestBase
## Step 6e: every machine has a power value (concept: "Anschluss auf
## Gebäude-Ebene, Verbrauch auf Maschinen-Ebene"); in the test area every
## factory is connected, so power only shows, it never stops a machine.


func test_power_comes_from_data_and_grows_with_tier() -> void:
	var reg := real_registry()
	for id in reg.machine_order:
		check(reg.machine_power_kw(id, 0) > 0.0, "%s hat einen Stromwert" % id)
	var k0 := reg.machine_power_kw("hochofen", 0)
	check(reg.machine_power_kw("hochofen", 2) > k0, "Stufe III braucht mehr Strom als Stufe I")


func test_factory_sums_installed_and_working_power() -> void:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	var p := w.add_plot("mittel")
	check(DemoLayouts.steel_chain(w, p).is_empty(), "Stahl-Demo gebaut")
	var pw := p.sim.power_kw()
	check(pw.x > 0.0 and pw.y == 0.0, "Im Edit-Modus: installiert > 0, keiner arbeitet")
	p.edit_mode = false
	for i in int(60.0 / 0.05):
		w.advance(0.05)
	pw = p.sim.power_kw()
	check(pw.y > 0.0 and pw.y <= pw.x, "Live: arbeitende Maschinen ziehen Strom (%.0f von %.0f kW)" % [pw.y, pw.x])
