extends RefCounted
## Integer grid of tiles. Tile (x, y) is the square [x, x + 1) x [y, y + 1) in
## tile units, stored at index y * width + x. Tiles outside the grid count as
## blocked.

var width: int = 0
var height: int = 0
var _blocked: PackedByteArray = PackedByteArray()


func _init(w: int = 0, h: int = 0) -> void:
	assert(w >= 0 and h >= 0, "invalid grid size")
	width = w
	height = h
	_blocked = PackedByteArray()
	_blocked.resize(width * height)
	_blocked.fill(0)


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
