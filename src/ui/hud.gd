class_name Hud
extends CanvasLayer
## All screen UI: top bar, build menu, info/stats panel, hover tooltip and the
## debug console. Reads game state, sends intents back as signals.

signal tool_chosen(kind: String, def_id: String)
signal mode_toggled
signal speed_chosen(speed: int)
signal pause_toggled
signal plot_chosen(index: int)
signal plot_added(size_id: String)
signal command_entered(line: String)
signal dock_product_chosen(dock_id: int, product: String)
signal upgrade_requested(machine_id: int)
signal dock_pallets_toggled(dock_id: int, on: bool)
signal flush_requested(cell: Vector2i)
signal link_requested(exit_id: int, plot_id: int, entry_id: int)
signal unlink_requested(dock_id: int)
signal blueprint_save_requested(name: String)
signal blueprint_place_requested(name: String)
signal forklift_job_chosen(forklift_id: int, src_key: String, dst_key: String)
signal save_requested
signal problem_clicked(problem: Dictionary)
signal settings_changed
signal load_requested
signal floor_step_requested(delta: int)
signal floor_add_requested
signal floor_remove_requested
signal vertical_dir_chosen(cell: Vector2i, up: bool)

var game: Node   ## Main; read-only access to world, current plot, selection, tool
var _root: Control
var _plot_select: OptionButton
var _top_holder: CenterContainer
var _mode_btn: Button
var _speed_btns: Dictionary = {}
var _pause_btn: Button
var _money_lbl: Label
var _time_lbl: Label
var _build_box: VBoxContainer
var _tool_btns: Dictionary = {}   ## key -> Button
var _fixed_tool_btns: Dictionary = {}
var _search: LineEdit
var _category: OptionButton
var _categories: Array[String] = []
var _list: VBoxContainer
var _info_title: Label
var _info_text: RichTextLabel
var _info_spark: Sparkline
var _info_extra: VBoxContainer
var _tooltip: PanelContainer
var _tooltip_text: RichTextLabel
var _tooltip_spark: Sparkline
var _console: PanelContainer
var _console_log: RichTextLabel
var _console_input: LineEdit
var _hint: Label
var _toast: Label
var _toast_t := 0.0
var _refresh_t := 0.0
var _extra_key := ""
var _floor_lbl: Label
var _recent: Array[String] = []   ## last placed def ids, newest first
var _problems_btn: Button
var _problems_panel: PanelContainer
var _problems_box: VBoxContainer
var _problems_sig := ""
var _settings_panel: PanelContainer
var _floor_up: Button
var _floor_down: Button
var _floor_add: Button
var _floor_remove: Button


func setup(g: Node) -> void:
	game = g
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.make()
	add_child(_root)
	_build_top_bar()
	_build_build_menu()
	_build_info_panel()
	_build_floor_panel()
	_build_problems_panel()
	_build_settings_panel()
	_build_tooltip()
	_build_console()
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	_hint.add_theme_font_size_override("font_size", 13)
	# Readable on the light hall floor too.
	_hint.add_theme_color_override("font_outline_color", Color(0.08, 0.1, 0.12, 0.9))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position = Vector2(16, -30)
	_hint.text = "Linksklick bauen/auswählen · Ziehen = Band/Rohr/Strecke legen · B Band · P Rohr · T Stapler-Strecke · R drehen · Rechtsklick abreissen · Rechts-Ziehen schwenken · Mitte/Shift+Rechts drehen · Rad zoomen · Tab Live/Edit · Bild auf/ab Stockwerk · F1 oder ^ Konsole"
	_root.add_child(_hint)
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -28
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 70
	_toast.add_theme_color_override("font_color", UiTheme.WAIT)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_left = -300
	_toast.offset_right = 300
	_root.add_child(_toast)
	rebuild_plot_list()


func _panel(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	return p


func _button(text: String, toggle: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.focus_mode = Control.FOCUS_NONE
	return b


func _build_top_bar() -> void:
	var holder := CenterContainer.new()
	holder.anchor_left = 0.0
	holder.anchor_right = 1.0
	holder.offset_top = 12
	holder.offset_left = 300
	holder.offset_right = -340
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(holder)
	_top_holder = holder
	var p := _panel(holder)
	var h := HBoxContainer.new()
	p.add_child(h)
	_plot_select = OptionButton.new()
	_plot_select.focus_mode = Control.FOCUS_NONE
	_plot_select.fit_to_longest_item = false
	_plot_select.custom_minimum_size.x = 150
	_plot_select.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_plot_select.item_selected.connect(func(i: int) -> void: plot_chosen.emit(i))
	h.add_child(_plot_select)
	var add := MenuButton.new()
	add.text = "+ Fabrik"
	add.flat = false
	add.focus_mode = Control.FOCUS_NONE
	add.about_to_popup.connect(func() -> void: _fill_add_menu(add.get_popup()))
	_fill_add_menu(add.get_popup())
	add.get_popup().index_pressed.connect(func(i: int) -> void:
		var key: String = add.get_popup().get_item_metadata(i)
		if key.begins_with("bp:"):
			blueprint_place_requested.emit(key.substr(3))
		else:
			plot_added.emit(key))
	h.add_child(add)
	h.add_child(VSeparator.new())
	_mode_btn = _button("Bearbeiten")
	_mode_btn.custom_minimum_size.x = 0
	_mode_btn.pressed.connect(func() -> void: mode_toggled.emit())
	h.add_child(_mode_btn)
	h.add_child(VSeparator.new())
	_pause_btn = _button("Pause", true)
	_pause_btn.pressed.connect(func() -> void: pause_toggled.emit())
	h.add_child(_pause_btn)
	for s: int in [1, 2, 4]:
		var b := _button("%dx" % s, true)
		b.pressed.connect(func() -> void: speed_chosen.emit(s))
		_speed_btns[s] = b
		h.add_child(b)
	h.add_child(VSeparator.new())
	_money_lbl = Label.new()
	_money_lbl.custom_minimum_size.x = 90
	h.add_child(_money_lbl)
	_time_lbl = Label.new()


## "+ Fabrik": empty plots by size, then every saved blueprint.
func _fill_add_menu(pm: PopupMenu) -> void:
	pm.clear()
	var reg: DataRegistry = game.world.reg
	for sid in reg.plot_order:
		var ps: Dictionary = reg.plot_sizes[sid]
		pm.add_item("Leer: %s %d×%d" % [ps["name"], int(ps["size"][0]), int(ps["size"][1])])
		pm.set_item_metadata(pm.item_count - 1, sid)
	var names: Array[String] = game.world.blueprints.names()
	if not names.is_empty():
		pm.add_separator("Blueprints")
		for n in names:
			var layout: Dictionary = game.world.blueprints.get_layout(n)
			pm.add_item("%s  ·  %s" % [n, WorldSim.format_money(Blueprint.cost(reg, layout))])
			pm.set_item_metadata(pm.item_count - 1, "bp:" + n)


func _build_build_menu() -> void:
	var p := _panel(_root)
	p.anchor_bottom = 1.0
	p.offset_left = 12
	p.offset_top = 12
	p.offset_right = 302
	p.offset_bottom = -40
	var v := VBoxContainer.new()
	p.add_child(v)
	_build_box = v
	var title := Label.new()
	title.text = "Bauen"
	title.add_theme_font_size_override("font_size", 18)
	v.add_child(title)
	var tools := HBoxContainer.new()
	v.add_child(tools)
	for t: Array in [["select", "Auswählen"], ["demolish", "Abreissen"]]:
		var b := _button(t[1], true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kind: String = t[0]
		b.pressed.connect(func() -> void: tool_chosen.emit(kind, ""))
		tools.add_child(b)
		_fixed_tool_btns[kind + ":"] = b
	_search = LineEdit.new()
	_search.placeholder_text = "Suchen (Maschine oder Produkt)"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _fill_build_list())
	v.add_child(_search)
	_category = OptionButton.new()
	_category.focus_mode = Control.FOCUS_NONE
	_category.add_item("Logistik & Docks")
	var reg: DataRegistry = game.world.reg
	_categories = ["__logistik"]
	for id in reg.machine_order:
		var c: String = reg.machines[id].get("category", "Maschinen")
		if not _categories.has(c):
			_categories.append(c)
			_category.add_item(c)
	_category.add_item("Alle Maschinen")
	_categories.append("__alle")
	_category.item_selected.connect(func(_i: int) -> void: _fill_build_list())
	v.add_child(_category)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_fill_build_list()


## Shows the build list of a category by its display name (used by --category).
func select_category(name: String) -> void:
	var i := _categories.find(name)
	if i >= 0:
		_category.select(i)
		_fill_build_list()


## Rebuilds the machine list from the category and the search text.
func _fill_build_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	_tool_btns = _fixed_tool_btns.duplicate()
	var reg: DataRegistry = game.world.reg
	var q := _search.text.strip_edges().to_lower()
	var cat: String = _categories[_category.selected]
	if q.is_empty() and not _recent.is_empty():
		_section(_list, "Zuletzt verwendet")
		for id: String in _recent:
			_add_tool_button(_list, "build", id, reg.display_name(id))
	if q.is_empty() and cat == "__logistik":
		var keys := {"belt": " (B)", "pipe": " (P)", "track": " (T)"}
		var last_cat := ""
		for id: String in reg.logistics:
			var lcat := String(reg.logistics[id].get("category", "Logistik"))
			if lcat != last_cat:
				_section(_list, lcat)
				last_cat = lcat
			_add_tool_button(_list, "build", id, reg.display_name(id) + String(keys.get(reg.logistics_kind(id), "")))
		_section(_list, "Docks")
		for id in reg.dock_order:
			_add_tool_button(_list, "build", id, reg.display_name(id))
		return
	var stage_names := {"1": "Stufe 1", "2": "Stufe 2", "3": "Stufe 3", "4": "Stufe 4", "final": "Endmontage"}
	var last_stage := ""
	for id in reg.machine_order:
		var def: Dictionary = reg.machines[id]
		if not q.is_empty():
			if not _matches(id, q):
				continue
		elif cat != "__alle" and def.get("category", "") != cat:
			continue
		var st := String(def.get("stage", ""))
		if st != last_stage and q.is_empty():
			_section(_list, stage_names.get(st, st))
			last_stage = st
		_add_tool_button(_list, "build", id, reg.display_name(id))


## Remembers a placed building for the "Zuletzt verwendet" row (6 entries).
func note_built(def_id: String) -> void:
	if not _recent.is_empty() and _recent[0] == def_id:
		return
	_recent.erase(def_id)
	_recent.push_front(def_id)
	if _recent.size() > 6:
		_recent.resize(6)
	_fill_build_list()


## Search hit on the machine name or any product it uses or makes.
func _matches(id: String, q: String) -> bool:
	var reg: DataRegistry = game.world.reg
	if reg.display_name(id).to_lower().contains(q):
		return true
	var recipe: Dictionary = reg.machines[id]["recipe"]
	for key: String in ["inputs", "outputs"]:
		for slot: String in recipe[key]:
			if reg.slot_name(slot).to_lower().contains(q):
				return true
	return false


func _section(v: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	v.add_child(l)


func _add_tool_button(v: VBoxContainer, kind: String, def_id: String, text: String) -> void:
	var reg: DataRegistry = game.world.reg
	var b := _button("%s  ·  %s" % [text, WorldSim.format_money(game.world.cost_of(def_id))], true)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(func() -> void: tool_chosen.emit(kind, def_id))
	if reg.machines.has(def_id):
		var rates: Dictionary = reg.machine_target_rates(def_id)
		var recipe: Dictionary = reg.machines[def_id]["recipe"]
		var ins: Array[String] = []
		for slot: String in recipe["inputs"]:
			ins.append("%d%s %s" % [int(recipe["inputs"][slot]), reg.unit(slot), reg.slot_name(slot)])
		var outs: Array[String] = []
		for pid: String in rates:
			outs.append("%.1f%s %s/min" % [float(rates[pid]), reg.unit(pid), reg.display_name(pid)])
		var fp := reg.footprint(def_id, 0)
		b.tooltip_text = "%s → %s\nZyklus %.1f s · Grösse %d×%d Zellen" % [" + ".join(ins), ", ".join(outs), float(recipe["craft_time"]), fp.x, fp.y]
		if reg.needs_pipes(def_id):
			b.tooltip_text += "\nFlüssigkeiten (L) kommen und gehen über Rohrleitungen an der Maschine."
	elif reg.logistics.has(def_id):
		b.tooltip_text = String(_LOGISTICS_TIPS.get(def_id, _LOGISTICS_TIPS.get(reg.logistics_kind(def_id), "")))
	v.add_child(b)
	_tool_btns[kind + ":" + def_id] = b


const _LOGISTICS_TIPS := {
	"belt": "Trägt Stücke und Paletten in Pfeilrichtung. Ziehen legt eine Strecke.",
	"crossing": "Zwei Bänder kreuzen sich: die Ware fährt geradeaus weiter, in jeder Richtung. Etwas langsamer als ein Band.",
	"pipe": "Rohrleitung für Flüssigkeiten. Berührende Rohre bilden ein Netz mit einer Flüssigkeit. Läuft auch über Bänder. Lange Netze verlieren Durchfluss.",
	"palletizer": "Packt Stücke vom Band zu einer Palette. Docks verladen Paletten in eigener Rate.",
	"unpacker": "Löst Paletten vom Band in Einzelstücke auf.",
	"liquid_palletizer": "Füllt Flüssigkeit aus dem angrenzenden Rohr in eine Tank-Palette.",
	"liquid_unpacker": "Leert Tank-Paletten vom Band in das angrenzende Rohr.",
	"track": "Fahrweg für Gabelstapler (beide Richtungen). Ziehen legt eine Strecke. Docks, Regale, Palettierer und Entpacker neben der Strecke werden angefahren.",
	"decor": "Reine Deko ohne Funktion (Büro, Hof). Belegt nur ihre Zellen, R dreht.",
	"rack": "Palettenregal mit 8 Plätzen für beliebige Paletten. Stapler erreichen es von einer angrenzenden Strecke.",
	"vertikalband": "Bringt Stückgut ins Stockwerk darüber (oder, umgestellt, herunter). Band hinein auf der einen Seite, Band hinaus auf der anderen. Braucht ein Stockwerk darüber.",
	"lastenaufzug": "Fährt Paletten ins Stockwerk darüber (oder herunter). Paletten kommen per Band oder Stapler, oben holt sie ein Band oder ein Stapler ab.",
	"steigleitung": "Pumpt Flüssigkeit aus dem Rohrnetz an diesem Ende ins Rohrnetz im Stockwerk darüber (oder herunter).",
	"forklift": "Gabelstapler, auf eine Strecke stellen. Danach anklicken und einstellen, wo er abholt (Eingangs-Dock, Palettierer, Regale) und wohin er bringt (Regale, Ausgangs-Dock, Entpacker). Ohne Auftrag steht er.",
}


## Floor switcher (concept: two arrow buttons) plus adding and removing
## the top floor, bottom right.
func _build_floor_panel() -> void:
	var p := _panel(_root)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_right = -12
	p.offset_bottom = -40
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var h := HBoxContainer.new()
	p.add_child(h)
	_problems_btn = _button("Meldungen", true)
	_problems_btn.tooltip_text = "Alle Probleme in laufenden Fabriken, das wichtigste zuerst. Klick auf eine Meldung springt hin."
	_problems_btn.toggled.connect(func(on: bool) -> void: _problems_panel.visible = on)
	h.add_child(_problems_btn)
	var st := _button("Einstellungen", true)
	st.toggled.connect(func(on: bool) -> void: _settings_panel.visible = on)
	h.add_child(st)
	h.add_child(VSeparator.new())
	var sv := _button("Speichern")
	sv.tooltip_text = "Spielstand speichern (läuft auch automatisch alle 5 Minuten)"
	sv.pressed.connect(func() -> void: save_requested.emit())
	h.add_child(sv)
	var ld := _button("Laden")
	ld.tooltip_text = "Gespeicherten Spielstand laden (ersetzt das Testareal)"
	ld.pressed.connect(func() -> void: load_requested.emit())
	h.add_child(ld)
	h.add_child(VSeparator.new())
	_floor_down = _button("▼")
	_floor_down.tooltip_text = "Ein Stockwerk tiefer (Bild ab)"
	_floor_down.pressed.connect(func() -> void: floor_step_requested.emit(-1))
	h.add_child(_floor_down)
	_floor_lbl = Label.new()
	_floor_lbl.tooltip_text = "Stockwerk"
	_floor_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	_floor_lbl.custom_minimum_size.x = 64
	_floor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(_floor_lbl)
	_floor_up = _button("▲")
	_floor_up.tooltip_text = "Ein Stockwerk höher (Bild auf)"
	_floor_up.pressed.connect(func() -> void: floor_step_requested.emit(1))
	h.add_child(_floor_up)
	h.add_child(VSeparator.new())
	_floor_add = _button("+ Stockwerk")
	_floor_add.pressed.connect(func() -> void: floor_add_requested.emit())
	h.add_child(_floor_add)
	_floor_remove = _button("−")
	_floor_remove.tooltip_text = "Oberstes Stockwerk abreissen (nur wenn leer)"
	_floor_remove.pressed.connect(func() -> void: floor_remove_requested.emit())
	h.add_child(_floor_remove)


## The notification list, above the bottom-right bar.
func _build_problems_panel() -> void:
	_problems_panel = _panel(_root)
	_problems_panel.anchor_left = 1.0
	_problems_panel.anchor_right = 1.0
	_problems_panel.anchor_top = 1.0
	_problems_panel.anchor_bottom = 1.0
	_problems_panel.offset_left = -560
	_problems_panel.offset_right = -12
	_problems_panel.offset_bottom = -96
	_problems_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_problems_panel.visible = false
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(530, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_problems_panel.add_child(sc)
	_problems_box = VBoxContainer.new()
	_problems_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_problems_box)


func open_problems() -> void:
	_problems_btn.button_pressed = true


## Shows [param items] (from Problems) in the list and on the button.
func set_problems(items: Array[Dictionary]) -> void:
	var worst := 0
	for e: Dictionary in items:
		worst = maxi(worst, int(e["sev"]))
	_problems_btn.text = "Meldungen (%d)" % items.size() if not items.is_empty() else "Meldungen"
	var col := UiTheme.BAD if worst >= 3 else (UiTheme.WAIT if worst == 2 else UiTheme.TEXT)
	_problems_btn.add_theme_color_override("font_color", col)
	var sig := ""
	for e: Dictionary in items:
		sig += String(e["key"]) + ";"
	if sig == _problems_sig:
		return
	_problems_sig = sig
	for c in _problems_box.get_children():
		c.queue_free()
	if items.is_empty():
		var l := Label.new()
		l.text = "Keine Probleme in laufenden Fabriken."
		l.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
		_problems_box.add_child(l)
	var sc := _problems_box.get_parent() as ScrollContainer
	sc.custom_minimum_size.y = clampf(items.size() * 44.0, 30.0, 320.0)
	for e: Dictionary in items.slice(0, 40):
		var sev := int(e["sev"])
		var b := _button("●  %s: %s" % [Problems.KINDS[e["kind"]], e["text"]])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_color_override("font_color", UiTheme.BAD if sev >= 3 else (UiTheme.WAIT if sev == 2 else UiTheme.TEXT_DIM))
		b.tooltip_text = String(e["text"])
		var prob := e
		b.pressed.connect(func() -> void: problem_clicked.emit(prob))
		_problems_box.add_child(b)


## The simple settings menu (volume, window, shadows, alarm kinds).
func _build_settings_panel() -> void:
	_settings_panel = _panel(_root)
	_settings_panel.anchor_left = 1.0
	_settings_panel.anchor_right = 1.0
	_settings_panel.anchor_top = 1.0
	_settings_panel.anchor_bottom = 1.0
	_settings_panel.offset_left = -332
	_settings_panel.offset_right = -12
	_settings_panel.offset_bottom = -96
	_settings_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_settings_panel.visible = false
	var s: GameSettings = game.settings
	var v := VBoxContainer.new()
	_settings_panel.add_child(v)
	var title := Label.new()
	title.text = "Einstellungen"
	title.add_theme_font_size_override("font_size", 18)
	v.add_child(title)
	for row: Array in [["Effekte", "effects"], ["Musik", "music"]]:
		var h := HBoxContainer.new()
		var l := Label.new()
		l.text = row[0]
		l.custom_minimum_size.x = 80
		h.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = float(s.get(row[1]))
		sl.focus_mode = Control.FOCUS_NONE
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size.x = 180
		var prop: String = row[1]
		sl.value_changed.connect(func(val: float) -> void:
			s.set(prop, val)
			settings_changed.emit())
		h.add_child(sl)
		v.add_child(h)
	for row: Array in [["Vollbild", "fullscreen"], ["Schatten", "shadows"]]:
		var cb := CheckButton.new()
		cb.text = row[0]
		cb.focus_mode = Control.FOCUS_NONE
		cb.button_pressed = bool(s.get(row[1]))
		var prop: String = row[1]
		cb.toggled.connect(func(on: bool) -> void:
			s.set(prop, on)
			settings_changed.emit())
		v.add_child(cb)
	var al := Label.new()
	al.text = "Alarm-Ton bei"
	al.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	v.add_child(al)
	for kind: String in Problems.KINDS:
		var cb := CheckBox.new()
		cb.text = Problems.KINDS[kind]
		cb.focus_mode = Control.FOCUS_NONE
		cb.button_pressed = s.alarm_on(kind)
		var k := kind
		cb.toggled.connect(func(on: bool) -> void:
			if on:
				s.muted_alarms.erase(k)
			else:
				s.muted_alarms[k] = true
			settings_changed.emit())
		v.add_child(cb)


func _refresh_floor_panel(plot: FactoryPlot) -> void:
	var w: WorldSim = game.world
	var n := plot.floors.size()
	_floor_lbl.text = "%s / %d" % [FactoryPlot.floor_name(plot.current_floor), n]
	_floor_up.disabled = plot.current_floor >= n - 1
	_floor_down.disabled = plot.current_floor <= 0
	var max_f := int(w.reg.bal("floors", "max", 4))
	_floor_add.disabled = not plot.edit_mode or n >= max_f
	_floor_add.tooltip_text = "Neues Stockwerk obendrauf: %s" % WorldSim.format_money(w.floor_cost(plot))
	_floor_remove.disabled = not plot.edit_mode or n <= 1


func _build_info_panel() -> void:
	var p := _panel(_root)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.offset_left = -332
	p.offset_right = -12
	p.offset_top = 12
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	p.add_child(v)
	_info_title = Label.new()
	_info_title.add_theme_font_size_override("font_size", 18)
	v.add_child(_info_title)
	_info_text = RichTextLabel.new()
	_info_text.bbcode_enabled = true
	_info_text.fit_content = true
	_info_text.scroll_active = false
	_info_text.custom_minimum_size = Vector2(300, 0)
	_info_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_info_text)
	_info_spark = Sparkline.new()
	_info_spark.custom_minimum_size = Vector2(300, 60)
	v.add_child(_info_spark)
	_info_extra = VBoxContainer.new()
	v.add_child(_info_extra)


func _build_tooltip() -> void:
	_tooltip = PanelContainer.new()
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.visible = false
	_root.add_child(_tooltip)
	var v := VBoxContainer.new()
	_tooltip.add_child(v)
	_tooltip_text = RichTextLabel.new()
	_tooltip_text.bbcode_enabled = true
	_tooltip_text.fit_content = true
	_tooltip_text.scroll_active = false
	_tooltip_text.custom_minimum_size = Vector2(210, 0)
	_tooltip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_tooltip_text)
	_tooltip_spark = Sparkline.new()
	_tooltip_spark.custom_minimum_size = Vector2(210, 34)
	_tooltip_spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_tooltip_spark)


func _build_console() -> void:
	_console = PanelContainer.new()
	_console.anchor_top = 1.0
	_console.anchor_bottom = 1.0
	_console.anchor_left = 0.0
	_console.anchor_right = 1.0
	_console.offset_left = 310
	_console.offset_right = -344
	_console.offset_top = -250
	_console.offset_bottom = -40
	_console.visible = false
	_root.add_child(_console)
	var v := VBoxContainer.new()
	_console.add_child(v)
	_console_log = RichTextLabel.new()
	_console_log.bbcode_enabled = true
	_console_log.scroll_following = true
	_console_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_console_log)
	_console_input = LineEdit.new()
	_console_input.placeholder_text = "/help"
	_console_input.text_submitted.connect(_on_console_submit)
	_console_input.gui_input.connect(_on_console_key)
	v.add_child(_console_input)
	log_line("[color=#9aa6b2]Debug-Konsole. /help zeigt alle Befehle.[/color]")


func _on_console_key(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		var k := e as InputEventKey
		if k.keycode in [KEY_F1, KEY_QUOTELEFT, KEY_ASCIICIRCUM, KEY_ESCAPE] or k.unicode == 94:
			toggle_console()
			_console_input.accept_event()


func _on_console_submit(line: String) -> void:
	_console_input.clear()
	if line.strip_edges().is_empty():
		return
	log_line("[color=#4fc3c9]> %s[/color]" % line)
	command_entered.emit(line)


func log_line(text: String) -> void:
	_console_log.append_text(text + "\n")


func console_open() -> bool:
	return _console.visible


func toggle_console() -> void:
	_console.visible = not _console.visible
	if _console.visible:
		_console_input.grab_focus.call_deferred()
		_console_input.clear.call_deferred()
	else:
		_console_input.release_focus()


func toast(text: String) -> void:
	_toast.text = text
	_toast_t = 2.5


func rebuild_plot_list() -> void:
	_plot_select.clear()
	for p: FactoryPlot in game.world.plots:
		_plot_select.add_item(p.name)
	var idx: int = game.world.plots.find(game.current_plot)
	if idx >= 0:
		_plot_select.select(idx)


func is_over_ui(pos: Vector2) -> bool:
	for c in _root.get_children():
		if c == _top_holder:
			for tc in _top_holder.get_children():
				if (tc as Control).get_global_rect().has_point(pos):
					return true
			continue
		if c is Control and (c as Control).visible and c != _hint and c != _toast and c != _tooltip:
			if (c as Control).get_global_rect().has_point(pos):
				return true
	return false


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = 0.25
		refresh()
	_update_tooltip()


## Updates every panel from the current game state.
func refresh() -> void:
	var w: WorldSim = game.world
	var plot: FactoryPlot = game.current_plot
	_money_lbl.text = "Geld unbegrenzt" if w.infinite_money else WorldSim.format_money(w.money)
	if w.freebuild and not w.infinite_money:
		_money_lbl.text += " (frei)"
	_time_lbl.text = _fmt_time(plot.sim.time) if plot else ""
	_mode_btn.text = ("Edit (Zeit steht)" if plot.edit_mode else "Live · %s" % _fmt_time(plot.sim.time)) if plot else ""
	_pause_btn.button_pressed = w.paused
	for s: int in _speed_btns:
		(_speed_btns[s] as Button).button_pressed = (not w.paused and w.speed == s)
	var tool_key: String = game.tool_kind + ":" + game.tool_def
	for k: String in _tool_btns:
		var b: Button = _tool_btns[k]
		if not is_instance_valid(b):
			continue
		b.button_pressed = (k == tool_key)
		b.disabled = plot == null or (not plot.edit_mode and k.begins_with("build"))
	if plot:
		_refresh_floor_panel(plot)
	_refresh_info()


func _fmt_time(t: float) -> String:
	var s := int(t)
	return "%02d:%02d" % [s / 60, s % 60]


func _refresh_info() -> void:
	var plot: FactoryPlot = game.current_plot
	if plot == null:
		return
	var sel: Dictionary = game.selection
	var reg: DataRegistry = game.world.reg
	var now := plot.sim.time
	if sel.get("kind", "") == "machine" and plot.sim.machines.has(sel["id"]):
		var m: SimMachine = plot.sim.machines[sel["id"]]
		var target: Dictionary = reg.machine_target_rates(m.def_id, m.tier)
		var main_out: String = target.keys()[0]
		var tiers: Array = reg.tiers_of(m.def_id)
		_info_title.text = "%s  (Stufe %s)" % [reg.display_name(m.def_id), tiers[m.tier]["name"]]
		var col := UiTheme.ampel(m.health(now), plot.edit_mode)
		var st := _state_text(m, plot.edit_mode)
		var ist := m.out_meter.per_minute(now)
		var soll := float(target[main_out])
		var t := "%s %s\n" % [UiTheme.dot(col), st]
		t += "Ist [b]%.1f[/b] / Soll %.1f%s %s pro min\n" % [ist, soll, reg.unit(main_out), reg.display_name(main_out)]
		t += "Auslastung [b]%d %%[/b] · Strom %.0f kW beim Arbeiten\n" % [int(round(m.busy_meter.fraction(now) * 100.0)), reg.machine_power_kw(m.def_id, m.tier)]
		t += "[color=#9aa6b2]Eingang:[/color] "
		var ins: Array[String] = []
		for p: String in m.in_buf:
			ins.append("%s %d%s" % [reg.slot_name(p), int(m.in_buf[p]), reg.unit(p)])
		t += ", ".join(ins)
		var solid_out := false
		var liquid_out: Array[String] = []
		for p: String in m.out_buf:
			if m.liquid.has(p):
				liquid_out.append("%s %d L" % [reg.display_name(p), int(m.out_buf[p])])
			else:
				solid_out = true
		if solid_out:
			t += "\n[color=#9aa6b2]Ausgang:[/color] %d im Puffer, %d Band/Bänder angeschlossen" % [m.out_count(), m.output_belts.size()]
		if not liquid_out.is_empty():
			t += "\n[color=#9aa6b2]Ausgang (Rohr):[/color] " + ", ".join(liquid_out)
		if not m.liquid.is_empty():
			t += "\n[color=#9aa6b2]Rohrnetze:[/color] %d angeschlossen" % m.nets.size()
			if m.nets.is_empty():
				t += "\n[color=#e04848]Keine Rohrleitung an der Maschine: Flüssigkeiten kommen nur über Rohre.[/color]"
		if solid_out and m.output_belts.is_empty():
			t += "\n[color=#e04848]Kein Ausgangsband: ein Band muss von der Maschine weg zeigen.[/color]"
		_info_text.text = t
		_info_spark.visible = true
		_info_spark.set_data(m.history, soll)
		_set_extra("machine:%d:%d" % [m.id, m.tier] if plot.edit_mode else "")
	elif sel.get("kind", "") == "dock" and plot.sim.docks.has(sel["id"]) and (plot.sim.docks[sel["id"]] as SimDock).vertical:
		var d: SimDock = plot.sim.docks[sel["id"]]
		var v := plot.vertical_at(plot.current_floor, d.cell)
		_info_title.text = reg.display_name(d.def_id)
		_info_spark.visible = false
		var def := reg.get_def(d.def_id)
		var lower := int(v.get("lower", 0))
		var up := bool(v.get("up", true))
		var t := "Verbindet [b]%s[/b] und [b]%s[/b]\n" % [FactoryPlot.floor_name(lower), FactoryPlot.floor_name(lower + 1)]
		t += "Richtung: [b]%s[/b] (%s → %s)\n" % ["rauf" if up else "runter", FactoryPlot.floor_name(lower if up else lower + 1), FactoryPlot.floor_name(lower + 1 if up else lower)]
		t += "Dieses Ende %s\n" % ("gibt aus" if d.is_input else "nimmt an")
		match String(def.get("carries", "")):
			"pieces":
				t += "Stückgut, max. %.0f pro min · %.1f pro min" % [float(def.get("per_minute", 0)), d.meter.per_minute(now)]
			"pallets":
				t += "Paletten (Band oder Stapler), max. %.0f pro min · %.1f pro min" % [float(def.get("pallets_per_minute", 0)), d.pallet_meter.per_minute(now)]
			"liquid":
				t += "Flüssigkeit, max. %.0f L pro min · %.0f L pro min" % [float(def.get("l_per_minute", 0)), d.meter.per_minute(now)]
				if d.nets.is_empty():
					t += "\n[color=#e04848]Keine Rohrleitung an diesem Ende.[/color]"
		if not d.is_input:
			t += "\nUnterwegs: %d" % d.outbox.size()
		elif d.blocked:
			t += "\n[color=#e0a030]Rückstau: hier nimmt nichts ab.[/color]"
		elif String(def.get("carries", "")) == "pieces" and d.output_belts.is_empty():
			t += "\n[color=#e04848]Kein Band zeigt weg.[/color]"
		_info_text.text = t
		_set_extra("vertical|%d|%d|%s" % [d.cell.x, d.cell.y, up] if plot.edit_mode else "")
	elif sel.get("kind", "") == "dock" and plot.sim.docks.has(sel["id"]):
		var d: SimDock = plot.sim.docks[sel["id"]]
		_info_spark.visible = false
		if d.is_input:
			_info_title.text = "Spawnbox" if d.is_spawnbox else reg.display_name(d.def_id)
			var t := ""
			if d.is_spawnbox and reg.is_liquid(d.product):
				t = "Speist [b]%s[/b] ins Rohr, max. %.0f L pro min\nGeliefert: %.0f L pro min" % [reg.display_name(d.product), d.rate_per_min, d.meter.per_minute(now)]
			elif d.as_pallets:
				t = "Liefert [b]%s[/b] als Paletten zu je %d%s\nmax. %.0f Paletten pro min, geliefert %.1f" % [reg.display_name(d.product), reg.pallet_size(d.product), reg.unit(d.product), d.pallet_rate_per_min, d.pallet_meter.per_minute(now)]
			else:
				t = "Liefert [b]%s[/b], max. %.0f pro min\nGeliefert: %.1f pro min" % [reg.display_name(d.product), d.rate_per_min, d.meter.per_minute(now)]
			if d.linked:
				t = "Gekoppelt mit [b]%s[/b]\nUnterwegs: %d · angekommen pro min: %.1f" % [_link_partner(plot, d), d.inbox.size(), d.meter.per_minute(now)]
			if d.blocked:
				t += "\n[color=#e0a030]Rückstau: das Band nimmt nicht alles ab.[/color]"
			if d.output_belts.is_empty() and plot.sim.warehouse.access.has("dock:%d" % d.id) and d.as_pallets:
				t += "\nStapler holen ab · %d Paletten warten" % d.fork_out.size()
			elif d.output_belts.is_empty():
				t += "\n[color=#e04848]Kein Band zeigt vom Dock weg.[/color]"
			_info_text.text = t
			if d.linked:
				_set_extra("unlink:%d" % d.id)
			else:
				_set_extra("dock:%d" % d.id if plot.edit_mode and not d.is_spawnbox else "")
		else:
			_info_title.text = reg.display_name(d.def_id)
			var t := "Lädt max. %.0f Stück und %.0f Paletten pro min\nAbgeholt: [b]%.1f[/b] Paletten pro min" % [d.rate_per_min, d.pallet_rate_per_min, d.pallet_meter.per_minute(now)]
			for p: String in d.delivered:
				var pm: RateMeter = d.product_meters[p]
				t += "\n%s: %.1f%s pro min, %d%s gesamt" % [reg.display_name(p), pm.per_minute(now), reg.unit(p), int(d.delivered[p]), reg.unit(p)]
			if d.linked:
				t += "\nGekoppelt mit [b]%s[/b] · wartet auf Abfahrt: %d" % [_link_partner(plot, d), d.outbox.size()]
				if d.outbox.size() >= d.link_cap:
					t += "\n[color=#e0a030]Kopplung voll: die Empfänger-Fabrik nimmt nicht genug ab (läuft sie?).[/color]"
			_info_text.text = t
			_set_extra("linkout:%d:%s" % [d.id, d.linked] if plot.edit_mode else ("unlink:%d" % d.id if d.linked else ""))
	elif sel.get("kind", "") == "converter" and plot.sim.converters.has(sel["id"]):
		var cv: SimConverter = plot.sim.converters[sel["id"]]
		_info_title.text = reg.display_name(cv.def_id)
		_info_spark.visible = false
		var t := ""
		var what := reg.display_name(cv.product) if not cv.product.is_empty() else "nichts"
		match cv.kind:
			"palletizer":
				t = "Packt gerade [b]%s[/b]: %d / %d Stück\nPaletten: %.1f pro min" % [what, int(cv.amount), cv.target, cv.out_meter.per_minute(now)]
			"liquid_palletizer":
				t = "Füllt gerade [b]%s[/b]: %d / %d L\nPaletten: %.1f pro min\nRohrnetze: %d angeschlossen" % [what, int(cv.amount), cv.target, cv.out_meter.per_minute(now), cv.nets.size()]
			"unpacker":
				t = "Entpackt [b]%s[/b], noch %d Stück\nStück: %.1f pro min" % [what, int(cv.amount), cv.out_meter.per_minute(now)]
			"liquid_unpacker":
				t = "Leert [b]%s[/b], noch %d L\nIns Rohr: %.0f L pro min\nRohrnetze: %d angeschlossen" % [what, int(cv.amount), cv.out_meter.per_minute(now), cv.nets.size()]
		if cv.blocked:
			t += "\n[color=#e0a030]Rückstau: Band oder Rohr nimmt nicht ab.[/color]"
		if cv.kind != "liquid_unpacker" and cv.output_belts.is_empty():
			t += "\n[color=#e04848]Kein Band zeigt weg.[/color]"
		if cv.kind.begins_with("liquid") and cv.nets.is_empty():
			t += "\n[color=#e04848]Keine Rohrleitung angeschlossen.[/color]"
		_info_text.text = t
		_set_extra("")
	elif sel.get("kind", "") == "pipe" and plot.sim.net_of.has(sel["cell"]):
		var n: SimPipeNet = plot.sim.net_of[sel["cell"]]
		_info_title.text = "Rohrnetz"
		_info_spark.visible = false
		var t := "Flüssigkeit: [b]%s[/b]\n" % (reg.display_name(n.fluid) if not n.fluid.is_empty() else "keine (frei)")
		t += "Füllstand %d / %d L (%d %%)\n" % [int(n.content), int(n.capacity), int(round(n.fill_fraction() * 100.0))]
		t += "Durchfluss [b]%.0f[/b] / max. %.0f L pro min\n" % [n.out_meter.per_minute(now), n.max_flow]
		t += "%d Rohrstücke" % n.cells.size()
		var full := int(reg.bal("pipe", "full_flow_cells", 16))
		if n.cells.size() > full:
			t += "\n[color=#e0a030]Länger als %d Stücke: Durchfluss sinkt. Kürzer bauen oder ein zweites Netz legen.[/color]" % full
		_info_text.text = t
		_set_extra("pipe:%d:%d" % [sel["cell"].x, sel["cell"].y] if plot.edit_mode else "")
	elif sel.get("kind", "") == "rack" and plot.sim.racks.has(sel["id"]):
		var r: SimRack = plot.sim.racks[sel["id"]]
		_info_title.text = reg.display_name(r.def_id)
		_info_spark.visible = false
		var t := "Belegt [b]%d[/b] von %d Plätzen" % [r.items.size(), r.slots]
		if r.reserved_in > 0:
			t += " (%d Paletten unterwegs hierher)" % r.reserved_in
		var counts := {}
		for it: Dictionary in r.items:
			counts[it["p"]] = int(counts.get(it["p"], 0)) + 1
		for p: String in counts:
			t += "\n%s: %d Paletten" % [reg.display_name(p), int(counts[p])]
		if not plot.sim.warehouse.access.has("rack:%d" % r.id):
			t += "\n[color=#e04848]Keine Stapler-Strecke am Regal.[/color]"
		_info_text.text = t
		_set_extra("")
	elif sel.get("kind", "") == "forklift" and _forklift(plot, sel["id"]) != null:
		var f := _forklift(plot, sel["id"])
		_info_title.text = "Gabelstapler"
		_info_spark.visible = false
		var states := ["Steht", "Fährt zum Abholen", "Nimmt Palette auf", "Fährt zum Abstellen", "Stellt ab / wartet aufs Dock"]
		var t := "%s\n" % states[f.state]
		if not f.cargo.is_empty():
			t += "Trägt: [b]%s[/b] (%d%s)\n" % [reg.display_name(f.cargo["p"]), int(f.cargo["n"]), reg.unit(f.cargo["p"])]
		t += "Fahrten: %.1f pro min · Auslastung %d %%" % [f.trip_meter.per_minute(now), int(round(f.busy_meter.fraction(now) * 100.0))]
		var why := {
			"auftrag": "[color=#e04848]Kein Auftrag: unten Abholort und Ziel einstellen.[/color]",
			"abholort": "[color=#e04848]Abholort fehlt oder ist nicht an der Strecke.[/color]",
			"palette": "[color=#9aa6b2]Wartet, bis am Abholort eine Palette bereit ist.[/color]",
			"ziel": "[color=#e0a030]Ziel nimmt gerade nichts an (voll oder falsche Ware).[/color]",
		}
		if f.state == SimForklift.State.IDLE and why.has(f.waiting_for):
			t += "\n" + String(why[f.waiting_for])
		if f.wait_t > 0.0:
			t += "\n[color=#e0a030]Wartet auf anderen Stapler.[/color]"
		_info_text.text = t
		var wh := plot.sim.warehouse
		_set_extra("forklift|%d|%s|%s|%d|%d" % [f.id, f.src_key, f.dst_key, wh.pickup_places().size(), wh.target_places().size()])
	else:
		_info_title.text = "%s · %s" % [plot.name, reg.plot_sizes[plot.size_id]["name"]]
		if plot.floors.size() > 1:
			_info_title.text = "%s · %s" % [plot.name, FactoryPlot.floor_name(plot.current_floor)]
		_info_spark.visible = false
		var counts := [0, 0, 0]
		for m: SimMachine in plot.sim.machines.values():
			counts[m.health(now)] += 1
		var t := ""
		if plot.edit_mode:
			t += "[color=#9aa6b2]Edit-Modus: Zeit steht. Tab startet die Fabrik.[/color]\n"
		else:
			t += "%s %d arbeiten  %s %d warten  %s %d blockiert\n" % [UiTheme.dot(UiTheme.OK), counts[SimMachine.State.WORKING], UiTheme.dot(UiTheme.WAIT), counts[SimMachine.State.STARVED], UiTheme.dot(UiTheme.BAD), counts[SimMachine.State.BLOCKED]]
		var out := plot.sim.delivered_per_minute()
		if not out.is_empty():
			t += "\n[b]Output[/b]\n"
			for p: String in out:
				t += "%s: %.1f%s pro min\n" % [reg.display_name(p), float(out[p]), reg.unit(p)]
		if not plot.sim.machines.is_empty():
			t += "\n[b]Maschinen[/b]  Ist / Soll pro min\n"
			for m: SimMachine in plot.sim.machines.values():
				var target: Dictionary = reg.machine_target_rates(m.def_id, m.tier)
				t += "%s %s  %.1f / %.1f\n" % [UiTheme.dot(UiTheme.ampel(m.health(now), plot.edit_mode)), reg.display_name(m.def_id), m.out_meter.per_minute(now), float(target.values()[0])]
		var pw := Vector2.ZERO
		for fl: FactorySim in plot.floors:
			pw += fl.power_kw()
		if pw.x > 0.0:
			t += "\n[b]Strom[/b]  %.0f kW jetzt / %.0f kW wenn alle arbeiten\n[color=#9aa6b2]Testareal: automatisch angeschlossen.[/color]\n" % [pw.y, pw.x]
		t += _warehouse_text(plot, now)
		if plot.sim.machines.is_empty() and plot.sim.docks.is_empty():
			t += "\nLeer. Links eine Maschine wählen und klicken, oder in der Konsole /demo eingeben."
		_info_text.text = t
		_set_extra("plot:%d" % plot.id if not plot.sim.occupancy.is_empty() else "")


func _forklift(plot: FactoryPlot, id: int) -> SimForklift:
	for f: SimForklift in plot.sim.warehouse.forklifts:
		if f.id == id:
			return f
	return null


## Readable name of a forklift station key, e.g.
## "Eingangs-Dock (0, 5) · Eisenerz".
func _place_name(plot: FactoryPlot, key: String) -> String:
	var reg: DataRegistry = game.world.reg
	if key == ForkliftSystem.RACKS:
		return "Regale (nächster freier Platz)"
	var parts := key.split(":")
	if parts.size() != 2:
		return key
	if parts[0] == "dock" and plot.sim.docks.has(int(parts[1])):
		var d: SimDock = plot.sim.docks[int(parts[1])]
		if d.vertical:
			return "%s %s (%s)" % [reg.display_name(d.def_id), d.cell, "kommt an" if d.is_input else "hinschicken"]
		if d.is_input:
			return "Eingangs-Dock %s · %s" % [d.cell, reg.display_name(d.product)]
		return "Ausgangs-Dock %s" % d.cell
	if parts[0] == "conv" and plot.sim.converters.has(int(parts[1])):
		var cv: SimConverter = plot.sim.converters[int(parts[1])]
		return "%s %s" % [reg.display_name(cv.def_id), cv.cell]
	return key


## One "Abholen bei" / "Bringen zu" dropdown of the forklift panel.
func _place_picker(plot: FactoryPlot, places: Dictionary, current: String) -> OptionButton:
	var ob := OptionButton.new()
	ob.focus_mode = Control.FOCUS_NONE
	ob.add_item("– nichts –")
	ob.set_item_metadata(0, "")
	var keys: Array = places.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _place_name(plot, a) < _place_name(plot, b))
	for k: String in keys:
		ob.add_item(_place_name(plot, k))
		ob.set_item_metadata(ob.item_count - 1, k)
		if k == current:
			ob.select(ob.item_count - 1)
	return ob


## Warehouse block of the plot panel: the four values from the concept
## (incoming pallets, dock loading, free places, forklift load) and which
## one limits right now.
func _warehouse_text(plot: FactoryPlot, now: float) -> String:
	var sim := plot.sim
	var wh := sim.warehouse
	if sim.racks.is_empty() and wh.forklifts.is_empty():
		return ""
	var used := 0
	var total := 0
	for r: SimRack in sim.racks.values():
		used += r.items.size()
		total += r.slots
	var util := wh.utilisation(now)
	var waiting := wh.waiting_pallets()
	var out_rate := 0.0
	var out_max := 0.0
	for d: SimDock in sim.docks.values():
		if not d.is_input and not d.vertical and wh.access.has("dock:%d" % d.id):
			out_rate += d.pallet_meter.per_minute(now)
			out_max += d.pallet_rate_per_min
	var t := "\n[b]Lager[/b]\n"
	t += "Zulauf: %.1f Paletten pro min\n" % wh.in_meter.per_minute(now)
	t += "Verladen: %.1f / max. %.0f Paletten pro min\n" % [out_rate, out_max]
	t += "Regalplätze: %d von %d belegt\n" % [used, total]
	t += "Stapler: %d · Auslastung %d %%\n" % [wh.forklifts.size(), int(round(util * 100.0))]
	var unserved := wh.unserved_pickups()
	for k: String in unserved:
		t += "[color=#e0a030]%s: kein Stapler holt hier ab.[/color]\n" % _place_name(plot, k)
	if plot.edit_mode:
		return t
	if waiting > 0 and total > 0 and used >= total:
		t += "[color=#e04848]Engpass: Regale voll, %d Paletten warten. Mehr Regale oder mehr Verlade-Docks.[/color]\n" % waiting
	elif waiting > 0 and util >= 0.9:
		t += "[color=#e0a030]Engpass: Stapler (%d Paletten warten). Mehr Stapler oder kürzere Wege.[/color]\n" % waiting
	elif out_max > 0.0 and out_rate >= out_max * 0.9:
		t += "[color=#e0a030]Engpass: Verlade-Docks laufen am Limit.[/color]\n"
	return t


## "Fabrik 2 · Eingang (0, 4)" for the other end of a dock's coupling.
func _link_partner(plot: FactoryPlot, d: SimDock) -> String:
	var w: WorldSim = game.world
	var l := w.link_of(plot, d.id)
	if l.is_empty():
		return "?"
	var side := "to" if d.is_input == false else "from"
	var other := w.plot_by_id(int(l[side][0]))
	var od := w.link_dock(l, side)
	if other == null or od == null:
		return "?"
	return "%s · %s %s" % [other.name, "Eingang" if od.is_input else "Ausgang", od.cell]


func _set_extra(key: String) -> void:
	if key == _extra_key:
		return
	_extra_key = key
	for c in _info_extra.get_children():
		c.queue_free()
	if key.begins_with("vertical|"):
		var parts := key.split("|")
		var c := Vector2i(int(parts[1]), int(parts[2]))
		var up := parts[3] == "true"
		var b := _button("Richtung umdrehen: %s" % ("runter" if up else "rauf"))
		b.tooltip_text = "Ware, die gerade unterwegs ist, geht dabei verloren."
		b.pressed.connect(func() -> void:
			vertical_dir_chosen.emit(c, not up)
			_extra_key = "")
		_info_extra.add_child(b)
	elif key.begins_with("forklift|"):
		var parts := key.split("|")
		var id := int(parts[1])
		var plot: FactoryPlot = game.current_plot
		var wh := plot.sim.warehouse
		var l1 := Label.new()
		l1.text = "Abholen bei:"
		_info_extra.add_child(l1)
		var src := _place_picker(plot, wh.pickup_places(), parts[2])
		src.tooltip_text = "Wo der Stapler Paletten holt: Eingangs-Dock, Palettierer oder die Regale."
		_info_extra.add_child(src)
		var l2 := Label.new()
		l2.text = "Bringen zu:"
		_info_extra.add_child(l2)
		var dst := _place_picker(plot, wh.target_places(), parts[3])
		dst.tooltip_text = "Wohin er sie bringt: Regale, Ausgangs-Dock oder Entpacker."
		_info_extra.add_child(dst)
		var pick := func(_i: int) -> void:
			forklift_job_chosen.emit(id, String(src.get_selected_metadata()), String(dst.get_selected_metadata()))
			_extra_key = ""
		src.item_selected.connect(pick)
		dst.item_selected.connect(pick)
	elif key.begins_with("dock:"):
		var id := int(key.split(":")[1])
		var l := Label.new()
		l.text = "Liefert:"
		_info_extra.add_child(l)
		var ob := OptionButton.new()
		ob.focus_mode = Control.FOCUS_NONE
		var raws: Array[String] = game.world.reg.dock_products()
		var d: SimDock = game.current_plot.sim.docks[id]
		for i in raws.size():
			ob.add_item(game.world.reg.display_name(raws[i]))
			if raws[i] == d.product:
				ob.select(i)
		ob.item_selected.connect(func(i: int) -> void:
			dock_product_chosen.emit(id, raws[i])
			_extra_key = "")
		_info_extra.add_child(ob)
		var cb := CheckButton.new()
		cb.text = "Als Paletten liefern"
		cb.focus_mode = Control.FOCUS_NONE
		cb.button_pressed = d.as_pallets
		cb.disabled = game.world.reg.is_liquid(d.product)
		cb.tooltip_text = "Paletten brauchen einen Entpacker. Flüssigkeiten kommen immer als Tank-Paletten."
		cb.toggled.connect(func(on: bool) -> void: dock_pallets_toggled.emit(id, on))
		_info_extra.add_child(cb)
	elif key.begins_with("unlink:"):
		var id := int(key.split(":")[1])
		var b := _button("Kopplung lösen")
		b.pressed.connect(func() -> void:
			unlink_requested.emit(id)
			_extra_key = "")
		_info_extra.add_child(b)
	elif key.begins_with("linkout:"):
		var id := int(key.split(":")[1])
		var w: WorldSim = game.world
		var here: FactoryPlot = game.current_plot
		var l := Label.new()
		l.text = "Koppeln mit Eingangs-Dock:"
		_info_extra.add_child(l)
		var ob := OptionButton.new()
		ob.focus_mode = Control.FOCUS_NONE
		ob.add_item("nicht gekoppelt")
		ob.set_item_metadata(0, [])
		var cur := w.link_of(here, id)
		for p: FactoryPlot in w.plots:
			if p == here:
				continue
			for d: SimDock in p.sim.docks.values():
				if not d.is_input or d.is_spawnbox:
					continue
				ob.add_item("%s · Eingang %s" % [p.name, d.cell])
				ob.set_item_metadata(ob.item_count - 1, [p.id, d.id])
				if not cur.is_empty() and cur["to"] == [p.id, d.id]:
					ob.select(ob.item_count - 1)
		ob.tooltip_text = "Ware, die dieses Dock verlädt, fährt direkt zum gewählten Eingangs-Dock einer anderen Fabrik."
		ob.item_selected.connect(func(i: int) -> void:
			var meta: Array = ob.get_item_metadata(i)
			if meta.is_empty():
				unlink_requested.emit(id)
			else:
				link_requested.emit(id, int(meta[0]), int(meta[1]))
			_extra_key = "")
		_info_extra.add_child(ob)
		if ob.item_count == 1:
			l.text = "Koppeln: erst eine zweite Fabrik mit Eingangs-Dock bauen (+ Fabrik)."
			ob.disabled = true
	elif key.begins_with("plot:"):
		var row := HBoxContainer.new()
		var le := LineEdit.new()
		le.placeholder_text = "Name des Blueprints"
		le.text = game.current_plot.name
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(le)
		var b := _button("Als Blueprint")
		b.tooltip_text = "Speichert diese Fabrik als Vorlage. Über + Fabrik beliebig oft neu platzierbar."
		b.pressed.connect(func() -> void:
			if not le.text.strip_edges().is_empty():
				blueprint_save_requested.emit(le.text.strip_edges()))
		row.add_child(b)
		_info_extra.add_child(row)
	elif key.begins_with("pipe:"):
		var parts := key.split(":")
		var cell := Vector2i(int(parts[1]), int(parts[2]))
		var b := _button("Rohrnetz leeren")
		b.tooltip_text = "Entfernt den Inhalt; danach nimmt das Netz wieder jede Flüssigkeit an."
		b.pressed.connect(func() -> void: flush_requested.emit(cell))
		_info_extra.add_child(b)
	elif key.begins_with("machine:"):
		var parts := key.split(":")
		var id := int(parts[1])
		var m: SimMachine = game.current_plot.sim.machines.get(id)
		if m == null:
			return
		var reg: DataRegistry = game.world.reg
		var cost := reg.upgrade_cost(m.def_id, m.tier)
		var b := _button("")
		if cost < 0.0:
			b.text = "Höchste Stufe erreicht"
			b.disabled = true
		else:
			var tiers: Array = reg.tiers_of(m.def_id)
			b.text = "Auf Stufe %s ausbauen · %s" % [tiers[m.tier + 1]["name"], WorldSim.format_money(cost)]
			b.tooltip_text = "Stufe %s arbeitet %.1f-mal so schnell wie Stufe I." % [tiers[m.tier + 1]["name"], float(tiers[m.tier + 1]["speed"])]
			b.pressed.connect(func() -> void: upgrade_requested.emit(id))
		_info_extra.add_child(b)


func _state_text(m: SimMachine, edit: bool) -> String:
	if edit:
		return "Edit-Modus (Zeit steht)"
	var now: float = game.current_plot.sim.time
	match m.health(now):
		SimMachine.State.WORKING:
			return "Arbeitet"
		SimMachine.State.STARVED:
			var what: String = game.world.reg.display_name(m.last_missing) if not m.last_missing.is_empty() else "Nachschub"
			return "Wartet oft auf %s (%d %% der Zeit)" % [what, int(round(m.starved_meter.fraction(now) * 100.0))]
		_:
			return "Blockiert: Ausgang voll (%d %% der Zeit)" % int(round(m.blocked_meter.fraction(now) * 100.0))


func _update_tooltip() -> void:
	var m: SimMachine = game.hover_machine()
	var plot: FactoryPlot = game.current_plot
	if m == null or plot == null or console_open():
		_tooltip.visible = false
		return
	var reg: DataRegistry = game.world.reg
	var target: Dictionary = reg.machine_target_rates(m.def_id, m.tier)
	var soll := float(target.values()[0])
	_tooltip_text.text = "[b]%s[/b]\n%s %s\nIst %.1f / Soll %.1f pro min" % [reg.display_name(m.def_id), UiTheme.dot(UiTheme.ampel(m.health(plot.sim.time), plot.edit_mode)), _state_text(m, plot.edit_mode), m.out_meter.per_minute(plot.sim.time), soll]
	_tooltip_spark.set_data(m.history, soll)
	_tooltip.visible = true
	var mp := _root.get_viewport().get_mouse_position()
	_tooltip.position = mp + Vector2(18, 18)
	_tooltip.reset_size()
