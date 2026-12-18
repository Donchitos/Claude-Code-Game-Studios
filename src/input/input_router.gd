class_name InputRouter
extends Node
## Translates mouse and keyboard events into game intents (signals), so the
## rest of the game never reads raw events. Touch can be added here later.

signal hover_moved(screen_pos: Vector2)
signal primary_pressed(screen_pos: Vector2)
signal primary_dragged(screen_pos: Vector2)
signal primary_released(screen_pos: Vector2)
signal secondary_clicked(screen_pos: Vector2)
signal orbit_requested(delta: Vector2)
signal pan_requested(delta: Vector2)
signal zoom_requested(steps: float)
signal action(name: String)
signal keyboard_pan(v: Vector2)

const DRAG_THRESHOLD := 6.0

var enabled := true
var _primary_down := false
var _secondary_down := false
var _secondary_moved := 0.0
var _middle_down := false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event as InputEventKey)
		return
	if not enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				_primary_down = mb.pressed
				if mb.pressed:
					primary_pressed.emit(mb.position)
				else:
					primary_released.emit(mb.position)
			MOUSE_BUTTON_RIGHT:
				if mb.pressed:
					_secondary_down = true
					_secondary_moved = 0.0
				else:
					if _secondary_down and _secondary_moved < DRAG_THRESHOLD:
						secondary_clicked.emit(mb.position)
					_secondary_down = false
			MOUSE_BUTTON_MIDDLE:
				_middle_down = mb.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if mb.pressed:
					zoom_requested.emit(1.0)
			MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					zoom_requested.emit(-1.0)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		hover_moved.emit(mm.position)
		if _middle_down or (_secondary_down and mm.shift_pressed):
			orbit_requested.emit(mm.relative)
		elif _secondary_down:
			_secondary_moved += mm.relative.length()
			pan_requested.emit(mm.relative)
		if _primary_down:
			primary_dragged.emit(mm.position)


func _key(k: InputEventKey) -> void:
	match k.keycode:
		KEY_R:
			action.emit("rotate")
		KEY_TAB:
			action.emit("toggle_mode")
		KEY_SPACE:
			action.emit("toggle_pause")
		KEY_X, KEY_DELETE:
			action.emit("tool_demolish")
		KEY_B:
			action.emit("tool_belt")
		KEY_P:
			action.emit("tool_pipe")
		KEY_T:
			action.emit("tool_track")
		KEY_ESCAPE:
			action.emit("tool_select")
		KEY_H:
			action.emit("toggle_help")
		KEY_U:
			action.emit("toggle_roof")
		KEY_PAGEUP:
			action.emit("floor_up")
		KEY_PAGEDOWN:
			action.emit("floor_down")
		KEY_F1, KEY_QUOTELEFT, KEY_ASCIICIRCUM:
			action.emit("toggle_console")
		KEY_1:
			action.emit("speed_1")
		KEY_2:
			action.emit("speed_2")
		KEY_3:
			action.emit("speed_4")


func _process(delta: float) -> void:
	if not enabled:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit:
		return
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if v != Vector2.ZERO:
		keyboard_pan.emit(v * delta * 60.0)
	if Input.is_key_pressed(KEY_Q):
		orbit_requested.emit(Vector2(-4.0, 0.0))
	if Input.is_key_pressed(KEY_E):
		orbit_requested.emit(Vector2(4.0, 0.0))
