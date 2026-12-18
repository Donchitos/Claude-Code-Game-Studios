class_name SimForklift
extends RefCounted
## One forklift on the track network. Carries one pallet. The player sets
## where it picks up and where it brings pallets (see ForkliftSystem.set_job). Moves cell by cell
## along a shortest path; [member progress] runs 0..1 between [member cell]
## and [member next].

enum State { IDLE, TO_PICK, PICKING, TO_DROP, DROPPING }

var id: int
var cell: Vector2i
var next: Vector2i
var moving := false
var progress := 0.0
var dir := 0
var path: Array[Vector2i] = []
var state: State = State.IDLE
var cargo: Dictionary = {}
var src_key := ""              ## player setting: where to pick up ("" = nothing set)
var dst_key := ""              ## player setting: where to bring pallets
var waiting_for := ""          ## why idle: "auftrag", "abholort", "palette", "ziel"
var job: Dictionary = {}       ## current trip: {"src": key, "dst": key, "pick": cell, "drop": cell}
var timer := 0.0
var wait_t := 0.0
var assign_t := 0.0
var busy_meter: RateMeter      ## seconds with a job
var trip_meter: RateMeter      ## pallets delivered


func _init(p_id: int, p_cell: Vector2i, window: float, now: float) -> void:
	id = p_id
	cell = p_cell
	next = p_cell
	busy_meter = RateMeter.new(window, now)
	trip_meter = RateMeter.new(window, now)


## Smooth position in cells (x, y) for drawing.
func draw_pos() -> Vector2:
	if not moving:
		return Vector2(cell)
	return Vector2(cell).lerp(Vector2(next), progress)


func on_track() -> bool:
	return state != State.IDLE and state != State.PICKING and state != State.DROPPING
