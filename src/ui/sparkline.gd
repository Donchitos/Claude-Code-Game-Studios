class_name Sparkline
extends Control
## Small line chart of a value history (Ist-Durchsatz). Line in the accent
## colour, a dashed target line in turquoise.

var values: PackedFloat32Array = PackedFloat32Array()
var target := 0.0
var line_color := UiTheme.ACCENT_HOVER


func set_data(v: PackedFloat32Array, t: float) -> void:
	values = v
	target = t
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(1, 1, 1, 0.04))
	var top := maxf(target * 1.25, 1.0)
	for v in values:
		top = maxf(top, v * 1.1)
	if target > 0.0:
		var ty := size.y - target / top * size.y
		var x := 0.0
		while x < size.x:
			draw_line(Vector2(x, ty), Vector2(minf(x + 5.0, size.x), ty), UiTheme.TEAL, 1.0)
			x += 9.0
	if values.size() < 2:
		return
	var pts := PackedVector2Array()
	var n := values.size()
	for i in n:
		pts.append(Vector2(float(i) / float(n - 1) * size.x, size.y - values[i] / top * size.y))
	draw_polyline(pts, line_color, 2.0, true)
