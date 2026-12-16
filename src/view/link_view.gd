class_name LinkView
extends Node3D
## Draws dock couplings between plots as a raised arc of markers, with the
## goods on their way moving along it. Read-only on the world.

const CELL := VisualFactory.CELL
const ARC_SEGMENTS := 24
const ARC_HEIGHT := 6.0
const COLOR_LINK := Color("#4fc3c9")

var world: WorldSim
var _arcs: Node3D
var _goods: MultiMeshInstance3D
var _colors: Dictionary = {}
var _travel := 8.0


func setup(w: WorldSim) -> void:
	world = w
	_travel = float(w.reg.bal("dock_link", "travel_s", 8.0))
	for id: String in w.reg.products:
		_colors[id] = Color(String(w.reg.products[id].get("color", "#cccccc")))
	_arcs = Node3D.new()
	add_child(_arcs)
	_goods = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(0.8, 0.6, 0.8)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	box.material = mat
	mm.mesh = box
	_goods.multimesh = mm
	add_child(_goods)
	w.links_changed.connect(rebuild)
	w.plots_changed.connect(rebuild)
	rebuild()


func _dock_pos(l: Dictionary, side: String) -> Variant:
	var p := world.plot_by_id(int(l[side][0]))
	var d := world.link_dock(l, side)
	if p == null or d == null:
		return null
	var c := p.origin + d.cell
	return Vector3((c.x + 0.5) * CELL, 1.0, (c.y + 0.5) * CELL)


## Point on the arc from [param a] to [param b] at [param t] in 0..1.
static func arc_point(a: Vector3, b: Vector3, t: float) -> Vector3:
	var p := a.lerp(b, t)
	p.y += sin(t * PI) * (ARC_HEIGHT + a.distance_to(b) * 0.08)
	return p


func rebuild() -> void:
	for c in _arcs.get_children():
		c.queue_free()
	var dot := SphereMesh.new()
	dot.radius = 0.18
	dot.height = 0.36
	var mat := VisualFactory.material(COLOR_LINK, false, true)
	for l: Dictionary in world.links:
		var a: Variant = _dock_pos(l, "from")
		var b: Variant = _dock_pos(l, "to")
		if a == null or b == null:
			continue
		for i in ARC_SEGMENTS + 1:
			var mi := MeshInstance3D.new()
			mi.mesh = dot
			mi.material_override = mat
			mi.position = arc_point(a, b, float(i) / ARC_SEGMENTS)
			_arcs.add_child(mi)


func _process(_delta: float) -> void:
	var n := 0
	for l: Dictionary in world.links:
		var inn := world.link_dock(l, "to")
		if inn != null:
			n += inn.inbox.size()
	var mm := _goods.multimesh
	if mm.instance_count < n:
		mm.instance_count = n + 16
	var i := 0
	for l: Dictionary in world.links:
		var a: Variant = _dock_pos(l, "from")
		var b: Variant = _dock_pos(l, "to")
		var inn := world.link_dock(l, "to")
		if a == null or b == null or inn == null:
			continue
		for e: Dictionary in inn.inbox:
			var t := clampf(1.0 - float(e["wait"]) / _travel, 0.0, 1.0)
			mm.set_instance_transform(i, Transform3D(Basis(), arc_point(a, b, t)))
			mm.set_instance_color(i, _colors.get(e["item"]["p"], Color.WHITE))
			i += 1
	mm.visible_instance_count = i
