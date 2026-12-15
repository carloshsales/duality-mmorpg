extends SceneTree
## Runner de testes headless.
## Descobre e executa todos os scripts tests/test_*.gd.
## Cada script deve estender RefCounted e expor métodos test_*() -> bool.
## Imprime "N passou M falhou" e sai com exit code 0 (ok) ou 1 (falha).

func _init() -> void:
	var passed: int = 0
	var failed: int = 0
	var test_dir_path: String = "res://tests"
	var files: PackedStringArray = _list_test_files(test_dir_path)
	files.sort()

	if files.is_empty():
		print("0 passou 0 falhou")
		print("ERRO: nenhum teste encontrado em %s" % test_dir_path)
		quit(1)
		return

	for file_name in files:
		var script_path: String = test_dir_path + "/" + file_name
		var script: GDScript = load(script_path) as GDScript
		if script == null:
			failed += 1
			print("FALHOU %s (nao foi possivel carregar)" % file_name)
			continue
		var instance: Object = script.new()
		var methods: Array[Dictionary] = script.get_script_method_list()
		var test_methods: Array[String] = []
		for m in methods:
			var name: String = str(m.get("name", ""))
			if name.begins_with("test_"):
				test_methods.append(name)
		test_methods.sort()
		if test_methods.is_empty():
			failed += 1
			print("FALHOU %s (nenhum metodo test_*)" % file_name)
			_free_instance(instance)
			continue
		for method_name in test_methods:
			var result: Variant = instance.call(method_name)
			if typeof(result) != TYPE_BOOL:
				failed += 1
				print("FALHOU %s::%s (retorno nao-bool)" % [file_name, method_name])
				continue
			var ok: bool = bool(result)
			if ok:
				passed += 1
				print("PASSOU %s::%s" % [file_name, method_name])
			else:
				failed += 1
				print("FALHOU %s::%s" % [file_name, method_name])
		_free_instance(instance)

	print("%d passou %d falhou" % [passed, failed])
	if failed > 0:
		quit(1)
	else:
		quit(0)


func _list_test_files(dir_path: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return result
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			if file_name.begins_with("test_") and file_name.ends_with(".gd"):
				result.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	return result


func _free_instance(instance: Object) -> void:
	if instance == null:
		return
	if instance is RefCounted:
		return
	if instance is Node:
		(instance as Node).free()
		return
	# Fallback: Object livre
	instance.free()
