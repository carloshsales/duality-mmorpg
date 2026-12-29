# Headless test runner for the Duality client.
# Usage: godot --headless --path client-godot --script res://tests/run_tests.gd
#
# Discovers every test_*.gd under res://tests (subfolders included), sorted by
# path, and runs every zero-argument test_*() method of each file (test files
# extend RefCounted).
# A test passes when it returns true. Returning false or a String is a
# failure, and the String is the reason.
# A file that fails to load, fails to instantiate or has no test_*() method
# counts as one failure.
# Prints "N passou M falhou" and exits 0 when nothing failed, 1 otherwise.
extends SceneTree

const TESTS_DIR := "res://tests"
const TEST_FILE_PREFIX := "test_"
const TEST_METHOD_PREFIX := "test_"

var _passed := 0
var _failed := 0


# A function aborted by a runtime error returns null, so a falsy result here
# means the runner itself broke and the counters cannot be trusted.
func _initialize() -> void:
	if not _run_all():
		printerr("ERRO: o runner parou antes do fim; resumo nao confiavel")
		quit(1)
		return
	print("")
	print("%d passou %d falhou" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _run_all() -> bool:
	var paths := _discover_tests()
	for path in paths:
		if not _run_file(path):
			_fail(_label(path), "o runner abortou neste arquivo; ver o erro do Godot")
	if paths.is_empty():
		_fail(TESTS_DIR, "nenhum arquivo %s*.gd encontrado" % TEST_FILE_PREFIX)
	return true


# Lists every test_*.gd under res://tests, subfolders included.
func _discover_tests() -> Array[String]:
	var found: Array[String] = []
	_collect_tests(TESTS_DIR, found)
	found.sort()
	return found


func _collect_tests(dir_path: String, found: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return

	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var entry_path := "%s/%s" % [dir_path, entry]
		if dir.current_is_dir():
			_collect_tests(entry_path, found)
		elif entry.begins_with(TEST_FILE_PREFIX) and entry.ends_with(".gd"):
			found.append(entry_path)
		entry = dir.get_next()
	dir.list_dir_end()


# Path relative to res://tests, used to name the file in the output.
func _label(path: String) -> String:
	return path.trim_prefix(TESTS_DIR + "/")


func _run_file(path: String) -> bool:
	var label := _label(path)

	var script := load(path) as Script
	if script == null or not script.can_instantiate():
		_fail(label, _load_failure_detail(path))
		return true

	var instance: Object = script.new()
	if instance == null:
		_fail(label, "nao foi possivel instanciar o script")
		return true

	var methods := _test_methods(instance)
	if methods.is_empty():
		_fail(label, "nenhum metodo %s*() encontrado" % TEST_METHOD_PREFIX)
		return true

	for method in methods:
		var result: Variant = instance.call(method)
		if result is bool and result:
			_passed += 1
			print("PASS %s::%s" % [label, method])
		else:
			_fail("%s::%s" % [label, method], _result_detail(result))

	return true


# Zero-argument test_*() methods of the instance, in alphabetical order.
func _test_methods(instance: Object) -> Array[String]:
	var methods: Array[String] = []
	for info in instance.get_method_list():
		var method_name: String = info.get("name", "")
		var args: Array = info.get("args", [])
		if method_name.begins_with(TEST_METHOD_PREFIX) and args.is_empty():
			methods.append(method_name)
	methods.sort()
	return methods


func _result_detail(result: Variant) -> String:
	if result is String and result != "":
		return result
	if result is bool:
		return "retornou false"
	return "retornou %s; esperado true" % str(result)


# The engine writes the reason a script fails to load only to stderr, so the
# file is parsed again in a separate Godot process (--check-only) to capture
# it next to the FAIL line.
func _load_failure_detail(path: String) -> String:
	var lines := _parser_lines(path)
	if lines.is_empty():
		return "nao carregou (sem detalhe do Godot)"
	return "nao carregou\n" + "\n".join(lines)


func _parser_lines(path: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var output: Array = []
	var args := PackedStringArray([
		"--headless",
		"--path",
		ProjectSettings.globalize_path("res://"),
		"--check-only",
		"--script",
		path,
	])
	OS.execute(OS.get_executable_path(), args, output, true)
	for chunk in output:
		for line in str(chunk).split("\n"):
			var text := line.strip_edges()
			if text != "" and not text.begins_with("Godot Engine"):
				lines.append(text)
	return lines


func _fail(label: String, detail: String) -> void:
	_failed += 1
	var parts := detail.split("\n")
	var text := "FAIL %s: %s" % [label, parts[0]]
	for extra in parts.slice(1):
		text += "\n    " + extra.strip_edges()
	print(text)
