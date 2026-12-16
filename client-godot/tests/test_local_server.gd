extends RefCounted
## Testes DM-4: adaptador local, signal de eventos e latência em ticks.

const LocalServerScript = preload("res://adapters/local_server.gd")

class Recorder extends RefCounted:
	var batches: Array = []

	func on_events(batch: Array) -> void:
		batches.append(batch.duplicate(true))

	func all_events() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for i in range(batches.size()):
			var batch: Array = batches[i]
			for j in range(batch.size()):
				out.append(batch[j] as Dictionary)
		return out

	func moved_events() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for ev in all_events():
			if str(ev.get("type", "")) == "moved":
				out.append(ev)
		return out


func _make_server(command_latency: int = 0, event_latency: int = 0) -> LocalServerScript:
	var server: LocalServerScript = LocalServerScript.new()
	server.set_command_latency_ticks(command_latency)
	server.set_event_latency_ticks(event_latency)
	# Coordenadas em subunidades (centros de tiles). Grid 5x2.
	server.configure(
		[".....", "....."],
		[{"id": 1, "x": 500, "y": 500, "speed_ms_per_tile": 100, "role": "player"}]
	)
	return server


func test_exposes_send_command_and_events_signal() -> bool:
	var server: LocalServerScript = _make_server()
	if not server.has_method("send_command") or not server.has_signal("events"):
		return false
	var rec: Recorder = Recorder.new()
	server.events.connect(rec.on_events)
	# Destino em subunidades: centro do tile (1,0) = (1500,500)
	server.send_command({"type": "move_to", "entity_id": 1, "x": 1500, "y": 500})
	server.step()
	var moved: Array[Dictionary] = rec.moved_events()
	if moved.size() != 1:
		print("  (moved=%s)" % JSON.stringify(rec.all_events()))
		return false
	var ev: Dictionary = moved[0]
	if int(ev.get("tick", -1)) != 0 or int(ev.get("x", -1)) != 1500 or int(ev.get("y", -1)) != 500:
		return false
	if str(ev.get("role", "")) != "player":
		return false
	var parsed: Variant = JSON.parse_string(JSON.stringify(ev))
	return typeof(parsed) == TYPE_DICTIONARY


func test_default_latency_is_zero() -> bool:
	var server: LocalServerScript = LocalServerScript.new()
	if server.command_latency_ticks != 0 or server.event_latency_ticks != 0:
		return false
	server.set_latency_ticks(2)
	return server.command_latency_ticks == 2 and server.event_latency_ticks == 2


func test_command_latency_delays_submission() -> bool:
	var server: LocalServerScript = _make_server(2, 0)
	var rec: Recorder = Recorder.new()
	server.events.connect(rec.on_events)
	server.send_command({"type": "move_to", "entity_id": 1, "x": 1500, "y": 500})
	server.step() # tick 0: comando chega só no tick 2
	server.step() # tick 1
	if not rec.moved_events().is_empty():
		return false
	server.step() # tick 2: comando entra na sim, evento emitido sem atraso
	var moved: Array[Dictionary] = rec.moved_events()
	if moved.size() != 1:
		print("  (events=%s)" % JSON.stringify(rec.all_events()))
		return false
	return int(moved[0].get("tick", -1)) == 2 and int(moved[0].get("x", -1)) == 1500 and int(moved[0].get("y", -1)) == 500


func test_event_latency_delays_delivery() -> bool:
	var server: LocalServerScript = _make_server(0, 2)
	var rec: Recorder = Recorder.new()
	server.events.connect(rec.on_events)
	server.send_command({"type": "move_to", "entity_id": 1, "x": 1500, "y": 500})
	server.step() # tick 0: sim emitiu moved, adaptador guarda para tick 2
	server.step() # tick 1
	if not rec.moved_events().is_empty():
		return false
	server.step() # tick 2
	var moved: Array[Dictionary] = rec.moved_events()
	if moved.size() != 1:
		print("  (events=%s)" % JSON.stringify(rec.all_events()))
		return false
	return int(moved[0].get("tick", -1)) == 0 and int(moved[0].get("x", -1)) == 1500 and int(moved[0].get("y", -1)) == 500


func test_combined_latency_two_ticks() -> bool:
	var server: LocalServerScript = _make_server(2, 2)
	var rec: Recorder = Recorder.new()
	server.events.connect(rec.on_events)
	server.send_command({"type": "move_to", "entity_id": 1, "x": 1500, "y": 500})
	for _i in range(4):
		server.step()
	if not rec.moved_events().is_empty():
		return false
	server.step() # tick 4: comando do tick 2, evento entregue no tick 4
	var moved: Array[Dictionary] = rec.moved_events()
	if moved.size() != 1:
		return false
	return int(moved[0].get("tick", -1)) == 2 and int(moved[0].get("x", -1)) == 1500 and server.current_tick == 5


func test_snapshot_events_let_view_draw_without_sim() -> bool:
	var server: LocalServerScript = LocalServerScript.new()
	var rec: Recorder = Recorder.new()
	server.events.connect(rec.on_events)
	var ok: bool = server.configure(
		["..#", "..."],
		[{"id": 7, "x": 1500, "y": 500, "speed_ms_per_tile": 100, "role": "player"}]
	)
	if not ok:
		return false
	var events: Array[Dictionary] = rec.all_events()
	if events.size() != 2:
		print("  (snapshot=%s)" % JSON.stringify(events))
		return false
	var map_event: Dictionary = events[0]
	var spawn_event: Dictionary = events[1]
	if str(map_event.get("type", "")) != "map_ready":
		return false
	if int(map_event.get("width", 0)) != 3 or int(map_event.get("height", 0)) != 2:
		return false
	var walls: Array = map_event.get("walls", []) as Array
	if walls.size() != 1 or int(walls[0]) != 2:
		return false
	if str(spawn_event.get("type", "")) != "entity_spawned":
		return false
	if int(spawn_event.get("entity_id", -1)) != 7 or int(spawn_event.get("x", -1)) != 1500 or int(spawn_event.get("y", -1)) != 500:
		return false
	return str(spawn_event.get("role", "")) == "player"
