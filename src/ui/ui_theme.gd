class_name UiTheme
extends RefCounted
## Dark, clean glass style from the concept: anthracite background, petrol
## accent, turquoise second series, traffic-light states, rounded cards.

const BG := Color(0.09, 0.11, 0.14, 0.78)
const BORDER := Color(1, 1, 1, 0.12)
const ACCENT := Color("#2f6f86")
const ACCENT_HOVER := Color("#3a87a1")
const TEAL := Color("#4fc3c9")
const TEXT := Color("#e6ebf0")
const TEXT_DIM := Color("#9aa6b2")
const OK := Color("#3fbf6a")
const WAIT := Color("#e0a030")
const BAD := Color("#e04848")
const MAGENTA := Color("#b04fc9")
const GREY := Color("#6b737c")


static func card(bg: Color = BG, radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(12)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	s.anti_aliasing = true
	return s


static func make() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_stylebox("panel", "PanelContainer", card())
	t.set_color("font_color", "Label", TEXT)
	var btn := card(Color(1, 1, 1, 0.06), 10)
	btn.set_content_margin_all(7)
	btn.shadow_size = 0
	var btn_hover := btn.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(1, 1, 1, 0.12)
	var btn_pressed := btn.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = ACCENT
	btn_pressed.border_color = ACCENT_HOVER
	var btn_disabled := btn.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color(1, 1, 1, 0.02)
	for type: String in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, btn)
		t.set_stylebox("hover", type, btn_hover)
		t.set_stylebox("pressed", type, btn_pressed)
		t.set_stylebox("hover_pressed", type, btn_pressed)
		t.set_stylebox("disabled", type, btn_disabled)
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_pressed_color", type, Color.WHITE)
		t.set_color("font_hover_pressed_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, Color(1, 1, 1, 0.3))
	var le := card(Color(0, 0, 0, 0.35), 8)
	le.set_content_margin_all(6)
	le.shadow_size = 0
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	t.set_color("default_color", "RichTextLabel", TEXT)
	var bar_bg := card(Color(1, 1, 1, 0.08), 6)
	bar_bg.set_content_margin_all(0)
	bar_bg.shadow_size = 0
	var bar_fill := bar_bg.duplicate() as StyleBoxFlat
	bar_fill.bg_color = ACCENT
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_color("font_color", "ProgressBar", TEXT)
	var tip := card(Color(0.07, 0.09, 0.12, 0.92), 10)
	tip.set_content_margin_all(8)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_constant("separation", "VBoxContainer", 6)
	t.set_constant("separation", "HBoxContainer", 8)
	return t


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
