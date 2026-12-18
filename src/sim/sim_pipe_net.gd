class_name SimPipeNet
extends RefCounted
## One connected pipe network: all pipe cells that touch each other. It holds
## a single liquid (locked by the first liquid that enters, until flushed),
## stores up to [member capacity] litres and moves at most [member max_flow]
## litres per minute in and out. Long networks lose flow (see balance "pipe").

var id: int
var cells: Array[Vector2i] = []
var fluid: String = ""        ## locked liquid, "" while unused
var content := 0.0            ## litres in the pipes
var capacity := 0.0           ## litres
var max_flow := 0.0           ## litres per minute after the length loss
var in_meter: RateMeter       ## litres pushed in
var out_meter: RateMeter      ## litres pulled out
var _in_budget := 0.0
var _out_budget := 0.0


func _init(p_id: int, window: float, now: float) -> void:
	id = p_id
	in_meter = RateMeter.new(window, now)
	out_meter = RateMeter.new(window, now)


## Sets capacity and flow from the cell count and the balance values.
func configure(reg: DataRegistry) -> void:
	var n := cells.size()
	capacity = float(reg.bal("pipe", "cell_capacity_l", 100.0)) * n
	max_flow = float(reg.bal("pipe", "max_flow_l_per_min", 1200.0)) * flow_factor(reg, n)
	content = minf(content, capacity)


## Flow factor for a network of [param n] cells: 1.0 up to full_flow_cells,
## then minus flow_loss_per_cell per extra cell, never below min_flow_factor.
static func flow_factor(reg: DataRegistry, n: int) -> float:
	var full := int(reg.bal("pipe", "full_flow_cells", 16))
	var loss := float(reg.bal("pipe", "flow_loss_per_cell", 0.02))
	var low := float(reg.bal("pipe", "min_flow_factor", 0.4))
	return clampf(1.0 - maxf(0.0, float(n - full)) * loss, low, 1.0)


## Refills the per-step flow budgets.
func begin_step(dt: float) -> void:
	_in_budget = max_flow / 60.0 * dt
	_out_budget = max_flow / 60.0 * dt


## True when [param liquid] may enter (same liquid, or the network is unused).
func accepts(liquid: String) -> bool:
	return fluid == liquid or (fluid.is_empty() and content <= 0.0)


## Litres of [param liquid] that may still go in this step.
func room(liquid: String) -> float:
	return maxf(0.0, minf(capacity - content, _in_budget)) if accepts(liquid) else 0.0


## Litres of [param liquid] that may still come out this step.
func available(liquid: String) -> float:
	return maxf(0.0, minf(content, _out_budget)) if fluid == liquid else 0.0


## Pushes up to [param amount] litres; returns how much went in.
func push(liquid: String, amount: float, now: float) -> float:
	if not accepts(liquid):
		return 0.0
	var take := minf(amount, minf(capacity - content, _in_budget))
	if take <= 0.0:
		return 0.0
	fluid = liquid
	content += take
	_in_budget -= take
	in_meter.add(now, take)
	return take


## Pulls up to [param amount] litres of [param liquid]; returns how much came out.
func pull(liquid: String, amount: float, now: float) -> float:
	if fluid != liquid:
		return 0.0
	var take := minf(amount, minf(content, _out_budget))
	if take <= 0.0:
		return 0.0
	content -= take
	_out_budget -= take
	out_meter.add(now, take)
	return take


## Empties the network and unlocks its liquid.
func flush() -> void:
	content = 0.0
	fluid = ""


func fill_fraction() -> float:
	return content / capacity if capacity > 0.0 else 0.0
