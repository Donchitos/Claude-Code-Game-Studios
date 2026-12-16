class_name VisualFactory
extends RefCounted
## Builds placeholder 3D shapes from the "visual" lists in the data files, and
## the shared materials. Real .glb models replace these later per machine.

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
