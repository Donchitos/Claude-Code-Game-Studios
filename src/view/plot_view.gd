class_name PlotView
extends Node3D
## Draws one factory plot: floor grid, machines, belts, docks, moving pieces,
## status lamps, bottleneck markers and debug labels. Read-only on the sim.

const CELL := VisualFactory.CELL
const COLOR_OK := Color("#3fbf6a")
const COLOR_WAIT := Color("#e0a030")
const COLOR_BAD := Color("#e04848")
const COLOR_IDLE := Color("#7a828c")
const COLOR_ACCENT := Color("#2f6f86")
const COLOR_TEAL := Color("#4fc3c9")
const COLOR_MAGENTA := Color("#b04fc9")

var world: WorldSim
var plot: FactoryPlot
var _entities: Node3D
var _items: MultiMeshInstance3D
var _lamps: Dictionary = {}      ## machine id -> MeshInstance3D
var _markers: Dictionary = {}    ## machine id -> MeshInstance3D
var _labels: Dictionary = {}     ## machine id -> Label3D
var _product_colors: Dictionary = {}
var _floor_mat: ShaderMaterial
var _t := 0.0


func setup(w: WorldSim, p: FactoryPlot) -> void:
	world = w
	plot = p
	position = Vector3(p.origin.x * CELL, 0.0, p.origin.y * CELL)
	for id: String in w.reg.products:
		_product_colors[id] = Color(String(w.reg.products[id].get("color", "#cccccc")))
	_build_floor()
	_entities = Node3D.new()
	add_child(_entities)
	_items = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(0.55, 0.4, 0.55)
	mm.mesh = box
	var item_mat := StandardMaterial3D.new()
	item_mat.vertex_color_use_as_albedo = true
	item_mat.roughness = 0.6
	box.material = item_mat
	_items.multimesh = mm
	add_child(_items)
	p.sim.layout_changed.connect(rebuild)
	rebuild()


func _build_floor() -> void:
	var sz := plot.sim.size
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sz.x * CELL, sz.y * CELL)
	mi.mesh = pm
	mi.position = Vector3(sz.x * CELL * 0.5, 0.0, sz.y * CELL * 0.5)
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = load("res://src/view/grid_floor.gdshader")
	_floor_mat.set_shader_parameter("cells", Vector2(sz.x, sz.y))
	mi.material_override = _floor_mat
	add_child(mi)
	var name_label := Label3D.new()
	name_label.text = "%s · %s %d×%d" % [plot.name, world.reg.plot_sizes[plot.size_id]["name"], sz.x, sz.y]
	name_label.font_size = 96
	name_label.pixel_size = 0.01
	name_label.modulate = Color(1, 1, 1, 0.55)
	name_label.rotation_degrees = Vector3(-90, 0, 0)
	name_label.position = Vector3(sz.x * CELL * 0.5, 0.02, -1.2)
	add_child(name_label)


func set_edit_tint(edit: bool) -> void:
	_floor_mat.set_shader_parameter("base_color", Color(0.15, 0.18, 0.22) if edit else Color(0.14, 0.15, 0.17))


## Recreates all entity nodes after a layout change.
func rebuild() -> void:
	for c in _entities.get_children():
		c.queue_free()
	_lamps.clear()
	_markers.clear()
	_labels.clear()
	var sim := plot.sim
	for b: SimBelt in sim.belts.values():
		_entities.add_child(_belt_node(b))
	for m: SimMachine in sim.machines.values():
		_entities.add_child(_machine_node(m))
	for d: SimDock in sim.docks.values():
		_entities.add_child(_dock_node(d))


func cell_center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0.0, (c.y + 0.5) * CELL)


func _belt_node(b: SimBelt) -> Node3D:
	var n := Node3D.new()
	n.position = cell_center(b.cell)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.16, 1.8)
	base.mesh = bm
	base.position.y = 0.08
	base.material_override = VisualFactory.material(Color("#30353c"))
	n.add_child(base)
	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	var along := FactorySim.DIRS[b.dir]
	sm.size = Vector3(1.85 if along.x != 0 else 1.2, 0.02, 1.85 if along.y != 0 else 1.2)
	strip.mesh = sm
	strip.position.y = 0.17
	strip.material_override = VisualFactory.material(Color("#454c55") if not b.curved else Color("#5a4a3a"))
	n.add_child(strip)
	var a := VisualFactory.arrow(b.dir, Color(0.55, 0.62, 0.7, 1.0), 0.7)
	a.position.y = 0.19
	n.add_child(a)
	return n


func _machine_node(m: SimMachine) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3((m.origin.x + m.size.x * 0.5) * CELL, 0.0, (m.origin.y + m.size.y * 0.5) * CELL)
	var shapes := VisualFactory.build_machine(world.reg, m.def_id, m.tier)
	shapes.rotation.y = VisualFactory.yaw_for_rotation(m.rotation)
	n.add_child(shapes)
	var lamp := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.28
	sp.height = 0.56
	lamp.mesh = sp
	lamp.position = Vector3(m.size.x * CELL * 0.5 - 0.4, 0.4, -m.size.y * CELL * 0.5 + 0.4)
	n.add_child(lamp)
	_lamps[m.id] = lamp
	var marker := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(m.size.x, m.size.y) * CELL * 0.55
	tm.outer_radius = tm.inner_radius + 0.25
	marker.mesh = tm
	marker.position.y = 0.3
	marker.visible = false
	n.add_child(marker)
	_markers[m.id] = marker
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 44
	label.pixel_size = 0.022
	label.outline_size = 14
	label.position.y = 5.0
	label.no_depth_test = true
	label.visible = false
	n.add_child(label)
	_labels[m.id] = label
	return n


func _dock_node(d: SimDock) -> Node3D:
	var n := Node3D.new()
	n.position = cell_center(d.cell)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var col := COLOR_ACCENT if d.is_input else COLOR_TEAL
	if d.is_spawnbox:
		col = COLOR_MAGENTA
		bm.size = Vector3(1.4, 1.4, 1.4)
		body.position.y = 0.7
	else:
		bm.size = Vector3(1.8, 0.9, 1.8)
		body.position.y = 0.45
	body.mesh = bm
	body.material_override = VisualFactory.material(col)
	n.add_child(body)
	if d.is_input and not d.product.is_empty():
		var stripe := MeshInstance3D.new()
		var s := BoxMesh.new()
		s.size = Vector3(1.0, 0.12, 1.0)
		stripe.mesh = s
		stripe.position.y = bm.size.y + 0.06
		stripe.material_override = VisualFactory.material(_product_colors.get(d.product, Color.WHITE))
		n.add_child(stripe)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.014
	label.outline_size = 12
	label.position.y = 2.2
	label.text = world.reg.display_name(d.product) if d.is_input else "Ausgang"
	if d.is_input and not d.is_spawnbox and world.reg.products.get(d.product, {}).get("kind", "raw") != "raw":
		label.text += " (Zulieferung)"
	n.add_child(label)
	return n


func _process(delta: float) -> void:
	_t += delta
	_update_items()
	_update_status()


func _update_items() -> void:
	var sim := plot.sim
	var n := sim.items_on_belts()
	var mm := _items.multimesh
	if mm.instance_count < n:
		mm.instance_count = maxi(n, mm.instance_count * 2 + 16)
	mm.visible_instance_count = n
	var i := 0
	for b: SimBelt in sim.belts.values():
		var center := cell_center(b.cell)
		var d := FactorySim.DIRS[b.dir]
		var dv := Vector3(d.x, 0.0, d.y)
		for it: Dictionary in b.items:
			var pos := center + dv * (float(it["pos"]) - 0.5) * CELL
			pos.y = 0.38
			mm.set_instance_transform(i, Transform3D(Basis(), pos))
			mm.set_instance_color(i, _product_colors.get(it["p"], Color.WHITE))
			i += 1


func _update_status() -> void:
	var sim := plot.sim
	var pulse := 0.5 + 0.5 * sin(_t * 6.0)
	for m: SimMachine in sim.machines.values():
		var col := state_color(m, plot.edit_mode, sim.time)
		var lamp: MeshInstance3D = _lamps.get(m.id)
		if lamp:
			lamp.material_override = VisualFactory.material(col, false, true)
		var marker: MeshInstance3D = _markers.get(m.id)
		if marker:
			var show := world.show_bottlenecks and not plot.edit_mode and m.health(sim.time) != SimMachine.State.WORKING
			marker.visible = show
			if show:
				marker.material_override = VisualFactory.material(Color(col, 0.35 + 0.5 * pulse), true, true)
		var label: Label3D = _labels.get(m.id)
		if label:
			label.visible = world.show_debugstats
			if label.visible:
				label.text = debug_text(m)


func debug_text(m: SimMachine) -> String:
	var now := plot.sim.time
	var target: Dictionary = world.reg.machine_target_rates(m.def_id, m.tier)
	var main_out: String = target.keys()[0]
	var parts: Array[String] = []
	for p: String in m.in_buf:
		parts.append("%s %d" % [world.reg.slot_name(p), int(m.in_buf[p])])
	return "%s\nIst %.1f / Soll %.1f pro min\nPuffer: %s | Aus %d" % [
		world.reg.display_name(m.def_id), m.out_meter.per_minute(now), float(target[main_out]), ", ".join(parts), m.out_count()]


static func state_color(m: SimMachine, edit_mode: bool, now: float) -> Color:
	if edit_mode:
		return COLOR_IDLE
	match m.health(now):
		SimMachine.State.WORKING:
			return COLOR_OK
		SimMachine.State.STARVED:
			return COLOR_WAIT
		_:
			return COLOR_BAD
