# World of the sim: fixed tick, commands applied on their tick, movement by
# commands, events, blocked tiles and determinism.
extends RefCounted

const SimGrid = preload("res://sim/grid.gd")
const SimWorld = preload("res://sim/world.gd")

const TICKS_PER_SECOND: int = 20
const CENTER: int = 50000  # middle of the 100 x 100 tiles map, in subunits


func test_world_starts_with_player_at_south_edge_center() -> Variant:
	var world := SimWorld.new(1)
	if world.tick != 0:
		return "tick inicial veio %d, esperado 0" % world.tick
	if world.grid.width != 100 or world.grid.height != 100:
		return "mapa veio %dx%d tiles, esperado 100x100" % [world.grid.width, world.grid.height]
	if SimWorld.TICKS_PER_SECOND != TICKS_PER_SECOND:
		return "TICKS_PER_SECOND veio %d, esperado %d" % [SimWorld.TICKS_PER_SECOND, TICKS_PER_SECOND]
	var player: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	if player.is_empty():
		return "o jogador nao foi criado"
	if int(player["x"]) != 50000 or int(player["y"]) != 99500:
		return "spawn veio (%d, %d), esperado (50000, 99500): centro da borda sul" % [player["x"], player["y"]]
	if int(player["speed"]) != 5000 or int(player["step_units"]) != 250:
		return "jogador veio com velocidade %d e passo %d, esperado 5000 e 250" % [player["speed"], player["step_units"]]
	if world.rng.state() != 1:
		return "a RNG nao foi semeada com 1"
	return true


func test_step_without_commands_keeps_player_still() -> Variant:
	var world := SimWorld.new(1)
	var before: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	for i in range(2 * TICKS_PER_SECOND):
		var events: Array[Dictionary] = world.step()
		if not events.is_empty():
			return "tick %d sem comando gerou eventos: %s" % [i, events]
	if world.tick != 2 * TICKS_PER_SECOND:
		return "tick veio %d apos 40 passos, esperado 40" % world.tick
	var after: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	if after["x"] != before["x"] or after["y"] != before["y"]:
		return "sem comando o jogador foi de %s para %s" % [before, after]
	return true


func test_move_command_walks_5_m_per_second() -> Variant:
	var world := SimWorld.new(1)
	var start: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	world.submit_command(_move(0, SimWorld.PLAYER_ID, 0, -1000))
	var moved_events: int = 0
	for i in range(TICKS_PER_SECOND):
		var events: Array[Dictionary] = world.step()
		for event in events:
			if str(event["type"]) != "moved" or int(event["tick"]) != i or int(event["entity_id"]) != SimWorld.PLAYER_ID:
				return "tick %d: evento inesperado %s" % [i, event]
			if int(event["dir"]) != 0:
				return "tick %d: dir veio %d, esperado 0 (norte)" % [i, event["dir"]]
			moved_events += 1
	if moved_events != TICKS_PER_SECOND:
		return "andando para o norte vieram %d eventos moved, esperado %d" % [moved_events, TICKS_PER_SECOND]
	var end: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	if int(start["y"]) - int(end["y"]) != 5000 or end["x"] != start["x"]:
		return "em 1 s o jogador foi de %s para %s, esperado 5 m para o norte" % [start, end]

	world.submit_command(_move(world.tick, SimWorld.PLAYER_ID, 0, 0))
	for i in range(TICKS_PER_SECOND):
		var events: Array[Dictionary] = world.step()
		if not events.is_empty():
			return "apos parar o jogador ainda gerou eventos: %s" % [events]
	var stopped: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	if stopped["x"] != end["x"] or stopped["y"] != end["y"]:
		return "apos parar o jogador foi de %s para %s" % [end, stopped]
	return true


func test_move_follows_the_given_direction() -> Variant:
	# [dir_x, dir_y, dx per tick, dy per tick, dir8]
	var cases := [
		[1000, 0, 250, 0, 2],
		[0, 1000, 0, 250, 4],
		[-1000, 0, -250, 0, 6],
		[0, -1000, 0, -250, 0],
		[707, -707, 176, -176, 1],
	]
	for case in cases:
		var world := SimWorld.new(1)
		if not world.add_entity(10, CENTER, CENTER, 5000):
			return "entidade de teste nao coube no centro do mapa"
		world.submit_command(_move(0, 10, case[0], case[1]))
		var moved: Dictionary = _find_event(world.step(), "moved")
		if moved.is_empty():
			return "direcao %s nao moveu o jogador" % [case]
		var end: Dictionary = world.get_entity(10)
		var dx: int = int(end["x"]) - CENTER
		var dy: int = int(end["y"]) - CENTER
		if dx != int(case[2]) or dy != int(case[3]) or int(moved["dir"]) != int(case[4]):
			return "direcao %s: jogador foi (%d, %d) com dir %d, esperado (%d, %d) com dir %d" % [
				case, dx, dy, moved["dir"], case[2], case[3], case[4]
			]
		if int(moved["x"]) != int(end["x"]) or int(moved["y"]) != int(end["y"]):
			return "evento moved %s nao bate com a posicao %s" % [moved, end]
	return true


func test_commands_apply_on_their_tick() -> Variant:
	var world := SimWorld.new(1)
	if not world.add_entity(10, CENTER, CENTER, 5000):
		return "entidade de teste nao coube no centro do mapa"
	world.submit_command(_move(2, 10, 1000, 0))
	world.step()
	world.step()
	if int(world.get_entity(10)["x"]) != CENTER:
		return "comando do tick 2 foi aplicado antes do tick 2"
	var events: Array[Dictionary] = world.step()
	var moved: Dictionary = _find_event(events, "moved")
	if int(world.tick) != 3 or moved.is_empty() or int(moved["tick"]) != 2:
		return "comando do tick 2 nao foi aplicado no tick 2: tick %d, eventos %s" % [world.tick, events]
	if int(world.get_entity(10)["x"]) != CENTER + 250:
		return "comando do tick 2 nao moveu o jogador para o leste"

	world.submit_command(_move(0, 10, 0, 1000))
	var late: Dictionary = _find_event(world.step(), "command_rejected")
	if late.is_empty() or str(late["reason"]) != "invalid_tick":
		return "comando atrasado nao foi rejeitado: %s" % late
	return true


func test_invalid_commands_are_rejected() -> Variant:
	var world := SimWorld.new(1)
	var before: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	world.submit_command({"type": "attack", "tick": 0, "entity_id": 1})
	world.submit_command({"type": "move", "tick": 0, "entity_id": 1, "dir_x": 0})
	world.submit_command({"type": "move", "tick": 0, "entity_id": 1, "dir_x": 1001, "dir_y": 0})
	world.submit_command({"type": "move", "tick": 0, "entity_id": 99, "dir_x": 0, "dir_y": 0})
	world.submit_command({"type": 5, "tick": 0})
	world.submit_command({"type": "move", "entity_id": 1, "dir_x": 0, "dir_y": 0})
	world.submit_command({"type": "move", "tick": 1.0, "entity_id": 1, "dir_x": 0, "dir_y": 0})
	world.submit_command({"type": "move", "tick": 0, "entity_id": 1, "dir_x": 1000.0, "dir_y": 0})
	# [reason, command_type ("" when absent), entity_id (-1 when absent)]
	var expected := [
		["unknown_type", "attack", 1],
		["invalid_args", "move", 1],
		["invalid_args", "move", 1],
		["unknown_entity", "move", 99],
		["invalid_type", "", -1],
		["invalid_tick", "move", 1],
		["invalid_tick", "move", 1],
		["invalid_args", "move", 1],
	]
	var events: Array[Dictionary] = world.step()
	if events.size() != expected.size():
		return "vieram %d eventos, esperados %d: %s" % [events.size(), expected.size(), events]
	for i in range(expected.size()):
		var event: Dictionary = {}
		for candidate in events:
			if int(candidate["cmd_seq"]) == i:
				event = candidate
		var want: Array = expected[i]
		if event.is_empty():
			return "comando %d nao foi rejeitado: %s" % [i, events]
		if str(event["type"]) != "command_rejected" or int(event["tick"]) != 0:
			return "comando %d: evento %s, esperado command_rejected do tick 0" % [i, event]
		if str(event["reason"]) != str(want[0]):
			return "comando %d: reason veio %s, esperado %s" % [i, event["reason"], want[0]]
		if str(event.get("command_type", "")) != str(want[1]):
			return "comando %d: command_type veio %s, esperado %s" % [i, event.get("command_type", ""), want[1]]
		if int(event.get("entity_id", -1)) != int(want[2]):
			return "comando %d: entity_id veio %s, esperado %d" % [i, event.get("entity_id", -1), want[2]]
	var after: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	if after["x"] != before["x"] or after["y"] != before["y"] or int(after["dir_x"]) != 0 or int(after["dir_y"]) != 0:
		return "comando invalido mudou o jogador: %s -> %s" % [before, after]
	return true


func test_add_entity_rejects_invalid_entities() -> Variant:
	var world := SimWorld.new(1)
	if world.add_entity(SimWorld.PLAYER_ID, 5000, 5000, 5000):
		return "id repetido foi aceito"
	if world.add_entity(2, -1, 5000, 5000):
		return "posicao fora do mapa foi aceita"
	if world.add_entity(2, 5000, 5000, 10):
		return "velocidade abaixo de um passo por tick foi aceita"
	if not world.add_entity(2, 5000, 5000, 5000):
		return "entidade valida foi recusada"
	if world.get_entity(2).is_empty() or world.get_entities().size() != 2:
		return "entidade valida nao entrou no mundo"

	var walled := SimWorld.new(1)
	var grid := SimGrid.new(10, 10)
	grid.set_blocked(5, 5, true)
	walled.set_grid(grid)
	if walled.add_entity(2, 5500, 5500, 5000):
		return "entidade dentro de parede foi aceita"
	return true


func test_blocked_tiles_stop_and_slide() -> Variant:
	var world := SimWorld.new(1)
	var grid := SimGrid.new(6, 6)
	grid.set_blocked(3, 3, true)  # the square [3000, 4000] x [3000, 4000]
	world.set_grid(grid)
	if not world.add_entity(10, 2700, 2900, 5000) or not world.add_entity(11, 2700, 3500, 5000):
		return "entidades de teste nao couberam"

	world.submit_command(_move(0, 10, 1000, 1000))
	var slide: Dictionary = _find_event(world.step(), "moved")
	var slid: Dictionary = world.get_entity(10)
	if int(slid["x"]) != 2700 or int(slid["y"]) != 3076 or int(slide["dir"]) != 4:
		return "diagonal contra a parede veio %s (dir %s), esperado (2700, 3076) com dir 4" % [slid, slide["dir"]]

	world.submit_command(_move(0, 11, 1000, 0))
	for event in world.step():
		if str(event["type"]) == "moved" and int(event["entity_id"]) == 11:
			return "entidade andou contra a parede: %s" % event
	if int(world.get_entity(11)["x"]) != 2700:
		return "entidade andou contra a parede: %s" % world.get_entity(11)
	return true


func test_map_border_stops_the_player() -> Variant:
	var world := SimWorld.new(1)
	world.set_grid(SimGrid.new(6, 6))
	if not world.add_entity(10, 300, 3000, 5000):
		return "entidade de teste nao coube"
	world.submit_command(_move(0, 10, -1000, 0))
	for i in range(10):
		var events: Array[Dictionary] = world.step()
		if not events.is_empty():
			return "a entidade saiu do mapa: %s" % [events]
	var entity: Dictionary = world.get_entity(10)
	if int(entity["x"]) != 300 or int(entity["y"]) != 3000:
		return "entidade encostada na borda veio %s, esperado (300, 3000)" % entity
	return true


func test_entities_are_processed_in_id_order() -> Variant:
	var world := SimWorld.new(1)
	world.set_grid(SimGrid.new(10, 10))
	for entity_id in [30, 10, 20]:
		if not world.add_entity(entity_id, 500, 500 + entity_id * 100, 5000):
			return "entidade %d nao coube" % entity_id
	for entity_id in [30, 10, 20]:
		world.submit_command(_move(0, entity_id, 1000, 0))
	var events: Array[Dictionary] = world.step()
	var order: Array[int] = []
	for event in events:
		if str(event["type"]) == "moved":
			order.append(int(event["entity_id"]))
	if order != [10, 20, 30]:
		return "eventos moved na ordem %s, esperado [10, 20, 30]" % [order]
	var ids: Array[int] = []
	for entity in world.get_entities():
		ids.append(int(entity["id"]))
	if ids != [SimWorld.PLAYER_ID, 10, 20, 30]:
		return "get_entities() na ordem %s, esperado [1, 10, 20, 30]" % [ids]
	return true


func test_entities_do_not_block_each_other() -> Variant:
	var world := SimWorld.new(1)
	world.set_grid(SimGrid.new(10, 10))
	if not world.add_entity(10, 2000, 5000, 5000) or not world.add_entity(11, 3000, 5000, 5000):
		return "entidades de teste nao couberam"
	world.submit_command(_move(0, 10, 1000, 0))
	world.submit_command(_move(0, 11, -1000, 0))
	world.step()
	world.step()
	var first: Dictionary = world.get_entity(10)
	var second: Dictionary = world.get_entity(11)
	if int(first["x"]) != 2500 or int(second["x"]) != 2500 or first["y"] != second["y"]:
		return "entidades se bloquearam: %s e %s, esperado as duas em (2500, 5000)" % [first, second]
	return true


func test_commands_apply_in_arrival_order() -> Variant:
	var world := SimWorld.new(1)
	if not world.add_entity(10, CENTER, CENTER, 5000):
		return "entidade de teste nao coube no centro do mapa"
	world.submit_command(_move(0, 10, -1000, 0))
	world.submit_command(_move(0, 10, 1000, 0))
	world.submit_command({"type": "jump", "tick": 0, "entity_id": 10})
	world.submit_command({"type": "move", "tick": 0, "entity_id": 99, "dir_x": 0, "dir_y": 0})
	var events: Array[Dictionary] = world.step()
	if int(world.get_entity(10)["x"]) != CENTER + 250:
		return "com dois move no mesmo tick o ultimo nao venceu: %s" % world.get_entity(10)
	var rejected: Array[int] = []
	for event in events:
		if str(event["type"]) == "command_rejected":
			rejected.append(int(event["cmd_seq"]))
	if rejected != [2, 3]:
		return "rejeicoes na ordem %s, esperado [2, 3] (ordem de chegada)" % [rejected]
	return true


func test_entity_stops_touching_the_wall() -> Variant:
	var world := SimWorld.new(1)
	var grid := SimGrid.new(6, 6)
	grid.set_blocked(3, 2, true)  # the square [3000, 4000] x [2000, 3000]
	world.set_grid(grid)
	if not world.add_entity(10, 2500, 2500, 5000):
		return "entidade de teste nao coube"
	world.submit_command(_move(0, 10, 1000, 0))
	var moved: Dictionary = _find_event(world.step(), "moved")
	if int(moved["x"]) != 2700:
		return "primeiro passo contra a parede veio %s, esperado x = 2700 encostado" % moved
	for i in range(5):
		var events: Array[Dictionary] = world.step()
		if not events.is_empty():
			return "entidade encostada na parede ainda se moveu: %s" % [events]
	if int(world.get_entity(10)["x"]) != 2700:
		return "entidade encostada veio %s, esperado x = 2700" % world.get_entity(10)
	return true


func test_entity_without_radius_can_move() -> Variant:
	var world := SimWorld.new(1)
	var grid := SimGrid.new(6, 6)
	grid.set_blocked(3, 3, true)
	world.set_grid(grid)
	if not world.add_entity(10, 2500, 3500, 5000, 0):
		return "entidade de raio 0 nao coube"
	world.submit_command(_move(0, 10, 1000, 0))
	for i in range(4):
		world.step()
	var entity: Dictionary = world.get_entity(10)
	if int(entity["x"]) != 2999 or int(entity["y"]) != 3500:
		return "ponto contra o tile bloqueado veio %s, esperado (2999, 3500)" % entity
	world.submit_command(_move(world.tick, 10, 0, 1000))
	world.step()
	if int(world.get_entity(10)["y"]) != 3750:
		return "ponto nao andou para o sul: %s" % world.get_entity(10)
	return true


func test_copies_do_not_change_the_world() -> Variant:
	var world := SimWorld.new(1)
	var copy: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	copy["x"] = 0
	copy["dir_x"] = 1000
	var list: Array[Dictionary] = world.get_entities()
	list[0]["y"] = 0
	var player: Dictionary = world.get_entity(SimWorld.PLAYER_ID)
	if int(player["x"]) != 50000 or int(player["y"]) != 99500 or int(player["dir_x"]) != 0:
		return "mudar a copia alterou o mundo: %s" % player

	var command: Dictionary = _move(0, SimWorld.PLAYER_ID, 0, -1000)
	world.submit_command(command)
	command["dir_y"] = 1000
	world.step()
	if int(world.get_entity(SimWorld.PLAYER_ID)["y"]) != 99250:
		return "mudar o comando depois de submeter alterou o tick: %s" % world.get_entity(SimWorld.PLAYER_ID)
	return true


func test_same_commands_give_same_events() -> Variant:
	# The base does not consume the RNG yet; its determinism is covered in
	# test_sim_rng.gd. Here the queue of commands and the movement are repeated.
	var first := _run_script(7)
	var second := _run_script(7)
	if first.size() != second.size():
		return "rodadas com os mesmos comandos geraram tamanhos diferentes"
	for i in range(first.size()):
		if first[i] != second[i]:
			return "tick %d: %s != %s" % [i, first[i], second[i]]
	return true


func _run_script(seed_value: int) -> Array[String]:
	var world := SimWorld.new(seed_value)
	world.add_entity(10, CENTER, CENTER, 5000)
	world.add_entity(11, 20000, 30000, 3000)
	world.submit_command(_move(0, 10, 1000, 0))
	world.submit_command(_move(0, 11, 707, 707))
	world.submit_command({"type": "jump", "tick": 1, "entity_id": 10})
	world.submit_command(_move(3, 10, -1000, 1000))
	world.submit_command(_move(5, 11, 0, 0))
	var batches: Array[String] = []
	for i in range(10):
		batches.append(str(world.step()))
	return batches


func _move(tick: int, entity_id: int, dir_x: int, dir_y: int) -> Dictionary:
	return {"type": "move", "tick": tick, "entity_id": entity_id, "dir_x": dir_x, "dir_y": dir_y}


func _find_event(events: Array[Dictionary], type: String) -> Dictionary:
	for event in events:
		if str(event["type"]) == type:
			return event
	return {}
