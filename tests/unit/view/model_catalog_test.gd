extends TestBase
## Real models from assets/models/catalog.json replace the placeholder
## shapes without code changes; missing files fall back to the shapes.

const DIR := "user://model_catalog_test"


## Writes a 1 x 3 x 2 m box as a .glb and a catalog that uses it for the
## metal sector and the forklift.
func _setup() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 3.0, 2.0)
	mi.mesh = bm
	mi.position = Vector3(5.0, 1.5, -3.0)   # off-centre on purpose
	root.add_child(mi)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_scene(root, state)
	doc.write_to_filesystem(state, DIR + "/box.glb")
	root.free()
	var cat := {"models": {
		"sector:metall": {"file": DIR + "/box.glb"},
		"stapler": {"file": DIR + "/box.glb", "fit": "none", "scale": 1.0},
		"sector:chemie": {"file": DIR + "/fehlt.glb"},
		"fest": {"file": DIR + "/box.glb", "fit": "none", "anchor": "origin"},
	}}
	var f := FileAccess.open(DIR + "/catalog.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(cat))
	f.close()
	ModelCatalog.catalog_path = DIR + "/catalog.json"
	ModelCatalog.load_catalog()


func _teardown() -> void:
	ModelCatalog.catalog_path = ModelCatalog.DEFAULT_PATH
	ModelCatalog.load_catalog()


func test_sector_model_fills_the_footprint_and_stands_on_the_floor() -> void:
	_setup()
	var reg := real_registry()
	var node := VisualFactory.build_machine(reg, "hochofen", 0)   # metal, 2x2 cells = 4 x 4 m
	check(node.name == "Model", "Modell statt Platzhalter")
	var box := ModelCatalog._aabb(node, Transform3D.IDENTITY)
	check_near(box.size.z, 4.0 * 0.92, 0.05, "Tiefe füllt die Grundfläche (%.2f m)" % box.size.z)
	check_near(box.size.x, 2.0 * 0.92, 0.05, "Seitenverhältnis bleibt (%.2f m)" % box.size.x)
	check_near(box.position.y, 0.0, 0.01, "Steht auf dem Boden")
	check_near(box.get_center().x, 0.0, 0.01, "Mittig")
	node.free()
	_teardown()


func test_missing_file_or_entry_falls_back_to_shapes() -> void:
	_setup()
	var reg := real_registry()
	var a := VisualFactory.build_machine(reg, "raffinerie_kraftstoff", 0)   # chemie: file missing
	check(a.name != "Model", "Fehlende Datei: Platzhalter")
	var b := VisualFactory.build_machine(reg, "spinnerei", 0)               # no entry
	check(b.name != "Model", "Kein Eintrag: Platzhalter")
	check(ModelCatalog.has_model("stapler") and not ModelCatalog.has_model("sector:chemie"), "has_model")
	a.free()
	b.free()
	_teardown()


func test_shipped_catalog_is_valid_json() -> void:
	ModelCatalog.catalog_path = ModelCatalog.DEFAULT_PATH
	ModelCatalog.load_catalog()
	check(not ModelCatalog.entry("stapler").is_empty(), "Katalog im Projekt hat einen Stapler-Eintrag")


func test_anchor_origin_keeps_the_model_where_it_was_built() -> void:
	_setup()
	var node := ModelCatalog.instance("fest", Vector2(2.0, 2.0))
	var box := ModelCatalog._aabb(node, Transform3D.IDENTITY)
	check_near(box.get_center().x, 5.0, 0.01, "x bleibt (%.2f)" % box.get_center().x)
	check_near(box.get_center().z, -3.0, 0.01, "z bleibt (%.2f)" % box.get_center().z)
	node.free()
	_teardown()


func test_every_machine_and_part_has_a_shipped_model() -> void:
	ModelCatalog.catalog_path = ModelCatalog.DEFAULT_PATH
	ModelCatalog.load_catalog()
	var reg := real_registry()
	var missing: Array[String] = []
	for id: String in reg.machines:
		if not ModelCatalog.has_model("machine:" + id):
			missing.append(id)
	for id: String in ["foerderband", "bandkreuzung", "palettierer", "entpacker", "fluessig_palettierer",
			"fluessig_entpacker", "staplerweg", "palettenregal", "stapler", "vertikalband", "lastenaufzug",
			"steigleitung", "dock_eingang", "dock_ausgang", "dock_zug_eingang", "dock_zug_ausgang"]:
		if not ModelCatalog.has_model(id):
			missing.append(id)
	check(missing.is_empty(), "Ohne Modell: %s" % ", ".join(missing))


func test_every_product_vehicle_and_hall_part_has_a_shipped_model() -> void:
	ModelCatalog.catalog_path = ModelCatalog.DEFAULT_PATH
	ModelCatalog.load_catalog()
	var reg := real_registry()
	var missing: Array[String] = []
	for id: String in reg.products:
		if not ModelCatalog.has_model("produkt:" + id):
			missing.append(id)
	for key: String in ["palette", "fahrzeug:sattelzug", "zug:container", "zug:kessel", "zug:schuettgut",
			"halle:wand", "halle:wand_tor", "halle:wand_fenster", "halle:stuetze", "halle:dachbinder",
			"halle:haengelampe"]:
		if not ModelCatalog.has_model(key):
			missing.append(key)
	check(missing.is_empty(), "Ohne Modell: %s" % ", ".join(missing))


func test_mesh_gives_one_mesh_at_the_models_origin() -> void:
	_setup()   # earlier tests switch to the shipped catalog
	var m := ModelCatalog.mesh("fest")
	check(m.size() == 2 and m[0] is Mesh, "fest hat ein Mesh")
	var xf: Transform3D = m[1]
	check(xf.origin.distance_to(Vector3(5.0, 1.5, -3.0)) < 0.01, "Mesh bleibt, wo es gebaut wurde: %s" % xf.origin)
	check(ModelCatalog.mesh("sector:chemie").is_empty(), "fehlende Datei: kein Mesh")


func test_instancer_draws_models_and_falls_back_to_boxes() -> void:
	_setup()
	var inst := MeshInstancer.new()
	inst._ready()
	inst.begin()
	inst.add("fest", Transform3D(Basis(), Vector3(1, 0, 0)))
	inst.add("fest", Transform3D(Basis(), Vector3(2, 0, 0)))
	inst.add("gibt_es_nicht", Transform3D(), Color.RED)
	inst.commit()
	check(inst.count("fest") == 2, "zwei Kopien des Modells")
	check(inst.count() == 3, "dazu eine Ersatz-Kiste")
	inst.begin()
	inst.commit()
	check(inst.count() == 0, "nach begin() wieder leer")
	inst.free()
