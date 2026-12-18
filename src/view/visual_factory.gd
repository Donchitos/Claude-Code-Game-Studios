class_name VisualFactory
extends RefCounted
## Builds placeholder 3D shapes from the "visual" lists in the data files, and
## the shared materials. A model listed in assets/models/catalog.json (ModelCatalog)
## replaces them wherever one exists.

const CELL := 2.0

static var _mat_cache: Dictionary = {}


static func material(color: Color, transparent: bool = false, unshaded: bool = false) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), transparent, unshaded]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	m.metallic = 0.15
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cache[key] = m
	return m


## A node with all shapes of [param visual] (positions relative to the
## footprint centre, rotation 0).
static func build_shapes(visual: Array) -> Node3D:
	var root := Node3D.new()
	for v: Dictionary in visual:
		var mi := MeshInstance3D.new()
		var sz: Array = v.get("size", [1, 1, 1])
		match String(v.get("shape", "box")):
			"cylinder":
				var c := CylinderMesh.new()
				c.top_radius = float(sz[0]) * 0.5
				c.bottom_radius = float(sz[0]) * 0.5
				c.height = float(sz[1])
				c.radial_segments = 20
				mi.mesh = c
			_:
				var b := BoxMesh.new()
				b.size = Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
				mi.mesh = b
		var pos: Array = v.get("pos", [0, 0, 0])
		mi.position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		if v.has("rot"):
			var r: Array = v["rot"]
			mi.rotation_degrees = Vector3(float(r[0]), float(r[1]), float(r[2]))
		mi.material_override = material(Color(String(v.get("color", "#777777"))))
		root.add_child(mi)
	return root


## Machine model: a catalog model ("machine:<id>", then "sector:<sector>"),
## else its own "visual" list if the data has one, otherwise the
## sector template from factory_visuals.json scaled to the footprint. Parts
## with "min_tier" appear from that tier on. Built for rotation 0.
static func build_machine(reg: DataRegistry, def_id: String, tier: int) -> Node3D:
	var def: Dictionary = reg.machines[def_id]
	var fp0 := reg.footprint(def_id, 0)
	var area := Vector2(fp0.x * CELL, fp0.y * CELL)
	for key: String in ["machine:" + def_id, "sector:" + String(def.get("sector", ""))]:
		var model := ModelCatalog.instance(key, area, tier)
		if model != null:
			return model
	if def.has("visual"):
		return build_shapes(def["visual"])
	var sector: String = def.get("sector", "metall")
	var templates: Dictionary = reg.visuals.get("templates", {})
	var palette: Dictionary = reg.visuals.get("palette", {}).get(sector, {})
	var parts: Array = templates.get(sector, templates.get("metall", []))
	var fp := reg.footprint(def_id, 0)
	var w := fp.x * CELL
	var d := fp.y * CELL
	var accent := "#cccccc"
	var outs: Dictionary = def["recipe"]["outputs"]
	if not outs.is_empty():
		accent = String(reg.products.get(outs.keys()[0], {}).get("color", accent))
	var visual: Array = []
	for part: Dictionary in parts:
		if int(part.get("min_tier", 0)) > tier:
			continue
		var sz: Array = part["size"]
		var pos: Array = part["pos"]
		var col := String(part.get("color", "base"))
		col = accent if col == "accent" else String(palette.get(col, col))
		var size: Array
		if part.get("shape", "box") == "cylinder":
			var dia := float(sz[0]) * minf(w, d)
			size = [dia, float(sz[1]), dia]
		else:
			size = [float(sz[0]) * w, float(sz[1]), float(sz[2]) * d]
		visual.append({"shape": part.get("shape", "box"), "size": size,
			"pos": [float(pos[0]) * w, float(pos[1]), float(pos[2]) * d], "color": col})
	return build_shapes(visual)


## Flat arrow (chevron) pointing along grid direction [param dir].
static func arrow(dir: int, color: Color, length: float = 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(length * 0.8, length, 0.04)
	mi.mesh = p
	mi.material_override = material(color, false, true)
	var d: Vector2i = FactorySim.DIRS[dir]
	var yaw := atan2(-float(d.x), -float(d.y))
	mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0)
	return mi


static func yaw_for_rotation(rotation: int) -> float:
	return -float(rotation) * PI / 2.0
