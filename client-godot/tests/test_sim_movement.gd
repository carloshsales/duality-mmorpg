# Movement primitives: subunits and tiles, eight directions, circle against
# blocked tiles, step along a direction and sliding.
extends RefCounted

const SimGrid = preload("res://sim/grid.gd")
const SimMovement = preload("res://sim/movement.gd")


func test_units_to_tile() -> Variant:
	# [subunits, tile]
	var cases := [[0, 0], [999, 0], [1000, 1], [1999, 1], [-1, -1], [-1000, -1], [-1001, -2]]
	for case in cases:
		var tile: int = SimMovement.units_to_tile(case[0])
		if tile != int(case[1]):
			return "units_to_tile(%d) veio %d, esperado %d" % [case[0], tile, case[1]]
	return true


func test_dir8_from_delta() -> Variant:
	# [dx, dy, direction]: 0 N, 1 NE, 2 E, 3 SE, 4 S, 5 SW, 6 W, 7 NW
	var cases := [
		[0, -1, 0], [1, -1, 1], [1, 0, 2], [1, 1, 3], [0, 1, 4], [-1, 1, 5], [-1, 0, 6], [-1, -1, 7],
		[100, -5, 2], [5, 100, 4], [10, -10, 1], [-300, 20, 6], [-20, -300, 0], [0, 0, 0],
		# At 22.5 degrees the comparison is strict, so the boundary counts as diagonal.
		[413, 1000, 4], [414, 1000, 3], [1000, 413, 2], [1000, 414, 3],
	]
	for case in cases:
		var direction: int = SimMovement.dir8_from_delta(case[0], case[1])
		if direction != int(case[2]):
			return "dir8_from_delta(%d, %d) veio %d, esperado %d" % [case[0], case[1], direction, case[2]]
	return true


func test_can_occupy_against_blocked_tiles() -> Variant:
	var grid := SimGrid.new(5, 5)
	grid.set_blocked(2, 2, true)  # the square [2000, 3000] x [2000, 3000]
	# [x, y, radius, fits]
	var cases := [
		[500, 500, 300, true],
		[1500, 2500, 300, true],
		[1700, 2500, 300, true],   # exactly touching the wall
		[1701, 2500, 300, false],
		[2500, 2500, 300, false],  # inside the wall
		[3500, 2500, 300, true],   # touching the wall on the other side
		[3299, 2500, 300, false],
		[300, 300, 300, true],     # touching the map corner
		[299, 300, 300, false],    # past the map border
		[5000, 500, 300, false],
		# A point belongs to the tile that starts at its coordinate.
		[2500, 2500, 0, false],
		[2999, 2500, 0, false],
		[3000, 2500, 0, true],
		[2000, 2500, 0, false],
		[2500, 3000, 0, true],
		[2500, 5000, 0, false],
	]
	for case in cases:
		var fits: bool = SimMovement.can_occupy(grid, case[0], case[1], case[2])
		if fits != bool(case[3]):
			return "can_occupy(%d, %d, %d) veio %s, esperado %s" % [case[0], case[1], case[2], fits, case[3]]
	return true


func test_step_from_direction() -> Variant:
	# [dir_x, dir_y, step_units, dx, dy]
	var cases := [
		[1000, 0, 250, 250, 0],
		[-1000, 0, 250, -250, 0],
		[0, 1000, 250, 0, 250],
		[0, -1000, 250, 0, -250],
		[707, 707, 250, 176, 176],
		[500, 0, 250, 250, 0],
		[1, 0, 250, 250, 0],
		[-300, 400, 250, -150, 200],
		[0, 0, 250, 0, 0],
	]
	for case in cases:
		var step: Dictionary = SimMovement.step_from_direction(case[0], case[1], case[2])
		if int(step["x"]) != int(case[3]) or int(step["y"]) != int(case[4]):
			return "step_from_direction(%d, %d, %d) veio (%d, %d), esperado (%d, %d)" % [
				case[0], case[1], case[2], step["x"], step["y"], case[3], case[4]
			]
	return true


func test_move_with_slide() -> Variant:
	var grid := SimGrid.new(6, 6)
	for y in range(6):
		grid.set_blocked(3, y, true)  # a wall in x [3000, 4000]
	for x in range(6):
		grid.set_blocked(x, 3, true)  # a wall in y [3000, 4000]

	var free: Dictionary = SimMovement.move_with_slide(grid, 500, 500, 250, 0, 300)
	if int(free["x"]) != 750 or int(free["y"]) != 500 or bool(free["blocked"]):
		return "passo livre veio %s, esperado (750, 500) sem bloqueio" % free

	# One step short of the wall: the entity advances until it touches it.
	var head_on: Dictionary = SimMovement.move_with_slide(grid, 2500, 2500, 250, 0, 300)
	if int(head_on["x"]) != 2700 or int(head_on["y"]) != 2500 or bool(head_on["blocked"]):
		return "passo contra a parede veio %s, esperado (2700, 2500) encostado" % head_on

	# Diagonal into the wall: y keeps its whole share, x goes up to the wall.
	var slide: Dictionary = SimMovement.move_with_slide(grid, 2500, 1500, 250, 250, 300)
	if int(slide["x"]) != 2700 or int(slide["y"]) != 1750 or bool(slide["blocked"]):
		return "deslizamento veio %s, esperado (2700, 1750)" % slide

	# Already touching the wall: only the free axis moves.
	var along: Dictionary = SimMovement.move_with_slide(grid, 2700, 1500, 250, 250, 300)
	if int(along["x"]) != 2700 or int(along["y"]) != 1750 or bool(along["blocked"]):
		return "deslizamento encostado veio %s, esperado (2700, 1750)" % along

	var corner: Dictionary = SimMovement.move_with_slide(grid, 2700, 2700, 250, 250, 300)
	if int(corner["x"]) != 2700 or int(corner["y"]) != 2700 or not bool(corner["blocked"]):
		return "passo no canto veio %s, esperado parado em (2700, 2700)" % corner
	return true
