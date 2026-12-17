class_name MeshInstancer
extends Node3D
## Draws many copies of catalog models (products on belts, pallets, ...)
## with one MultiMesh per model key. Each frame: [method begin], [method add]
## per copy, [method commit]. A key without a model file falls back to a
## coloured box, so a missing .glb never hides goods.

## Size of the fallback box (standing on the copy's origin).
var fallback_size := Vector3(0.55, 0.4, 0.55)

var _mmi: Dictionary = {}       ## key -> MultiMeshInstance3D
var _pending: Dictionary = {}   ## key -> Array[Transform3D] (this frame)
var _fallback_xf: Array[Transform3D] = []
var _fallback_col: Array[Color] = []
var _fallback: MultiMeshInstance3D


func _ready() -> void:
	_fallback = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = fallback_size
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	box.material = mat
	mm.mesh = box
	_fallback.multimesh = mm
	add_child(_fallback)


func begin() -> void:
	for k: String in _pending:
		(_pending[k] as Array).clear()
	_fallback_xf.clear()
	_fallback_col.clear()


## One copy of the model for [param key] at [param xf] (base on xf's origin).
func add(key: String, xf: Transform3D, fallback_color: Color = Color.WHITE) -> void:
	if ModelCatalog.mesh(key).is_empty():
		_fallback_xf.append(xf.translated_local(Vector3(0, fallback_size.y * 0.5, 0)))
		_fallback_col.append(fallback_color)
		return
	if not _pending.has(key):
		_pending[key] = []
	(_pending[key] as Array).append(xf)


func commit() -> void:
	for key: String in _pending:
		var list: Array = _pending[key]
		var mi: MultiMeshInstance3D = _mmi.get(key)
		if mi == null:
			if list.is_empty():
				continue
			mi = _make(key)
		var mm := mi.multimesh
		if mm.instance_count < list.size():
			mm.instance_count = maxi(list.size(), mm.instance_count * 2 + 8)
		var base: Transform3D = ModelCatalog.mesh(key)[1]
		for i in list.size():
			mm.set_instance_transform(i, (list[i] as Transform3D) * base)
		mm.visible_instance_count = list.size()
	if _fallback == null:
		return
	var fm := _fallback.multimesh
	if fm.instance_count < _fallback_xf.size():
		fm.instance_count = maxi(_fallback_xf.size(), fm.instance_count * 2 + 8)
	for i in _fallback_xf.size():
		fm.set_instance_transform(i, _fallback_xf[i])
		fm.set_instance_color(i, _fallback_col[i])
	fm.visible_instance_count = _fallback_xf.size()


## Copies drawn last frame for [param key] (models and fallback boxes).
func count(key: String = "") -> int:
	if key.is_empty():
		var n := _fallback_xf.size()
		for k: String in _pending:
			n += (_pending[k] as Array).size()
		return n
	return (_pending.get(key, []) as Array).size()


func _make(key: String) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ModelCatalog.mesh(key)[0]
	mi.multimesh = mm
	add_child(mi)
	_mmi[key] = mi
	return mi
