class_name TestBase
extends RefCounted
## Base for unit tests: assertions report to the runner.

var runner: Object


func check(cond: bool, msg: String) -> void:
	if not cond:
		runner.call("fail", msg)


func check_near(a: float, b: float, tol: float, msg: String) -> void:
	if absf(a - b) > tol:
		runner.call("fail", "%s (ist %.2f, erwartet %.2f ± %.2f)" % [msg, a, b, tol])


## Registry built from the real data files.
func real_registry() -> DataRegistry:
	var reg := DataRegistry.new()
	reg.load_from_dir()
	return reg


## Runs [param sim] for [param seconds] in 0.05 s steps.
func run_sim(sim: FactorySim, seconds: float) -> void:
	var steps := int(seconds / 0.05)
	for i in steps:
		sim.step(0.05)
