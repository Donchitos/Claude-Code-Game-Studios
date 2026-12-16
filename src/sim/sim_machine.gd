class_name SimMachine
extends RefCounted
## A placed production machine: input buffers, a recipe cycle, an output buffer.

enum State { STARVED, WORKING, BLOCKED }

var id: int
var def_id: String
var origin: Vector2i
var rotation: int
var size: Vector2i
var tier: int = 0
var in_buf: Dictionary = {}    ## product -> count
var out_buf: Dictionary = {}   ## product -> count
var crafting := false
var progress := 0.0
var state: State = State.STARVED
var missing: String = ""       ## first missing input when starved
var last_missing: String = ""  ## last input it had to wait for (kept while working)
var out_meter: RateMeter       ## main output pieces
var busy_meter: RateMeter      ## seconds spent working
var starved_meter: RateMeter   ## seconds spent waiting for input
var blocked_meter: RateMeter   ## seconds spent with a full output
var history: PackedFloat32Array = PackedFloat32Array()
var output_belts: Array[Vector2i] = []
var _rr := 0

var _recipe: Dictionary
var _buf_in: int
var _buf_out: int
var _speed: float


func _init(p_id: int, p_def_id: String, p_origin: Vector2i, p_rotation: int, reg: DataRegistry, now: float) -> void:
	id = p_id
	def_id = p_def_id
	origin = p_origin
	rotation = p_rotation
	size = reg.footprint(def_id, rotation)
	var def: Dictionary = reg.machines[def_id]
	_recipe = def["recipe"]
	_buf_in = int(def.get("buffer", {}).get("input", 8))
	_buf_out = int(def.get("buffer", {}).get("output", 6))
	_speed = reg.tier_speed(def_id, tier)
	var window: float = float(reg.bal("stats_window_s", "", 60.0))
	out_meter = RateMeter.new(window, now)
	busy_meter = RateMeter.new(window, now)
	starved_meter = RateMeter.new(window, now)
	blocked_meter = RateMeter.new(window, now)
	for p: String in _recipe["inputs"]:
		in_buf[p] = 0
	for p: String in _recipe["outputs"]:
		out_buf[p] = 0


func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(origin + Vector2i(x, y))
	return out


func contains(c: Vector2i) -> bool:
	return c.x >= origin.x and c.y >= origin.y and c.x < origin.x + size.x and c.y < origin.y + size.y


## Offers one piece; returns true if it was taken into the input buffer.
func try_accept(product: String) -> bool:
	var slot := slot_for(product)
	if slot.is_empty():
		return false
	if int(in_buf[slot]) >= _buf_in:
		return false
	in_buf[slot] = int(in_buf[slot]) + 1
	return true


## Input slot that takes [param product] ("a|b" slots take either), or "".
func slot_for(product: String) -> String:
	if in_buf.has(product):
		return product
	for slot: String in in_buf:
		if slot.contains("|") and product in slot.split("|"):
			return slot
	return ""


## Changes the machine tier (speed factor from the data).
func set_tier(t: int, reg: DataRegistry) -> void:
	tier = t
	_speed = reg.tier_speed(def_id, tier)


func out_count() -> int:
	var n := 0
	for p: String in out_buf:
		n += int(out_buf[p])
	return n


func _outputs_fit() -> bool:
	var add := 0
	for p: String in _recipe["outputs"]:
		add += int(_recipe["outputs"][p])
	return out_count() + add <= _buf_out


## Advances the recipe by [param dt] seconds.
func step(dt: float, now: float) -> void:
	if crafting:
		if progress < 1.0:
			progress += dt * _speed / float(_recipe["craft_time"])
			busy_meter.add(now, dt)
			state = State.WORKING
		if progress >= 1.0:
			if _outputs_fit():
				var made := 0
				for p: String in _recipe["outputs"]:
					out_buf[p] = int(out_buf[p]) + int(_recipe["outputs"][p])
					made += int(_recipe["outputs"][p])
				out_meter.add(now, made)
				crafting = false
				progress = 0.0
			else:
				progress = 1.0
				state = State.BLOCKED
				blocked_meter.add(now, dt)
				return
	if not crafting:
		missing = ""
		for p: String in _recipe["inputs"]:
			if int(in_buf[p]) < int(_recipe["inputs"][p]):
				missing = p
				break
		if not missing.is_empty():
			last_missing = missing
		if missing.is_empty():
			for p: String in _recipe["inputs"]:
				in_buf[p] = int(in_buf[p]) - int(_recipe["inputs"][p])
			crafting = true
			progress = 0.0
			state = State.WORKING
		else:
			state = State.BLOCKED if not _outputs_fit() else State.STARVED
			if state == State.BLOCKED:
				blocked_meter.add(now, dt)
			else:
				starved_meter.add(now, dt)


## State for the traffic light, judged over the stats window instead of the
## current instant: working at >= [param healthy] utilisation, otherwise
## whichever of waiting or blocked took more time.
func health(now: float, healthy: float = 0.9) -> State:
	if busy_meter.fraction(now) >= healthy:
		return State.WORKING
	if blocked_meter.total(now) > starved_meter.total(now):
		return State.BLOCKED
	return State.STARVED


## Pops the next product to send out (round robin over output types), or "".
func peek_output() -> String:
	for p: String in out_buf:
		if int(out_buf[p]) > 0:
			return p
	return ""


func take_output(product: String) -> void:
	out_buf[product] = int(out_buf[product]) - 1


func next_belt_index() -> int:
	if output_belts.is_empty():
		return -1
	_rr = (_rr + 1) % output_belts.size()
	return _rr
