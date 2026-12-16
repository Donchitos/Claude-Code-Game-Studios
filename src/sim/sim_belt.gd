class_name SimBelt
extends RefCounted
## One conveyor cell. Items are discrete pieces with a position 0..1 along the cell.

var cell: Vector2i
var dir: int = 0          ## 0=+x, 1=+y, 2=-x, 3=-y (grid y = world z)
var curved: bool = false  ## fed from the side -> slower (corner_speed_factor)
var items: Array[Dictionary] = []  ## front first: {"p": product_id, "pos": float}


func _init(c: Vector2i, d: int) -> void:
	cell = c
	dir = d


## True when a new item can enter at position 0.
func entry_free(spacing: float) -> bool:
	return items.is_empty() or float(items.back()["pos"]) >= spacing


func push(product: String) -> void:
	items.append({"p": product, "pos": 0.0})


func target() -> Vector2i:
	return cell + FactorySim.DIRS[dir]
