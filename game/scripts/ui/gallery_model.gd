extends RefCounted

# Keep one close-up model per viewer. Rapid clicks replace the next request.
signal loaded(scene: PackedScene)

var scene: PackedScene
var _target := ""
var _pending := ""


func request(kind: String, upgraded: bool) -> void:
	request_path("res://assets/models/gallery/%s%s.glb" % [kind, "_upgraded" if upgraded else ""])


func request_path(path: String) -> void:
	_target = path
	if scene and scene.resource_path == _target:
		loaded.emit(scene)
		return
	scene = null
	if _pending.is_empty():
		_start()


func _start() -> void:
	if ResourceLoader.load_threaded_request(_target, "PackedScene") == OK:
		_pending = _target
	else:
		loaded.emit(null)


func poll() -> void:
	if _pending.is_empty():
		return
	if ResourceLoader.load_threaded_get_status(_pending) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var path := _pending
	_pending = ""
	var result := ResourceLoader.load_threaded_get(path) as PackedScene
	if path != _target:
		_start()
		return
	scene = result
	loaded.emit(scene)


func clear() -> void:
	# Every threaded request needs a matching get, even on an early exit.
	if not _pending.is_empty():
		ResourceLoader.load_threaded_get(_pending)
		_pending = ""
	scene = null
