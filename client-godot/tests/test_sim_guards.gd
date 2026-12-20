# Testes da sim: guardas de estilo da spec 02 (DM-16).
#
# Cobre AC4 e AC5 de DM-16:
#   - nenhum float, randi, randf ou Time em client-godot/sim/
#   - nenhuma regra de uma entidade por tile permanece
#
# A guarda e por leitura do fonte: assim ela vale tambem para codigo que ainda
# nao tem teste proprio.
#
# O runner (tests/run_all.gd) considera PASS quando o metodo devolve true e
# FAIL quando devolve false; o motivo da falha vai para o stdout do teste.
extends RefCounted

const DIR_SIM := "res://sim"

# Palavras proibidas na sim. "float" cobre o tipo; "randi"/"randf" cobrem o
# RNG global do Godot; "Time" cobre o relogio.
const PALAVRAS_PROIBIDAS: Array[String] = ["float", "randi", "randf", "Time"]

# Termos que indicariam a regra de uma entidade por tile.
const TERMOS_UMA_POR_TILE: Array[String] = [
	"occupied",
	"_build_occupied_tiles",
	"one_entity",
	"uma_entidade_por_tile",
]


func test_sim_nao_usa_float_randi_randf_nem_time() -> bool:
	# Nenhuma decisao da sim pode depender de float, do RNG global ou do relogio.
	for caminho in _arquivos_sim():
		var texto: String = _ler(caminho)
		if texto.is_empty():
			return _falhou("nao foi possivel ler %s" % caminho)
		var proibidas: Array[String] = PALAVRAS_PROIBIDAS
		for palavra in proibidas:
			var achados: Array = _linhas_com(caminho, texto, palavra)
			if not achados.is_empty():
				return _falhou("%s usa '%s' (linha %d): %s" % [caminho.get_file(), palavra, achados[0], achados[1]])
	return true


func test_sim_nao_tem_divisao_por_operador() -> bool:
	# Em GDScript 4 o operador / devolve float. Toda divisao da sim passa por
	# IMath (spec 02).
	for caminho in _arquivos_sim():
		var texto: String = _ler(caminho)
		var achados: Array = _linhas_com_operador_divisao(caminho, texto)
		if not achados.is_empty():
			return _falhou("%s usa o operador / (linha %d): %s" % [caminho.get_file(), achados[0], achados[1]])
	return true


func test_sim_nao_tem_regra_de_uma_entidade_por_tile() -> bool:
	# A regra de uma entidade por tile foi removida (decisoes.md, historico).
	# Nenhum termo de ocupacao por tile pode reaparecer na sim.
	for caminho in _arquivos_sim():
		var texto: String = _ler(caminho)
		for termo in TERMOS_UMA_POR_TILE:
			var achados: Array = _linhas_com(caminho, texto, termo)
			if not achados.is_empty():
				return _falhou("%s ainda referencia '%s' (linha %d): %s" % [caminho.get_file(), termo, achados[0], achados[1]])
	return true


func test_sim_nao_depende_de_node_ou_scene_tree() -> bool:
	# A sim e GDScript puro: nao extende Node nem SceneTree.
	for caminho in _arquivos_sim():
		var texto: String = _ler(caminho)
		var achados: Array = _linhas_com(caminho, texto, "extends Node")
		if not achados.is_empty():
			return _falhou("%s estende Node (linha %d)" % [caminho.get_file(), achados[0]])
		var achados2: Array = _linhas_com(caminho, texto, "extends SceneTree")
		if not achados2.is_empty():
			return _falhou("%s estende SceneTree (linha %d)" % [caminho.get_file(), achados2[0]])
	return true


func test_tick_por_segundo_e_constante_unica() -> bool:
	# Tick de 10/s e constante unica (spec 02): TICKS_PER_SECOND e definida
	# uma vez, em SimWorld, e nenhuma outra sim define outro valor de tick.
	var definicoes: Array[String] = []
	for caminho in _arquivos_sim():
		var texto: String = _ler(caminho)
		var linhas := texto.split("\n")
		for i in range(linhas.size()):
			var limpa: String = linhas[i].strip_edges()
			if limpa.begins_with("#"):
				continue
			if limpa.begins_with("const TICKS_PER_SECOND"):
				definicoes.append("%s:%d" % [caminho.get_file(), i + 1])
	if definicoes.size() != 1:
		return _falhou("TICKS_PER_SECOND deve ser definida 1 vez, encontrada(s): %s" % ", ".join(definicoes))
	if SimWorld.TICKS_PER_SECOND != 10:
		return _falhou("TICKS_PER_SECOND = %d, esperado 10" % SimWorld.TICKS_PER_SECOND)
	return true


# Lista os scripts .gd de client-godot/sim/ em ordem alfabetica.
func _arquivos_sim() -> Array[String]:
	var encontrados: Array[String] = []
	var diretorio := DirAccess.open(DIR_SIM)
	if diretorio == null:
		return encontrados
	diretorio.list_dir_begin()
	var nome := diretorio.get_next()
	while nome != "":
		if not diretorio.current_is_dir() and nome.ends_with(".gd"):
			encontrados.append("%s/%s" % [DIR_SIM, nome])
		nome = diretorio.get_next()
	diretorio.list_dir_end()
	encontrados.sort()
	return encontrados


func _ler(caminho: String) -> String:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return ""
	var texto := arquivo.get_as_text()
	arquivo.close()
	return texto


# Procura a palavra em linhas de codigo (ignora comentarios).
# Devolve [numero_da_linha, conteudo_da_linha] ou lista vazia.
func _linhas_com(caminho: String, texto: String, palavra: String) -> Array:
	var achados: Array = []
	var linhas := texto.split("\n")
	for i in range(linhas.size()):
		var linha: String = linhas[i]
		var limpa := linha.strip_edges()
		if limpa.begins_with("#"):
			continue
		if limpa.contains(palavra):
			achados.append(i + 1)
			achados.append(linha.strip_edges())
			return achados
	return achados


# Procura o operador / de divisao em linhas de codigo (ignora comentarios e
# strings). Devolve [numero_da_linha, conteudo_da_linha] ou lista vazia.
func _linhas_com_operador_divisao(caminho: String, texto: String) -> Array:
	var achados: Array = []
	var linhas := texto.split("\n")
	for i in range(linhas.size()):
		var linha: String = linhas[i]
		var limpa := linha.strip_edges()
		if limpa.begins_with("#"):
			continue
		# Remove o comentario de fim de linha e as strings, para nao contar
		# "/" dentro de texto.
		var sem_strings := ""
		var dentro := false
		for j in range(limpa.length()):
			var c: String = limpa[j]
			if c == "\"":
				dentro = not dentro
				continue
			if not dentro and c == "#":
				break
			if not dentro:
				sem_strings += c
		if sem_strings.contains("/"):
			achados.append(i + 1)
			achados.append(limpa)
			return achados
	return achados


func _falhou(motivo: String) -> bool:
	print("DETALHE test_sim_guards: %s" % motivo)
	return false
