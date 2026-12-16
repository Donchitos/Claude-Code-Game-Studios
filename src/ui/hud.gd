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
	_build_tooltip()
	_build_console()
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position = Vector2(16, -30)
	_hint.text = "Linksklick bauen/auswählen · Ziehen = Band legen · R drehen · Rechtsklick abreissen · Rechts-Ziehen schwenken · Mitte/Shift+Rechts drehen · Rad zoomen · Tab Live/Edit · F1 oder ^ Konsole"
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
	_plot_select.item_selected.connect(func(i: int) -> void: plot_chosen.emit(i))
	h.add_child(_plot_select)
	var add := MenuButton.new()
	add.text = "+ Fabrik"
	add.flat = false
	add.focus_mode = Control.FOCUS_NONE
	for sid in game.world.reg.plot_order:
		var ps: Dictionary = game.world.reg.plot_sizes[sid]
		add.get_popup().add_item("%s %d×%d" % [ps["name"], int(ps["size"][0]), int(ps["size"][1])])
	add.get_popup().index_pressed.connect(func(i: int) -> void: plot_added.emit(game.world.reg.plot_order[i]))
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
	if q.is_empty() and cat == "__logistik":
		for id: String in reg.logistics:
			_add_tool_button(_list, "build", id, "%s (B)" % reg.display_name(id))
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
			ins.append("%d %s" % [int(recipe["inputs"][slot]), reg.slot_name(slot)])
		var outs: Array[String] = []
		for pid: String in rates:
			outs.append("%.1f %s/min" % [float(rates[pid]), reg.display_name(pid)])
		var fp := reg.footprint(def_id, 0)
		b.tooltip_text = "%s → %s\nZyklus %.1f s · Grösse %d×%d Zellen" % [" + ".join(ins), ", ".join(outs), float(recipe["craft_time"]), fp.x, fp.y]
		if reg.needs_pipes(def_id):
			b.tooltip_text += "\nBraucht Rohrleitungen (kommen in Schritt 3)."
			b.set_meta("needs_pipes", true)
	v.add_child(b)
	_tool_btns[kind + ":" + def_id] = b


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
		b.disabled = plot == null or (not plot.edit_mode and k.begins_with("build")) or b.has_meta("needs_pipes")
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
		t += "Ist [b]%.1f[/b] / Soll %.1f %s pro min\n" % [ist, soll, reg.display_name(main_out)]
		t += "Auslastung [b]%d %%[/b]\n" % int(round(m.busy_meter.fraction(now) * 100.0))
		t += "[color=#9aa6b2]Eingang:[/color] "
		var ins: Array[String] = []
		for p: String in m.in_buf:
			ins.append("%s %d" % [reg.slot_name(p), int(m.in_buf[p])])
		t += ", ".join(ins)
		t += "\n[color=#9aa6b2]Ausgang:[/color] %d im Puffer, %d Band/Bänder angeschlossen" % [m.out_count(), m.output_belts.size()]
		if m.output_belts.is_empty():
			t += "\n[color=#e04848]Kein Ausgangsband: ein Band muss von der Maschine weg zeigen.[/color]"
		_info_text.text = t
		_info_spark.visible = true
		_info_spark.set_data(m.history, soll)
		_set_extra("machine:%d:%d" % [m.id, m.tier] if plot.edit_mode else "")
	elif sel.get("kind", "") == "dock" and plot.sim.docks.has(sel["id"]):
		var d: SimDock = plot.sim.docks[sel["id"]]
		_info_spark.visible = false
		if d.is_input:
			_info_title.text = "Spawnbox" if d.is_spawnbox else reg.display_name(d.def_id)
			var t := "Liefert [b]%s[/b], max. %.0f pro min\nGeliefert: %.1f pro min" % [reg.display_name(d.product), d.rate_per_min, d.meter.per_minute(now)]
			if d.blocked:
				t += "\n[color=#e0a030]Rückstau: das Band nimmt nicht alles ab.[/color]"
			if d.output_belts.is_empty():
				t += "\n[color=#e04848]Kein Band zeigt vom Dock weg.[/color]"
			_info_text.text = t
			_set_extra("dock:%d" % d.id if plot.edit_mode and not d.is_spawnbox else "")
		else:
			_info_title.text = reg.display_name(d.def_id)
			var t := "Lädt max. %.0f pro min\nAbgeholt: [b]%.1f[/b] pro min" % [d.rate_per_min, d.meter.per_minute(now)]
			for p: String in d.delivered:
				t += "\n%s: %d gesamt" % [reg.display_name(p), int(d.delivered[p])]
			_info_text.text = t
			_set_extra("")
	else:
		_info_title.text = "%s · %s" % [plot.name, reg.plot_sizes[plot.size_id]["name"]]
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
				t += "%s: %.1f pro min\n" % [reg.display_name(p), float(out[p])]
		if not plot.sim.machines.is_empty():
			t += "\n[b]Maschinen[/b]  Ist / Soll pro min\n"
			for m: SimMachine in plot.sim.machines.values():
				var target: Dictionary = reg.machine_target_rates(m.def_id, m.tier)
				t += "%s %s  %.1f / %.1f\n" % [UiTheme.dot(UiTheme.ampel(m.health(now), plot.edit_mode)), reg.display_name(m.def_id), m.out_meter.per_minute(now), float(target.values()[0])]
		if plot.sim.machines.is_empty() and plot.sim.docks.is_empty():
			t += "\nLeer. Links eine Maschine wählen und klicken, oder in der Konsole /demo eingeben."
		_info_text.text = t
		_set_extra("")


func _set_extra(key: String) -> void:
	if key == _extra_key:
		return
	_extra_key = key
	for c in _info_extra.get_children():
		c.queue_free()
	if key.begins_with("dock:"):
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
		ob.item_selected.connect(func(i: int) -> void: dock_product_chosen.emit(id, raws[i]))
		_info_extra.add_child(ob)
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
