class_name PlotView
extends Node3D
## Draws one factory plot: floor grid, machines, belts, pipes, converters,
## docks, moving pieces and pallets, status lamps, bottleneck markers and debug
## labels. Read-only on the sim.

const CELL := VisualFactory.CELL
const COLOR_OK := UiTheme.OK
const COLOR_WAIT := UiTheme.WAIT
const COLOR_BAD := UiTheme.BAD
const COLOR_IDLE := UiTheme.GREY
const COLOR_ACCENT := UiTheme.ACCENT
const COLOR_TEAL := UiTheme.TEAL
const COLOR_MAGENTA := UiTheme.MAGENTA
const BELT_TOP := 0.28           ## belt surface height (foerderband model)

var world: WorldSim
var plot: FactoryPlot
var sim: FactorySim              ## the floor this view shows
var floor_idx := 0
var _entities: Node3D
var _goods: MeshInstancer        ## products on belts and pallets, pallets themselves
var _hall: Node3D                ## walls, columns, trusses, lamps (rebuilt with the layout)
var _hall_sides: Dictionary = {} ## outward Vector2i -> Node3D (hidden when facing the camera)
var _roof: Node3D                ## roof trusses and lamps (hidden with show_roof)

## Roof trusses and hanging lamps on or off for every hall (key U, "Dach").
static var show_roof := true
var _fluid_sig := ""
var _forklift_nodes: Dictionary = {}   ## forklift id -> Node3D
var _sig_t := 0.0
var _lamps: Dictionary = {}      ## machine id -> MeshInstance3D
var _markers: Dictionary = {}    ## machine id -> MeshInstance3D
var _labels: Dictionary = {}     ## machine id -> Label3D
var _product_colors: Dictionary = {}
var _floor_mat: ShaderMaterial
var _t := 0.0


## Shows floor [param f] of [param p], raised by the floor height.
func setup(w: WorldSim, p: FactoryPlot, f: int = 0) -> void:
	world = w
	plot = p
	floor_idx = f
	sim = p.floors[f]
	position = Vector3(p.origin.x * CELL, f * floor_height(w.reg), p.origin.y * CELL)
	for id: String in w.reg.products:
		_product_colors[id] = Color(String(w.reg.products[id].get("color", "#cccccc")))
	_build_floor()
	_entities = Node3D.new()
	add_child(_entities)
	_goods = MeshInstancer.new()
	add_child(_goods)
	_hall = Node3D.new()
	add_child(_hall)
	sim.layout_changed.connect(rebuild)
	rebuild()


func _build_floor() -> void:
	var sz := sim.size
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sz.x * CELL, sz.y * CELL)
	mi.mesh = pm
	mi.position = Vector3(sz.x * CELL * 0.5, 0.0, sz.y * CELL * 0.5)
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = load("res://src/view/grid_floor.gdshader")
	_floor_mat.set_shader_parameter("cells", Vector2(sz.x, sz.y))
	var sc: Dictionary = world.reg.visuals.get("scene", {})
	_floor_mat.set_shader_parameter("line_color", Color(String(sc.get("floor_line", "#7e8389"))))
	_floor_mat.set_shader_parameter("edge_color", Color(String(sc.get("floor_edge", "#b8a46a"))))
	mi.material_override = _floor_mat
	add_child(mi)
	var name_label := Label3D.new()
	name_label.text = "%s · %s %d×%d" % [plot.name, world.reg.plot_sizes[plot.size_id]["name"], sz.x, sz.y]
	if floor_idx > 0:
		name_label.text = "%s · %s" % [plot.name, FactoryPlot.floor_name(floor_idx)]
	name_label.font_size = 96
	name_label.pixel_size = 0.01
	name_label.modulate = Color(1, 1, 1, 0.55)
	name_label.rotation_degrees = Vector3(-90, 0, 0)
	name_label.position = Vector3(sz.x * CELL * 0.5, 0.02, -1.2)
	add_child(name_label)


## Height of one floor in metres (balance "floors").
static func floor_height(reg: DataRegistry) -> float:
	return float(reg.bal("floors", "height_m", 6.0))


func set_edit_tint(edit: bool) -> void:
	var sc: Dictionary = world.reg.visuals.get("scene", {})
	_floor_mat.set_shader_parameter("base_color", Color(String(sc.get("floor_edit" if edit else "floor", "#9a9ea3"))))


## Recreates all entity nodes after a layout change.
func rebuild() -> void:
	for c in _entities.get_children():
		c.queue_free()
	_lamps.clear()
	_markers.clear()
	_labels.clear()
	for b: SimBelt in sim.belts.values():
		_entities.add_child(_belt_node(b))
	for c: Vector2i in sim.crossings:
		_entities.add_child(_crossing_node(c))
	for m: SimMachine in sim.machines.values():
		_entities.add_child(_machine_node(m))
	for d: SimDock in sim.docks.values():
		_entities.add_child(_dock_node(d))
	for cv: SimConverter in sim.converters.values():
		_entities.add_child(_converter_node(cv))
	for c: Vector2i in sim.pipes:
		_entities.add_child(_pipe_node(c))
	for c: Vector2i in sim.tracks:
		_entities.add_child(_track_node(c))
	for r: SimRack in sim.racks.values():
		_entities.add_child(_rack_node(r))
	for e: Dictionary in sim.decor.values():
		_entities.add_child(_decor_node(e))
	_forklift_nodes.clear()
	for f: SimForklift in sim.warehouse.forklifts:
		var fn := _forklift_node()
		_entities.add_child(fn)
		_forklift_nodes[f.id] = fn
	_fluid_sig = _fluid_signature()
	_build_hall()


func cell_center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0.0, (c.y + 0.5) * CELL)


## Yaw that turns a model built facing +x toward grid direction [param dir].
static func yaw_toward(dir: Vector2i) -> float:
	return atan2(-float(dir.y), float(dir.x))


## Grid direction from dock [param d] to the plot edge it sits on.
func _dock_outward(d: SimDock) -> Vector2i:
	var xs := {}
	var ys := {}
	for c: Vector2i in d.cells:
		xs[c.x] = true
		ys[c.y] = true
	if xs.size() == 1:
		var x: int = xs.keys()[0]
		if x == 0:
			return Vector2i(-1, 0)
		if x == sim.size.x - 1:
			return Vector2i(1, 0)
	if ys.size() == 1:
		var y: int = ys.keys()[0]
		if y == 0:
			return Vector2i(0, -1)
		if y == sim.size.y - 1:
			return Vector2i(0, 1)
	if d.cell.x == 0:
		return Vector2i(-1, 0)
	if d.cell.x == sim.size.x - 1:
		return Vector2i(1, 0)
	return Vector2i(0, -1) if d.cell.y == 0 else Vector2i(0, 1)


func _belt_node(b: SimBelt) -> Node3D:
	var n := Node3D.new()
	n.position = cell_center(b.cell)
	var feed := _side_feed(b) if b.curved else -1
	var model := ModelCatalog.instance("foerderband_kurve" if feed >= 0 else "foerderband", Vector2(CELL, CELL))
	if model == null and feed >= 0:
		model = ModelCatalog.instance("foerderband", Vector2(CELL, CELL))
		feed = -1
	if model != null:
		model.rotation.y = yaw_toward(FactorySim.DIRS[b.dir])
		if feed >= 0:
			# The curve model turns right (in along -z, out along +x);
			# a left turn uses its mirror image.
			var o := FactorySim.DIRS[b.dir]
			var i := FactorySim.DIRS[feed]
			if o.x * i.y - o.y * i.x != -1:
				model.scale.z = -model.scale.z
		n.add_child(model)
		return n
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


## Direction of travel of the belt that feeds [param b] from the side, or -1.
func _side_feed(b: SimBelt) -> int:
	for d in 4:
		if d == b.dir or d == (b.dir + 2) % 4:
			continue
		var nb: SimBelt = sim.belts.get(b.cell - FactorySim.DIRS[d])
		if nb != null and nb.dir == d:
			return d
	return -1


## Belt crossing: a square deck with arrows both ways along each axis.
func _crossing_node(c: Vector2i) -> Node3D:
	var n := Node3D.new()
	n.position = cell_center(c)
	var model := ModelCatalog.instance("bandkreuzung", Vector2(CELL, CELL))
	if model != null:
		n.add_child(model)
		return n
	n.add_child(VisualFactory.build_shapes([
		{"shape": "box", "size": [1.8, 0.16, 1.8], "pos": [0, 0.08, 0], "color": "#30353c"},
		{"shape": "box", "size": [1.85, 0.02, 1.0], "pos": [0, 0.17, 0], "color": "#454c55"},
		{"shape": "box", "size": [1.0, 0.025, 1.85], "pos": [0, 0.175, 0], "color": "#4f5761"},
		{"shape": "box", "size": [0.5, 0.03, 0.5], "pos": [0, 0.19, 0], "color": "#d8b23a"},
	]))
	return n


const PIPE_Y := 1.15
const PIPE_EMPTY := Color("#8a9099")


func _fluid_signature() -> String:
	var parts: PackedStringArray = []
	for n: SimPipeNet in sim.nets:
		parts.append(n.fluid)
	return ",".join(parts)


## True when a pipe at [param from] visibly connects to the cell [param c].
func _pipe_links_to(c: Vector2i) -> bool:
	if sim.pipes.has(c):
		return true
	var m := sim.machine_at(c)
	if m != null:
		return not m.liquid.is_empty()
	var cv := sim.converter_at(c)
	if cv != null:
		return cv.kind.begins_with("liquid")
	var d := sim.dock_at(c)
	return d != null and d.is_spawnbox and world.reg.is_liquid(d.product)


func _pipe_node(c: Vector2i) -> Node3D:
	var n := Node3D.new()
	n.position = cell_center(c)
	var net: SimPipeNet = sim.net_of.get(c)
	var col := PIPE_EMPTY
	if net != null and not net.fluid.is_empty():
		col = _product_colors.get(net.fluid, PIPE_EMPTY)
	var mat := VisualFactory.material(col)
	var joint := MeshInstance3D.new()
	var jm := BoxMesh.new()
	jm.size = Vector3(0.7, 0.7, 0.7)
	joint.mesh = jm
	joint.position.y = PIPE_Y
	joint.material_override = VisualFactory.material(col.darkened(0.25))
	n.add_child(joint)
	for d in 4:
		var dir := FactorySim.DIRS[d]
		if not _pipe_links_to(c + dir):
			continue
		var arm := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.26
		cm.bottom_radius = 0.26
		cm.height = CELL * 0.5
		cm.radial_segments = 12
		arm.mesh = cm
		arm.material_override = mat
		arm.position = Vector3(dir.x, 0.0, dir.y) * CELL * 0.25 + Vector3(0, PIPE_Y, 0)
		arm.rotation_degrees = Vector3(90, 0, 0) if dir.y != 0 else Vector3(0, 0, 90)
		n.add_child(arm)
		# Flange where two pipe pieces meet at the cell edge.
		var fl := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.36
		fm.bottom_radius = 0.36
		fm.height = 0.1
		fm.radial_segments = 16
		fl.mesh = fm
		fl.material_override = VisualFactory.material(col.darkened(0.3))
		fl.position = Vector3(dir.x, 0.0, dir.y) * (CELL * 0.5 - 0.05) + Vector3(0, PIPE_Y, 0)
		fl.rotation_degrees = arm.rotation_degrees
		n.add_child(fl)
	if not sim.belts.has(c):
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.16, PIPE_Y, 0.16)
		post.mesh = pm
		post.position.y = PIPE_Y * 0.5
		post.material_override = VisualFactory.material(Color("#4a5058"))
		n.add_child(post)
		var foot := MeshInstance3D.new()
		var ftm := BoxMesh.new()
		ftm.size = Vector3(0.4, 0.03, 0.4)
		foot.mesh = ftm
		foot.position.y = 0.015
		foot.material_override = VisualFactory.material(Color("#3a4048"))
		n.add_child(foot)
		var saddle := MeshInstance3D.new()
		var sdm := BoxMesh.new()
		sdm.size = Vector3(0.62, 0.1, 0.16)
		saddle.mesh = sdm
		saddle.position.y = PIPE_Y - 0.32
		saddle.material_override = VisualFactory.material(Color("#3a4048"))
		n.add_child(saddle)
	return n


func _track_node(c: Vector2i) -> Node3D:
	var n := Node3D.new()
	n.position = cell_center(c)
	var shapes: Array = []
	var tile := ModelCatalog.instance("staplerweg", Vector2(CELL, CELL))
	if tile != null:
		n.add_child(tile)
	else:
		shapes.append({"shape": "box", "size": [1.96, 0.04, 1.96], "pos": [0, 0.02, 0], "color": "#3b3a33"})
	for d in 4:
		var dir := FactorySim.DIRS[d]
		if sim.tracks.has(c + dir):
			# Yellow centre line toward each connected neighbour.
			shapes.append({"shape": "box", "size": [0.5 if dir.x != 0 else 0.12, 0.02, 0.5 if dir.y != 0 else 0.12], "pos": [dir.x * 0.6, 0.05, dir.y * 0.6], "color": "#d8b23a"})
	shapes.append({"shape": "box", "size": [0.22, 0.02, 0.22], "pos": [0, 0.05, 0], "color": "#d8b23a"})
	n.add_child(VisualFactory.build_shapes(shapes))
	return n


## Cosmetic piece (office, yard): its model turned like a machine, or a
## plain grey block without one.
func _decor_node(e: Dictionary) -> Node3D:
	var n := Node3D.new()
	var o: Vector2i = e["origin"]
	var sz: Vector2i = e["size"]
	n.position = Vector3((o.x + sz.x * 0.5) * CELL, 0.0, (o.y + sz.y * 0.5) * CELL)
	var model := ModelCatalog.instance(String(e["def"]), Vector2(sz.x, sz.y) * CELL)
	if model != null:
		model.rotation.y = VisualFactory.yaw_for_rotation(int(e["rotation"]))
		n.add_child(model)
		return n
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sz.x * CELL - 0.3, 1.0, sz.y * CELL - 0.3)
	mi.mesh = bm
	mi.position.y = 0.5
	mi.material_override = VisualFactory.material(COLOR_IDLE)
	n.add_child(mi)
	return n


func _rack_node(r: SimRack) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3((r.origin.x + r.size.x * 0.5) * CELL, 0.0, (r.origin.y + r.size.y * 0.5) * CELL)
	var lx := r.size.x * CELL - 0.2
	var lz := r.size.y * CELL - 0.2
	# The rack model is built long along z; turn it when the rack lies along x.
	var along_x := r.size.x > r.size.y
	var area := Vector2(r.size.y, r.size.x) * CELL if along_x else Vector2(r.size.x, r.size.y) * CELL
	var model := ModelCatalog.instance(r.def_id, area)
	if model != null:
		if along_x:
			model.rotation.y = PI / 2.0
		n.add_child(model)
		return n
	var shapes: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			shapes.append({"shape": "box", "size": [0.12, 2.6, 0.12], "pos": [sx * lx * 0.5, 1.3, sz * lz * 0.5], "color": "#2f6f9e"})
	shapes.append({"shape": "box", "size": [lx, 0.08, lz], "pos": [0, 0.1, 0], "color": "#5a5f66"})
	# Open shelves: two orange beams per level along the long sides, so the
	# stored pallets stay visible from above.
	var long_x := r.size.x > r.size.y
	for h: float in [1.3, 2.5]:
		for side: float in [-1.0, 1.0]:
			if long_x:
				shapes.append({"shape": "box", "size": [lx, 0.12, 0.1], "pos": [0, h, side * lz * 0.5], "color": "#c46a2c"})
			else:
				shapes.append({"shape": "box", "size": [0.1, 0.12, lz], "pos": [side * lx * 0.5, h, 0], "color": "#c46a2c"})
	n.add_child(VisualFactory.build_shapes(shapes))
	return n


func _forklift_node() -> Node3D:
	var n := Node3D.new()
	var model := ModelCatalog.instance("stapler", Vector2(1.2, 2.2))
	if model != null:
		n.add_child(model)
		return n
	var shapes: Array = [
		{"shape": "box", "size": [0.9, 0.7, 1.1], "pos": [0, 0.45, -0.25], "color": "#e0902f"},
		{"shape": "box", "size": [0.8, 0.5, 0.5], "pos": [0, 1.0, -0.4], "color": "#2c3138"},
		{"shape": "box", "size": [0.1, 1.8, 0.1], "pos": [-0.32, 0.9, 0.35], "color": "#3a3f46"},
		{"shape": "box", "size": [0.1, 1.8, 0.1], "pos": [0.32, 0.9, 0.35], "color": "#3a3f46"},
		{"shape": "box", "size": [0.1, 0.06, 0.8], "pos": [-0.25, 0.12, 0.75], "color": "#9aa0a6"},
		{"shape": "box", "size": [0.1, 0.06, 0.8], "pos": [0.25, 0.12, 0.75], "color": "#9aa0a6"},
	]
	n.add_child(VisualFactory.build_shapes(shapes))
	return n


## Pallets that are not on belts: in racks, on forklifts, waiting at docks
## and palletizers. Each entry is [position, product].
func _resting_pallets() -> Array:
	var out: Array = []
	for r: SimRack in sim.racks.values():
		var center := Vector3((r.origin.x + r.size.x * 0.5) * CELL, 0.0, (r.origin.y + r.size.y * 0.5) * CELL)
		var along := Vector3(0, 0, 1) if r.size.y >= r.size.x else Vector3(1, 0, 0)
		var length := float(maxi(r.size.x, r.size.y)) * CELL
		var per_level := maxi(1, int(ceil(r.slots / 2.0)))
		for i in r.items.size():
			var lvl := i / per_level
			var k := i % per_level
			var p := center + along * ((k + 0.5) / per_level - 0.5) * (length - 0.4)
			p.y = 0.25 + lvl * 1.2
			out.append([p, r.items[i]["p"]])
	for f: SimForklift in sim.warehouse.forklifts:
		if f.cargo.is_empty():
			continue
		var dp := f.draw_pos()
		var fwd := FactorySim.DIRS[f.dir]
		var p := Vector3((dp.x + 0.5) * CELL, 0.3, (dp.y + 0.5) * CELL) + Vector3(fwd.x, 0, fwd.y) * 0.75
		out.append([p, f.cargo["p"]])
	for d: SimDock in sim.docks.values():
		for i in d.fork_out.size():
			out.append([cell_center(d.cell) + Vector3(0, 1.0 + i * 0.9, 0), d.fork_out[i]["p"]])
	for cv: SimConverter in sim.converters.values():
		if cv.output_belts.is_empty():
			for it: Dictionary in cv.pending:
				out.append([cell_center(cv.cell) + Vector3(0, 1.85, 0), it["p"]])
	return out


func _converter_node(cv: SimConverter) -> Node3D:
	var n := Node3D.new()
	n.position = cell_center(cv.cell)
	var colors := {"palletizer": Color("#d9a441"), "unpacker": Color("#4f86c6"), "liquid_palletizer": Color("#c9774f"), "liquid_unpacker": Color("#4fa89a")}
	var col: Color = colors.get(cv.kind, Color.GRAY)
	var model := ModelCatalog.instance(cv.def_id, Vector2(CELL, CELL))
	var shapes: Array = [
		{"shape": "box", "size": [1.8, 0.3, 1.8], "pos": [0, 0.15, 0], "color": "#2c3138"},
		{"shape": "box", "size": [0.18, 1.7, 0.18], "pos": [-0.78, 0.85, -0.78], "color": col.to_html()},
		{"shape": "box", "size": [0.18, 1.7, 0.18], "pos": [0.78, 0.85, -0.78], "color": col.to_html()},
		{"shape": "box", "size": [0.18, 1.7, 0.18], "pos": [-0.78, 0.85, 0.78], "color": col.to_html()},
		{"shape": "box", "size": [0.18, 1.7, 0.18], "pos": [0.78, 0.85, 0.78], "color": col.to_html()},
		{"shape": "box", "size": [1.8, 0.2, 1.8], "pos": [0, 1.75, 0], "color": col.to_html()},
		{"shape": "box", "size": [1.3, 0.14, 1.3], "pos": [0, 0.37, 0], "color": "#9a7448"},
	]
	if cv.kind.begins_with("liquid"):
		shapes.append({"shape": "cylinder", "size": [1.1, 0.9, 1.1], "pos": [0, 0.9, 0], "color": "#b8c0c8"})
	else:
		shapes.append({"shape": "box", "size": [1.0, 0.7, 1.0], "pos": [0, 0.8, 0], "color": "#c8b48a"})
	n.add_child(model if model != null else VisualFactory.build_shapes(shapes))
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.012
	label.outline_size = 10
	label.position.y = 2.4
	label.text = world.reg.display_name(cv.def_id)
	n.add_child(label)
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
	if d.vertical:
		return _vertical_node(d)
	var n := Node3D.new()
	var fp := world.reg.footprint(d.def_id, d.rotation) if d.cells.size() > 1 else Vector2i.ONE
	n.position = cell_center(d.cell) + Vector3((fp.x - 1) * CELL * 0.5, 0.0, (fp.y - 1) * CELL * 0.5)
	var model: Node3D = null if d.is_spawnbox else ModelCatalog.instance(d.def_id, Vector2(fp.x, fp.y) * CELL)
	if model != null:
		var out := _dock_outward(d)
		# Truck docks are built facing +x, train docks with the track on -z.
		model.rotation.y = atan2(-out.x, -out.y) if d.cells.size() > 1 else yaw_toward(out)
		n.add_child(model)
		var vehicle := _dock_vehicle(d, out)
		if vehicle != null:
			n.add_child(vehicle)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var col := COLOR_ACCENT if d.is_input else COLOR_TEAL
	if d.is_spawnbox:
		col = COLOR_MAGENTA
		bm.size = Vector3(1.4, 1.4, 1.4)
		body.position.y = 0.7
	else:
		bm.size = Vector3(fp.x * CELL - 0.2, 0.9, fp.y * CELL - 0.2)
		body.position.y = 0.45
	body.mesh = bm
	body.material_override = VisualFactory.material(col)
	if model == null:
		n.add_child(body)
	else:
		body.free()
	var top := bm.size.y if model == null else 3.6
	if d.is_input and not d.product.is_empty() and not d.linked:
		var stripe := MeshInstance3D.new()
		var s := BoxMesh.new()
		s.size = Vector3(1.0, 0.12, 1.0) if model == null else Vector3(0.5, 0.5, 0.5)
		stripe.mesh = s
		stripe.position.y = top + 0.06 if model == null else top
		stripe.material_override = VisualFactory.material(_product_colors.get(d.product, Color.WHITE))
		n.add_child(stripe)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.014
	label.outline_size = 12
	label.position.y = 2.2 if model == null else 4.3
	label.outline_size = 22
	label.outline_modulate = Color(UiTheme.PANEL, 0.95)
	label.no_depth_test = true
	label.render_priority = 2
	label.text = world.reg.display_name(d.product) if d.is_input else "Ausgang"
	if d.cells.size() > 1:
		label.text = "Zug: " + label.text
	if d.as_pallets:
		label.text += " (Paletten)"
	if d.linked:
		label.text = "Gekoppelt (Eingang)" if d.is_input else "Gekoppelt (Ausgang)"
	if d.is_input and not d.is_spawnbox and not d.linked and world.reg.products.get(d.product, {}).get("kind", "raw") != "raw":
		label.text += " (Zulieferung)"
	n.add_child(label)
	return n


## The lorry parked outside a truck dock (rear at the plot edge), or the
## train standing on a train dock's track; the wagons follow the goods
## (tank wagons for liquids, open hoppers for raw bulk, containers otherwise).
func _dock_vehicle(d: SimDock, out: Vector2i) -> Node3D:
	if d.cells.size() > 1:
		var kind := "container"
		if not d.product.is_empty():
			var info: Dictionary = world.reg.products.get(d.product, {})
			if world.reg.is_liquid(d.product):
				kind = "kessel"
			elif String(info.get("kind", "")) == "raw":
				kind = "schuettgut"
		var train := ModelCatalog.instance("zug:" + kind, Vector2.ONE)
		if train != null:
			train.rotation.y = atan2(-out.x, -out.y)
		return train
	var truck := ModelCatalog.instance("fahrzeug:sattelzug", Vector2.ONE)
	if truck != null:
		truck.rotation.y = yaw_toward(out)
		truck.position = Vector3(out.x, 0.0, out.y) * (CELL * 0.5 + 0.15)
	return truck


## Floor connection end: a slim tower with an arrow pointing the way the
## goods go (up on the sending end of an upward link, and so on).
func _vertical_node(d: SimDock) -> Node3D:
	var def := world.reg.get_def(d.def_id)
	var carries := String(def.get("carries", "pieces"))
	var n := Node3D.new()
	n.position = cell_center(d.cell)
	var body := MeshInstance3D.new()
	var col := {"pieces": Color("#5aa0d8"), "pallets": Color("#d8a03a"), "liquid": Color("#4cc2a8")}.get(carries, Color.WHITE) as Color
	var model := ModelCatalog.instance(d.def_id, Vector2(CELL, CELL))
	if model != null:
		n.add_child(model)
	if model != null:
		pass
	elif carries == "liquid":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.35
		cm.bottom_radius = 0.35
		cm.height = 3.0
		body.mesh = cm
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(1.6, 3.0, 1.6) if carries == "pallets" else Vector3(1.1, 3.0, 1.1)
		body.mesh = bm
	body.position.y = 1.5
	body.material_override = VisualFactory.material(Color(col, 0.75), true)
	if model == null:
		n.add_child(body)
	else:
		body.free()
	var lift := 0.0 if model == null else 0.9
	# Goods go up when the lower end sends or the upper end receives.
	var lower_end: bool = int(plot.vertical_at(floor_idx, d.cell).get("lower", floor_idx)) == floor_idx
	var goes_up: bool = (lower_end and not d.is_input) or (not lower_end and d.is_input)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.014
	label.outline_size = 12
	label.position.y = 3.6 + lift
	label.text = "%s · %s" % [world.reg.display_name(d.def_id), "rauf" if goes_up else "runter"]
	var arrow := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1.0, 0.8, 0.3)
	arrow.mesh = pm
	arrow.position.y = (3.3 if goes_up else 2.9) + lift
	arrow.rotation_degrees.z = 0.0 if goes_up else 180.0
	arrow.material_override = VisualFactory.material(Color.WHITE)
	n.add_child(arrow)
	n.add_child(label)
	return n


## A section of factory_visuals.json ({} if missing).
func _visual_cfg(section: String) -> Dictionary:
	return world.reg.visuals.get(section, {})


## The factory hall around this floor: one wall bay per edge cell (a gate
## bay above docks, a window bay every few cells), columns, roof trusses and
## hanging lamps. Walls on the sides facing the camera are hidden in
## [method _process] so the inside stays visible.
func _build_hall() -> void:
	for c in _hall.get_children():
		c.queue_free()
	_hall_sides.clear()
	var cfg := _visual_cfg("hall")
	if not bool(cfg.get("enabled", true)):
		return
	var sz := sim.size
	var col_every := maxi(1, int(cfg.get("column_every", 3)))
	var win_every := maxi(0, int(cfg.get("window_every", 4)))
	var truss_every := maxi(1, int(cfg.get("truss_every", 3)))
	var lamp_every := maxi(1, int(cfg.get("lamp_every", 3)))
	var facade := String(cfg.get("facade", ""))
	var suffix := ("_" + facade) if not facade.is_empty() else ""
	var sides := {
		Vector2i(0, -1): [0.0, sz.x], Vector2i(0, 1): [PI, sz.x],
		Vector2i(-1, 0): [PI * 0.5, sz.y], Vector2i(1, 0): [-PI * 0.5, sz.y],
	}
	for o: Vector2i in sides:
		var yaw: float = sides[o][0]
		var n: int = sides[o][1]
		var inst := MeshInstancer.new()
		_hall.add_child(inst)
		_hall_sides[o] = inst
		inst.begin()
		var basis := Basis(Vector3.UP, yaw)
		for i in n:
			var cell := _edge_cell(o, i)
			var pos := _edge_point(o, i + 0.5)
			var part := "halle:wand"
			var d := sim.dock_at(cell)
			if d != null and not d.vertical:
				part = "halle:wand_tor"
			elif win_every > 0 and i % win_every == win_every / 2:
				part = "halle:wand_fenster"
			if not suffix.is_empty() and not ModelCatalog.mesh(part + suffix).is_empty():
				part += suffix
			inst.add(part, Transform3D(basis, pos), Color("#b8bec4"))
		inst.commit()
	var inner := MeshInstancer.new()
	_hall.add_child(inner)
	inner.begin()
	for o: Vector2i in [Vector2i(0, -1), Vector2i(0, 1)]:
		for x in sz.x + 1:
			if x % col_every == 0 or x == sz.x:
				inner.add("halle:stuetze", Transform3D(Basis(), _edge_point(o, x)), Color("#24506f"))
	for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0)]:
		for y in range(1, sz.y):
			if y % col_every == 0:
				inner.add("halle:stuetze", Transform3D(Basis(), _edge_point(o, y)), Color("#24506f"))
	inner.commit()
	var roof := MeshInstancer.new()
	_hall.add_child(roof)
	_roof = roof
	roof.begin()
	for row in range(truss_every, sz.y, truss_every):
		for x in sz.x:
			var p := Vector3((x + 0.5) * CELL, 0.0, row * CELL)
			roof.add("halle:dachbinder", Transform3D(Basis(), p), Color("#24506f"))
			if x % lamp_every == lamp_every / 2:
				roof.add("halle:haengelampe", Transform3D(Basis(), p), Color("#d3d7db"))
	roof.commit()
	roof.visible = show_roof


## Cell number [param i] along the edge facing [param o].
func _edge_cell(o: Vector2i, i: int) -> Vector2i:
	match o:
		Vector2i(0, -1):
			return Vector2i(i, 0)
		Vector2i(0, 1):
			return Vector2i(i, sim.size.y - 1)
		Vector2i(-1, 0):
			return Vector2i(0, i)
	return Vector2i(sim.size.x - 1, i)


## Point on the plot edge facing [param o], [param t] cells along it.
func _edge_point(o: Vector2i, t: float) -> Vector3:
	match o:
		Vector2i(0, -1):
			return Vector3(t * CELL, 0.0, 0.0)
		Vector2i(0, 1):
			return Vector3(t * CELL, 0.0, sim.size.y * CELL)
		Vector2i(-1, 0):
			return Vector3(0.0, 0.0, t * CELL)
	return Vector3(sim.size.x * CELL, 0.0, t * CELL)


## Hides the wall sides between the camera and the hall.
func _update_cutaway() -> void:
	if _roof != null and is_instance_valid(_roof):
		_roof.visible = show_roof
	if _hall_sides.is_empty():
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var cut := bool(_visual_cfg("hall").get("cutaway", true))
	var half := Vector3(sim.size.x, 0, sim.size.y) * CELL * 0.5
	var center := global_position + half
	for o: Vector2i in _hall_sides:
		var side: Node3D = _hall_sides[o]
		if cam == null or not cut:
			side.visible = true
			continue
		var ov := Vector3(o.x, 0, o.y)
		var wall := center + ov * absf(ov.dot(half))
		side.visible = (cam.global_position - wall).dot(ov) <= 0.0


func _process(delta: float) -> void:
	_t += delta
	_sig_t -= delta
	if _sig_t <= 0.0:
		_sig_t = 0.5
		if _fluid_signature() != _fluid_sig:
			rebuild()
	_update_items()
	_update_forklifts()
	_update_status()
	_update_cutaway()


func _update_forklifts() -> void:
	for f: SimForklift in sim.warehouse.forklifts:
		var node: Node3D = _forklift_nodes.get(f.id)
		if node == null:
			continue
		var dp := f.draw_pos()
		node.position = Vector3((dp.x + 0.5) * CELL, 0.0, (dp.y + 0.5) * CELL)
		var fwd := FactorySim.DIRS[f.dir]
		node.rotation.y = atan2(float(fwd.x), float(fwd.y))  # model faces +z


## Product models on belts (turned along the belt) and pallets with their
## load (the product model, scaled up) wherever pallets are.
func _update_items() -> void:
	var pal_scale := float(_visual_cfg("goods").get("pallet_load_scale", 1.5))
	_goods.begin()
	for b: SimBelt in sim.all_lanes():
		var center := cell_center(b.cell)
		var d := FactorySim.DIRS[b.dir]
		var dv := Vector3(d.x, 0.0, d.y)
		var basis := Basis(Vector3.UP, yaw_toward(d))
		for it: Dictionary in b.items:
			var pos := center + dv * (float(it["pos"]) - 0.5) * CELL
			var p := String(it["p"])
			if bool(it.get("pal", false)):
				_add_pallet(Transform3D(basis, Vector3(pos.x, BELT_TOP, pos.z)), p, pal_scale)
				continue
			pos.y = BELT_TOP
			_goods.add("produkt:" + p, Transform3D(basis, pos), _product_colors.get(p, Color.WHITE))
	for e: Array in _resting_pallets():
		var pos: Vector3 = e[0]
		_add_pallet(Transform3D(Basis(), pos - Vector3(0, 0.07, 0)), String(e[1]), pal_scale)
	_goods.commit()


## A pallet standing at [param xf] with [param p] loaded on it.
func _add_pallet(xf: Transform3D, p: String, load_scale: float) -> void:
	_goods.add("palette", xf, Color("#9a7448"))
	var top := xf.translated_local(Vector3(0, 0.145, 0))
	top.basis = top.basis.scaled(Vector3.ONE * load_scale)
	_goods.add("produkt:" + p, top, _product_colors.get(p, Color.WHITE))


func _update_status() -> void:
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
	var now := sim.time
	var target: Dictionary = world.reg.machine_target_rates(m.def_id, m.tier)
	var main_out: String = target.keys()[0]
	var parts: Array[String] = []
	for p: String in m.in_buf:
		parts.append("%s %d%s" % [world.reg.slot_name(p), int(m.in_buf[p]), world.reg.unit(p)])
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
