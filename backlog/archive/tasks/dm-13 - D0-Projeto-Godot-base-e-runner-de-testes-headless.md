---
id: DM-13
title: D0 Projeto Godot base e runner de testes headless
status: Done
assignee: []
created_date: '2026-12-18T12:10:11Z'
updated_date: '2026-12-20T10:00:00Z'
labels:
  - infra
dependencies: []
priority: high
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Garantir projeto Godot 4.8 com renderer Compatibility e runner de testes headless via tools/test.sh. Se tools/test.sh ja existir apenas verificar. Arquivos permitidos: client-godot/project.godot (ajustes minimos), client-godot/tests/run_all.gd, client-godot/tests/test_smoke.gd, tools/test.sh. Fora de escopo: addons, codigo de jogo.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 tools/test.sh usa a variavel GODOT_BIN e falha com mensagem clara se ela nao existir
- [x] #2 test.sh roda todos os tests/test_*.gd em modo headless e imprime N passou M falhou
- [x] #3 Exit code 0 com tudo passando e diferente de 0 se algum teste falhar
- [x] #4 Existe test_smoke.gd com 1 teste passando
- [x] #5 Nenhum addon instalado
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
O restart do projeto removeu client-godot/tests/, entao tools/test.sh existia mas apontava para um runner inexistente. Recriados os 4 arquivos permitidos.

project.godot: acrescentada secao [rendering] com renderer/rendering_method="gl_compatibility" (e .mobile) conforme D07. Verificado via ProjectSettings: rendering_method=gl_compatibility.

client-godot/tests/run_all.gd: extends SceneTree. _initialize() descobre tests/test_*.gd (DirAccess, ordem alfabetica), instancia cada script, roda os metodos publicos test_*() sem argumentos via get_method_list(), imprime PASS/FAIL por teste e o resumo "N passou M falhou", e chama quit(0) ou quit(1). Um metodo que devolve false conta como falha; um metodo que devolve String usa a String como mensagem de falha.

client-godot/tests/test_smoke.gd: 1 teste (test_runner_smoke) que passa.

tools/test.sh: GODOT_BIN obrigatorio (vazio ou inexistente => mensagem clara em stderr e exit 1), resolve a raiz do repo pelo dirname do script para rodar de qualquer diretorio, verifica a existencia de client-godot/tests/run_all.gd e propaga o exit code do Godot.

Detalhe do Godot 4.8: OS.set_exit_code() nao existe nesta versao (so get_process_exit_code). O exit code sai por SceneTree.quit(exit_code), que funciona em _initialize() com "--script" (confirmado: quit(3) => exit 3).

Verificacao com Godot_v4.8-stable_win64_console.exe: suite limpa => "1 passou 0 falhou" exit 0; GODOT_BIN vazio => erro e exit 1; GODOT_BIN invalido => erro e exit 1; teste temporario com false => "1 passou 1 falhou" exit 1 (removido depois); suite final => exit 0. Rodar de outro diretorio tambem funciona. Fins de linha LF em todos os arquivos. Nenhum addon ou plugin instalado; nenhum arquivo fora da lista permitida alterado.

Nota do ambiente: o "bash" desta maquina e o WSL2 (nao Git Bash), entao GODOT_BIN precisa ser um caminho WSL, por exemplo /mnt/c/godot/Godot_v4.8-stable_win64_console.exe.
<!-- SECTION:NOTES:BEND -->
