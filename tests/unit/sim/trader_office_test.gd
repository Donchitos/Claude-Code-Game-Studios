extends TestBase
## The last Phase-0 pieces: the trader as emergency exit for a full warehouse
## (fixed prices, 80 %) and the cosmetic office floor.


func _world() -> WorldSim:
	var w := WorldSim.new(real_registry())
	w.freebuild = true
	return w


func test_prices_are_fixed_and_grow_along_the_chain() -> void:
	var reg := real_registry()
	var ore := reg.price("eisenerz")
	var iron := reg.price("eisen")
	check(ore > 0.0, "Rohstoff hat einen Preis")
	check(iron > ore, "Verarbeitet ist mehr wert als das Erz (%.2f > %.2f)" % [iron, ore])
	check(reg.price("eisen") == iron, "Preis ist fest")
	check_near(reg.trader_price("eisen"), iron * 0.8, 0.001, "Händler zahlt 80 %")
	for pid: String in reg.products:
		check(reg.price(pid) > 0.0, "Jedes Produkt hat einen Preis: " + pid)
	for pid: String in ["pc", "auto", "smartphone", "flugzeug"]:
		check(reg.price(pid) > reg.price("eisen"), "Endprodukt teurer als Eisen: " + pid)


func test_selling_takes_free_pallets_from_the_racks_and_pays() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	check(p.sim.place("palettenregal", Vector2i(4, 4), 0) >= 0, "Regal gebaut")
	var r: SimRack = p.sim.racks.values()[0]
	r.items.append({"p": "eisen", "n": 40})
	r.items.append({"p": "eisen", "n": 40})
	r.items.append({"p": "eisen", "n": 40, "res": true})
	r.items.append({"p": "kohle", "n": 50})
	var stock := w.sellable_pallets(p)
	check(int(stock.get("eisen", 0)) == 2, "Reservierte Palette zählt nicht")
	var before := w.money
	var res: Array = w.sell_pallets(p, "eisen", 1)
	check(int(res[0]) == 1, "Eine Palette verkauft")
	check_near(w.money - before, w.reg.trader_price("eisen") * 40.0, 0.01, "Geld = Stück × Händlerpreis")
	res = w.sell_pallets(p, "eisen")
	check(int(res[0]) == 1, "Alle übrigen freien verkauft")
	check(r.items.size() == 2, "Reservierte Palette und Kohle bleiben")
	check(int(w.sell_pallets(p, "eisen")[0]) == 0, "Nichts mehr da")


func test_office_floor_is_furnished_decor_only_and_stays_on_top() -> void:
	var w := _world()
	var p := w.add_plot("mittel")
	check(w.add_floor(p, true).is_empty(), "Büro-Stockwerk gebaut")
	var off := p.floors[1]
	check(off.office, "Als Büro markiert")
	check(off.decor.size() >= 8, "Eingerichtet (%d Teile)" % off.decor.size())
	check(not off.placement_error("hochofen", Vector2i(8, 8), 0).is_empty(), "Keine Maschinen im Büro")
	check(off.placement_error("deko_pflanze", Vector2i(8, 8), 0).is_empty(), "Deko geht")
	check(not w.add_floor(p).is_empty(), "Über dem Büro kein weiteres Stockwerk")
	check(not p.vertical_error("vertikalband", Vector2i(8, 8), 0).is_empty(), "Keine Förderung ins Büro")
	var bp := Blueprint.capture(p, "b")
	var q := w.add_plot("mittel")
	check(Blueprint.build_into(q, bp).is_empty(), "Blueprint mit Büro gebaut")
	check(q.floors.size() == 2 and q.floors[1].office and q.floors[1].decor.size() == off.decor.size(), "Kopie hat das eingerichtete Büro")
	check(w.remove_top_floor(p).is_empty(), "Büro samt Einrichtung abreissen")
	check(p.floors.size() == 1, "Wieder nur EG")
