@tool
class_name LogicBrickModuleLoader
extends RefCounted

var base_dir: String = "res://scripts"

var _script_cache: Dictionary = {}   # path -> GDScript
var _instance_cache: Dictionary = {} # path -> RefCounted instance
var _modification_times: Dictionary = {} # path -> last observed file modification time


func clear_cache() -> void:
	_script_cache.clear()
	_instance_cache.clear()
	_modification_times.clear()


func parse_spec(spec: String) -> Dictionary:
	var s := spec.strip_edges()
	if s.is_empty():
		return {}

	if ":" in s:
		var parts := s.rsplit(":", true, 1)
		if parts.size() != 2 or parts[0].strip_edges().is_empty() or not parts[1].strip_edges().is_valid_identifier():
			return {}
		return {"path": parts[0].strip_edges(), "func": parts[1].strip_edges()}

	var last_dot := s.rfind(".")
	if last_dot <= 0 or last_dot >= s.length() - 1:
		return {}

	var mod_part := s.substr(0, last_dot).replace(".", "/")
	var func_part := s.substr(last_dot + 1)
	var clean_base := base_dir.trim_suffix("/")
	return {"path": "%s/%s.gd" % [clean_base, mod_part], "func": func_part}


func call_module(spec: String, cont: LogicBrickControllerContext, debug_reload: bool = false) -> void:
	var parsed := parse_spec(spec)
	if parsed.is_empty():
		push_warning("LogicBrickModuleLoader: Invalid module spec '%s'. Use 'script.func' or 'res://path.gd:func'." % spec)
		return

	var path: String = parsed["path"]
	var func_name: String = parsed["func"]
	if debug_reload:
		_reload_if_changed(path)

	var script: GDScript = _get_script(path)
	if script == null:
		return

	var method_info := _find_script_method(script, func_name)
	if method_info.is_empty():
		push_warning("LogicBrickModuleLoader: Function '%s' not found in '%s'." % [func_name, path])
		return

	var flags: int = int(method_info.get("flags", 0))
	if (flags & METHOD_FLAG_STATIC) != 0:
		script.call(func_name, cont)
		return

	# Non-static fallback: cache a single instance per script (like a Python module)
	var inst: Object = _instance_cache.get(path)
	if inst == null:
		if not script.can_instantiate():
			push_warning("LogicBrickModuleLoader: Script '%s' cannot be instantiated for non-static func '%s'." % [path, func_name])
			return
		var obj: Variant = script.new()
		if not (obj is Object):
			push_warning("LogicBrickModuleLoader: Instantiating '%s' did not return an Object." % path)
			return
		inst = obj as Object
		_instance_cache[path] = inst

	if inst.has_method(func_name):
		inst.call(func_name, cont)
	else:
		push_warning("LogicBrickModuleLoader: Instance of '%s' does not have method '%s'." % [path, func_name])


func call_script_resource(path: String, cont: LogicBrickControllerContext) -> void:
	var clean_path := path.strip_edges()
	if clean_path.is_empty() or not clean_path.ends_with(".gd"):
		push_warning("LogicBrickModuleLoader: Direct script controller requires a .gd resource path.")
		return
	var script := _get_script(clean_path)
	if script == null:
		return
	if not script.can_instantiate():
		push_warning("LogicBrickModuleLoader: Script '%s' cannot be instantiated." % clean_path)
		return
	var instance := script.new()
	if instance.has_method("run"):
		instance.call("run", cont)
	else:
		push_warning("LogicBrickModuleLoader: Direct controller script '%s' must define run(context)." % clean_path)


func _reload_if_changed(path: String) -> void:
	if not path.begins_with("res://"):
		return
	var absolute_path := ProjectSettings.globalize_path(path)
	var modified := FileAccess.get_modified_time(absolute_path)
	if modified == 0:
		return
	if int(_modification_times.get(path, modified)) != modified:
		_script_cache.erase(path)
		_instance_cache.erase(path)
		ResourceLoader.load(path, "GDScript", ResourceLoader.CACHE_MODE_REPLACE)
	_modification_times[path] = modified


func _get_script(path: String) -> GDScript:
	if _script_cache.has(path):
		return _script_cache[path] as GDScript

	if not ResourceLoader.exists(path):
		push_warning("LogicBrickModuleLoader: Script not found at '%s'." % path)
		return null

	var res := load(path)
	if not (res is GDScript):
		push_warning("LogicBrickModuleLoader: Resource at '%s' is not a GDScript." % path)
		return null

	var script := res as GDScript
	_script_cache[path] = script
	return script


func _find_script_method(script: GDScript, func_name: String) -> Dictionary:
	for info in script.get_script_method_list():
		if str(info.get("name", "")) == func_name:
			return info
	return {}
