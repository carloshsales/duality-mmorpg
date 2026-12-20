# Teste de fumaca do runner headless.
# Garante que o runner descobre arquivos test_*.gd e que um teste simples passa.
extends RefCounted


func test_runner_smoke() -> bool:
	return true
