class_name SimBelt
extends RefCounted
## One conveyor cell. Items are discrete pieces or pallets with a position 0..1
## along the cell: {"p": product_id, "pos": float, "n": count, "pal": bool}.
## A pallet carries n pieces (or n litres for a liquid pallet).

var cell: Vector2i
var dir: int = 0          ## 0=+x, 1=+y, 2=-x, 3=-y (grid y = world z)
var curved: bool = false  ## fed from the side -> slower (corner_speed_factor)
var speed_factor := 1.0   ## lane of a belt crossing: slower (crossing_speed_factor)
var items: Array[Dictionary] = []  ## front first


func _init(c: Vector2i, d: int) -> void:
	cell = c
	dir = d


## True when a new item can enter at position 0.
func entry_free(spacing: float) -> bool:
	return items.is_empty() or float(items.back()["pos"]) >= spacing


func push(item: Dictionary) -> void:
	var it := item.duplicate()
	it["pos"] = 0.0
	items.append(it)


func target() -> Vector2i:
	return cell + FactorySim.DIRS[dir]


## A single piece of [param product].
static func piece(product: String) -> Dictionary:
	return {"p": product, "n": 1, "pal": false}


## A pallet of [param n] pieces (or litres) of [param product].
static func pallet(product: String, n: int) -> Dictionary:
	return {"p": product, "n": n, "pal": true}
