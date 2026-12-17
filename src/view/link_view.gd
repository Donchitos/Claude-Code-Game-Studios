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
var _goods: MeshInstancer
var _colors: Dictionary = {}
var _travel := 8.0


func setup(w: WorldSim) -> void:
	world = w
	_travel = float(w.reg.bal("dock_link", "travel_s", 8.0))
	for id: String in w.reg.products:
		_colors[id] = Color(String(w.reg.products[id].get("color", "#cccccc")))
	_arcs = Node3D.new()
	add_child(_arcs)
	_goods = MeshInstancer.new()
	_goods.fallback_size = Vector3(0.8, 0.6, 0.8)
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
	_goods.begin()
	for l: Dictionary in world.links:
		var a: Variant = _dock_pos(l, "from")
		var b: Variant = _dock_pos(l, "to")
		var inn := world.link_dock(l, "to")
		if a == null or b == null or inn == null:
			continue
		var yaw := atan2(-((b as Vector3) - (a as Vector3)).z, ((b as Vector3) - (a as Vector3)).x)
		for e: Dictionary in inn.inbox:
			var t := clampf(1.0 - float(e["wait"]) / _travel, 0.0, 1.0)
			var p := String(e["item"]["p"])
			var xf := Transform3D(Basis(Vector3.UP, yaw), arc_point(a, b, t) - Vector3(0, 0.3, 0))
			if bool(e["item"].get("pal", false)):
				_goods.add("palette", xf, Color("#9a7448"))
				xf = xf.translated_local(Vector3(0, 0.145, 0))
			_goods.add("produkt:" + p, xf, _colors.get(p, Color.WHITE))
	_goods.commit()
