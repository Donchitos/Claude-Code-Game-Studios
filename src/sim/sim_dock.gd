class_name SimDock
extends RefCounted
## Entry dock (delivers a raw product at a fixed rate), exit dock (takes pieces
## away at a limited loading rate), or a debug spawnbox (entry dock anywhere).

var id: int
var def_id: String
var cell: Vector2i
var is_input := true
var is_spawnbox := false
var product: String = ""
var rate_per_min: float = 60.0
var meter: RateMeter                 ## pieces delivered (in) or taken (out)
var delivered: Dictionary = {}       ## exit: product -> total count
var product_meters: Dictionary = {}  ## exit: product -> RateMeter
var blocked := false                 ## entry: last piece could not leave
var output_belts: Array[Vector2i] = []
var _acc := 0.0
var _rr := 0
var _window := 60.0
var _created := 0.0


func _init(p_id: int, p_def_id: String, p_cell: Vector2i, input: bool, rate: float, window: float, now: float) -> void:
	id = p_id
	def_id = p_def_id
	cell = p_cell
	is_input = input
	rate_per_min = rate
	meter = RateMeter.new(window, now)
	_window = window
	_created = now


## Entry side: how many pieces are ready to send this step.
func produce(dt: float) -> int:
	_acc = minf(_acc + rate_per_min / 60.0 * dt, 4.0)
	return int(floor(_acc))


func consume_one() -> void:
	_acc -= 1.0


## Exit side: accepts a piece if the loading rate allows it.
func try_accept(p: String, now: float) -> bool:
	if _acc < 1.0:
		return false
	_acc -= 1.0
	delivered[p] = int(delivered.get(p, 0)) + 1
	meter.add(now, 1.0)
	if not product_meters.has(p):
		product_meters[p] = RateMeter.new(_window, _created)
	(product_meters[p] as RateMeter).add(now, 1.0)
	return true


## Exit side: refills the loading budget once per step.
func refill(dt: float) -> void:
	_acc = minf(_acc + rate_per_min / 60.0 * dt, 2.0)


func next_belt_index() -> int:
	if output_belts.is_empty():
		return -1
	_rr = (_rr + 1) % output_belts.size()
	return _rr
