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
signal floor_add_requested(office: bool)
signal floor_remove_requested
signal vertical_dir_chosen(cell: Vector2i, up: bool)
signal sell_requested(product: String, count: int, floor_idx: int, rack_id: int)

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
var _part_no := 0   ## running part number (M-01, M-02, ...) in the build list
var _search: LineEdit
var _category: OptionButton
var _categories: Array[String] = []
var _list: VBoxContainer
var _info_title: Label
var _info_icon: TextureRect
var _info_bars: VBoxContainer
var _bar_busy: Array = []    ## [ProgressBar, value Label]
var _bar_rate: Array = []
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
var _toast_box: Control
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
var _settings_btn: Button
var _trader_btn: Button
var _trader_panel: PanelContainer
var _trader_box: VBoxContainer
var _trader_sig := ""
var _floor_up: Button
var _floor_down: Button
var _floor_add: MenuButton
var _floor_remove: Button
var _card: PanelContainer
var _card_icon: TextureRect
var _card_title: Label
var _card_sub: Label
var _card_text: RichTextLabel
var _card_owner: Control
var _live_note: PanelContainer
var _help_panel: PanelContainer
var _roof_btn: Button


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
	_build_trader_panel()
	_build_tooltip()
	_build_card()
	_build_help_panel()
	_build_console()
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	_hint.add_theme_font_size_override("font_size", 13)
	# Readable on the light hall floor too.
	_hint.add_theme_color_override("font_outline_color", UiTheme.PANEL)
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position = Vector2(16, -30)
	_hint.text = "H Tastenhilfe  ·  Tab Live/Edit  ·  R drehen  ·  Rechtsklick abreissen"
	_root.add_child(_hint)
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_top = -28
	_toast_box = CenterContainer.new()
	_toast_box.anchor_left = 0.0
	_toast_box.anchor_right = 1.0
	_toast_box.offset_top = 74
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.modulate.a = 0.0
	_root.add_child(_toast_box)
	var tp := PanelContainer.new()
	var ts := UiTheme.card()
	ts.border_color = Color(UiTheme.WAIT, 0.6)
	ts.border_width_left = 4
	ts.set_content_margin_all(8)
	ts.content_margin_left = 16
	ts.content_margin_right = 16
	tp.add_theme_stylebox_override("panel", ts)
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_child(tp)
	_toast = Label.new()
	_toast.add_theme_color_override("font_color", UiTheme.WAIT)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tp.add_child(_toast)
	rebuild_plot_list()
	_hook_sounds()


## Gives every button under the HUD its click sound, also buttons added
## later (build list, info panel): klick, umschalten for toggles, a faint
## hover tick.
func _hook_sounds() -> void:
	_hook_node(_root)
	get_tree().node_added.connect(func(n: Node) -> void:
		if is_instance_valid(_root) and _root.is_ancestor_of(n):
			_hook_node(n))


func _hook_node(n: Node) -> void:
	if n is BaseButton and not n.has_meta("snd"):
		n.set_meta("snd", true)
		var b := n as BaseButton
		b.pressed.connect(func() -> void: _sound("umschalten" if b.toggle_mode else "klick"))
		b.mouse_entered.connect(func() -> void:
			if not b.disabled:
				_sound("hover"))
	for c in n.get_children():
		_hook_node(c)


func _sound(event: String) -> void:
	var sb: Variant = game.get("sound") if game else null
	if sb is SoundBoard:
		(sb as SoundBoard).play(event)


func _panel(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	UiTheme.decorate(p)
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
	_money_lbl.add_theme_font_override("font", UiTheme.mono())
	_money_lbl.add_theme_color_override("font_color", UiTheme.OK)
	h.add_child(_money_lbl)
	_trader_btn = _button("Händler", true)
	_trader_btn.tooltip_text = "Paletten aus dem Lager an einen Händler verkaufen (80 % vom festen Preis). Hilft, wenn das Lager voll ist."
	_trader_btn.toggled.connect(func(on: bool) -> void:
		_trader_panel.visible = on
		_trader_sig = ""
		if on:
			_refresh_trader()
		_close_other_panels(_trader_btn, on))
	h.add_child(_trader_btn)
	h.add_child(VSeparator.new())
	_roof_btn = _button("Dach", true)
	_roof_btn.button_pressed = PlotView.show_roof
	_roof_btn.tooltip_text = "Dachbinder und Lampen ein- oder ausblenden (U)"
	_roof_btn.toggled.connect(func(on: bool) -> void: PlotView.show_roof = on)
	h.add_child(_roof_btn)
	var keys := _button("?")
	keys.tooltip_text = "Alle Tasten und Mausbefehle (H)"
	keys.pressed.connect(toggle_help)
	h.add_child(keys)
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
	_live_note = PanelContainer.new()
	_live_note.add_theme_stylebox_override("panel", UiTheme.card(Color(UiTheme.WAIT, 0.14)))
	var ln := VBoxContainer.new()
	_live_note.add_child(ln)
	var ll := Label.new()
	ll.text = "Die Fabrik läuft (Live). Bauen geht nur im Edit-Modus, dort steht die Zeit still."
	ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ll.add_theme_font_size_override("font_size", 13)
	ln.add_child(ll)
	var lb := _button("Zum Bauen wechseln (Tab)")
	lb.pressed.connect(func() -> void: mode_toggled.emit())
	ln.add_child(lb)
	_live_note.visible = false
	v.add_child(_live_note)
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
	_part_no = 0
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
	var b := _button("%s\n%s" % [text, WorldSim.format_money(game.world.cost_of(def_id))], true)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_constant_override("line_spacing", -2)
	var tex := ModelCatalog.icon(def_id)
	if tex:
		b.icon = tex
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 44)
	_part_no += 1
	var part := "M-%02d" % _part_no
	b.draw.connect(func() -> void: _draw_part_badge(b, part, def_id))
	b.pressed.connect(func() -> void: tool_chosen.emit(kind, def_id))
	b.mouse_entered.connect(func() -> void: _show_card(def_id, b))
	b.mouse_exited.connect(func() -> void: _hide_card(b))
	v.add_child(b)
	_tool_btns[kind + ":" + def_id] = b


## Part number and status lamp in the top right of a build button:
## green when the building is affordable, red when money is short.
func _draw_part_badge(b: Button, part: String, def_id: String) -> void:
	var font := UiTheme.mono()
	var w := font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	b.draw_string(font, Vector2(b.size.x - w - 22, 14), part, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiTheme.TEXT_DIM)
	UiTheme.lamp(b, Vector2(b.size.x - 11, 10), UiTheme.OK if _affordable(def_id) else UiTheme.BAD)


func _affordable(def_id: String) -> bool:
	var w: WorldSim = game.world
	return w.infinite_money or w.freebuild or w.money >= w.cost_of(def_id)


## The info card beside the build menu: picture, cost, what the building
## needs and makes, size and power.
func _build_card() -> void:
	_card = _panel(_root)
	_card.visible = false
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.custom_minimum_size = Vector2(340, 0)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	_card_icon = TextureRect.new()
	_card_icon.custom_minimum_size = Vector2(112, 112)
	_card_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_card_icon)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.custom_minimum_size.x = 200                 # autowrap labels need a width
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(tv)
	_card_title = Label.new()
	_card_title.add_theme_font_size_override("font_size", 18)
	_card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_title.custom_minimum_size.x = 196
	tv.add_child(_card_title)
	_card_sub = Label.new()
	_card_sub.add_theme_font_size_override("font_size", 13)
	_card_sub.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	_card_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_sub.custom_minimum_size.x = 196
	tv.add_child(_card_sub)
	_card_text = RichTextLabel.new()
	_card_text.bbcode_enabled = true
	_card_text.fit_content = false
	_card_text.scroll_active = false
	_card_text.custom_minimum_size = Vector2(316, 0)
	_card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_card_text)


## An input slot ("a|b") with icons: "[img] Eisen oder [img] Stahl".
func _slot_bb(slot: String, size: int = 18) -> String:
	var parts: Array[String] = []
	for pid: String in slot.split("|"):
		parts.append(_product_bb(pid, size))
	return " oder ".join(parts)


## "[img]…[/img] Eisenerz": a product with its small icon.
func _product_bb(pid: String, size: int = 26) -> String:
	var reg: DataRegistry = game.world.reg
	var p := ModelCatalog.icon_path(pid)
	var name := reg.display_name(pid)
	return ("[img=%d]%s[/img] %s" % [size, p, name]) if not p.is_empty() else name


## Card text of a buildable: recipe for machines, the help text for logistics.
func card_text(def_id: String) -> String:
	var reg: DataRegistry = game.world.reg
	var dim := UiTheme.TEXT_DIM.to_html(false)
	var t := ""
	if reg.machines.has(def_id):
		var recipe: Dictionary = reg.machines[def_id]["recipe"]
		var cycle := float(recipe["craft_time"])
		t += "[color=#%s]Braucht pro Zyklus[/color]\n" % dim
		for slot: String in recipe["inputs"]:
			var alts: Array[String] = []
			for pid: String in slot.split("|"):
				alts.append(_product_bb(pid))
			t += "  %d%s × %s\n" % [int(recipe["inputs"][slot]), reg.unit(slot.split("|")[0]), " oder ".join(alts)]
		var rates: Dictionary = reg.machine_target_rates(def_id)
		t += "[color=#%s]Macht[/color]\n" % dim
		for pid: String in rates:
			t += "  %s  [b]%.1f%s[/b] pro min\n" % [_product_bb(pid), float(rates[pid]), reg.unit(pid)]
		var fp := reg.footprint(def_id, 0)
		t += "[color=#%s]Grösse %d×%d Felder · Zyklus %.1f s · Strom %d kW[/color]" % [dim, fp.x, fp.y, cycle, int(reg.machine_power_kw(def_id, 0))]
		if reg.needs_pipes(def_id):
			t += "\n[color=#%s]Flüssigkeiten (L) kommen und gehen über Rohrleitungen.[/color]" % UiTheme.TEAL.to_html(false)
	else:
		var tip := String(_LOGISTICS_TIPS.get(def_id, _LOGISTICS_TIPS.get(reg.logistics_kind(def_id), "")))
		if reg.docks.has(def_id):
			tip = String(_DOCK_TIPS.get(def_id, ""))
		t += tip
		match reg.logistics_kind(def_id):
			"crossing":
				t += " Ware fährt dort mit %d %% Bandtempo." % roundi(100.0 * float(reg.bal("belt", "crossing_speed_factor", 0.7)))
			"pipe":
				t += " Ab %d Rohrstücken sinkt der Durchfluss." % int(reg.bal("pipe", "full_flow_cells", 16))
		var fp := reg.footprint(def_id, 0)
		if fp.x > 0:
			t += "\n[color=#%s]Grösse %d×%d Felder[/color]" % [dim, fp.x, fp.y]
	var plot: FactoryPlot = game.current_plot
	if plot and not plot.edit_mode:
		t += "\n[color=#%s]Zum Bauen mit Tab in den Edit-Modus wechseln.[/color]" % UiTheme.WAIT.to_html(false)
	return t


func _show_card(def_id: String, owner: Control) -> void:
	var reg: DataRegistry = game.world.reg
	_card_owner = owner
	_card_icon.texture = ModelCatalog.icon(def_id)
	_card_icon.visible = _card_icon.texture != null
	_card_title.text = reg.display_name(def_id)
	var sub: Array[String] = [WorldSim.format_money(game.world.cost_of(def_id))]
	if reg.machines.has(def_id):
		var d: Dictionary = reg.machines[def_id]
		sub.push_front("%s · Stufe %s" % [d.get("category", ""), d.get("stage", "")] if String(d.get("stage", "")) != "final" else "%s · Endmontage" % d.get("category", ""))
	_card_sub.text = "  ·  ".join(sub)
	_card_text.text = UiTheme.bb(card_text(def_id))
	_card.size = Vector2.ZERO
	_card.visible = true
	_place_card.call_deferred(owner)


## Puts the card beside the hovered entry once its height is known.
func _place_card(owner: Control) -> void:
	if _card_owner != owner or not is_instance_valid(owner):
		return
	_card_text.custom_minimum_size.y = _card_text.get_content_height()
	_card.size = Vector2.ZERO
	var r := owner.get_global_rect()
	var vh := _root.get_viewport_rect().size.y
	_card.position = Vector2(_build_box.get_parent().get_global_rect().end.x + 8, clampf(r.position.y - 10, 70, maxf(70, vh - _card.size.y - 44)))


## Shows the card of a build-menu entry as if hovered (for screenshots).
func show_card_for(def_id: String) -> void:
	get_tree().create_timer(0.4).timeout.connect(func() -> void:
		var b: Variant = _tool_btns.get("build:" + def_id)
		if b is Control:
			_show_card(def_id, b as Control))


func _hide_card(owner: Control) -> void:
	if _card_owner == owner:
		_card.visible = false
		_card_owner = null


## Key list, opened with H or the "Tasten" button.
func _build_help_panel() -> void:
	_help_panel = _panel(_root)
	_help_panel.visible = false
	_help_panel.set_anchors_preset(Control.PRESET_CENTER)
	_help_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_help_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	_help_panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Label.new()
	title.text = "Tasten und Maus"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _button("Schliessen (H)")
	close.pressed.connect(toggle_help)
	head.add_child(close)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 28)
	v.add_child(cols)
	for group: Array in _HELP:
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 14)
		g.add_theme_constant_override("v_separation", 5)
		cols.add_child(g)
		for row: Array in group:
			var k := Label.new()
			k.text = row[0]
			k.add_theme_color_override("font_color", UiTheme.TEAL if row[1] != "" else UiTheme.TEXT)
			k.add_theme_font_size_override("font_size", 14 if row[1] != "" else 13)
			g.add_child(k)
			var d := Label.new()
			d.text = row[1]
			d.add_theme_font_size_override("font_size", 14)
			g.add_child(d)


const _HELP := [
	[["BAUEN", ""], ["Linksklick", "bauen oder auswählen"], ["Ziehen", "Band, Rohr oder Strecke legen"], ["B / P / T", "Band / Rohr / Stapler-Strecke"],
	 ["R", "drehen"], ["Rechtsklick, X", "abreissen"], ["Esc", "zurück zum Auswählen"], ["Tab", "Live- und Edit-Modus"]],
	[["KAMERA", ""], ["Rechts ziehen", "schwenken"], ["Mitte, Shift+Rechts", "drehen"], ["Mausrad", "zoomen"], ["W A S D", "verschieben"],
	 ["Q / E", "drehen"], ["Bild auf / ab", "Stockwerk wechseln"], ["U", "Dach ein / aus"]],
	[["SPIEL", ""], ["Leertaste", "Pause"], ["1 / 2 / 3", "Tempo 1x / 2x / 4x"], ["H", "diese Hilfe"], ["F1 oder ^", "Konsole"]],
]


func toggle_help() -> void:
	_help_panel.visible = not _help_panel.visible
	_sound("oeffnen" if _help_panel.visible else "schliessen")
	_help_panel.reset_size()
	_help_panel.position = (_root.get_viewport_rect().size - _help_panel.size) / 2.0


## Roof trusses and lamps on or off (key U and the "Dach" button).
func toggle_roof() -> void:
	PlotView.show_roof = not PlotView.show_roof
	_roof_btn.set_pressed_no_signal(PlotView.show_roof)


func help_open() -> bool:
	return _help_panel.visible


const _DOCK_TIPS := {
	"dock_eingang": "Lastwagen liefern hier Rohstoffe oder Vorprodukte. Nach dem Bauen anklicken und das Produkt wählen. Steht am Rand der Fabrik.",
	"dock_ausgang": "Lastwagen holen hier fertige Ware ab. Ware per Band oder Stapler anliefern. Steht am Rand der Fabrik.",
	"dock_zug_eingang": "Bahnsteig: ein Zug bringt viel Ware auf einmal. Braucht 4 Randfelder.",
	"dock_zug_ausgang": "Bahnsteig: ein Zug holt viel Ware auf einmal ab. Braucht 4 Randfelder.",
}

const _LOGISTICS_TIPS := {
	"belt": "Trägt Stücke und Paletten in Pfeilrichtung. Ziehen legt eine Strecke.",
	"crossing": "Zwei Bänder kreuzen sich: die Ware fährt geradeaus weiter, in jeder Richtung.",
	"pipe": "Rohrleitung für Flüssigkeiten. Berührende Rohre bilden ein Netz mit einer Flüssigkeit. Läuft auch über Bänder.",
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
	_problems_btn.toggled.connect(func(on: bool) -> void:
		_problems_panel.visible = on
		_close_other_panels(_problems_btn, on))
	h.add_child(_problems_btn)
	_settings_btn = _button("Einstellungen", true)
	var st := _settings_btn
	st.toggled.connect(func(on: bool) -> void:
		_settings_panel.visible = on
		_close_other_panels(st, on))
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
	_floor_add = MenuButton.new()
	_floor_add.text = "+ Stockwerk"
	_floor_add.flat = false
	_floor_add.focus_mode = Control.FOCUS_NONE
	var fp := _floor_add.get_popup()
	fp.add_item("Produktions-Stockwerk", 0)
	fp.add_item("Büro-Stockwerk (eingerichtet, nur Deko)", 1)
	fp.id_pressed.connect(func(id: int) -> void: floor_add_requested.emit(id == 1))
	h.add_child(_floor_add)
	_floor_remove = _button("−")
	_floor_remove.tooltip_text = "Oberstes Stockwerk abreissen (nur wenn leer)"
	_floor_remove.pressed.connect(func() -> void: floor_remove_requested.emit())
	h.add_child(_floor_remove)


## The three panels above the bottom-right bar share one place: opening one
## closes the others.
func _close_other_panels(opened: Button, on: bool) -> void:
	if not on:
		return
	for b: Button in [_problems_btn, _trader_btn, _settings_btn]:
		if b != null and b != opened and b.button_pressed:
			b.button_pressed = false


## Händler-Notausgang (concept "Volles Lager"): pallets in the racks of the
## current plot, sold at the trader price.
func _build_trader_panel() -> void:
	_trader_panel = _panel(_root)
	_trader_panel.anchor_left = 1.0
	_trader_panel.anchor_right = 1.0
	_trader_panel.anchor_top = 1.0
	_trader_panel.anchor_bottom = 1.0
	_trader_panel.offset_left = -560
	_trader_panel.offset_right = -12
	_trader_panel.offset_bottom = -96
	_trader_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_trader_panel.visible = false
	_trader_box = VBoxContainer.new()
	_trader_box.custom_minimum_size.x = 530
	_trader_panel.add_child(_trader_box)


## Rebuilds the trader list when the stock changed.
func _refresh_trader() -> void:
	if _trader_panel == null or not _trader_panel.visible:
		return
	var w: WorldSim = game.world
	var plot: FactoryPlot = game.current_plot
	var stock: Dictionary = w.sellable_pallets(plot)
	var sig := "%d|%s|%s" % [plot.id, str(stock), WorldSim.format_money(w.trader_income)]
	if sig == _trader_sig:
		return
	_trader_sig = sig
	for c in _trader_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "Händler · %s" % plot.name
	title.add_theme_font_size_override("font_size", 18)
	_trader_box.add_child(title)
	var sub := Label.new()
	sub.text = "Kauft Paletten aus den Regalen zu %d %% vom festen Preis." % int(round(float(w.reg.bal("trader", "sell_factor", 0.8)) * 100.0))
	sub.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	_trader_box.add_child(sub)
	if stock.is_empty():
		var e := Label.new()
		e.text = "Keine Paletten im Lager. Der Händler nimmt nur Ware aus Palettenregalen."
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.custom_minimum_size.x = 500
		_trader_box.add_child(e)
	var ids: Array = stock.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return w.reg.display_name(a) < w.reg.display_name(b))
	for pid: String in ids:
		var n := int(stock[pid])
		var per := w.reg.trader_price(pid) * float(w.reg.pallet_size(pid))
		var row := HBoxContainer.new()
		var nm := Label.new()
		nm.text = w.reg.display_name(pid)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		row.add_child(nm)
		var info := Label.new()
		info.text = "%d Pal. · %s je Pal." % [n, WorldSim.format_money(per)]
		info.add_theme_font_override("font", UiTheme.mono())
		info.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
		row.add_child(info)
		var one := _button("1 verkaufen")
		one.pressed.connect(func() -> void: sell_requested.emit(pid, 1, -1, -1))
		row.add_child(one)
		var all := _button("Alle · %s" % WorldSim.format_money(per * n))
		all.add_theme_font_override("font", UiTheme.mono())
		all.pressed.connect(func() -> void: sell_requested.emit(pid, -1, -1, -1))
		row.add_child(all)
		_trader_box.add_child(row)
	if w.trader_income > 0.0:
		var tot := Label.new()
		tot.text = "Bisher verkauft: %s" % WorldSim.format_money(w.trader_income)
		tot.add_theme_color_override("font_color", UiTheme.OK)
		tot.add_theme_font_override("font", UiTheme.mono())
		_trader_box.add_child(tot)
	_fit_trader.call_deferred()


## Grows the trader panel upward from above the bottom bar to its content.
func _fit_trader() -> void:
	var h := _trader_box.get_combined_minimum_size().y + 24.0
	_trader_panel.offset_top = _trader_panel.offset_bottom - h


## Opens the trader list (screenshots, /haendler).
func open_trader() -> void:
	_trader_btn.button_pressed = true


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


## Opens the settings menu (screenshots).
func open_settings() -> void:
	_settings_panel.visible = true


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
	for row: Array in [["Gesamt", "master"], ["Effekte", "effects"], ["Fabrik", "ambience"], ["Musik", "music"], ["Klicks", "ui"]]:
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
	_floor_lbl.text = "%s%s / %d" % [FactoryPlot.floor_name(plot.current_floor), " Büro" if plot.sim.office else "", n]
	_floor_up.disabled = plot.current_floor >= n - 1
	_floor_down.disabled = plot.current_floor <= 0
	var max_f := int(w.reg.bal("floors", "max", 4))
	var top_office := plot.floors[-1].office
	_floor_add.disabled = not plot.edit_mode or n >= max_f or top_office
	_floor_add.tooltip_text = "Stockwerk obendrauf: Produktion oder Büro (eingerichtet, nur Deko, bleibt das oberste)"
	var fp := _floor_add.get_popup()
	fp.set_item_text(0, "Produktions-Stockwerk · %s" % WorldSim.format_money(w.floor_cost(plot)))
	fp.set_item_text(1, "Büro-Stockwerk, eingerichtet · %s" % WorldSim.format_money(w.floor_cost(plot, true)))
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
	var head := HBoxContainer.new()
	v.add_child(head)
	_info_icon = TextureRect.new()
	_info_icon.custom_minimum_size = Vector2(52, 52)
	_info_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_info_icon.visible = false
	head.add_child(_info_icon)
	_info_title = Label.new()
	_info_title.add_theme_font_size_override("font_size", 18)
	_info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_title.custom_minimum_size.x = 230
	_info_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_info_title)
	_info_bars = VBoxContainer.new()
	_info_bars.visible = false
	v.add_child(_info_bars)
	_bar_rate = _bar_row(_info_bars, "Leistung")
	_bar_busy = _bar_row(_info_bars, "Auslastung")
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


## One "name [bar] value" row; returns [ProgressBar, value Label].
func _bar_row(parent: VBoxContainer, name: String) -> Array:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := Label.new()
	l.text = name
	l.custom_minimum_size.x = 86
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	h.add_child(l)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.custom_minimum_size = Vector2(0, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = UiTheme.SUNKEN
	bg.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	var fill := StyleBoxFlat.new()
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	UiTheme.segment(bar)
	h.add_child(bar)
	var val := Label.new()
	val.custom_minimum_size.x = 92
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 13)
	val.add_theme_font_override("font", UiTheme.mono())
	h.add_child(val)
	return [bar, val]


func _set_bar(row: Array, frac: float, color: Color, text: String) -> void:
	var bar: ProgressBar = row[0]
	bar.value = clampf(frac, 0.0, 1.0)
	(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = color
	(row[1] as Label).text = text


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
	_console_log.add_theme_font_override("normal_font", UiTheme.mono())
	_console_log.add_theme_font_size_override("normal_font_size", 13)
	_console_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_console_log)
	_console_input = LineEdit.new()
	_console_input.placeholder_text = "/help"
	_console_input.add_theme_font_override("font", UiTheme.mono())
	_console_input.text_submitted.connect(_on_console_submit)
	_console_input.gui_input.connect(_on_console_key)
	v.add_child(_console_input)
	log_line("[color={DIM}]Debug-Konsole. /help zeigt alle Befehle.[/color]")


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
	log_line("[color={ACCENT}]> %s[/color]" % line)
	command_entered.emit(line)


func log_line(text: String) -> void:
	_console_log.append_text(UiTheme.bb(text) + "\n")


func console_open() -> bool:
	return _console.visible


func toggle_console() -> void:
	_console.visible = not _console.visible
	_sound("oeffnen" if _console.visible else "schliessen")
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
		if c is Control and (c as Control).visible and c != _hint and c != _toast_box and c != _tooltip and c != _card:
			if (c as Control).get_global_rect().has_point(pos):
				return true
	return false


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast_box.modulate.a = clampf(_toast_t, 0.0, 1.0)
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = 0.25
		refresh()
	_update_tooltip()


## Updates every panel from the current game state.
func refresh() -> void:
	var w: WorldSim = game.world
	var plot: FactoryPlot = game.current_plot
	_refresh_trader()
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
		b.queue_redraw()
		b.disabled = plot == null or (not plot.edit_mode and k.begins_with("build"))
	_live_note.visible = plot != null and not plot.edit_mode
	_roof_btn.set_pressed_no_signal(PlotView.show_roof)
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
	_info_bars.visible = false
	_info_icon.visible = false
	if sel.get("kind", "") == "machine" and plot.sim.machines.has(sel["id"]):
		var m: SimMachine = plot.sim.machines[sel["id"]]
		var target: Dictionary = reg.machine_target_rates(m.def_id, m.tier)
		var main_out: String = target.keys()[0]
		var tiers: Array = reg.tiers_of(m.def_id)
		_info_title.text = "%s  (Stufe %s)" % [reg.display_name(m.def_id), tiers[m.tier]["name"]]
		_info_icon.texture = ModelCatalog.icon(m.def_id)
		_info_icon.visible = _info_icon.texture != null
		var col := UiTheme.ampel(m.health(now), plot.edit_mode)
		var st := _state_text(m, plot.edit_mode)
		var ist := m.out_meter.per_minute(now)
		var soll := float(target[main_out])
		var busy := m.busy_meter.fraction(now)
		_info_bars.visible = true
		_set_bar(_bar_rate, ist / maxf(soll, 0.001), col, "%.1f / %.1f%s" % [ist, soll, reg.unit(main_out)])
		_set_bar(_bar_busy, busy, UiTheme.TEAL, "%d %%" % int(round(busy * 100.0)))
		var t := "%s %s\n" % [UiTheme.dot(col), st]
		t += "[color={DIM}]Macht[/color] %s · Strom %.0f kW beim Arbeiten\n" % [_product_bb(main_out, 18), reg.machine_power_kw(m.def_id, m.tier)]
		t += "[color={DIM}]Eingang (Puffer)[/color]"
		for p: String in m.in_buf:
			t += "\n  %s  [b]%d%s[/b]" % [_slot_bb(p), int(m.in_buf[p]), reg.unit(p.split("|")[0])]
		var solid_out := false
		var liquid_out: Array[String] = []
		for p: String in m.out_buf:
			if m.liquid.has(p):
				liquid_out.append("%s %d L" % [reg.display_name(p), int(m.out_buf[p])])
			else:
				solid_out = true
		if solid_out:
			t += "\n[color={DIM}]Ausgang:[/color] %d im Puffer, %d Band/Bänder angeschlossen" % [m.out_count(), m.output_belts.size()]
		if not liquid_out.is_empty():
			t += "\n[color={DIM}]Ausgang (Rohr):[/color] " + ", ".join(liquid_out)
		if not m.liquid.is_empty():
			t += "\n[color={DIM}]Rohrnetze:[/color] %d angeschlossen" % m.nets.size()
			if m.nets.is_empty():
				t += "\n[color={BAD}]Keine Rohrleitung an der Maschine: Flüssigkeiten kommen nur über Rohre.[/color]"
		if solid_out and m.output_belts.is_empty():
			t += "\n[color={BAD}]Kein Ausgangsband: ein Band muss von der Maschine weg zeigen.[/color]"
		_info_text.text = UiTheme.bb(t)
		_info_spark.visible = true
		_info_spark.set_data(m.history, soll)
		_set_extra("machine:%d:%d" % [m.id, m.tier] if plot.edit_mode else "")
	elif sel.get("kind", "") == "dock" and plot.sim.docks.has(sel["id"]) and (plot.sim.docks[sel["id"]] as SimDock).vertical:
		var d: SimDock = plot.sim.docks[sel["id"]]
		_info_icon.texture = ModelCatalog.icon(d.def_id)
		_info_icon.visible = _info_icon.texture != null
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
					t += "\n[color={BAD}]Keine Rohrleitung an diesem Ende.[/color]"
		if not d.is_input:
			t += "\nUnterwegs: %d" % d.outbox.size()
		elif d.blocked:
			t += "\n[color={WAIT}]Rückstau: hier nimmt nichts ab.[/color]"
		elif String(def.get("carries", "")) == "pieces" and d.output_belts.is_empty():
			t += "\n[color={BAD}]Kein Band zeigt weg.[/color]"
		_info_text.text = UiTheme.bb(t)
		_set_extra("vertical|%d|%d|%s" % [d.cell.x, d.cell.y, up] if plot.edit_mode else "")
	elif sel.get("kind", "") == "dock" and plot.sim.docks.has(sel["id"]):
		var d: SimDock = plot.sim.docks[sel["id"]]
		_info_icon.texture = ModelCatalog.icon(d.def_id)
		_info_icon.visible = _info_icon.texture != null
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
				t += "\n[color={WAIT}]Rückstau: das Band nimmt nicht alles ab.[/color]"
			if d.output_belts.is_empty() and plot.sim.warehouse.access.has("dock:%d" % d.id) and d.as_pallets:
				t += "\nStapler holen ab · %d Paletten warten" % d.fork_out.size()
			elif d.output_belts.is_empty():
				t += "\n[color={BAD}]Kein Band zeigt vom Dock weg.[/color]"
			_info_text.text = UiTheme.bb(t)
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
					t += "\n[color={WAIT}]Kopplung voll: die Empfänger-Fabrik nimmt nicht genug ab (läuft sie?).[/color]"
			_info_text.text = UiTheme.bb(t)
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
			t += "\n[color={WAIT}]Rückstau: Band oder Rohr nimmt nicht ab.[/color]"
		if cv.kind != "liquid_unpacker" and cv.output_belts.is_empty():
			t += "\n[color={BAD}]Kein Band zeigt weg.[/color]"
		if cv.kind.begins_with("liquid") and cv.nets.is_empty():
			t += "\n[color={BAD}]Keine Rohrleitung angeschlossen.[/color]"
		_info_text.text = UiTheme.bb(t)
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
			t += "\n[color={WAIT}]Länger als %d Stücke: Durchfluss sinkt. Kürzer bauen oder ein zweites Netz legen.[/color]" % full
		_info_text.text = UiTheme.bb(t)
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
			t += "\n[color={BAD}]Keine Stapler-Strecke am Regal.[/color]"
		_info_text.text = UiTheme.bb(t)
		var free := {}
		for it: Dictionary in r.items:
			if not bool(it.get("res", false)):
				free[it["p"]] = int(free.get(it["p"], 0)) + 1
		_set_extra("rack|%d|%d|%s" % [plot.current_floor, r.id, str(free)] if not free.is_empty() else "")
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
			"auftrag": "[color={BAD}]Kein Auftrag: unten Abholort und Ziel einstellen.[/color]",
			"abholort": "[color={BAD}]Abholort fehlt oder ist nicht an der Strecke.[/color]",
			"palette": "[color={DIM}]Wartet, bis am Abholort eine Palette bereit ist.[/color]",
			"ziel": "[color={WAIT}]Ziel nimmt gerade nichts an (voll oder falsche Ware).[/color]",
		}
		if f.state == SimForklift.State.IDLE and why.has(f.waiting_for):
			t += "\n" + String(why[f.waiting_for])
		if f.wait_t > 0.0:
			t += "\n[color={WAIT}]Wartet auf anderen Stapler.[/color]"
		_info_text.text = UiTheme.bb(t)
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
			t += "[color={DIM}]Edit-Modus: Zeit steht. Tab startet die Fabrik.[/color]\n"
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
			t += "\n[b]Strom[/b]  %.0f kW jetzt / %.0f kW wenn alle arbeiten\n[color={DIM}]Testareal: automatisch angeschlossen.[/color]\n" % [pw.y, pw.x]
		t += _warehouse_text(plot, now)
		if plot.sim.office:
			t += "\n[color={DIM}]Büro-Stockwerk: nur Einrichtung, keine Produktion. Deko-Teile lassen sich verschieben (abreissen und neu setzen).[/color]"
		elif plot.sim.machines.is_empty() and plot.sim.docks.is_empty():
			t += "\nLeer. Links eine Maschine wählen und klicken, oder in der Konsole /demo eingeben."
		_info_text.text = UiTheme.bb(t)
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
		t += "[color={WAIT}]%s: kein Stapler holt hier ab.[/color]\n" % _place_name(plot, k)
	if plot.edit_mode:
		return t
	if waiting > 0 and total > 0 and used >= total:
		t += "[color={BAD}]Engpass: Regale voll, %d Paletten warten. Mehr Regale oder mehr Verlade-Docks.[/color]\n" % waiting
	elif waiting > 0 and util >= 0.9:
		t += "[color={WAIT}]Engpass: Stapler (%d Paletten warten). Mehr Stapler oder kürzere Wege.[/color]\n" % waiting
	elif out_max > 0.0 and out_rate >= out_max * 0.9:
		t += "[color={WAIT}]Engpass: Verlade-Docks laufen am Limit.[/color]\n"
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
	elif key.begins_with("rack|"):
		var parts := key.split("|")
		var fl := int(parts[1])
		var rid := int(parts[2])
		var plot: FactoryPlot = game.current_plot
		var r: SimRack = plot.floors[fl].racks.get(rid)
		var free := {}
		for it: Dictionary in r.items:
			if not bool(it.get("res", false)):
				free[it["p"]] = int(free.get(it["p"], 0)) + 1
		var l := Label.new()
		l.text = "An Händler verkaufen (80 %):"
		_info_extra.add_child(l)
		for pid: String in free:
			var value := 0.0
			for it: Dictionary in r.items:
				if it["p"] == pid and not bool(it.get("res", false)):
					value += game.world.pallet_value(it)
			var b := _button("%s · %d Pal. · %s" % [game.world.reg.display_name(pid), int(free[pid]), WorldSim.format_money(value)])
			b.tooltip_text = "Alle freien Paletten dieser Ware aus diesem Regal verkaufen."
			b.pressed.connect(func() -> void:
				sell_requested.emit(pid, -1, fl, rid)
				_extra_key = "")
			_info_extra.add_child(b)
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
