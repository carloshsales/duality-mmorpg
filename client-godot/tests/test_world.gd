extends RefCounted
## Testes DM-6: world com movimento livre, moved(x,y,dir), arrived, move_blocked.

const TICKS_PER_SECOND: int = 10
const U: int = SimMovement.UNITS_PER_TILE


func _make_world_5x5() -> SimWorld:
	var w: SimWorld = SimWorld.new()
	w.set_grid(SimGrid.new(5, 5))
	return w


func _center(tx: int, ty: int) -> Dictionary:
	return SimMovement.tile_center_units(tx, ty)


func test_move_to_generates_moved_tick_by_tick() -> bool:
	var w: SimWorld = _make_world_5x5()
	var start: Dictionary = _center(0, 0)
	if not w.add_entity(1, int(start["x"]), int(start["y"]), 100):
		return false
	var goal: Dictionary = _center(2, 0)
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": int(goal["x"]), "y": int(goal["y"])})
	var events: Array[Dictionary] = []
	for _i in range(12):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	var moved: Array[Dictionary] = []
	var arrived: Array[Dictionary] = []
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "moved":
			moved.append(e)
		elif str(e.get("type", "")) == "arrived":
			arrived.append(e)
	if moved.size() < 2:
		print("  (moved count=%d events=%s)" % [moved.size(), JSON.stringify(events)])
		return false
	# moved a cada tick ate arrived: ticks devem ser sequenciais a partir de 0
	for i in range(moved.size()):
		var m: Dictionary = moved[i]
		if int(m.get("tick", -999)) != i:
			print("  (tick gap at %d: %s)" % [i, JSON.stringify(m)])
			return false
		if int(m.get("entity_id", -1)) != 1:
			return false
		if typeof(m.get("x", null)) != TYPE_INT or typeof(m.get("y", null)) != TYPE_INT:
			return false
		if typeof(m.get("dir", null)) != TYPE_INT:
			print("  (missing dir %s)" % JSON.stringify(m))
			return false
	# dir deve ser Leste (2) neste caminho reto para direita
	for i in range(moved.size()):
		if int((moved[i] as Dictionary).get("dir", -1)) != 2:
			print("  (dir not east at %d: %s)" % [i, JSON.stringify(moved[i])])
			return false
	# ultimo moved deve chegar no goal
	var last: Dictionary = moved[moved.size() - 1]
	if int(last.get("x", -1)) != int(goal["x"]) or int(last.get("y", -1)) != int(goal["y"]):
		print("  (last moved not at goal %s goal=%s)" % [JSON.stringify(last), JSON.stringify(goal)])
		return false
	if arrived.size() != 1:
		print("  (arrived count=%d events=%s)" % [arrived.size(), JSON.stringify(events)])
		return false
	var ar: Dictionary = arrived[0]
	if int(ar.get("entity_id", -1)) != 1:
		return false
	if int(ar.get("tick", -1)) != int(last.get("tick", -2)):
		print("  (arrived tick mismatch %s last=%s)" % [JSON.stringify(ar), JSON.stringify(last)])
		return false
	# sem eventos apos arrived
	var after_arrived_tick: int = int(ar.get("tick", 0))
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if int(e.get("tick", -1)) > after_arrived_tick:
			print("  (event after arrived %s)" % JSON.stringify(e))
			return false
	return true


func test_destination_in_wall_rejected() -> bool:
	var w: SimWorld = _make_world_5x5()
	w.grid.set_blocked(2, 0, true)
	var start: Dictionary = _center(0, 0)
	if not w.add_entity(1, int(start["x"]), int(start["y"]), 100):
		return false
	var goal: Dictionary = _center(2, 0) # centro de tile bloqueado
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": int(goal["x"]), "y": int(goal["y"])})
	var evs: Array[Dictionary] = w.step()
	if evs.size() != 1:
		print("  (evs=%s)" % JSON.stringify(evs))
		return false
	var e: Dictionary = evs[0]
	if str(e.get("type", "")) != "command_rejected":
		return false
	if str(e.get("reason", "")) != "blocked_target":
		print("  (reason=%s)" % str(e.get("reason", "")))
		return false
	var ent: Dictionary = w.get_entity(1)
	return int(ent.get("x", -1)) == int(start["x"]) and int(ent.get("y", -1)) == int(start["y"])


func test_no_progress_for_5_ticks_emits_move_blocked() -> bool:
	# Destino ocupavel, caminho por tiles existe, mas o circulo (raio grande) nao consegue passar
	# pelo meio por colisao com tile bloqueado (1,1). Sem progresso por 5 ticks => move_blocked.
	var w: SimWorld = SimWorld.new()
	var g: SimGrid = SimGrid.new(3, 3)
	for y in range(3):
		for x in range(3):
			g.set_blocked(x, y, false)
	g.set_blocked(1, 1, true)
	w.set_grid(g)
	var start: Dictionary = _center(0, 0) # (500,500)
	var goal: Dictionary = _center(2, 0)  # (2500,500)
	# radius 600: start/goal free, centro do meio (1500,500) bloqueado pela proximidade do tile (1,1)
	if not w.add_entity(1, int(start["x"]), int(start["y"]), 100, 600):
		print("  (add_entity failed)")
		return false
	if not SimMovement.can_occupy(g, int(goal["x"]), int(goal["y"]), 600):
		print("  (goal not occupiable)")
		return false
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": int(goal["x"]), "y": int(goal["y"])})
	var events: Array[Dictionary] = []
	for _i in range(8):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			events.append(evs[j])
	var blocked_events: Array[Dictionary] = []
	var moved_events: Array[Dictionary] = []
	for i in range(events.size()):
		var e: Dictionary = events[i]
		if str(e.get("type", "")) == "move_blocked":
			blocked_events.append(e)
		elif str(e.get("type", "")) == "moved":
			moved_events.append(e)
	if blocked_events.size() != 1:
		print("  (blocked_events=%s all=%s)" % [JSON.stringify(blocked_events), JSON.stringify(events)])
		return false
	var b: Dictionary = blocked_events[0]
	if int(b.get("entity_id", -1)) != 1:
		return false
	# 5 ticks sem progresso: ticks 0..4 contam, no tick 4 atinge 5 => emite.
	if int(b.get("tick", -1)) != 4:
		print("  (blocked tick=%s all=%s)" % [JSON.stringify(b), JSON.stringify(events)])
		return false
	if not moved_events.is_empty():
		print("  (unexpected moved=%s)" % JSON.stringify(moved_events))
		return false
	return true


func test_same_seed_same_commands_same_events() -> bool:
	var events_a: Array[Dictionary] = _run_scripted()
	var events_b: Array[Dictionary] = _run_scripted()
	if events_a.size() != events_b.size():
		print("  (size %d vs %d)" % [events_a.size(), events_b.size()])
		return false
	for i in range(events_a.size()):
		if JSON.stringify(events_a[i]) != JSON.stringify(events_b[i]):
			print("  (diff at %d a=%s b=%s)" % [i, JSON.stringify(events_a[i]), JSON.stringify(events_b[i])])
			return false
	return true


func _run_scripted() -> Array[Dictionary]:
	var w: SimWorld = SimWorld.new()
	w.set_grid(SimGrid.new(5, 5))
	var a: Dictionary = SimMovement.tile_center_units(0, 0)
	var b: Dictionary = SimMovement.tile_center_units(4, 4)
	w.add_entity(1, int(a["x"]), int(a["y"]), 100)
	w.add_entity(2, int(b["x"]), int(b["y"]), 200)
	var g1: Dictionary = SimMovement.tile_center_units(3, 0)
	var g2: Dictionary = SimMovement.tile_center_units(2, 4)
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": int(g1["x"]), "y": int(g1["y"])})
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 2, "x": int(g2["x"]), "y": int(g2["y"])})
	var out: Array[Dictionary] = []
	for _i in range(8):
		var evs: Array[Dictionary] = w.step()
		for j in range(evs.size()):
			out.append(evs[j])
	return out


func test_replay_fixture_move_basic() -> bool:
	var runner = load("res://tests/replay_runner.gd").new()
	var result: Dictionary = runner.run_fixture("res://fixtures/move_basic.json")
	if not bool(result.get("ok", false)):
		var errs: Array = result.get("errors", []) as Array
		for i in range(errs.size()):
			print("  (%s)" % str(errs[i]))
		var evs: Array = result.get("events", []) as Array
		print("  (events=%s)" % JSON.stringify(evs))
		return false
	return true


func test_replay_fixture_move_free() -> bool:
	var runner = load("res://tests/replay_runner.gd").new()
	var result: Dictionary = runner.run_fixture("res://fixtures/move_free.json")
	if not bool(result.get("ok", false)):
		var errs: Array = result.get("errors", []) as Array
		for i in range(errs.size()):
			print("  (%s)" % str(errs[i]))
		var evs: Array = result.get("events", []) as Array
		print("  (events=%s)" % JSON.stringify(evs))
		return false
	return true


func test_replay_detects_mismatch() -> bool:
	# Garante que o runner falha se um evento esperado for alterado.
	var src_path: String = "res://fixtures/move_free.json"
	if not FileAccess.file_exists(src_path):
		return false
	var f: FileAccess = FileAccess.open(src_path, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = (parsed as Dictionary).duplicate(true)
	# Adultera: muda o y esperado do primeiro evento.
	var exp: Array = data.get("expected_events", []) as Array
	if exp.size() < 1:
		return false
	var e0: Dictionary = (exp[0] as Dictionary).duplicate(true)
	e0["y"] = 9999
	exp[0] = e0
	data["expected_events"] = exp

	var tmp_path: String = "user://move_free_bad.json"
	var out: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if out == null:
		return false
	out.store_string(JSON.stringify(data))
	out.close()

	var runner = load("res://tests/replay_runner.gd").new()
	var result: Dictionary = runner.run_fixture(tmp_path)
	# Deve falhar
	return not bool(result.get("ok", true))


func test_events_are_json_compatible_dicts() -> bool:
	var w: SimWorld = _make_world_5x5()
	var start: Dictionary = _center(0, 0)
	w.add_entity(1, int(start["x"]), int(start["y"]), 100)
	var goal: Dictionary = _center(1, 0)
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": int(goal["x"]), "y": int(goal["y"])})
	w.submit_command({"type": "move_to", "tick": 0, "entity_id": 99, "x": int(goal["x"]), "y": int(goal["y"])}) # unknown entity -> rejected
	var evs: Array[Dictionary] = []
	for _i in range(3):
		var step_evs: Array[Dictionary] = w.step()
		for j in range(step_evs.size()):
			evs.append(step_evs[j])
	if evs.is_empty():
		return false
	var saw_rejected: bool = false
	var saw_moved: bool = false
	for i in range(evs.size()):
		var e: Dictionary = evs[i]
		if typeof(e) != TYPE_DICTIONARY:
			return false
		if not e.has("type") or typeof(e.get("type")) != TYPE_STRING:
			return false
		if not e.has("tick") or typeof(e.get("tick")) != TYPE_INT:
			return false
		if str(e.get("type", "")) == "command_rejected":
			saw_rejected = true
		if str(e.get("type", "")) == "moved":
			saw_moved = true
		# JSON round-trip
		var s: String = JSON.stringify(e)
		var back: Variant = JSON.parse_string(s)
		if typeof(back) != TYPE_DICTIONARY:
			return false
	return saw_rejected and saw_moved
