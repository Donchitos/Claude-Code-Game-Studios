class_name GameSettings
extends RefCounted
## The simple Phase-0 settings menu (concept "Einstellungen-Menü"): volume
## of effects and music, window or fullscreen, shadows, and which alarm
## kinds sound. Kept in user://settings.json. With an empty path it lives in
## memory only (tests).

const DEFAULT_PATH := "user://settings.json"

var path: String
var effects := 0.8          ## 0..1
var music := 0.5            ## 0..1
var fullscreen := false
var shadows := true
var muted_alarms: Dictionary = {}   ## Problems kind -> true when silent


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY:
		return
	effects = clampf(float(d.get("effects", effects)), 0.0, 1.0)
	music = clampf(float(d.get("music", music)), 0.0, 1.0)
	fullscreen = bool(d.get("fullscreen", fullscreen))
	shadows = bool(d.get("shadows", shadows))
	var m: Variant = d.get("muted_alarms", {})
	if typeof(m) == TYPE_DICTIONARY:
		muted_alarms = m


## True when the alarm sound for [param kind] should play.
func alarm_on(kind: String) -> bool:
	return not bool(muted_alarms.get(kind, false))


func save() -> void:
	if path.is_empty():
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"effects": effects, "music": music, "fullscreen": fullscreen, "shadows": shadows, "muted_alarms": muted_alarms}, "  "))
