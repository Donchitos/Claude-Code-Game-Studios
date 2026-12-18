extends Node3D
## Phase-0 test area: wires data, simulation, 3D view, input and UI together.
## Owns the current tool, selection and the placement ghost.
##
## Command-line options after "--" (for tests and screenshots):
##   --demo[=name]     build an example (stahl, pc, oel, kette, lager, stockwerke, musterhalle) in the first plot;
##                     --demo=referenz:<produkt> builds a reference product's whole chain
##   --live            start all plots in live mode
##   --run=<seconds>   advance the simulation before the first frame
##   --select=<x,y>    select the entity at that plot cell
##   --category=<name> open a build-menu category
##   --bottlenecks     turn on /showbottlenecks
##   --debugstats      turn on /debugstats
##   --console         open the console
##   --keys            open the key help (H)
##   --noroof          hide roof trusses and lamps (U)
##   --card=<def_id>   show the build-menu card of a buildable (screenshots)
##   --tool=<def_id>   start with a build tool and show its ghost at the centre
##   --cmd=<line>      run a console command (repeatable, in order)
##   --focus=<x,y,d>   point the camera at plot cell x,y from distance d (metres)
##   --problems        open the notification list
##   --settings        open the settings menu
##   --trader          open the trader list (Händler)
##   --floor=<n>       show and edit floor n of the current plot (0 = EG)

const CELL := VisualFactory.CELL

var world: WorldSim
var current_plot: FactoryPlot
var selection: Dictionary = {}
var tool_kind := "select"
var tool_def := ""
var rotation_idx := 0

var _reg: DataRegistry
var _rig: CameraRig
var _router: InputRouter
var _hud: Hud
var _console: ConsoleCommands
var _views: Dictionary = {}     ## plot id -> Array of PlotView, one per floor
var _ghost: Node3D
var _ghost_box: MeshInstance3D
var _ghost_arrow: Node3D
var _hover_world := Vector2i(-9999, -9999)
var _hover_valid := false
var _dragging := false
var _last_drag_cell := Vector2i(-9999, -9999)
var _drag_mode := ""
var _forced_hover := false
var _autosave_t := 0.0
var save_path := SaveGame.DEFAULT_PATH   ## tests point this elsewhere
var settings: GameSettings
var sound: SoundBoard
var ambience: FactoryAmbience
var problems := Problems.new()
var _sun: DirectionalLight3D
var _scan_t := 0.0
var _delivered_seen: Dictionary = {}   ## "plot|product" already delivered once


func _ready() -> void:
	_reg = DataRegistry.new()
	if not _reg.load_from_dir():
		push_error("Daten fehlerhaft: " + ", ".join(_reg.errors))
	world = WorldSim.new(_reg)
	world.blueprints = BlueprintStore.new()
	world.plots_changed.connect(_on_plots_changed)
	_console = ConsoleCommands.new(world)
	settings = GameSettings.new()
	sound = SoundBoard.new()
	add_child(sound)
	sound.setup(settings)
	_build_environment()
	_rig = CameraRig.new()
	add_child(_rig)
	ambience = FactoryAmbience.new()
	add_child(ambience)
	ambience.setup(world, _rig, sound)
	_router = InputRouter.new()
	add_child(_router)
	_build_ghost()
	current_plot = world.add_plot(_reg.start_plot)
	var links := LinkView.new()
	add_child(links)
	links.setup(world)
	_hud = Hud.new()
	add_child(_hud)
	_hud.setup(self)
	_connect_input()
	_connect_hud()
	_focus_plot(current_plot)
	apply_settings()
	_apply_cmdline()


func _build_environment() -> void:
	var sc: Dictionary = _reg.visuals.get("scene", {})
	var col := func(k: String, d: String) -> Color: return Color(String(sc.get(k, d)))
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = col.call("sky_top", "#7f93a6")
	sky_mat.sky_horizon_color = col.call("sky_horizon", "#c9d2da")
	sky_mat.ground_horizon_color = col.call("ground_horizon", "#8a9096")
	sky_mat.ground_bottom_color = col.call("ground_bottom", "#4a4f55")
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(sc.get("ambient_energy", 0.75))
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(sc.get("exposure", 0.8))
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(float(sc.get("sun_pitch", -52.0)), float(sc.get("sun_yaw", -35.0)), 0)
	sun.light_color = col.call("sun_color", "#fff3e2")
	sun.light_energy = float(sc.get("sun_energy", 1.25))
	sun.shadow_enabled = true
	sun.shadow_blur = float(sc.get("shadow_blur", 1.5))
	sun.directional_shadow_max_distance = 180.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2000, 2000)
	ground.mesh = pm
	ground.position.y = -0.4
	ground.material_override = VisualFactory.material(col.call("ground", "#5b6066"))
	add_child(ground)


func _build_ghost() -> void:
	_ghost = Node3D.new()
	_ghost_box = MeshInstance3D.new()
	_ghost_box.mesh = BoxMesh.new()
	_ghost.add_child(_ghost_box)
	add_child(_ghost)
	_ghost.visible = false


func _connect_input() -> void:
	_router.hover_moved.connect(_on_hover)
	_router.primary_pressed.connect(_on_primary_pressed)
	_router.primary_dragged.connect(_on_primary_dragged)
	_router.primary_released.connect(func(_p: Vector2) -> void: _dragging = false)
	_router.secondary_clicked.connect(_on_secondary_clicked)
	_router.orbit_requested.connect(func(d: Vector2) -> void: _rig.orbit(d.x, d.y))
	_router.pan_requested.connect(func(d: Vector2) -> void: _rig.pan(d.x, d.y))
	_router.keyboard_pan.connect(func(v: Vector2) -> void: _rig.pan_world(v))
	_router.zoom_requested.connect(func(s: float) -> void:
		if not _hud.is_over_ui(get_viewport().get_mouse_position()):
			_rig.zoom(s))
	_router.action.connect(_on_action)


func _connect_hud() -> void:
	_hud.tool_chosen.connect(set_tool)
	_hud.mode_toggled.connect(toggle_mode)
	_hud.speed_chosen.connect(func(s: int) -> void:
		world.speed = s
		world.paused = false)
	_hud.pause_toggled.connect(func() -> void: world.paused = not world.paused)
	_hud.plot_chosen.connect(func(i: int) -> void:
		current_plot = world.plots[i]
		selection = {}
		_focus_plot(current_plot))
	_hud.plot_added.connect(func(sid: String) -> void:
		var p := world.add_plot(sid)
		current_plot = p
		_hud.rebuild_plot_list()
		_focus_plot(p))
	_hud.command_entered.connect(_run_command)
	_hud.upgrade_requested.connect(func(id: int) -> void:
		var err := world.upgrade(current_plot, id)
		if not err.is_empty():
			_hud.toast(err)
			sound.play("fehler")
		else:
			sound.play("upgrade")
		_hud.refresh())
	_hud.dock_product_chosen.connect(func(id: int, prod: String) -> void:
		current_plot.sim.set_dock_product(id, prod))
	_hud.dock_pallets_toggled.connect(func(id: int, on: bool) -> void:
		current_plot.sim.set_dock_pallets(id, on))
	_hud.link_requested.connect(func(exit_id: int, pid: int, entry_id: int) -> void:
		var err := world.link_docks(current_plot, exit_id, world.plot_by_id(pid), entry_id)
		_hud.toast(err if not err.is_empty() else "Docks gekoppelt"))
	_hud.unlink_requested.connect(func(id: int) -> void:
		world.unlink_dock(current_plot, id)
		_hud.toast("Kopplung gelöst"))
	_hud.forklift_job_chosen.connect(func(id: int, src: String, dst: String) -> void:
		var wh := current_plot.sim.warehouse
		for f: SimForklift in wh.forklifts:
			if f.id == id:
				var err := wh.set_job(f, src, dst)
				if not err.is_empty():
					_hud.toast(err)
		_hud.refresh())
	_hud.problem_clicked.connect(jump_to)
	_hud.sell_requested.connect(func(prod: String, count: int, fl: int, rack: int) -> void:
		_hud.toast(sell(prod, count, fl, rack)))
	_hud.settings_changed.connect(func() -> void:
		apply_settings()
		settings.save())
	_hud.save_requested.connect(func() -> void: _hud.toast(save_game()))
	_hud.load_requested.connect(func() -> void: _hud.toast(load_game()))
	_hud.floor_step_requested.connect(func(d: int) -> void: set_floor(current_plot.current_floor + d))
	_hud.floor_add_requested.connect(func(office: bool) -> void:
		var err := world.add_floor(current_plot, office)
		if not err.is_empty():
			_hud.toast(err)
			sound.play("fehler")
			return
		sound.play("stockwerk")
		set_floor(current_plot.floors.size() - 1)
		_hud.toast("%s gebaut%s" % [FactoryPlot.floor_name(current_plot.current_floor), " (Büro, eingerichtet)" if office else ""]))
	_hud.floor_remove_requested.connect(func() -> void:
		var err := world.remove_top_floor(current_plot)
		_hud.toast(err if not err.is_empty() else "Oberstes Stockwerk abgerissen")
		_on_plots_changed()
		set_floor(current_plot.current_floor)
		_focus_plot(current_plot))
	_hud.vertical_dir_chosen.connect(func(c: Vector2i, up: bool) -> void:
		var v := current_plot.vertical_at(current_plot.current_floor, c)
		if not v.is_empty():
			current_plot.set_vertical_up(v, up)
		_hud.refresh())
	_hud.blueprint_save_requested.connect(func(n: String) -> void:
		world.blueprints.put(world.capture_blueprint(current_plot, n))
		_hud.toast("Blueprint \"%s\" gespeichert. Platzieren über + Fabrik." % n))
	_hud.blueprint_place_requested.connect(func(n: String) -> void:
		var err: Array[String] = []
		var p := world.place_blueprint(world.blueprints.get_layout(n), err)
		if p == null:
			_hud.toast(err[0])
			return
		if not err.is_empty():
			_hud.toast(err[0])
		current_plot = p
		_hud.rebuild_plot_list()
		_focus_plot(p))
	_hud.flush_requested.connect(func(c: Vector2i) -> void:
		current_plot.sim.flush_net_at(c)
		_hud.toast("Rohrnetz geleert"))


func _on_plots_changed() -> void:
	for p: FactoryPlot in world.plots:
		var list: Array = _views.get(p.id, [])
		while list.size() > p.floors.size():
			(list.pop_back() as Node).queue_free()
		while list.size() < p.floors.size():
			var v := PlotView.new()
			add_child(v)
			v.setup(world, p, list.size())
			v.set_edit_tint(p.edit_mode)
			list.append(v)
		_views[p.id] = list
	_update_floor_views()
	if _hud:
		_hud.rebuild_plot_list()


## Shows each plot's floors up to the one being edited; the ones above
## are hidden so the current floor is fully visible.
func _update_floor_views() -> void:
	for p: FactoryPlot in world.plots:
		for v: PlotView in _views.get(p.id, []):
			v.visible = v.floor_idx <= p.current_floor


func _set_tint(p: FactoryPlot) -> void:
	for v: PlotView in _views.get(p.id, []):
		v.set_edit_tint(p.edit_mode)


## Height of the floor being edited in the current plot (metres).
func floor_y() -> float:
	return current_plot.current_floor * PlotView.floor_height(_reg) if current_plot else 0.0


## Switches the current plot to floor [param f] (clamped).
func set_floor(f: int) -> void:
	var nf := clampi(f, 0, current_plot.floors.size() - 1)
	if nf == current_plot.current_floor:
		return
	current_plot.current_floor = nf
	selection = {}
	_update_floor_views()
	_rig.focus(Vector3(_rig.position.x, floor_y(), _rig.position.z))
	_update_ghost()
	_hud.refresh()


func _focus_plot(p: FactoryPlot) -> void:
	var center := Vector3((p.origin.x + p.sim.size.x * 0.5) * CELL, p.current_floor * PlotView.floor_height(_reg), (p.origin.y + p.sim.size.y * 0.5) * CELL)
	_rig.focus(center, p.sim.size.x * CELL * 1.35)


func set_tool(kind: String, def_id: String) -> void:
	tool_kind = kind
	tool_def = def_id
	if kind == "build" and not current_plot.edit_mode:
		_hud.toast("Bauen nur im Edit-Modus (Tab)")
		tool_kind = "select"
		tool_def = ""
	_update_ghost()


func toggle_mode() -> void:
	current_plot.edit_mode = not current_plot.edit_mode
	_set_tint(current_plot)
	if not current_plot.edit_mode and tool_kind == "build":
		set_tool("select", "")
	_hud.refresh()


func _on_action(a: String) -> void:
	match a:
		"rotate":
			rotation_idx = (rotation_idx + 1) % 4
			sound.play("drehen")
			_update_ghost()
		"toggle_mode":
			if not _hud.console_open():
				toggle_mode()
		"toggle_pause":
			world.paused = not world.paused
		"tool_demolish":
			set_tool("demolish", "")
		"tool_belt":
			set_tool("build", "foerderband")
		"tool_pipe":
			set_tool("build", "rohrleitung")
		"tool_track":
			set_tool("build", "staplerweg")
		"floor_up":
			set_floor(current_plot.current_floor + 1)
		"floor_down":
			set_floor(current_plot.current_floor - 1)
		"tool_select":
			set_tool("select", "")
			selection = {}
		"toggle_console":
			_hud.toggle_console()
		"toggle_help":
			_hud.toggle_help()
		"toggle_roof":
			_hud.toggle_roof()
		"speed_1", "speed_2", "speed_4":
			world.speed = int(a.split("_")[1])
			world.paused = false
	_router.enabled = not _hud.console_open()


func _run_command(line: String) -> void:
	var cmd := line.strip_edges().split(" ")[0].to_lower()
	if cmd == "/save" or cmd == "/load":
		var msg := save_game() if cmd == "/save" else load_game()
		_hud.log_line(msg)
		_hud.toast(msg)
		return
	var local := current_plot.to_local(_hover_world) if _hover_valid else Vector2i(-1, -1)
	_console.focus_plot = null
	var out := _console.run(line, current_plot, local)
	_hud.log_line(out)
	_on_plots_changed()
	if _console.focus_plot != null:
		current_plot = _console.focus_plot
		selection = {}
		_hud.rebuild_plot_list()
		_focus_plot(current_plot)
		_hud.refresh()


## Machine under the mouse (for the tooltip), or null.
func hover_machine() -> SimMachine:
	if not _hover_valid or tool_kind == "build":
		return null
	return current_plot.sim.machine_at(current_plot.to_local(_hover_world))


func _cell_at(screen: Vector2) -> Variant:
	var gp: Variant = _rig.ground_point(screen, floor_y())
	if gp == null:
		return null
	var p: Vector3 = gp
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func _on_hover(screen: Vector2) -> void:
	if _forced_hover:
		return
	if _hud.is_over_ui(screen):
		_hover_valid = false
		_update_ghost()
		return
	var c: Variant = _cell_at(screen)
	_hover_valid = false
	if c != null:
		_hover_world = c
		var p := world.plot_at(c)
		if p != null:
			if p != current_plot and not _dragging:
				current_plot = p
				_hud.rebuild_plot_list()
			_hover_valid = p == current_plot
	_update_ghost()


func _update_ghost() -> void:
	if tool_kind != "build" or not _hover_valid:
		_ghost.visible = false
		return
	var local := current_plot.to_local(_hover_world)
	var fp := _reg.footprint(tool_def, rotation_idx)
	var err := current_plot.vertical_error(tool_def, local, current_plot.current_floor) if _reg.logistics_kind(tool_def) == "vertical" else current_plot.sim.placement_error(tool_def, local, rotation_idx)
	var cost := world.cost_of(tool_def)
	if err.is_empty() and not (world.freebuild or world.infinite_money) and world.money < cost:
		err = "Geld"
	_ghost.visible = true
	_ghost.position = Vector3((_hover_world.x + fp.x * 0.5) * CELL, floor_y(), (_hover_world.y + fp.y * 0.5) * CELL)
	var bm := _ghost_box.mesh as BoxMesh
	var h := 0.3 if _reg.logistics_kind(tool_def) in ["belt", "crossing", "pipe", "track", "forklift"] else 1.6
	bm.size = Vector3(fp.x * CELL - 0.1, h, fp.y * CELL - 0.1)
	_ghost_box.position.y = h * 0.5
	_ghost_box.material_override = VisualFactory.material(Color(UiTheme.OK, 0.45) if err.is_empty() else Color(UiTheme.BAD, 0.45), true, true)
	if _ghost_arrow:
		_ghost_arrow.queue_free()
	_ghost_arrow = null
	var kind := _reg.logistics_kind(tool_def)
	if kind == "pipe":
		_ghost_box.position.y = 1.15
	if kind in ["", "belt"]:
		_ghost_arrow = VisualFactory.arrow(rotation_idx, Color(1, 1, 1, 0.9), 1.0 if fp == Vector2i.ONE else 1.6)
		_ghost_arrow.position.y = h + 0.05
		_ghost.add_child(_ghost_arrow)


func _on_primary_pressed(screen: Vector2) -> void:
	if _hud.is_over_ui(screen) or not _hover_valid:
		return
	var local := current_plot.to_local(_hover_world)
	_dragging = true
	_last_drag_cell = local
	match tool_kind:
		"build":
			var kind := _reg.logistics_kind(tool_def)
			_drag_mode = kind if kind in ["belt", "pipe", "track"] else ""
			_try_build(local, rotation_idx)
		"demolish":
			_drag_mode = "demolish"
			_demolish(local)
		_:
			_drag_mode = ""
			_select(local)


func _on_primary_dragged(screen: Vector2) -> void:
	if not _dragging or _drag_mode.is_empty() or not _hover_valid:
		return
	var local := current_plot.to_local(_hover_world)
	if local == _last_drag_cell:
		return
	if _drag_mode == "demolish":
		_demolish(local)
		_last_drag_cell = local
		return
	if _drag_mode == "pipe" or _drag_mode == "track":
		# Pipe/track drag: walk cell by cell, no direction.
		while _last_drag_cell != local:
			var diff := local - _last_drag_cell
			_last_drag_cell += Vector2i(signi(diff.x), 0) if absi(diff.x) >= absi(diff.y) else Vector2i(0, signi(diff.y))
			_try_build(_last_drag_cell, 0)
		_update_ghost()
		return
	# Belt drag: walk cell by cell, pointing each belt toward the next one.
	while _last_drag_cell != local:
		var diff := local - _last_drag_cell
		var step := Vector2i(signi(diff.x), 0) if absi(diff.x) >= absi(diff.y) else Vector2i(0, signi(diff.y))
		var dir := FactorySim.DIRS.find(step)
		_set_belt_dir(_last_drag_cell, dir)
		_last_drag_cell += step
		rotation_idx = dir
		_try_build(_last_drag_cell, dir)
	_update_ghost()


func _set_belt_dir(local: Vector2i, dir: int) -> void:
	var b: SimBelt = current_plot.sim.belts.get(local)
	if b and b.dir != dir:
		current_plot.sim.remove_at(local)
		current_plot.sim.place("foerderband", local, dir)


func _try_build(local: Vector2i, rot: int) -> void:
	if current_plot.sim.belts.has(local) and _reg.logistics_kind(tool_def) == "belt":
		_set_belt_dir(local, rot)
		return
	if current_plot.sim.belts.has(local) and _reg.logistics_kind(tool_def) == "crossing":
		world.demolish(current_plot, local)   # a crossing replaces the belt it goes on
	if current_plot.sim.pipes.has(local) and _reg.logistics_kind(tool_def) == "pipe":
		return
	if current_plot.sim.tracks.has(local) and _reg.logistics_kind(tool_def) == "track":
		return
	var err := world.build(current_plot, tool_def, local, rot)
	if err.is_empty():
		sound.play(build_sound(_reg.logistics_kind(tool_def)))
		_hud.note_built(tool_def)
	var quiet := (_drag_mode in ["belt", "pipe", "track"]) and not err.begins_with("Nicht genug") and not err.contains("mischen")
	if not err.is_empty() and not quiet:
		_hud.toast(err)
		sound.play("fehler")


## Sound for placing a buildable of logistics kind [param kind] ("" = machine).
static func build_sound(kind: String) -> String:
	match kind:
		"belt", "crossing", "track":
			return "band_legen"
		"pipe":
			return "rohr_legen"
	return "bauen"


func _demolish(local: Vector2i) -> void:
	if not current_plot.edit_mode:
		_hud.toast("Abreissen nur im Edit-Modus (Tab)")
		return
	if not world.demolish(current_plot, local).is_empty():
		sound.play("abreissen")
	selection = {}


func _on_secondary_clicked(screen: Vector2) -> void:
	if _hud.is_over_ui(screen) or not _hover_valid:
		return
	if tool_kind == "build":
		set_tool("select", "")
		return
	_demolish(current_plot.to_local(_hover_world))


func _select(local: Vector2i) -> void:
	var occ: Dictionary = current_plot.sim.occupancy.get(local, {})
	var fl := current_plot.sim.warehouse.forklift_at(local)
	if fl != null:
		selection = {"kind": "forklift", "id": fl.id}
		_hud.refresh()
		return
	match occ.get("kind", ""):
		"machine", "dock", "converter", "rack":
			selection = {"kind": occ["kind"], "id": occ["id"]}
		_:
			if current_plot.sim.pipes.has(local):
				selection = {"kind": "pipe", "cell": local}
			else:
				selection = {}
	_hud.refresh()


func _process(delta: float) -> void:
	world.tick(delta)
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 1.0
		_scan_problems()
	_autosave_t += delta
	if _autosave_t >= float(_reg.bal("save", "autosave_s", 300.0)):
		_autosave_t = 0.0
		var err := SaveGame.save_to(world, save_path)
		_hud.toast("Automatisch gespeichert" if err.is_empty() else err)


## Applies volumes, window mode and shadows from [member settings].
func apply_settings() -> void:
	sound.apply_volumes()
	if _sun:
		_sun.shadow_enabled = settings.shadows
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and (settings.fullscreen or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN):
			DisplayServer.window_set_mode(want)


## Updates the notification list; new problems sound the alarm (unless
## muted), and a plot's first delivery of a product plays a chime.
func _scan_problems() -> void:
	var fresh := problems.scan(world, Time.get_ticks_msec() / 1000.0)
	for e: Dictionary in fresh:
		if int(e["sev"]) >= 2 and settings.alarm_on(String(e["kind"])):
			sound.play("alarm")
			break
	_hud.set_problems(problems.items)
	for p: FactoryPlot in world.plots:
		for d: SimDock in p.ground().docks.values():
			if d.is_input or d.vertical:
				continue
			for prod: String in d.delivered:
				var key := "%d|%s" % [p.id, prod]
				if not _delivered_seen.has(key):
					_delivered_seen[key] = true
					sound.play("lieferung")
					_hud.toast("Erste Lieferung: %s aus %s" % [_reg.display_name(prod), p.name])


## Goes to the place of a notification: plot, floor, selection, camera.
func jump_to(e: Dictionary) -> void:
	var p := world.plot_by_id(int(e.get("plot_id", -1)))
	if p == null:
		return
	current_plot = p
	_hud.rebuild_plot_list()
	set_floor(int(e.get("floor", 0)))
	var c: Vector2i = e.get("cell", Vector2i.ZERO)
	_select(c)
	_rig.focus(Vector3((p.origin.x + c.x + 0.5) * CELL, floor_y(), (p.origin.y + c.y + 0.5) * CELL), 30.0)


## Händler-Notausgang: sells pallets of [param prod] from the racks of the
## current plot. Returns the text for the toast.
func sell(prod: String, count: int = -1, fl: int = -1, rack: int = -1) -> String:
	var r: Array = world.sell_pallets(current_plot, prod, count, fl, rack)
	if int(r[0]) == 0:
		sound.play("fehler")
		return "Keine freien Paletten %s im Lager" % _reg.display_name(prod)
	sound.play("verkauf")
	return "%d %s %s verkauft: +%s" % [int(r[0]), "Palette" if int(r[0]) == 1 else "Paletten", _reg.display_name(prod), WorldSim.format_money(float(r[1]))]


## Saves the test area. Returns the text for the toast.
func save_game() -> String:
	_autosave_t = 0.0
	var err := SaveGame.save_to(world, save_path)
	return "Spiel gespeichert" if err.is_empty() else err


## Loads the saved test area and rebuilds the views. Returns the toast text.
func load_game() -> String:
	if not SaveGame.exists(save_path):
		return "Noch kein Spielstand gespeichert"
	for list: Array in _views.values():
		for v: Node in list:
			v.queue_free()
	_views.clear()
	selection = {}
	set_tool("select", "")
	var err := SaveGame.load_from(world, save_path)
	_delivered_seen.clear()
	for p: FactoryPlot in world.plots:
		for d: SimDock in p.ground().docks.values():
			for prod: String in d.delivered:
				_delivered_seen["%d|%s" % [p.id, prod]] = true
	if world.plots.is_empty():
		current_plot = world.add_plot(_reg.start_plot)
	current_plot = world.plots[0]
	_on_plots_changed()
	_focus_plot(current_plot)
	_hud.refresh()
	return "Spielstand geladen" if err.is_empty() else "Geladen, aber: " + err


func _apply_cmdline() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--demo" or a.begins_with("--demo="):
			var which := a.split("=")[1] if a.contains("=") else "stahl"
			if which == "musterhalle" and current_plot.sim.size.x < 30:
				current_plot = world.add_plot("gross")
				_hud.rebuild_plot_list()
				_focus_plot(current_plot)
			world.freebuild = true
			_run_command("/demo " + which.replace(":", " "))
			world.freebuild = false
		elif a == "--live":
			for p: FactoryPlot in world.plots:
				p.edit_mode = false
				_set_tint(p)
			if tool_kind == "build":
				set_tool("select", "")
		elif a.begins_with("--run="):
			var secs := float(a.split("=")[1])
			var steps := int(secs / 0.05)
			for i in steps:
				world.advance(0.05)
		elif a.begins_with("--select="):
			var xy := a.split("=")[1].split(",")
			_select(Vector2i(int(xy[0]), int(xy[1])))
		elif a.begins_with("--cmd="):
			_run_command(a.substr(6))
		elif a.begins_with("--focus="):
			var f := a.split("=")[1].split(",")
			var fc := current_plot.origin + Vector2i(int(f[0]), int(f[1]))
			_rig.focus(Vector3((fc.x + 0.5) * CELL, floor_y(), (fc.y + 0.5) * CELL), float(f[2]) if f.size() > 2 else 30.0)
		elif a.begins_with("--floor="):
			set_floor(int(a.split("=")[1]))
		elif a.begins_with("--category="):
			_hud.select_category(a.split("=")[1])
		elif a == "--problems":
			_scan_problems()
			_hud.open_problems()
		elif a == "--settings":
			_hud.open_settings()
		elif a == "--trader":
			_hud.open_trader()
		elif a == "--bottlenecks":
			world.show_bottlenecks = true
		elif a == "--debugstats":
			world.show_debugstats = true
		elif a == "--noroof":
			PlotView.show_roof = false
		elif a == "--keys":
			_hud.toggle_help.call_deferred()
		elif a.begins_with("--card="):
			_hud.show_card_for(a.split("=")[1])
		elif a == "--console":
			_hud.toggle_console()
			_hud.log_line(_console.run("/help", current_plot, Vector2i(-1, -1)))
		elif a.begins_with("--tool="):
			set_tool("build", a.split("=")[1])
			_forced_hover = true
			_hover_world = current_plot.origin + Vector2i(8, 12)
			_hover_valid = true
			_update_ghost()
