# Source guards for the sim rules of docs/pre-alpha.md: pure GDScript, no
# float, no global RNG or clock, no Node/SceneTree/Input, no `/` or `%`
# operator, no Dictionary iteration, no dependency on view, adapters or tests,
# and a single TICKS_PER_SECOND.
#
# The guard reads the source of every script under res://sim, subfolders
# included, so it also covers code that has no test yet.
extends RefCounted

const SimWorld = preload("res://sim/world.gd")

const SIM_DIR := "res://sim"
const BASE_MODULES: Array[String] = ["grid.gd", "imath.gd", "movement.gd", "rng.gd", "world.gd"]

# Identifiers and types the sim must not use. Matched as plain text, so Node3D,
# InputEvent, randi_range and randomize are caught as well.
const FORBIDDEN_WORDS: Array[String] = [
	"float", "randi", "randf", "randomize", "Time", "Node", "SceneTree", "Input",
	"OS.", "Engine", "Performance",
	"Vector", "Color", "Transform", "Basis", "Quaternion", "Plane", "Rect2", "AABB", "Projection",
]

# Float constants of the engine, matched as whole words.
const FORBIDDEN_CONSTANTS: Array[String] = ["PI", "TAU", "INF", "NAN"]

# Builtins that return float, matched as calls.
const FORBIDDEN_CALLS: Array[String] = [
	"sqrt", "pow", "sin", "cos", "tan", "asin", "acos", "atan", "atan2", "exp", "log",
	"deg_to_rad", "rad_to_deg", "absf", "clampf", "signf", "snapped", "snappedf",
	"fposmod", "fmod", "lerp", "lerpf", "round", "roundf", "floorf", "ceilf",
	"maxf", "minf", "wrapf", "move_toward", "smoothstep", "ease",
]

# Methods that iterate a Dictionary.
const FORBIDDEN_METHODS: Array[String] = [".keys(", ".values(", ".items("]

# Layers the sim must not depend on.
const FORBIDDEN_PATHS: Array[String] = ["res://view/", "res://adapters/", "res://tests/", "res://scenes/"]

var _word_patterns: Array[RegEx] = []
var _constant_patterns: Array[RegEx] = []
var _call_patterns: Array[RegEx] = []
var _float_pattern := RegEx.new()
var _hex_pattern := RegEx.new()
var _array_pattern := RegEx.new()
var _loop_pattern := RegEx.new()


func _init() -> void:
	for word in FORBIDDEN_WORDS:
		_word_patterns.append(_compile(word.replace(".", "\\.")))
	for constant in FORBIDDEN_CONSTANTS:
		_constant_patterns.append(_compile("\\b%s\\b" % constant))
	for call in FORBIDDEN_CALLS:
		_call_patterns.append(_compile("(?<![A-Za-z0-9_])%s\\(" % call))
	_float_pattern = _compile("\\d\\.\\d|\\d\\.(?!\\d)|(?<![A-Za-z0-9_])\\.\\d|\\d[eE][+-]?\\d")
	_hex_pattern = _compile("0x[0-9A-Fa-f]+")
	_array_pattern = _compile("([A-Za-z_][A-Za-z0-9_]*)\\s*:\\s*(?:Array|Packed[A-Za-z0-9]*Array)\\b")
	_loop_pattern = _compile("\\bfor\\s+[A-Za-z_][A-Za-z0-9_]*\\s+in\\s+(.+?)\\s*:")


func test_sim_has_the_base_modules() -> Variant:
	var names: Array[String] = []
	for path in _sim_files():
		names.append(path.get_file())
	for module in BASE_MODULES:
		if not names.has(module):
			return "modulo %s nao encontrado em %s" % [module, SIM_DIR]
	return true


func test_sim_scripts_extend_refcounted() -> Variant:
	for path in _sim_files():
		var declared: bool = false
		for line in _code_lines(path):
			var code: String = line[1]
			if code.strip_edges().begins_with("extends "):
				declared = true
				if code.strip_edges() != "extends RefCounted":
					return "%s: %s" % [path.get_file(), code.strip_edges()]
		if not declared:
			return "%s nao declara extends" % path.get_file()
	return true


func test_sim_has_no_forbidden_words() -> Variant:
	for path in _sim_files():
		for line in _code_lines(path):
			var code: String = line[1]
			for i in range(FORBIDDEN_WORDS.size()):
				if _word_patterns[i].search(code) != null:
					return "%s:%d usa '%s': %s" % [path.get_file(), line[0], FORBIDDEN_WORDS[i], code.strip_edges()]
			for i in range(FORBIDDEN_CONSTANTS.size()):
				if _constant_patterns[i].search(code) != null:
					return "%s:%d usa '%s': %s" % [path.get_file(), line[0], FORBIDDEN_CONSTANTS[i], code.strip_edges()]
	return true


func test_sim_has_no_float_literals() -> Variant:
	for path in _sim_files():
		for line in _code_lines(path):
			var code: String = line[1]
			if _float_pattern.search(_hex_pattern.sub(code, "", true)) != null:
				return "%s:%d tem literal float: %s" % [path.get_file(), line[0], code.strip_edges()]
	return true


func test_sim_has_no_float_builtins() -> Variant:
	for path in _sim_files():
		for line in _code_lines(path):
			var code: String = line[1]
			for i in range(FORBIDDEN_CALLS.size()):
				if _call_patterns[i].search(code) != null:
					return "%s:%d chama '%s', que devolve float: %s" % [path.get_file(), line[0], FORBIDDEN_CALLS[i], code.strip_edges()]
	return true


func test_sim_has_no_division_or_modulo_operators() -> Variant:
	for path in _sim_files():
		for line in _code_lines(path):
			var code: String = line[1]
			if code.contains("/") or code.contains("%"):
				return "%s:%d usa / ou %%: %s" % [path.get_file(), line[0], code.strip_edges()]
	return true


# A loop may only walk a range or a variable declared as an Array, so it can
# never walk a Dictionary.
func test_sim_loops_only_over_ranges_or_declared_arrays() -> Variant:
	for path in _sim_files():
		var lines: Array = _code_lines(path)
		var arrays: Dictionary = {}
		for line in lines:
			var code: String = line[1]
			for found in _array_pattern.search_all(code):
				arrays[found.get_string(1)] = true
		for line in lines:
			var code: String = line[1]
			for method in FORBIDDEN_METHODS:
				if code.contains(method):
					return "%s:%d itera Dictionary com %s: %s" % [path.get_file(), line[0], method, code.strip_edges()]
			var loop := _loop_pattern.search(code)
			if loop == null:
				continue
			var iterable: String = loop.get_string(1).strip_edges()
			if not iterable.begins_with("range(") and not arrays.has(iterable):
				return "%s:%d: for sobre '%s', que nao e range nem Array declarado" % [path.get_file(), line[0], iterable]
	return true


func test_sim_does_not_depend_on_view_adapters_or_tests() -> Variant:
	for path in _sim_files():
		for line in _source_lines(path):
			var code: String = line[1]
			for forbidden in FORBIDDEN_PATHS:
				if code.contains(forbidden):
					return "%s:%d depende de %s: %s" % [path.get_file(), line[0], forbidden, code.strip_edges()]
	return true


func test_ticks_per_second_is_defined_once() -> Variant:
	var definitions: Array[String] = []
	for path in _sim_files():
		for line in _code_lines(path):
			var code: String = line[1]
			if code.strip_edges().begins_with("const TICKS_PER_SECOND"):
				definitions.append("%s:%d" % [path.get_file(), line[0]])
	if definitions.size() != 1:
		return "TICKS_PER_SECOND definida %d vezes: %s" % [definitions.size(), definitions]
	if SimWorld.TICKS_PER_SECOND != 20:
		return "TICKS_PER_SECOND veio %d, esperado 20" % SimWorld.TICKS_PER_SECOND
	return true


func _compile(pattern: String) -> RegEx:
	var regex := RegEx.new()
	regex.compile(pattern)
	return regex


func _sim_files() -> Array[String]:
	var found: Array[String] = []
	_collect(SIM_DIR, found)
	found.sort()
	return found


func _collect(dir_path: String, found: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		var entry_path := "%s/%s" % [dir_path, entry]
		if dir.current_is_dir():
			_collect(entry_path, found)
		elif entry.ends_with(".gd"):
			found.append(entry_path)
		entry = dir.get_next()
	dir.list_dir_end()


# Lines of code as [number, text], without comments and string contents.
func _code_lines(path: String) -> Array:
	var lines: Array = []
	for line in _source_lines(path):
		var code := ""
		var in_string := false
		var raw: String = line[1]
		for j in range(raw.length()):
			var character: String = raw[j]
			if character == "\"":
				in_string = not in_string
				continue
			if in_string:
				continue
			code += character
		if code.strip_edges() != "":
			lines.append([line[0], code])
	return lines


# Lines of source as [number, text], without comments and with strings kept.
func _source_lines(path: String) -> Array:
	var lines: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return lines
	var text := file.get_as_text()
	file.close()
	var raw_lines := text.split("\n")
	for i in range(raw_lines.size()):
		var raw: String = raw_lines[i]
		var code := ""
		var in_string := false
		for j in range(raw.length()):
			var character: String = raw[j]
			if character == "\"":
				in_string = not in_string
			elif character == "#" and not in_string:
				break
			code += character
		if code.strip_edges() != "":
			lines.append([i + 1, code])
	return lines
