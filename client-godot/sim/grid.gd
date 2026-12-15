class_name SimGrid
extends RefCounted
## Grade 2D inteira. Paredes por tile index. Sem floats.

var width: int = 0
var height: int = 0
var _blocked: PackedByteArray = PackedByteArray() # 1 = parede/bloqueado, 0 = livre


func _init(w: int = 0, h: int = 0) -> void:
	resize(w, h)


func resize(w: int, h: int) -> void:
	assert(w >= 0 and h >= 0, "dimensoes invalidas")
	width = w
	height = h
	_blocked = PackedByteArray()
	_blocked.resize(width * height)
	for i in range(_blocked.size()):
		_blocked[i] = 0


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func index(x: int, y: int) -> int:
	return y * width + x


func is_blocked(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return true
	return _blocked[index(x, y)] != 0


func set_blocked(x: int, y: int, blocked: bool) -> void:
	if not in_bounds(x, y):
		return
	_blocked[index(x, y)] = 1 if blocked else 0


func set_blocked_index(i: int, blocked: bool) -> void:
	if i < 0 or i >= _blocked.size():
		return
	_blocked[i] = 1 if blocked else 0


static func from_ascii(lines: Array[String], wall_char: String = "#") -> SimGrid:
	# Construtor de teste: linhas de cima para baixo. '#' = parede.
	var h: int = lines.size()
	var w: int = 0
	for i in range(lines.size()):
		var line: String = lines[i]
		if line.length() > w:
			w = line.length()
	var g: SimGrid = SimGrid.new(w, h)
	for y in range(h):
		var line: String = lines[y]
		for x in range(line.length()):
			if line.substr(x, 1) == wall_char:
				g.set_blocked(x, y, true)
	return g
