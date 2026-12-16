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
