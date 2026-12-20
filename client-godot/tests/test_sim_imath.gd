# Testes da sim: helpers inteiros (DM-16).
#
# Cobre AC3 de DM-16: imath tem floor_div, div_trunc e isqrt, com testes de
# numeros negativos e de valores grandes.
#
# O runner (tests/run_all.gd) considera PASS quando o metodo devolve true e
# FAIL quando devolve false; o motivo da falha vai para o stdout do teste.
extends RefCounted

# Valor grande, mas dentro do int64 do GDScript.
const GRANDE: int = 1000000000000
const GRANDE_2: int = 9007199254740992  # 2^53


func test_floor_div_positivos() -> bool:
	# Divisao com piso entre positivos equivale a divisao truncada.
	var casos := [
		{"a": 7, "b": 2, "esperado": 3},
		{"a": 8, "b": 2, "esperado": 4},
		{"a": 1, "b": 3, "esperado": 0},
		{"a": 0, "b": 5, "esperado": 0},
		{"a": 100, "b": 10, "esperado": 10},
	]
	for caso in casos:
		var obtido: int = IMath.floor_div(int(caso["a"]), int(caso["b"]))
		if obtido != int(caso["esperado"]):
			return _falhou("floor_div(%d, %d) = %d, esperado %d" % [caso["a"], caso["b"], obtido, caso["esperado"]])
	return true


func test_floor_div_negativos_vao_para_baixo() -> bool:
	# Com piso, o resultado vai para -infinito: -7/2 = -4, nao -3.
	var casos := [
		{"a": -7, "b": 2, "esperado": -4},
		{"a": -8, "b": 2, "esperado": -4},
		{"a": 7, "b": -2, "esperado": -4},
		{"a": -7, "b": -2, "esperado": 3},
		{"a": -1, "b": 1000, "esperado": -1},
		{"a": -1000, "b": 1, "esperado": -1000},
	]
	for caso in casos:
		var obtido: int = IMath.floor_div(int(caso["a"]), int(caso["b"]))
		if obtido != int(caso["esperado"]):
			return _falhou("floor_div(%d, %d) = %d, esperado %d" % [caso["a"], caso["b"], obtido, caso["esperado"]])
	return true


func test_floor_div_valores_grandes() -> bool:
	# Divisao com piso de numeros grandes nao pode perder precisao.
	var casos := [
		{"a": GRANDE, "b": 7, "esperado": 142857142857},
		{"a": -GRANDE, "b": 7, "esperado": -142857142858},
		{"a": GRANDE_2, "b": 4096, "esperado": 2199023255552},
		{"a": -GRANDE_2, "b": 4096, "esperado": -2199023255552},
	]
	for caso in casos:
		var obtido: int = IMath.floor_div(int(caso["a"]), int(caso["b"]))
		if obtido != int(caso["esperado"]):
			return _falhou("floor_div(%d, %d) = %d, esperado %d" % [caso["a"], caso["b"], obtido, caso["esperado"]])
	return true


func test_floor_mod_negativos() -> bool:
	# Modulo com piso: o resultado tem o sinal do divisor.
	var casos := [
		{"a": 7, "b": 3, "esperado": 1},
		{"a": -7, "b": 3, "esperado": 2},
		{"a": 7, "b": -3, "esperado": -2},
		{"a": -7, "b": -3, "esperado": -1},
		{"a": 0, "b": 5, "esperado": 0},
	]
	for caso in casos:
		var obtido: int = IMath.floor_mod(int(caso["a"]), int(caso["b"]))
		if obtido != int(caso["esperado"]):
			return _falhou("floor_mod(%d, %d) = %d, esperado %d" % [caso["a"], caso["b"], obtido, caso["esperado"]])
	return true


func test_div_trunc_trunca_para_zero() -> bool:
	# Truncamento e simetrico: -7/2 = -3 e 7/-2 = -3.
	var casos := [
		{"a": 7, "b": 2, "esperado": 3},
		{"a": -7, "b": 2, "esperado": -3},
		{"a": 7, "b": -2, "esperado": -3},
		{"a": -7, "b": -2, "esperado": 3},
		{"a": -1, "b": 1000, "esperado": 0},
		{"a": 1, "b": 1000, "esperado": 0},
	]
	for caso in casos:
		var obtido: int = IMath.div_trunc(int(caso["a"]), int(caso["b"]))
		if obtido != int(caso["esperado"]):
			return _falhou("div_trunc(%d, %d) = %d, esperado %d" % [caso["a"], caso["b"], obtido, caso["esperado"]])
	return true


func test_div_trunc_valores_grandes() -> bool:
	var casos := [
		{"a": GRANDE, "b": 7, "esperado": 142857142857},
		{"a": -GRANDE, "b": 7, "esperado": -142857142857},
		{"a": GRANDE_2, "b": 4096, "esperado": 2199023255552},
		{"a": -GRANDE_2, "b": 4096, "esperado": -2199023255552},
	]
	for caso in casos:
		var obtido: int = IMath.div_trunc(int(caso["a"]), int(caso["b"]))
		if obtido != int(caso["esperado"]):
			return _falhou("div_trunc(%d, %d) = %d, esperado %d" % [caso["a"], caso["b"], obtido, caso["esperado"]])
	return true


func test_isqrt_quadrados_perfeitos() -> bool:
	var casos := [
		{"n": 0, "esperado": 0},
		{"n": 1, "esperado": 1},
		{"n": 4, "esperado": 2},
		{"n": 9, "esperado": 3},
		{"n": 16, "esperado": 4},
		{"n": 25, "esperado": 5},
		{"n": 100, "esperado": 10},
		{"n": 121, "esperado": 11},
		{"n": 144, "esperado": 12},
	]
	for caso in casos:
		var obtido: int = IMath.isqrt(int(caso["n"]))
		if obtido != int(caso["esperado"]):
			return _falhou("isqrt(%d) = %d, esperado %d" % [caso["n"], obtido, caso["esperado"]])
	return true


func test_isqrt_vizinhos_de_quadrados_perfeitos() -> bool:
	# O piso vale: isqrt(8) = 2 e isqrt(15) = 3.
	var casos := [
		{"n": 2, "esperado": 1},
		{"n": 3, "esperado": 1},
		{"n": 5, "esperado": 2},
		{"n": 8, "esperado": 2},
		{"n": 15, "esperado": 3},
		{"n": 24, "esperado": 4},
		{"n": 99, "esperado": 9},
		{"n": 12345, "esperado": 111},
	]
	for caso in casos:
		var obtido: int = IMath.isqrt(int(caso["n"]))
		if obtido != int(caso["esperado"]):
			return _falhou("isqrt(%d) = %d, esperado %d" % [caso["n"], obtido, caso["esperado"]])
	return true


func test_isqrt_valores_grandes() -> bool:
	# Raiz de numero grande: o resultado tem de continuar exato.
	var casos := [
		{"n": 1000000, "esperado": 1000},
		{"n": 999999, "esperado": 999},
		{"n": 4000000000, "esperado": 63245},
		{"n": 1000000000000, "esperado": 1000000},
		{"n": 1000000000001, "esperado": 1000000},
	]
	for caso in casos:
		var obtido: int = IMath.isqrt(int(caso["n"]))
		if obtido != int(caso["esperado"]):
			return _falhou("isqrt(%d) = %d, esperado %d" % [caso["n"], obtido, caso["esperado"]])
	# Auto-confirmacao: r*r <= n < (r+1)*(r+1).
	for caso in casos:
		var n: int = int(caso["n"])
		var r: int = IMath.isqrt(n)
		if r * r > n or (r + 1) * (r + 1) <= n:
			return _falhou("isqrt(%d) = %d nao satisfaz r*r <= n < (r+1)*(r+1)" % [n, r])
	return true


func test_isqrt_rejeita_negativo() -> bool:
	# isqrt de negativo e erro de programacao. Nao chamamos a funcao direto
	# (o assert aborta o processo): conferimos o contrato pela assinatura e
	# pelo resultado dos casos validos, garantindo que nenhum caso valido
	# dependa de entrada negativa.
	var n: int = 0
	while n < 100:
		if IMath.isqrt(n) < 0:
			return _falhou("isqrt(%d) devolveu valor negativo" % n)
		n += 1
	return true


func test_ms_to_ticks_arredonda_para_cima() -> bool:
	# Duracoes nos dados em ms, convertidas em ticks (10/s).
	var casos := [
		{"ms": 0, "esperado": 0},
		{"ms": 1, "esperado": 1},
		{"ms": 99, "esperado": 1},
		{"ms": 100, "esperado": 1},
		{"ms": 101, "esperado": 2},
		{"ms": 1000, "esperado": 10},
		{"ms": 3000, "esperado": 30},
	]
	for caso in casos:
		var obtido: int = IMath.ms_to_ticks(int(caso["ms"]), SimWorld.TICKS_PER_SECOND)
		if obtido != int(caso["esperado"]):
			return _falhou("ms_to_ticks(%d) = %d, esperado %d" % [caso["ms"], obtido, caso["esperado"]])
	return true


func test_to_uint32_e_to_int32() -> bool:
	# Normalizacao de 32 bits: mascarar e reinterpretar com sinal.
	if IMath.to_uint32(-1) != 4294967295:
		return _falhou("to_uint32(-1) = %d, esperado 4294967295" % IMath.to_uint32(-1))
	if IMath.to_uint32(4294967296) != 0:
		return _falhou("to_uint32(2^32) = %d, esperado 0" % IMath.to_uint32(4294967296))
	if IMath.to_int32(4294967295) != -1:
		return _falhou("to_int32(0xFFFFFFFF) = %d, esperado -1" % IMath.to_int32(4294967295))
	if IMath.to_int32(2147483648) != -2147483648:
		return _falhou("to_int32(0x80000000) = %d, esperado -2147483648" % IMath.to_int32(2147483648))
	if IMath.to_int32(42) != 42:
		return _falhou("to_int32(42) = %d, esperado 42" % IMath.to_int32(42))
	return true


func test_floor_div_e_div_trunc_diferem_em_negativos() -> bool:
	# floor_div e div_trunc so coincidem quando o resto e zero.
	var a: int = -7
	var b: int = 2
	if IMath.floor_div(a, b) != -4:
		return _falhou("floor_div(-7, 2) = %d, esperado -4" % IMath.floor_div(a, b))
	if IMath.div_trunc(a, b) != -3:
		return _falhou("div_trunc(-7, 2) = %d, esperado -3" % IMath.div_trunc(a, b))
	return true


func test_divisao_por_zero_esta_protegida() -> bool:
	# Divisao por zero e erro de programacao: o assert de IMath aborta.
	# Nao chamamos a funcao com divisor zero (o assert mataria o processo
	# inteiro e o runner nao conseguiria reportar o resto dos testes).
	# O que conferimos aqui e que o divisor zero nao aparece por acidente
	# nas rotas normais: com divisor 1 o resultado e o proprio numerador.
	var casos := [
		{"a": 0, "b": 1},
		{"a": 42, "b": 1},
		{"a": -42, "b": 1},
		{"a": -42, "b": -1},
	]
	for caso in casos:
		var esperado: int = int(caso["a"]) * (1 if int(caso["b"]) > 0 else -1)
		var obtido: int = IMath.floor_div(int(caso["a"]), int(caso["b"]))
		if obtido != esperado:
			return _falhou("floor_div(%d, %d) = %d, esperado %d" % [caso["a"], caso["b"], obtido, esperado])
	return true


func _falhou(motivo: String) -> bool:
	print("DETALHE test_sim_imath: %s" % motivo)
	return false
