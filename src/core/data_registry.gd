class_name DataRegistry
extends RefCounted
## Loads products, machines, docks, plots and balance values from JSON.
##
## Nothing about products or recipes is hard-coded: new products and machines
## are added by editing the files in [code]res://assets/data/[/code].
## Use [method load_from_dir] for the game and [method load_from_dicts] in tests.

const DEFAULT_DIR := "res://assets/data"

var products: Dictionary = {}        ## id -> product dict
var product_order: Array[String] = []
var machines: Dictionary = {}        ## id -> machine dict
var machine_order: Array[String] = []
var logistics: Dictionary = {}       ## id -> logistics dict (belts)
var docks: Dictionary = {}           ## id -> dock dict
var dock_order: Array[String] = []
var plot_sizes: Dictionary = {}      ## id -> plot size dict
var plot_order: Array[String] = []
var start_plot: String = ""
var plot_gap_cells: int = 4
var balance: Dictionary = {}
var visuals: Dictionary = {}         ## sector templates and palettes
var errors: Array[String] = []
var _prices: Dictionary = {}         ## product -> fixed unit price (memo)


## Loads all factory_*.json files from [param dir]. Returns false and fills
## [member errors] when a file is missing or a reference is broken.
func load_from_dir(dir: String = DEFAULT_DIR) -> bool:
	var files := {
		"products": dir + "/factory_products.json",
		"machines": dir + "/factory_machines.json",
		"balance": dir + "/factory_balance.json",
		"plots": dir + "/factory_plots.json",
		"visuals": dir + "/factory_visuals.json",
	}
	var parsed := {}
	for key: String in files:
		var text := FileAccess.get_file_as_string(files[key])
		if text.is_empty():
			errors.append("Datei fehlt oder ist leer: %s" % files[key])
			continue
		var data: Variant = JSON.parse_string(text)
		if typeof(data) != TYPE_DICTIONARY:
			errors.append("Kein gültiges JSON: %s" % files[key])
			continue
		parsed[key] = data
	if not errors.is_empty():
		return false
	visuals = parsed["visuals"]
	return load_from_dicts(parsed["products"], parsed["machines"], parsed["balance"], parsed["plots"])


## Loads from already-parsed dictionaries (used by tests).
func load_from_dicts(p: Dictionary, m: Dictionary, b: Dictionary, pl: Dictionary) -> bool:
	for prod: Dictionary in p.get("products", []):
		products[prod["id"]] = prod
		product_order.append(prod["id"])
	for mach: Dictionary in m.get("machines", []):
		machines[mach["id"]] = mach
		machine_order.append(mach["id"])
	for lg: Dictionary in m.get("logistics", []):
		logistics[lg["id"]] = lg
	for dk: Dictionary in m.get("docks", []):
		docks[dk["id"]] = dk
		dock_order.append(dk["id"])
	for ps: Dictionary in pl.get("plot_sizes", []):
		plot_sizes[ps["id"]] = ps
		plot_order.append(ps["id"])
	start_plot = pl.get("start_plot", plot_order[0] if not plot_order.is_empty() else "")
	plot_gap_cells = int(pl.get("plot_gap_cells", 4))
	balance = b
	_validate()
	return errors.is_empty()


func _validate() -> void:
	for id: String in machines:
		var recipe: Dictionary = machines[id].get("recipe", {})
		for key: String in ["inputs", "outputs"]:
			for slot: String in recipe.get(key, {}):
				for prod_id in slot.split("|"):
					if not products.has(prod_id):
						errors.append("Maschine '%s' nutzt unbekanntes Produkt '%s'" % [id, prod_id])
		if float(recipe.get("craft_time", 0.0)) <= 0.0:
			errors.append("Maschine '%s' hat keine gültige craft_time" % id)


## Footprint of a definition (machine, belt or dock) for a rotation 0..3.
func footprint(def_id: String, rotation: int) -> Vector2i:
	var def := get_def(def_id)
	var s: Array = def.get("size", [1, 1])
	var size := Vector2i(int(s[0]), int(s[1]))
	if rotation % 2 == 1:
		return Vector2i(size.y, size.x)
	return size


## Returns the definition for any buildable id, or an empty dict.
func get_def(def_id: String) -> Dictionary:
	if machines.has(def_id):
		return machines[def_id]
	if logistics.has(def_id):
		return logistics[def_id]
	if docks.has(def_id):
		return docks[def_id]
	return {}


## Display name for a product, machine or dock id.
func display_name(id: String) -> String:
	if products.has(id):
		return products[id]["name"]
	var def := get_def(id)
	return def.get("name", id)


## Raw products (delivered through docks).
func raw_products() -> Array[String]:
	var out: Array[String] = []
	for id in product_order:
		if products[id].get("kind", "") == "raw":
			out.append(id)
	return out


## Finds a product id by id or (case-insensitive) display name.
func find_product(query: String) -> String:
	var q := query.strip_edges().to_lower()
	for id in product_order:
		if id == q or String(products[id]["name"]).to_lower() == q:
			return id
	var qs := q.replace(" ", "_").replace("-", "_")
	for id in product_order:
		if id == qs:
			return id
	return ""


## Theoretical output per minute of a machine at a tier (product -> count/min).
func machine_target_rates(machine_id: String, tier: int = 0) -> Dictionary:
	var def: Dictionary = machines[machine_id]
	var recipe: Dictionary = def["recipe"]
	var speed := tier_speed(machine_id, tier)
	var cycles_per_min := 60.0 / float(recipe["craft_time"]) * speed
	var out := {}
	for prod_id: String in recipe["outputs"]:
		out[prod_id] = cycles_per_min * float(recipe["outputs"][prod_id])
	return out


## Tier list of a machine (own "tiers" or default_tiers from the balance file).
## Power a machine draws while it works, in kW: its own "power_kw" value,
## or power.kw_per_cell times its cells; higher tiers draw
## speed ^ power.tier_exponent times as much.
func machine_power_kw(machine_id: String, tier: int) -> float:
	var def: Dictionary = machines.get(machine_id, {})
	if def.is_empty():
		return 0.0
	var kw := float(def.get("power_kw", -1.0))
	if kw < 0.0:
		var s: Array = def.get("size", [1, 1])
		kw = float(bal("power", "kw_per_cell", 15.0)) * int(s[0]) * int(s[1])
	var tiers := tiers_of(machine_id)
	var speed := float(tiers[clampi(tier, 0, tiers.size() - 1)].get("speed", 1.0))
	return kw * pow(speed, float(bal("power", "tier_exponent", 1.2)))


func tiers_of(machine_id: String) -> Array:
	var t: Array = machines[machine_id].get("tiers", [])
	if t.is_empty():
		t = balance.get("default_tiers", [])
	if t.is_empty():
		t = [{"name": "I", "speed": 1.0}]
	return t


## Speed factor of a machine tier (0 = I).
func tier_speed(machine_id: String, tier: int) -> float:
	var tiers := tiers_of(machine_id)
	return float(tiers[clampi(tier, 0, tiers.size() - 1)].get("speed", 1.0))


## Price to go from [param tier] to the next tier, or -1 when at the top.
func upgrade_cost(machine_id: String, tier: int) -> float:
	var tiers := tiers_of(machine_id)
	if tier + 1 >= tiers.size():
		return -1.0
	return float(machines[machine_id].get("cost", 0.0)) * float(tiers[tier + 1].get("upgrade_cost", 1.0))


func is_liquid(product_id: String) -> bool:
	return products.has(product_id) and products[product_id].get("state", "solid") == "liquid"


## True when a machine moves a liquid and so needs pipes next to it.
func needs_pipes(machine_id: String) -> bool:
	var recipe: Dictionary = machines[machine_id]["recipe"]
	for key: String in ["inputs", "outputs"]:
		for slot: String in recipe[key]:
			for p in slot.split("|"):
				if is_liquid(p):
					return true
	return false


## Logistics kind of a buildable: belt, pipe, palletizer, unpacker,
## liquid_palletizer, liquid_unpacker; "" for machines and docks.
func logistics_kind(def_id: String) -> String:
	if not logistics.has(def_id):
		return ""
	return String(logistics[def_id].get("kind", "belt"))


## True for the four pallet converters.
func is_converter(def_id: String) -> bool:
	return logistics_kind(def_id) in ["palletizer", "unpacker", "liquid_palletizer", "liquid_unpacker"]


## Pieces per pallet of a solid product, or litres per pallet of a liquid.
func pallet_size(product_id: String) -> int:
	if is_liquid(product_id):
		return int(bal("pallet", "liquid_l", 1000))
	var prod: Dictionary = products.get(product_id, {})
	if prod.has("pallet_size"):
		return int(prod["pallet_size"])
	var by_kind: Dictionary = bal("pallet", "size_by_kind", {})
	return int(by_kind.get(prod.get("kind", "intermediate"), 40))


## Unit after an amount: " L" for liquids, "" for pieces.
func unit(product_id: String) -> String:
	return " L" if is_liquid(product_id) else ""


## Display name of an input slot ("a|b" -> "A oder B").
func slot_name(slot: String) -> String:
	var names: Array[String] = []
	for p in slot.split("|"):
		names.append(display_name(p))
	return " oder ".join(names)


## Products an entry dock can deliver, raw materials first. Liquids come as
## liquid pallets.
func dock_products() -> Array[String]:
	var out: Array[String] = []
	for kind: String in ["raw", "intermediate", "final"]:
		for id in product_order:
			if products[id].get("kind", "") == kind:
				out.append(id)
	return out


## Nested balance lookup, e.g. [code]bal("belt", "speed_cells_per_s")[/code].
func bal(section: String, key: String = "", fallback: Variant = null) -> Variant:
	if key.is_empty():
		return balance.get(section, fallback)
	var sec: Variant = balance.get(section, {})
	if typeof(sec) != TYPE_DICTIONARY:
		return fallback
	return sec.get(key, fallback)


## Fixed price of one piece (liquids: one litre) of [param product_id]:
## raw goods from balance "trader", made goods from the value of their
## inputs plus machine time, over the cheapest machine; a product may set its
## own "price". The city price in later phases; traders pay
## [method trader_price].
func price(product_id: String) -> float:
	return _price(product_id, {})


func _price(pid: String, visiting: Dictionary) -> float:
	if _prices.has(pid):
		return _prices[pid]
	var prod: Dictionary = products.get(pid, {})
	if prod.has("price"):
		_prices[pid] = float(prod["price"])
		return _prices[pid]
	var raw := float(bal("trader", "raw_price_liquid_l", 0.05)) if is_liquid(pid) else float(bal("trader", "raw_price", 4.0))
	if visiting.has(pid):
		return raw
	visiting[pid] = true
	var best := -1.0
	for mid: String in machine_order:
		var recipe: Dictionary = machines[mid].get("recipe", {})
		var outs: Dictionary = recipe.get("outputs", {})
		if not outs.has(pid):
			continue
		var cost := float(recipe.get("craft_time", 1.0)) * float(bal("trader", "per_craft_second", 1.0))
		for slot: String in recipe.get("inputs", {}):
			var cheapest := INF
			for alt in slot.split("|"):
				cheapest = minf(cheapest, _price(alt, visiting))
			cost += cheapest * float(recipe["inputs"][slot])
		var total_out := 0.0
		for o: String in outs:
			total_out += float(outs[o])
		var unit := cost * float(bal("trader", "markup", 1.2)) / maxf(total_out, 0.001)
		if best < 0.0 or unit < best:
			best = unit
	visiting.erase(pid)
	var result := best if best > 0.0 else raw
	_prices[pid] = result
	return result


## What an outside trader pays for one piece (litre): sell_factor × price.
func trader_price(product_id: String) -> float:
	return price(product_id) * float(bal("trader", "sell_factor", 0.8))
