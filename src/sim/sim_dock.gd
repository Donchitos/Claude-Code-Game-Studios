class_name SimDock
extends RefCounted
## Entry dock (delivers a product at a fixed rate, as pieces or as pallets),
## exit dock (takes pieces and pallets away at limited loading rates), or a
## debug spawnbox (entry dock anywhere; a liquid spawnbox feeds adjacent pipes).
## A coupled exit dock sends what it loads to the entry dock of another plot
## (see WorldSim.link_docks); that entry dock then delivers those goods.

var id: int
var def_id: String
var cell: Vector2i
var cells: Array[Vector2i] = []      ## all cells (a train dock is a platform of several)
var rotation := 0
var is_input := true
var is_spawnbox := false
var product: String = ""
var as_pallets := false              ## entry: deliver pallets instead of pieces
var rate_per_min: float = 60.0       ## pieces per minute (litres for a liquid spawnbox)
var pallet_rate_per_min: float = 4.0 ## pallets per minute
var meter: RateMeter                 ## entry: items sent; exit: pieces taken
var pallet_meter: RateMeter          ## pallets sent or taken
var delivered: Dictionary = {}       ## exit: product -> total pieces (litres)
var product_meters: Dictionary = {}  ## exit: product -> RateMeter (pieces/litres)
var blocked := false                 ## entry: last item could not leave
var output_belts: Array[Vector2i] = []
var nets: Array[SimPipeNet] = []     ## liquid spawnbox: adjacent pipe networks
var linked := false                  ## coupled to a dock in another plot (or floor)
var vertical := false                ## one end of a floor connection (shaft, lift, riser)
var outbox: Array[Dictionary] = []   ## coupled exit: items loaded, not yet on the way
var inbox: Array[Dictionary] = []    ## coupled entry: {"item": Dictionary, "wait": seconds}
var fork_out: Array[Dictionary] = [] ## entry without belt: pallets waiting for a forklift
var link_cap := 30                   ## coupled exit: refuse loading when outbox is this full
var _acc := 0.0
var _pal_acc := 0.0
var _rr := 0
var _window := 60.0
var _created := 0.0


func _init(p_id: int, p_def_id: String, p_cell: Vector2i, input: bool, rate: float, pallet_rate: float, window: float, now: float) -> void:
	id = p_id
	def_id = p_def_id
	cell = p_cell
	cells = [p_cell]
	is_input = input
	rate_per_min = rate
	pallet_rate_per_min = pallet_rate
	meter = RateMeter.new(window, now)
	pallet_meter = RateMeter.new(window, now)
	_window = window
	_created = now


## Entry side: how many items (pieces or pallets) are ready to send this step.
func produce(dt: float) -> int:
	var r := pallet_rate_per_min if as_pallets else rate_per_min
	_acc = minf(_acc + r / 60.0 * dt, 4.0)
	return int(floor(_acc))


func consume_one() -> void:
	_acc -= 1.0


## Exit side: accepts a piece or a pallet if the loading rate allows it.
func try_accept(item: Dictionary, now: float) -> bool:
	var pal := bool(item.get("pal", false))
	if linked and outbox.size() >= link_cap:
		return false
	if pal:
		if _pal_acc < 1.0:
			return false
		_pal_acc -= 1.0
		pallet_meter.add(now, 1.0)
	else:
		if _acc < 1.0:
			return false
		_acc -= 1.0
	var p := String(item["p"])
	var n := float(item.get("n", 1))
	delivered[p] = int(delivered.get(p, 0)) + int(n)
	meter.add(now, n)
	if not product_meters.has(p):
		product_meters[p] = RateMeter.new(_window, _created)
	(product_meters[p] as RateMeter).add(now, n)
	if linked:
		outbox.append(item.duplicate())
	return true


## Exit side: refills the loading budgets once per step.
func refill(dt: float) -> void:
	_acc = minf(_acc + rate_per_min / 60.0 * dt, 2.0)
	_pal_acc = minf(_pal_acc + pallet_rate_per_min / 60.0 * dt, 1.0)


## Coupled entry side: lets the travel time pass and refills the unloading
## budgets (pieces and pallets separately).
func linked_tick(dt: float) -> void:
	for e: Dictionary in inbox:
		e["wait"] = float(e["wait"]) - dt
	_acc = minf(_acc + rate_per_min / 60.0 * dt, 4.0)
	_pal_acc = minf(_pal_acc + pallet_rate_per_min / 60.0 * dt, 1.0)


## Coupled entry side: the next arrived item if the unloading rate allows it,
## or an empty dictionary.
func linked_peek() -> Dictionary:
	if inbox.is_empty() or float(inbox[0]["wait"]) > 0.0:
		return {}
	var item: Dictionary = inbox[0]["item"]
	if bool(item.get("pal", false)):
		return item if _pal_acc >= 1.0 else {}
	return item if _acc >= 1.0 else {}


## Coupled entry side: the peeked item left onto a belt.
func linked_pop(now: float) -> void:
	var item: Dictionary = inbox.pop_front()["item"]
	if bool(item.get("pal", false)):
		_pal_acc -= 1.0
		pallet_meter.add(now, 1.0)
	else:
		_acc -= 1.0
	meter.add(now, 1.0)


func next_belt_index() -> int:
	if output_belts.is_empty():
		return -1
	_rr = (_rr + 1) % output_belts.size()
	return _rr
