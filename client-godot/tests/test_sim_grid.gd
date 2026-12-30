# Grid of tiles: bounds, indexes and blocked tiles.
extends RefCounted

const SimGrid = preload("res://sim/grid.gd")


func test_bounds_and_index() -> Variant:
	var grid := SimGrid.new(4, 3)
	if grid.width != 4 or grid.height != 3:
		return "grade veio %dx%d, esperada 4x3" % [grid.width, grid.height]
	if not grid.in_bounds(0, 0) or not grid.in_bounds(3, 2):
		return "tile dentro da grade veio fora dos limites"
	if grid.in_bounds(-1, 0) or grid.in_bounds(0, -1) or grid.in_bounds(4, 0) or grid.in_bounds(0, 3):
		return "tile fora da grade veio dentro dos limites"
	if grid.index(0, 0) != 0 or grid.index(2, 1) != 6 or grid.index(3, 2) != 11:
		return "indice de tile incorreto"
	return true


func test_blocked_tiles() -> Variant:
	var grid := SimGrid.new(3, 2)
	if grid.is_blocked(0, 0):
		return "tile livre veio bloqueado"
	grid.set_blocked(1, 1, true)
	if not grid.is_blocked(1, 1):
		return "tile bloqueado veio livre"
	if grid.is_blocked(2, 1) or grid.is_blocked(1, 0):
		return "bloquear um tile afetou outro"
	grid.set_blocked(1, 1, false)
	if grid.is_blocked(1, 1):
		return "desbloquear nao funcionou"
	return true


func test_outside_the_grid_counts_as_blocked() -> Variant:
	var grid := SimGrid.new(3, 2)
	if not grid.is_blocked(-1, 0) or not grid.is_blocked(3, 0) or not grid.is_blocked(0, 2) or not grid.is_blocked(0, -1):
		return "tile fora da grade nao conta como bloqueado"
	grid.set_blocked(9, 9, true)
	for y in range(grid.height):
		for x in range(grid.width):
			if grid.is_blocked(x, y):
				return "set_blocked fora da grade alterou o tile (%d, %d)" % [x, y]
	return true
