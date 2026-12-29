# Handoff — 29/12/2026

Feito: projeto Godot 4.8 (Compatibility) em `client-godot/project.godot`; `tools/test.sh` (GODOT_BIN ou `C:\godot\Godot_v4.8-stable_win64_console.exe`; sai 2 quando não consegue rodar); runner em `client-godot/tests/run_tests.gd`; fumaça em `client-godot/tests/test_smoke.gd`.
Convenção de teste: `test_*.gd` em `client-godot/tests/` (inclui subpastas), extends RefCounted, métodos `test_*()` sem argumentos; passa quem retorna `true`, falha quem retorna `false` ou uma String (o motivo).
Verificado com arquivos temporários: sem GODOT_BIN roda e sai 0; arquivo com erro de sintaxe vira FAIL com a mensagem do parser, a contagem sobe e sai 1.
Pendente: câmera e movimento; `README.md` ainda é o antigo; para o dono decidir: teste automático do próprio runner e tempo máximo de execução.
Gate: funcionou nesta sessão (comando fora da lista foi negado); se algum rodar sem pedir aprovação, avisar o dono antes de seguir.
Próxima task, em sessão nova: câmera em terceira pessoa e movimento WASD, com a cena principal.
Testes: `bash tools/test.sh` → 1 passou 0 falhou.
Commit: feat: base do cliente Godot 4.8 e runner de teste headless
