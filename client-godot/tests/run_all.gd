# Runner de testes headless do cliente Duality.
# Uso: godot --headless --path client-godot --script res://tests/run_all.gd
#
# Descobre client-godot/tests/test_*.gd, executa os metodos test_*() de cada
# arquivo e imprime um resumo "N passou M falhou". Sai com codigo 0 quando
# tudo passa e 1 quando ha pelo menos uma falha.
extends SceneTree

const TESTES_DIR := "res://tests"
const PREFIXO_TESTE := "test_"

var _passou := 0
var _falhou := 0


func _initialize() -> void:
	var arquivos := _descobrir_testes()
	if arquivos.is_empty():
		printerr("Nenhum teste encontrado em %s" % TESTES_DIR)
		quit(1)
		return

	for caminho in arquivos:
		_rodar_arquivo(caminho)

	print("")
	print("%d passou %d falhou" % [_passou, _falhou])
	quit(0 if _falhou == 0 else 1)


# Lista os scripts test_*.gd da pasta de testes, em ordem alfabetica.
func _descobrir_testes() -> Array[String]:
	var encontrados: Array[String] = []
	var diretorio := DirAccess.open(TESTES_DIR)
	if diretorio == null:
		printerr("ERRO: nao foi possivel abrir %s" % TESTES_DIR)
		return encontrados

	diretorio.list_dir_begin()
	var nome := diretorio.get_next()
	while nome != "":
		if not diretorio.current_is_dir() and _e_teste(nome):
			encontrados.append("%s/%s" % [TESTES_DIR, nome])
		nome = diretorio.get_next()
	diretorio.list_dir_end()

	encontrados.sort()
	return encontrados


func _e_teste(nome_arquivo: String) -> bool:
	return nome_arquivo.begins_with(PREFIXO_TESTE) and nome_arquivo.ends_with(".gd")


# Carrega o script, instancia e roda todos os metodos test_*().
func _rodar_arquivo(caminho: String) -> void:
	var script: Resource = load(caminho)
	if script == null:
		_fail(caminho, "", "nao foi possivel carregar o script")
		return

	var instancia: Object = script.new()
	if instancia == null:
		_fail(caminho, "", "nao foi possivel instanciar o script")
		return

	var metodos := _metodos_de_teste(instancia)
	if metodos.is_empty():
		_fail(caminho, "", "nenhum metodo test_*() encontrado")
		return

	for metodo in metodos:
		var resultado: Variant = instancia.call(metodo)
		if resultado == true:
			_passou += 1
			print("PASS %s::%s" % [caminho.get_file(), metodo])
		else:
			var detalhe := ""
			if resultado is String:
				detalhe = resultado
			_fail(caminho, metodo, detalhe)


# Metodos publicos que comecam com test_, em ordem alfabetica.
func _metodos_de_teste(instancia: Object) -> Array[String]:
	var lista: Array[String] = []
	for info in instancia.get_method_list():
		var nome: String = info.get("name", "")
		if nome.begins_with(PREFIXO_TESTE) and int(info.get("args", []).size()) == 0:
			lista.append(nome)
	lista.sort()
	return lista


func _fail(caminho: String, metodo: String, detalhe: String) -> void:
	_falhou += 1
	var rotulo := caminho.get_file()
	if metodo != "":
		rotulo += "::" + metodo
	if detalhe == "":
		detalhe = "teste falhou"
	printerr("FAIL %s: %s" % [rotulo, detalhe])
