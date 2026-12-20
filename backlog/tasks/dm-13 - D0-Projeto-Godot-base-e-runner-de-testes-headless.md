---
id: DM-13
title: D0 Projeto Godot base e runner de testes headless
status: To Do
assignee: []
created_date: '2026-12-18T12:10:11Z'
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
- [ ] #1 tools/test.sh usa a variavel GODOT_BIN e falha com mensagem clara se ela nao existir
- [ ] #2 test.sh roda todos os tests/test_*.gd em modo headless e imprime N passou M falhou
- [ ] #3 Exit code 0 com tudo passando e diferente de 0 se algum teste falhar
- [ ] #4 Existe test_smoke.gd com 1 teste passando
- [ ] #5 Nenhum addon instalado
<!-- AC:END -->
