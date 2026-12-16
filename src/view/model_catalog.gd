class_name ModelCatalog
extends RefCounted
## Real 3D models (.glb/.gltf) for the factory, looked up by key in
## assets/models/catalog.json. Keys: "machine:<id>" for one machine,
## "sector:<sector>" for every machine of a sector without its own model,
## and "<buildable id>" for logistics, docks, racks and forklifts
## (e.g. "gabelstapler", "palettenregal", "dock_eingang").
##
## An entry: {"file": "res://assets/models/...glb", "yaw": degrees,
## "fit": "footprint" (default: scale evenly until it fills the
## footprint), "stretch" (fill width and depth exactly) or "none" (keep
## "scale"), "fill": 0.92, "scale": 1.0, "height": optional metres,
## "tiers": [file I, file II, file III] (optional, replaces "file" per tier)}.
## Without an entry or file the caller builds its placeholder shapes, so a
## model can be dropped in at any time without code changes.

const DEFAULT_PATH := "res://assets/models/catalog.json"

static var catalog_path := DEFAULT_PATH
static var _entries: Dictionary = {}
static var _loaded_from := ""
static var _scenes: Dictionary = {}   ## file -> PackedScene (null if unreadable)


## Reloads the catalog (call after changing [member catalog_path]).
static func load_catalog() -> void:
	_entries = {}
	_scenes.clear()
	_loaded_from = catalog_path
	if not FileAccess.file_exists(catalog_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(catalog_path))
	if parsed is Dictionary:
		_entries = (parsed as Dictionary).get("models", {})


static func entry(key: String) -> Dictionary:
	if _loaded_from != catalog_path:
		load_catalog()
	return _entries.get(key, {})


## True if [param key] has a model file that can be loaded.
static func has_model(key: String, tier: int = 0) -> bool:
	return not _file_for(entry(key), tier).is_empty()


## A node with the model for [param key], centred on the footprint
## ([param size_m] = width, depth in metres), standing on y = 0, or null.
static func instance(key: String, size_m: Vector2, tier: int = 0) -> Node3D:
	var e := entry(key)
	var file := _file_for(e, tier)
	if file.is_empty():
		return null
	var model := _instantiate(file)
	if model == null:
		return null
	var holder := Node3D.new()
	holder.name = "Model"
	var pivot := Node3D.new()
	pivot.rotation_degrees.y = float(e.get("yaw", 0.0))
	pivot.add_child(model)
	holder.add_child(pivot)
	var box := _aabb(pivot, Transform3D.IDENTITY)
	if box.size.x <= 0.0001 or box.size.z <= 0.0001:
		return holder
	var fit := String(e.get("fit", "footprint"))
	var fill := float(e.get("fill", 0.92))
	var s := Vector3.ONE * float(e.get("scale", 1.0))
	match fit:
		"stretch":
			s = Vector3(size_m.x * fill / box.size.x, 1.0, size_m.y * fill / box.size.z)
			s.y = (s.x + s.z) * 0.5
		"none":
			pass
		_:
			var k := minf(size_m.x * fill / box.size.x, size_m.y * fill / box.size.z)
			s = Vector3.ONE * k
	if e.has("height") and box.size.y > 0.0001:
		s.y = float(e["height"]) / box.size.y
	holder.scale = s
	# Centre on the footprint, base on the floor.
	var c := box.get_center()
	pivot.position = Vector3(-c.x, -box.position.y, -c.z)
	return holder


static func _file_for(e: Dictionary, tier: int) -> String:
	if e.is_empty():
		return ""
	var file := String(e.get("file", ""))
	var tiers: Array = e.get("tiers", [])
	if not tiers.is_empty():
		file = String(tiers[clampi(tier, 0, tiers.size() - 1)])
	if file.is_empty():
		return ""
	if ResourceLoader.exists(file) or FileAccess.file_exists(file):
		return file
	return ""


## Imported scenes load as PackedScene; a .glb that Godot has not imported
## yet (just dropped into the folder, or under user://) is read directly.
static func _instantiate(file: String) -> Node3D:
	if not _scenes.has(file):
		var res: Variant = null
		if ResourceLoader.exists(file):
			res = ResourceLoader.load(file)
		if not res is PackedScene:
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_file(ProjectSettings.globalize_path(file), state) != OK:
				_scenes[file] = null
				return null
			var node := doc.generate_scene(state)
			var packed := PackedScene.new()
			packed.pack(node)
			node.free()
			res = packed
		_scenes[file] = res
	var r: Variant = _scenes[file]
	if r is PackedScene:
		return (r as PackedScene).instantiate() as Node3D
	return null


## Bounding box of all meshes below [param n], in the space of the node
## that called first.
static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for ch in n.get_children():
		var b := _aabb(ch, t)
		if b.size == Vector3.ZERO and not (ch is MeshInstance3D):
			if b.position == Vector3.ZERO:
				continue
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out
