extends SceneTree
## Minimal headless test runner: runs every *_test.gd under res://tests/unit,
## calls each test_* method, prints results and exits 0 (all pass) or 1.
## Run: godot --headless --path . -s res://tests/run_tests.gd

var _failures: Array[String] = []
var _count := 0


func _initialize() -> void:
	var files: Array[String] = []
	_collect("res://tests/unit", files)
	files.sort()
	for f in files:
		var script: GDScript = load(f)
		if script == null or not script.can_instantiate():
			_failures.append("%s: konnte nicht geladen oder kompiliert werden" % f)
			continue
		for m: Dictionary in script.get_script_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			var inst: Object = script.new()
			inst.set("runner", self)
			_count += 1
			var before := _failures.size()
			inst.call(name)
			print(("  ok   " if _failures.size() == before else "  FAIL ") + f.get_file() + "::" + name)
	print("\n%d Tests, %d Fehler" % [_count, _failures.size()])
	for f in _failures:
		print("  - " + f)
	quit(0 if _failures.is_empty() and _count > 0 else 1)


func _collect(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_collect(dir + "/" + sub, out)
	for file in d.get_files():
		if file.ends_with("_test.gd"):
			out.append(dir + "/" + file)


func fail(msg: String) -> void:
	_failures.append(msg)
