class_name SimConverter
extends RefCounted
## Palettierer, Entpacker, Flüssig-Palettierer and Flüssig-Entpacker.
## They only change the form of goods, pallets are free and endless:
## - palletizer: pieces from belts -> one pallet of pallet_size pieces
## - unpacker: pallet from a belt -> pieces onto the outgoing belts
## - liquid_palletizer: litres from an adjacent pipe -> liquid pallet
## - liquid_unpacker: liquid pallet from a belt -> litres into adjacent pipes

var id: int
var def_id: String
var kind: String
var cell: Vector2i
var product: String = ""     ## what it handles right now ("" = idle)
var amount := 0.0            ## pieces or litres collected / still to unpack
var target := 0              ## pallet size of the current product
var pending: Array[Dictionary] = []  ## finished pallets waiting for a belt
var pack_timer := 0.0
var in_meter: RateMeter      ## pieces or litres taken in
var out_meter: RateMeter     ## pallets made (palletizers) or pieces/litres out
var output_belts: Array[Vector2i] = []
var nets: Array[SimPipeNet] = []
var blocked := false         ## output could not leave last step
var _rr := 0
var _acc := 0.0
var _reg: DataRegistry
var _def: Dictionary


func _init(p_id: int, p_def_id: String, p_cell: Vector2i, reg: DataRegistry, window: float, now: float) -> void:
	id = p_id
	def_id = p_def_id
	cell = p_cell
	_reg = reg
	_def = reg.logistics[def_id]
	kind = String(_def.get("kind", "palletizer"))
	in_meter = RateMeter.new(window, now)
	out_meter = RateMeter.new(window, now)


func is_palletizer() -> bool:
	return kind == "palletizer" or kind == "liquid_palletizer"


## Offers a belt item; returns true when taken.
func try_accept(item: Dictionary, now: float) -> bool:
	var p := String(item["p"])
	var pal := bool(item.get("pal", false))
	match kind:
		"palletizer":
			if pal or _reg.is_liquid(p) or pending.size() >= 1:
				return false
			if product.is_empty():
				product = p
				target = _reg.pallet_size(p)
			if p != product or amount >= target:
				return false
			amount += 1.0
			in_meter.add(now, 1.0)
			return true
		"unpacker":
			if not pal or _reg.is_liquid(p) or amount > 0.0:
				return false
			product = p
			amount = float(item["n"])
			in_meter.add(now, 1.0)
			return true
		"liquid_unpacker":
			if not pal or not _reg.is_liquid(p) or amount > 0.0:
				return false
			product = p
			amount = float(item["n"])
			in_meter.add(now, 1.0)
			return true
	return false


## Advances packing, filling or draining. Belt pushes are done by FactorySim.
func step(dt: float, now: float) -> void:
	match kind:
		"palletizer":
			if not product.is_empty() and amount >= target and pending.is_empty():
				pack_timer += dt
				if pack_timer >= float(_def.get("pack_time_s", 2.0)):
					_finish_pallet(now)
		"liquid_palletizer":
			if not pending.is_empty():
				return
			var want := _reg.pallet_size(product) - amount if not product.is_empty() else float(_reg.bal("pallet", "liquid_l", 1000))
			var budget := minf(want, float(_def.get("fill_l_per_minute", 1200.0)) / 60.0 * dt)
			for n: SimPipeNet in nets:
				if budget <= 0.0:
					break
				if n.fluid.is_empty() or (not product.is_empty() and n.fluid != product):
					continue
				var got := n.pull(n.fluid, budget, now)
				if got > 0.0:
					product = n.fluid
					target = _reg.pallet_size(product)
					amount += got
					budget -= got
					in_meter.add(now, got)
			if not product.is_empty() and amount >= float(target) - 0.001:
				_finish_pallet(now)
		"liquid_unpacker":
			if amount <= 0.0:
				return
			var budget := minf(amount, float(_def.get("drain_l_per_minute", 1200.0)) / 60.0 * dt)
			blocked = true
			for n: SimPipeNet in nets:
				if budget <= 0.0:
					break
				var put := n.push(product, budget, now)
				if put > 0.0:
					blocked = false
					amount -= put
					budget -= put
					out_meter.add(now, put)
			if amount <= 0.001:
				amount = 0.0
				product = ""
				blocked = false


func _finish_pallet(now: float) -> void:
	pending.append(SimBelt.pallet(product, target))
	out_meter.add(now, 1.0)
	amount = 0.0
	pack_timer = 0.0
	product = ""


## Unpacker: how many pieces may leave this step (rate-limited).
func unpack_ready(dt: float) -> int:
	if kind != "unpacker" or amount <= 0.0:
		_acc = 0.0
		return 0
	_acc = minf(_acc + float(_def.get("unpack_per_minute", 120.0)) / 60.0 * dt, 4.0)
	return mini(int(floor(_acc)), int(amount))


## Unpacker: one piece left onto a belt.
func unpacked_one(now: float) -> void:
	_acc -= 1.0
	amount -= 1.0
	out_meter.add(now, 1.0)
	if amount <= 0.0:
		amount = 0.0
		product = ""


func next_belt_index() -> int:
	if output_belts.is_empty():
		return -1
	_rr = (_rr + 1) % output_belts.size()
	return _rr
