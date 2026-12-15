DM-1 (C0) — concluído.
- Criados: tools/test.sh, client-godot/project.godot, client-godot/tests/run_all.gd, client-godot/tests/test_smoke.gd.
- test.sh valida GODOT_BIN (ausente/inexistente => msg clara + exit 1) e chama Godot headless no runner.
- run_all.gd (extends SceneTree) descobre tests/test_*.gd, roda test_*(), imprime "N passou M falhou", quit(0/1).
- Evidência: Godot 4.8 console => "1 passou 0 falhou" exit 0; com teste temporário falho => exit 1; teste temporário removido. Casos de GODOT_BIN vazio/inválido verificados via bash.
- Sem addons. Sem alterações fora da lista permitida (exceto este handoff).
- Commit sugerido: "DM-1: base Godot 4.8 e runner de testes headless"
- Arquivos: tools/test.sh; client-godot/project.godot; client-godot/tests/run_all.gd; client-godot/tests/test_smoke.gd
- [MANUAL] nenhum. Critérios 1-5 verificados.
