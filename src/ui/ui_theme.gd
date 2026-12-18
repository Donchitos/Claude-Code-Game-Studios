class_name UiTheme
extends RefCounted
## Stil 7a "Technik Petrol" (design rules: docs/UI-DESIGNREGELN.md).
## Neutral graphite glass panels, one petrol accent, traffic-light states,
## small corners, flat buttons with a dark bottom edge, numbers in a mono
## font, corner marks and a petrol top line on every panel, segmented bars.
## Every UI colour comes from this file; nothing else hard-codes a colour.

# --- Palette (the only UI colours) -------------------------------------
const PANEL := Color(0.086, 0.098, 0.110, 0.94)   ## #16191c, panels and cards
const PANEL_2 := Color(1, 1, 1, 0.06)             ## raised areas inside a panel
const SUNKEN := Color(0, 0, 0, 0.35)              ## inputs, bar backgrounds
const LINE := Color(1, 1, 1, 0.13)                ## borders and separators
const TEXT := Color("#e9edf1")
const TEXT_DIM := Color("#9ea9b4")
const ACCENT := Color("#127c83")                  ## petrol: active, selected, primary
const ACCENT_HOVER := Color("#1a9aa2")
const CORNER := Color("#1a9aa2")                  ## top line and corner marks (= ACCENT_HOVER)
const ACCENT_EDGE := Color("#0b5357")             ## bottom edge of active buttons
const TEAL := Color("#3fb6bd")                    ## light petrol for lines and text on dark
const OK := Color("#7fd88f")
const WAIT := Color("#f2b84b")
const BAD := Color("#ef6b6b")
const GREY := Color("#6b737c")
const MAGENTA := Color("#b04fc9")
const BG := PANEL                                 ## old name, kept for callers

# --- Shape ---------------------------------------------------------------
const RADIUS_PANEL := 6
const RADIUS_BUTTON := 4
const CORNER_LEN := 8.0
const SEGMENT := 8.0                              ## bar segment width incl. gap

static var _mono: Font


## Mono font for numbers, prices, part numbers and the console.
static func mono() -> Font:
	if _mono == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["JetBrains Mono", "DejaVu Sans Mono", "Liberation Mono", "Consolas", "Menlo", "monospace"])
		_mono = f
	return _mono


## Flat panel box in the palette.
static func card(bg: Color = PANEL, radius: int = RADIUS_PANEL) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = LINE
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(12)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 3)
	s.anti_aliasing = true
	return s


static func _button_box(bg: Color, edge: Color, border: Color = LINE) -> StyleBoxFlat:
	var s := card(bg, RADIUS_BUTTON)
	s.border_color = border
	s.set_content_margin_all(7)
	s.shadow_color = edge
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 2)
	return s


## The Godot theme for the whole HUD.
static func make() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_stylebox("panel", "PanelContainer", card())
	t.set_color("font_color", "Label", TEXT)
	var btn := _button_box(PANEL_2, Color(0, 0, 0, 0.45))
	var btn_hover := _button_box(Color(1, 1, 1, 0.11), Color(0, 0, 0, 0.45))
	var btn_pressed := _button_box(ACCENT, ACCENT_EDGE, ACCENT_HOVER)
	var btn_pressed_hover := _button_box(ACCENT_HOVER, ACCENT_EDGE, ACCENT_HOVER)
	var btn_disabled := _button_box(Color(1, 1, 1, 0.02), Color(0, 0, 0, 0.2))
	for type: String in ["Button", "OptionButton", "CheckBox"]:
		t.set_stylebox("normal", type, btn)
		t.set_stylebox("hover", type, btn_hover)
		t.set_stylebox("pressed", type, btn_pressed)
		t.set_stylebox("hover_pressed", type, btn_pressed_hover)
		t.set_stylebox("disabled", type, btn_disabled)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, Color.WHITE)
		t.set_color("font_hover_pressed_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, Color(1, 1, 1, 0.3))
		t.set_color("icon_normal_color", type, TEXT)
	# Check boxes keep a plain row look; only the tick box is accented.
	var flat := StyleBoxEmpty.new()
	flat.set_content_margin_all(4)
	for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(s, "CheckBox", flat)
	var le := card(SUNKEN, RADIUS_BUTTON)
	le.set_content_margin_all(6)
	le.shadow_size = 0
	var le_focus := le.duplicate() as StyleBoxFlat
	le_focus.border_color = ACCENT_HOVER
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", TEXT_DIM)
	t.set_color("caret_color", "LineEdit", TEAL)
	t.set_color("selection_color", "LineEdit", Color(ACCENT, 0.5))
	t.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font("mono_font", "RichTextLabel", mono())
	var bar_bg := card(SUNKEN, 2)
	bar_bg.set_content_margin_all(0)
	bar_bg.shadow_size = 0
	var bar_fill := bar_bg.duplicate() as StyleBoxFlat
	bar_fill.bg_color = ACCENT
	bar_fill.border_color = Color(0, 0, 0, 0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_color("font_color", "ProgressBar", TEXT)
	var tip := card(PANEL, RADIUS_BUTTON)
	tip.set_content_margin_all(8)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", TEXT)
	var pop := card(PANEL, RADIUS_BUTTON)
	pop.set_content_margin_all(6)
	t.set_stylebox("panel", "PopupMenu", pop)
	t.set_stylebox("hover", "PopupMenu", _button_box(ACCENT, ACCENT_EDGE, ACCENT))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_stylebox("separator", "HSeparator", _line_box(false))
	t.set_stylebox("separator", "VSeparator", _line_box(true))
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(1, 1, 1, 0.18)
	grab.set_corner_radius_all(2)
	var grab_hi := grab.duplicate() as StyleBoxFlat
	grab_hi.bg_color = TEAL
	var scroll := StyleBoxFlat.new()
	scroll.bg_color = Color(0, 0, 0, 0.2)
	scroll.set_corner_radius_all(2)
	scroll.content_margin_left = 3
	scroll.content_margin_right = 3
	t.set_stylebox("scroll", "VScrollBar", scroll)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab_hi)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab_hi)
	t.set_constant("separation", "VBoxContainer", 6)
	t.set_constant("separation", "HBoxContainer", 8)
	return t


static func _line_box(vertical: bool) -> StyleBoxLine:
	var s := StyleBoxLine.new()
	s.color = LINE
	s.thickness = 1
	s.vertical = vertical
	return s


## Adds the technical decoration to a panel: a petrol line along the full
## top edge and petrol corner marks in all four corners. The top marks start
## at the line, so line and marks form one bracket.
static func decorate(panel: Control, accent_top: bool = true) -> void:
	panel.draw.connect(func() -> void:
		var w := panel.size.x
		var h := panel.size.y
		var l := CORNER_LEN
		var c := CORNER
		if accent_top:
			panel.draw_rect(Rect2(0, 0, w, 2), c)
		# top: vertical legs hanging from the line
		panel.draw_rect(Rect2(0, 0, 2, l), c)
		panel.draw_rect(Rect2(w - 2, 0, 2, l), c)
		if not accent_top:
			panel.draw_rect(Rect2(0, 0, l, 2), c)
			panel.draw_rect(Rect2(w - l, 0, l, 2), c)
		# bottom
		panel.draw_rect(Rect2(0, h - l, 2, l), c)
		panel.draw_rect(Rect2(0, h - 2, l, 2), c)
		panel.draw_rect(Rect2(w - 2, h - l, 2, l), c)
		panel.draw_rect(Rect2(w - l, h - 2, l, 2), c))


## Splits a progress bar into segments (dark gaps every SEGMENT pixels).
static func segment(bar: Control) -> void:
	bar.draw.connect(func() -> void:
		var x := SEGMENT - 2.0
		while x < bar.size.x:
			bar.draw_rect(Rect2(x, 0, 2, bar.size.y), Color(0, 0, 0, 0.45))
			x += SEGMENT)


## Small status lamp: a dot with a soft glow, drawn on any control.
static func lamp(on: Control, pos: Vector2, color: Color) -> void:
	on.draw_circle(pos, 6.0, Color(color, 0.18))
	on.draw_circle(pos, 3.5, color)


## Turns colour tokens ({DIM}, {OK}, {WAIT}, {BAD}, {ACCENT}) in BBCode text
## into the palette, so rich text uses the same colours as everything else.
static func bb(text: String) -> String:
	return text.replace("{DIM}", "#" + TEXT_DIM.to_html(false)) \
		.replace("{OK}", "#" + OK.to_html(false)) \
		.replace("{WAIT}", "#" + WAIT.to_html(false)) \
		.replace("{BAD}", "#" + BAD.to_html(false)) \
		.replace("{ACCENT}", "#" + TEAL.to_html(false))


static func ampel(state: int, edit_mode: bool) -> Color:
	if edit_mode:
		return GREY
	match state:
		SimMachine.State.WORKING:
			return OK
		SimMachine.State.STARVED:
			return WAIT
		_:
			return BAD


static func dot(color: Color) -> String:
	return "[color=#%s]●[/color]" % color.to_html(false)
