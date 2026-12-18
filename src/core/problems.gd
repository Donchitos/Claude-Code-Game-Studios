class_name Problems
extends RefCounted
## The central notification list (concept "Hilfs-Tools"): collects what is
## wrong in the running factories, sorted by severity (production stop >
## bottleneck > warning), newest first within the same severity. It only
## names the problem, never the fix. Plots in edit mode are skipped (their
## time stands still).
##
## A problem: {"key", "kind", "sev", "text", "plot_id", "floor", "cell",
## "since"}. kind is one of KINDS; each kind can be muted for the alarm
## sound in the settings.

const KINDS := {
	"stopp": "Produktionsstopp",
	"lager_voll": "Lager voll",
	"engpass": "Engpass",
	"warnung": "Warnung",
}
const SEVERITY := {"stopp": 3, "lager_voll": 3, "engpass": 2, "warnung": 1}

var items: Array[Dictionary] = []
var _first_seen: Dictionary = {}   ## key -> game seconds when it showed up
var _min_age: float
var _share: float


## [param min_age_s]: plot time before anything is reported (start-up),
## [param share]: part of the last minute a machine must be stuck.
func _init(min_age_s: float = 20.0, share: float = 0.5) -> void:
	_min_age = min_age_s
	_share = share


## Rescans [param world]. Returns the problems that are new since the last
## scan (for the alarm sound).
func scan(world: WorldSim, clock: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for p: FactoryPlot in world.plots:
		if p.edit_mode:
			continue
		for fi in p.floors.size():
			_scan_floor(world.reg, p, fi, found)
	var fresh: Array[Dictionary] = []
	var keep := {}
	for e: Dictionary in found:
		keep[e["key"]] = true
		if not _first_seen.has(e["key"]):
			_first_seen[e["key"]] = clock
			fresh.append(e)
		e["since"] = _first_seen[e["key"]]
	for k: String in _first_seen.keys():
		if not keep.has(k):
			_first_seen.erase(k)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["sev"]) != int(b["sev"]):
			return int(a["sev"]) > int(b["sev"])
		return float(a["since"]) > float(b["since"]))
	items = found
	return fresh


func _add(out: Array[Dictionary], kind: String, p: FactoryPlot, fi: int, cell: Vector2i, text: String) -> void:
	out.append({"key": "%s|%d|%d|%d|%d" % [kind, p.id, fi, cell.x, cell.y], "kind": kind, "sev": SEVERITY[kind], "text": text, "plot_id": p.id, "floor": fi, "cell": cell})


func _where(p: FactoryPlot, fi: int) -> String:
	return p.name if p.floors.size() == 1 else "%s %s" % [p.name, FactoryPlot.floor_name(fi)]


func _scan_floor(reg: DataRegistry, p: FactoryPlot, fi: int, out: Array[Dictionary]) -> void:
	var sim := p.floors[fi]
	var now := sim.time
	if now < _min_age:
		return
	var where := _where(p, fi)
	for m: SimMachine in sim.machines.values():
		var name := reg.display_name(m.def_id)
		if m.blocked_meter.fraction(now) >= _share:
			_add(out, "stopp", p, fi, m.origin, "%s · %s: Ausgang voll, steht" % [where, name])
		elif m.starved_meter.fraction(now) >= _share and not m.last_missing.is_empty():
			_add(out, "engpass", p, fi, m.origin, "%s · %s wartet auf %s" % [where, name, reg.display_name(m.last_missing)])
	var wh := sim.warehouse
	if not sim.racks.is_empty():
		var free := 0
		for r: SimRack in sim.racks.values():
			free += r.free_places()
		if free == 0 and wh.waiting_pallets() > 0:
			var r0: SimRack = sim.racks.values()[0]
			_add(out, "lager_voll", p, fi, r0.origin, "%s · Lager voll, %d Paletten warten (Händler kauft ab)" % [where, wh.waiting_pallets()])
	for k: String in wh.unserved_pickups():
		var c := wh.cell_of(k)
		_add(out, "warnung", p, fi, c, "%s · An %s holt kein Stapler ab" % [where, c])
	for f: SimForklift in wh.forklifts:
		if f.state == SimForklift.State.IDLE and f.waiting_for == "auftrag":
			_add(out, "warnung", p, fi, f.cell, "%s · Stapler bei %s hat keinen Auftrag" % [where, f.cell])
