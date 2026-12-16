class_name FactoryPlot
extends RefCounted
## A factory plot placed in the test area: its sim, position and mode.

var id: int
var name: String
var size_id: String
var origin: Vector2i          ## cell offset in the test area
var sim: FactorySim
var edit_mode := true         ## edit mode pauses this plot's time


func _init(p_id: int, p_name: String, p_size_id: String, p_origin: Vector2i, sim_: FactorySim) -> void:
	id = p_id
	name = p_name
	size_id = p_size_id
	origin = p_origin
	sim = sim_


func contains_world_cell(c: Vector2i) -> bool:
	var l := c - origin
	return sim.in_bounds(l)


func to_local(c: Vector2i) -> Vector2i:
	return c - origin
