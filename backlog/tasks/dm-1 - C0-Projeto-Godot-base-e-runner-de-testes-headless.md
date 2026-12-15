---
id: DM-1
title: C0 Projeto Godot base e runner de testes headless
status: Done
assignee:
  - '--plan'
created_date: '2026-12-15T09:34:41Z'
updated_date: '2026-12-15T12:01:45Z'
labels:
  - client infra
dependencies: []
priority: high
ordinal: 1000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Garantir projeto Godot 4.8 funcional e um runner de testes headless acionado por tools/test.sh. Arquivos permitidos: client-godot/project.godot (ajustes minimos), client-godot/tests/run_all.gd, client-godot/tests/test_smoke.gd, tools/test.sh. Fora de escopo: GUT ou qualquer addon, codigo da sim.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 tools/test.sh usa a variavel GODOT_BIN e falha com mensagem clara se ela nao existir
- [x] #2 Rodar tools/test.sh executa todos os tests/test_*.gd em modo headless e imprime N passou M falhou
- [x] #3 Exit code 0 com todos passando e diferente de 0 se algum teste falhar (provar com um teste temporario que falha e depois remover)
- [x] #4 Existe test_smoke.gd com 1 teste passando
- [x] #5 Nenhum addon instalado e nenhum arquivo fora da lista permitida alterado
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
1. Criar tools/test.sh (Git Bash/Windows) lendo GODOT_BIN, validando existencia, chamando godot headless --path client-godot --script res://tests/run_all.gd e propagando exit code. 2. Criar client-godot/project.godot minimo (Godot 4.8 config) e estrutura tests/. 3. Criar client-godot/tests/run_all.gd (estende SceneTree): descobrir tests/test_*.gd, instanciar/rodar, imprimir N passou M falhou, sair com quit(0/1). 4. Criar client-godot/tests/test_smoke.gd com 1 teste passando no formato esperado pelo runner. 5. Rodar bash tools/test.sh para validar pass/fail/exit code; confirmar nenhum addon/arquivo fora da lista.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
tools/test.sh deve funcionar no Git Bash do Windows e chamar: " --headless --path client-godot --script res://tests/run_all.gd. run_all.gd deve estender SceneTree, rodar cada tests/test_*.gd e terminar com quit(codigo) para o exit code refletir falhas. Fins de linha LF.

Criados os 4 arquivos permitidos. Runner (SceneTree) descobre tests/test_*.gd, roda metodos test_*() (bool), imprime resumo e quit(code). test.sh valida GODOT_BIN vazio/inexistente com mensagem clara e exit 1; executa godot --headless --path client-godot --script res://tests/run_all.gd. Verificado com Godot_v4.8-stable_win64.exe: pass => '1 passou 0 falhou' exit 0; falha temporaria (test_tmp_fail.gd retornando false) => '1 passou 1 falhou' exit 1; arquivo temporario removido. Fins de linha normalizados para LF.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Criada base do cliente Godot 4.8 (project.godot minimo) e runner headless. tools/test.sh valida GODOT_BIN (ausente/invalido => erro claro, exit 1) e roda godot --headless --path client-godot --script res://tests/run_all.gd. run_all.gd (SceneTree) executa tests/test_*.gd metodos test_*(), imprime 'N passou M falhou' e retorna exit code 0/1. Verificacao: smoke passou (1 passou 0 falhou, exit 0); falha temporaria provou exit 1; checks de GODOT_BIN vazio/inexistente passaram; sem addons/arquivos fora da lista.
<!-- SECTION:FINAL_SUMMARY:END -->
