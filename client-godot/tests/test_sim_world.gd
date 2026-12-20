# Testes da sim: mundo, movimento, spawner e A* (DM-16).
#
# Cobre o comportamento da sim restaurada, adapted ao runner novo, conforme
# specs/02-sim-base.md. O foco e confirmar que a sim e deterministica, usa
# posicao em subunidades e que nao existe mais regra de uma entidade por tile.
#
# O runner (tests/run_all.gd) considera PASS quando o metodo devolve true e
# FAIL quando devolve false; o motivo da falha vai para o stdout do teste.
extends RefCounted

# Mapa de teste: 8x8 com uma parede vertical no meio (coluna 4), com uma
# abertura nas duas pontas.
const MAPA: Array[String] = [
	"........",
	"........",
	"........",
	"........",
	"..#.#...",
	"........",
	"........",
	"........",
]


func test_grid_le_paredes_e_limites() -> bool:
	var grade := SimGrid.from_ascii(MAPA)
	if grade.width != 8 or grade.height != 8:
		return _falhou("grade %dx%d, esperado 8x8" % [grade.width, grade.height])
	if not grade.is_blocked(2, 4):
		return _falhou("parede em (2,4) nao foi lida")
	if grade.is_blocked(3, 4):
		return _falhou("(3,4) deveria estar livre")
	if not grade.in_bounds(0, 0) or not grade.in_bounds(7, 7):
		return _falhou("limites da grade errados")
	if grade.in_bounds(-1, 0) or grade.in_bounds(8, 0):
		return _falhou("limites da grade aceitam posicao fora")
	return true


func test_grid_fora_dos_limites_e_bloqueado() -> bool:
	var grade := SimGrid.new(4, 4)
	if not grade.is_blocked(-1, 0):
		return _falhou("tile fora da grade deveria estar bloqueado")
	if not grade.is_blocked(0, 9):
		return _falhou("tile fora da grade deveria estar bloqueado")
	return true


func test_astar_encontra_caminho_em_mapa_livre() -> bool:
	var grade := SimGrid.new(5, 5)
	var caminho: Array[Dictionary] = SimAStar.find_path(grade, 0, 0, 4, 4)
	if caminho.is_empty():
		return _falhou("A* nao achou caminho em mapa livre")
	var ultimo: Dictionary = caminho[caminho.size() - 1]
	if int(ultimo.get("x", -1)) != 4 or int(ultimo.get("y", -1)) != 4:
		return _falhou("caminho termina em (%s,%s), esperado (4,4)" % [ultimo.get("x"), ultimo.get("y")])
	return true


func test_astar_devolve_vazio_sem_caminho() -> bool:
	# Parede fechada separando o mapa: nao ha caminho de (0,0) ate (3,3).
	var linhas: Array[String] = [
		"...#",
		".###",
		".###",
		"...#",
	]
	var grade := SimGrid.from_ascii(linhas)
	var caminho: Array[Dictionary] = SimAStar.find_path(grade, 0, 0, 3, 3)
	if not caminho.is_empty():
		return _falhou("A* devolveu caminho onde nao existe")
	return true


func test_astar_diagonal_nao_corta_quina() -> bool:
	# Quina bloqueada: o passo diagonal nao pode atravessar a esquina.
	# Parede em (1,1); de (1,0) para (0,1) a diagonal cortaria a quina da
	# parede, entao o caminho tem de passar por (0,0).
	var linhas: Array[String] = [
		"....",
		".#..",
		"....",
		"....",
	]
	var grade := SimGrid.from_ascii(linhas)
	var caminho: Array[Dictionary] = SimAStar.find_path(grade, 1, 0, 0, 1)
	if caminho.is_empty():
		return _falhou("A* nao achou caminho")
	# O primeiro passo nao pode ser a diagonal (0,1) a partir de (1,0).
	var primeiro: Dictionary = caminho[0]
	if int(primeiro.get("x", -1)) == 0 and int(primeiro.get("y", -1)) == 1:
		return _falhou("A* cortou a quina da parede")
	return true


func test_movement_unidades_por_tile_e_centro() -> bool:
	# Posicao em subunidades inteiras (UNITS_PER_TILE = 1000).
	if SimMovement.UNITS_PER_TILE != 1000:
		return _falhou("UNITS_PER_TILE = %d, esperado 1000" % SimMovement.UNITS_PER_TILE)
	var centro: Dictionary = SimMovement.tile_center_units(2, 3)
	if int(centro.get("x", -1)) != 2500 or int(centro.get("y", -1)) != 3500:
		return _falhou("centro de (2,3) = (%s,%s), esperado (2500,3500)" % [centro.get("x"), centro.get("y")])
	if SimMovement.units_to_tile(0) != 0:
		return _falhou("units_to_tile(0) = %d, esperado 0" % SimMovement.units_to_tile(0))
	if SimMovement.units_to_tile(999) != 0:
		return _falhou("units_to_tile(999) = %d, esperado 0" % SimMovement.units_to_tile(999))
	if SimMovement.units_to_tile(1000) != 1:
		return _falhou("units_to_tile(1000) = %d, esperado 1" % SimMovement.units_to_tile(1000))
	return true


func test_movement_dir8_nos_oito_eixos() -> bool:
	# N, NE, E, SE, S, SW, W, NW = 0..7.
	var casos := [
		{"dx": 0, "dy": -1000, "esperado": 0},
		{"dx": 1000, "dy": -1000, "esperado": 1},
		{"dx": 1000, "dy": 0, "esperado": 2},
		{"dx": 1000, "dy": 1000, "esperado": 3},
		{"dx": 0, "dy": 1000, "esperado": 4},
		{"dx": -1000, "dy": 1000, "esperado": 5},
		{"dx": -1000, "dy": 0, "esperado": 6},
		{"dx": -1000, "dy": -1000, "esperado": 7},
	]
	for caso in casos:
		var obtido: int = SimMovement.dir8_from_delta(int(caso["dx"]), int(caso["dy"]))
		if obtido != int(caso["esperado"]):
			return _falhou("dir8(%d,%d) = %d, esperado %d" % [caso["dx"], caso["dy"], obtido, caso["esperado"]])
	return true


func test_movement_passo_chega_exatamente_ao_waypoint() -> bool:
	# Distancia menor ou igual ao passo: chega no ponto exato.
	var passo: Dictionary = SimMovement.step_toward(0, 0, 100, 0, 100)
	if int(passo.get("x", -1)) != 100 or int(passo.get("y", -1)) != 0:
		return _falhou("step_toward parou em (%s,%s), esperado (100,0)" % [passo.get("x"), passo.get("y")])
	if not bool(passo.get("arrived", false)):
		return _falhou("step_toward nao marcou arrived")
	var curto: Dictionary = SimMovement.step_toward(0, 0, 10, 0, 100)
	if int(curto.get("x", -1)) != 10:
		return _falhou("step_toward parou em %d, esperado 10" % int(curto.get("x", -1)))
	return true


func test_movement_desliza_ao_longo_de_parede() -> bool:
	# Movimento diagonal contra parede avanca no eixo livre.
	var grade := SimGrid.new(4, 4)
	grade.set_blocked(1, 1, true)
	var res: Dictionary = SimMovement.move_with_slide(grade, 500, 1500, 500, 500, 500, 100)
	var nx: int = int(res.get("x", -1))
	var ny: int = int(res.get("y", -1))
	if nx == 500 and ny == 1500:
		return _falhou("deslize nao avancou em nenhum eixo (%d,%d)" % [nx, ny])
	return true


func test_world_cria_entidade_e_move_ate_o_destino() -> bool:
	# move_to em subunidades: a entidade chega e emite "arrived".
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.new(10, 10))
	var criado: bool = mundo.add_entity(1, 500, 500, 100, 100, 10)
	if not criado:
		return _falhou("add_entity devolveu false")
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 2000, "y": 500})
	var chegou := false
	for _i in 60:
		var eventos: Array[Dictionary] = mundo.step()
		for ev in eventos:
			if str(ev.get("type", "")) == "arrived":
				chegou = true
	if not chegou:
		return _falhou("entidade nao chegou ao destino (evento arrived ausente)")
	var e: Dictionary = mundo.get_entity(1)
	if int(e.get("x", -1)) != 2000 or int(e.get("y", -1)) != 500:
		return _falhou("posicao final (%s,%s), esperado (2000,500)" % [e.get("x"), e.get("y")])
	return true


func test_world_move_to_em_parede_e_rejeitado() -> bool:
	# Destino fora dos limites do mapa gera command_rejected com
	# "out_of_bounds" (a grade 10x10 vai de 0 a 10000 subunidades).
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.new(10, 10))
	mundo.add_entity(1, 500, 500, 100, 100, 10)
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 20000, "y": 500})
	var eventos: Array[Dictionary] = mundo.step()
	var motivo := ""
	for ev in eventos:
		if str(ev.get("type", "")) == "command_rejected":
			motivo = str(ev.get("reason", ""))
	if motivo != "out_of_bounds":
		return _falhou("motivo da rejeicao = '%s', esperado out_of_bounds" % motivo)
	return true


func test_world_move_to_para_tile_bloqueado_e_rejeitado() -> bool:
	# Destino dentro dos limites, mas em parede: rejeitado com
	# "blocked_target".
	var grade := SimGrid.new(10, 10)
	grade.set_blocked(5, 5, true)
	var mundo := SimWorld.new()
	mundo.set_grid(grade)
	mundo.add_entity(1, 500, 500, 100, 100, 10)
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 5500, "y": 5500})
	var eventos: Array[Dictionary] = mundo.step()
	var motivo := ""
	for ev in eventos:
		if str(ev.get("type", "")) == "command_rejected":
			motivo = str(ev.get("reason", ""))
	if motivo != "blocked_target":
		return _falhou("motivo da rejeicao = '%s', esperado blocked_target" % motivo)
	return true


func test_world_move_to_para_entidade_desconhecida_e_rejeitado() -> bool:
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.new(10, 10))
	mundo.add_entity(1, 500, 500, 100, 100, 10)
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 99, "x": 2000, "y": 500})
	var eventos: Array[Dictionary] = mundo.step()
	var motivo := ""
	for ev in eventos:
		if str(ev.get("type", "")) == "command_rejected":
			motivo = str(ev.get("reason", ""))
	if motivo != "unknown_entity":
		return _falhou("motivo da rejeicao = '%s', esperado unknown_entity" % motivo)
	return true


func test_world_comando_com_tick_invalido_e_rejeitado() -> bool:
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.new(10, 10))
	mundo.add_entity(1, 500, 500, 100, 100, 10)
	# Tick no passado: rejeitado.
	mundo.submit_command({"type": "move_to", "tick": -1, "entity_id": 1, "x": 2000, "y": 500})
	# Tick sem inteiro: rejeitado.
	mundo.submit_command({"type": "move_to", "tick": "zero", "entity_id": 1, "x": 2000, "y": 500})
	var eventos: Array[Dictionary] = mundo.step()
	var rejeicoes := 0
	for ev in eventos:
		if str(ev.get("type", "")) == "command_rejected":
			rejeicoes += 1
	if rejeicoes != 2:
		return _falhou("esperava 2 rejeicoes, obtive %d" % rejeicoes)
	return true


func test_world_eventos_tem_type_e_tick() -> bool:
	# Eventos sao Dictionaries JSON-compativeis com "type" e "tick".
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.new(10, 10))
	mundo.add_entity(1, 500, 500, 100, 100, 10)
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 2000, "y": 500})
	var eventos: Array[Dictionary] = mundo.step()
	for ev in eventos:
		if not ev.has("type") or not ev.has("tick"):
			return _falhou("evento sem type/tick: %s" % str(ev))
		if typeof(ev.get("tick", null)) != TYPE_INT:
			return _falhou("tick do evento nao e inteiro: %s" % str(ev))
		if JSON.stringify(ev) == "":
			return _falhou("evento nao serializa para JSON: %s" % str(ev))
	return true


func test_world_e_deterministico() -> bool:
	# Mesma semente e mesmos comandos: eventos identicos em duas execucoes.
	var a := _executar_cenario()
	var b := _executar_cenario()
	if a.size() != b.size():
		return _falhou("execucoes geraram numeros de eventos diferentes (%d != %d)" % [a.size(), b.size()])
	for i in range(a.size()):
		if JSON.stringify(a[i]) != JSON.stringify(b[i]):
			return _falhou("evento %d divergiu entre execucoes" % i)
	return true


func test_world_aceita_varias_entidades_no_mesmo_tile() -> bool:
	# Sem regra de uma entidade por tile: duas entidades podem ocupar o
	# mesmo tile e as duas se movem.
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.new(10, 10))
	if not mundo.add_entity(1, 500, 500, 100, 100, 10):
		return _falhou("primeira entidade nao foi criada")
	if not mundo.add_entity(2, 500, 500, 100, 100, 10):
		return _falhou("segunda entidade no mesmo tile foi recusada")
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 2000, "y": 500})
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 2, "x": 2000, "y": 500})
	for _i in 60:
		mundo.step()
	var e1: Dictionary = mundo.get_entity(1)
	var e2: Dictionary = mundo.get_entity(2)
	if int(e1.get("x", -1)) != 2000 or int(e2.get("x", -1)) != 2000:
		return _falhou("as duas entidades deveriam chegar em x=2000 (e1=%s e2=%s)" % [e1.get("x"), e2.get("x")])
	return true


func test_world_entidades_sao_processadas_por_ordem_de_id() -> bool:
	# Entidades por ordem de id (spec 02).
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.new(10, 10))
	mundo.add_entity(5, 500, 500, 100, 100, 10)
	mundo.add_entity(2, 500, 500, 100, 100, 10)
	mundo.add_entity(9, 500, 500, 100, 100, 10)
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 9, "x": 2000, "y": 500})
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 2, "x": 2000, "y": 500})
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 5, "x": 2000, "y": 500})
	var eventos: Array[Dictionary] = mundo.step()
	var ids: Array[int] = []
	for ev in eventos:
		if str(ev.get("type", "")) == "moved":
			ids.append(int(ev.get("entity_id", -1)))
	for i in range(ids.size() - 1):
		if ids[i] > ids[i + 1]:
			return _falhou("entidades processadas fora da ordem de id: %s" % str(ids))
	return true


func test_spawner_permite_varios_mobs_no_mesmo_tile() -> bool:
	# AC5: o spawner nao recusa tile ja ocupado por outro mob.
	var grade := SimGrid.new(10, 10)
	var rng := SimRng.new(1)
	var def: Dictionary = {"id_tipo": "lobo", "hp": 10, "speed": 0}
	var grupo: Dictionary = {"id": "g1", "id_tipo": "lobo", "x": 5, "y": 5, "radius": 0, "count": 4}
	var res: Dictionary = SimSpawner.spawn_group(grade, rng, def, grupo, 1000, 0)
	var mobs: Array = res.get("mobs", [] as Array)
	if mobs.size() != 4:
		return _falhou("spawn de 4 mobs gerou %d mobs" % mobs.size())
	var eventos: Array = res.get("events", [] as Array)
	for ev in eventos:
		if str(ev.get("type", "")) == "spawn_failed":
			return _falhou("spawn falhou mesmo com tile livre: %s" % str(ev))
	return true


func test_spawner_respeita_o_limite_do_grid() -> bool:
	# Spawn fora da grade nao acontece.
	var grade := SimGrid.new(3, 3)
	var rng := SimRng.new(1)
	var def: Dictionary = {"id_tipo": "lobo", "hp": 10, "speed": 0}
	var grupo: Dictionary = {"id": "g1", "id_tipo": "lobo", "x": 50, "y": 50, "radius": 0, "count": 2}
	var res: Dictionary = SimSpawner.spawn_group(grade, rng, def, grupo, 1000, 0)
	var mobs: Array = res.get("mobs", [] as Array)
	for mob in mobs:
		var m: Dictionary = mob as Dictionary
		if not grade.in_bounds(int(m.get("x", -1)), int(m.get("y", -1))):
			return _falhou("mob nasceu fora da grade: (%s,%s)" % [m.get("x"), m.get("y")])
	return true


func test_spawner_ids_sao_incrementais() -> bool:
	# Os ids dos mobs saem em ordem crescente, a partir do id informado.
	var grade := SimGrid.new(10, 10)
	var rng := SimRng.new(1)
	var def: Dictionary = {"id_tipo": "lobo", "hp": 10, "speed": 0}
	var grupo: Dictionary = {"id": "g1", "id_tipo": "lobo", "x": 5, "y": 5, "radius": 0, "count": 3}
	var res: Dictionary = SimSpawner.spawn_group(grade, rng, def, grupo, 1000, 0)
	var mobs: Array = res.get("mobs", [] as Array)
	for i in range(mobs.size()):
		var m: Dictionary = mobs[i] as Dictionary
		if int(m.get("id", -1)) != 1000 + i:
			return _falhou("mob %d tem id %s, esperado %d" % [i, str(m.get("id")), 1000 + i])
	if int(res.get("next_entity_id", -1)) != 1003:
		return _falhou("next_entity_id = %s, esperado 1003" % str(res.get("next_entity_id")))
	return true


func test_world_setup_mobs_e_deterministico() -> bool:
	# A mesma semente e os mesmos dados geram os mesmos mobs.
	var dados: Dictionary = {
		"mobs": [{"id_tipo": "lobo", "hp": 10, "speed": 0, "behavior": "passive"}],
		"spawn_groups": [{"id": "g1", "id_tipo": "lobo", "x": 5, "y": 5, "radius": 2, "count": 3}],
	}
	var mundo_a := SimWorld.new()
	mundo_a.set_grid(SimGrid.new(10, 10))
	mundo_a.setup_mobs(dados, 42)
	var mundo_b := SimWorld.new()
	mundo_b.set_grid(SimGrid.new(10, 10))
	mundo_b.setup_mobs(dados, 42)
	var mobs_a: Array[Dictionary] = mundo_a.get_mobs()
	var mobs_b: Array[Dictionary] = mundo_b.get_mobs()
	if mobs_a.size() != mobs_b.size():
		return _falhou("numero de mobs divergente (%d != %d)" % [mobs_a.size(), mobs_b.size()])
	for i in range(mobs_a.size()):
		if JSON.stringify(mobs_a[i]) != JSON.stringify(mobs_b[i]):
			return _falhou("mob %d divergiu entre execucoes com a mesma semente" % i)
	return true


func test_damage_formula_inteira() -> bool:
	# dano = max(1, ataque * 100 / (100 + defesa)), divisao com piso.
	var casos := [
		{"ataque": 100, "defesa": 0, "esperado": 100},
		{"ataque": 100, "defesa": 100, "esperado": 50},
		{"ataque": 100, "defesa": 300, "esperado": 25},
		{"ataque": 1, "defesa": 1000, "esperado": 1},
		{"ataque": 10, "defesa": 5, "esperado": 9},
	]
	for caso in casos:
		var obtido: int = SimDamage.compute(int(caso["ataque"]), int(caso["defesa"]))
		if obtido != int(caso["esperado"]):
			return _falhou("dano(%d,%d) = %d, esperado %d" % [caso["ataque"], caso["defesa"], obtido, caso["esperado"]])
	return true


# Executa um cenario fixo e devolve a lista de eventos.
func _executar_cenario() -> Array:
	var mundo := SimWorld.new()
	mundo.set_grid(SimGrid.from_ascii(MAPA))
	mundo.rng.seed(1)
	mundo.add_entity(1, 500, 500, 100, 100, 10)
	mundo.add_entity(2, 1500, 500, 200, 100, 10)
	mundo.submit_command({"type": "move_to", "tick": 0, "entity_id": 1, "x": 6500, "y": 4500})
	mundo.submit_command({"type": "move_to", "tick": 1, "entity_id": 2, "x": 5500, "y": 4500})
	var todos: Array = []
	for _i in 40:
		var eventos: Array[Dictionary] = mundo.step()
		for ev in eventos:
			todos.append(ev)
	return todos


func _falhou(motivo: String) -> bool:
	print("DETALHE test_sim_world: %s" % motivo)
	return false
