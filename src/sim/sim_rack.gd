class_name SimRack
extends RefCounted
## A pallet rack: a fixed number of pallet places, any products mixed.
## Forklifts reach it from adjacent track cells.

var id: int
var def_id: String
var origin: Vector2i
var rotation: int
var size: Vector2i
var slots: int
var items: Array[Dictionary] = []   ## stored pallets; "res" = reserved for pickup
var reserved_in := 0                ## places promised to forklifts on their way


func _init(p_id: int, p_def_id: String, p_origin: Vector2i, p_rotation: int, reg: DataRegistry) -> void:
	id = p_id
	def_id = p_def_id
	origin = p_origin
	rotation = p_rotation
	size = reg.footprint(def_id, rotation)
	slots = int(reg.logistics[def_id].get("slots", 8))


func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(origin + Vector2i(x, y))
	return out


## Places not taken and not promised.
func free_places() -> int:
	return slots - items.size() - reserved_in


## First stored pallet not yet promised to a forklift, or -1.
func first_unreserved() -> int:
	for i in items.size():
		if not bool(items[i].get("res", false)):
			return i
	return -1
