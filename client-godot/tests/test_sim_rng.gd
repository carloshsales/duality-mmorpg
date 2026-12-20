# Testes da sim: RNG mulberry32 (DM-16).
#
# Cobre AC2 de DM-16: os valores do RNG para semente 1 batem com a fixture
# client-godot/fixtures/rng_seed1.json.
#
# O runner (tests/run_all.gd) considera PASS quando o metodo devolve true e
# FAIL quando devolve false; o motivo da falha vai para o stdout do teste.
extends RefCounted

const CAMINHO_FIXTURE := "res://fixtures/rng_seed1.json"


func test_fixture_existe_e_tem_semente_1() -> bool:
	# A fixture e o criterio de aceite do porte da sim (D15).
	if not FileAccess.file_exists(CAMINHO_FIXTURE):
		return _falhou("fixture ausente: %s" % CAMINHO_FIXTURE)
	var arquivo := FileAccess.open(CAMINHO_FIXTURE, FileAccess.READ)
	if arquivo == null:
		return _falhou("nao foi possivel abrir %s" % CAMINHO_FIXTURE)
	var texto := arquivo.get_as_text()
	arquivo.close()
	var dados: Variant = JSON.parse_string(texto)
	if typeof(dados) != TYPE_DICTIONARY:
		return _falhou("fixture nao e um JSON com objeto")
	var obj: Dictionary = dados as Dictionary
	if int(obj.get("seed", -1)) != 1:
		return _falhou("fixture com seed %d, esperado 1" % int(obj.get("seed", -1)))
	if not (obj.get("values", [] as Array) is Array):
		return _falhou("fixture sem lista de values")
	return true


func test_rng_bate_com_a_fixture_seed1() -> bool:
	# Os 10 primeiros valores de mulberry32 com semente 1 tem de bater
	# exatamente com a fixture (conferida contra a referencia em JS).
	var valores: Array = _valores_da_fixture()
	if valores.is_empty():
		return _falhou("fixture sem valores para conferir")
	var rng := SimRng.new(1)
	for i in range(valores.size()):
		var esperado: int = int(valores[i])
		var obtido: int = rng.next_u32()
		if obtido != esperado:
			return _falhou("rng_seed1 valor %d: obtido %d, esperado %d" % [i, obtido, esperado])
	return true


func test_rng_mesma_semente_mesma_sequencia() -> bool:
	# Determinismo: mesma semente, mesma sequencia.
	var a := SimRng.new(12345)
	var b := SimRng.new(12345)
	for i in range(20):
		var va: int = a.next_u32()
		var vb: int = b.next_u32()
		if va != vb:
			return _falhou("mesma semente divergiu no valor %d (%d != %d)" % [i, va, vb])
	return true


func test_rng_sementes_diferentes_divergem() -> bool:
	# Sementes diferentes nao podem gerar a mesma sequencia.
	var a := SimRng.new(1)
	var b := SimRng.new(2)
	var iguais := 0
	for i in range(10):
		if a.next_u32() == b.next_u32():
			iguais += 1
	if iguais == 10:
		return _falhou("sementes 1 e 2 geraram sequencias identicas")
	return true


func test_rng_estado_esta_em_uint32() -> bool:
	# O estado e uint32: sempre em [0, 2^32-1].
	var rng := SimRng.new(0)
	for _i in 50:
		var estado: int = rng.state()
		if estado < 0 or estado > 4294967295:
			return _falhou("estado fora de uint32: %d" % estado)
		var valor: int = rng.next_u32()
		if valor < 0 or valor > 4294967295:
			return _falhou("next_u32 fora de uint32: %d" % valor)
	return true


func test_rng_reseed_troca_a_sequencia() -> bool:
	# Reseed redefine o estado: com a mesma semente, a sequencia recomeca.
	var rng := SimRng.new(1)
	var primeiros: Array[int] = []
	for _i in 5:
		primeiros.append(rng.next_u32())
	rng.seed(1)
	var outros: Array[int] = []
	for _i in 5:
		outros.append(rng.next_u32())
	for i in range(5):
		if primeiros[i] != outros[i]:
			return _falhou("reseed com a mesma semente nao recomecou a sequencia")
	return true


func test_rng_next_range_fic_no_intervalo() -> bool:
	# next_range(max) devolve valor em [0, max).
	var rng := SimRng.new(7)
	for _i in 200:
		var v: int = rng.next_range(10)
		if v < 0 or v >= 10:
			return _falhou("next_range(10) devolveu %d" % v)
	return true


func test_rng_next_range_usa_a_mesma_fonte() -> bool:
	# next_range deriva o valor do proximo u32 da sequencia base (mesma fonte),
	# entao a distribuicao nao depende de uma segunda fonte de aleatoriedade.
	# next_range consome um u32 e devolve o resto da divisao dele pelo max.
	#
	# Duas instâncias com a mesma semente: uma le o u32 direto, a outra usa
	# next_range. Os valores tem de bater.
	var direto := SimRng.new(99)
	var _descartado: int = direto.next_u32()
	var bruto: int = direto.next_u32()
	var esperado: int = bruto - IMath.floor_div(bruto, 4294967295) * 4294967295

	var por_range := SimRng.new(99)
	var _tambem_descartado: int = por_range.next_u32()
	var obtido: int = por_range.next_range(4294967295)

	if obtido != esperado:
		return _falhou("next_range nao usou o mesmo u32 (%d != %d)" % [obtido, esperado])
	return true


func _valores_da_fixture() -> Array:
	var arquivo := FileAccess.open(CAMINHO_FIXTURE, FileAccess.READ)
	if arquivo == null:
		return [] as Array
	var texto := arquivo.get_as_text()
	arquivo.close()
	var dados: Variant = JSON.parse_string(texto)
	if typeof(dados) != TYPE_DICTIONARY:
		return [] as Array
	var obj: Dictionary = dados as Dictionary
	var brutos: Array = obj.get("values", [] as Array)
	var saida: Array = []
	for v in brutos:
		saida.append(int(v))
	return saida


func _falhou(motivo: String) -> bool:
	print("DETALHE test_sim_rng: %s" % motivo)
	return false
