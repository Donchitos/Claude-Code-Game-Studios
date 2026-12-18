class_name BlueprintStore
extends RefCounted
## Named blueprints, kept in a JSON file ([code]user://blueprints.json[/code]
## in the game). With an empty path the store lives in memory only (tests).

const DEFAULT_PATH := "user://blueprints.json"

var path: String
var items: Dictionary = {}   ## name -> layout


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) == TYPE_DICTIONARY:
		items = data.get("blueprints", {})


func names() -> Array[String]:
	var out: Array[String] = []
	for n: String in items:
		out.append(n)
	out.sort()
	return out


func has(name: String) -> bool:
	return items.has(name)


func get_layout(name: String) -> Dictionary:
	return items.get(name, {})


func put(layout: Dictionary) -> void:
	items[String(layout["name"])] = layout
	_save()


func remove(name: String) -> bool:
	var ok := items.erase(name)
	_save()
	return ok


func _save() -> void:
	if path.is_empty():
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"schema_version": 1, "blueprints": items}, "  "))
